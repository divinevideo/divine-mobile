// ABOUTME: BLoC for loading a user's comments across all videos.
// ABOUTME: Splits results into video replies and text comments for UI display.
// ABOUTME: Supports lazy loading and cursor-based pagination.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show ReadScope;
import 'package:openvine/blocs/profile_shared/profile_tab_sync_completion.dart';

part 'profile_comments_event.dart';
part 'profile_comments_state.dart';

/// BLoC that loads and paginates a user's comments (text + video replies).
class ProfileCommentsBloc
    extends Bloc<ProfileCommentsEvent, ProfileCommentsState> {
  /// Creates a new profile comments BLoC.
  ///
  /// Parameters:
  /// - [commentsRepository]: Repository for querying comments
  /// - [targetUserPubkey]: Hex public key of the user whose comments
  ///   to load
  ProfileCommentsBloc({
    required CommentsRepository commentsRepository,
    required String targetUserPubkey,
  }) : _commentsRepository = commentsRepository,
       _targetUserPubkey = targetUserPubkey,
       super(const ProfileCommentsState()) {
    on<ProfileCommentsSyncRequested>(
      _onSyncRequested,
      // Sequential so every sync runs — and therefore completes its completer,
      // which is what holds the profile pull-to-refresh indicator.
      transformer: sequential(),
    );
    on<ProfileCommentsLoadMoreRequested>(_onLoadMoreRequested);
    on<_CheckAuthorDeletions>(_checkAuthorDeletions);
  }

  final CommentsRepository _commentsRepository;
  final String _targetUserPubkey;

  /// Ends the relay reads still running when this closes.
  final ReadScope _reads = ReadScope();

  /// Incremented on each sync so an older in-flight load-more can be dropped;
  /// drives no UI state.
  int _syncGeneration = 0;

  /// Loads the target user's comments, completing
  /// [ProfileCommentsSyncRequested.completer] once the load has settled so the
  /// profile pull-to-refresh can release its indicator.
  Future<void> _onSyncRequested(
    ProfileCommentsSyncRequested event,
    Emitter<ProfileCommentsState> emit,
  ) async {
    try {
      await _sync(emit);
    } finally {
      completeProfileTabSync(event.completer);
    }
  }

  Future<void> _sync(Emitter<ProfileCommentsState> emit) async {
    _syncGeneration++;
    emit(
      state.copyWith(
        status: ProfileCommentsStatus.loading,
        isLoadingMore: false,
        unansweredPages: 0,
      ),
    );

    try {
      final page = await _loadPage();
      final comments = page.comments;

      final videoReplies = comments.where((c) => c.hasVideo).toList();
      final textComments = comments.where((c) => !c.hasVideo).toList();

      // Not copyWith, which cannot clear the cursor of the list this replaces.
      emit(
        ProfileCommentsState(
          status: ProfileCommentsStatus.success,
          videoReplies: videoReplies,
          textComments: textComments,
          hasMoreContent: page.hasMore,
          paginationCursor: page.relaysAnswered ? page.nextCursor : null,
          activityCursor: page.activityCursor,
          unansweredPages: page.relaysAnswered ? 0 : 1,
          firstTryCursor: page.relaysAnswered ? null : page.nextCursor,
          answeringRelays: page.answeringRelays,
        ),
      );
      if (page.requiresDeletionCheck && !isClosed) {
        add(_CheckAuthorDeletions(page.comments));
      }
    } catch (e, stackTrace) {
      // Closing ended the read.
      if (_reads.isEnded) return;
      addError(e, stackTrace);
      emit(state.copyWith(status: ProfileCommentsStatus.failure));
    }
  }

  Future<void> _onLoadMoreRequested(
    ProfileCommentsLoadMoreRequested event,
    Emitter<ProfileCommentsState> emit,
  ) async {
    if (state.status != ProfileCommentsStatus.success ||
        state.isLoadingMore ||
        !state.hasMoreContent) {
      return;
    }

    emit(state.copyWith(isLoadingMore: true));

    final generation = _syncGeneration;
    final cursor = state.paginationCursor;
    final activityCursor = state.activityCursor;
    // Whether a refresh replaced the list this page was asked for.
    bool isStale() => generation != _syncGeneration;

    try {
      // `until` is inclusive: without this, every page returns the comment at
      // the cursor again and the list never ends. The index cursor takes
      // precedence when there is one, so same-second comments survive.
      final before = cursor?.subtract(const Duration(seconds: 1));

      final page = await _loadPage(
        before: before,
        activityCursor: activityCursor,
      );
      if (isStale() || emit.isDone) return;
      if (page.visibilityDenied) {
        emit(
          const ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            hasMoreContent: false,
          ),
        );
        return;
      }
      final comments = page.comments;

      final newVideoReplies = comments.where((c) => c.hasVideo).toList();
      final newTextComments = comments.where((c) => !c.hasVideo).toList();

      // Deduplicate against existing comments
      final existingIds = {
        ...state.videoReplies.map((c) => c.id),
        ...state.textComments.map((c) => c.id),
      };
      final uniqueVideoReplies = newVideoReplies
          .where((c) => !existingIds.contains(c.id))
          .toList();
      final uniqueTextComments = newTextComments
          .where((c) => !existingIds.contains(c.id))
          .toList();

      final unansweredPages = _unansweredPagesAfter(page);
      final isAskedAgain = unansweredPages == 1;
      // Not copyWith, which cannot clear the cursor of an earlier first try.
      emit(
        ProfileCommentsState(
          status: state.status,
          videoReplies: _newestFirst(
            _without(page.deletedCommentIds, state.videoReplies),
            uniqueVideoReplies,
          ),
          textComments: _newestFirst(
            _without(page.deletedCommentIds, state.textComments),
            uniqueTextComments,
          ),
          hasMoreContent: page.hasMore,
          // A page with nothing left to ask for ends the list, so it drops the
          // cursor; any other page keeps its place when it found no cursor.
          paginationCursor: isAskedAgain
              ? state.paginationCursor
              : _cursorAfter(page) ??
                    (page.hasMore ? state.paginationCursor : null),
          activityCursor: isAskedAgain ? activityCursor : page.activityCursor,
          unansweredPages: unansweredPages,
          firstTryCursor: isAskedAgain ? page.nextCursor : null,
          answeringRelays: {
            // Relays can take turns over the two tries of a page, and each of
            // them can be missed on the next one.
            if (state.unansweredPages == 1 && !page.relaysAnswered)
              ...state.answeringRelays,
            ...page.answeringRelays,
          },
        ),
      );
      if (page.requiresDeletionCheck && !isClosed) {
        add(_CheckAuthorDeletions(page.comments));
      }
    } catch (e, stackTrace) {
      // Closing ended the read.
      if (_reads.isEnded) return;
      addError(e, stackTrace);
      if (isStale() || emit.isDone) return;
      final deletedIds = e is LoadCommentsByAuthorFailedException
          ? e.deletedCommentIds
          : const <String>{};
      final videoReplies = _without(deletedIds, state.videoReplies);
      final textComments = _without(deletedIds, state.textComments);
      final firstTry = state.firstTryCursor;
      if (state.unansweredPages == 1 && firstTry != null) {
        // The first try got somewhere, so the list goes on from there.
        emit(
          ProfileCommentsState(
            status: state.status,
            videoReplies: videoReplies,
            textComments: textComments,
            hasMoreContent: state.hasMoreContent,
            paginationCursor: firstTry,
            unansweredPages: 2,
            answeringRelays: state.answeringRelays,
          ),
        );
        return;
      }
      emit(
        state.copyWith(
          // With nothing to show, the tab would claim there are no comments.
          status: videoReplies.isEmpty && textComments.isEmpty
              ? ProfileCommentsStatus.failure
              : null,
          videoReplies: videoReplies,
          textComments: textComments,
          isLoadingMore: false,
        ),
      );
    }
  }

  Future<AuthorCommentsPage> _loadPage({
    DateTime? before,
    String? activityCursor,
  }) => _reads.run(
    () => _commentsRepository.loadCommentsByAuthor(
      authorPubkey: _targetUserPubkey,
      before: before,
      activityCursor: activityCursor,
      includeVideoReplies: true,
    ),
  );

  // The index can lag an author deletion. Check after publishing the page so
  // relay latency does not block first paint or refresh completion. Checks can
  // finish out of order, so filter the current lists instead of restoring the
  // page that started the read. Closing ends the check's relay read too.
  Future<void> _checkAuthorDeletions(
    _CheckAuthorDeletions event,
    Emitter<ProfileCommentsState> emit,
  ) async {
    final deleted = await _reads.run(
      () => _commentsRepository.findAuthorDeletedComments(event.comments),
    );
    if (deleted.isEmpty || emit.isDone) return;
    bool keep(Comment comment) =>
        comment.authorPubkey != _targetUserPubkey ||
        !deleted.contains(comment.id);
    emit(
      state.copyWith(
        videoReplies: state.videoReplies.where(keep).toList(),
        textComments: state.textComments.where(keep).toList(),
      ),
    );
  }

  @override
  Future<void> close() {
    _reads.end();
    return super.close();
  }

  /// [ProfileCommentsState.unansweredPages] once [page] is in the list.
  int _unansweredPagesAfter(AuthorCommentsPage page) {
    if (page.relaysAnswered) return 0;
    // A page asked for again is not asked for a third time.
    final wasAskedAgain = state.unansweredPages == 1;
    final anotherStopped = !page.answeringRelays.containsAll(
      state.answeringRelays,
    );
    return !wasAskedAgain && anotherStopped ? 1 : state.unansweredPages + 1;
  }

  /// Where the list goes on after [page].
  ///
  /// A relay that answered only the first try of [page] can have comments older
  /// than what it sent then, so the list goes no further than that.
  DateTime? _cursorAfter(AuthorCommentsPage page) {
    final next = page.nextCursor;
    final firstTry = state.firstTryCursor;
    if (page.relaysAnswered || firstTry == null) return next;
    return next == null || firstTry.isAfter(next) ? firstTry : next;
  }

  static List<Comment> _without(Set<String> deletedIds, List<Comment> shown) =>
      [
        for (final comment in shown)
          if (!deletedIds.contains(comment.id)) comment,
      ];

  /// [shown] with [added] sorted in: a page can hold comments newer than the
  /// oldest one shown.
  static List<Comment> _newestFirst(List<Comment> shown, List<Comment> added) =>
      [...shown, ...added]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}
