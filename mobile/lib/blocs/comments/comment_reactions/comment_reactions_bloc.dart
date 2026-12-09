import 'dart:async';
import 'dart:math';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/comments/comment_reactions/reportable_sites.dart';
import 'package:openvine/blocs/sequential_by_key.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:unified_logger/unified_logger.dart';

part 'comment_reactions_event.dart';
part 'comment_reactions_state.dart';

/// BLoC owning vote state + moderation actions for one video's comments.
///
/// Responsibilities:
/// - Voting: optimistic update + relay publish via [LikesRepository], with
///   the four state-sync sentinels ([AlreadyLikedException], etc.) handled
///   silently to reconcile pre-tap state without surfacing as failures.
/// - Vote count batch fetch on demand (UI bridges from [CommentsListBloc]).
/// - Blocking (Kind 10000 mute) via [ContentBlocklistRepository]; emits
///   [ReactionsOutboxRemoveByAuthor] for list cleanup.
/// - Deleting via [CommentsRepository.deleteComment]; emits
///   [ReactionsOutboxRemoveComment] for list cleanup.
class CommentReactionsBloc
    extends Bloc<CommentReactionsEvent, CommentReactionsState> {
  CommentReactionsBloc({
    required AuthService authService,
    required LikesRepository likesRepository,
    required CommentsRepository commentsRepository,
    required ContentBlocklistRepository contentBlocklistRepository,
    required String rootEventId,
    String? rootAddressableId,
  }) : _authService = authService,
       _likesRepository = likesRepository,
       _commentsRepository = commentsRepository,
       _contentBlocklistRepository = contentBlocklistRepository,
       _rootEventId = rootEventId,
       _rootAddressableId = rootAddressableId,
       super(const CommentReactionsState()) {
    // Per comment: votes on different comments publish side by side, and
    // taps on one comment run in order, so an up and a down never interleave
    // their kind 7 and kind 5 publishes (#8168).
    on<CommentVoteToggled>(
      _onVoteToggled,
      transformer: sequentialByKey((event) => event.commentId),
    );
    // Disjoint batches load concurrently. The handler deduplicates pending ids.
    on<CommentVoteCountsFetchRequested>(_onVoteCountsFetchRequested);
    // sequential(): every block republishes the whole kind 10000 mute list,
    // so two at once would race to replace it; each block still runs (#8168).
    on<CommentBlockUserRequested>(
      _onBlockUserRequested,
      transformer: sequential(),
    );
    // Per comment: deleting one comment never waits on another's relay OK,
    // and a repeat for the same comment queues behind the first (#8168).
    on<CommentDeleteRequested>(
      _onDeleteRequested,
      transformer: sequentialByKey((event) => event.commentId),
    );
    on<CommentReactionsErrorCleared>(_onErrorCleared);
    on<ReactionsOutboxConsumed>(_onOutboxConsumed);
    on<_LikedEventIdsChanged>(_onLikedEventIdsChanged);
    // The repository undoes a vote the offline queue gives up on, so this
    // sheet hears of it only through the liked ids (#10922).
    _likedIdsSubscription = _likesRepository.watchLikedEventIds().listen(
      (ids) => addIfOpen(_LikedEventIdsChanged(ids.toSet())),
    );
  }

  final AuthService _authService;
  final LikesRepository _likesRepository;
  final CommentsRepository _commentsRepository;
  final ContentBlocklistRepository _contentBlocklistRepository;
  final String _rootEventId;
  final String? _rootAddressableId;

  /// Vote reads in flight. A vote on the comment marks its read stale: the
  /// entry stays so the id is not read twice, the result is dropped, and the
  /// comment is read again once the read and any publish finish.
  final _voteReads = <String, _VoteRead>{};

  final _voteTotalReads = <String>{};

  /// Comments with a vote publishing. A set is enough because
  /// [sequentialByKey] runs one vote per comment at a time.
  final _publishingVotes = <String>{};

  /// Comments whose viewer vote this sheet confirmed. The relay's copy of
  /// that vote is older, so it is not read again.
  final _confirmedLocalVotes = <String>{};

  /// Reads to send when a comment's publish finishes. An entry exists only
  /// while the comment is in [_publishingVotes].
  final _voteRefreshAfterPublish = <String, CommentVoteCountsFetchRequested>{};

  late final StreamSubscription<List<String>> _likedIdsSubscription;

  /// The liked ids last heard from the repository, null before the first.
  Set<String>? _likedEventIds;

  /// Coordinates of the comments read so far, so a re-read keeps them.
  final _addressableIdByCommentId = <String, String>{};

  /// Logs [error] to the unified log and forwards through [addError]. Wraps
  /// with [Reportable] (matrix-YES → Crashlytics) when [error] is not one of
  /// the named domain-exception types this bloc is expected to throw.
  ///
  /// The named [LikesRepositoryException] / [CommentsRepositoryException]
  /// types are matrix-NO per rules/error_handling.md (network/IO + API
  /// domain). Anything else — `StateError`, `TypeError`, project-owned
  /// `*InvariantException`s, etc. — must reach Crashlytics.
  ///
  /// [treatExceptionAsDomain] is for call sites whose underlying dependency
  /// throws untyped [Exception] subtypes (e.g.
  /// [ContentBlocklistRepository.blockUser] doesn't ship a typed exception
  /// hierarchy yet). Set to true ONLY where the original code used
  /// `on Exception catch` to keep relay/network failures out of Crashlytics.
  void _logFailure(
    Object error,
    StackTrace stackTrace,
    String site,
    String operation, {
    bool treatExceptionAsDomain = false,
  }) {
    final isMatrixNo =
        error is LikesRepositoryException ||
        error is CommentsRepositoryException ||
        (treatExceptionAsDomain && error is Exception);
    if (isMatrixNo) {
      addError(error, stackTrace);
    } else {
      addError(Reportable(error, context: site), stackTrace);
    }
    Log.error(
      '$operation: $error',
      name: 'CommentReactionsBloc',
      category: LogCategory.ui,
    );
  }

  void _onErrorCleared(
    CommentReactionsErrorCleared event,
    Emitter<CommentReactionsState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  void _onOutboxConsumed(
    ReactionsOutboxConsumed event,
    Emitter<CommentReactionsState> emit,
  ) {
    // The UI may dispatch a duplicate ack during rebuild/listener churn; once
    // outbox is null, extra acks are harmless no-ops.
    if (state.outbox == null) return;
    emit(state.copyWith(clearOutbox: true));
  }

  /// Reads a comment again when the repository's like on it changed without
  /// a vote from this sheet and no longer matches the arrow, as when the
  /// offline queue gives up on a vote (#10922).
  void _onLikedEventIdsChanged(
    _LikedEventIdsChanged event,
    Emitter<CommentReactionsState> emit,
  ) {
    final previous = _likedEventIds;
    final liked = event.likedEventIds;
    _likedEventIds = liked;
    if (previous == null) return;

    final changed = previous
        .difference(liked)
        .union(liked.difference(previous));
    final stale = [
      for (final id in changed)
        if (_isLoaded(id) &&
            !_publishingVotes.contains(id) &&
            liked.contains(id) != state.upvotedCommentIds.contains(id))
          id,
    ];
    if (stale.isEmpty) return;
    _confirmedLocalVotes.removeAll(stale);
    addIfOpen(
      CommentVoteCountsFetchRequested(
        stale,
        addressableIdsByCommentId: {
          for (final id in stale) id: ?_addressableIdByCommentId[id],
        },
      ),
    );
  }

  bool _isLoaded(String commentId) =>
      state.commentUpvoteCounts.containsKey(commentId) ||
      state.upvotedCommentIds.contains(commentId) ||
      state.downvotedCommentIds.contains(commentId);

  Future<void> _onVoteCountsFetchRequested(
    CommentVoteCountsFetchRequested event,
    Emitter<CommentReactionsState> emit,
  ) async {
    _addressableIdByCommentId.addAll(event.addressableIdsByCommentId);
    final commentIds = <String>[];
    for (final id in event.commentIds) {
      if (_voteReads.containsKey(id)) continue;
      _voteReads[id] = _publishingVotes.contains(id)
          ? _VoteRead.stale
          : _VoteRead.current;
      commentIds.add(id);
    }
    if (commentIds.isEmpty) return;
    _voteTotalReads.addAll(commentIds);

    bool canApply(String id) => _voteReads[id] == _VoteRead.current;

    final seededUpvotes = <String, int>{};
    final seededDownvotes = <String, int>{};
    final missingCountIds = <String>[];
    for (final id in commentIds) {
      final up = event.initialUpvoteCounts[id];
      final down = event.initialDownvoteCounts[id];
      if (up != null && down != null && canApply(id)) {
        seededUpvotes[id] = up;
        seededDownvotes[id] = down;
      } else {
        missingCountIds.add(id);
      }
    }

    emit(
      state.copyWith(
        isLoadingVoteCounts: true,
        isLoadingVoteTotals: true,
        commentUpvoteCounts: seededUpvotes.isEmpty
            ? state.commentUpvoteCounts
            : {...state.commentUpvoteCounts, ...seededUpvotes},
        commentDownvoteCounts: seededDownvotes.isEmpty
            ? state.commentDownvoteCounts
            : {...state.commentDownvoteCounts, ...seededDownvotes},
      ),
    );

    void settleTotals(Iterable<String> ids) {
      _voteTotalReads.removeAll(ids);
      if (!emit.isDone) {
        emit(state.copyWith(isLoadingVoteTotals: _voteTotalReads.isNotEmpty));
      }
    }

    void applyCounts(
      ({Map<String, int> upvotes, Map<String, int> downvotes}) counts,
    ) {
      if (emit.isDone) return;
      emit(
        state.copyWith(
          commentUpvoteCounts: {
            ...state.commentUpvoteCounts,
            for (final entry in counts.upvotes.entries)
              if (canApply(entry.key)) entry.key: entry.value,
          },
          commentDownvoteCounts: {
            ...state.commentDownvoteCounts,
            for (final entry in counts.downvotes.entries)
              if (canApply(entry.key)) entry.key: entry.value,
          },
        ),
      );
    }

    Future<void> loadCounts() async {
      if (missingCountIds.isEmpty) return;
      try {
        applyCounts(
          await _likesRepository.getVoteCounts(
            missingCountIds,
            addressableIds: {
              for (final id in missingCountIds)
                id: ?event.addressableIdsByCommentId[id],
            },
          ),
        );
      } finally {
        settleTotals(missingCountIds);
      }
    }

    Future<void> loadCorrections() async {
      if (seededUpvotes.isEmpty) return;
      try {
        applyCounts(
          await _likesRepository.getVoteCountCorrections(
            seededUpvotes.keys.toList(),
            addressableIds: {
              for (final id in seededUpvotes.keys)
                id: ?event.addressableIdsByCommentId[id],
            },
          ),
        );
      } finally {
        settleTotals(seededUpvotes.keys);
      }
    }

    Future<void> loadViewerVotes() async {
      // A confirmed local action is newer than the viewer's relay snapshot.
      final viewerIds = commentIds
          .where((id) => !_confirmedLocalVotes.contains(id))
          .toList();
      if (viewerIds.isEmpty) return;

      final votes = await _likesRepository.getUserVoteStatuses(
        viewerIds,
        addressableIds: event.addressableIdsByCommentId,
      );
      if (emit.isDone) return;

      // A comment whose read did not finish cannot tell a vote taken back
      // from one the read did not reach, so its arrows stay as they are. The
      // comments whose reads finished still refresh (#10996).
      final refreshed = viewerIds
          .where(canApply)
          .toSet()
          .difference(votes.unknownIds);

      // Reconcile edge-cached or offline-queued viewer votes against REST
      // totals so a viewer's active vote never renders beside a 0 total.
      var reconciledUpvotes = state.commentUpvoteCounts;
      var reconciledDownvotes = state.commentDownvoteCounts;
      if (seededUpvotes.isNotEmpty) {
        Map<String, int>? nextUp;
        Map<String, int>? nextDown;
        for (final id in seededUpvotes.keys) {
          if (!refreshed.contains(id)) continue;
          if (votes.upvotedIds.contains(id) &&
              (reconciledUpvotes[id] ?? 0) < 1) {
            nextUp ??= Map<String, int>.from(reconciledUpvotes);
            nextUp[id] = 1;
          }
          if (votes.downvotedIds.contains(id) &&
              (reconciledDownvotes[id] ?? 0) < 1) {
            nextDown ??= Map<String, int>.from(reconciledDownvotes);
            nextDown[id] = 1;
          }
        }
        if (nextUp != null) reconciledUpvotes = nextUp;
        if (nextDown != null) reconciledDownvotes = nextDown;
      }

      emit(
        state.copyWith(
          commentUpvoteCounts: reconciledUpvotes,
          commentDownvoteCounts: reconciledDownvotes,
          upvotedCommentIds: {
            ...state.upvotedCommentIds.difference(refreshed),
            ...votes.upvotedIds.where(refreshed.contains),
          },
          downvotedCommentIds: {
            ...state.downvotedCommentIds.difference(refreshed),
            ...votes.downvotedIds.where(refreshed.contains),
          },
        ),
      );
    }

    // Each read reports its own failure: Future.wait surfaces only the first
    // error, so a second, reportable one would never reach Crashlytics.
    Future<void> reportingFailure(
      Future<void> Function() read,
      String operation,
    ) async {
      try {
        await read();
      } catch (e, stackTrace) {
        _logFailure(
          e,
          stackTrace,
          CommentReactionsBlocReportableSites.onVoteCountsFetchRequested,
          operation,
        );
      }
    }

    try {
      await Future.wait([
        reportingFailure(loadCounts, 'Error fetching comment vote counts'),
        reportingFailure(loadCorrections, 'Error correcting REST vote counts'),
        reportingFailure(loadViewerVotes, 'Error fetching viewer votes'),
      ]);
    } finally {
      for (final id in commentIds) {
        final invalidated = _voteReads.remove(id) == _VoteRead.stale;
        if (invalidated && !isClosed) {
          final refresh = CommentVoteCountsFetchRequested(
            [id],
            addressableIdsByCommentId: {
              id: ?event.addressableIdsByCommentId[id],
            },
          );
          if (_publishingVotes.contains(id)) {
            _voteRefreshAfterPublish[id] = refresh;
          } else {
            add(refresh);
          }
        }
      }
      if (!emit.isDone) {
        emit(state.copyWith(isLoadingVoteCounts: _voteReads.isNotEmpty));
      }
    }
  }

  /// Reads [commentId]'s totals again once its vote finishes publishing.
  void _readAgainAfterPublish(String commentId, String? addressableId) {
    _voteRefreshAfterPublish[commentId] ??= CommentVoteCountsFetchRequested(
      [commentId],
      addressableIdsByCommentId: {commentId: ?addressableId},
    );
  }

  /// [counts] with [id] set back to [count], or without [id] when it was
  /// never loaded.
  static Map<String, int> _restoreCount(
    Map<String, int> counts,
    String id,
    int? count,
  ) => count == null ? ({...counts}..remove(id)) : {...counts, id: count};

  Future<void> _onVoteToggled(
    CommentVoteToggled event,
    Emitter<CommentReactionsState> emit,
  ) async {
    if (!_authService.isAuthenticated) {
      emit(state.copyWith(error: ReactionsError.notAuthenticated));
      return;
    }

    final commentId = event.commentId;
    _publishingVotes.add(commentId);
    if (_voteReads.containsKey(commentId)) {
      _voteReads[commentId] = _VoteRead.stale;
    }
    final isUpvote = event.vote == Vote.up;

    final wasUpvoted = state.upvotedCommentIds.contains(commentId);
    final wasDownvoted = state.downvotedCommentIds.contains(commentId);
    final hadSameVote = isUpvote ? wasUpvoted : wasDownvoted;
    final hadOppositeVote = isUpvote ? wasDownvoted : wasUpvoted;
    // Null means the total never loaded. Adjusting it would show a guess as
    // a real count, so leave it unknown and read both once the vote settles.
    final prevUpCount = state.commentUpvoteCounts[commentId];
    final prevDownCount = state.commentDownvoteCounts[commentId];
    if (prevUpCount == null || prevDownCount == null) {
      _readAgainAfterPublish(commentId, event.addressableId);
    }

    // Optimistic update.
    final upIds = Set<String>.from(state.upvotedCommentIds);
    final downIds = Set<String>.from(state.downvotedCommentIds);
    final upCounts = Map<String, int>.from(state.commentUpvoteCounts);
    final downCounts = Map<String, int>.from(state.commentDownvoteCounts);

    final sameIds = isUpvote ? upIds : downIds;
    final sameCounts = isUpvote ? upCounts : downCounts;
    final prevSameCount = isUpvote ? prevUpCount : prevDownCount;
    final oppositeIds = isUpvote ? downIds : upIds;
    final oppositeCounts = isUpvote ? downCounts : upCounts;
    final prevOppositeCount = isUpvote ? prevDownCount : prevUpCount;

    void adjust(Map<String, int> counts, int? previous, int delta) {
      if (previous != null) counts[commentId] = max(0, previous + delta);
    }

    if (hadSameVote) {
      sameIds.remove(commentId);
      adjust(sameCounts, prevSameCount, -1);
    } else {
      sameIds.add(commentId);
      adjust(sameCounts, prevSameCount, 1);
      if (hadOppositeVote) {
        oppositeIds.remove(commentId);
        adjust(oppositeCounts, prevOppositeCount, -1);
      }
    }

    emit(
      state.copyWith(
        upvotedCommentIds: upIds,
        downvotedCommentIds: downIds,
        commentUpvoteCounts: upCounts,
        commentDownvoteCounts: downCounts,
        // Lets the list hold its Top order by the totals before the vote.
        outbox: ReactionsOutboxVoteCast(
          commentId: commentId,
          upvoteCountsBefore: state.commentUpvoteCounts,
          downvoteCountsBefore: state.commentDownvoteCounts,
        ),
      ),
    );

    try {
      // Remove the existing vote (same or opposite) first. The repo tracks
      // upvotes in _likeRecords and downvotes in _downvoteRecords; pick the
      // right teardown call based on which side actually had it.
      if (hadSameVote || hadOppositeVote) {
        // A teardown miss must not abort the placement below. The repo's
        // downvote cache is in-memory only, so after a cold start removing a
        // pre-restart vote reports "not voted" even though the new vote still
        // needs publishing — previously that threw past the placement and the
        // UI showed a vote that was never sent (#6124).
        try {
          if (wasUpvoted) {
            await _likesRepository.unlikeEvent(
              commentId,
              addressableId: event.addressableId,
            );
          } else {
            await _likesRepository.removeDownvote(
              commentId,
              addressableId: event.addressableId,
            );
          }
        } on NotLikedException {
          // Nothing to remove; the optimistic update already reflects that.
        } on NotDownvotedException {
          // Nothing to remove; the optimistic update already reflects that.
        }
      }

      // Place the new vote (only when this tap isn't a same-side removal).
      if (!hadSameVote) {
        // NIP-25: `a` and `k` describe the event being reacted to, so both
        // come from the target itself. A Kind 34236 video reply is
        // addressable and carries a coordinate; a Kind 1111 comment does not
        // and passes null (#6124).
        final targetKind = event.targetKind ?? EventKind.comment;
        if (isUpvote) {
          await _likesRepository.likeEvent(
            eventId: commentId,
            authorPubkey: event.authorPubkey,
            targetKind: targetKind,
            addressableId: event.addressableId,
          );
        } else {
          await _likesRepository.downvoteEvent(
            eventId: commentId,
            authorPubkey: event.authorPubkey,
            targetKind: targetKind,
            addressableId: event.addressableId,
          );
        }
      }
      _confirmedLocalVotes.add(commentId);
    } on AlreadyLikedException {
      _confirmedLocalVotes.add(commentId);
      // State-sync sentinel (silent): repo already had the upvote, the
      // pre-tap baseline was wrong. The loaded total already counts that
      // upvote, so the tap's +1 is taken back and the total read again.
      _readAgainAfterPublish(commentId, event.addressableId);
      emit(
        state.copyWith(
          upvotedCommentIds: Set<String>.from(state.upvotedCommentIds)
            ..add(commentId),
          downvotedCommentIds: Set<String>.from(state.downvotedCommentIds)
            ..remove(commentId),
          commentUpvoteCounts: _restoreCount(
            state.commentUpvoteCounts,
            commentId,
            prevUpCount,
          ),
        ),
      );
    } on AlreadyDownvotedException {
      _confirmedLocalVotes.add(commentId);
      // State-sync sentinel (silent): repo already had the downvote, which
      // the loaded total already counts.
      _readAgainAfterPublish(commentId, event.addressableId);
      emit(
        state.copyWith(
          downvotedCommentIds: Set<String>.from(state.downvotedCommentIds)
            ..add(commentId),
          upvotedCommentIds: Set<String>.from(state.upvotedCommentIds)
            ..remove(commentId),
          commentDownvoteCounts: _restoreCount(
            state.commentDownvoteCounts,
            commentId,
            prevDownCount,
          ),
        ),
      );
    } catch (e, stackTrace) {
      // LikesRepository publish IO is matrix-NO; anything else is wrapped
      // with Reportable inside _logFailure. Revert the optimistic update.
      _logFailure(
        e,
        stackTrace,
        CommentReactionsBlocReportableSites.onVoteToggled,
        'Error toggling comment ${isUpvote ? 'upvote' : 'downvote'}',
      );
      emit(
        state.copyWith(
          upvotedCommentIds: Set<String>.from(state.upvotedCommentIds)
            ..addAll(wasUpvoted ? {commentId} : {})
            ..removeAll(wasUpvoted ? {} : {commentId}),
          downvotedCommentIds: Set<String>.from(state.downvotedCommentIds)
            ..addAll(wasDownvoted ? {commentId} : {})
            ..removeAll(wasDownvoted ? {} : {commentId}),
          commentUpvoteCounts: _restoreCount(
            state.commentUpvoteCounts,
            commentId,
            prevUpCount,
          ),
          commentDownvoteCounts: _restoreCount(
            state.commentDownvoteCounts,
            commentId,
            prevDownCount,
          ),
          error: ReactionsError.voteFailed,
        ),
      );
    } finally {
      _publishingVotes.remove(commentId);
      final refresh = _voteRefreshAfterPublish.remove(commentId);
      if (refresh != null && !isClosed) add(refresh);
    }
  }

  Future<void> _onBlockUserRequested(
    CommentBlockUserRequested event,
    Emitter<CommentReactionsState> emit,
  ) async {
    try {
      await _contentBlocklistRepository.blockUser(event.authorPubkey);
    } catch (e, stackTrace) {
      // ContentBlocklistRepository persist + kind-30000 broadcast IO failures
      // are expected-domain/IO here, so treatExceptionAsDomain matches the
      // original `on Exception catch` to keep them out of Crashlytics.
      _logFailure(
        e,
        stackTrace,
        CommentReactionsBlocReportableSites.onBlockUserRequested,
        'Error blocking user',
        treatExceptionAsDomain: true,
      );
      emit(state.copyWith(error: ReactionsError.blockFailed));
      return;
    }

    // Block is durable at this point; drop the author's comments from the
    // list so the user sees it confirmed.
    //
    // Severing the follow is not this bloc's job: FollowRepository drops
    // blocked accounts from the kind 3 it publishes, and the app-level
    // reconciler triggers that republish (#6903).
    emit(
      state.copyWith(outbox: ReactionsOutboxRemoveByAuthor(event.authorPubkey)),
    );
  }

  Future<void> _onDeleteRequested(
    CommentDeleteRequested event,
    Emitter<CommentReactionsState> emit,
  ) async {
    if (!_authService.isAuthenticated) {
      emit(state.copyWith(error: ReactionsError.notAuthenticated));
      return;
    }

    try {
      await _commentsRepository.deleteComment(
        commentId: event.commentId,
        rootEventId: _rootEventId,
        rootAddressableId: _rootAddressableId,
      );
      emit(
        state.copyWith(outbox: ReactionsOutboxRemoveComment(event.commentId)),
      );
    } catch (e, stackTrace) {
      // DeleteCommentFailedException + relay broadcast IO — matrix-NO.
      _logFailure(
        e,
        stackTrace,
        CommentReactionsBlocReportableSites.onDeleteRequested,
        'Error deleting comment',
      );
      emit(state.copyWith(error: ReactionsError.deleteCommentFailed));
    }
  }

  @override
  Future<void> close() async {
    await _likedIdsSubscription.cancel();
    return super.close();
  }
}

/// Whether an in-flight vote read may still be applied.
enum _VoteRead { current, stale }
