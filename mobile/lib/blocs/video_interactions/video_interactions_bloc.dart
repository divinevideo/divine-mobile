// ABOUTME: BLoC for managing interactions on a single video
// ABOUTME: Handles like/repost status and counts per video item

import 'dart:async';
import 'dart:math' as math;

import 'package:comments_repository/comments_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:models/models.dart' show NIP71VideoKinds;
import 'package:nostr_sdk/aid.dart' show AId, legacyVideoCoordinateFor;
import 'package:openvine/blocs/video_interactions/reportable_sites.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:unified_logger/unified_logger.dart';

part 'video_interactions_event.dart';
part 'video_interactions_state.dart';

/// BLoC for managing interactions on a single video.
///
/// This bloc is created per-VideoFeedItem and manages:
/// - Like status (from LikesRepository)
/// - Like count (seeded feed payload; for addressable videos floored up to the
///   archival + relay-resolved Nostr count so a stale/zero seed can be raised
///   but never lowered, #6022)
/// - Repost status (from RepostsRepository)
/// - Repost count (from seeded feed payload, or relay fallback when unseeded)
/// - Comment count (from seeded feed payload, or relay fallback when unseeded)
///
/// Counts also rise when the mounted video's stats refresh or when relays
/// reconnect after a fetch that left a count unknown.
///
/// The bloc subscribes to the repository's liked/reposted IDs streams to stay
/// in sync when interactions change from other sources (e.g., profile grids).
class VideoInteractionsBloc
    extends Bloc<VideoInteractionsEvent, VideoInteractionsState> {
  VideoInteractionsBloc({
    required String eventId,
    required String authorPubkey,
    required LikesRepository likesRepository,
    required CommentsRepository commentsRepository,
    required RepostsRepository repostsRepository,
    required ConsumptionAnalyticsTracker consumptionAnalytics,
    String? addressableId,
    int? eventKind,
    int? initialLikeCount,
    int? archivedLikeCount,
    int? initialCommentCount,
    int? initialRepostCount,
    bool includeVideoReplies = false,
    bool Function()? isRelayReady,
    Stream<bool> Function()? relayReadyStream,
  }) : _eventId = eventId,
       _authorPubkey = authorPubkey,
       _likesRepository = likesRepository,
       _commentsRepository = commentsRepository,
       _repostsRepository = repostsRepository,
       _addressableId = addressableId,
       _legacyAddressableId = addressableId == null
           ? null
           : legacyVideoCoordinateFor(addressableId),
       _likeTargetKind = likeTargetKindFor(
         addressableId: addressableId,
         eventKind: eventKind,
       ),
       _archivedLikeCount = archivedLikeCount,
       _includeVideoReplies = includeVideoReplies,
       _consumptionAnalytics = consumptionAnalytics,
       _isRelayReady = isRelayReady,
       _relayReadyStream = relayReadyStream,
       _likeServerBaseline = initialLikeCount,
       _repostServerBaseline = initialRepostCount,
       super(
         VideoInteractionsState(
           likeCount: initialLikeCount,
           repostCount: initialRepostCount,
           commentCount: initialCommentCount,
         ),
       ) {
    on<VideoInteractionsFetchRequested>(_onFetchRequested);
    on<_VideoInteractionsRelayRecoveryRequested>(_onRelayRecoveryRequested);
    // Toggle handlers fire-and-forget the publish (see _onLikeToggled),
    // so they return in microseconds and do not benefit from a
    // droppable transformer. Rapid double-taps on the same video are
    // intentionally allowed to flip-flip — end state is correct via
    // the repository's per-event-id guards
    // (AlreadyLikedException / AlreadyRepostedException) which
    // surface as no-op settle events here. Different videos already
    // use different bloc instances, so cross-video parallelism is
    // unaffected.
    on<VideoInteractionsLikeToggled>(_onLikeToggled);
    on<VideoInteractionsRepostToggled>(_onRepostToggled);
    on<_VideoInteractionsLikeSettled>(_onLikeSettled);
    on<_VideoInteractionsRepostSettled>(_onRepostSettled);
    on<VideoInteractionsSubscriptionRequested>(_onSubscriptionRequested);
    on<VideoInteractionsCommentCountUpdated>(_onCommentCountUpdated);
    on<VideoInteractionsServerCountsSynced>(_onServerCountsSynced);
  }

  final String _eventId;
  int _likeToggleRevision = 0;
  int _repostToggleRevision = 0;
  final String _authorPubkey;
  final LikesRepository _likesRepository;
  final CommentsRepository _commentsRepository;
  final RepostsRepository _repostsRepository;
  final bool _includeVideoReplies;
  final ConsumptionAnalyticsTracker _consumptionAnalytics;
  final bool Function()? _isRelayReady;
  final Stream<bool> Function()? _relayReadyStream;
  StreamSubscription<bool>? _relayRecoverySubscription;
  bool _hasRetriedAfterRelayReady = false;
  bool _isRelayRecoveryFetchInFlight = false;
  int? _likeServerBaseline;
  int _likePendingDelta = 0;
  int _likeConfirmedDelta = 0;
  int? _repostServerBaseline;
  int _repostPendingDelta = 0;
  int _repostConfirmedDelta = 0;

  int get _likeTotalDelta => _likeConfirmedDelta + _likePendingDelta;
  int get _repostTotalDelta => _repostConfirmedDelta + _repostPendingDelta;

  /// Addressable ID for repost operations (format: `kind:pubkey:d-tag`).
  /// Null if the video doesn't have a d-tag (non-addressable event).
  final String? _addressableId;

  /// The `34236:` key Divine stored likes and reposts of a Kind 34235 video
  /// under before #10776, read alongside [_addressableId]. Null otherwise.
  final String? _legacyAddressableId;

  /// The NIP-25 `k` value for a like on a video: the kind in [addressableId]
  /// when set (#10776), otherwise a known video [eventKind] (#6980), including
  /// the regular kinds 21 and 22. Null when neither names a video kind.
  static int? likeTargetKindFor({String? addressableId, int? eventKind}) {
    final coordinateKind = addressableId == null
        ? null
        : AId.fromString(addressableId)?.kind;
    if (coordinateKind != null) return coordinateKind;
    return eventKind != null && NIP71VideoKinds.isAcceptableVideoKind(eventKind)
        ? eventKind
        : null;
  }

  /// Whether [coordinates] holds this video's coordinate, or its legacy key.
  bool _containsOwnCoordinate(Set<String> coordinates) =>
      _addressableId != null &&
      (coordinates.contains(_addressableId) ||
          coordinates.contains(_legacyAddressableId));

  /// See [likeTargetKindFor].
  final int? _likeTargetKind;

  /// Archival (classic Vine) like count baseline, kept separate from the
  /// live Nostr count so the addressable like floor (#6022) can raise only
  /// the Nostr portion without letting the archival number mask newly
  /// resolved Nostr likes. Null when there is no archival baseline.
  final int? _archivedLikeCount;

  /// Subscribe to liked/reposted IDs changes and update status reactively.
  Future<void> _onSubscriptionRequested(
    VideoInteractionsSubscriptionRequested event,
    Emitter<VideoInteractionsState> emit,
  ) {
    // Track the latest snapshot from both like streams so either one
    // ticking recomputes membership from BOTH — a like recorded against a
    // pre-edit event id for this coordinate only shows up in the
    // addressable-id stream, and watchLikedEventIds ticks on every
    // like/unlike anywhere in the app (not just this video), so treating
    // the two streams independently would let a same-coordinate-only hit
    // get silently overwritten back to unliked the next time anything
    // else is liked/unliked (#6020).
    var likedEventIds = const <String>[];
    var likedAddressableIds = const <String>{};
    bool resolveIsLiked() =>
        likedEventIds.contains(_eventId) ||
        _containsOwnCoordinate(likedAddressableIds);

    final subscriptions = [
      emit.forEach<List<String>>(
        _likesRepository.watchLikedEventIds(),
        onData: (ids) {
          likedEventIds = ids;
          final isLiked = resolveIsLiked();
          // Load-bearing: when [_onLikeToggled] has already emitted its
          // optimistic state, state.isLiked matches and we no-op here.
          // This guarantees a single bloc emit per tap and avoids the
          // double-count race that would otherwise happen if both
          // handlers adjusted likeCount.
          if (isLiked == state.isLiked) return state;

          // Sync like status only. This stream conveys membership of the
          // liked set, not an authoritative count snapshot, so external
          // flips update isLiked here without rewriting likeCount.
          return state.copyWith(isLiked: isLiked);
        },
      ),
      if (_addressableId != null)
        emit.forEach<Set<String>>(
          _likesRepository.watchLikedAddressableIds(),
          onData: (ids) {
            likedAddressableIds = ids;
            final isLiked = resolveIsLiked();
            if (isLiked == state.isLiked) return state;
            return state.copyWith(isLiked: isLiked);
          },
        ),
      if (_addressableId != null)
        emit.forEach<Set<String>>(
          _repostsRepository.watchRepostedAddressableIds(),
          onData: (repostedIds) {
            final isReposted = _containsOwnCoordinate(repostedIds);
            // Load-bearing for the same reason as the likes branch: the
            // repost toggle handler emits optimistically before awaiting,
            // and this early-return absorbs the follow-up stream tick.
            if (isReposted == state.isReposted) return state;

            return state.copyWith(isReposted: isReposted);
          },
        ),
    ];

    return subscriptions.wait;
  }

  /// Handle request to fetch initial state.
  Future<void> _onFetchRequested(
    VideoInteractionsFetchRequested event,
    Emitter<VideoInteractionsState> emit,
  ) async {
    // Don't re-fetch if already loaded
    if (state.status == VideoInteractionsStatus.success) return;
    if (state.status == VideoInteractionsStatus.loading) return;

    await _runFetch(isRelayRecovery: false, emit: emit);
  }

  Future<void> _onRelayRecoveryRequested(
    _VideoInteractionsRelayRecoveryRequested event,
    Emitter<VideoInteractionsState> emit,
  ) async {
    if (_isRelayRecoveryFetchInFlight ||
        state.status == VideoInteractionsStatus.loading) {
      return;
    }
    _isRelayRecoveryFetchInFlight = true;
    try {
      await _runFetch(isRelayRecovery: true, emit: emit);
    } finally {
      _isRelayRecoveryFetchInFlight = false;
    }
  }

  Future<void> _runFetch({
    required bool isRelayRecovery,
    required Emitter<VideoInteractionsState> emit,
  }) async {
    final wasRelayReady = _isRelayReady?.call() ?? true;

    // Snapshot the interactive fields. Fetch and toggle handlers run
    // concurrently (default transformer). If a tap or a repository tick
    // lands while we await the relay round-trips below, the fetched
    // isLiked, isReposted and comment count are older than state.*, so a
    // drifted one is left alone. The like and repost counts always apply:
    // the pending and confirmed deltas already carry the viewer's taps.
    final preFetchIsLiked = state.isLiked;
    final preFetchLikeBaseline = _currentLikeBaseline();
    final preFetchIsReposted = state.isReposted;
    final preFetchRepostBaseline = _currentRepostBaseline();
    final preFetchCommentCount = state.commentCount;

    if (!isRelayRecovery) {
      emit(state.copyWith(status: VideoInteractionsStatus.loading));
    }

    try {
      // Check if liked (fast - from local cache). Falls back to the
      // addressable coordinate when the event id misses, so a like
      // recorded against a pre-edit version of this video still resolves
      // (#6020).
      final isLiked = await _likesRepository.isLikedResolvingCoordinate(
        eventId: _eventId,
        addressableId: _addressableId,
      );

      // Check if reposted (fast - from local cache) if addressable
      final isReposted =
          _addressableId != null &&
          await _repostsRepository.isReposted(_addressableId);

      // Skip the comment and repost relay queries when the feed payload seeded
      // them: those seeds always win below, so the relay result would be
      // dropped. Likes are fetched either way.
      final repostCountFuture = preFetchRepostBaseline != null
          ? Future<int?>.value()
          : _addressableId != null
          ? _repostsRepository.getRepostCount(_addressableId)
          : _repostsRepository.getRepostCountByEventId(_eventId);

      final commentCountFuture = preFetchCommentCount != null
          ? Future<int?>.value()
          : _commentsRepository.getCommentsCount(
              _eventId,
              rootAddressableId: _addressableId,
              includeVideoReplies: _includeVideoReplies,
            );

      // Fetch a fallback like count for blocs that were not seeded from the
      // feed payload. Addressable videos resolve the same filtered liker set as
      // the "Liked by" list; non-addressable videos still use relay COUNT,
      // whose results can include unrelated historical reactions.
      final likeCountFuture = _likesRepository.getLikeCount(
        _eventId,
        addressableId: _addressableId,
      );

      final results = await Future.wait([
        likeCountFuture,
        commentCountFuture,
        repostCountFuture,
      ]);

      final fetchedLikeCount = results[0];
      final fetchedCommentCount = results[1];
      final fetchedRepostCount = results[2];

      // #6022: floor the Nostr like count against the addressable relay
      // resolve so a stale/zero funnelcake seed can be raised by the cleaner
      // distinct-liker count, but never lowered. Addressable-only — the
      // non-addressable getLikeCount is a raw, unfiltered tally that must not
      // raise the count. originalLikes (archival) is kept out of the floor so
      // it can't mask newly resolved Nostr likes.
      final likeCount = _addressableId != null && fetchedLikeCount != null
          ? math.max(
              preFetchLikeBaseline ?? 0,
              (_archivedLikeCount ?? 0) + fetchedLikeCount,
            )
          : preFetchLikeBaseline ?? fetchedLikeCount;
      final commentCount = preFetchCommentCount ?? fetchedCommentCount;
      final repostCount = preFetchRepostBaseline ?? fetchedRepostCount;

      // A total equal to the count on screen is taken to include the like
      // still being published, so that like isn't added a second time.
      if (_likePendingDelta <= 0 || likeCount != state.likeCount) {
        _mergeLikeServerBaseline(likeCount);
      }
      _mergeRepostServerBaseline(repostCount);

      final nextLikeCount = _applyDelta(_likeServerBaseline, _likeTotalDelta);
      final nextRepostCount = _applyDelta(
        _repostServerBaseline,
        _repostTotalDelta,
      );
      final nextCommentCount = state.commentCount == preFetchCommentCount
          ? commentCount
          : null;

      emit(
        state.copyWith(
          status: VideoInteractionsStatus.success,
          isLiked: state.isLiked == preFetchIsLiked ? isLiked : null,
          likeCount: nextLikeCount,
          isReposted: state.isReposted == preFetchIsReposted
              ? isReposted
              : null,
          repostCount: nextRepostCount,
          commentCount: nextCommentCount,
        ),
      );

      final isRelayReadyNow = _isRelayReady?.call() ?? true;
      final hadInconclusiveCounts =
          fetchedLikeCount == null ||
          (preFetchCommentCount == null && fetchedCommentCount == null) ||
          (preFetchRepostBaseline == null && fetchedRepostCount == null);
      if (!isRelayRecovery &&
          !_hasRetriedAfterRelayReady &&
          hadInconclusiveCounts &&
          (!wasRelayReady || !isRelayReadyNow)) {
        _scheduleRelayRecovery(relayReadyNow: isRelayReadyNow);
      }
    } catch (e, stackTrace) {
      Log.error(
        'VideoInteractionsBloc: Failed to fetch for $_eventId - $e',
        name: 'VideoInteractionsBloc',
        category: LogCategory.system,
      );
      addError(e, stackTrace);

      // Still mark as success if we have partial data
      // The UI can handle null counts gracefully
      emit(state.copyWith(status: VideoInteractionsStatus.success));

      final isRelayReadyNow = _isRelayReady?.call() ?? true;
      if (!isRelayRecovery &&
          !_hasRetriedAfterRelayReady &&
          (!wasRelayReady || !isRelayReadyNow)) {
        _scheduleRelayRecovery(relayReadyNow: isRelayReadyNow);
      }
    }
  }

  void _scheduleRelayRecovery({required bool relayReadyNow}) {
    if (isClosed || _hasRetriedAfterRelayReady) return;
    if (relayReadyNow) {
      _hasRetriedAfterRelayReady = true;
      add(const _VideoInteractionsRelayRecoveryRequested());
      return;
    }
    final streamFactory = _relayReadyStream;
    if (streamFactory == null || _relayRecoverySubscription != null) return;
    _relayRecoverySubscription = streamFactory().listen((ready) {
      if (!ready || isClosed || _hasRetriedAfterRelayReady) return;
      _hasRetriedAfterRelayReady = true;
      unawaited(_relayRecoverySubscription?.cancel());
      _relayRecoverySubscription = null;
      add(const _VideoInteractionsRelayRecoveryRequested());
    });
  }

  /// Handle like toggle request.
  ///
  /// Emits the optimistic state (flipped [isLiked] + adjusted [likeCount])
  /// and returns immediately — the publish itself runs fire-and-forget via
  /// [_publishLike]. The handler intentionally does not await the publish
  /// so that a slow network on this video never blocks taps on subsequent
  /// videos (different videos use different bloc instances; this just keeps
  /// each instance's event queue free of long-running work).
  ///
  /// When the publish settles, [_publishLike] dispatches a
  /// [_VideoInteractionsLikeSettled] event and reconciliation happens in
  /// [_onLikeSettled] with a fresh [Emitter].
  Future<void> _onLikeToggled(
    VideoInteractionsLikeToggled event,
    Emitter<VideoInteractionsState> emit,
  ) async {
    final revision = ++_likeToggleRevision;
    final wasLiked = state.isLiked;
    final wasPendingDelta = _likePendingDelta;
    final baseline = _baselineCovering(
      _currentLikeBaseline(),
      _likeTotalDelta,
    );
    _likeServerBaseline = baseline;
    final optimisticLiked = !wasLiked;
    _likePendingDelta = wasPendingDelta + (optimisticLiked ? 1 : -1);

    emit(
      state.copyWith(
        isLiked: optimisticLiked,
        // copyWith treats null as "no change", so when the count hasn't
        // been fetched yet we leave it null (don't synthesize a 0).
        likeCount: _applyDelta(baseline, _likeTotalDelta),
      ),
    );

    unawaited(
      _publishLike(
        optimisticLiked: optimisticLiked,
        wasLiked: wasLiked,
        wasPendingDelta: wasPendingDelta,
        revision: revision,
      ),
    );
  }

  Future<void> _publishLike({
    required bool optimisticLiked,
    required bool wasLiked,
    required int wasPendingDelta,
    required int revision,
  }) async {
    _LikeSettleOutcome outcome;
    try {
      // Pass addressable ID and target kind for proper a-tag tagging
      final isNowLiked = await _likesRepository.toggleLike(
        eventId: _eventId,
        authorPubkey: _authorPubkey,
        addressableId: _addressableId,
        targetKind: _likeTargetKind,
      );
      outcome = isNowLiked == optimisticLiked
          ? _LikeSettleConfirmed(isLiked: isNowLiked)
          : _LikeSettleOutOfBand(actualIsLiked: isNowLiked);
    } on AlreadyLikedException {
      outcome = const _LikeSettleAlready();
    } on NotLikedException {
      outcome = const _LikeSettleNotLiked();
    } on LikeAccountRestrictedException {
      outcome = _LikeSettleRestricted(wasLiked: wasLiked);
    } catch (e, stackTrace) {
      Log.error(
        'VideoInteractionsBloc: Like toggle failed for $_eventId - $e',
        name: 'VideoInteractionsBloc',
        category: LogCategory.system,
      );
      // Guarded for symmetry with the sibling add() below: _publishLike
      // runs fire-and-forget via unawaited() and post-close addError
      // throws StateError.
      if (!isClosed) {
        addError(
          Reportable(e, context: VideoInteractionsReportableSites.publishLike),
          stackTrace,
        );
      }
      outcome = _LikeSettleFailed(wasLiked: wasLiked);
    }

    if (isClosed) return;
    add(
      _VideoInteractionsLikeSettled(
        outcome: outcome,
        wasPendingDelta: wasPendingDelta,
        revision: revision,
      ),
    );
  }

  void _onLikeSettled(
    _VideoInteractionsLikeSettled event,
    Emitter<VideoInteractionsState> emit,
  ) {
    if (event.revision != _likeToggleRevision) return;
    switch (event.outcome) {
      case _LikeSettleConfirmed(:final isLiked):
        _likeConfirmedDelta += _likePendingDelta;
        _likePendingDelta = 0;
        if (isLiked) {
          unawaited(
            _consumptionAnalytics.reactionSent(
              targetVideoId: _eventId,
            ),
          );
        } else {
          _consumptionAnalytics.reactionRetracted(targetVideoId: _eventId);
        }
        // Optimistic emit already matches the publish result; no-op.
        return;
      case _LikeSettleOutOfBand(:final actualIsLiked):
        // Another device flipped it mid-tap. Reconcile from the pre-tap
        // delta against the latest server baseline so hydrated counts survive
        // and the count doesn't double-adjust.
        _likeConfirmedDelta += event.wasPendingDelta + (actualIsLiked ? 1 : -1);
        _likePendingDelta = 0;
        emit(
          state.copyWith(
            isLiked: actualIsLiked,
            likeCount: _applyDelta(_likeServerBaseline, _likeTotalDelta),
          ),
        );
      case _LikeSettleAlready():
        _likePendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isLiked: true,
            likeCount: _applyDelta(_likeServerBaseline, _likeTotalDelta),
          ),
        );
      case _LikeSettleNotLiked():
        _likePendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isLiked: false,
            likeCount: _applyDelta(_likeServerBaseline, _likeTotalDelta),
          ),
        );
      case _LikeSettleFailed(:final wasLiked):
        _likePendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isLiked: wasLiked,
            likeCount: _applyDelta(_likeServerBaseline, _likeTotalDelta),
          ),
        );
      case _LikeSettleRestricted(:final wasLiked):
        _likePendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isLiked: wasLiked,
            likeCount: _applyDelta(_likeServerBaseline, _likeTotalDelta),
            accountRestrictionRevision: state.accountRestrictionRevision + 1,
          ),
        );
    }
  }

  /// Applies a signed local toggle [delta] to a possibly-null server
  /// [baseline] with a zero floor.
  ///
  /// Returns null when [baseline] is null so callers can pass the result to
  /// [VideoInteractionsState.copyWith] without overwriting an unset count.
  static int? _applyDelta(int? baseline, int delta) {
    if (baseline == null) return null;
    final raw = baseline + delta;
    return raw < 0 ? 0 : raw;
  }

  /// Raises a stale [baseline] so that adding [delta] doesn't go below 0. The
  /// count on screen stops at 0, so the next tap has to start from there.
  static int? _baselineCovering(int? baseline, int delta) =>
      baseline == null ? null : math.max(baseline, -delta);

  int? _currentLikeBaseline() =>
      _likeServerBaseline ?? (_likeTotalDelta == 0 ? state.likeCount : null);

  int? _currentRepostBaseline() =>
      _repostServerBaseline ??
      (_repostTotalDelta == 0 ? state.repostCount : null);

  void _mergeLikeServerBaseline(int? incoming) {
    if (incoming == null) return;
    final current = _currentLikeBaseline();
    final nextBaseline = _mergeIncomingServerCount(current, incoming)!;
    // A total that reaches the old baseline plus the viewer's confirmed like
    // is taken to include it, so the delta is dropped instead of counted twice.
    if (_likeConfirmedDelta > 0 &&
        ((current != null && incoming >= current + _likeConfirmedDelta) ||
            (current == null && incoming > 0))) {
      _likeConfirmedDelta = 0;
    }
    _likeServerBaseline = nextBaseline;
  }

  void _mergeRepostServerBaseline(int? incoming) {
    if (incoming == null) return;
    final current = _currentRepostBaseline();
    final nextBaseline = _mergeIncomingServerCount(current, incoming)!;
    if (_repostConfirmedDelta > 0 &&
        ((current != null && incoming >= current + _repostConfirmedDelta) ||
            (current == null && incoming > 0))) {
      _repostConfirmedDelta = 0;
    }
    _repostServerBaseline = nextBaseline;
  }

  /// Handle repost toggle request.
  ///
  /// Mirrors [_onLikeToggled]: emits the optimistic state and returns
  /// immediately, scheduling the publish via [_publishRepost]. When the
  /// publish settles, [_publishRepost] dispatches a
  /// [_VideoInteractionsRepostSettled] event for reconciliation in
  /// [_onRepostSettled].
  Future<void> _onRepostToggled(
    VideoInteractionsRepostToggled event,
    Emitter<VideoInteractionsState> emit,
  ) async {
    // Cannot repost non-addressable events (missing d-tag).
    final addressableId = _addressableId;
    if (addressableId == null) {
      Log.warning(
        'VideoInteractionsBloc: Cannot repost - no addressable ID for '
        '$_eventId',
        name: 'VideoInteractionsBloc',
        category: LogCategory.system,
      );
      return;
    }

    final wasReposted = state.isReposted;
    final wasPendingDelta = _repostPendingDelta;
    final baseline = _baselineCovering(
      _currentRepostBaseline(),
      _repostTotalDelta,
    );
    _repostServerBaseline = baseline;
    final optimisticReposted = !wasReposted;
    _repostPendingDelta = wasPendingDelta + (optimisticReposted ? 1 : -1);
    final revision = ++_repostToggleRevision;

    emit(
      state.copyWith(
        isReposted: optimisticReposted,
        repostCount: _applyDelta(baseline, _repostTotalDelta),
      ),
    );

    unawaited(
      _publishRepost(
        addressableId: addressableId,
        optimisticReposted: optimisticReposted,
        wasReposted: wasReposted,
        wasPendingDelta: wasPendingDelta,
        revision: revision,
      ),
    );
  }

  Future<void> _publishRepost({
    required String addressableId,
    required bool optimisticReposted,
    required bool wasReposted,
    required int wasPendingDelta,
    required int revision,
  }) async {
    _RepostSettleOutcome outcome;
    try {
      final isNowReposted = await _repostsRepository.toggleRepost(
        addressableId: addressableId,
        originalAuthorPubkey: _authorPubkey,
        eventId: _eventId,
      );
      outcome = isNowReposted == optimisticReposted
          ? const _RepostSettleConfirmed()
          : _RepostSettleOutOfBand(actualIsReposted: isNowReposted);
    } on AlreadyRepostedException {
      outcome = const _RepostSettleAlready();
    } on NotRepostedException {
      outcome = const _RepostSettleNotReposted();
    } catch (e, stackTrace) {
      Log.error(
        'VideoInteractionsBloc: Repost toggle failed for $_eventId - $e',
        name: 'VideoInteractionsBloc',
        category: LogCategory.system,
      );
      // Guarded for symmetry with the sibling add() below: _publishRepost
      // runs fire-and-forget via unawaited() and post-close addError
      // throws StateError.
      if (!isClosed) {
        addError(
          Reportable(
            e,
            context: VideoInteractionsReportableSites.publishRepost,
          ),
          stackTrace,
        );
      }
      outcome = _RepostSettleFailed(wasReposted: wasReposted);
    }

    if (isClosed) return;
    add(
      _VideoInteractionsRepostSettled(
        outcome: outcome,
        wasPendingDelta: wasPendingDelta,
        revision: revision,
      ),
    );
  }

  void _onRepostSettled(
    _VideoInteractionsRepostSettled event,
    Emitter<VideoInteractionsState> emit,
  ) {
    if (event.revision != _repostToggleRevision) return;
    switch (event.outcome) {
      case _RepostSettleConfirmed():
        _repostConfirmedDelta += _repostPendingDelta;
        _repostPendingDelta = 0;
        return;
      case _RepostSettleOutOfBand(:final actualIsReposted):
        _repostConfirmedDelta +=
            event.wasPendingDelta + (actualIsReposted ? 1 : -1);
        _repostPendingDelta = 0;
        emit(
          state.copyWith(
            isReposted: actualIsReposted,
            repostCount: _applyDelta(_repostServerBaseline, _repostTotalDelta),
          ),
        );
      case _RepostSettleAlready():
        _repostPendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isReposted: true,
            repostCount: _applyDelta(_repostServerBaseline, _repostTotalDelta),
          ),
        );
      case _RepostSettleNotReposted():
        _repostPendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isReposted: false,
            repostCount: _applyDelta(_repostServerBaseline, _repostTotalDelta),
          ),
        );
      case _RepostSettleFailed(:final wasReposted):
        _repostPendingDelta = event.wasPendingDelta;
        emit(
          state.copyWith(
            isReposted: wasReposted,
            repostCount: _applyDelta(_repostServerBaseline, _repostTotalDelta),
          ),
        );
    }
  }

  void _onCommentCountUpdated(
    VideoInteractionsCommentCountUpdated event,
    Emitter<VideoInteractionsState> emit,
  ) {
    // Only update the BLoC's own display state. Repository cache coherence is
    // handled automatically by CommentsRepository.loadComments(), which updates
    // _commentCountCache with the authoritative count on every full load.
    emit(state.copyWith(commentCount: event.commentCount));
  }

  static int? _mergeIncomingServerCount(int? current, int? incoming) {
    if (incoming == null) return current;
    if (current == null) return incoming;
    return math.max(current, incoming);
  }

  void _onServerCountsSynced(
    VideoInteractionsServerCountsSynced event,
    Emitter<VideoInteractionsState> emit,
  ) {
    _mergeLikeServerBaseline(event.likeCount);
    final nextLikeCount = _applyDelta(_likeServerBaseline, _likeTotalDelta);

    final nextCommentCount = _mergeIncomingServerCount(
      state.commentCount,
      event.commentCount,
    );

    _mergeRepostServerBaseline(event.repostCount);
    final nextRepostCount = _applyDelta(
      _repostServerBaseline,
      _repostTotalDelta,
    );

    if (nextLikeCount == state.likeCount &&
        nextCommentCount == state.commentCount &&
        nextRepostCount == state.repostCount) {
      return;
    }

    emit(
      state.copyWith(
        likeCount: nextLikeCount,
        commentCount: nextCommentCount,
        repostCount: nextRepostCount,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _relayRecoverySubscription?.cancel();
    _relayRecoverySubscription = null;
    return super.close();
  }
}
