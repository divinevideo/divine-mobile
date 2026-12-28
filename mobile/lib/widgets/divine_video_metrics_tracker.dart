// ABOUTME: Widget that tracks native DivineVideoPlayerController playback metrics
// ABOUTME: Publishes view analytics for native InfiniteVideoFeed playback sessions

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/generated/product_analytics.dart';
import 'package:openvine/models/view_traffic_source.dart'
    show ViewTrafficSource;
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/playback_loops.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

class DivineVideoMetricsTracker extends ConsumerStatefulWidget {
  const DivineVideoMetricsTracker({
    required this.video,
    required this.controller,
    required this.isActive,
    required this.child,
    this.isFeedVisible = true,
    this.visibilityRatio = 1,
    this.position = 0,
    this.trafficSource = ViewTrafficSource.unknown,
    this.sourceDetail,
    this.fromMessage = false,
    this.loopCounts,
    this.clipIndex,
    @visibleForTesting DateTime Function()? clock,
    super.key,
  }) : _clock = clock ?? DateTime.now;

  final VideoEvent video;
  final DivineVideoPlayerController? controller;

  /// Whether this item is the one the feed is showing (scroll position).
  final bool isActive;

  /// Whether the feed itself is visible — false when a sheet or route covers
  /// it, the tab is switched, or the app is backgrounded.
  ///
  /// Kept separate from [isActive] because the two mean different things for
  /// a viewing session: scrolling away ends it, a cover only interrupts it.
  /// Defaults to true for hosts that have no cover concept.
  final bool isFeedVisible;

  /// Fraction of the video tile currently visible. Full-screen feed callers
  /// use the default; other hosts can supply their measured ratio.
  final double visibilityRatio;

  /// Zero-based position in the current feed.
  final int position;

  final Widget child;
  final ViewTrafficSource trafficSource;
  final String? sourceDetail;

  /// Suppresses attributed playback for the clip opened from a private message.
  final bool fromMessage;

  /// Shared with the overlay; omitted by hosts without a public loop count.
  final VideoLoopsCubit? loopCounts;

  /// The clip [video] is in a [controller] that plays several videos one
  /// after another, or null when the controller plays [video] alone.
  ///
  /// Given one, only that clip's playback counts, measured from the clip's
  /// own start and length: the player moving on to the next clip ends the
  /// session's playing as a pause would, and never as a loop. Its playing
  /// again from the start after it had played to its end is the loop, as when
  /// a series of clips starts over.
  final int? clipIndex;
  final DateTime Function() _clock;

  @override
  ConsumerState<DivineVideoMetricsTracker> createState() =>
      _DivineVideoMetricsTrackerState();
}

