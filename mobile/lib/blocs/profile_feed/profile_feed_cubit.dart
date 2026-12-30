// ABOUTME: Bloc backing a single author's profile/video feed.
// ABOUTME: Composes REST via videos_repository.getAuthorFeed and subscribes to
// ABOUTME: VideoEventService for the realtime/optimistic half (the repo is
// ABOUTME: Flutter/VES-free). Replaces the legacy profile_feed_provider.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show ReadScope;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_enrichment_merge.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_pin_overlay.dart';
import 'package:openvine/blocs/profile_feed/profile_video_metadata_cache.dart';
import 'package:openvine/blocs/profile_feed/profile_video_snapshot_cache.dart';
import 'package:openvine/blocs/profile_shared/profile_tab_sync_completion.dart';
import 'package:openvine/blocs/profile_shared/profile_video_snapshot.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:videos_repository/videos_repository.dart';

part 'profile_feed_event.dart';
part 'profile_feed_state.dart';

/// Audits an event stream, then processes the survivors sequentially.
///
/// Used for [ProfileFeedRelaySnapshotChanged]: the cubit listens to the
/// app-wide [VideoEventService], so a single profile pays a snapshot
/// reconciliation for *every* global relay event — even ones for other
/// feeds. Auditing collapses those bursts so a high-video-count author's
/// profile recomputes its (O(videos)) snapshot at most once per window
/// rather than hundreds of times during streaming. Unlike `debounce`,
/// `audit` cannot be starved by sustained sub-window traffic from other
/// feeds — it still emits the latest snapshot once per window.
EventTransformer<E> _auditSequential<E>(Duration duration) {
  return (events, mapper) =>
      sequential<E>().call(events.audit(duration), mapper);
}

/// Enriches REST-sourced videos with their full Nostr tag set. Injected so the
/// cubit stays decoupled from `NostrClient` / the enrichment util and testable.
typedef EnrichVideos = Future<List<VideoEvent>> Function(
  List<VideoEvent> videos,
);

/// Bloc backing a single author's profile feed.
///
/// Cold load + pagination come from `videos_repository.getAuthorFeed` (REST-
/// source composition); the relay/realtime half (snapshot, optimistic add,
/// tombstones, live updates) is owned here over [VideoEventService]. Filtering
/// is applied on **every** emit so a block/unblock reflects without a re-fetch
/// (#4782).
///
/// It extends [Bloc] (not [Cubit]) only so `droppable()` can guard pagination.
class ProfileFeedCubit extends Bloc<ProfileFeedEvent, ProfileFeedState> {
  ProfileFeedCubit({
    required String authorPubkey,
    required VideosRepository videosRepository,
    required VideoEventService videoEventService,
    required ProfilePinsRepository profilePinsRepository,
    required EnrichVideos enrichVideos,
    Stream<void> retryTriggers = const Stream<void>.empty(),
    ScreenLoadTelemetry? loadTelemetry,
  }) : _authorPubkey = authorPubkey,
       _videosRepository = videosRepository,
       _videoEventService = videoEventService,
       _pinsRepository = profilePinsRepository,
       _enrichVideos = enrichVideos,
       _loadTelemetry = loadTelemetry,
       super(const ProfileFeedState()) {
    on<ProfileFeedStarted>(_onStarted, transformer: sequential());
    on<ProfileFeedLoadMoreRequested>(_onLoadMore, transformer: droppable());
    on<ProfileFeedRefreshRequested>(_onRefresh, transformer: restartable());
    on<ProfileFeedRetryRequested>(_onRetry, transformer: droppable());
    on<ProfileFeedFiltersChanged>(_onFiltersChanged, transformer: sequential());
    // Audited: the cubit listens to the app-wide [VideoEventService], so a
    // streaming relay — including this author's whole backlog, delivered as
    // individual live "new video" notifications — would otherwise reconcile
    // the O(videos) snapshot (and rebuild the grid) once per event. The audit
    // window coalesces bursts into a single reconciliation that reads the full
    // author set via [_relayVideosSnapshot], without starving under sustained
    // traffic. This is the sole realtime add path; there is no separate
    // per-video handler (the snapshot is always a superset of any single new
    // video, which is in the author bucket before the notification fires).
    on<ProfileFeedRelaySnapshotChanged>(
      _onRelaySnapshot,
      transformer: _auditSequential(relaySnapshotAudit),
    );
    on<ProfileFeedVideoUpdated>(_onVideoUpdated, transformer: restartable());
    on<ProfileFeedEnrichmentReady>(
      _onEnrichmentReady,
      transformer: sequential(),
    );
    on<ProfileFeedPinsChanged>(_onPinsChanged, transformer: sequential());
    on<ProfileFeedPinnedVideosLoaded>(
      _onPinnedVideosLoaded,
      transformer: sequential(),
    );
    on<ProfileFeedPinsReloadRequested>(
      _onPinsReloadRequested,
      transformer: sequential(),
    );
    on<ProfileFeedPinMutation>(
      _onPinMutation,
      transformer: sequential(),
    );

    _registerRealtimeListeners();
    _retryTriggerSubscription = retryTriggers.listen(
      (_) => addIfOpen(const ProfileFeedRetryRequested()),
    );
    add(const ProfileFeedStarted());
  }

  /// Audit window for coalescing [ProfileFeedRelaySnapshotChanged] bursts. The
  /// cubit listens to the app-wide [VideoEventService], so unrelated feeds'
  /// relay traffic would otherwise trigger a full snapshot reconciliation per
  /// event — multi-second jank on profiles with many videos. See
  /// [_auditSequential].
  @visibleForTesting
  static Duration relaySnapshotAudit = const Duration(milliseconds: 250);

  /// Debounce window for persisting the Videos-tab snapshot. The snapshot
  /// contains full [VideoEvent] payloads, so serializing it on every emit during
  /// relay/enrichment bursts is unnecessary main-isolate work.
  @visibleForTesting
  static Duration snapshotPersistDebounce = const Duration(milliseconds: 250);

  final String _authorPubkey;
  final VideosRepository _videosRepository;
  final VideoEventService _videoEventService;
  final ProfilePinsRepository _pinsRepository;
  final EnrichVideos _enrichVideos;

  /// Times the profile until its Videos tab shows; null where unmeasured.
  final ScreenLoadTelemetry? _loadTelemetry;

  /// Best-effort stale-while-revalidate persistence for the Videos tab.
  late final ProfileVideoSnapshotCache _snapshotCache =
      ProfileVideoSnapshotCache(_authorPubkey);

  /// Accumulated **unfiltered** source list (REST + relay). Not UI state — it's
  /// the source [ProfileFeedFiltersChanged] re-filters in place without a
  /// re-fetch. Same source-cache category as the injected dependencies.
  List<VideoEvent> _unfilteredVideos = const [];

  // Relay videos are filtered before the seed is merged into a page. Keep
  // only the explanation when that leaves no videos to merge.
  final _relayHiddenReasons = <FeedHiddenReason>{};

  /// Whether the API has answered a refresh since the saved list was restored,
  /// so that the first page requested for that list is an older one.
  bool _apiRefreshed = false;

  /// When the newest video the API has listed was signed: no video is missing
  /// from the list between it and [ProfileFeedState.nextBefore].
  int? _newestListed;

  /// How often a refresh has replaced the list, or a revalidation has dropped a
  /// video from it. A page asked for before the last one can hold a video that
  /// was deleted since, also when the list goes on at the same position.
  int _refreshes = 0;

