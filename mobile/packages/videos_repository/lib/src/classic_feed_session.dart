// ABOUTME: Owns one independent Classics queue and its request-only context.
// ABOUTME: Adapts unseen videos while keeping reached history and next stable.

import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/src/home_feed_result.dart';
import 'package:videos_repository/src/recommendation_session_seed.dart';
import 'package:videos_repository/src/tutorial_feed_mixer.dart';
import 'package:videos_repository/src/video_merge_helpers.dart';
import 'package:videos_repository/src/video_visibility_policy.dart';

part 'classic_feed_highlights.dart';

/// Most recent outcomes a request carries as context.
const _maxRecentInteractions = 20;

/// Most recently reached videos a request carries as context.
const _maxRecentVideoIds = 10;

/// Adapt on the first swipe and then every third change of clip. Feedback
/// and pagination can still send the accumulated context sooner.
const _navigationInterval = 3;

/// Videos past the furthest reached one that adaptation keeps, so the video
/// queued next does not change under the viewer.
const _stableVideosAhead = 1;

enum _PendingAdaptation { navigation, feedback }

/// Reads a private Classics page.
///
/// Transport and fallback belong to the repository.
typedef ClassicRecommendationsLoader =
    Future<HomeFeedResult> Function(
      ClassicRecommendationsRequest request,
    );

/// Immutable queue snapshot consumed by Home and route-scoped playback blocs.
class ClassicFeedSessionState extends Equatable {
  /// Creates a queue snapshot.
  const ClassicFeedSessionState({
    this.videos = const [],
    this.hiddenReasons = const {},
    this.currentIndex = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.cursor,
  });

  /// Playback order, including reached history.
  final List<VideoEvent> videos;

  /// Why candidates were excluded when the session has no videos to show.
  final Set<FeedHiddenReason> hiddenReasons;

  /// Current position in [videos].
  final int currentIndex;

  /// Whether the repository can read another page.
  final bool hasMore;

  /// Whether one request is in flight.
  final bool isLoading;

  /// Continuation for the current session.
  final String? cursor;

  @override
  List<Object?> get props => [
    videos,
    hiddenReasons,
    currentIndex,
    hasMore,
    isLoading,
    cursor,
  ];
}

