// ABOUTME: Feed performance and user engagement analytics
// ABOUTME: Tracks video feed load times, scroll behavior, and video discovery metrics

import 'package:analytics/src/analytics_event_sink.dart';
import 'package:analytics/src/firebase_analytics_event_sink.dart';
import 'package:profile_repository/profile_repository.dart'
    show
        SearchSource,
        SearchSourceFailed,
        SearchSourcePending,
        SearchSourceSkipped,
        SearchSourceStatus,
        SearchSourceSuccess;
import 'package:unified_logger/unified_logger.dart';

/// Maximum age for a session before it is considered stale and discarded.
///
/// After the app is backgrounded and resumed, providers may re-fire and
/// attempt to complete sessions that were started hours ago. Any session
/// older than this threshold is silently discarded to avoid logging absurd
/// load times (e.g. 27+ hours).
const _maxSessionAge = Duration(seconds: 60);

/// Why a user-visible feed load began.
enum FeedLoadReason { appStart, sourceSwitch, refresh, pagination }

/// How a viewer's wait after swiping past the loaded feed ended.
enum FeedEndSwipeWaitOutcome {
  /// A new clip is available to swipe to.
  nextClipAvailable('next_clip_available'),

  /// The pagination attempt settled with no next clip.
  noNextClip('no_next_clip'),

  /// The viewer left the clip or surface, or the feed was replaced.
  interrupted('interrupted');

  const FeedEndSwipeWaitOutcome(this.analyticsValue);

  /// Stable value used in analytics exports.
  final String analyticsValue;
}

/// Opaque identity for one feed-load telemetry session.
///
/// Keep this handle with the asynchronous operation that started the load and
/// pass it to every milestone or terminal call for that operation.
class FeedLoadHandle {
  const FeedLoadHandle._({required int id, required this.feedType}) : _id = id;

  final int _id;

  /// Destination whose load is being measured.
  final String feedType;
}

/// Service for tracking feed performance and user engagement
///
/// Feed-load sessions are shared across consumers, so the app resolves one
/// instance through `feedPerformanceTrackerProvider` rather than constructing
/// this per widget. Each load is identified by its returned [FeedLoadHandle].
class FeedPerformanceTracker {
  /// Creates a tracker. Defaults to the Firebase analytics sink in production;
  /// pass a [sink] (e.g. [NoOpAnalyticsEventSink]) in tests.
  FeedPerformanceTracker({
    AnalyticsEventSink? sink,
    DateTime Function()? now,
  }) : _analytics = sink ?? FirebaseAnalyticsEventSink(),
       _now = now ?? DateTime.now;

  final AnalyticsEventSink _analytics;
  final DateTime Function() _now;

  final Map<int, _FeedLoadSession> _activeSessions = {};
  static int _nextSessionId = 0;

  /// Number of active tracking sessions (exposed for testing).
  int get activeSessionCount => _activeSessions.length;

  /// Clear all active sessions.
  ///
  /// Call this when the app resumes from background to prevent stale
  /// start times from producing wildly inaccurate load-time measurements.
  void resetAllSessions() {
    if (_activeSessions.isNotEmpty) {
      UnifiedLogger.info(
        'Resetting ${_activeSessions.length} stale feed '
        'performance sessions on app resume',
        name: 'FeedPerformance',
      );
      _activeSessions.clear();
    }
  }

  /// Start tracking feed load
  FeedLoadHandle startFeedLoad(
    String feedType, {
    FeedLoadReason reason = FeedLoadReason.appStart,
    Map<String, dynamic>? params,
  }) {
    final session = _startSession(
      feedType,
      {'load_reason': reason.name, ...?params},
    );

    _analytics.logEvent(
      name: 'feed_load_started',
      parameters: {'feed_type': feedType, ...session.params},
    );
    return session.handle;
  }