  /// Backfill cache for engagement counts, used on the Nostr-fallback loadMore
  /// branch where there is no REST hydration.
  final ProfileVideoMetadataCache _metadataCache = ProfileVideoMetadataCache();

  /// The author's pin list in stored order. Source state, like
  /// [_unfilteredVideos]: [_applyFeedFilters] overlays it on every emit.
  List<String> _pinnedCoordinates = const [];

  /// Whether [_pinnedCoordinates] came from the cache, the relays or a pin
  /// mutation, rather than standing in from the API's index. Only a read
  /// list can end a pin check [ProfileFeedPinCheck.complete].
  bool _pinListRead = false;

  /// Pinned videos held apart from the loaded feed window: looked up because
  /// they sit outside it (an old video pinned to the front), sent by the API,
  /// or copied from the window before it is replaced. Keyed by coordinate;
  /// a copy in [_unfilteredVideos] takes precedence over one held here.
  final Map<String, VideoEvent> _resolvedPinnedVideos = {};

  /// True while a cold-load fetch is in flight (lifecycle bookkeeping; the
  /// observable result is [ProfileFeedState.isInitialLoad]). Only the load
  /// settling clears it: every REST call has its own time budget, so a fixed
  /// ceiling here would only show "No videos yet" before REST answers (#9773).
  bool _initialLoadPending = false;
  Timer? _snapshotPersistTimer;
  ProfileVideoSnapshot? _pendingSnapshot;

  /// Signals that a failed load, or a pin check that ended incomplete, is
  /// worth retrying now (a relay reconnecting, the network or the app coming
  /// back); see [ProfileFeedRetryRequested].
  late final StreamSubscription<void> _retryTriggerSubscription;

  VoidCallback? _removeChangeListener;
  VoidCallback? _unregisterUpdate;

  // ---------------------------------------------------------------------------
  // Realtime wiring
  // ---------------------------------------------------------------------------

  void _registerRealtimeListeners() {
    _videoEventService.addProfileViewer(_authorPubkey, this);

    void onChanged() {
      if (!isClosed) add(const ProfileFeedRelaySnapshotChanged());
    }

    _videoEventService.addListener(onChanged);
    _removeChangeListener = () => _videoEventService.removeListener(onChanged);

    _unregisterUpdate = _videoEventService.addVideoUpdateListener((updated) {
      if (updated.pubkey == _authorPubkey && !isClosed) {
        add(const ProfileFeedVideoUpdated());
      }
    });
  }

  Future<void> _subscribe() async {
    // An event that was still queued can run after close, which ended the
    // request.
    if (isClosed) return;
    try {
      await _videoEventService.subscribeToUserVideos(_authorPubkey);
    } on Object {
      // Non-fatal: the realtime listeners and REST still populate the feed.
    }
  }

  // ---------------------------------------------------------------------------
  // Cold load + refresh
  // ---------------------------------------------------------------------------

  Future<void> _onStarted(
    ProfileFeedStarted event,
    Emitter<ProfileFeedState> emit,
  ) async {
    _loadTelemetry?.start();
    emit(state.copyWith(status: ProfileFeedStatus.loading));

    final relaySeed = _relayVideosSnapshot();

    // Stale-while-revalidate: a persisted snapshot restores the full
    // scrolled-through window + REST position instantly, so reopening a profile
    // does not re-paginate from the relay (#5279 extended to the Videos tab).
    // The cached pin list is read alongside it so the first emit already
    // leads with the pinned videos instead of reordering a frame later.
    final (cached, cachedPins) = await (
      _snapshotCache.read(),
      _pinsRepository.readCached(_authorPubkey),
    ).wait;
    if (isClosed) return;
    if (cachedPins != null) {
      _pinnedCoordinates = cachedPins;
      _pinListRead = true;
    }
    unawaited(_revalidatePins(cachedPins));
    unawaited(_loadPinnedVideosFromApi(seedList: cachedPins == null));
    if (cached != null && cached.videos.isNotEmpty) {
      await _restoreFromCache(emit, cached: cached, relaySeed: relaySeed);
      return;
    }

    // Cold open — no cache to serve.
    if (relaySeed.isEmpty) {
      _beginInitialLoadTracking();
    }
    _unfilteredVideos = relaySeed;
    unawaited(_subscribe());

    emit(
      _applyFeedFilters(relaySeed).copyWith(
        status: ProfileFeedStatus.ready,
        // The cached list already ordered `videos`, so it has to reach state
        // on the same emit: ProfileFeedPinsChanged is still queued behind
        // this handler, and until it lands `isPinned` would contradict what
        // the grid is already showing.
        pinnedCoordinates: _pinnedCoordinates,
        hasMoreContent:
            relaySeed.length >= AppConstants.hasMoreContentThreshold,
        isInitialLoad: relaySeed.isEmpty,
        isFetchingTotalCount: true,
        lastUpdated: DateTime.now(),
      ),
    );

    // Persist before the network is consulted. Waiting for a successful REST
    // load means a user whose loads keep failing never accumulates a snapshot,
    // so the cache is empty for exactly the connections that need it most.
    if (relaySeed.isNotEmpty) _persistSnapshot();

    final result = await _loadFromRest(
      emit,
      relaySeed: relaySeed,
      mergeWithCurrent: false,
      skipCache: false,
    );

    if (!isClosed && result?.isFromCache == true) {
      await _doRefresh(emit, backfillInitialPage: true);
    } else if (!isClosed && result != null) {
      await _backfillInitialRestPage(emit);
    }
  }

  /// Serves the persisted snapshot immediately (full window + position), then
  /// revalidates the head in the background.
  ///
  /// The cached videos are merged with the current [relaySeed] so any realtime
  /// data already in [VideoEventService] (e.g. a just-published clip) shows on
  /// top of the restored window. [ProfileFeedState.nextBefore] /
  /// [ProfileFeedState.hasMoreContent] come straight from the snapshot so
  /// scrolling resumes where the user left off, unless [_revalidateHead] finds
  /// a gap above the window.
  Future<void> _restoreFromCache(
    Emitter<ProfileFeedState> emit, {
    required ProfileVideoSnapshot cached,
    required List<VideoEvent> relaySeed,
  }) async {
    final merged = _withoutTombstones(
      mergeProfileFeedVideoLists(relaySeed, cached.videos),
    );
    _apiRefreshed = false;
    _newestListed = cached.newestListed;
    _unfilteredVideos = merged;
    _metadataCache.cache(merged);
    unawaited(_subscribe());

    emit(
      _applyFeedFilters(merged).copyWith(
        status: ProfileFeedStatus.ready,
        pinnedCoordinates: _pinnedCoordinates,
        nextBefore: cached.nextBefore,
        totalVideoCount: cached.totalVideoCount,
        hasMoreContent: cached.hasMoreContent,
        isInitialLoad: false,
        isRefreshing: true,
        isFetchingTotalCount: cached.totalVideoCount == null,
        lastUpdated: DateTime.now(),
      ),
    );

    await _revalidateHead(emit, relaySeed: relaySeed);
  }