class _DivineVideoMetricsTrackerState
    extends ConsumerState<DivineVideoMetricsTracker> {
  // Keep local loop and seen state working for shared clips, but never send
  // playback or impression events that could identify the clip in a message.
  late ViewTrafficSource _sessionSource;
  late bool _canReport;

  bool get _isTracking => widget.isActive && widget.isFeedVisible;

  /// Identifies this mount's viewing session so the view_start dedupe in
  /// AnalyticsService suppresses double-fires within a session but lets a
  /// remount re-watch report its own start.
  String? _sessionToken;
  String? _playbackViewer;
  ClassicsWarmup? _warmup;

  /// Whether playback has actually started at least once in this session.
  /// The view is counted at that moment, not at mount: a scroll-past that
  /// never reached playback starts no session and reports nothing.
  bool _hasStartedPlayback = false;
  bool _hasRecordedImpression = false;
  bool _hasRecordedProductImpression = false;
  Timer? _productImpressionTimer;
  Timer? _watchUpdateTimer;

  /// Mount time, kept for the seen-impression's elapsed-since-active gate.
  DateTime? _mountedAt;

  DateTime? _playIntervalStartedAt;
  bool _isPlaying = false;

  /// Most loops one viewing session credits. Watch time past the cap is
  /// still reported, with zero loops.
  static const _maxCreditedLoops = 3.0;

  /// Cumulative watch time / completed-pass wraps for the session, and the
  /// amounts already flushed with an end event. An end segment reports the
  /// delta between them, so interrupting a session (comment sheet, tab
  /// switch) flushes one segment without ending the session — nothing
  /// accumulated after the interruption is lost.
  Duration _watchTotal = Duration.zero;
  Duration _productWatchRecorded = Duration.zero;
  int _productLoopsRecorded = 0;
  String? _productPlaybackSessionId;

  /// Whole seconds already reported across this session's end segments.
  /// The wire format is whole seconds, so the remainder has to carry across
  /// flushes: truncating each segment independently would lose up to a
  /// second *per interruption* and drop sub-second segments entirely.
  int _watchSecondsReported = 0;
  double _wrapsTotal = 0;

  /// Highest loop credit granted this session, at most [_maxCreditedLoops].
  double _creditedLoops = 0;

  /// Cumulative loops already reported in an end segment, and the rounded
  /// loop total already handed to [SeenVideosService]. Both are cumulative
  /// so a segment reports the delta and the two never double-credit.
  double _loopsFlushed = 0;
  int _seenLoopsRecorded = 0;
  Duration _seenWatchRecorded = Duration.zero;

  Duration? _lastPosition;

  /// Whether [DivineVideoMetricsTracker.clipIndex]'s clip played to its end
  /// since its last counted loop, so its coming back from the start is one.
  bool _clipPlayedToEnd = false;

  /// Playback time of the session when the last wrap was counted.
  Duration _playedAtLastWrap = Duration.zero;

  /// Last duration the player reported. Read at flush time in preference to
  /// the controller, which may already be serving the next video.
  Duration? _lastKnownDuration;

  StreamSubscription<DivineVideoPlayerState>? _stateSubscription;

  late AnalyticsService _analyticsService;
  ProviderSubscription<AnalyticsService>? _analyticsServiceSubscription;
  late AuthService _authService;
  late SeenVideosService _seenVideosService;
  late SharedPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _sessionSource = widget.trafficSource;
    _canReport = !widget.fromMessage;
    _analyticsService = ref.read(analyticsServiceProvider);
    _analyticsServiceSubscription = ref.listenManual<AnalyticsService>(
      analyticsServiceProvider,
      (_, next) => _analyticsService = next,
    );
    _authService = ref.read(authServiceProvider);
    _seenVideosService = ref.read(seenVideosServiceProvider);
    _prefs = ref.read(sharedPreferencesProvider);
    if (_isTracking) _startTracking();
  }

  @override
  void didUpdateWidget(DivineVideoMetricsTracker oldWidget) {
    super.didUpdateWidget(oldWidget);

    final videoChanged =
        oldWidget.video.id != widget.video.id ||
        oldWidget.trafficSource != widget.trafficSource ||
        oldWidget.fromMessage != widget.fromMessage;
    final controllerChanged = oldWidget.controller != widget.controller;
    final wasTracking = oldWidget.isActive && oldWidget.isFeedVisible;
    final becameInactive = wasTracking && !_isTracking;
    final leftCurrentVideo = oldWidget.isActive && !widget.isActive;
    final becameActive = !wasTracking && _isTracking;

    if (!videoChanged && !identical(oldWidget.video, widget.video)) {
      widget.loopCounts?.syncVideo(widget.video);
    }

    if (videoChanged) {
      _flushSegment(
        oldWidget.video,
        productEndReason: ProductAnalyticsV2PlaybackEndReason.navigation,
      );
      _sessionSource = widget.trafficSource;
      _canReport = !widget.fromMessage;
      _resetTracking();
    } else {
      // Any stop in tracking flushes the segment. Covering the clip keeps the
      // session (#7243); leaving it ends the session even while covered, so a
      // return counts a fresh view and loop budget (#7231).
      if (becameInactive) {
        _flushSegment(
          widget.video,
          productEndReason: ProductAnalyticsV2PlaybackEndReason.navigation,
        );
      }
      if (leftCurrentVideo) _resetViewSession();
    }

    if (controllerChanged && !videoChanged && !becameInactive) {
      _flushSegment(
        oldWidget.video,
        productEndReason: ProductAnalyticsV2PlaybackEndReason.navigation,
      );
      _lastPosition = null;
    }
    if (controllerChanged || videoChanged || becameInactive) {
      unawaited(_stateSubscription?.cancel());
      _stateSubscription = null;
    }

    if (_isTracking && (videoChanged || becameActive || controllerChanged)) {
      _startTracking();
    }
    if (oldWidget.visibilityRatio != widget.visibilityRatio ||
        oldWidget.position != widget.position) {
      _updateProductImpressionTimer();
    }
  }

  void _startTracking() {
    _updateProductImpressionTimer();
    final controller = widget.controller;
    if (controller == null) return;

    _mountedAt ??= widget._clock();
    _subscribeToController(controller);

    try {
      _handleState(controller.state);
    } catch (e) {
      Log.warning(
        'DivineVideoMetricsTracker: controller state unavailable - $e',
        name: 'DivineVideoMetricsTracker',
        category: LogCategory.video,
      );
    }
  }

  void _subscribeToController(DivineVideoPlayerController controller) {
    unawaited(_stateSubscription?.cancel());
    _stateSubscription = controller.stateStream.listen(
      _handleState,
      onError: (Object error) {
        Log.warning(
          'DivineVideoMetricsTracker: state stream error - $error',
          name: 'DivineVideoMetricsTracker',
          category: LogCategory.video,
        );
      },
    );
  }

  void _handleState(DivineVideoPlayerState playerState) {
    if (!_isTracking) return;

    final clipIndex = widget.clipIndex;
    final isOtherClip =
        clipIndex != null && playerState.currentClipIndex != clipIndex;
    // Another clip playing is this video paused.
    final state = isOtherClip && playerState.isPlaying
        ? playerState.copyWith(status: PlaybackStatus.paused)
        : playerState;
    final now = widget._clock();
    // Another clip's position and length are not this video's.
    final position = clipIndex == null
        ? state.position
        : isOtherClip
        ? Duration.zero
        : state.clipPosition ?? state.position;
    final duration = clipIndex == null
        ? state.duration
        : isOtherClip
        ? Duration.zero
        : state.clipDuration ?? Duration.zero;
    if (duration > Duration.zero) _lastKnownDuration = duration;

    if (state.isPlaying && !_isPlaying) {
      _isPlaying = true;
      _playIntervalStartedAt = now;
      _onPlaybackStarted();
      widget.loopCounts?.setActive(true);
      _watchUpdateTimer ??= Timer.periodic(
        const Duration(seconds: 15),
        (_) => _reportWhilePlaying(),
      );
      _productPlaybackSessionId ??= const Uuid().v4();
    } else if (!state.isPlaying && _isPlaying) {
      _closePlayInterval(
        now,
        suspendUpdates: state.status != PlaybackStatus.buffering,
      );
      final playbackDuration = duration > Duration.zero
          ? duration
          : _lastKnownDuration;
      if (isOtherClip) _recordSeen(widget.video, playbackDuration);
      _recordWarmup(widget.video, _cumulativeLoops(playbackDuration));
      _recordProductPlayback(
        widget.video,
        playbackDuration,
        switch (state.status) {
          PlaybackStatus.completed => ProductAnalyticsV2PlaybackEndReason.ended,
          PlaybackStatus.error => ProductAnalyticsV2PlaybackEndReason.error,
          _ => ProductAnalyticsV2PlaybackEndReason.paused,
        },
      );
    } else if (!state.isPlaying && state.status != PlaybackStatus.buffering) {
      // A pause/error may follow buffering, when watch time is already closed
      // but the loop position and reporting timer are still retained.
      _closePlayInterval(now);
      if (isOtherClip && _hasStartedPlayback) {
        _recordSeen(widget.video, _lastKnownDuration);
      }
    }

    // Count completed loops via position wrap-around. Only meaningful once a
    // session has started; a stale pre-session position must not fabricate
    // one. Stop at the cap: the session credits no more, and a refreshed
    // server total may already include loops that reports credited from
    // watch time.
    final lastPosition = _lastPosition;
    final wrappedInPlace =
        lastPosition != null &&
        position < lastPosition &&
        lastPosition.inMilliseconds > duration.inMilliseconds - 1000;
    // A clip among others comes back only after they played, so it never
    // wraps in place: it starts again with no position kept from before.
    final cameBackToClip =
        clipIndex != null &&
        !isOtherClip &&
        lastPosition == null &&
        _clipPlayedToEnd;
    if (state.isPlaying &&
        _hasStartedPlayback &&
        _loopsFlushed < _maxCreditedLoops &&
        _wrapsTotal < _maxCreditedLoops &&
        (wrappedInPlace || cameBackToClip) &&
        position < const Duration(seconds: 1) &&
        duration > Duration.zero &&
        _isCountableWrap(now, duration)) {
      _wrapsTotal += 1;
      _playedAtLastWrap = _playedTime(now);
      _clipPlayedToEnd = false;
      widget.loopCounts?.loopCompleted();
    }
    if (state.isPlaying) {
      _lastPosition = position;
      if (duration > Duration.zero &&
          position.inMilliseconds > duration.inMilliseconds - 1000) {
        _clipPlayedToEnd = true;
      }
    }
  }

  /// Whether a wrap of a clip [duration] long counts as a loop. Every wrap of
  /// a clip at least [minimumLoopDuration] long does; a shorter clip's wraps
  /// count only once that much playback has passed since the last one.
  bool _isCountableWrap(DateTime now, Duration duration) {
    if (duration >= minimumLoopDuration) return true;
    return _playedTime(now) - _playedAtLastWrap >= minimumLoopDuration;
  }

  /// Playback time of the session so far, including the open play interval.
  Duration _playedTime(DateTime now) {
    final startedAt = _playIntervalStartedAt;
    if (startedAt == null) return _watchTotal;
    return _watchTotal + now.difference(startedAt);
  }

  /// The view is counted here: one start-phase event, fired at the first
  /// real playback of the session and never again for this mount.
  ///
  /// The session token guards only against rapid-fire duplicates inside this
  /// mount — it is in-memory, never transmitted, and the relay does not dedup.
  /// See `AnalyticsService.trackDetailedVideoViewWithUser` for the crash
  /// window this leaves open.
  void _onPlaybackStarted() {
    if (_hasStartedPlayback) return;
    _hasStartedPlayback = true;
    final pending = context.read<NewProfileVideosRepository?>();
    if (pending != null) {
      runDetached(
        pending.recordPlayback(widget.video),
        'remember author playback on device',
        logName: 'DivineVideoMetricsTracker',
        category: LogCategory.video,
      );
    }
    if (!_canReport) return;
    _sessionToken = const Uuid().v4();
    final viewer = _authService.currentPublicKeyHex;
    _playbackViewer = viewer;
    if (viewer != null && ClassicsWarmup.startsInClassics(_prefs, viewer)) {
      _warmup = ref.read(classicsWarmupWriterProvider(viewer));
    }

    unawaited(
      _analyticsService
          .trackDetailedVideoViewWithUser(
            widget.video,
            userId: _authService.currentPublicKeyHex,
            source: 'mobile',
            eventType: 'view_start',
            sessionToken: _sessionToken,
            trafficSource: _sessionSource,
            sourceDetail: widget.sourceDetail,
          )
          .catchError((Object e) {
            Log.warning(
              'Failed to send video start event: $e',
              name: 'DivineVideoMetricsTracker',
              category: LogCategory.video,
            );
          }),
    );
  }

  void _closePlayInterval(DateTime now, {bool suspendUpdates = true}) {
    final startedAt = _playIntervalStartedAt;
    if (startedAt != null) {
      _watchTotal += now.difference(startedAt);
      _playIntervalStartedAt = null;
    }
    _isPlaying = false;
    // Seek-based native looping buffers briefly at the start of each lap.
    // Keep its wrap position and reporting cadence across that interruption.
    if (!suspendUpdates) return;
    _lastPosition = null;
    _watchUpdateTimer?.cancel();
    _watchUpdateTimer = null;
    widget.loopCounts?.setActive(false);
  }

  /// Reports a delta without ending playback or the product analytics session.
  void _reportWhilePlaying() {
    if (!_isTracking || !_isPlaying) return;
    final now = widget._clock();
    final startedAt = _playIntervalStartedAt;
    if (startedAt != null) _watchTotal += now.difference(startedAt);
    _playIntervalStartedAt = now;
    _reportWatchSegment(widget.video, _lastKnownDuration);
  }

  /// Flush the watch/loop delta since the last flush as an end-phase event.
  /// Non-terminal by construction: a segment with no new playback emits
  /// nothing, so flush triggers (cover, video change, dispose) can all run
  /// without double-counting.
  void _flushSegment(
    VideoEvent video, {
    required ProductAnalyticsV2PlaybackEndReason productEndReason,
  }) {
    _closePlayInterval(widget._clock());

    Duration? totalDuration = _lastKnownDuration;
    if (totalDuration == null) {
      try {
        final state = widget.controller?.state;
        final clipIndex = widget.clipIndex;
        totalDuration = clipIndex == null
            ? state?.duration
            : state?.currentClipIndex == clipIndex
            ? state?.clipDuration
            : null;
      } catch (_) {
        totalDuration = null;
      }
    }

    _recordSeen(video, totalDuration);
    _recordProductPlayback(video, totalDuration, productEndReason);

    _reportWatchSegment(video, totalDuration);
  }

  void _reportWatchSegment(VideoEvent video, Duration? totalDuration) {
    if (!_hasStartedPlayback || !_canReport) return;

    // Split cumulative totals into deltas so every flush shares the same
    // loop budget and carries forward the remainder of a watched second.
    final cumulativeSeconds = _watchTotal.inSeconds;
    final deltaSeconds = cumulativeSeconds - _watchSecondsReported;
    final cumulativeLoops = _cumulativeLoops(totalDuration);
    final fractionalLoops = cumulativeLoops - _loopsFlushed;
    if (deltaSeconds <= 0 && fractionalLoops <= 0) return;

    _recordWarmup(video, cumulativeLoops);

    unawaited(
      _analyticsService
          .trackDetailedVideoViewWithUser(
            video,
            userId: _authService.currentPublicKeyHex,
            source: 'mobile',
            eventType: 'view_end',
            watchDuration: Duration(seconds: deltaSeconds),
            totalDuration: totalDuration,
            loopCount: fractionalLoops,
            completedVideo:
                fractionalLoops >= 1 ||
                (totalDuration != null &&
                    totalDuration > Duration.zero &&
                    deltaSeconds * Duration.millisecondsPerSecond >=
                        totalDuration.inMilliseconds * 0.9),
            trafficSource: _sessionSource,
            sourceDetail: widget.sourceDetail,
          )
          .catchError((Object e) {
            Log.warning(
              'Failed to send video end event: $e',
              name: 'DivineVideoMetricsTracker',
              category: LogCategory.video,
            );
          }),
    );

    _watchSecondsReported = cumulativeSeconds;
    _loopsFlushed = cumulativeLoops;
  }

  /// Records local progress even if the viewer pauses before the next flush.
  void _recordWarmup(VideoEvent video, double cumulativeLoops) {
    final viewer = _playbackViewer;
    final warmup = _warmup;
    if (warmup == null ||
        viewer == null ||
        viewer != _authService.currentPublicKeyHex ||
        (_watchTotal.inSeconds < 1 && cumulativeLoops < 1)) {
      return;
    }
    runDetached(
      warmup.recordView(video.feedDedupKey),
      'record a Classics warmup view',
      logName: 'ClassicsWarmup',
      category: LogCategory.storage,
    );
  }

  void _recordProductPlayback(
    VideoEvent video,
    Duration? totalDuration,
    ProductAnalyticsV2PlaybackEndReason endReason,
  ) {
    final playbackSessionId = _productPlaybackSessionId;
    if (playbackSessionId == null || !_canReport) return;

    final watched = _watchTotal - _productWatchRecorded;
    final cumulativeLoops = _cumulativeLoops(totalDuration).floor();
    final loops = cumulativeLoops - _productLoopsRecorded;
    if (watched <= Duration.zero && loops <= 0) return;

    final durationMs = totalDuration?.inMilliseconds ?? 0;
    final completed =
        loops > 0 || (durationMs > 0 && watched.inMilliseconds >= durationMs);
    unawaited(
      _analyticsService
          .recordPlaybackSession(
            playbackSessionId: playbackSessionId,
            contentId: video.id,
            surface: _productSurface(_sessionSource),
            durationMs: durationMs,
            watchedMs: watched.inMilliseconds,
            loopCount: loops < 0 ? 0 : loops,
            completed: completed,
            endReason: endReason,
          )
          .catchError((Object error) {
            Log.warning(
              'Failed to record private playback analytics: $error',
              name: 'DivineVideoMetricsTracker',
              category: LogCategory.video,
            );
            return null;
          }),
    );

    _productWatchRecorded = _watchTotal;
    _productLoopsRecorded = cumulativeLoops;
    _productPlaybackSessionId = null;
  }

  void _updateProductImpressionTimer() {
    final qualifies =
        _canReport && _isTracking && widget.visibilityRatio >= 0.5;
    if (_hasRecordedProductImpression || !qualifies) {
      _productImpressionTimer?.cancel();
      _productImpressionTimer = null;
      return;
    }
    if (_productImpressionTimer != null) return;

    final contentId = widget.video.id;
    _productImpressionTimer = Timer(const Duration(seconds: 1), () {
      _productImpressionTimer = null;
      if (!mounted ||
          _hasRecordedProductImpression ||
          !_isTracking ||
          widget.visibilityRatio < 0.5 ||
          widget.video.id != contentId) {
        return;
      }
      _hasRecordedProductImpression = true;
      unawaited(
        _analyticsService
            .recordContentImpression(
              contentId: contentId,
              surface: _productSurface(_sessionSource),
              position: widget.position < 0 ? 0 : widget.position,
              visibleMs: 1000,
            )
            .catchError((Object error) {
              Log.warning(
                'Failed to record private content impression: $error',
                name: 'DivineVideoMetricsTracker',
                category: LogCategory.video,
              );
              return null;
            }),
      );
    });
  }

  /// Loops credited to the session so far, at most [_maxCreditedLoops]:
  /// counted wrap-arounds, or the watch-time ratio when that is larger, so a
  /// wrap missed across a flush seam does not lose the pass. The ratio
  /// divides by at least [minimumLoopDuration]. The result never decreases
  /// and is kept in [_creditedLoops].
  double _cumulativeLoops(Duration? totalDuration) {
    var loops = _wrapsTotal;
    if (totalDuration != null && totalDuration > Duration.zero) {
      final ratio = loopsInPlayback(
        watched: _watchTotal,
        clipLength: totalDuration,
      );
      if (ratio > loops) loops = ratio;
    }
    // A corrected duration can lower the estimate; credit already granted
    // this session stays.
    return _creditedLoops = math.max(
      _creditedLoops,
      math.min(loops, _maxCreditedLoops),
    );
  }

  /// Records the seen impression and the watch/loop accrued since the last
  /// record. [SeenVideosService.updateSession] accumulates, so every flush
  /// must contribute its delta — recording only the first one would strand
  /// everything watched after the first interruption.
  void _recordSeen(VideoEvent video, Duration? totalDuration) {
    final mountedAt = _mountedAt;
    if (mountedAt == null) return;
    if (widget._clock().difference(mountedAt) <= Duration.zero) return;

    final deltaWatch = _watchTotal - _seenWatchRecorded;
    // Convert the cumulative figure to whole loops so partial segments can
    // contribute to the next loop. Short clips round down to keep a revisit
    // of less than a second from adding a whole loop to the history.
    final loops = _cumulativeLoops(totalDuration);
    final isShortClip =
        totalDuration != null &&
        totalDuration > Duration.zero &&
        totalDuration < minimumLoopDuration;
    final cumulativeSeenLoops = isShortClip ? loops.floor() : loops.round();
    final deltaLoops = cumulativeSeenLoops - _seenLoopsRecorded;

    if (_hasRecordedImpression &&
        deltaWatch <= Duration.zero &&
        deltaLoops <= 0) {
      return;
    }

    _hasRecordedImpression = true;
    _seenWatchRecorded = _watchTotal;
    _seenLoopsRecorded = cumulativeSeenLoops;

    unawaited(
      _seenVideosService.recordVideoView(
        video.id,
        loopCount: deltaLoops,
        watchDuration: deltaWatch,
      ),
    );
  }

  void _resetTracking() {
    _resetViewSession();
    _hasRecordedImpression = false;
    _hasRecordedProductImpression = false;
    _productImpressionTimer?.cancel();
    _productImpressionTimer = null;
  }

  /// Clears the viewing session without re-arming the seen impression, which
  /// belongs to the mount rather than to the session.
  void _resetViewSession() {
    _sessionToken = null;
    _playbackViewer = null;
    _warmup = null;
    _hasStartedPlayback = false;
    _mountedAt = _isTracking ? widget._clock() : null;
    _playIntervalStartedAt = null;
    _isPlaying = false;
    _watchTotal = Duration.zero;
    _productWatchRecorded = Duration.zero;
    _productLoopsRecorded = 0;
    _productPlaybackSessionId = null;
    _watchSecondsReported = 0;
    _wrapsTotal = 0;
    _creditedLoops = 0;
    _loopsFlushed = 0;
    _seenLoopsRecorded = 0;
    _seenWatchRecorded = Duration.zero;
    _lastPosition = null;
    _clipPlayedToEnd = false;
    _playedAtLastWrap = Duration.zero;
    _lastKnownDuration = null;
  }

  @override
  void dispose() {
    _productImpressionTimer?.cancel();
    _flushSegment(
      widget.video,
      productEndReason: ProductAnalyticsV2PlaybackEndReason.navigation,
    );
    unawaited(_stateSubscription?.cancel());
    _analyticsServiceSubscription?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

ProductAnalyticsV2Surface _productSurface(ViewTrafficSource source) {
  return switch (source) {
    ViewTrafficSource.home => ProductAnalyticsV2Surface.feed,
    ViewTrafficSource.profile => ProductAnalyticsV2Surface.profile,
    ViewTrafficSource.search => ProductAnalyticsV2Surface.searchResults,
    ViewTrafficSource.discoveryNew ||
    ViewTrafficSource.discoveryNewCreators ||
    ViewTrafficSource.discoveryClassic ||
    ViewTrafficSource.discoveryForYou ||
    ViewTrafficSource.discoveryPopular ||
    ViewTrafficSource.discoveryFeatured ||
    ViewTrafficSource.discoveryBadges => ProductAnalyticsV2Surface.discovery,
    ViewTrafficSource.share ||
    ViewTrafficSource.unknown => ProductAnalyticsV2Surface.unknown,
  };
}