  _FeedLoadSession _startSession(
    String feedType,
    Map<String, dynamic> params,
  ) {
    final handle = FeedLoadHandle._(
      id: _nextSessionId++,
      feedType: feedType,
    );
    final session = _FeedLoadSession(
      handle: handle,
      startTime: _now(),
      params: params,
    );
    _activeSessions[handle._id] = session;
    UnifiedLogger.info(
      '📺 Feed load started: $feedType',
      name: 'FeedPerformance',
    );
    return session;
  }

  /// Records the first content a person can actually see.
  ///
  /// This does not close the session: a cache-first load remains active until
  /// [markFreshResultCompleted] records the later network result.
  void markFirstVisibleContent(
    FeedLoadHandle handle,
    int count, {
    required bool servedFromCache,
  }) {
    final session = _activeSessions[handle._id];
    if (session == null || session.firstVisibleTime != null) return;
    if (_isStale(session)) {
      _discardStaleSession(handle);
      return;
    }

    session
      ..firstVisibleTime = _now()
      ..servedFromCache = servedFromCache;
    final elapsed = session.firstVisibleTime!
        .difference(session.startTime)
        .inMilliseconds;
    _analytics.logEvent(
      name: 'feed_first_content_visible',
      parameters: {
        'feed_type': handle.feedType,
        'time_to_first_visible_ms': elapsed,
        'video_count': count,
        'served_from_cache': servedFromCache ? 1 : 0,
        ...session.params,
      },
    );
  }

  /// Records the fresh repository result and closes the user-visible load.
  void markFreshResultCompleted(
    FeedLoadHandle handle,
    int totalCount, {
    int recommendationPageCount = 0,
    int followingPageCount = 0,
  }) {
    final session = _activeSessions[handle._id];
    if (session == null) return;
    if (_isStale(session)) {
      _discardStaleSession(handle);
      return;
    }

    final now = _now();
    final freshResultTimeMs = now.difference(session.startTime).inMilliseconds;
    final firstVisibleTimeMs = session.firstVisibleTime
        ?.difference(session.startTime)
        .inMilliseconds;
    final parameters = <String, Object>{
      'feed_type': handle.feedType,
      'fresh_result_time_ms': freshResultTimeMs,
      'total_videos': totalCount,
      'served_from_cache': session.servedFromCache ? 1 : 0,
      'recommendation_page_count': recommendationPageCount,
      'following_page_count': followingPageCount,
      ...session.params,
    };
    if (firstVisibleTimeMs != null) {
      parameters['time_to_first_visible_ms'] = firstVisibleTimeMs;
    }
    _analytics.logEvent(
      name: 'feed_fresh_result_complete',
      parameters: parameters,
    );
    _analytics.logEvent(
      name: 'feed_load_complete',
      parameters: {
        'feed_type': handle.feedType,
        'total_load_time_ms': freshResultTimeMs,
        'total_videos': totalCount,
        'first_batch_count': session.firstBatchCount ?? 0,
        ...session.params,
      },
    );
    _activeSessions.remove(handle._id);
  }

  /// Mark when first videos arrive from Nostr
  void markFirstVideosReceived(FeedLoadHandle handle, int count) {
    final session = _activeSessions[handle._id];
    if (session == null) return;

    if (_isStale(session)) {
      _discardStaleSession(handle);
      return;
    }

    session.firstVideosReceivedTime = _now();
    session.firstBatchCount = count;

    final timeToFirstVideos = session.firstVideosReceivedTime!
        .difference(session.startTime)
        .inMilliseconds;

    UnifiedLogger.info(
      '📬 First $count videos received for ${handle.feedType} in ${timeToFirstVideos}ms',
      name: 'FeedPerformance',
    );

    _analytics.logEvent(
      name: 'feed_first_batch_received',
      parameters: {
        'feed_type': handle.feedType,
        'time_to_first_ms': timeToFirstVideos,
        'video_count': count,
        ...session.params,
      },
    );
  }