  /// Refreshes the head of a cache-restored feed: re-fetches the first REST
  /// page and merges it into the restored window.
  ///
  /// Videos older than the page stay, unless it is the whole list. Scrolling
  /// goes on at the restored position if the page reaches down to the window,
  /// and below the page if not, as after more new videos than a page holds.
  ///
  /// A list saved as finished goes on if the page has a next one, unless the
  /// page reaches the window and a total says that holds every video. A window
  /// without a position takes the API's, so the API decides where it ends.
  Future<void> _revalidateHead(
    Emitter<ProfileFeedState> emit, {
    required List<VideoEvent> relaySeed,
  }) async {
    try {
      final head = await _videosRepository.getAuthorFeed(
        authorPubkey: _authorPubkey,
        relaySeed: relaySeed,
        skipCache: true,
      );
      if (isClosed || _apiRefreshed) return;
      // Null: only the relays answered, and they do not list every video.
      final apiAnswered = head.hasMore != null;
      if (apiAnswered) _holdLoadedPinnedVideos();
      final stillListed = _withoutUnlisted(head);
      if (stillListed.length < _unfilteredVideos.length) _refreshes++;
      final merged = _withoutTombstones(
        mergeProfileFeedVideoLists(stillListed, head.videos),
      );
      _unfilteredVideos = merged;
      _metadataCache.cache(merged);
      final totalCount = head.totalCount;
      final keepsPosition = !apiAnswered || _reachesWindow(head);
      if (apiAnswered) _newestListed = head.newestListed;
      final goesOn =
          head.hasMore != false &&
          (state.hasMoreContent ||
              (head.nextBefore != null &&
                  // The window can still hold deleted videos, so a total says
                  // nothing about a gap above it.
                  (!keepsPosition ||
                      totalCount == null ||
                      merged.length < totalCount)));
      final position = keepsPosition ? state.nextBefore : null;
      emit(
        _applyFeedFilters(merged).copyWith(
          nextBefore: goesOn ? position ?? head.nextBefore : null,
          totalVideoCount: totalCount ?? state.totalVideoCount,
          hasMoreContent: goesOn,
          isRefreshing: false,
          isFetchingTotalCount: false,
          lastUpdated: DateTime.now(),
        ),
      );
      _enrichInBackground();
      _persistSnapshot();
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(state.copyWith(isRefreshing: false, isFetchingTotalCount: false));
    }
  }

  /// The loaded videos without the ones deleted since they were saved, which
  /// neither [head] nor a relay lists any more. If [head] has a next page, the
  /// older videos stay, because [head] cannot tell whether they still exist.
  List<VideoEvent> _withoutUnlisted(AuthorFeedResult head) {
    final from = head.hasMore == false ? 0 : head.nextBefore;
    if (from == null) return _unfilteredVideos;
    final listed = {
      for (final video in [...head.videos, ..._relayVideosSnapshot()])
        canonicalProfileFeedVideoKey(video),
    };
    return _unfilteredVideos
        .where(
          (v) =>
              v.nostrCreatedAt < from ||
              listed.contains(canonicalProfileFeedVideoKey(v)),
        )
        .toList();
  }

  /// Whether [head] goes down past the newest video the API had listed before,
  /// so that none is missing between them.
  ///
  /// The videos of the loaded list cannot tell: a relay may have sent some that
  /// were posted later, and missed others. [head] can stop partway through its
  /// last second, so it has to end below that video, not beside it.
  bool _reachesWindow(AuthorFeedResult head) {
    final nextBefore = head.nextBefore;
    final newestListed = _newestListed;
    return nextBefore != null &&
        newestListed != null &&
        nextBefore <= newestListed;
  }

  /// Refreshes the feed, completing
  /// [ProfileFeedRefreshRequested.completer] once the load has settled so the
  /// profile pull-to-refresh can release its indicator.
  ///
  /// Safe under `restartable()`: unlike `droppable()`, it invokes the handler
  /// for every event and only cancels the superseded one's emitter, so a
  /// refresh that loses the race still reaches this `finally`.
  Future<void> _onRefresh(
    ProfileFeedRefreshRequested event,
    Emitter<ProfileFeedState> emit,
  ) async {
    // Pulling to refresh is also how a creator asks after a pinned video
    // that shows no tile.
    if (state.pinCheck == ProfileFeedPinCheck.incomplete ||
        state.unavailablePinnedCoordinates.isNotEmpty) {
      _recheckPins(emit);
    }
    try {
      await _doRefresh(emit);
    } finally {
      completeProfileTabSync(event.completer);
    }
  }

  Future<void> _onRetry(
    ProfileFeedRetryRequested event,
    Emitter<ProfileFeedState> emit,
  ) async {
    final failed = state.status == ProfileFeedStatus.failure;
    // The cold load skipped its backfill when REST failed, and its relay pin
    // read may have failed with it. A pin check that missed a relay is worth
    // the same second look: the relay that was not there may be now.
    if (failed || state.pinCheck == ProfileFeedPinCheck.incomplete) {
      _recheckPins(emit);
    }
    if (!failed) return;
    await _doRefresh(emit, backfillInitialPage: true);
  }

  Future<void> _onVideoUpdated(
    ProfileFeedVideoUpdated event,
    Emitter<ProfileFeedState> emit,
  ) => _doRefresh(emit);

  Future<void> _doRefresh(
    Emitter<ProfileFeedState> emit, {
    bool backfillInitialPage = false,
  }) async {
    emit(
      state.copyWith(
        isRefreshing: true,
        isFetchingTotalCount: true,
      ),
    );
    final relaySeed = _relayVideosSnapshot();
    unawaited(_subscribe());
    await _loadFromRest(
      emit,
      relaySeed: relaySeed,
      mergeWithCurrent: false,
      skipCache: true,
    );
    if (backfillInitialPage && !isClosed) {
      await _backfillInitialRestPage(emit);
    }
  }

  Future<AuthorFeedResult?> _loadFromRest(
    Emitter<ProfileFeedState> emit, {
    required List<VideoEvent> relaySeed,
    required bool mergeWithCurrent,
    required bool skipCache,
  }) async {
    try {
      final result = await _videosRepository.getAuthorFeed(
        authorPubkey: _authorPubkey,
        relaySeed: relaySeed,
        skipCache: skipCache,
      );
      // Done: a newer refresh took over. This one could change the list but not
      // the position that goes with it.
      if (isClosed || emit.isDone) return null;
      _newestListed = result.newestListed;
      _applyRestPage(
        emit,
        pageVideos: result.videos,
        totalCount: result.totalCount,
        nextBefore: result.nextBefore,
        hasMore: result.hasMore,
        mergeWithCurrent: mergeWithCurrent,
      );
      _enrichInBackground();
      return result;
    } on Object catch (error, stackTrace) {
      if (isClosed) return null;
      addError(error, stackTrace);
      _completeInitialLoad();
      emit(
        state.copyWith(
          status: state.videos.isEmpty
              ? ProfileFeedStatus.failure
              : ProfileFeedStatus.ready,
          isInitialLoad: false,
          isRefreshing: false,
          isFetchingTotalCount: false,
        ),
      );
      return null;
    }
  }