/// A single feed's domain session, independent of any widget or global grid.
///
/// Every request passes only bounded recent context.
/// This helper never publishes
/// or stores feedback. Its stream can be consumed by a BLoC or a Cubit without
/// coupling those presentation controllers to one another.
class ClassicFeedSession {
  /// Creates an independent feed, optionally anchored on a selected classic.
  ClassicFeedSession({
    required ClassicRecommendationsLoader loadPage,
    ClassicFeedPageDecorator? decoratePage,
    ClassicFeedHighlights? highlights,
    bool Function(VideoEvent video)? isProtectedPrefix,
    List<VideoEvent> initialVideos = const [],
    bool Function()? canPersonalize,
    Stream<ClassicFeedFeedback>? feedback,
    Stream<void>? privacyChanges,
    Stream<String>? removedVideoIds,
    List<VideoEvent> Function(List<VideoEvent>)? filter,
    bool Function(String videoId)? isUnavailable,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) : _loadPage = loadPage,
       _decoratePage = decoratePage,
       _highlights = highlights,
       _isProtectedPrefix = isProtectedPrefix,
       _canPersonalize = canPersonalize ?? _allowed,
       _filter = filter,
       _isUnavailable = isUnavailable,
       _preferredLanguages = preferredLanguages,
       _viewerCountry = viewerCountry,
       _updates = BehaviorSubject.seeded(
         ClassicFeedSessionState(videos: List.unmodifiable(initialVideos)),
       ) {
    _feedbackSubscription = feedback?.listen((event) {
      switch (event) {
        case ClassicFeedInteraction():
          recordInteraction(event);
        case ClassicFeedInteractionRetracted():
          forgetInteraction(event.videoId);
      }
    });
    _privacySubscription = privacyChanges?.listen((_) => resetContext());
    _removedSubscription = removedVideoIds?.listen((id) {
      _removedIds.add(id);
      reapplyFilters();
    });
    if (initialVideos.isNotEmpty) _reach(initialVideos.first.id);
  }

  static bool _allowed() => true;

  final ClassicRecommendationsLoader _loadPage;
  final ClassicFeedPageDecorator? _decoratePage;
  final ClassicFeedHighlights? _highlights;
  final bool Function(VideoEvent video)? _isProtectedPrefix;
  final bool Function() _canPersonalize;
  final List<VideoEvent> Function(List<VideoEvent>)? _filter;
  final bool Function(String videoId)? _isUnavailable;
  final List<String> _preferredLanguages;
  final String? _viewerCountry;
  final BehaviorSubject<ClassicFeedSessionState> _updates;
  final LinkedHashMap<String, ClassicFeedInteraction> _interactions =
      LinkedHashMap();
  final List<String> _recentIds = [];
  StreamSubscription<ClassicFeedFeedback>? _feedbackSubscription;
  StreamSubscription<void>? _privacySubscription;
  StreamSubscription<String>? _removedSubscription;
  final Set<String> _removedIds = {};
  String _seed = generateRecommendationSessionSeed();
  Future<HomeFeedResult>? _pending;
  Future<HomeFeedResult>? _paginationBarrier;
  int _swipesUntilAdaptation = 0;
  int _generation = 0;
  int _furthestIndex = 0;
  bool _started = false;
  bool _adaptiveAvailable = true;
  bool _active = true;
  _PendingAdaptation? _queuedAdaptation;
  bool _retryOnResume = false;
  bool _revoked = false;
  bool _disposed = false;

  /// Whether [revokePersonalization] ended personalization for this session.
  ///
  /// A loader reads this to keep the remaining pages on the archive even if
  /// the account becomes eligible again while the session is open.
  bool get personalizationRevoked => _revoked;

  /// Latest queue, available synchronously for a selected tile.
  ClassicFeedSessionState get state => _updates.value;

  /// Replays the current queue before later updates.
  Stream<ClassicFeedSessionState> get stream => _updates.stream;

  /// Completes after the in-flight read and coalesced feedback have settled.
  Future<void> get settled async {
    while (_pending != null) {
      await _pending;
    }
  }

  /// Home pauses its session when another feed source is selected.
  void setActive({required bool active}) {
    if (_disposed || _active == active) return;
    _active = active;
    if (!active) {
      _retryOnResume = _pending != null;
      _generation++;
      _queuedAdaptation = null;
    } else if (_retryOnResume) {
      _retryOnResume = false;
      _requestAdaptation();
    }
  }

  /// Reads the first page, or resumes the same independent queue.
  ///
  /// Never throws: a failed read is logged and resolves to an empty page.
  Future<HomeFeedResult> loadInitial({bool refresh = false}) async {
    if (_disposed) return const HomeFeedResult(videos: [], hasMore: false);
    reapplyFilters(keepUnavailablePrefix: false);
    setActive(active: true);
    if (refresh) {
      _started = true;
      _generation++;
      _seed = generateRecommendationSessionSeed();
      _interactions.clear();
      _recentIds.clear();
      _furthestIndex = 0;
      _swipesUntilAdaptation = 0;
      _queuedAdaptation = null;
      await settled;
      return _start(replaceAll: true);
    }
    if (_started && state.videos.isNotEmpty) return _result(state.videos);
    _started = true;
    final pending = _pending;
    return pending ?? _start();
  }

  /// Appends a page; serializes behind any in-flight tail adaptation.
  ///
  /// Never throws: a failed read is logged and resolves to an empty page.
  Future<HomeFeedResult> loadMore() async {
    if (!_started) return loadInitial();
    // The append needs the in-flight cursor. It can carry queued swipes
    // itself, but deliberate feedback must still replace the unseen tail.
    _paginationBarrier = _pending;
    await settled;
    if (_disposed || !_active || !state.hasMore) {
      return _result(const []);
    }
    // Another caller may have started this page while this one waited.
    return _pending ?? _start();
  }

  /// Records navigation immediately; no network request delays playback.
  void activate(int index) {
    if (_disposed || !_active || index < 0 || index >= state.videos.length) {
      return;
    }
    final changed = index != state.currentIndex;
    final advancing = index > _furthestIndex;
    _furthestIndex = max(_furthestIndex, index);
    if (changed) _reach(state.videos[index].id);
    // Offer a pick only ahead of playback, after the prepared neighbour.
    // A backward swipe or an overdue load must never reorder reached clips.
    final highlights = _highlights;
    final insertAt = index + 1 + _stableVideosAhead;
    final pick =
        advancing &&
            highlights != null &&
            _adaptiveAvailable &&
            _personalizationAllowed
        ? highlights._pick(
            insertAt: insertAt,
            queue: state.videos,
            interactions: _interactions,
            filter: (videos) =>
                _filterVideos(videos, keepUnavailablePrefix: false),
          )
        : null;
    _emit(
      currentIndex: index,
      videos: pick == null ? null : ([...state.videos]..insert(insertAt, pick)),
    );
    if (changed && --_swipesUntilAdaptation <= 0) {
      _swipesUntilAdaptation = _navigationInterval;
      _requestAdaptation(navigation: true);
    }
  }

  /// Resolves the actual visible video after a player-side removal or filter.
  void activateVideo(VideoEvent video) {
    reapplyFilters();
    final index = state.videos.indexWhere(
      (v) => v.feedDedupKey == video.feedDedupKey,
    );
    if (index >= 0) activate(index);
  }

  /// Incorporates an observed outcome for a video in this active queue.
  void recordInteraction(ClassicFeedInteraction interaction) {
    if (_disposed ||
        !_active ||
        !_personalizationAllowed ||
        !state.videos.any((video) => video.id == interaction.videoId)) {
      return;
    }
    final previous = _interactions[interaction.videoId];
    // A trailing partial playback segment must not undo a deliberate action or
    // a replay already observed in the same viewing run.
    if (previous != null &&
        interaction.signal != ClassicFeedSignal.positive &&
        interaction.signal != ClassicFeedSignal.less &&
        _strength(previous.signal) >= _strength(interaction.signal)) {
      return;
    }
    _interactions
      ..remove(interaction.videoId)
      ..[interaction.videoId] = interaction;
    while (_interactions.length > _maxRecentInteractions) {
      _interactions.remove(_interactions.keys.first);
    }
    // Playback reports often arrive just after the swipe that caused them.
    // Keep them for the next request without undoing navigation batching.
    if (_swipesUntilAdaptation > 0 &&
        (interaction.signal == ClassicFeedSignal.completed ||
            interaction.signal == ClassicFeedSignal.replay ||
            interaction.signal == ClassicFeedSignal.skip)) {
      return;
    }
    _requestAdaptation();
  }

  /// Reapplies live content/block preferences while preserving active identity.
  ///
  /// [keep] applies only to the current queue, so a reversible sweep does not
  /// permanently exclude a video from a later read. [keepUnavailablePrefix]
  /// keeps confirmed-unavailable videos through the current slot during live
  /// updates, so the player does not restart. An initial load or resume
  /// filters the entire queue.
  void reapplyFilters({
    bool Function(VideoEvent video)? keep,
    bool keepUnavailablePrefix = true,
  }) {
    if (_disposed || state.videos.isEmpty) return;
    _applyQueueFilters(
      state.videos,
      keep: keep,
      keepUnavailablePrefix: keepUnavailablePrefix,
    );
  }

  /// Updates an existing slot when its owner republishes a newer revision.
  void replaceVideoRevision(VideoEvent republished) {
    final address = republished.addressableId;
    if (_disposed || address == null) return;
    final index = state.videos.indexWhere(
      (video) =>
          video.addressableId == address &&
          isNewerVideoRevision(republished, video),
    );
    if (index == -1) return;
    final videos = [...state.videos];
    videos[index] = mergeRepublishedVideo(videos[index], republished);
    _applyQueueFilters(videos, keepUnavailablePrefix: true);
  }

  void _applyQueueFilters(
    List<VideoEvent> candidates, {
    required bool keepUnavailablePrefix,
    bool Function(VideoEvent video)? keep,
  }) {
    final previous = state.videos;
    final currentKey = previous[state.currentIndex].feedDedupKey;
    final reachedKeys = previous
        .take(_furthestIndex + 1)
        .map((v) => v.feedDedupKey)
        .toSet();
    final videos = _filterVideos(
      candidates,
      keepUnavailablePrefix: keepUnavailablePrefix,
    ).where((video) => keep?.call(video) ?? true).toList();
    _highlights?._checkUpcoming(videos);
    final current = videos.indexWhere((v) => v.feedDedupKey == currentKey);
    _furthestIndex = max(
      0,
      videos.lastIndexWhere((v) => reachedKeys.contains(v.feedDedupKey)),
    );
    _emit(
      videos: videos,
      currentIndex: current < 0
          ? min(state.currentIndex, max(0, videos.length - 1))
          : current,
    );
  }

  /// Removes retracted explicit intent without publishing another event.
  void forgetInteraction(String videoId) {
    if (_interactions.remove(videoId) != null) _requestAdaptation();
  }

  /// Rotates the request context at account or consent boundaries.
  void resetContext() {
    if (_disposed || _revoked) return;
    _generation++;
    _adaptiveAvailable = true;
    _swipesUntilAdaptation = 0;
    _seed = generateRecommendationSessionSeed();
    _interactions.clear();
    _recentIds.clear();
    final highlights = _highlights;
    final pending = highlights?._upcoming;
    if (pending != null) {
      reapplyFilters(
        keep: (video) => video.feedDedupKey != pending.feedDedupKey,
      );
    }
    _emit(clearCursor: true, hasMore: true);
    if (_started && _active) _requestAdaptation();
  }

  /// Ends personalization when the account stops being eligible for it.
  ///
  /// The videos the viewer has reached stay, so whatever is playing keeps
  /// playing if it still passes the content filters. Ranked videos not yet
  /// reached are dropped, along with the in-flight read, the recent context
  /// and the adaptive cursor. Later feedback and navigation no longer adapt the
  /// queue, and the next page is read without personal context, so the loader
  /// can serve it from the archive. Irreversible for this session.
  void revokePersonalization() {
    if (_disposed || _revoked) return;
    _revoked = true;
    _generation++;
    _adaptiveAvailable = false;
    _queuedAdaptation = null;
    _retryOnResume = false;
    _interactions.clear();
    _recentIds.clear();
    if (state.videos.isNotEmpty) {
      _applyQueueFilters(
        state.videos.take(_furthestIndex + 1).toList(),
        keepUnavailablePrefix: true,
      );
    }
    _emit(clearCursor: true, hasMore: true);
    // Started directly rather than through [loadMore], so the read is pending
    // before this returns. A superseded read still in flight discards itself.
    if (_started && _active) unawaited(_start());
  }

  bool get _personalizationAllowed => !_revoked && _canPersonalize();

  void _reach(String id) {
    final highlights = _highlights;
    if (highlights != null && highlights._upcoming?.id == id) {
      highlights._upcoming = null;
    }
    _recentIds
      ..remove(id)
      ..add(id);
    if (_recentIds.length > _maxRecentVideoIds) _recentIds.removeAt(0);
  }

  int _strength(ClassicFeedSignal signal) => switch (signal) {
    ClassicFeedSignal.skip => 0,
    ClassicFeedSignal.completed => 1,
    ClassicFeedSignal.replay => 2,
    ClassicFeedSignal.positive || ClassicFeedSignal.less => 3,
  };

  void _requestAdaptation({bool navigation = false}) {
    if (_disposed || !_active || !_started || !_adaptiveAvailable) return;
    if (_pending != null) {
      if (navigation) {
        _queuedAdaptation ??= _PendingAdaptation.navigation;
      } else {
        _queuedAdaptation = _PendingAdaptation.feedback;
      }
      return;
    }
    unawaited(_start(replaceTail: true));
  }

  Future<HomeFeedResult> _start({
    bool replaceTail = false,
    bool replaceAll = false,
  }) {
    final generation = _generation;
    final allowed = _personalizationAllowed;
    final videos = state.videos;
    final anchor = videos.isEmpty ? null : videos[state.currentIndex].id;
    final request = ClassicRecommendationsRequest(
      seed: _seed,
      cursor: replaceAll ? null : state.cursor,
      recentInteractions: allowed
          ? List.unmodifiable(_interactions.values)
          : const [],
      recentVideoIds: allowed ? List.unmodifiable(_recentIds) : const [],
      anchorVideoId: allowed ? anchor : null,
      preferredLanguages: _preferredLanguages,
      viewerCountry: _viewerCountry,
    );
    _emit(isLoading: true);
    final completion = Completer<HomeFeedResult>();
    final pending = _pending = completion.future;
    unawaited(
      _read(
        request,
        generation,
        pending: pending,
        replaceTail: replaceTail,
        replaceAll: replaceAll,
      ).then(completion.complete),
    );
    return pending;
  }

  Future<HomeFeedResult> _read(
    ClassicRecommendationsRequest request,
    int generation, {
    required Future<HomeFeedResult> pending,
    required bool replaceTail,
    required bool replaceAll,
  }) async {
    try {
      var result = await _loadPage(request);
      if (_disposed || !_active || generation != _generation) {
        return _result(const []);
      }
      _adaptiveAvailable = !_revoked && result.recommendationPageCount > 0;
      List<VideoEvent> preservedFrom(List<VideoEvent> queue) {
        if (replaceAll) return const [];
        if (!replaceTail || result.videos.isEmpty) return queue.toList();
        var protectedCount = min(
          queue.length,
          _furthestIndex + 1 + _stableVideosAhead,
        );
        final isProtected = _isProtectedPrefix;
        if (isProtected != null) {
          var prefixEnd = 0;
          while (prefixEnd < queue.length &&
              (isProtected(queue[prefixEnd]) ||
                  (_highlights?._contains(queue[prefixEnd]) ?? false))) {
            prefixEnd++;
          }
          protectedCount = max(protectedCount, prefixEnd);
        }
        // A pick immediately after the lookahead can also fall beyond the
        // end of the starter run. Keep it through concurrent adaptations.
        if (protectedCount < queue.length &&
            (_highlights?._contains(queue[protectedCount]) ?? false)) {
          protectedCount++;
        }
        return queue.take(protectedCount).toList();
      }

      reapplyFilters();
      final decorate = _decoratePage;
      ClassicFeedPageMix? mix;
      if (decorate != null) {
        mix = await decorate(result, preservedFrom(state.videos));
        if (_disposed || !_active || generation != _generation) {
          return _result(const []);
        }
        reapplyFilters();
      }
      final existing = state.videos;
      final preserved = preservedFrom(existing);
      if (mix != null) result = mix(preserved);
      final keys = <String>{};
      final merged = <VideoEvent>[
        for (final video in [...preserved, ...result.videos])
          if (keys.add(video.feedDedupKey)) video,
      ];
      final filtered = _filterVideos(
        merged,
        keepUnavailablePrefix: !replaceAll,
      );
      _highlights?._checkUpcoming(filtered);
      final currentId = replaceAll || existing.isEmpty
          ? null
          : existing[state.currentIndex].feedDedupKey;
      final newIndex = currentId == null
          ? 0
          : filtered.indexWhere((video) => video.feedDedupKey == currentId);
      _emit(
        videos: filtered,
        hiddenReasons: filtered.isEmpty
            ? Set.unmodifiable(result.hiddenReasons)
            : const {},
        currentIndex: max(0, newIndex),
        hasMore: result.hasMore ?? result.paginationCursor != null,
        cursor: result.paginationCursor,
        clearCursor: result.paginationCursor == null,
      );
      if (filtered.isNotEmpty && _recentIds.isEmpty) {
        _reach(filtered.first.id);
      }
      return result;
    } on Object catch (error, stackTrace) {
      if (!_disposed && generation == _generation) {
        Log.warning(
          'Could not update Classics recommendations: $error',
          name: 'ClassicFeedSession',
          category: LogCategory.video,
          error: error,
          stackTrace: stackTrace,
        );
      }
      return _result(const []);
    } finally {
      // A refresh can start its own read while this one is in flight.
      final paginationWaiting = identical(_paginationBarrier, pending);
      if (paginationWaiting) _paginationBarrier = null;
      if (identical(_pending, pending)) _pending = null;
      if (!_disposed) {
        _emit(isLoading: _pending != null);
        final queued = _queuedAdaptation;
        if (queued != null && _active) {
          _queuedAdaptation = null;
          final pageCoversSwipes =
              paginationWaiting &&
              generation == _generation &&
              state.hasMore &&
              queued == _PendingAdaptation.navigation;
          if (!pageCoversSwipes) _requestAdaptation();
        }
      }
    }
  }

  List<VideoEvent> _filterVideos(
    List<VideoEvent> videos, {
    required bool keepUnavailablePrefix,
  }) {
    final isUnavailable = _isUnavailable;
    final retainedIds = keepUnavailablePrefix && isUnavailable != null
        ? state.videos
              .take(state.currentIndex + 1)
              .map((video) => video.id)
              .toSet()
        : const <String>{};
    return (_filter?.call(videos) ?? videos)
        .where(
          (video) =>
              !_removedIds.contains(video.id) &&
              (retainedIds.contains(video.id) ||
                  isUnavailable?.call(video.id) != true),
        )
        .toList();
  }

  HomeFeedResult _result(List<VideoEvent> videos) => HomeFeedResult(
    videos: videos,
    hiddenReasons: videos.isEmpty ? state.hiddenReasons : const {},
    paginationCursor: state.cursor,
    hasMore: state.hasMore,
  );

  void _emit({
    List<VideoEvent>? videos,
    Set<FeedHiddenReason>? hiddenReasons,
    int? currentIndex,
    bool? hasMore,
    bool? isLoading,
    String? cursor,
    bool clearCursor = false,
  }) {
    if (_disposed) return;
    _updates.add(
      ClassicFeedSessionState(
        videos: List.unmodifiable(videos ?? state.videos),
        hiddenReasons: hiddenReasons ?? state.hiddenReasons,
        currentIndex: currentIndex ?? state.currentIndex,
        hasMore: hasMore ?? state.hasMore,
        isLoading: isLoading ?? state.isLoading,
        cursor: clearCursor ? null : cursor ?? state.cursor,
      ),
    );
  }

  /// Stops subscriptions and prevents in-flight reads from modifying the queue.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    await _feedbackSubscription?.cancel();
    await _privacySubscription?.cancel();
    await _removedSubscription?.cancel();
    await _updates.close();
  }
}