  /// Mark when feed is fully loaded and displayed
  void markFeedDisplayed(FeedLoadHandle handle, int totalCount) {
    final session = _activeSessions[handle._id];
    if (session == null) return;

    if (_isStale(session)) {
      _discardStaleSession(handle);
      return;
    }

    session.displayedTime = _now();
    session.totalVideosDisplayed = totalCount;

    final totalLoadTime = session.displayedTime!
        .difference(session.startTime)
        .inMilliseconds;

    UnifiedLogger.info(
      '✅ Feed displayed: ${handle.feedType} with $totalCount videos in ${totalLoadTime}ms',
      name: 'FeedPerformance',
    );

    _analytics.logEvent(
      name: 'feed_load_complete',
      parameters: {
        'feed_type': handle.feedType,
        'total_load_time_ms': totalLoadTime,
        'total_videos': totalCount,
        'first_batch_count': session.firstBatchCount ?? 0,
        ...session.params,
      },
    );

    // Clean up session
    _activeSessions.remove(handle._id);
  }

  /// Stop tracking a load that can no longer produce a visible completion.
  ///
  /// Abandonment is intentionally silent and idempotent. A completed, stale,
  /// reset, or already-abandoned handle is a no-op.
  void abandonFeedLoad(FeedLoadHandle handle) {
    _activeSessions.remove(handle._id);
  }

  /// Track feed refresh action
  void trackFeedRefresh(String feedType, {String? trigger}) {
    _analytics.logEvent(
      name: 'feed_refresh',
      parameters: {'feed_type': feedType, 'trigger': ?trigger},
    );

    UnifiedLogger.info(
      '🔄 Feed refreshed: $feedType ${trigger != null ? "($trigger)" : ""}',
      name: 'FeedPerformance',
    );
  }

  /// Track pagination load more
  void trackLoadMore(
    String feedType, {
    required int currentCount,
    required int newCount,
    required int loadTimeMs,
  }) {
    _analytics.logEvent(
      name: 'feed_load_more',
      parameters: {
        'feed_type': feedType,
        'current_count': currentCount,
        'new_count': newCount,
        'load_time_ms': loadTimeMs,
      },
    );

    UnifiedLogger.info(
      '📄 Load more: $feedType loaded $newCount videos in ${loadTimeMs}ms (total: ${currentCount + newCount})',
      name: 'FeedPerformance',
    );
  }

  /// Measures from a viewer's forward swipe into an empty buffer.
  Future<void> trackEndSwipeWait(
    String feedType, {
    required Duration wait,
    required bool paginationInFlight,
    required FeedEndSwipeWaitOutcome outcome,
  }) => _analytics.logEvent(
    name: 'feed_end_swipe_wait',
    parameters: {
      'feed_type': feedType,
      'wait_time_ms': wait.inMilliseconds,
      'pagination_in_flight': paginationInFlight ? 1 : 0,
      'outcome': outcome.analyticsValue,
    },
  );

  /// Track scroll depth in feed
  void trackScrollDepth(
    String feedType, {
    required int videosViewed,
    required int totalVideos,
    required double scrollPercentage,
  }) {
    _analytics.logEvent(
      name: 'feed_scroll_depth',
      parameters: {
        'feed_type': feedType,
        'videos_viewed': videosViewed,
        'total_videos': totalVideos,
        'scroll_percentage': scrollPercentage,
      },
    );
  }

  /// Track video engagement in feed
  void trackVideoEngagement(
    String feedType, {
    required String videoId,
    required String engagementType, // 'viewed', 'liked', 'shared', 'skipped'
    required int positionInFeed,
    int? watchDurationMs,
  }) {
    _analytics.logEvent(
      name: 'feed_video_engagement',
      parameters: {
        'feed_type': feedType,
        'engagement_type': engagementType,
        'position_in_feed': positionInFeed,
        'video_id': videoId,
        'watch_duration_ms': ?watchDurationMs,
      },
    );
  }

