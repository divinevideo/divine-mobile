// ABOUTME: BLoC for unified video feed with mode switching
// ABOUTME: Manages For You, Following, and New (latest) feeds
// ABOUTME: Uses VideosRepository for data fetching with cursor-based pagination

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:hashtag_subscription_repository/hashtag_subscription_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_feed/home_feed_cache.dart';
import 'package:openvine/blocs/video_feed/home_feed_resume_manager.dart';
import 'package:openvine/blocs/video_feed/home_session_taste.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/repositories/onboarding_tutorial_feed.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/feed_mode_persistence.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

export 'package:openvine/services/feed_mode_persistence.dart';

part 'feed_mode_preference_store.dart';
part 'video_feed_event.dart';
part 'video_feed_state.dart';

/// Default interval between auto-refreshes of the home feed.
const _defaultAutoRefreshMinInterval = Duration(minutes: 10);
const _maxForYouPagesPerLoad = 3;

enum _ClassicPageMerge { replace, splice, append }

/// Enriches REST-sourced videos with their full Nostr tag set.
///
/// Injected so [VideoFeedBloc] stays decoupled from relay clients while still
/// letting home feeds repair compact REST rows that omit ProofMode/C2PA tags.
typedef EnrichVideos = Future<List<VideoEvent>> Function(
  List<VideoEvent> videos,
);