  Future<void> _backfillInitialRestPage(Emitter<ProfileFeedState> emit) async {
    var targetCount = AppConstants.paginationBatchSize;
    final totalVideoCount = state.totalVideoCount;
    if (totalVideoCount != null && totalVideoCount < targetCount) {
      targetCount = totalVideoCount;
    }

    while (!isClosed &&
        !emit.isDone &&
        state.hasMoreContent &&
        state.nextBefore != null &&
        state.videos.length < targetCount) {
      final before = state.nextBefore;
      if (before == null) return;
      final refreshes = _refreshes;

      final beforeCount = state.videos.length;
      final AuthorFeedResult result;
      final List<VideoEvent> pageVideos;
      try {
        result = await _videosRepository.getAuthorFeed(
          authorPubkey: _authorPubkey,
          before: before,
        );
        if (isClosed) return;
        pageVideos = await _enrichPage(result.videos);
        if (isClosed) return;
      } on Object catch (error, stackTrace) {
        if (isClosed) return;
        addError(error, stackTrace);
        // The list this page belonged to is gone, and so is its failure.
        if (state.nextBefore != before || _refreshes != refreshes) {
          if (state.hasLoadMoreError) return;
          continue;
        }
        emit(state.copyWith(hasLoadMoreError: true));
        return;
      }
      // A refresh or another page has changed the list meanwhile.
      if (state.nextBefore != before || _refreshes != refreshes) {
        // The page the list goes on with has failed, and waits for a retry.
        if (state.hasLoadMoreError) return;
        continue;
      }

      if (pageVideos.isEmpty) {
        if (_isAdvancingRestPage(result, before)) {
          _applyRestPage(
            emit,
            pageVideos: const [],
            totalCount: result.totalCount,
            nextBefore: result.nextBefore,
            hasMore: result.hasMore,
            mergeWithCurrent: true,
          );
          continue;
        }
        emit(state.copyWith(hasMoreContent: false));
        return;
      }

      _applyRestPage(
        emit,
        pageVideos: pageVideos,
        totalCount: result.totalCount,
        nextBefore: result.nextBefore,
        hasMore: result.hasMore,
        mergeWithCurrent: true,
      );

      if (state.videos.length <= beforeCount && state.nextBefore == before) {
        return;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Load more (REST page or Nostr-fallback page)
  // ---------------------------------------------------------------------------

  Future<void> _onLoadMore(
    ProfileFeedLoadMoreRequested event,
    Emitter<ProfileFeedState> emit,
  ) async {
    if (!state.hasMoreContent) return;
    emit(state.copyWith(isLoadingMore: true, hasLoadMoreError: false));
    final before = state.nextBefore;
    final refreshes = _refreshes;

    try {
      if (before != null) {
        final result = await _videosRepository.getAuthorFeed(
          authorPubkey: _authorPubkey,
          before: before,
        );
        if (isClosed) return;
        final pageVideos = await _enrichPage(result.videos);
        if (isClosed) return;
        if (state.nextBefore != before || _refreshes != refreshes) {
          // A refresh or another page has changed the list meanwhile.
          emit(state.copyWith(isLoadingMore: false));
          return;
        }
        if (pageVideos.isEmpty) {
          if (_isAdvancingRestPage(result, before)) {
            _applyRestPage(
              emit,
              pageVideos: const [],
              totalCount: result.totalCount,
              nextBefore: result.nextBefore,
              hasMore: result.hasMore,
              mergeWithCurrent: true,
              endsLoadMore: true,
            );
            return;
          }
          emit(state.copyWith(hasMoreContent: false, isLoadingMore: false));
          return;
        }
        _applyRestPage(
          emit,
          pageVideos: pageVideos,
          totalCount: result.totalCount,
          nextBefore: result.nextBefore,
          // A page that names its own position as the next one would be asked
          // for again forever.
          hasMore: result.nextBefore == before ? false : result.hasMore,
          mergeWithCurrent: true,
          endsLoadMore: true,
        );
      } else {
        // Nostr-fallback pagination (no REST position). The cursor comes from
        // the source window, not the displayed sequence: a pinned video from
        // years ago leads the display and would otherwise drag `until` back
        // past every unseen page.
        final until = _unfilteredVideos.isEmpty
            ? null
            : _unfilteredVideos
                  .map((v) => v.nostrCreatedAt)
                  .reduce((a, b) => a < b ? a : b);
        final held = {
          for (final v in _unfilteredVideos) canonicalProfileFeedVideoKey(v),
        };
        final finished = await _readRelayPage(until: until);
        if (isClosed) return;

        // Merged in, because the relays send neither what only the API knows
        // nor every video already held.
        _unfilteredVideos = _withoutTombstones(
          mergeProfileFeedVideoLists(
            _unfilteredVideos,
            _metadataCache.apply(
              _videoEventService
                  .authorVideos(_authorPubkey)
                  .where((v) => !v.isRepost)
                  .toList(),
            ),
          ),
        );
        final foundOlder = _unfilteredVideos.any(
          (v) =>
              (until == null || v.nostrCreatedAt <= until) &&
              !held.contains(canonicalProfileFeedVideoKey(v)),
        );
        // copyWith over the live state: the API can have answered meanwhile.
        //
        // Until the API has answered, only relays that all finished without an
        // older video end the list.
        final relaysDecide = !_apiPagesList(state);
        emit(
          _applyFeedFilters(_unfilteredVideos).copyWith(
            hasMoreContent: relaysDecide
                ? foundOlder || !finished
                : state.hasMoreContent,
            isLoadingMore: false,
            hasLoadMoreError: relaysDecide && !foundOlder && !finished,
            lastUpdated: DateTime.now(),
          ),
        );
        _persistSnapshot();
      }
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(
        state.copyWith(
          isLoadingMore: false,
          // The failure of a page of a list replaced since says nothing, also
          // not that the page after it did not fail.
          hasLoadMoreError:
              (state.nextBefore == before && _refreshes == refreshes) ||
              state.hasLoadMoreError,
        ),
      );
    }
  }

  /// Reads the relays' page of videos signed at or before [until] and returns
  /// whether they finished it.
  ///
  /// Ends the read early once the API has answered, which then pages the list,
  /// or when this cubit closes.
  Future<bool> _readRelayPage({required int? until}) async {
    final scope = ReadScope();
    final apiAnswer = stream.listen(
      (state) {
        if (_apiPagesList(state)) scope.end();
      },
      onDone: scope.end,
    );
    try {
      return await scope.run(
        () => _videoEventService.queryHistoricalUserVideos(
          _authorPubkey,
          until: until,
        ),
      );
    } finally {
      unawaited(apiAnswer.cancel());
    }
  }

  /// Whether the API has said where the list goes on, or that it is complete.
  ///
  /// The second is only known with a total: a failed request also leaves a
  /// list without a position.
  static bool _apiPagesList(ProfileFeedState state) =>
      state.nextBefore != null ||
      (state.totalVideoCount != null && !state.hasMoreContent);

  Future<List<VideoEvent>> _enrichPage(List<VideoEvent> videos) async =>
      videos.isEmpty ? videos : _enrichVideos(videos);

  bool _isAdvancingRestPage(AuthorFeedResult result, int? previous) {
    final nextBefore = result.nextBefore;
    return result.hasMore == true &&
        nextBefore != null &&
        nextBefore != previous;
  }

  /// Shows an API page and goes on from its [nextBefore].
  ///
  /// Only a page that a load-more asked for ends the load-more
  /// ([endsLoadMore]): another one can be reading a relay page meanwhile.
  void _applyRestPage(
    Emitter<ProfileFeedState> emit, {
    required List<VideoEvent> pageVideos,
    required int? totalCount,
    required int? nextBefore,
    required bool? hasMore,
    required bool mergeWithCurrent,
    bool endsLoadMore = false,
  }) {
    _completeInitialLoad();
    if (!mergeWithCurrent) {
      _refreshes++;
      // Null: only the relays answered, and the first page can still come.
      if (hasMore != null) _apiRefreshed = true;
      _holdLoadedPinnedVideos();
    }
    final merged = mergeWithCurrent
        ? mergeProfileFeedVideoLists(_unfilteredVideos, pageVideos)
        : pageVideos;
    _unfilteredVideos = _withoutTombstones(merged);
    _metadataCache.cache(_unfilteredVideos);
    final filtered = _applyFeedFilters(_unfilteredVideos);

    emit(
      filtered.copyWith(
        status: ProfileFeedStatus.ready,
        hasMoreContent:
            hasMore ??
            pageVideos.length >= AppConstants.hasMoreContentThreshold,
        totalVideoCount: totalCount ?? state.totalVideoCount,
        nextBefore: nextBefore,
        isLoadingMore: !endsLoadMore && state.isLoadingMore,
        hasLoadMoreError: false,
        isRefreshing: false,
        isFetchingTotalCount: false,
        isInitialLoad: _shouldKeepInitialLoad(
          videosEmpty: filtered.videos.isEmpty,
        ),
        lastUpdated: DateTime.now(),
      ),
    );
    _persistSnapshot();
  }

  // ---------------------------------------------------------------------------
  // Background Nostr enrichment of the REST page (#3705)
  // ---------------------------------------------------------------------------

  void _enrichInBackground() {
    final snapshot = _unfilteredVideos;
    if (snapshot.isEmpty) return;
    final sourceKeys = {
      for (final v in snapshot) canonicalProfileFeedVideoKey(v),
    };
    unawaited(
      _enrichVideos(snapshot)
          .then((enriched) {
            if (isClosed || identical(enriched, snapshot)) return;
            add(
              ProfileFeedEnrichmentReady(
                enriched: enriched,
                sourceKeys: sourceKeys,
              ),
            );
          })
          .catchError((Object error, StackTrace stackTrace) {
            if (!isClosed) addError(error, stackTrace);
          }),
    );
  }

  void _onEnrichmentReady(
    ProfileFeedEnrichmentReady event,
    Emitter<ProfileFeedState> emit,
  ) {
    _unfilteredVideos = mergeProfileFeedEnrichment(
      current: _unfilteredVideos,
      sourceKeys: event.sourceKeys,
      incoming: event.enriched,
      removeTombstones: _withoutTombstones,
    );
    emit(
      _applyFeedFilters(_unfilteredVideos).copyWith(
        lastUpdated: DateTime.now(),
      ),
    );
    _persistSnapshot();
  }

  // ---------------------------------------------------------------------------
  // Realtime handlers
  // ---------------------------------------------------------------------------

  void _onRelaySnapshot(
    ProfileFeedRelaySnapshotChanged event,
    Emitter<ProfileFeedState> emit,
  ) {
    final snapshot = _relayVideosSnapshot();
    final merged = _withoutTombstones(
      mergeProfileFeedVideoLists(_unfilteredVideos, snapshot),
    );
    final filtered = _applyFeedFilters(merged);
    if (_sameVideoSequence(state.videos, filtered.videos) &&
        setEquals(state.hiddenReasons, filtered.hiddenReasons)) {
      return;
    }

    if (merged.isNotEmpty) _completeInitialLoad();
    _unfilteredVideos = merged;
    emit(
      filtered.copyWith(
        status: _statusShowing(filtered.videos),
        hasMoreContent: state.totalVideoCount != null
            ? state.hasMoreContent
            : merged.length >= AppConstants.hasMoreContentThreshold,
        isRefreshing: false,
        isInitialLoad: _shouldKeepInitialLoad(
          videosEmpty: filtered.videos.isEmpty,
        ),
        lastUpdated: DateTime.now(),
      ),
    );
    _persistSnapshot();
  }

  void _onFiltersChanged(
    ProfileFeedFiltersChanged event,
    Emitter<ProfileFeedState> emit,
  ) {
    // Re-filter in place over the cached source — no re-fetch, no re-key
    // (#4782). Equatable suppresses the emit when the filtered list is
    // unchanged.
    if (_unfilteredVideos.isEmpty && _relayHiddenReasons.isNotEmpty) {
      _unfilteredVideos = _relayVideosSnapshot();
    }
    final filtered = _applyFeedFilters(_unfilteredVideos);
    emit(filtered.copyWith(status: _statusShowing(filtered.videos)));
  }

  /// The status to emit alongside [videos]: [ProfileFeedStatus.failure] means
  /// a failed cold load left nothing to show, so videos arriving by another
  /// path end it.
  ProfileFeedStatus _statusShowing(List<VideoEvent> videos) =>
      state.status == ProfileFeedStatus.failure && videos.isNotEmpty
      ? ProfileFeedStatus.ready
      : state.status;

  // ---------------------------------------------------------------------------
  // Pinned videos (kind 10001)
  // ---------------------------------------------------------------------------

  /// Checks the pins again from the list already read, or from the relays
  /// alone when none was (a list standing in from the API does not count),
  /// showing the check as running meanwhile.
  void _recheckPins(Emitter<ProfileFeedState> emit) {
    emit(state.copyWith(pinCheck: ProfileFeedPinCheck.pending));
    unawaited(_revalidatePins(_pinListRead ? _pinnedCoordinates : null));
    unawaited(_loadPinnedVideosFromApi(seedList: true));
  }

  /// Asks the API for the author's pinned videos, which show without waiting
  /// for the relays. With [seedList], its pin list also stands in while no
  /// list from the cache or the relays has been applied. A failed request
  /// leaves everything to the relays.
  Future<void> _loadPinnedVideosFromApi({required bool seedList}) async {
    final ({List<String> coordinates, List<VideoEvent> videos})? pinned;
    try {
      pinned = await _videosRepository.getPinnedVideos(_authorPubkey);
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      return;
    }
    if (isClosed || pinned == null) return;
    add(
      ProfileFeedPinnedVideosLoaded(
        coordinates: pinned.coordinates,
        videos: pinned.videos,
        seedList: seedList,
      ),
    );
  }

  /// Keeps the API's pinned videos for their pins, then lets a pin that now
  /// shows a video drop out of [ProfileFeedState.unavailablePinnedCoordinates].
  /// A pin the API had no video for stays as it was: the API may not have
  /// indexed it, so only the relays decide that a pinned video is gone.
  void _onPinnedVideosLoaded(
    ProfileFeedPinnedVideosLoaded event,
    Emitter<ProfileFeedState> emit,
  ) {
    for (final video in event.videos) {
      final coordinate = video.divineAddress;
      if (coordinate != null) {
        _holdResolvedPinnedVideo(coordinate, video, fromApi: true);
      }
    }

    // The relay list only ever holds the author's own videos; the API's
    // index is held to the same rule.
    final coordinates = event.coordinates
        .where(
          (coordinate) => ProfilePinsRepository.isEligibleCoordinate(
            coordinate,
            owner: _authorPubkey,
          ),
        )
        .toList();
    if (event.seedList && coordinates.isNotEmpty) {
      add(ProfileFeedPinsChanged.provisional(coordinates));
    }
    if (_pinnedCoordinates.isEmpty) return;

    final showing = _pinsShowingAVideo();
    final everyPinShows = _pinnedCoordinates.every(showing.contains);
    emit(
      _applyFeedFilters(_unfilteredVideos).copyWith(
        unavailablePinnedCoordinates: state.unavailablePinnedCoordinates
            .where((coordinate) => !showing.contains(coordinate))
            .toList(),
        pinCheck:
            _pinListRead &&
                everyPinShows &&
                state.pinCheck == ProfileFeedPinCheck.incomplete
            ? ProfileFeedPinCheck.complete
            : state.pinCheck,
        // Videos compare by id, so without this a changed copy is not emitted.
        lastUpdated: DateTime.now(),
      ),
    );
  }

  /// Holds [video] for [coordinate] unless a newer revision is already held,
  /// whichever of the relays or the API answered first. Revisions compare by
  /// their signed timestamp, then the lower event id, as
  /// `mergeProfileFeedVideos` does: an edit keeps its `published_at`, so
  /// [VideoEvent.createdAt] cannot tell them apart.
  ///
  /// [video] can be a relay copy, which lacks the API's archive answer, so it
  /// takes over the one that is held. The API's answer about the pins
  /// ([fromApi]) replaces it.
  void _holdResolvedPinnedVideo(
    String coordinate,
    VideoEvent video, {
    bool fromApi = false,
  }) {
    final held = _resolvedPinnedVideos[coordinate];
    if (held == null ||
        video.nostrCreatedAt > held.nostrCreatedAt ||
        (video.nostrCreatedAt == held.nostrCreatedAt &&
            video.id.compareTo(held.id) <= 0)) {
      _resolvedPinnedVideos[coordinate] = held == null || fromApi
          ? video
          : mergeArchiveAnswer(video, held);
    }
  }

  /// Holds the loaded pinned videos before the window is replaced: the new one
  /// can omit pins from the old, including pins an in-progress check skipped
  /// because they were already loaded.
  void _holdLoadedPinnedVideos() {
    if (_pinnedCoordinates.isEmpty) return;
    for (final video in _unfilteredVideos) {
      final coordinate = video.divineAddress;
      if (coordinate != null && _pinnedCoordinates.contains(coordinate)) {
        _holdResolvedPinnedVideo(coordinate, video);
      }
    }
  }

  /// Nonexpired candidates for the pin check, with the window taking priority.
  Map<String, VideoEvent> _loadedPinCandidates() => {
    for (final entry in _resolvedPinnedVideos.entries)
      if (!entry.value.isExpired) entry.key: entry.value,
    for (final video in _unfilteredVideos)
      if (!video.isExpired) ?video.divineAddress: video,
  };

  /// The pins whose video is loaded and not known to be deleted.
  Set<String> _pinsShowingAVideo() {
    final loaded = _loadedPinCandidates();
    return {
      for (final coordinate in _pinnedCoordinates)
        if (loaded[coordinate] case final video?
            when !_videoEventService.isVideoEventKnownDeleted(video))
          coordinate,
    };
  }

  /// Resolves any [known] pin outside the loaded window, then re-reads the
  /// list from the relays. An inconclusive read keeps the [known] list.
  ///
  /// Every outcome ends in a [ProfileFeedPinsChanged] that settles
  /// [ProfileFeedState.pinCheck]: [known] when it has pins, the relay list
  /// when it differs, the known empty list, or
  /// [ProfileFeedPinsChanged.unreadable] when there is no list at all.
  Future<void> _revalidatePins(List<String>? known) async {
    if (known != null && known.isNotEmpty) {
      add(ProfileFeedPinsChanged(known));
    }
    List<String>? fresh;
    try {
      fresh = await _pinsRepository.fetch(_authorPubkey);
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
    }
    if (isClosed) return;
    if (fresh != null &&
        (known == null || known.isEmpty || !listEquals(fresh, known))) {
      add(ProfileFeedPinsChanged(fresh));
    } else if (known == null) {
      add(const ProfileFeedPinsChanged.unreadable());
    } else if (known.isEmpty) {
      add(ProfileFeedPinsChanged(known));
    }
  }

  Future<void> _onPinsChanged(
    ProfileFeedPinsChanged event,
    Emitter<ProfileFeedState> emit,
  ) async {
    if (event.provisional && _pinListRead) {
      // A list from the cache or the relays already stands.
      return;
    }
    final coordinates = event.coordinates;
    if (coordinates == null) {
      // Nothing to check against. An earlier list that was checked stands.
      if (state.pinCheck == ProfileFeedPinCheck.pending) {
        emit(state.copyWith(pinCheck: ProfileFeedPinCheck.incomplete));
      }
      return;
    }
    _adoptPinCoordinates(coordinates);
    _pinListRead = !event.provisional;
    emit(
      _applyFeedFilters(_unfilteredVideos).copyWith(
        pinnedCoordinates: coordinates,
        pinCheck: ProfileFeedPinCheck.pending,
      ),
    );
    await _resolveMissingPinnedVideos(emit);
  }

  void _adoptPinCoordinates(List<String> coordinates) {
    // A removed pin must resolve its current revision if it is added again.
    for (final coordinate in _pinnedCoordinates) {
      if (!coordinates.contains(coordinate)) {
        _resolvedPinnedVideos.remove(coordinate);
      }
    }
    _pinnedCoordinates = coordinates;
  }

  Future<void> _onPinsReloadRequested(
    ProfileFeedPinsReloadRequested event,
    Emitter<ProfileFeedState> emit,
  ) async {
    final cached = await _pinsRepository.readCached(_authorPubkey);
    if (isClosed) return;
    // A cached list is a read even when it matches the list standing in from
    // the API.
    if (cached != null &&
        (!_pinListRead || !listEquals(cached, _pinnedCoordinates))) {
      await _onPinsChanged(ProfileFeedPinsChanged(cached), emit);
    } else if (_pinnedCoordinates.isNotEmpty &&
        (state.pinCheck == ProfileFeedPinCheck.incomplete ||
            state.unavailablePinnedCoordinates.isNotEmpty)) {
      // The recovery page checked these pins on its own and cached what it
      // found, so a pin still showing no tile here may resolve now.
      await _onPinsChanged(
        _pinListRead
            ? ProfileFeedPinsChanged(_pinnedCoordinates)
            : ProfileFeedPinsChanged.provisional(_pinnedCoordinates),
        emit,
      );
    }
  }

  /// Fetches the pinned videos that neither the loaded window nor an earlier
  /// resolution holds, then re-derives the sequence so they take their place.
  /// Whatever still shows no video afterwards is offered for release.
  Future<void> _resolveMissingPinnedVideos(
    Emitter<ProfileFeedState> emit,
  ) async {
    final loaded = _loadedPinCandidates();
    final missing = _pinnedCoordinates
        .where((coordinate) => !loaded.containsKey(coordinate))
        .toList();

    var complete = true;
    if (missing.isNotEmpty) {
      try {
        final resolved = await _videosRepository.resolveVideosByAddressableIds(
          missing,
          cacheResults: true,
          includeFeedShape: false,
        );
        if (isClosed) return;
        complete = resolved.complete;
        for (final video in resolved.videos) {
          final coordinate = video.divineAddress;
          if (coordinate != null && missing.contains(coordinate)) {
            _holdResolvedPinnedVideo(coordinate, video);
          }
        }
        emit(_applyFeedFilters(_unfilteredVideos));
      } on Object catch (error, stackTrace) {
        if (isClosed) return;
        addError(error, stackTrace);
        // A failed resolution says nothing about which pins are gone.
        emit(state.copyWith(pinCheck: ProfileFeedPinCheck.incomplete));
        return;
      }
    }
    await _releaseDeletedPins(emit, complete: complete);
  }

  /// Frees the slots of pinned videos that show nothing: unresolved, or
  /// resolved to a version this device knows is deleted. The repository
  /// releases only what the relays confirm deleted, so a pin that merely
  /// failed to resolve this once stays put. A video deleted on Web, or whose
  /// quiet unpin after an in-app delete never landed, is cleaned up here on
  /// the next profile open instead of holding its slot for good (#9263).
  /// Quiet on every outcome: the owner did not ask for it by name.
  ///
  /// A pin this device knows is deleted is reported unavailable. A missing
  /// video is reported after a [complete] lookup for a pin from the cache or
  /// relay list, or when it is already reported. A slow or disconnected
  /// relay leaves unchecked pins for the next retry signal.
  Future<void> _releaseDeletedPins(
    Emitter<ProfileFeedState> emit, {
    required bool complete,
  }) async {
    final checked = _pinnedCoordinates;
    final loaded = _loadedPinCandidates();
    final candidates = <String>[];
    final unavailable = <String>[];
    final unconfirmed = <String>[];
    for (final coordinate in _pinnedCoordinates) {
      final video = loaded[coordinate];
      if (video != null) {
        if (!_videoEventService.isVideoEventKnownDeleted(video)) continue;
        unavailable.add(coordinate);
      } else if ((complete && _pinListRead) ||
          state.unavailablePinnedCoordinates.contains(coordinate)) {
        unavailable.add(coordinate);
      } else {
        unconfirmed.add(coordinate);
      }
      candidates.add(coordinate);
    }
    emit(
      state.copyWith(
        unavailablePinnedCoordinates: unavailable,
        pinCheck: _pinCheckLeaving(unconfirmed),
      ),
    );
    if (candidates.isEmpty) return;

    try {
      final released = await _pinsRepository.releaseDeleted(candidates);
      if (isClosed || released == null) return;
      _pinnedCoordinates = released;
      _pinListRead = true;
      _resolvedPinnedVideos.removeWhere(
        (coordinate, _) => !released.contains(coordinate),
      );
      // A pin may have found its video while the release was in flight.
      final showing = _pinsShowingAVideo();
      bool stillMissing(String coordinate) =>
          released.contains(coordinate) && !showing.contains(coordinate);
      final unchecked = released.any((c) => !checked.contains(c));
      emit(
        _applyFeedFilters(_unfilteredVideos).copyWith(
          pinnedCoordinates: released,
          unavailablePinnedCoordinates: unavailable
              .where(stillMissing)
              .toList(),
          pinCheck: unchecked
              ? ProfileFeedPinCheck.pending
              : _pinCheckLeaving(unconfirmed.where(stillMissing).toList()),
        ),
      );
      // The release re-read the list from the relays; a pin it brought that
      // this check never saw still needs its video looked up.
      if (unchecked) await _resolveMissingPinnedVideos(emit);
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
    }
  }

  /// The check's outcome when [unconfirmed] pins show no video yet were not
  /// confirmed missing. A list that only stands in from the API's index was
  /// not read, so its check is never complete.
  ProfileFeedPinCheck _pinCheckLeaving(List<String> unconfirmed) =>
      unconfirmed.isEmpty && _pinListRead
      ? ProfileFeedPinCheck.complete
      : ProfileFeedPinCheck.incomplete;

  Future<void> _onPinnedCoordinateRemoveRequested(
    ProfileFeedPinnedCoordinateRemoveRequested event,
    Emitter<ProfileFeedState> emit,
  ) async {
    final coordinate = event.coordinate;
    if (!state.unavailablePinnedCoordinates.contains(coordinate) ||
        !ProfilePinsRepository.isEligibleCoordinate(
          coordinate,
          owner: _authorPubkey,
        )) {
      return;
    }
    emit(
      state.copyWith(
        isPinMutationInFlight: true,
        unavailablePinFeedback: ProfileFeedUnavailablePinFeedback.none,
      ),
    );

    ProfilePinMutation result;
    try {
      result = await _pinsRepository.unpin(coordinate);
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      result = const ProfilePinMutation.failed(
        ProfilePinFailure.publishDidNotComplete,
      );
    }
    if (isClosed) return;

    final coordinates = result.coordinates;
    if (coordinates == null) {
      final isConnectionFailure =
          result.failure == ProfilePinFailure.couldNotReachRelays ||
          result.failure == ProfilePinFailure.timedOut;
      emit(
        state.copyWith(
          isPinMutationInFlight: false,
          unavailablePinFeedback: isConnectionFailure
              ? ProfileFeedUnavailablePinFeedback.connectionFailed
              : ProfileFeedUnavailablePinFeedback.failed,
        ),
      );
      return;
    }

    _adoptPinCoordinates(coordinates);
    _pinListRead = true;
    _resolvedPinnedVideos.remove(coordinate);
    emit(
      _applyFeedFilters(_unfilteredVideos).copyWith(
        pinnedCoordinates: coordinates,
        unavailablePinnedCoordinates: state.unavailablePinnedCoordinates
            .where((candidate) => candidate != coordinate)
            .toList(),
        isPinMutationInFlight: false,
        unavailablePinFeedback: ProfileFeedUnavailablePinFeedback.removed,
      ),
    );
  }

  Future<void> _onPinMutation(
    ProfileFeedPinMutation event,
    Emitter<ProfileFeedState> emit,
  ) async {
    switch (event) {
      case ProfileFeedPinMutationRequested():
        await _onPinMutationRequested(event, emit);
      case ProfileFeedPinnedCoordinateRemoveRequested():
        await _onPinnedCoordinateRemoveRequested(event, emit);
    }
  }

  Future<void> _onPinMutationRequested(
    ProfileFeedPinMutationRequested event,
    Emitter<ProfileFeedState> emit,
  ) async {
    final coordinate = event.video.divineAddress;
    if (coordinate == null ||
        !ProfilePinsRepository.isEligibleCoordinate(
          coordinate,
          owner: _authorPubkey,
        )) {
      return;
    }
    final isPin = event is ProfileFeedPinRequested;
    if (isPin && !state.isPinned(event.video) && !state.canPinMore) {
      // The sheet offers Pin at the cap so the tap can explain the limit;
      // the relay would only confirm what the local list already says.
      emit(state.copyWith(pinFeedback: ProfileFeedPinFeedback.none));
      emit(state.copyWith(pinFeedback: ProfileFeedPinFeedback.pinLimitReached));
      return;
    }
    // A quiet request never touches pinFeedback: no reset, no outcome.
    emit(
      state.copyWith(
        isPinMutationInFlight: true,
        pinFeedback: event.quiet ? null : ProfileFeedPinFeedback.none,
      ),
    );

    ProfilePinMutation result;
    try {
      result = isPin
          ? await _pinsRepository.pin(coordinate)
          : await _pinsRepository.unpin(coordinate);
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      result = const ProfilePinMutation.failed(
        ProfilePinFailure.publishDidNotComplete,
      );
    }
    if (isClosed) return;

    final coordinates = result.coordinates;
    if (coordinates == null) {
      emit(
        state.copyWith(
          isPinMutationInFlight: false,
          pinFeedback: event.quiet
              ? null
              : switch (result.failure) {
                  ProfilePinFailure.couldNotReachRelays ||
                  ProfilePinFailure.timedOut =>
                    ProfileFeedPinFeedback.pinConnectionFailed,
                  ProfilePinFailure.limitReached =>
                    isPin
                        ? ProfileFeedPinFeedback.pinLimitReached
                        : ProfileFeedPinFeedback.unpinFailed,
                  ProfilePinFailure.notAuthenticated ||
                  ProfilePinFailure.publishDidNotComplete =>
                    isPin
                        ? ProfileFeedPinFeedback.pinFailed
                        : ProfileFeedPinFeedback.unpinFailed,
                  null =>
                    isPin
                        ? ProfileFeedPinFeedback.pinFailed
                        : ProfileFeedPinFeedback.unpinFailed,
                },
        ),
      );
      return;
    }

    _adoptPinCoordinates(coordinates);
    _pinListRead = true;
    if (coordinates.contains(coordinate)) {
      // The tile the owner long-pressed is in the window, but keeping a copy
      // means a later window reset (refresh, filter flip) cannot lose the pin.
      _resolvedPinnedVideos[coordinate] = event.video;
    } else {
      // Unpinned: drop the copy rather than keep it in a map of pinned
      // videos, so a later pin resolves the current revision instead of
      // rendering whatever this tile happened to be showing.
      _resolvedPinnedVideos.remove(coordinate);
    }
    emit(
      _applyFeedFilters(_unfilteredVideos).copyWith(
        pinnedCoordinates: coordinates,
        isPinMutationInFlight: false,
        pinFeedback: event.quiet
            ? null
            : switch (event) {
                ProfileFeedPinRequested() => ProfileFeedPinFeedback.pinned,
                ProfileFeedUnpinRequested() => ProfileFeedPinFeedback.unpinned,
              },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Initial-load spinner machine (#4164)
  // ---------------------------------------------------------------------------

  void _beginInitialLoadTracking() => _initialLoadPending = true;

  void _completeInitialLoad() => _initialLoadPending = false;

  bool _shouldKeepInitialLoad({required bool videosEmpty}) =>
      _initialLoadPending && videosEmpty;

  // ---------------------------------------------------------------------------
  // Source helpers (ported from the provider)
  // ---------------------------------------------------------------------------

  /// The author's videos read from relays, to merge with the server's.
  ///
  /// An expired one stays until the merge, where it replaces the older copy a
  /// server may still return; [_applyFeedFilters] then leaves it out.
  List<VideoEvent> _relayVideosSnapshot() {
    final videos = _metadataCache.apply(
      _videoEventService
          .authorVideos(_authorPubkey)
          .where((v) => !v.isRepost)
          .toList(),
    );
    _relayHiddenReasons.clear();
    final visible = _filterVisible(videos, onHidden: _relayHiddenReasons.add);
    if (visible.isNotEmpty) _relayHiddenReasons.clear();
    return [
      ...visible,
      ..._withoutTombstones(videos.where((v) => v.isExpired).toList()),
    ];
  }

  /// Every emit derives the displayed sequence through here, so the pinned
  /// videos lead it on every path (cold load, pagination, relay snapshot,
  /// enrichment, filter change) rather than only on the ones that remembered.
  ProfileFeedState _applyFeedFilters(List<VideoEvent> videos) {
    final reasons = <FeedHiddenReason>{
      if (videos.isEmpty) ..._relayHiddenReasons,
    };
    final filtered = _filterVisible(videos, onHidden: reasons.add);
    final visible = _pinnedCoordinates.isEmpty
        ? filtered
        : overlayPinnedVideos(
            base: filtered,
            pinnedCoordinates: _pinnedCoordinates,
            resolved: {
              for (final video in _filterVisible(
                _resolvedPinnedVideos.values.toList(),
                onHidden: reasons.add,
              ))
                video.divineAddress!: video,
            },
          );
    return state.copyWith(
      videos: visible,
      hiddenReasons: visible.isEmpty ? Set.unmodifiable(reasons) : const {},
    );
  }

  /// The videos the viewer may see now, for both the feed window and held pins:
  /// [VideosRepository.getAuthorFeed] returns its pages unfiltered (#4782).
  ///
  /// A profile shows its author's videos in any shape, and the replies they
  /// kept in a comment thread.
  List<VideoEvent> _filterVisible(
    List<VideoEvent> videos, {
    void Function(FeedHiddenReason)? onHidden,
  }) {
    if (videos.isEmpty) return videos;
    return _videosRepository.applyContentPreferences(
      videos,
      includeFeedShape: false,
      includeReplyOnly: true,
      onHidden: onHidden,
    );
  }

  List<VideoEvent> _withoutTombstones(List<VideoEvent> videos) {
    if (videos.isEmpty) return videos;
    return videos
        .where((v) => !_videoEventService.isVideoEventKnownDeleted(v))
        .toList();
  }

  bool _sameVideoSequence(List<VideoEvent> left, List<VideoEvent> right) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      final l = left[i];
      final r = right[i];
      if (l.id != r.id) return false;
      if (l.seriesCoordinate != r.seriesCoordinate) return false;
      if (l.originalLoops != r.originalLoops) return false;
      if (l.liveLoops != r.liveLoops) return false;
      if (l.rawTags['views'] != r.rawTags['views']) return false;
      if (l.originalLikes != r.originalLikes) return false;
      if (l.originalComments != r.originalComments) return false;
      if (l.originalReposts != r.originalReposts) return false;
      if (l.nostrLikeCount != r.nostrLikeCount) return false;
    }
    return true;
  }

  /// Persists the current source window + position via [_snapshotCache] so a
  /// reopen restores it (stale-while-revalidate).
  void _persistSnapshot() {
    _pendingSnapshot = ProfileVideoSnapshot.capped(
      videos: _unfilteredVideos,
      nextBefore: state.nextBefore,
      totalVideoCount: state.totalVideoCount,
      hasMoreContent: state.hasMoreContent,
      newestListed: _newestListed,
    );
    if (_snapshotPersistTimer?.isActive ?? false) return;
    _snapshotPersistTimer = Timer(snapshotPersistDebounce, _flushSnapshot);
  }

  void _flushSnapshot() {
    final snapshot = _pendingSnapshot;
    _pendingSnapshot = null;
    _snapshotPersistTimer?.cancel();
    _snapshotPersistTimer = null;
    if (snapshot == null || isClosed) return;
    _snapshotCache.writeSnapshot(snapshot);
  }

  /// Completes the load once the Videos tab replaces its loading skeleton:
  /// with videos from the persisted snapshot, the relay or REST, with the
  /// empty state, or with the load error.
  @override
  void onChange(Change<ProfileFeedState> change) {
    super.onChange(change);
    final telemetry = _loadTelemetry;
    if (telemetry == null || !telemetry.isTiming) return;
    final next = change.nextState;
    if (next.isLoadingVideos) return;
    if (next.status == ProfileFeedStatus.failure) {
      telemetry.completeFailure();
    } else {
      telemetry.completeLoaded(
        itemCount: next.videos.length,
        hasMore: next.hasMoreContent,
      );
    }
  }

  @override
  Future<void> close() async {
    _loadTelemetry?.dismiss();
    _removeChangeListener?.call();
    _unregisterUpdate?.call();
    unawaited(_retryTriggerSubscription.cancel());
    _flushSnapshot();
    _videoEventService.removeProfileViewer(_authorPubkey, this);
    return super.close();
  }
}