  /// Track empty feed state
  void trackEmptyFeed(String feedType, {String? reason}) {
    _analytics.logEvent(
      name: 'feed_empty',
      parameters: {'feed_type': feedType, 'reason': ?reason},
    );

    UnifiedLogger.warning(
      '📭 Empty feed: $feedType ${reason != null ? "- $reason" : ""}',
      name: 'FeedPerformance',
    );
  }

  /// Track feed error
  void trackFeedError(
    String feedType, {
    required String errorType,
    required String errorMessage,
  }) {
    _analytics.logEvent(
      name: 'feed_error',
      parameters: {
        'feed_type': feedType,
        'error_type': errorType,
        'error_message': errorMessage.substring(
          0,
          errorMessage.length > 100 ? 100 : errorMessage.length,
        ),
      },
    );

    UnifiedLogger.error(
      '❌ Feed error: $feedType - $errorType: $errorMessage',
      name: 'FeedPerformance',
    );
  }

  /// Track feed filtering/sorting
  void trackFeedFilter(
    String feedType, {
    required String filterType,
    required int resultCount,
  }) {
    _analytics.logEvent(
      name: 'feed_filter',
      parameters: {
        'feed_type': feedType,
        'filter_type': filterType,
        'result_count': resultCount,
      },
    );
  }

  /// Track terminal outcome of one source in user-profile search.
  ///
  /// Called by `UserSearchBloc` once per source per query, when the
  /// source transitions from pending into a terminal state
  /// ([SearchSourceSuccess], [SearchSourceFailed], or
  /// [SearchSourceSkipped]). Pending statuses are intentionally not
  /// tracked — they would inflate the event count without adding signal.
  void trackSearchSource(SearchSource source, SearchSourceStatus status) {
    final parameters = <String, Object>{'source': source.name};
    switch (status) {
      case SearchSourcePending():
        return;
      case SearchSourceSkipped():
        parameters['status'] = 'skipped';
      case SearchSourceSuccess(:final resultCount, :final latencyMs):
        parameters['status'] = 'success';
        parameters['result_count'] = resultCount;
        parameters['latency_ms'] = latencyMs;
      case SearchSourceFailed(:final reason, :final latencyMs):
        parameters['status'] = 'failed';
        parameters['reason'] = reason.name;
        parameters['latency_ms'] = latencyMs;
    }
    _analytics.logEvent(name: 'user_search_source', parameters: parameters);
  }

  /// Track video discovery source
  void trackVideoDiscovery({
    required String videoId,
    required String
    discoverySource, // 'home_feed', 'explore', 'hashtag', 'profile', 'search'
    int? positionInList,
  }) {
    _analytics.logEvent(
      name: 'video_discovered',
      parameters: {
        'video_id': videoId,
        'discovery_source': discoverySource,
        'position': ?positionInList,
      },
    );
  }

  /// Whether a session's start time is older than [_maxSessionAge].
  bool _isStale(_FeedLoadSession session) {
    return _now().difference(session.startTime) > _maxSessionAge;
  }

  /// Remove a stale session and log a warning instead of recording garbage
  /// data.
  void _discardStaleSession(FeedLoadHandle handle) {
    final session = _activeSessions.remove(handle._id);
    if (session != null) {
      final age = _now().difference(session.startTime);
      UnifiedLogger.warning(
        'Discarding stale feed session "${handle.feedType}" '
        '(started ${age.inSeconds}s ago)',
        name: 'FeedPerformance',
      );
    }
  }
}

/// Internal session tracking for feed loading
class _FeedLoadSession {
  _FeedLoadSession({
    required this.handle,
    required this.startTime,
    required this.params,
  });

  final FeedLoadHandle handle;
  final DateTime startTime;
  final Map<String, dynamic> params;

  DateTime? firstVideosReceivedTime;
  DateTime? displayedTime;
  int? firstBatchCount;
  int? totalVideosDisplayed;
  DateTime? firstVisibleTime;
  bool servedFromCache = false;
}