/// BLoC for managing the unified video feed.
///
/// Handles:
/// - Multiple feed modes (forYou, following, latest)
/// - Pagination via cursor-based loading
/// - Following list changes for home feed
/// - Pull-to-refresh functionality
class VideoFeedBloc extends Bloc<VideoFeedEvent, VideoFeedBlocState>
    with CloseGuardedEmit<VideoFeedBlocState> {
  VideoFeedBloc({
    required VideosRepository videosRepository,
    required FollowRepository followRepository,
    required CuratedListRepository curatedListRepository,
    ClassicFeedSession? classicSession,
    ClassicFeedPageDecorator? decorateClassicPage,
    bool Function(VideoEvent)? isStarterClassic,
    Stream<void>? classicsWarmupProgress,
    ClassicFeedSession? Function()? createClassicSession,
    Stream<bool>? adaptiveClassicsEnabledStream,
    bool Function()? isAdaptiveClassicsAllowed,
    HashtagSubscriptionRepository? hashtagSubscriptionRepository,
    PeopleListsRepository? peopleListsRepository,
    ProfileRepository? profileRepository,
    ContentBlocklistRepository? contentBlocklistRepository,
    String? userPubkey,
    SharedPreferences? sharedPreferences,
    // Retain this account scope above replaceable blocs; omission creates an
    // isolated scope suitable for a single bloc, with no hidden global state.
    FeedModePersistenceCoordinator? persistenceCoordinator,
    bool serveCachedHomeFeed = true,
    Duration autoRefreshMinInterval = _defaultAutoRefreshMinInterval,
    FeedPerformanceTracker? feedTracker,
    HomeFeedCache? homeFeedCache,
    EnrichVideos? enrichVideos,
    FeedTuningRepository? feedTuningRepository,
    Future<Iterable<String>> Function()? badgeAuthors,
    Stream<void>? badgeSubscriptionChanges,
    Stream<String>? removedIdsStream,
    Stream<VideoEvent>? replacedVideosStream,
    // Rebind video update notifications and policy when a same-account service
    // rebuild replaces the repository. Do not reset feed or playback state.
    Stream<VideosRepository>? removalRepositoryStream,
    // Videos confirmed unavailable (dead media) leave Home like deletions:
    // filtered from every fetched page, and dropped live once marked.
    bool Function(String videoId)? unavailableFilter,
    Stream<String>? unavailableVideoIds,
  }) : _videosRepository = videosRepository,
       _removalRepository = videosRepository,
       _createClassicSession = createClassicSession,
       _decorateClassicPage = decorateClassicPage,
       _isStarterClassic = isStarterClassic,
       _isAdaptiveClassicsAllowedCallback = isAdaptiveClassicsAllowed,
       _adaptiveClassicsEnabled = classicSession != null,
       _followRepository = followRepository,
       _curatedListRepository = curatedListRepository,
       _hashtagSubscriptionRepository = hashtagSubscriptionRepository,
       _peopleListsRepository = peopleListsRepository,
       _profileRepository = profileRepository,
       _blocklistRepository = contentBlocklistRepository,
       _userPubkey = userPubkey,
       _sharedPreferences = sharedPreferences,
       _serveCachedHomeFeed = serveCachedHomeFeed,
       _autoRefreshMinInterval = autoRefreshMinInterval,
       _feedTracker = feedTracker,
       _enrichVideos = enrichVideos,
       _feedTuningRepository = feedTuningRepository,
       _badgeAuthors = badgeAuthors,
       _badgeSubscriptionChanges = badgeSubscriptionChanges,
       _unavailableFilter = unavailableFilter,
       _resumeManager = HomeFeedResumeManager(
         cache: homeFeedCache ?? const HomeFeedCache(),
         videosRepository: videosRepository,
       ),
       _modePreferences = FeedModePreferenceStore(
         sharedPreferences: sharedPreferences,
         userPubkey: userPubkey,
         followRepository: followRepository,
         curatedListRepository: curatedListRepository,
         hashtagSubscriptionRepository: hashtagSubscriptionRepository,
         persistenceCoordinator: persistenceCoordinator,
       ),
       super(const VideoFeedBlocState()) {
    on<VideoFeedStarted>(_onStarted);
    on<_VideoFeedClassicsWarmupProgressed>(_onClassicsWarmupProgressed);
    _classicsWarmupSubscription = classicsWarmupProgress?.listen((_) {
      addIfOpen(const _VideoFeedClassicsWarmupProgressed());
    });
    on<_VideoFeedClassicsSessionChanged>(_onClassicsSessionChanged);
    on<_VideoFeedAdaptiveClassicsChanged>(
      _onAdaptiveClassicsChanged,
      transformer: sequential(),
    );
    on<VideoFeedVisibilityChanged>((event, emit) {
      _isVisible = event.visible;
      _classicSession?.setActive(
        active:
            event.visible && state.source.type == VideoFeedSourceType.classic,
      );
    });
    _attachClassicSession(classicSession);
    _adaptiveClassicsSubscription = adaptiveClassicsEnabledStream?.listen(
      (enabled) {
        if (!_isClosing && !isClosed) {
          add(_VideoFeedAdaptiveClassicsChanged(enabled));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_isClosing && !isClosed) addError(error, stackTrace);
      },
    );
    on<VideoFeedModeChanged>(_onModeChanged);
    on<VideoFeedSourceChanged>(_onSourceChanged);
    on<VideoFeedLoadMoreRequested>(
      _onLoadMoreRequested,
      transformer: concurrent(),
    );
    on<VideoFeedRefreshRequested>(_onRefreshRequested);
    on<VideoFeedSeenVideosRequested>(_onSeenVideosRequested);
    on<VideoFeedAutoRefreshRequested>(_onAutoRefreshRequested);
    on<VideoFeedFollowingListChanged>(_onFollowingListChanged);
    on<VideoFeedCuratedListsChanged>(
      _onCuratedListsChanged,
      transformer: sequential(),
    );
    on<VideoFeedHashtagsChanged>(_onHashtagsChanged);
    on<VideoFeedFollowedPeopleListsChanged>(
      _onFollowedPeopleListsChanged,
      transformer: concurrent(),
    );
    on<VideoFeedBadgeSubscriptionsChanged>(_onBadgeSubscriptionsChanged);
    on<VideoFeedBlocklistChanged>(_onBlocklistChanged);
    on<VideoFeedActiveIndexChanged>(_onActiveIndexChanged);
    on<VideoFeedSwipeMeasured>(_onSwipeMeasured);
    on<VideoFeedEnrichmentReady>(_onEnrichmentReady);
    on<_VideoFeedCreatorProfilesRequested>(_onCreatorProfilesRequested);
    on<VideoFeedTuningSwipeCommitted>(_onTuningSwipeCommitted);
    on<VideoFeedTuningUndoRequested>(_onTuningUndoRequested);
    on<VideoFeedVideoRemoved>(_onVideoRemoved, transformer: sequential());
    on<VideoFeedVideoReplaced>(_onVideoReplaced, transformer: sequential());
    on<VideoFeedVideoUnavailable>(_onVideoUnavailable);
    _watchRemovedVideoIds(
      removedIdsStream ??
          (removalRepositoryStream == null
              ? null
              : videosRepository.removedVideoIds),
    );
    _watchReplacedVideos(
      replacedVideosStream ??
          (removalRepositoryStream == null
              ? null
              : videosRepository.replacedVideos),
    );
    _removalRepositorySubscription = removalRepositoryStream?.listen(
      (repository) {
        if (_isClosing ||
            isClosed ||
            identical(repository, _removalRepository)) {
          return;
        }
        _removalRepository = repository;
        _classicSession?.reapplyFilters(
          keep: (video) => !repository.isVideoKnownDeleted(video),
        );
        _watchRemovedVideoIds(repository.removedVideoIds);
        _watchReplacedVideos(repository.replacedVideos);
        // Tombstones hydrate before the service is published, and broadcasts
        // do not replay. Reconcile its snapshot as well as future removals.
        for (final video in state.videos) {
          if (!repository.isVideoKnownDeleted(video)) continue;
          add(
            VideoFeedVideoRemoved(
              video.id,
              removalGeneration: _removalGeneration,
            ),
          );
          break; // One event rechecks all visible versions through this policy.
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_isClosing && !isClosed) addError(error, stackTrace);
      },
    );
    _unavailableIdsSubscription = unavailableVideoIds?.listen(
      (videoId) {
        if (_isClosing || isClosed) return;
        add(VideoFeedVideoUnavailable(videoId));
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_isClosing && !isClosed) addError(error, stackTrace);
      },
    );
  }

  final VideosRepository _videosRepository;

  // Deletion policy follows the live service even while an older repository's
  // page read is in flight. It must not retain the retired service's tombstones.
  VideosRepository _removalRepository;
  StreamSubscription<VideosRepository>? _removalRepositorySubscription;
  int _removalGeneration = 0;
  final _pendingRemovalCancellations = <Future<void>>{};
  ClassicFeedSession? _classicSession;
  final ClassicFeedPageDecorator? _decorateClassicPage;
  final bool Function(VideoEvent)? _isStarterClassic;
  final ClassicFeedSession? Function()? _createClassicSession;
  final bool Function()? _isAdaptiveClassicsAllowedCallback;
  StreamSubscription<ClassicFeedSessionState>? _classicSessionSubscription;
  StreamSubscription<bool>? _adaptiveClassicsSubscription;
  bool _adaptiveClassicsEnabled;
  bool _isVisible = true;
  int? _activePaginationGeneration;

  bool get _isAdaptiveClassicsAllowed =>
      _isAdaptiveClassicsAllowedCallback?.call() ?? _adaptiveClassicsEnabled;

  void _tryAttachClassicSession() {
    if (_isClosing ||
        isClosed ||
        !_isAdaptiveClassicsAllowed ||
        _classicSession != null ||
        _createClassicSession == null) {
      return;
    }
    _attachClassicSession(_createClassicSession());
  }

  void _attachClassicSession(ClassicFeedSession? session) {
    if (session == null) return;
    if (_isClosing || isClosed) {
      unawaited(session.dispose());
      return;
    }
    _classicSession = session;
    _classicSessionSubscription = session.stream.skip(1).listen((_) {
      if (!_isClosing && !isClosed && identical(_classicSession, session)) {
        add(_VideoFeedClassicsSessionChanged(session));
      }
    });
    session.setActive(
      active: _isVisible && state.source.type == VideoFeedSourceType.classic,
    );
  }

  Future<void> _detachClassicSession(
    Emitter<VideoFeedBlocState> emit, {
    bool refillArchive = false,
  }) async {
    final subscription = _classicSessionSubscription;
    final session = _classicSession;
    if (session == null) return;
    _classicSessionSubscription = null;
    _classicSession = null;
    // Reset the adaptive cursor before disposing so any new pagination reads
    // start on the archive, including when the adaptive queue was exhausted.
    if (state.source.type == VideoFeedSourceType.classic) {
      _paginationGeneration++;
      // An obsolete adaptive request can still be awaiting its response.
      // Release its slot so the archive can start paging immediately.
      _activePaginationGeneration = null;
      if (!_isClosing && !emit.isDone) {
        // Clips the viewer has not reached were ranked for an account that is
        // no longer eligible, so they go; the playing clip stays.
        final videos = state.videos;
        final reached = videos.isEmpty
            ? 0
            : state.currentIndex.clamp(0, videos.length - 1) + 1;
        emit(
          state.copyWith(
            videos: reached < videos.length ? videos.sublist(0, reached) : null,
            hasMore: true,
            isLoadingMore: false,
            clearPaginationCursor: true,
            coordination: state.coordination.copyWith(
              classicsSliceFromSession: true,
            ),
          ),
        );
        // The current video is the last one, even if there was no ranked tail
        // to remove. Start the archive without requiring another swipe.
        if (refillArchive &&
            reached > 0 &&
            state.status == VideoFeedStatus.success) {
          addIfOpen(const VideoFeedLoadMoreRequested());
        }
      }
    }
    await Future.wait(
      <Future<void>?>[subscription?.cancel(), session.dispose()].nonNulls,
    );
  }

  void _detachClassicSessionIfDisallowed(Emitter<VideoFeedBlocState> emit) {
    if (_classicSession == null || _isAdaptiveClassicsAllowed) return;
    runDetached(
      _detachClassicSession(emit),
      'detach the Home Classics session',
      logName: 'VideoFeedBloc',
      category: LogCategory.video,
    );
  }

  Future<void> _onAdaptiveClassicsChanged(
    _VideoFeedAdaptiveClassicsChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    if (event.enabled == _adaptiveClassicsEnabled) return;
    _adaptiveClassicsEnabled = event.enabled;
    if (!event.enabled) {
      await _detachClassicSession(emit, refillArchive: true);
      return;
    }
    // If Home is already loading or showing an archive Classics slice, keep it
    // stable until the user refreshes or switches back into Classics so
    // playback does not jump or blank mid-load.
    if (state.source.type != VideoFeedSourceType.classic ||
        (state.videos.isEmpty && state.status != VideoFeedStatus.loading)) {
      _tryAttachClassicSession();
    }
  }

  void _onClassicsWarmupProgressed(
    _VideoFeedClassicsWarmupProgressed event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    final views = ClassicsWarmup.activeViews(_sharedPreferences, _userPubkey);
    bool keep(VideoEvent video) => keepsOnboardingVideo(
      video,
      views,
      isStarterClassic: _isStarterClassic,
    );

    if (_classicSession case final session?) {
      final snapshot = session.state;
      final nextIndex = snapshot.currentIndex + 1;
      if (snapshot.videos.skip(nextIndex).any((video) => !keep(video))) {
        final reached = snapshot.videos
            .take(nextIndex)
            .map((video) => video.feedDedupKey)
            .toSet();
        session.reapplyFilters(
          keep: (video) => reached.contains(video.feedDedupKey) || keep(video),
        );
      }
    }

    if (state.source.type != VideoFeedSourceType.classic) return;
    final existing = state.videos;
    final nextIndex = state.currentIndex + 1;
    final tail = existing.skip(nextIndex).where(keep).toList();
    final prefix = existing.take(nextIndex);
    if (prefix.length + tail.length == existing.length) return;
    final videos = [...prefix, ...tail];
    emit(state.copyWith(videos: videos));
    if (_usesHomeFeedCache(state.source)) {
      _resumeManager.persistNow(
        pubkey: _userPubkey,
        mode: state.source.mode.name,
        videos: videos,
        activeIndex: state.currentIndex,
      );
    }
  }

  void _onClassicsSessionChanged(
    _VideoFeedClassicsSessionChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    final classicSession = _classicSession;
    if (!_isAdaptiveClassicsAllowed ||
        classicSession == null ||
        !identical(event.session, classicSession) ||
        state.source.type != VideoFeedSourceType.classic ||
        state.status != VideoFeedStatus.success) {
      return;
    }
    final snapshot = classicSession.state;
    final reasons = <FeedHiddenReason>{...snapshot.hiddenReasons};
    final videos = _removalRepository.applyContentPreferences(
      snapshot.videos,
      // The session keeps the playing prefix stable during live marks.
      includeUnavailable: true,
      onHidden: reasons.add,
    );
    if (videos.isEmpty && reasons.isEmpty) {
      // The session filters its queue without saying why it dropped a video.
      _removalRepository.applyContentPreferences(
        state.videos,
        includeUnavailable: true,
        onHidden: reasons.add,
      );
    }
    final activeKey = state.videos.isEmpty
        ? null
        : state
              .videos[state.currentIndex.clamp(0, state.videos.length - 1)]
              .feedDedupKey;
    final activeIndex = activeKey == null
        ? 0
        : videos.indexWhere((video) => video.feedDedupKey == activeKey);
    emit(
      state.copyWith(
        videos: videos,
        hiddenReasons: videos.isEmpty
            ? (reasons.isNotEmpty
                  ? Set.unmodifiable(reasons)
                  : state.hiddenReasons)
            : const {},
        currentIndex: activeIndex < 0 ? 0 : activeIndex,
        hasMore: snapshot.hasMore,
        paginationCursor: snapshot.cursor,
        clearPaginationCursor: snapshot.cursor == null,
      ),
    );
  }

  final FollowRepository _followRepository;
  final CuratedListRepository _curatedListRepository;
  final HashtagSubscriptionRepository? _hashtagSubscriptionRepository;
  StreamSubscription<List<HashtagSubscription>>? _hashtagsSubscription;

  /// Where the people lists the viewer follows live. `null` leaves Home
  /// without people-list feeds.
  final PeopleListsRepository? _peopleListsRepository;
  final ProfileRepository? _profileRepository;
  final _pendingCreatorProfilePubkeys = <String>{};
  final ContentBlocklistRepository? _blocklistRepository;
  final String? _userPubkey;
  final SharedPreferences? _sharedPreferences;
  late final StreamSubscription<void>? _classicsWarmupSubscription;
  final bool _serveCachedHomeFeed;
  final Duration _autoRefreshMinInterval;
  final FeedPerformanceTracker? _feedTracker;
  final EnrichVideos? _enrichVideos;
  final FeedTuningRepository? _feedTuningRepository;
  final Future<Iterable<String>> Function()? _badgeAuthors;
  final Stream<void>? _badgeSubscriptionChanges;
  StreamSubscription<void>? _badgeSubscriptionsSubscription;
  StreamSubscription<String>? _removedIdsSubscription;
  StreamSubscription<VideoEvent>? _replacedVideosSubscription;
  final bool Function(String videoId)? _unavailableFilter;
  StreamSubscription<String>? _unavailableIdsSubscription;

  late final _followingFeed = FollowingVideoFeedSession(
    videosRepository: _videosRepository,
    directAuthors: () => _followRepository.followingPubkeys,
    waitForDirectAuthors: () => _followRepository.initialized,
    directAuthorsKnown: () => _followRepository.isFollowingConfirmedByRelay,
    confirmDirectAuthors: _followRepository.refreshFollowingForFeed,
    badgeAuthors: _badgeAuthors,
    userPubkey: _userPubkey,
  );

  /// Owns the cross-restart cache serve / splice / resume-persist logic.
  final HomeFeedResumeManager _resumeManager;

  /// Owns reading/writing the persisted feed-mode/source selection.
  final FeedModePreferenceStore _modePreferences;
  StreamSubscription<List<String>>? _followingSubscription;
  StreamSubscription<CuratedListSubscriptionSnapshot>?
  _curatedListsSubscription;
  StreamSubscription<List<PeopleListSearchResult>>?
  _followedPeopleListsSubscription;
  int get _sourceSelectionSequence =>
      state.coordination.sourceSelectionSequence;
  set _sourceSelectionSequence(int value) => _setCoordination(
    state.coordination.copyWith(sourceSelectionSequence: value),
  );
  int? get _activeSourceSelection => state.coordination.activeSourceSelection;
  set _activeSourceSelection(int? value) => _setCoordination(
    state.coordination.copyWith(activeSourceSelection: value),
  );
  VideoFeedCuratedListsChanged? get _deferredCuratedSnapshot =>
      state.coordination.deferredCuratedSnapshot;
  set _deferredCuratedSnapshot(VideoFeedCuratedListsChanged? value) =>
      _setCoordination(
        state.coordination.copyWith(deferredCuratedSnapshot: value),
      );
  VideoFeedFollowedPeopleListsChanged? get _deferredFollowedPeopleLists =>
      state.coordination.deferredFollowedPeopleLists;
  set _deferredFollowedPeopleLists(
    VideoFeedFollowedPeopleListsChanged? value,
  ) => _setCoordination(
    state.coordination.copyWith(deferredFollowedPeopleLists: value),
  );
  int get _followedListsSequence => state.coordination.followedListsSequence;
  set _followedListsSequence(int value) => _setCoordination(
    state.coordination.copyWith(followedListsSequence: value),
  );
  bool get _isClosing => state.coordination.isClosing;
  set _isClosing(bool value) => _setCoordination(
    state.coordination.copyWith(isClosing: value),
  );
  FollowedPeopleListRef? get _pendingRestoredPeopleList =>
      state.coordination.pendingRestoredPeopleList;
  set _pendingRestoredPeopleList(FollowedPeopleListRef? value) =>
      _setCoordination(
        state.coordination.copyWith(pendingRestoredPeopleList: value),
      );
  String? get _pendingRestoredCuratedList =>
      state.coordination.pendingRestoredCuratedList;
  set _pendingRestoredCuratedList(String? value) => _setCoordination(
    state.coordination.copyWith(pendingRestoredCuratedList: value),
  );
  int get _paginationGeneration => state.coordination.paginationGeneration;
  set _paginationGeneration(int value) => _setCoordination(
    state.coordination.copyWith(paginationGeneration: value),
  );
  int get _loadGeneration => state.coordination.loadGeneration;
  set _loadGeneration(int value) => _setCoordination(
    state.coordination.copyWith(loadGeneration: value),
  );

  void _setCoordination(VideoFeedCoordination coordination) {
    if (coordination == state.coordination) return;
    emitIfOpen(state.copyWith(coordination: coordination));
  }

  /// Tracks when the last successful load completed, used by
  /// [_onAutoRefreshRequested] to skip refreshes when data is fresh.
  DateTime? _lastRefreshedAt;

  /// Whether [source] participates in the cross-restart [HomeFeedCache].
  ///
  /// For You, Following and archive-only Classics resume beyond the last
  /// active video, then splice in fresh results. Adaptive Classics keeps its
  /// own queue in [ClassicFeedSession], and the personalized slice it leaves on
  /// screen when the account gate closes is not archive either. New loads from
  /// the top in publication order. Curated and people lists load their current
  /// membership.
  bool _usesHomeFeedCache(VideoFeedSource source) =>
      source.type == VideoFeedSourceType.forYou ||
      source.type == VideoFeedSourceType.following ||
      (source.type == VideoFeedSourceType.classic &&
          _classicSession == null &&
          (state.source != source ||
              !state.coordination.classicsSliceFromSession));

  /// Whether [source] can paginate via an opaque server cursor rather than a
  /// `createdAt` "until" timestamp.
  ///
  /// Pages carrying a cursor arrive in server-ranked order and must be appended
  /// as-is (no `createdAt` re-sort). New Videos prefers the cursor but still
  /// pages on `until` when the repository returns no cursor (Funnelcake outage
  /// or a legacy bare-list response); the rest are [_isCursorOnly].
  bool _usesCursorPagination(VideoFeedSource source) =>
      _isCursorOnly(source) || source.type == VideoFeedSourceType.newVideos;

  /// Whether [source] pages only on its server cursor, so a page without one
  /// has no next page.
  ///
  /// Following must never page on `until`: its feed is ordered by revision
  /// time, while [VideoEvent.createdAt] is the publication time. One edited
  /// old video on a page would move the next page's start back by weeks.
  bool _isCursorOnly(VideoFeedSource source) =>
      source.type == VideoFeedSourceType.forYou ||
      source.type == VideoFeedSourceType.following ||
      source.type == VideoFeedSourceType.classic;

  bool _canEmitForSource(
    VideoFeedSource source,
    Emitter<VideoFeedBlocState> emit,
  ) => !_isClosing && !emit.isDone && state.source == source;

  bool _shouldEnrichSource(VideoFeedSource source) =>
      // Subscribed-list rows are loaded from locally held event IDs and are
      // already resolved as full events rather than compact server feed rows.
      source.type != VideoFeedSourceType.subscribedList;

  /// Publish a feed-tuning signal for the swiped home-feed video and record it
  /// for the UI's Undo snackbar. Does not mutate the video list.
  Future<void> _onTuningSwipeCommitted(
    VideoFeedTuningSwipeCommitted event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final repository = _feedTuningRepository;
    if (repository == null) return;

    VideoEvent? target;
    for (final video in state.videos) {
      if (video.id == event.videoId) {
        target = video;
        break;
      }
    }
    if (target == null) return;

    final publishedEventId = await repository.tune(
      video: target,
      direction: event.direction,
    );
    if (_isClosing || emit.isDone) return;
    if (state.source.type == VideoFeedSourceType.classic) {
      _classicSession?.recordInteraction(
        ClassicFeedInteraction(
          videoId: event.videoId,
          signal: event.direction == FeedTuningDirection.more
              ? ClassicFeedSignal.positive
              : ClassicFeedSignal.less,
        ),
      );
    }
    final sequence = state.tuningActionSequence + 1;

    emit(
      state.copyWith(
        tuningActionSequence: sequence,
        lastTuningAction: VideoFeedTuningAction(
          videoId: event.videoId,
          direction: event.direction,
          sequence: sequence,
          publishedEventId: publishedEventId,
        ),
      ),
    );
  }

  /// Retract a previously-published feed-tuning signal.
  Future<void> _onTuningUndoRequested(
    VideoFeedTuningUndoRequested event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final action = state.lastTuningAction;
    await _feedTuningRepository?.undo(event.feedTuningEventId);
    if (action?.publishedEventId == event.feedTuningEventId) {
      _classicSession?.forgetInteraction(action!.videoId);
    }
  }

  /// Handle feed started event.
  ///
  /// Fires [_loadVideos] immediately without waiting for the follow list to
  /// initialize. When `userPubkey` is available, the Funnelcake API is
  /// attempted first (fast path).
  ///
  /// After the initial load, subscribes to [FollowRepository.followingStream]
  /// and ignores only the first replay when it exactly matches the follow
  /// list already used for that load. This avoids a redundant second API
  /// call on startup while still allowing late [FollowRepository.initialize]
  /// completions to trigger a corrective refresh or "no follows" CTA.
  ///
  /// Also subscribes to [CuratedListRepository.subscribedListsStream]
  /// so curated list changes refresh the feed. The first replay can finish
  /// resolving a selection whose copy arrived while the initial feed loaded.
  ///
  /// A saved feed source takes precedence over [event.mode]. With neither a
  /// saved choice nor a forced mode, an enrolled account's For You default
  /// starts in Classics until warmup completes. A forced start
  /// ([VideoFeedStarted.forceMode]) uses [event.mode] and leaves the stored
  /// preference untouched.
  Future<void> _onStarted(
    VideoFeedStarted event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final startupSelection = _sourceSelectionSequence;
    final initialFollowingPubkeys = List<String>.unmodifiable(
      _followRepository.followingPubkeys,
    );
    final hashtagRepository = _hashtagSubscriptionRepository;
    if (hashtagRepository != null) {
      try {
        await hashtagRepository.initialize();
      } on Exception {
        Log.warning(
          'Followed hashtags unavailable; open hashtag management to retry',
          name: 'VideoFeedBloc',
          category: LogCategory.system,
        );
      }
      if (_isClosing || emit.isDone) return;
      await _hashtagsSubscription?.cancel();
      if (_isClosing || emit.isDone) return;
      _hashtagsSubscription = hashtagRepository.subscriptionsStream.listen((
        tags,
      ) {
        addIfOpen(VideoFeedHashtagsChanged(tags));
      });
    }

    // Only a saved people list needs the follows resolved before the first
    // state. For anything else the watch below delivers them, so the first
    // frame does not wait on the copy box opening.
    final savedAtStart = _modePreferences._savedScopedValue;
    final restoresPeopleList =
        !event.forceMode &&
        savedAtStart != null &&
        VideoFeedSource.peopleListRefFromValue(savedAtStart) != null;
    final followedRead = restoresPeopleList
        ? await _readFollowedPeopleLists()
        : const <PeopleListSearchResult>[];
    if (_startupWasSuperseded(
      startupSelection,
      emit,
      initialFollowingPubkeys,
    )) {
      return;
    }
    final followedPeopleLists =
        followedRead ?? const <PeopleListSearchResult>[];
    late VideoFeedSource source;
    late bool mayPersist;
    while (true) {
      final stored = _modePreferences._savedScopedValue;
      final restoresCurated =
          !event.forceMode &&
          stored != null &&
          VideoFeedSource.isCuratedListPreference(stored);
      final snapshot = restoresCurated
          ? _curatedListRepository.subscriptionSnapshot
          : null;
      source = event.forceMode
          ? VideoFeedSource.fromMode(event.mode)
          : _modePreferences.restoreSource(
              event.mode,
              followedPeopleLists: followedPeopleLists,
            );
      mayPersist =
          !event.forceMode &&
          // An automatic source needs to be re-evaluated on the next Home.
          !(stored == null &&
              _modePreferences._usesAutomaticDefault(event.mode)) &&
          await _mayPersistRestoredSource(source, followedRead);
      if (_startupWasSuperseded(
        startupSelection,
        emit,
        initialFollowingPubkeys,
      )) {
        return;
      }
      if (restoresCurated &&
          !identical(snapshot, _curatedListRepository.subscriptionSnapshot)) {
        continue;
      }
      if (mayPersist) {
        if (restoresCurated) {
          final persisted = await _persistCuratedSource(
            VideoFeedCuratedListsChanged.snapshot(snapshot!),
            source,
            startupSelection,
            emit,
          );
          if (!persisted) {
            if (_startupWasSuperseded(
              startupSelection,
              emit,
              initialFollowingPubkeys,
            )) {
              return;
            }
            if (!identical(
              snapshot,
              _curatedListRepository.subscriptionSnapshot,
            )) {
              // Storage now contains the original unresolved preference. Retry
              // restoration against the newer snapshot before loading a source.
              continue;
            }
            // This Home no longer owns the account's saved choice, so the
            // write can never land. Use the restored source for this session.
          }
        } else {
          await _modePreferences.persist(source);
        }
      }
      if (_startupWasSuperseded(
        startupSelection,
        emit,
        initialFollowingPubkeys,
      )) {
        return;
      }
      break;
    }
    _pendingRestoredPeopleList =
        !event.forceMode &&
            !mayPersist &&
            source.type == VideoFeedSourceType.forYou
        ? VideoFeedSource.peopleListRefFromValue(
            _modePreferences._savedScopedValue ?? '',
          )
        : null;

    final storedSource = _modePreferences._savedScopedValue;
    _pendingRestoredCuratedList =
        !event.forceMode &&
            !mayPersist &&
            source.type == VideoFeedSourceType.forYou &&
            storedSource != null &&
            VideoFeedSource.isCuratedListPreference(storedSource)
        ? storedSource
        : null;

    if (_isClosing || emit.isDone) return;
    final subscribedLists = _curatedListRepository.getSubscribedLists();

    emit(
      state.copyWith(
        status: VideoFeedStatus.loading,
        source: source,
        subscribedLists: subscribedLists,
        followedHashtags: hashtagRepository?.subscriptions ?? const [],
        followedPeopleLists: followedPeopleLists,
        isLoadingMore: false,
        clearPaginationCursor: true,
      ),
    );

    final feedLoad = _feedTracker?.startFeedLoad(source.mode.name);

    await _followedPeopleListsSubscription?.cancel();
    if (emit.isDone || _isClosing) return;
    _followedPeopleListsSubscription = _watchFollowedPeopleLists();
    _refreshFollowedPeopleLists();
    await _badgeSubscriptionsSubscription?.cancel();
    if (emit.isDone || _isClosing) return;
    _badgeSubscriptionsSubscription = _badgeSubscriptionChanges?.listen(
      (_) => addIfOpen(const VideoFeedBadgeSubscriptionsChanged()),
    );
    await _loadVideos(source, emit, feedLoad: feedLoad, revalidate: true);
    if (emit.isDone || _isClosing) return;

    // After the initial load, check for the "no follows" CTA. Needed for
    // BLoC re-creation (e.g. navigating back to home) when the follow repo
    // is already initialized — .skip(1) would skip the only replay.
    if (state.source == source &&
        source.type == VideoFeedSourceType.following) {
      final currentFollowing = _followRepository.followingPubkeys;
      if (currentFollowing.isEmpty &&
          !_followingFeed.hasBadgeAuthors &&
          state.videos.isEmpty &&
          state.status == VideoFeedStatus.success) {
        emit(
          state.copyWith(
            status: VideoFeedStatus.success,
            videos: [],
            hasMore: false,
            error: VideoFeedError.noFollowedUsers,
            videoListSources: const {},
            listOnlyVideoIds: const {},
          ),
        );
      }
    }

    if (emit.isDone || _isClosing) return;

    await _followingSubscription?.cancel();
    await _curatedListsSubscription?.cancel();
    if (emit.isDone || _isClosing) return;

    _followingSubscription = _watchFollowing(initialFollowingPubkeys);

    // Subscribe to curated list changes.
    _curatedListsSubscription = _watchCuratedLists();
  }

  /// A source chosen while startup reads storage still needs live feed updates.
  bool _startupWasSuperseded(
    int selection,
    Emitter<VideoFeedBlocState> emit,
    List<String> initialFollowingPubkeys,
  ) {
    if (emit.isDone || _isClosing) return true;
    if (selection == _sourceSelectionSequence) return false;
    if (_followedPeopleListsSubscription == null) {
      _followedPeopleListsSubscription = _watchFollowedPeopleLists();
      _refreshFollowedPeopleLists();
    }
    _followingSubscription ??= _watchFollowing(initialFollowingPubkeys);
    _curatedListsSubscription ??= _watchCuratedLists();
    return true;
  }

  StreamSubscription<CuratedListSubscriptionSnapshot> _watchCuratedLists() =>
      _curatedListRepository.subscriptionSnapshots.listen((snapshot) {
        addIfOpen(VideoFeedCuratedListsChanged.snapshot(snapshot));
      });

  StreamSubscription<List<String>> _watchFollowing(
    List<String> initialFollowingPubkeys,
  ) {
    // Subscribe to following list changes.
    //
    // The first replay can mean one of two things:
    // - the initial load already used this exact follow list and a refresh
    //   would be redundant
    // - initialize() completed after the first load and this replay is the
    //   corrective signal that the feed should refresh or show the CTA
    //
    // Distinguish those cases by comparing the first replay with the list
    // used for the initial fetch instead of relying on isInitialized.
    var isFirstFollowingEmission = true;
    return _followRepository.followingStream.listen((
      pubkeys,
    ) {
      if (isFirstFollowingEmission) {
        isFirstFollowingEmission = false;
        if (_listsEqual(pubkeys, initialFollowingPubkeys)) {
          return;
        }
      }

      addIfOpen(VideoFeedFollowingListChanged(pubkeys));
    });
  }

  /// The people lists the viewer follows: none when signed out or when Home
  /// was built without the repository, and `null` when the local read fails.
  /// A cache that cannot be read must not take the feed down with it, but
  /// its answer is unknown, not empty: [_mayPersistRestoredSource] keeps a
  /// stored selection on the strength of that difference.
  Future<List<PeopleListSearchResult>?> _readFollowedPeopleLists() async {
    final repository = _peopleListsRepository;
    final viewerPubkey = _userPubkey;
    if (repository == null || viewerPubkey == null) return const [];
    try {
      return await repository.readFollowedLists(viewerPubkey: viewerPubkey);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'VideoFeedBloc: could not read followed people lists',
        name: 'VideoFeedBloc',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      // A box that will not open throws a `HiveError`, which is an `Error`,
      // not an `Exception`. Home still loads without the people-list feeds;
      // the observer reports the error only if it is a programming error.
      if (error is! Exception) addError(error, stackTrace);
      return null;
    }
  }

  /// Whether the [restored] source may replace the stored one.
  ///
  /// A stored people list that did not resolve is kept while the answer is
  /// unknown: the follows could not be read ([followed] is null), or the
  /// follow is still held and only its copy is missing until the next relay
  /// sync, as after "Reset app data". Persisting For You there would turn a
  /// transient failure into a lost selection; the feed shows For You for
  /// this session and the list is restored once its copy is back. A follow
  /// that is gone is replaced, as an unsubscribed video list's is.
  Future<bool> _mayPersistRestoredSource(
    VideoFeedSource restored,
    List<PeopleListSearchResult>? followed,
  ) async {
    final stored = _modePreferences._savedScopedValue;
    if (stored == FeedModePreferenceStore.storageValueFor(restored)) {
      return false;
    }
    if (stored != null &&
        VideoFeedSource.isCuratedListPreference(stored) &&
        !_curatedListRepository.hasCompleteSubscriptionSnapshot) {
      return false;
    }
    final ref = stored == null
        ? null
        : VideoFeedSource.peopleListRefFromValue(stored);
    if (ref == null) return true;
    if (followed == null) return false;
    return !await _isStillFollowed(ref);
  }

  /// Whether the viewer still follows [ref]. A follow that cannot be checked
  /// counts as held, so a failed check cannot lose the stored selection.
  Future<bool> _isStillFollowed(FollowedPeopleListRef ref) async {
    final repository = _peopleListsRepository;
    final viewerPubkey = _userPubkey;
    if (repository == null || viewerPubkey == null) return true;
    try {
      return await repository.isFollowingList(
        viewerPubkey: viewerPubkey,
        ownerPubkey: ref.ownerPubkey,
        listId: ref.listId,
      );
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'VideoFeedBloc: could not check whether a people list is followed',
        name: 'VideoFeedBloc',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      return true;
    }
  }

  /// Follows and unfollows made while Home is alive. The stream replays the
  /// current set first; the handler drops a set equal to the one in state.
  StreamSubscription<List<PeopleListSearchResult>>?
  _watchFollowedPeopleLists() {
    final repository = _peopleListsRepository;
    final viewerPubkey = _userPubkey;
    if (repository == null || viewerPubkey == null) return null;
    return repository
        .watchFollowedLists(viewerPubkey: viewerPubkey)
        .listen(
          (lists) => addIfOpen(VideoFeedFollowedPeopleListsChanged(lists)),
          onError: (Object error, StackTrace stackTrace) {
            Log.warning(
              'VideoFeedBloc: followed people lists stream failed',
              name: 'VideoFeedBloc',
              category: LogCategory.storage,
              error: error,
              stackTrace: stackTrace,
            );
          },
        );
  }

  void _refreshFollowedPeopleLists() {
    final repository = _peopleListsRepository;
    final viewerPubkey = _userPubkey;
    if (_isClosing || repository == null || viewerPubkey == null) return;
    runDetached(
      repository.syncFollowedLists(
        viewerPubkey: viewerPubkey,
        isCancelled: () => _isClosing,
      ),
      'refresh Home followed people lists',
      logName: 'VideoFeedBloc',
      category: LogCategory.relay,
    );
  }

  void _watchRemovedVideoIds(Stream<String>? removals) {
    final generation = ++_removalGeneration;
    final previous = _removedIdsSubscription;
    if (previous != null) {
      final cancelled = previous.cancel();
      _pendingRemovalCancellations.add(cancelled);
      runDetached(
        cancelled.whenComplete(
          () => _pendingRemovalCancellations.remove(cancelled),
        ),
        'cancel the retired Home removal subscription',
        logName: 'VideoFeedBloc',
        category: LogCategory.video,
      );
    }
    _removedIdsSubscription = removals?.listen(
      (videoId) {
        if (_isClosing || isClosed || generation != _removalGeneration) return;
        add(VideoFeedVideoRemoved(videoId, removalGeneration: generation));
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!_isClosing && !isClosed && generation == _removalGeneration) {
          addError(error, stackTrace);
        }
      },
    );
  }

  /// Follows [replacements], so a video republished from this device shows
  /// its new revision in place of the one the feed holds (#11250).
  void _watchReplacedVideos(Stream<VideoEvent>? replacements) {
    final previous = _replacedVideosSubscription;
    _replacedVideosSubscription = replacements?.listen((video) {
      if (_isClosing || isClosed) return;
      add(VideoFeedVideoReplaced(video));
    });
    if (previous != null) {
      runDetached(
        previous.cancel(),
        'cancel the retired Home replacement subscription',
        logName: 'VideoFeedBloc',
        category: LogCategory.video,
      );
    }
  }

  @override
  Future<void> close() async {
    _isClosing = true;
    _modePreferences._release();
    // Flush the last swipe before detaching its persistence owner.
    _resumeManager.dispose();
    // Start every teardown before waiting: one stream's asynchronous drain
    // must not keep the Bloc or unrelated repository listeners alive.
    final cleanup = <Future<void>?>[
      _removalRepositorySubscription?.cancel(),
      _removedIdsSubscription?.cancel(),
      _replacedVideosSubscription?.cancel(),
      _unavailableIdsSubscription?.cancel(),
      ..._pendingRemovalCancellations,
      _adaptiveClassicsSubscription?.cancel(),
      _classicsWarmupSubscription?.cancel(),
      _classicSessionSubscription?.cancel(),
      _classicSession?.dispose(),
      _hashtagsSubscription?.cancel(),
      _followingSubscription?.cancel(),
      _curatedListsSubscription?.cancel(),
      _followedPeopleListsSubscription?.cancel(),
      _badgeSubscriptionsSubscription?.cancel(),
      super.close(),
    ];
    _adaptiveClassicsSubscription = null;
    _classicSessionSubscription = null;
    _classicSession = null;
    _removalRepositorySubscription = null;
    _removedIdsSubscription = null;
    _replacedVideosSubscription = null;
    _unavailableIdsSubscription = null;
    _followingSubscription = null;
    _curatedListsSubscription = null;
    _followedPeopleListsSubscription = null;
    _badgeSubscriptionsSubscription = null;
    await Future.wait(cleanup.nonNulls);
  }

  Future<void> _onHashtagsChanged(
    VideoFeedHashtagsChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    emit(state.copyWith(followedHashtags: event.hashtags));
    if (state.source.type == VideoFeedSourceType.subscribedHashtag &&
        !event.hashtags.any(
          (tag) => tag.canonicalTag == state.source.hashtag,
        )) {
      await _selectSource(const VideoFeedSource.forYou(), emit);
    }
  }

  /// Handle mode changed event.
  Future<void> _onModeChanged(
    VideoFeedModeChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    await _selectSource(VideoFeedSource.fromMode(event.mode), emit);
  }

  /// Handle source changed event.
  Future<void> _onSourceChanged(
    VideoFeedSourceChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    await _selectSource(event.source, emit);
  }

  Future<void> _selectSource(
    VideoFeedSource source,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    if (source.type == VideoFeedSourceType.subscribedHashtag &&
        !state.followedHashtags.any(
          (tag) => tag.canonicalTag == source.hashtag,
        )) {
      return;
    }
    _classicSession?.setActive(
      active: _isVisible && source.type == VideoFeedSourceType.classic,
    );
    _pendingRestoredPeopleList = null;
    _pendingRestoredCuratedList = null;
    final selectionSequence = ++_sourceSelectionSequence;
    _activeSourceSelection = selectionSequence;
    try {
      await _loadSelectedSource(source, selectionSequence, emit);
    } finally {
      if (_activeSourceSelection == selectionSequence) {
        _activeSourceSelection = null;
        final deferred = _deferredCuratedSnapshot;
        _deferredCuratedSnapshot = null;
        final deferredFollowed = _deferredFollowedPeopleLists;
        _deferredFollowedPeopleLists = null;
        if (!emit.isDone && !_isClosing) {
          if (deferred != null) addIfOpen(deferred);
          if (deferredFollowed != null) addIfOpen(deferredFollowed);
        }
      }
    }
  }

  Future<void> _loadSelectedSource(
    VideoFeedSource source,
    int selectionSequence,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    // Skip loading if already on this source. Showing a source is not the same
    // as having chosen it: a saved people list that did not resolve is kept
    // while Home shows For You, so picking For You has to be saved.
    if (state.source == source && state.status == VideoFeedStatus.success) {
      if (_modePreferences._savedScopedValue !=
          FeedModePreferenceStore.storageValueFor(source)) {
        await _modePreferences.persist(source);
      }
      return;
    }

    if (source.type == VideoFeedSourceType.classic) {
      _tryAttachClassicSession();
      _classicSession?.setActive(active: _isVisible);
    }

    final feedLoad = _feedTracker?.startFeedLoad(
      source.mode.name,
      reason: FeedLoadReason.sourceSwitch,
    );

    final cachedVideos = await _readCachedFeed(source, skipCache: false);
    if (selectionSequence != _sourceSelectionSequence || emit.isDone) {
      if (feedLoad != null) _feedTracker?.abandonFeedLoad(feedLoad);
      return;
    }

    if (source.type == VideoFeedSourceType.subscribedHashtag &&
        !state.followedHashtags.any(
          (tag) => tag.canonicalTag == source.hashtag,
        )) {
      return;
    }
    await _modePreferences.persist(source);
    if (selectionSequence != _sourceSelectionSequence || emit.isDone) {
      if (feedLoad != null) _feedTracker?.abandonFeedLoad(feedLoad);
      return;
    }
    if (source.type == VideoFeedSourceType.subscribedHashtag &&
        !state.followedHashtags.any(
          (tag) => tag.canonicalTag == source.hashtag,
        )) {
      // The follow disappeared while persistence awaited the platform.
      // Restore the current source rather than committing a removed hashtag.
      await _modePreferences.persist(state.source);
      return;
    }

    final selectedState = state.copyWith(
      status: VideoFeedStatus.loading,
      source: source,
      videos: [],
      hasMore: true,
      isLoadingMore: false,
      clearError: true,
      seenVideosHidden: false,
      includesSeenVideos: false,
      videoListSources: const {},
      listOnlyVideoIds: const {},
      clearPaginationCursor: true,
      currentIndex: 0,
      coordination: state.coordination.copyWith(
        classicsSliceFromSession: false,
      ),
    );
    final servedCache = _emitCachedFeed(
      source,
      cachedVideos,
      emit,
      baseState: selectedState,
      feedSessionRevision: state.feedSessionRevision + 1,
      requireCurrentSource: false,
      feedLoad: feedLoad,
    );
    if (!servedCache) emit(selectedState);

    await _loadVideos(
      source,
      emit,
      feedLoad: feedLoad,
      revalidate: true,
      // An empty list, not null: a window left empty by removals was not
      // served, and must not be read and served again.
      prefetchedCachedVideos: servedCache ? cachedVideos : const [],
      startsNewFeedSession: !servedCache,
    );
  }

  bool _listsEqual<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;

    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }

    return true;
  }

  /// Handle load more request (pagination).
  Future<void> _onLoadMoreRequested(
    VideoFeedLoadMoreRequested event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final source = state.source;
    if (source.type == VideoFeedSourceType.classic) {
      _detachClassicSessionIfDisallowed(emit);
    }
    final canContinueEmptyCursorFeed =
        (source.type == VideoFeedSourceType.forYou ||
            source.type == VideoFeedSourceType.newVideos) &&
        state.paginationCursor != null;
    // Skip if not in success state, already loading more, or no more content
    if (_activePaginationGeneration != null ||
        state.status != VideoFeedStatus.success ||
        state.isLoadingMore ||
        !state.hasMore ||
        (state.videos.isEmpty && !canContinueEmptyCursorFeed)) {
      return;
    }

    final paginationGeneration = _paginationGeneration;
    _activePaginationGeneration = paginationGeneration;
    final feedLoad = _feedTracker?.startFeedLoad(
      source.mode.name,
      reason: FeedLoadReason.pagination,
    );
    emit(state.copyWith(isLoadingMore: true));

    try {
      final usesCursor =
          _usesCursorPagination(source) && state.paginationCursor != null;
      // Every page of a cursor-only feed clears `hasMore` when it brings no
      // cursor, so one without a cursor here is showing the cached window
      // served at start or on a source switch. It reads its first page again,
      // and the duplicates of what is on screen drop out below. Ending the
      // feed instead would strand it whenever that fresh first load fails.
      final pagesByUntil = !usesCursor && !_isCursorOnly(source);
      final classicSession = source.type == VideoFeedSourceType.classic
          ? _classicSession
          : null;
      var result = classicSession != null
          ? await classicSession.loadMore()
          : await _fetchVideosForSource(
              source,
              // `until` is the oldest loaded video rather than `state.videos.last`,
              // because the list is not always in `createdAt` order. New reads
              // `newVideosUntil` instead, so rows its creator limit hid are not
              // requested again.
              until: pagesByUntil
                  ? (source.type == VideoFeedSourceType.newVideos
                        ? state.coordination.newVideosUntil ??
                              _oldestTimestamp(state.videos)
                        : _oldestTimestamp(state.videos))
                  : null,
              paginationCursor: usesCursor ? state.paginationCursor : null,
              paginationGeneration: paginationGeneration,
              classicMerge: _ClassicPageMerge.append,
            );
      if (!_canEmitForSource(source, emit) ||
          paginationGeneration != _paginationGeneration) {
        return;
      }

      List<VideoEvent> playablePage(HomeFeedResult page) =>
          _withoutRemovedVideos(
                page.videos,
              )
              .where(
                (video) =>
                    video.videoUrl != null &&
                    video.isSupportedOnCurrentPlatform,
              )
              .toList();

      List<VideoEvent> applyPageUpdates(
        List<VideoEvent> existing,
        HomeFeedResult page,
        List<VideoEvent> playableIncoming,
      ) {
        final incomingById = {
          for (final video in playableIncoming) video.id.toLowerCase(): video,
        };
        final rejectedIncomingIds = {
          for (final video in page.videos)
            if (!incomingById.containsKey(video.id.toLowerCase()))
              video.id.toLowerCase(),
        };
        return [
          for (final video in existing)
            if (!page.removedKeys.contains(video.id.toLowerCase()) &&
                !page.removedKeys.contains(video.feedDedupKey) &&
                !rejectedIncomingIds.contains(video.id.toLowerCase()))
              incomingById[video.id.toLowerCase()] ?? video,
        ];
      }

      if (source.type == VideoFeedSourceType.newVideos) {
        var previousUntil =
            state.coordination.newVideosUntil ?? _oldestTimestamp(state.videos);
        // Match Explore Latest's budget. Advancing the cursor alone does
        // not mean viewers are seeing anything new. Cycles can also span
        // several pages, so remember every cursor requested by this load.
        final requestedCursors = {state.paginationCursor};
        var pagesRead = 0;
        while (true) {
          pagesRead++;
          final nextUntil = _oldestTimestamp(result.videos);
          final nextCursor = result.paginationCursor;
          final progressed = nextCursor != null
              ? requestedCursors.add(nextCursor)
              : nextUntil != null &&
                    (previousUntil == null || nextUntil < previousUntil);
          final hasMore = result.hasMore ?? result.videos.isNotEmpty;
          final playableIncoming = playablePage(result);
          final updatedExisting = applyPageUpdates(
            state.videos,
            result,
            playableIncoming,
          );
          final existingKeys = updatedExisting
              .map((v) => v.feedDedupKey)
              .toSet();
          final displayable = filterNewFeedVideos([
            ...updatedExisting,
            ...playableIncoming.where((v) => existingKeys.add(v.feedDedupKey)),
          ]);
          final addedDisplayable = displayable.length > updatedExisting.length;
          if (addedDisplayable ||
              !hasMore ||
              !progressed ||
              pagesRead >= maxSeenOnlyFeedPages) {
            emit(
              state.copyWith(
                coordination: state.coordination.copyWith(
                  newVideosUntil: nextUntil,
                ),
              ),
            );
            // Progress only decides whether to read another page: a page
            // that showed nothing new ends the feed.
            result = HomeFeedResult(
              videos: result.videos,
              hiddenReasons: result.hiddenReasons,
              paginationCursor: nextCursor,
              hasMore: hasMore && addedDisplayable,
              removedKeys: result.removedKeys,
            );
            break;
          }
          previousUntil = nextUntil;
          // Save the skipped page's position and any removals/replacements so
          // a failed fetch retries here without restoring refused rows or
          // jumping away from the active video.
          emit(
            state.copyWith(
              videos: updatedExisting,
              hiddenReasons: updatedExisting.isEmpty
                  ? {...state.hiddenReasons, ...result.hiddenReasons}
                  : const {},
              currentIndex: _reconcileCurrentIndex(
                previousVideos: state.videos,
                previousIndex: state.currentIndex,
                nextVideos: updatedExisting,
              ),
              paginationCursor: nextCursor,
              clearPaginationCursor: nextCursor == null,
              coordination: state.coordination.copyWith(
                newVideosUntil: nextUntil,
              ),
            ),
          );
          result = await _fetchVideosForSource(
            source,
            until: nextCursor == null ? nextUntil : null,
            paginationCursor: nextCursor,
            paginationGeneration: paginationGeneration,
          );
          if (!_canEmitForSource(source, emit) ||
              paginationGeneration != _paginationGeneration) {
            return;
          }
        }
      }

      var validNewVideos = playablePage(result);
      if (source.type == VideoFeedSourceType.forYou) {
        final knownKeys = state.videos.map((v) => v.feedDedupKey).toSet();
        final requestedCursors = {state.paginationCursor};
        for (var page = 1; page < _maxForYouPagesPerLoad; page++) {
          final cursor = result.paginationCursor;
          if (cursor == null ||
              result.hasMore != true ||
              validNewVideos.any((v) => !knownKeys.contains(v.feedDedupKey)) ||
              !requestedCursors.add(cursor)) {
            break;
          }

          // A page that added nothing cannot trigger the near-end check.
          // Advance here, retaining the next cursor if the request fails.
          emit(state.copyWith(paginationCursor: cursor));
          result = await _fetchVideosForSource(
            source,
            paginationCursor: cursor,
            paginationGeneration: paginationGeneration,
          );
          if (!_canEmitForSource(source, emit) ||
              paginationGeneration != _paginationGeneration) {
            return;
          }
          validNewVideos = playablePage(result);
        }
      }

      // Apply page removals and exact-ID updates before deduplicating by
      // logical video identity. Addressable videos can be republished with
      // fresh event IDs, and bare d-tags can collide across authors, so the
      // key is the full addressable coordinate when present.
      final updatedExisting = applyPageUpdates(
        state.videos,
        result,
        validNewVideos,
      );
      final seenVideoKeys = <String>{};
      var updatedVideos = <VideoEvent>[];
      for (final video in [...updatedExisting, ...validNewVideos]) {
        if (seenVideoKeys.add(video.feedDedupKey)) {
          updatedVideos.add(video);
        }
      }

      // Pages not read by `until` arrive in server order; re-sorting by
      // createdAt would shuffle new videos around the current play index and
      // resurface already-seen ones.
      if (pagesByUntil) {
        updatedVideos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      if (source.type == VideoFeedSourceType.newVideos) {
        updatedVideos = filterNewFeedVideos(updatedVideos);
      } else if (source.type == VideoFeedSourceType.forYou) {
        updatedVideos = ForYouCreatorPreferences.applyToPage(
          updatedVideos,
          _sharedPreferences,
          _userPubkey,
          keepPrefix: updatedExisting.length,
        );
      }
      final addedUniqueVideos = updatedVideos.length > updatedExisting.length;

      // Merge attribution metadata from pagination with existing state.
      final mergedSources = Map.of(state.videoListSources);
      for (final entry in result.videoListSources.entries) {
        mergedSources
            .putIfAbsent(entry.key, () => <String>{})
            .addAll(entry.value);
      }

      final mergedListOnly = {...state.listOnlyVideoIds}
        ..addAll(result.listOnlyVideoIds);

      emit(
        state.copyWith(
          videos: updatedVideos,
          hiddenReasons: updatedVideos.isEmpty
              ? {
                  ...state.hiddenReasons,
                  ...result.hiddenReasons,
                  if (result.videos.isNotEmpty && validNewVideos.isEmpty)
                    FeedHiddenReason.unavailable,
                }
              : const {},
          currentIndex: _reconcileCurrentIndex(
            previousVideos: state.videos,
            previousIndex: state.currentIndex,
            nextVideos: updatedVideos,
          ),
          hasMore: _hasMoreForSource(
            source,
            result,
            fallbackHasMore: addedUniqueVideos,
          ),
          isLoadingMore: false,
          videoListSources: mergedSources,
          listOnlyVideoIds: mergedListOnly,
          paginationCursor: result.paginationCursor,
          clearPaginationCursor: result.paginationCursor == null,
        ),
      );

      if (updatedVideos.isNotEmpty) {
        if (feedLoad != null) {
          _feedTracker?.markFirstVisibleContent(
            feedLoad,
            updatedVideos.length,
            servedFromCache: false,
          );
        }
      }
      if (feedLoad != null) {
        _feedTracker?.markFreshResultCompleted(
          feedLoad,
          updatedVideos.length,
          recommendationPageCount: result.recommendationPageCount,
          followingPageCount: result.followingPageCount,
        );
      }

      _scheduleNostrEnrichment(source: source, videos: updatedVideos);

      // Batch-fetch profiles for new creators without blocking pagination.
      addIfOpen(_VideoFeedCreatorProfilesRequested(validNewVideos));

      // The cross-restart cache is written only on a genuine swipe
      // (_onActiveIndexChanged); pagination alone does not move the resume
      // position, so nothing is persisted here.
    } catch (e) {
      if (!_canEmitForSource(source, emit) ||
          paginationGeneration != _paginationGeneration) {
        return;
      }

      if (e is FollowingReadSuperseded) {
        emit(state.copyWith(isLoadingMore: false));
        return;
      }
      Log.error(
        'VideoFeedBloc: Failed to load more videos - $e',
        name: 'VideoFeedBloc',
        category: LogCategory.video,
      );
      if (e is RelayPaginationStalledException && e.removedKeys.isNotEmpty) {
        final surviving = [
          for (final video in state.videos)
            if (!e.removedKeys.contains(video.id.toLowerCase()) &&
                !e.removedKeys.contains(video.feedDedupKey))
              video,
        ];
        emit(
          state.copyWith(
            videos: surviving,
            currentIndex: _reconcileCurrentIndex(
              previousVideos: state.videos,
              previousIndex: state.currentIndex,
              nextVideos: surviving,
            ),
            isLoadingMore: false,
          ),
        );
      } else {
        emit(state.copyWith(isLoadingMore: false));
      }
    } finally {
      if (_activePaginationGeneration == paginationGeneration) {
        _activePaginationGeneration = null;
      }
      if (feedLoad != null) _feedTracker?.abandonFeedLoad(feedLoad);
    }
  }

  /// Handle refresh request.
  Future<void> _onRefreshRequested(
    VideoFeedRefreshRequested event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    if (state.source.type == VideoFeedSourceType.classic) {
      _tryAttachClassicSession();
    }
    _refreshFollowedPeopleLists();
    final feedLoad = _feedTracker?.startFeedLoad(
      state.source.mode.name,
      reason: FeedLoadReason.refresh,
    );
    emit(
      state.copyWith(
        status: VideoFeedStatus.loading,
        videos: state.source.type == VideoFeedSourceType.subscribedHashtag
            ? state.videos
            : [],
        hasMore: state.source.type != VideoFeedSourceType.subscribedHashtag,
        isLoadingMore: false,
        clearError: true,
        videoListSources: const {},
        listOnlyVideoIds: const {},
        clearPaginationCursor: true,
        currentIndex: 0,
      ),
    );

    await _loadVideos(
      state.source,
      emit,
      feedLoad: feedLoad,
      skipCache: true,
      startsNewFeedSession: true,
    );
  }

  /// Reloads Following with the videos the viewer has already seen.
  Future<void> _onSeenVideosRequested(
    VideoFeedSeenVideosRequested event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    if (state.source.type != VideoFeedSourceType.following ||
        state.includesSeenVideos) {
      return;
    }
    final feedLoad = _feedTracker?.startFeedLoad(
      state.source.mode.name,
      reason: FeedLoadReason.refresh,
    );
    emit(
      state.copyWith(
        status: VideoFeedStatus.loading,
        videos: [],
        hasMore: true,
        isLoadingMore: false,
        clearError: true,
        clearPaginationCursor: true,
        currentIndex: 0,
        includesSeenVideos: true,
      ),
    );

    await _loadVideos(
      state.source,
      emit,
      feedLoad: feedLoad,
      skipCache: true,
      startsNewFeedSession: true,
    );
  }

  /// Reopen New on a Home tab return or refresh an eligible feed on resume.
  ///
  /// On app resume, only refreshes when:
  /// - The current feed source type is [VideoFeedSourceType.following],
  ///   [VideoFeedSourceType.forYou], or [VideoFeedSourceType.newVideos]
  /// - The data is stale (last refresh was longer ago than
  ///   [_autoRefreshMinInterval])
  ///
  /// For You is included so the feed picks up fresh recommendations on
  /// resume, addressing the "feed stays the same after reopening the app"
  /// report (issue #3861).
  Future<void> _onAutoRefreshRequested(
    VideoFeedAutoRefreshRequested event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final source = state.source;
    final isNew = source.type == VideoFeedSourceType.newVideos;
    if (event.isHomeTabReturn) {
      if (!isNew || state.isLoading) return;
    } else {
      _refreshFollowedPeopleLists();
      if (!isNew &&
          source.type != VideoFeedSourceType.following &&
          source.type != VideoFeedSourceType.forYou) {
        return;
      }

      final lastRefresh = _lastRefreshedAt;
      if (lastRefresh != null &&
          DateTime.now().difference(lastRefresh) < _autoRefreshMinInterval) {
        return;
      }
    }

    emit(
      state.copyWith(
        status: VideoFeedStatus.loading,
        videos: [],
        hasMore: true,
        isLoadingMore: false,
        clearError: true,
        videoListSources: const {},
        listOnlyVideoIds: const {},
        clearPaginationCursor: true,
        currentIndex: 0,
      ),
    );

    final feedLoad = _feedTracker?.startFeedLoad(
      source.mode.name,
      reason: FeedLoadReason.refresh,
    );

    await _loadVideos(
      source,
      emit,
      feedLoad: feedLoad,
      // New bypasses the repository cache without requesting its
      // pull-to-refresh relay merge.
      skipCache: !isNew,
      revalidate: isNew,
      startsNewFeedSession: true,
    );
  }

  /// Handle following list changes from [FollowRepository].
  ///
  /// Only receives runtime changes (the initial BehaviorSubject replay is
  /// skipped). Performs a silent refresh — keeps current videos visible and
  /// replaces when done.
  ///
  /// - **Empty list** → show `noFollowedUsers` CTA immediately.
  /// - **Non-empty list** → silent refresh via [_loadVideos]. Old content
  ///   stays visible briefly, then replaced with updated feed (no loading
  ///   flash).
  Future<void> _onFollowingListChanged(
    VideoFeedFollowingListChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    if (state.source.type != VideoFeedSourceType.following) return;
    if (state.status == VideoFeedStatus.loading) return;

    // Empty follow list → show "follow someone" CTA.
    if (event.followingPubkeys.isEmpty && !_followingFeed.hasBadgeAuthors) {
      emit(
        state.copyWith(
          status: VideoFeedStatus.success,
          videos: [],
          hasMore: false,
          error: VideoFeedError.noFollowedUsers,
          videoListSources: const {},
          listOnlyVideoIds: const {},
        ),
      );
      return;
    }

    // Silent refresh — keep current videos visible, replace when done.
    final feedLoad = _feedTracker?.startFeedLoad(
      state.source.mode.name,
      reason: FeedLoadReason.refresh,
    );
    await _loadVideos(state.source, emit, feedLoad: feedLoad, skipCache: true);
  }

  /// Reloads Following after the account changes its badge subscriptions.
  ///
  /// A silent refresh like [_onFollowingListChanged]: the first page
  /// re-resolves the subscribed holders and starts a new merged pager.
  Future<void> _onBadgeSubscriptionsChanged(
    VideoFeedBadgeSubscriptionsChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    if (state.source.type != VideoFeedSourceType.following) return;
    final feedLoad = _feedTracker?.startFeedLoad(
      state.source.mode.name,
      reason: FeedLoadReason.refresh,
    );
    await _loadVideos(
      state.source,
      emit,
      feedLoad: feedLoad,
      skipCache: true,
      preserveCurrentVideo: true,
    );
  }

  /// Reconciles the active feed with current curated-list subscriptions.
  Future<void> _onCuratedListsChanged(
    VideoFeedCuratedListsChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    // Stream delivery is asynchronous. A queued old snapshot must not remove
    // a source chosen from a newer snapshot or declare a partial copy set final.
    if (!_isCurrentCuratedSnapshot(event)) return;
    final selectionSequence = _sourceSelectionSequence;
    final subscribedLists = event.subscribedLists;
    if (_activeSourceSelection != null) {
      // The visible source can still be the old one while an explicit choice
      // awaits cache/storage. Reconcile only after that choice finishes, so an
      // automatic fallback cannot overwrite the newer intent using old state.
      _deferredCuratedSnapshot = event;
      emit(state.copyWith(subscribedLists: subscribedLists));
      return;
    }
    if (state.status == VideoFeedStatus.loading) {
      if (subscribedLists.isNotEmpty) {
        emit(state.copyWith(subscribedLists: subscribedLists));
      }
      return;
    }

    final pending = _pendingRestoredCuratedList;
    if (pending != null) {
      final restored = _modePreferences.sourceFromValue(pending);
      if (restored != null ||
          (event.isAuthoritative &&
              _curatedListRepository.hasCompleteSubscriptionSnapshot)) {
        final next = restored ?? const VideoFeedSource.forYou();
        final persisted = await _persistCuratedSource(
          event,
          next,
          selectionSequence,
          emit,
        );
        if (!persisted) return;
        _pendingRestoredCuratedList = null;
        await _restartFeed(next, emit, subscribedLists: subscribedLists);
        return;
      }
    }
    if (!state.isSubscribedListSelected) {
      emit(state.copyWith(subscribedLists: subscribedLists));
      return;
    }

    // Mirror restoreSource: if the currently selected subscribed list is no
    // longer in the subscription set (user unsubscribed, list was deleted),
    // fall back to forYou instead of reloading an empty list source.
    final selectedId = state.source.listId;
    final selected = subscribedLists
        .where(
          (list) => list.authorScopedId == selectedId,
        )
        .firstOrNull;
    final stillSubscribed = selected != null;
    if (!stillSubscribed && !event.isAuthoritative) {
      emit(state.copyWith(subscribedLists: subscribedLists));
      return;
    }
    if (stillSubscribed &&
        _listsEqual(subscribedLists, state.subscribedLists)) {
      return;
    }
    final nextSource = selected == null
        ? const VideoFeedSource.forYou()
        : VideoFeedSource.subscribedList(
            listId: selected.authorScopedId,
            listName: selected.name,
          );

    if (!stillSubscribed) {
      final persisted = await _persistCuratedSource(
        event,
        nextSource,
        selectionSequence,
        emit,
      );
      if (!persisted) return;
    }

    if (emit.isDone ||
        _isClosing ||
        selectionSequence != _sourceSelectionSequence) {
      return;
    }
    await _restartFeed(nextSource, emit, subscribedLists: subscribedLists);
  }

  bool _isCurrentCuratedSnapshot(VideoFeedCuratedListsChanged event) =>
      event.snapshot == null ||
      identical(event.snapshot, _curatedListRepository.subscriptionSnapshot);

  /// Automatic writes stay provisional until their exact snapshot and owner
  /// are still current. Discard repairs the latest shared choice even after
  /// this bloc closes or a replacement bloc claims the account's storage.
  ///
  /// A refused native write applies [source] for this session only, as
  /// [FeedModePreferenceStore.persist] does for explicit choices.
  Future<bool> _persistCuratedSource(
    VideoFeedCuratedListsChanged event,
    VideoFeedSource source,
    int selectionSequence,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    bool isCurrent() =>
        !emit.isDone &&
        !_isClosing &&
        selectionSequence == _sourceSelectionSequence &&
        _isCurrentCuratedSnapshot(event);
    final ProvisionalFeedModeWrite write;
    try {
      write = await _modePreferences._prepare(source);
    } on FeedModePersistenceException catch (error, stackTrace) {
      Log.warning(
        'Home could not save the restored feed source',
        name: 'VideoFeedBloc',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      return isCurrent();
    }
    if (isCurrent() && write.accept()) return true;
    await write.discard();
    return false;
  }

  /// Handle follows, unfollows and refreshed copies of followed people lists.
  ///
  /// The selected list going away falls back to For You, as an unsubscribed
  /// curated list does. Its members changing reloads it, since the feed is
  /// exactly those members' videos. Anything else only updates the menu.
  Future<void> _onFollowedPeopleListsChanged(
    VideoFeedFollowedPeopleListsChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final followed = event.followedPeopleLists;
    final pending = _pendingRestoredPeopleList;
    if (pending != null) {
      for (final result in followed) {
        if (result.ownerPubkey != pending.ownerPubkey ||
            result.list.id != pending.listId) {
          continue;
        }
        _pendingRestoredPeopleList = null;
        await _restartFeed(
          VideoFeedSource.peopleList(
            listId: result.list.id,
            listName: result.list.name,
            listOwnerPubkey: result.ownerPubkey,
          ),
          emit,
          followedPeopleLists: followed,
        );
        return;
      }
    }
    if (_activeSourceSelection != null) {
      // The visible source can still be the old one while an explicit choice
      // awaits storage. Reconcile once it has finished, so an automatic
      // fallback cannot overwrite the newer intent using old state.
      _deferredFollowedPeopleLists = event;
      return;
    }
    if (_listsEqual(followed, state.followedPeopleLists)) return;

    final selectionSequence = _sourceSelectionSequence;
    final sequence = ++_followedListsSequence;
    final updated = state.copyWith(followedPeopleLists: followed);
    final source = state.source;
    if (source.type != VideoFeedSourceType.peopleList) {
      emit(updated);
      return;
    }

    final before = state.selectedPeopleList;
    final after = updated.selectedPeopleList;
    if (after == null) {
      _loadGeneration++;
      _paginationGeneration++;
      // Retain those invalidations before awaiting the follow-status read.
      emit(
        state.copyWith(
          followedPeopleLists: followed,
          status: VideoFeedStatus.loading,
          videos: [],
          isLoadingMore: false,
        ),
      );
      final stillFollowed = await _isStillFollowed(
        FollowedPeopleListRef(
          ownerPubkey: source.listOwnerPubkey!,
          listId: source.listId!,
        ),
      );
      bool isSuperseded() =>
          emit.isDone ||
          _isClosing ||
          state.source != source ||
          sequence != _followedListsSequence ||
          selectionSequence != _sourceSelectionSequence;
      if (isSuperseded()) return;
      const fallback = VideoFeedSource.forYou();
      // A missing cached copy is not an unfollow; preserve the restart choice.
      if (stillFollowed) {
        _pendingRestoredPeopleList = FollowedPeopleListRef(
          ownerPubkey: source.listOwnerPubkey!,
          listId: source.listId!,
        );
      } else if (!await _persistPeopleListFallback(
        fallback,
        selectionSequence,
        emit,
      )) {
        return;
      }
      if (isSuperseded()) return;
      await _restartFeed(fallback, emit, followedPeopleLists: followed);
      return;
    }
    if (before == null ||
        !_listsEqual(before.list.pubkeys, after.list.pubkeys)) {
      await _restartFeed(source, emit, followedPeopleLists: followed);
      return;
    }
    emit(updated);
  }

  /// Saves the automatic fall back to [fallback] unless the viewer chose a
  /// source meanwhile, and says whether the fallback should go ahead.
  ///
  /// A write that fails does not stop it: the feed still has to leave a list
  /// that is no longer followed, and the next start repairs what is stored.
  Future<bool> _persistPeopleListFallback(
    VideoFeedSource fallback,
    int selectionSequence,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    bool isCurrent() =>
        !emit.isDone &&
        !_isClosing &&
        selectionSequence == _sourceSelectionSequence;
    try {
      final write = await _modePreferences._prepare(fallback);
      if (isCurrent() && write.accept()) return true;
      await write.discard();
      return false;
    } on Object catch (error, stackTrace) {
      Log.warning(
        'VideoFeedBloc: could not save the fall back from an unfollowed list',
        name: 'VideoFeedBloc',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      return isCurrent();
    }
  }

  /// Clears the feed and loads [source] from the network, carrying whichever
  /// list collection just changed into the loading state.
  Future<void> _restartFeed(
    VideoFeedSource source,
    Emitter<VideoFeedBlocState> emit, {
    List<CuratedList>? subscribedLists,
    List<PeopleListSearchResult>? followedPeopleLists,
  }) async {
    emit(
      state.copyWith(
        status: VideoFeedStatus.loading,
        source: source,
        videos: [],
        hasMore: true,
        isLoadingMore: false,
        clearError: true,
        subscribedLists: subscribedLists,
        followedPeopleLists: followedPeopleLists,
        videoListSources: const {},
        listOnlyVideoIds: const {},
        clearPaginationCursor: true,
        currentIndex: 0,
      ),
    );

    final feedLoad = _feedTracker?.startFeedLoad(
      source.mode.name,
      reason: FeedLoadReason.refresh,
    );

    await _loadVideos(
      source,
      emit,
      feedLoad: feedLoad,
      skipCache: true,
      startsNewFeedSession: true,
    );
  }

  /// Drops a video announced on the removal bus without waiting for a refresh.
  ///
  /// The bus carries deletions and block or mute sweeps. Sweeps are
  /// reversible, so only the announced id is matched: an earlier removal may
  /// belong to a video that came back, and a repeated id removes it again.
  /// A deletion also drops other versions of the same addressable video,
  /// which the bus does not announce when the service never cached them.
  void _onVideoRemoved(
    VideoFeedVideoRemoved event,
    Emitter<VideoFeedBlocState> emit, {
    Set<FeedHiddenReason> reasons = const {},
  }) {
    if (_isClosing ||
        (event.removalGeneration != null &&
            event.removalGeneration != _removalGeneration)) {
      return;
    }
    final videoId = event.videoId.toLowerCase();
    bool isRemoved(VideoEvent video) =>
        video.id.toLowerCase() == videoId ||
        _removalRepository.isVideoKnownDeleted(video);
    _classicSession?.reapplyFilters(keep: (video) => !isRemoved(video));
    final removedBeforeCursor = state.videos
        .take(state.currentIndex)
        .where(isRemoved)
        .length;
    final removedVideos = state.videos.where(isRemoved).toList();
    final survivors = state.videos.where((video) => !isRemoved(video)).toList();
    final removedVisibleVideo = survivors.length != state.videos.length;
    final removedIds = {
      videoId,
      ...removedVideos.map((video) => video.id.toLowerCase()),
    };
    final nextHiddenReasons = removedVisibleVideo && survivors.isEmpty
        ? (reasons.isNotEmpty
              ? reasons
              : removedVideos.any(_removalRepository.isBlocked)
              ? _blockReasons(removedVideos.where(_removalRepository.isBlocked))
              : const {FeedHiddenReason.unavailable})
        : state.hiddenReasons;
    emit(
      state.copyWith(
        videos: survivors,
        hiddenReasons: nextHiddenReasons,
        currentIndex: survivors.isEmpty
            ? 0
            : (state.currentIndex - removedBeforeCursor).clamp(
                0,
                survivors.length - 1,
              ),
        videoListSources: Map.of(state.videoListSources)
          ..removeWhere((id, _) => removedIds.contains(id.toLowerCase())),
        listOnlyVideoIds: {
          for (final id in state.listOnlyVideoIds)
            if (!removedIds.contains(id.toLowerCase())) id,
        },
      ),
    );
    if (removedVisibleVideo && _usesHomeFeedCache(state.source)) {
      // Replaces a pending swipe write, which may still contain the video.
      _resumeManager.persistNow(
        pubkey: _userPubkey,
        mode: state.source.mode.name,
        videos: state.videos,
        activeIndex: state.currentIndex,
      );
    }
  }

  void _onVideoReplaced(
    VideoFeedVideoReplaced event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    final republished = event.video;
    final address = republished.addressableId;
    if (address == null) return;
    _classicSession?.replaceVideoRevision(republished);
    final index = state.videos.indexWhere(
      (video) =>
          video.addressableId == address &&
          isNewerVideoRevision(republished, video),
    );
    if (index == -1) return;

    final previous = state.videos[index];
    final merged = mergeRepublishedVideo(previous, republished);
    final reasons = <FeedHiddenReason>{};
    final allowed = _removalRepository.applyContentPreferences(
      [merged],
      onHidden: reasons.add,
      // Only a list can hold a thread-only reply.
      includeReplyOnly:
          state.source.type == VideoFeedSourceType.subscribedList ||
          state.videoListSources.containsKey(previous.id),
    );
    if (allowed.isEmpty) {
      _onVideoRemoved(
        VideoFeedVideoRemoved(previous.id),
        emit,
        reasons: reasons,
      );
      return;
    }
    final videos = [...state.videos];
    videos[index] = allowed.single;
    final listSources = Map.of(state.videoListSources);
    final listOnlyIds = {...state.listOnlyVideoIds};
    if (listSources.remove(previous.id) case final sources?) {
      listSources[republished.id] = sources;
    }
    if (listOnlyIds.remove(previous.id)) listOnlyIds.add(republished.id);
    emit(
      state.copyWith(
        videos: videos,
        videoListSources: listSources,
        listOnlyVideoIds: listOnlyIds,
      ),
    );

    if (_usesHomeFeedCache(state.source)) {
      _resumeManager.persistNow(
        pubkey: _userPubkey,
        mode: state.source.mode.name,
        videos: videos,
        activeIndex: state.currentIndex,
      );
    }
  }

  /// Drops a confirmed-unavailable video the viewer has not reached yet,
  /// through the deletion path. The current video and earlier ones stay:
  /// removing them tears down the player that is playing, and every later
  /// read filters them out.
  void _onVideoUnavailable(
    VideoFeedVideoUnavailable event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    final videoId = event.videoId.toLowerCase();
    final classicSession =
        state.source.type == VideoFeedSourceType.classic &&
            _isAdaptiveClassicsAllowed
        ? _classicSession
        : null;
    final snapshot = classicSession?.state;
    final index = (snapshot?.videos ?? state.videos).indexWhere(
      (video) => video.id.toLowerCase() == videoId,
    );
    if (index <= (snapshot?.currentIndex ?? state.currentIndex)) return;
    if (classicSession != null) {
      classicSession.reapplyFilters();
      return;
    }
    _onVideoRemoved(VideoFeedVideoRemoved(event.videoId), emit);
  }

  /// Drops late results for removals that were deletions, and videos whose
  /// media was confirmed unavailable. Block and mute sweeps share the bus but
  /// are reversible, so an unblocked author's video may come back on a later
  /// read.
  List<VideoEvent> _withoutRemovedVideos(
    Iterable<VideoEvent> videos, {
    bool filterUnavailable = true,
  }) {
    final isUnavailable = filterUnavailable ? _unavailableFilter : null;
    return videos
        .where((video) => !_removalRepository.isVideoKnownDeleted(video))
        .where((video) => isUnavailable == null || !isUnavailable(video.id))
        .toList();
  }

  /// Handle blocklist changes.
  ///
  /// When [event.blockedPubkey] is provided, removes that user's videos
  /// from the current state instantly (no network call). When null,
  /// filters the current videos against the full blocklist in-memory.
  ///
  /// Then reads the followed people lists again: a list whose owner is blocked
  /// is left out of what the repository returns, but blocking changes neither
  /// the follows nor the copies it watches, so nothing else would say so.
  Future<void> _onBlocklistChanged(
    VideoFeedBlocklistChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    _removeBlockedVideos(event.blockedPubkey, emit);

    // A set read before a newer one was applied must not overwrite it, so read
    // again until no other update landed while the read was in flight.
    List<PeopleListSearchResult>? followed;
    int appliedBeforeRead;
    do {
      appliedBeforeRead = _followedListsSequence;
      followed = await _readFollowedPeopleLists();
      if (followed == null || emit.isDone) return;
    } while (appliedBeforeRead != _followedListsSequence);
    await _onFollowedPeopleListsChanged(
      VideoFeedFollowedPeopleListsChanged(followed),
      emit,
    );
  }

  void _removeBlockedVideos(
    String? pubkey,
    Emitter<VideoFeedBlocState> emit,
  ) {
    final classicSession = _classicSession;
    if (state.source.type == VideoFeedSourceType.classic &&
        _isAdaptiveClassicsAllowed &&
        classicSession != null) {
      classicSession.reapplyFilters();
      _onClassicsSessionChanged(
        _VideoFeedClassicsSessionChanged(classicSession),
        emit,
      );
      return;
    }
    if (pubkey != null) {
      final filtered = state.videos.where((v) => v.pubkey != pubkey).toList();
      if (filtered.length != state.videos.length) {
        emit(
          state.copyWith(
            videos: filtered,
            hiddenReasons: filtered.isEmpty
                ? _blockReasons(state.videos)
                : const {},
          ),
        );
      }
      return;
    }

    // General blocklist change — filter current videos in-memory.
    final service = _blocklistRepository;
    if (service == null) return;

    final filtered = service.filterContent<VideoEvent>(
      state.videos,
      (v) => v.pubkey,
    );
    if (filtered.length != state.videos.length) {
      emit(
        state.copyWith(
          videos: filtered,
          hiddenReasons: filtered.isEmpty
              ? _blockReasons(state.videos)
              : const {},
        ),
      );
    }
  }

  /// Why a block hid [videos], as the policy may tell the viewer.
  Set<FeedHiddenReason> _blockReasons(Iterable<VideoEvent> videos) => {
    for (final video in videos)
      _removalRepository.hiddenReasonFor(video, VideoVisibilityRule.blocked),
  };

  /// Load videos for the specified mode.
  ///
  /// On a cache-eligible load ([skipCache] false), serves the filtered resume
  /// window before fetching fresh data. [HomeFeedResumeManager] keeps the active
  /// video and its lookahead when splicing in the fresh result.
  ///
  /// For the home feed, does NOT wait for the follow list to initialize.
  /// Instead, the follow-list stream subscription (set up in [_onStarted])
  /// drives recovery: when the follow list arrives via
  /// [VideoFeedFollowingListChanged], the handler decides whether to show
  /// the `noFollowedUsers` CTA or refresh the feed.
  Future<void> _loadVideos(
    VideoFeedSource source,
    Emitter<VideoFeedBlocState> emit, {
    FeedLoadHandle? feedLoad,
    bool skipCache = false,
    bool revalidate = false,
    bool preserveCurrentVideo = false,
    List<VideoEvent>? prefetchedCachedVideos,
    bool startsNewFeedSession = false,
  }) async {
    final continuesBadgeSnapshot =
        !startsNewFeedSession &&
        source.type == VideoFeedSourceType.following &&
        state.source == source &&
        state.status == VideoFeedStatus.success &&
        state.paginationCursor != null &&
        _followingFeed.hasBadgeAuthors;
    final generation = ++_loadGeneration;
    // Retire a still-visible badge page only when its replacement commits.
    if (!continuesBadgeSnapshot) {
      _paginationGeneration++;
      if (state.isLoadingMore) emit(state.copyWith(isLoadingMore: false));
    }
    final nextFeedSessionRevision = startsNewFeedSession
        ? state.feedSessionRevision + 1
        : state.feedSessionRevision;
    bool canEmit() =>
        generation == _loadGeneration && _canEmitForSource(source, emit);
    try {
      final servedCache =
          prefetchedCachedVideos?.isNotEmpty ??
          await _maybeServeCachedFeed(
            source,
            emit,
            skipCache,
            feedLoad,
            generation: generation,
            feedSessionRevision: nextFeedSessionRevision,
          );
      if (!canEmit()) return;

      // `revalidate` serves the cached window *and* forces a fresh fetch.
      // `skipCache` alone cannot express that: it also suppresses the served
      // window, which would blank the screen, and at the repository layer it
      // reseeds For You recommendations and triggers the New feed's
      // pull-to-refresh relay merge — neither belongs on a session start.
      // Without `revalidate` a warm start reads the repository's in-memory
      // feed cache — which carries no TTL for the home, latest, and
      // recommended first-page entries — so the follow-up fetch answers
      // from the same entry it is meant to refresh.
      if (source.type == VideoFeedSourceType.classic) {
        _detachClassicSessionIfDisallowed(emit);
      }
      var fetchedClassicSession = source.type == VideoFeedSourceType.classic
          ? _classicSession
          : null;
      var result = fetchedClassicSession != null
          ? await fetchedClassicSession.loadInitial(refresh: skipCache)
          : await _fetchVideosForSource(
              source,
              skipCache: skipCache,
              revalidate: revalidate,
              classicMerge: servedCache || preserveCurrentVideo
                  ? _ClassicPageMerge.splice
                  : _ClassicPageMerge.replace,
            );
      if (!canEmit()) return;

      // If the adaptive session was detached — or the account gate closed
      // synchronously before the stream event arrived — while loadInitial was
      // in flight, ClassicFeedSession resolves to an empty page with its old
      // cursor. Retry on the current path rather than emitting an empty feed.
      if (fetchedClassicSession != null &&
          (!identical(fetchedClassicSession, _classicSession) ||
              !_isAdaptiveClassicsAllowed)) {
        _detachClassicSessionIfDisallowed(emit);
        fetchedClassicSession = _classicSession;
        result = fetchedClassicSession != null
            ? await fetchedClassicSession.loadInitial(refresh: skipCache)
            : await _fetchClassicPage(
                skipCache: skipCache,
                merge: servedCache || preserveCurrentVideo
                    ? _ClassicPageMerge.splice
                    : _ClassicPageMerge.replace,
              );
        if (!canEmit()) return;
      }

      var validVideos = _withoutRemovedVideos(result.videos)
          .where((v) => v.videoUrl != null && v.isSupportedOnCurrentPlatform)
          .toList();

      if (source.type == VideoFeedSourceType.forYou) {
        validVideos = ForYouCreatorPreferences.applyToPage(
          validVideos,
          _sharedPreferences,
          _userPubkey,
        );
      }

      _lastRefreshedAt = DateTime.now();

      // Keep the active video + one lookahead from the served cache and
      // replace the rest with fresh results, so fresh content appears right
      // after the current video. The active controller is preserved by
      // InfiniteVideoFeed's common-prefix handling, so it does not restart.
      final mergedVideos = servedCache || preserveCurrentVideo
          ? _resumeManager.splice(
              existing: state.videos,
              fresh: validVideos,
              currentIndex: state.currentIndex,
            )
          : validVideos;
      final activeClassicSession =
          fetchedClassicSession != null &&
              identical(fetchedClassicSession, _classicSession) &&
              _isAdaptiveClassicsAllowed
          ? fetchedClassicSession
          : null;
      final displayedVideos =
          source.type == VideoFeedSourceType.classic &&
              activeClassicSession != null
          ? _withoutRemovedVideos(
              activeClassicSession.state.videos,
              filterUnavailable: false,
            )
          : source.type == VideoFeedSourceType.newVideos
          ? filterNewFeedVideos(mergedVideos)
          : mergedVideos;

      if (feedLoad != null) {
        _feedTracker?.markFirstVideosReceived(feedLoad, displayedVideos.length);
      }
      _paginationGeneration++;
      emit(
        state.copyWith(
          status: VideoFeedStatus.success,
          videos: displayedVideos,
          hiddenReasons: displayedVideos.isEmpty
              ? {
                  ...result.hiddenReasons,
                  if (result.videos.isNotEmpty && validVideos.isEmpty)
                    FeedHiddenReason.unavailable,
                }
              : const {},
          currentIndex:
              source.type == VideoFeedSourceType.classic &&
                  activeClassicSession != null
              ? activeClassicSession.state.currentIndex
              : state.currentIndex,
          coordination: state.coordination.copyWith(
            newVideosUntil: source.type == VideoFeedSourceType.newVideos
                ? _oldestTimestamp(result.videos)
                : null,
            // A fresh first page replaces a detached session's slice, unless
            // the splice kept its playing prefix.
            classicsSliceFromSession:
                preserveCurrentVideo &&
                state.coordination.classicsSliceFromSession,
          ),
          isLoadingMore: false,
          hasMore: _hasMoreForSource(
            source,
            result,
            fallbackHasMore:
                source.type != VideoFeedSourceType.subscribedList &&
                validVideos.isNotEmpty,
          ),
          clearError: true,
          videoListSources: result.videoListSources,
          listOnlyVideoIds: result.listOnlyVideoIds,
          paginationCursor: result.paginationCursor,
          clearPaginationCursor: result.paginationCursor == null,
          feedSessionRevision: nextFeedSessionRevision,
          seenVideosHidden: result.seenVideosHidden,
        ),
      );

      if (source.type == VideoFeedSourceType.forYou &&
          displayedVideos.isEmpty &&
          state.hasMore) {
        addIfOpen(const VideoFeedLoadMoreRequested());
      }

      if (!servedCache && displayedVideos.isNotEmpty) {
        if (feedLoad != null) {
          _feedTracker?.markFirstVisibleContent(
            feedLoad,
            displayedVideos.length,
            servedFromCache: false,
          );
        }
      }

      _scheduleNostrEnrichment(source: source, videos: displayedVideos);

      if (feedLoad != null) {
        _feedTracker?.markFreshResultCompleted(
          feedLoad,
          displayedVideos.length,
          recommendationPageCount: result.recommendationPageCount,
          followingPageCount: result.followingPageCount,
        );
      }

      // Batch-fetch creator profiles in the background to warm the Drift cache
      // without delaying resume persistence or blocking subsequent loads.
      addIfOpen(_VideoFeedCreatorProfilesRequested(validVideos));

      // Advance the resume window past the active position so the next cold
      // start opens on the next unseen video — even when the user just
      // reopens without scrolling.
      if (_usesHomeFeedCache(source)) {
        _resumeManager.persistNow(
          pubkey: _userPubkey,
          mode: source.mode.name,
          videos: state.videos,
          activeIndex: state.currentIndex,
        );
      }
    } catch (e) {
      if (!canEmit()) return;

      Log.error(
        'VideoFeedBloc: Failed to load videos - $e',
        name: 'VideoFeedBloc',
        category: LogCategory.video,
      );

      _feedTracker?.trackFeedError(
        source.mode.name,
        errorType: 'load_failed',
        errorMessage: e.toString(),
      );

      if (source.type == VideoFeedSourceType.subscribedHashtag &&
          state.videos.isNotEmpty) {
        emit(
          state.copyWith(
            status: VideoFeedStatus.failure,
            error: VideoFeedError.loadFailed,
          ),
        );
        return;
      }
      // Only show failure if we don't have cached data already displayed.
      if (state.status != VideoFeedStatus.success || state.videos.isEmpty) {
        emit(
          state.copyWith(
            status: VideoFeedStatus.failure,
            error: VideoFeedError.loadFailed,
          ),
        );
      }
    } finally {
      if (feedLoad != null) _feedTracker?.abandonFeedLoad(feedLoad);
    }
  }

  /// Serves the persisted feed for [source] at the last-viewed index when a
  /// cache-eligible (non-[skipCache]) load is requested.
  ///
  /// Returns whether a cached feed was emitted, so the caller knows to splice
  /// the fresh result in rather than replace wholesale.
  Future<bool> _maybeServeCachedFeed(
    VideoFeedSource source,
    Emitter<VideoFeedBlocState> emit,
    bool skipCache,
    FeedLoadHandle? feedLoad, {
    required int generation,
    required int feedSessionRevision,
  }) async {
    final cachedValid = await _readCachedFeed(source, skipCache: skipCache);
    if (generation != _loadGeneration) return false;
    return _emitCachedFeed(
      source,
      cachedValid,
      emit,
      feedLoad: feedLoad,
      feedSessionRevision: feedSessionRevision,
    );
  }

  Future<List<VideoEvent>> _readCachedFeed(
    VideoFeedSource source, {
    required bool skipCache,
  }) async {
    if (skipCache || !_serveCachedHomeFeed || !_usesHomeFeedCache(source)) {
      return const [];
    }

    final mode = source.mode.name;
    return _resumeManager.readServeableWindow(
      pubkey: _userPubkey,
      mode: mode,
    );
  }

  bool _emitCachedFeed(
    VideoFeedSource source,
    List<VideoEvent> cachedValid,
    Emitter<VideoFeedBlocState> emit, {
    VideoFeedBlocState? baseState,
    int? feedSessionRevision,
    bool requireCurrentSource = true,
    FeedLoadHandle? feedLoad,
  }) {
    if (emit.isDone) return false;
    if (requireCurrentSource && state.source != source) return false;

    final survivingVideos = _withoutRemovedVideos(
      source.type == VideoFeedSourceType.classic
          ? filterCachedClassicsForWarmup(
              cachedValid,
              preferences: _sharedPreferences,
              viewerPubkey: _userPubkey,
            )
          : cachedValid,
    );
    if (survivingVideos.isEmpty) return false;
    final mode = source.mode.name;
    // The cached window already starts at the resume position (already-watched
    // videos were dropped on write), so it is served at index 0.
    if (feedLoad != null) {
      _feedTracker?.markFirstVideosReceived(feedLoad, survivingVideos.length);
    }
    emit(
      (baseState ?? state).copyWith(
        status: VideoFeedStatus.success,
        videos: survivingVideos,
        coordination: state.coordination.copyWith(newVideosUntil: null),
        currentIndex: 0,
        hasMore: true,
        clearPaginationCursor: true,
        clearError: true,
        feedSessionRevision: feedSessionRevision,
      ),
    );
    if (feedLoad != null) {
      _feedTracker?.markFirstVisibleContent(
        feedLoad,
        survivingVideos.length,
        servedFromCache: true,
      );
    }
    // Advance the resume point immediately so a quick reopen (before the fresh
    // fetch lands and the load-time write runs) still opens on the next video
    // rather than this one again.
    _resumeManager.persistNow(
      pubkey: _userPubkey,
      mode: mode,
      videos: survivingVideos,
      activeIndex: 0,
    );
    return true;
  }

  /// Records the active video index and advances the resume window.
  ///
  /// Only persists on a genuine index change, so the index-0 echo emitted when
  /// the feed first mounts (or after a cold-start serve) doesn't double-write
  /// (the load already persisted the window).
  final _taste = HomeSessionTaste();

  void _onSwipeMeasured(
    VideoFeedSwipeMeasured event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    if (state.source.type != VideoFeedSourceType.forYou || event.index >= 20) {
      return;
    }
    final video = state.videos.elementAtOrNull(event.index);
    if (video == null ||
        video.id != event.id ||
        video.homePlacement?.cold != true) {
      return;
    }
    _taste.record(
      video,
      event.watched,
      state.feedSessionRevision,
      liked: event.liked,
    );
    final videos = _taste.rank(state.videos, event.index, state.currentIndex);
    if (videos != null) emit(state.copyWith(videos: videos));
  }

  void _onActiveIndexChanged(
    VideoFeedActiveIndexChanged event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    final index = event.index < 0 ? 0 : event.index;
    if (state.source.type == VideoFeedSourceType.classic) {
      if (index < state.videos.length) {
        _classicSession?.activateVideo(state.videos[index]);
      }
    }
    if (state.currentIndex == index) return;
    emit(state.copyWith(currentIndex: index));

    if (_usesHomeFeedCache(state.source)) {
      // The index emit above stays immediate so the splice and resume-restore
      // listener react without delay; the disk write is debounced.
      _resumeManager.schedulePersist(
        pubkey: _userPubkey,
        mode: state.source.mode.name,
        videos: state.videos,
        activeIndex: index,
      );
    }
  }

  int? _oldestTimestamp(List<VideoEvent> videos) => videos.isEmpty
      ? null
      : videos.map((v) => v.createdAt).reduce((a, b) => a < b ? a : b);

  /// Whether [source] has another page after [result].
  ///
  /// A short page is not the end: the client drops malformed rows. A
  /// cursor-only feed ends when the repository returns no cursor; the rest
  /// follow the repository's `hasMore`, or [fallbackHasMore] when it is unset.
  bool _hasMoreForSource(
    VideoFeedSource source,
    HomeFeedResult result, {
    required bool fallbackHasMore,
  }) {
    final upstreamHasMore = result.hasMore ?? fallbackHasMore;
    // New Videos falls back to `until` and subscribed lists never carry a
    // cursor, so only a cursor-only feed reads a missing cursor as the end.
    if (!_isCursorOnly(source)) return upstreamHasMore;

    return upstreamHasMore && result.paginationCursor != null;
  }

  /// Fetch videos for a specific mode from the repository.
  ///
  /// Returns [HomeFeedResult] for all modes. For home/forYou, includes
  /// curated list attribution metadata. For other modes, returns a
  /// result with empty attribution.
  ///
  /// When [skipCache] is `false` (default), the repository may return
  /// a previously cached result from the [InMemoryFeedCache] without
  /// a network round-trip. Pass `true` for refresh and auto-refresh
  /// flows that must hit the network.
  ///
  /// [revalidate] bypasses the in-memory cache read only, for session-start
  /// revalidation: it does not reseed For You recommendations and does not
  /// trigger the New feed's pull-to-refresh relay merge. Classics ignores
  /// it: the adaptive session keeps its own queue, and the archive-only path
  /// keeps its deliberate 15-minute cache so re-entry resumes the same
  /// opening.
  Future<HomeFeedResult> _fetchVideosForSource(
    VideoFeedSource source, {
    int? until,
    String? paginationCursor,
    bool skipCache = false,
    bool revalidate = false,
    int? paginationGeneration,
    _ClassicPageMerge classicMerge = _ClassicPageMerge.replace,
  }) => switch (source.type) {
    VideoFeedSourceType.forYou =>
      paginationCursor == null
          ? _videosRepository.getRecommendedVideos(
              userPubkey: _userPubkey,
              until: until,
              skipCache: skipCache,
              revalidate: revalidate,
            )
          : _videosRepository.getRecommendedVideos(
              userPubkey: _userPubkey,
              sessionTopics: _taste.headerFor(state.feedSessionRevision),
              seedVideoId: _taste.seedFor(state.feedSessionRevision),
              cursor: paginationCursor,
              skipCache: skipCache,
              revalidate: revalidate,
            ),
    VideoFeedSourceType.following => _fetchFollowingWithBadges(
      cursor: paginationCursor,
      paginationGeneration: paginationGeneration,
    ),
    VideoFeedSourceType.subscribedHashtag => _fetchHashtagVideos(
      source.hashtag!,
      skipCache: skipCache,
    ),
    VideoFeedSourceType.subscribedList =>
      _videosRepository
          .getVideosForList(
            _curatedListRepository.getOrderedVideoIds(source.listId!),
          )
          .then((videos) => HomeFeedResult(videos: videos)),
    VideoFeedSourceType.peopleList =>
      _videosRepository
          .getVideosByAuthors(
            authorPubkeys:
                state.followedPeopleListFor(source)?.list.pubkeys ?? const [],
            until: until,
          )
          .then((videos) => HomeFeedResult(videos: videos)),
    VideoFeedSourceType.newVideos =>
      paginationCursor == null
          ? _videosRepository.getNewVideos(
              until: until,
              skipCache: skipCache,
              revalidate: revalidate,
            )
          : _videosRepository.getNewVideos(
              cursor: paginationCursor,
              skipCache: skipCache,
              revalidate: revalidate,
            ),
    // Classics paginates by an opaque cursor, so `until` does not apply.
    // `revalidate` does not either: the adaptive session keeps its own queue,
    // and the archive-only path's 15-minute first-page cache exists so
    // re-entry resumes the same opening.
    VideoFeedSourceType.classic => _fetchClassicPage(
      cursor: paginationCursor,
      skipCache: skipCache,
      merge: classicMerge,
    ),
  };

  Future<HomeFeedResult> _fetchClassicPage({
    String? cursor,
    bool skipCache = false,
    _ClassicPageMerge merge = _ClassicPageMerge.replace,
  }) async {
    final loadGeneration = _loadGeneration;
    final paginationGeneration = _paginationGeneration;
    bool isCurrent() =>
        !_isClosing &&
        state.source.type == VideoFeedSourceType.classic &&
        loadGeneration == _loadGeneration &&
        (merge != _ClassicPageMerge.append ||
            paginationGeneration == _paginationGeneration);

    final page = await _videosRepository.getClassicVideos(
      cursor: cursor,
      skipCache: skipCache,
      archiveOnly: true,
    );
    final decorate = _decorateClassicPage;
    if (decorate == null || !isCurrent()) return page;

    List<VideoEvent> prefix() => switch (merge) {
      _ClassicPageMerge.replace => const <VideoEvent>[],
      _ClassicPageMerge.splice => _resumeManager.prefixForSplice(
        existing: state.videos,
        currentIndex: state.currentIndex,
      ),
      _ClassicPageMerge.append => state.videos,
    };
    final mix = await decorate(page, prefix());
    if (!isCurrent()) return page;
    final decorated = mix(prefix());
    return decorated.withVideos(
      _removalRepository.applyContentPreferences(decorated.videos),
    );
  }

  Future<HomeFeedResult> _fetchHashtagVideos(
    String hashtag, {
    required bool skipCache,
  }) async {
    if (skipCache) {
      _videosRepository.clearInMemoryFeedCache(
        key: 'hashtag:${hashtag.trim().toLowerCase()}',
      );
    }
    final result = await _videosRepository.getHashtagFeedVideos(
      hashtag: hashtag,
    );
    if (!result.succeeded) throw Exception('Could not load hashtag feed');
    final seen = <String>{};
    return HomeFeedResult(
      videos: result.videos.where((video) => seen.add(video.id)).toList(),
      hasMore: false,
    );
  }

  Future<HomeFeedResult> _fetchFollowingWithBadges({
    String? cursor,
    int? paginationGeneration,
  }) {
    final requestSequence = _loadGeneration;
    return _followingFeed.loadPage(
      cursor: cursor,
      includeSeen: state.includesSeenVideos,
      ownsRequest: () =>
          requestSequence == _loadGeneration &&
          (paginationGeneration == null ||
              paginationGeneration == _paginationGeneration) &&
          !_isClosing &&
          !isClosed,
      isActive: () => !_isClosing && !isClosed,
    );
  }

  int _reconcileCurrentIndex({
    required List<VideoEvent> previousVideos,
    required int previousIndex,
    required List<VideoEvent> nextVideos,
  }) {
    if (nextVideos.isEmpty) return 0;
    if (previousIndex >= 0 && previousIndex < previousVideos.length) {
      final active = previousVideos[previousIndex];
      final activeId = active.id.toLowerCase();
      final activeKey = active.feedDedupKey;
      final byId = nextVideos.indexWhere(
        (v) => v.id.toLowerCase() == activeId,
      );
      if (byId >= 0) return byId;
      final byCoord = nextVideos.indexWhere(
        (v) => v.feedDedupKey == activeKey,
      );
      if (byCoord >= 0) return byCoord;
      final removedBefore = previousVideos
          .take(previousIndex)
          .where(
            (v) => !nextVideos.any(
              (n) =>
                  n.id.toLowerCase() == v.id.toLowerCase() ||
                  n.feedDedupKey == v.feedDedupKey,
            ),
          )
          .length;
      return (previousIndex - removedBefore).clamp(0, nextVideos.length - 1);
    }
    return previousIndex.clamp(0, nextVideos.length - 1);
  }

  void _scheduleNostrEnrichment({
    required VideoFeedSource source,
    required List<VideoEvent> videos,
  }) {
    final enrichVideos = _enrichVideos;
    if (enrichVideos == null ||
        videos.isEmpty ||
        !_shouldEnrichSource(source)) {
      return;
    }

    final snapshot = List<VideoEvent>.unmodifiable(videos);
    final sourceIds = {for (final video in snapshot) video.id.toLowerCase()};
    final baselineById = {
      for (final video in snapshot) video.id.toLowerCase(): video,
    };

    unawaited(
      enrichVideos(snapshot)
          .then((enrichedVideos) {
            if (isClosed || identical(enrichedVideos, snapshot)) return;
            add(
              VideoFeedEnrichmentReady(
                source: source,
                enrichedVideos: enrichedVideos,
                sourceIds: sourceIds,
                baselineById: baselineById,
              ),
            );
          })
          .catchError((Object error, StackTrace stackTrace) {
            if (!isClosed) {
              addError(
                Reportable(error, context: '_scheduleNostrEnrichment'),
                stackTrace,
              );
            }
          }),
    );
  }

  void _onEnrichmentReady(
    VideoFeedEnrichmentReady event,
    Emitter<VideoFeedBlocState> emit,
  ) {
    if (state.source != event.source || state.videos.isEmpty) return;

    final enrichedById = {
      for (final video in event.enrichedVideos) video.id.toLowerCase(): video,
    };

    var changed = false;
    final mergedVideos = state.videos.map((video) {
      final key = video.id.toLowerCase();
      if (!event.sourceIds.contains(key)) return video;

      final baseline = event.baselineById[key];
      if (baseline != null && !identical(video, baseline)) return video;

      final enriched = enrichedById[key];
      if (enriched == null || identical(enriched, video)) return video;

      changed = true;
      // Overlapping enrichment reads can miss different events in the batch.
      if (enriched.seriesCoordinate == null && video.seriesCoordinate != null) {
        return enriched.copyWith(seriesCoordinate: video.seriesCoordinate);
      }
      return enriched;
    }).toList();

    if (!changed) return;

    emit(
      state.copyWith(
        videos: mergedVideos,
        enrichmentRevision: state.enrichmentRevision + 1,
      ),
    );

    if (_usesHomeFeedCache(state.source)) {
      _resumeManager.persistNow(
        pubkey: _userPubkey,
        mode: state.source.mode.name,
        videos: mergedVideos,
        activeIndex: state.currentIndex,
      );
    }
  }

  /// Batch-fetch creator profiles for the given videos in the background.
  ///
  /// Runs outside the pagination handler so a slow lookup can't hold its lock.
  Future<void> _onCreatorProfilesRequested(
    _VideoFeedCreatorProfilesRequested event,
    Emitter<VideoFeedBlocState> emit,
  ) async {
    final repository = _profileRepository;
    if (repository == null || _isClosing || isClosed) return;

    final pubkeys = <String>[
      for (final pubkey in event.videos.map((video) => video.pubkey))
        if (!state.creatorProfiles.containsKey(pubkey) &&
            _pendingCreatorProfilePubkeys.add(pubkey))
          pubkey,
    ];
    if (pubkeys.isEmpty) return;

    try {
      final profiles = await repository.fetchBatchProfiles(pubkeys: pubkeys);
      if (_isClosing || isClosed || emit.isDone || profiles.isEmpty) return;
      // Creator profiles belong to this account and are shared across sources.
      emit(
        state.copyWith(
          creatorProfiles: {...state.creatorProfiles, ...profiles},
        ),
      );
    } on Object catch (error, stackTrace) {
      Log.error(
        'VideoFeedBloc: Failed to batch-fetch creator profiles',
        name: 'VideoFeedBloc',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _pendingCreatorProfilePubkeys.removeAll(pubkeys);
    }
  }
}
