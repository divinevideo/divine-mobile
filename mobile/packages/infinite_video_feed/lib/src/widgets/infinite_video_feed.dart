import 'dart:async';

import 'package:clock/clock.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart'
    show
        TargetPlatform,
        ValueListenable,
        defaultTargetPlatform,
        kIsWeb,
        setEquals,
        visibleForTesting;
import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerDeviceKind,
        PointerScrollEvent,
        PointerSignalEvent;
import 'package:flutter/services.dart' show HardwareKeyboard;
import 'package:flutter/widgets.dart';
import 'package:infinite_video_feed/src/models/builders.dart';
import 'package:infinite_video_feed/src/models/feed_first_frame_metric.dart';
import 'package:infinite_video_feed/src/models/feed_playback_session_metric.dart';
import 'package:infinite_video_feed/src/models/feed_playback_telemetry.dart';
import 'package:infinite_video_feed/src/models/video_error_type.dart';
import 'package:infinite_video_feed/src/models/video_retry_result.dart';
import 'package:infinite_video_feed/src/services/controller_subscriptions.dart';
import 'package:infinite_video_feed/src/services/derivative_failure_cache.dart';
import 'package:infinite_video_feed/src/services/disk_prefetcher.dart';
import 'package:infinite_video_feed/src/services/load_watchdog.dart';
import 'package:infinite_video_feed/src/services/playback_source_registry.dart';
import 'package:infinite_video_feed/src/services/pointer_scroll_pager.dart';
import 'package:infinite_video_feed/src/services/stale_playback_detector.dart';
import 'package:infinite_video_feed/src/utils/canonical_divine_url.dart';
import 'package:infinite_video_feed/src/utils/display_aspect_ratio.dart';
import 'package:infinite_video_feed/src/utils/playback_failure_log.dart';
import 'package:infinite_video_feed/src/utils/playback_sources.dart';
import 'package:infinite_video_feed/src/utils/source_loader.dart';
import 'package:infinite_video_feed/src/widgets/priority_pointer_signal_listener.dart';
import 'package:infinite_video_feed/src/widgets/video_item.dart';
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart';
import 'package:unified_logger/unified_logger.dart';

const _runtimeProcessingRetryDelays = <Duration>[
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 3),
  Duration(seconds: 5),
  Duration(seconds: 8),
];

/// Infinite scrolling video feed using native platform video players.
///
/// Manages [DivineVideoPlayerController] instances for the current and
/// optionally the next video. Uses [MediaCacheManager] to prefetch
/// upcoming videos to disk so playback starts from local storage.
class InfiniteVideoFeed extends StatefulWidget {
  /// Creates an infinite scrolling video feed.
  const InfiniteVideoFeed({
    required this.videos,
    required this.cache,
    this.videoBuilder,
    this.urlResolver,
    this.prefetchUrlResolver,
    this.onPrefetchDownload,
    this.onPrefetchSummary,
    this.preferB2Original = false,
    this.bunnyPlaybackPaths = const {},
    this.bunnyPlaybackSelector,
    this.loadingBuilder,
    this.errorBuilder,
    this.overlayBuilder,
    this.scrollPhysics,
    this.interstitialIndex,
    this.interstitialBuilder,
    this.onInterstitialChanged,
    this.initialIndex = 0,
    this.initialVolume = 1.0,
    this.onVolumeChanged,
    this.scrollDirection = Axis.vertical,
    this.keepPreviousAlive = true,
    this.keepNextAlive = true,
    this.preloadWrapToStart = false,
    this.releaseNeighboursWhenInactive = false,
    this.releaseCurrentWhenInactive = false,
    this.prefetchCount = 8,
    this.shouldPortraitExpand = true,
    this.letterboxAlignment = Alignment.center,
    this.maxPlaybackDuration,
    this.onActiveVideoChanged,
    this.onNearEnd,
    this.onForwardBoundary,
    this.nearEndThreshold = 15,
    this.prefetchOnMount = false,
    this.onVideoLoopCompleted,
    this.onPlaybackSwipe,
    this.onVideoStalled,
    this.slowLoadThreshold = const Duration(seconds: 8),
    this.preloadGracePeriod = const Duration(seconds: 3),
    this.isActive = true,
    this.isHostForeground = true,
    this.isSurfaceVisible = true,
    this.canAutoPlay,
    this.autoRetryMaxAttempts = 4,
    this.autoRetryBaseDelay = const Duration(seconds: 2),
    this.autoRetryMaxDelay = const Duration(seconds: 30),
    super.key,
  });

  /// Whether the native video player is supported on the current platform.
  ///
  /// Returns `true` on Android, iOS, macOS, Linux, Windows, and web.
  static bool get isSupported =>
      _isSupportedOverrideForTesting ??
      (kIsWeb ||
          {
            TargetPlatform.android,
            TargetPlatform.iOS,
            TargetPlatform.macOS,
            TargetPlatform.linux,
            TargetPlatform.windows,
          }.contains(defaultTargetPlatform));

  static bool? _isSupportedOverrideForTesting;

  // coverage:ignore-start
  // Test hook used by app-layer widget tests outside this package.
  /// Current test override for [isSupported].
  @visibleForTesting
  static bool? get debugIsSupportedOverride => _isSupportedOverrideForTesting;

  /// Overrides [isSupported] in tests. Set to `null` to clear override.
  @visibleForTesting
  static set debugIsSupportedOverride(bool? value) {
    _isSupportedOverrideForTesting = value;
  }
  // coverage:ignore-end

  /// The list of videos to display.
  final List<VideoEvent> videos;

  /// Resolves the playback URL for a [VideoEvent].
  ///
  /// When provided, called instead of using [VideoEvent.videoUrl] directly.
  /// Use this to apply platform-aware URL selection (e.g. progressive MP4
  /// for short videos instead of raw blob URLs).
  ///
  /// Falls back to [VideoEvent.videoUrl] when `null`.
  final String? Function(VideoEvent video)? urlResolver;

  /// Optional rendition choice for speculative disk transfers only.
  final String? Function(VideoEvent video)? prefetchUrlResolver;

  /// Observes fresh completed disk downloads for adaptive quality.
  final void Function(int bytes, Duration elapsed)? onPrefetchDownload;

  /// Aggregate disk traffic when the feed is hidden, replaced or closed.
  final void Function(PrefetchSummary summary)? onPrefetchSummary;

  /// Internal original-only mirror canary, after normal rendition selection.
  /// Only a selected B2 original bypasses event-ID disk caching and prefetch.
  /// Switching this off rebuilds subsequent playback with canonical sources.
  /// Ignored for a slot retried with viewer-auth headers.
  final bool preferB2Original;

  /// Verified original, progressive MP4 and HLS master paths for this device.
  /// An empty set disables the canary.
  final Set<String> bunnyPlaybackPaths;

  /// Fetches the server-selected public playback inventory. Null disables it.
  /// `opensCachedBytes` is true when the slot would otherwise play disk bytes.
  final Future<Set<String>> Function(
    VideoEvent video, {
    bool opensCachedBytes,
  })?
  bunnyPlaybackSelector;

  /// Builder for the loading state shown while a video initializes.
  final LoadingBuilder? loadingBuilder;

  /// Builder for the error state.
  final ErrorBuilder? errorBuilder;

  /// Builder that wraps or replaces the default video player widget.
  ///
  /// When provided, called instead of the default [VideoItemWidget].
  /// Use this to inject metrics tracking, custom sizing, or other
  /// wrappers around the raw video surface.
  ///
  /// When `null`, the feed renders [VideoItemWidget] directly.
  final VideoBuilder? videoBuilder;

  /// Builder for the overlay layer rendered on top of the video.
  final OverlayBuilder? overlayBuilder;

  /// Optional physics for page swiping.
  ///
  /// When `null`, a tuned default is used for short-video feeds.
  final ScrollPhysics? scrollPhysics;

  /// Optional non-video page inserted before this logical video index.
  /// Ignored unless a builder exists and the index lies inside the video list.
  /// Video indices, controller keys and callbacks remain video-only.
  final int? interstitialIndex;

  /// Builds the optional non-video page. No player or video telemetry is
  /// allocated for it; playback pauses while the page is visible.
  final WidgetBuilder? interstitialBuilder;

  /// Reports entering or leaving the non-video page.
  final ValueChanged<bool>? onInterstitialChanged;

  /// The cache manager used for disk prefetching and cached playback.
  ///
  /// Must be initialized before passing it in.
  final MediaCacheManager cache;

  /// The initial video index to display.
  final int initialIndex;

  /// The initial playback volume (0.0 silent, 1.0 full).
  ///
  /// Defaults to `1.0`. Use [InfiniteVideoFeedState.setVolume] to change the
  /// volume after the feed is mounted.
  final double initialVolume;

  /// Whether the feed is allowed to play its active video.
  ///
  /// When `false`, the feed pauses the current video and suppresses any
  /// internal resume/play side effects until it becomes active again.
  final bool isActive;

  /// Whether the host window is currently foregrounded and focused for
  /// playback.
  ///
  /// Defaults to `true`. On hosts with
  /// [DivineVideoPlayerController.requiresExplicitPlayback] (Mac-hosted apps),
  /// a foregrounded feed autoplays on open, navigation, and auto-advance, but
  /// losing host foreground pauses playback and holds it paused on return until
  /// the viewer explicitly plays or navigates to another video. Ordinary in-app
  /// deactivation ([isActive] becoming `false` while [isHostForeground] stays
  /// `true`, such as switching tabs or opening a sheet) still resumes on
  /// return.
  final bool isHostForeground;

  /// Whether the current page is visible enough to repaint on app foreground.
  /// Leave enabled for overlays that pause playback while the video is visible.
  final bool isSurfaceVisible;

  /// Per-video autoplay gate consulted before the feed starts playback.
  ///
  /// Return `false` to keep a video paused while it is the active page —
  /// e.g. while a content warning overlay is shown. The controller is
  /// still initialized so the first frame can render behind the overlay.
  /// Once the gate opens, call [InfiniteVideoFeedState.resumeCurrentPlayback]
  /// to start playback without a page change.
  ///
  /// When `null`, every video is allowed to play. On a Mac host that lost
  /// focus or slept, playback still waits for explicit Play or navigation;
  /// see [InfiniteVideoFeedState.resumeCurrentPlayback].
  final bool Function(VideoEvent video)? canAutoPlay;

  /// Hook: Called when the playback volume changes (mute/unmute/setVolume).
  ///
  /// The callback receives the new volume value (0.0 = muted, 1.0 = full).
  /// Use this to persist the mute/volume state outside the package.
  final ValueChanged<double>? onVolumeChanged;

  /// The scroll direction of the feed.
  final Axis scrollDirection;

  /// Whether to keep the previous video's player alive for instant playback
  /// when swiping back.
  ///
  /// When `true`, the controller for index `currentIndex - 1` stays
  /// initialized alongside the current one. Defaults to `true`.
  final bool keepPreviousAlive;

  /// Whether to keep the next video's player alive for instant playback
  /// on swipe.
  ///
  /// When `true`, the controller for index `currentIndex + 1` stays
  /// initialized alongside the current one. Defaults to `true`.
  final bool keepNextAlive;

  /// Whether playing the last video keeps the first video's player warm in the
  /// live window so wrapping back to index `0` starts without a cold load.
  ///
  /// Only takes effect while [keepNextAlive] is `true` and neighbours are not
  /// released. Defaults to `false`.
  final bool preloadWrapToStart;

  /// Whether the neighbour players and disk prefetch are released while the
  /// feed is inactive (see [isActive]).
  ///
  /// When `true` and the feed becomes inactive — e.g. the user switches tabs
  /// or pushes a route over a feed that stays mounted in the background — the
  /// previous/next controllers are disposed and any in-flight disk prefetch is
  /// cancelled. Only the current controller is retained, so playback resumes
  /// instantly when the feed becomes active again; the neighbours
  /// re-initialize and prefetch resumes on reactivation.
  ///
  /// When `false` (the default), neighbours and prefetch stay warm while
  /// inactive — appropriate for a feed that only pauses transiently while
  /// staying on screen (e.g. behind a focused text composer).
  final bool releaseNeighboursWhenInactive;

  /// Whether the *current* player is released too — a full drain of the live
  /// window — while the feed is inactive (see [isActive]).
  ///
  /// A backgrounded feed normally keeps its current player warm even when
  /// neighbours are released ([releaseNeighboursWhenInactive]), so playback
  /// resumes instantly at the same frame on reactivation. Set this `true` only
  /// while a surface that needs the device's scarce hardware video codecs for
  /// itself is open — the camera, the video editor, or the exporter. When it is
  /// `true` and the feed is (or becomes) inactive, every native player is
  /// disposed, handing the decoders back. The current video re-initializes —
  /// restarting from its first frame — when the feed becomes active again.
  ///
  /// Takes precedence over [releaseNeighboursWhenInactive]: a full drain
  /// releases the neighbours regardless of that flag.
  final bool releaseCurrentWhenInactive;

  /// Number of videos ahead of the current index to prefetch to disk.
  ///
  /// These videos are downloaded via [MediaCacheManager] and played
  /// from local storage when the user reaches them.
  final int prefetchCount;

  /// Controls how videos are fitted into the feed viewport.
  ///
  /// When `true`, non-square videos expand to [BoxFit.cover] while
  /// square (1:1) videos use [BoxFit.contain].
  /// When `false`, all videos use [BoxFit.contain].
  ///
  /// Defaults to `true`.
  final bool shouldPortraitExpand;

  /// Where a contained (letterboxed) video sits in the feed viewport.
  ///
  /// A covering video is always centered. Defaults to [Alignment.center].
  final Alignment letterboxAlignment;

  /// Hard cap on how long each video plays before the native player loops.
  ///
  /// Applied as the clip end position ([VideoClip.end]) on every source the
  /// feed opens, so the loop point lives in the platform player: Android
  /// clips the `MediaItem` and repeats it, iOS trims the composition the
  /// `AVPlayerLooper` loops over. A source shorter than the cap plays to its
  /// natural end — both backends clamp the clip end to the real duration.
  ///
  /// When `null`, every source plays to its full length.
  final Duration? maxPlaybackDuration;

  /// Called when the active video changes.
  final OnActiveVideoChanged? onActiveVideoChanged;

  /// Called when the user is near the end of the list.
  final VoidCallback? onNearEnd;

  /// Handles a wheel scroll or next-page action past the last video.
  ///
  /// Supply this while more videos can be requested. With no handler, a
  /// forward wheel scroll at the boundary is left to the enclosing scrollable.
  final VoidCallback? onForwardBoundary;

  /// How many videos from the end should trigger [onNearEnd].
  final int nearEndThreshold;

  /// Whether to check [onNearEnd] when the opening list mounts.
  final bool prefetchOnMount;

  /// Called each time the active video completes a loop.
  ///
  /// Fires when the playback position resets from near the end of the clip
  /// back to the beginning — the native player looping the clip it was
  /// opened with, which [maxPlaybackDuration] may already have shortened.
  ///
  /// The `currentIndex` argument is the feed index of the video that looped.
  /// Use this to implement auto-advance logic in the owning widget.
  final void Function(int currentIndex)? onVideoLoopCompleted;

  /// Local to this player. Failed starts and visibility changes are not swipes.
  final void Function(String videoId, int index, Duration watched)?
  onPlaybackSwipe;

  /// Called when the active video stalls — all source fallbacks are
  /// exhausted or the load watchdog times out without a source to retry.
  ///
  /// The feed marks the video as an error automatically. Use this
  /// callback to auto-advance the feed or show a custom toast.
  final void Function(int index)? onVideoStalled;

  /// Duration after which a buffering video is considered slow.
  ///
  /// When the active video's playback status stays buffering or idle
  /// for this duration the player tries the next URL in its fallback list.
  /// Defaults to 8 seconds.
  final Duration slowLoadThreshold;

  /// Maximum wait for a first frame before starting more off-screen work.
  ///
  /// A promoted neighbour still opening its source gets priority over the
  /// next preload. A network preload gets priority over disk prefetch.
  /// Defaults to 3 seconds per wait.
  final Duration preloadGracePeriod;

  /// How many times the active video automatically re-initializes after it
  /// fails to load before auto-retry gives up (manual retry still works).
  ///
  /// On a flaky connection a transient stall would otherwise leave a
  /// permanent error tile; auto-retry heals it once the network recovers.
  /// Defaults to 4.
  final int autoRetryMaxAttempts;

  /// Base delay before the first automatic retry of a failed active video.
  ///
  /// The delay doubles per attempt (capped at [autoRetryMaxDelay]) so a
  /// still-bad connection isn't hammered. Defaults to 2 seconds.
  final Duration autoRetryBaseDelay;

  /// Upper bound on the exponential auto-retry backoff. Defaults to 30s.
  final Duration autoRetryMaxDelay;

  /// Backoff before the next automatic retry of an errored video, or `null`
  /// when [attempt] has reached [maxAttempts] (auto-retry gives up; manual
  /// retry still works). Doubles [baseDelay] per attempt, capped at
  /// [maxDelay].
  @visibleForTesting
  static Duration? autoRetryDelay({
    required int attempt,
    required int maxAttempts,
    required Duration baseDelay,
    required Duration maxDelay,
  }) {
    if (attempt >= maxAttempts) return null;
    // Cap the shift so a large maxAttempts can't overflow the multiply; the
    // clamp below is the real bound, this only keeps the intermediate sane.
    final factor = 1 << (attempt > 16 ? 16 : attempt);
    final scaled = baseDelay.inMilliseconds * factor;
    return Duration(milliseconds: scaled.clamp(0, maxDelay.inMilliseconds));
  }

  @override
  State<InfiniteVideoFeed> createState() => InfiniteVideoFeedState();
}

/// State for [InfiniteVideoFeed]. Owns the live controller window and
/// orchestrates the focused services that handle prefetching, source
/// failover, slow-load detection, stalled-playback recovery, and
/// per-controller stream subscriptions.
///
/// Exposes [pauseActive], [resumeActive], [animateToPage], [jumpToPage],
/// [nextPage], [previousPage] and [currentIndex] for owning widgets that need
/// to drive the feed imperatively.
///
/// A mouse wheel notch, or a trackpad swipe a browser reports as wheel events,
/// moves exactly one video (see [PointerScrollPager]).
class InfiniteVideoFeedState extends State<InfiniteVideoFeed> {
  static const _logName = 'InfiniteVideoFeed';
  static const _loopEndThreshold = Duration(seconds: 1);
  static const _loopStartThreshold = Duration(seconds: 1);
  static const _pageJumpDuration = Duration(milliseconds: 300);
  static const Cubic _pageJumpCurve = Curves.easeInOut;

  /// How far a trackpad swipe reported as wheel events has to scroll before it
  /// moves a video, so a small, accidental trackpad movement does not.
  ///
  /// A mouse wheel notch moves a video however small its delta: a slow notch
  /// in a browser on macOS reports only about 4 pixels.
  static const _trackpadScrollStepThreshold = 40.0;

  late final PageController _pageController;
  final _pointerScrollPager = PointerScrollPager();

  /// The physical page a [nextPage] or [previousPage] animation is heading for,
  /// so a second key press during the animation moves on from there rather than
  /// repeating the step it is still finishing.
  int? _stepTargetPage;

  /// One revision counter per page index; the page's subtree listens to it.
  ///
  /// Player state changes (init, dimensions, first frame, errors) and the
  /// active-page flip concern one or two pages, so they bump those counters
  /// instead of calling [setState] on the whole [PageView]. A feed-wide
  /// `setState` rebuilt every mounted page's overlay — author row, caption,
  /// action rail, subtitle pill — three or four times per swipe, and that
  /// rebuild plus the text relayout it forced was the one late frame each
  /// swipe still had after the raster work landed.
  final _pageRevisions = <int, ValueNotifier<int>>{};
  late final ValueNotifier<double> _pagePosition;

  // Live controller window — read by build(). Stays on the State because
  // build() needs synchronous access to it.
  final _controllers = <int, DivineVideoPlayerController>{};
  // The engine can keep the last image for a registered texture even when
  // the native player clears its pixel buffer. Dimensions alone cannot
  // prove that a recycled surface has a frame from its new clip.
  final _awaitingHandoffFrame = Expando<bool>();

  // Bounded pool of initialized, reset controllers evicted from the live
  // window during active scrolling. Reusing a warm native player skips
  // `create` / texture registration / `setLooping` round-trips and lets
  // ExoPlayer reuse its hardware decoder across consecutive clips without
  // increasing the peak number of live players. Drained on backgrounding,
  // codec-heavy surface takeover, feed replacement, and dispose.
  static const _maxRecycledControllers = 1;
  final _recycledControllers = <DivineVideoPlayerController, Future<void>>{};

  // A page change can take over activation once source and volume setup
  // finish. Until then, the initializer owns the first play request.
  final _sourceReadyIndices = <int>{};

  // Indices currently streaming directly from the network in a live player.
  // Passed to [DiskPrefetcher.run] so the background prefetcher never
  // double-downloads a video a live player is already fetching.
  final _streamingNetworkIndices = <int>{};

  // Promotion signals for off-screen controllers waiting on an already-running
  // DiskPrefetcher download of their video. Swiping onto that index completes
  // its promotion immediately, cancelling the full-file prefetch so the active
  // player streams progressively with 100% of link bandwidth.
  final _prefetchCoalescePromotions = <int, Completer<void>>{};

  // Rapid-swipe cadence detector: when the viewer flicks quickly across
  // multiple videos, defer speculative off-screen network work briefly so the
  // active video gets exclusive bandwidth and skipped videos waste no bytes.
  static const _rapidSwipeInterval = Duration(milliseconds: 450);
  static const _rapidSwipeSettleDelay = Duration(milliseconds: 220);

  static const int _prefetchCoalesceProgressThresholdBytes = 384 * 1024;
  static const _prefetchCoalesceShortTimeout = Duration(milliseconds: 350);
  DateTime? _lastPageChangeAt;
  Duration? _recentDwell;
  bool _rapidSwipe = false;

  // Do not immediately restart a skipped stream as the previous neighbour.
  int? _lastAbandonedNetworkIndex;
  Timer? _previousLoadExpiry;
  final _rapidSwipeSettleTimers = <Timer, Completer<void>>{};

  // UI-facing state — drives build(). Stays on the State.
  final _errors = <int>{};
  final _loadingSourceFailures = <int>{};
  final _errorTypes = <int, VideoErrorType>{};
  final _terminalErrorTypesByVideoId = <String, VideoErrorType>{};
  final _terminalPlaybackErrorsByVideoId = <String, FeedPlaybackError>{};
  // Viewer auth headers per index, applied to every resolved playback source
  // for that index. The age-gate token is a hash-bound BUD-01 (kind 24242)
  // auth, valid for any variant URL of the same blob, so one header set covers
  // the optimized, HLS, and raw sources alike.
  final _httpHeadersByIndex = <int, Map<String, String>>{};

  // Indices currently performing a source failover. Stale `hasError`
  // events from the old source can arrive between `stop()` and `setSource()`
  // — this guard prevents them from re-triggering failover or showing
  // the error UI on top of a successfully recovered controller.
  final _failoverInFlight = <int>{};
  final _processingRetryInFlight = <int>{};
  final _processingRetryAttempts = <int, int>{};

  // Indices whose initial source was the on-disk cache file. If a runtime
  // error fires for one of these we evict the cached file so future loads
  // hit the network instead of replaying the corrupt bytes.
  final _loadedFromCache = <int>{};
  FeedFirstFrameTimer? _activeFirstFrameTimer;
  final _preloadGraceTimers = <Timer, Completer<void>>{};
  final _telemetryLoads = <int, FeedPlaybackLoad>{};
  final _networkSubscriptions =
      <int, StreamSubscription<Map<String, Object?>>>{};
  int _currentIndex = 0;
  bool _interstitialVisible = false;
  bool _ignoringTransientInterstitial = false;
  bool _suppressSameVideoActivationOnJump = false;

  /// Whether the visible page is the optional non-video interstitial.
  bool get isShowingInterstitial => _interstitialVisible;

  /// Whether an optional interstitial sits immediately before [videoIndex].
  bool hasInterstitialBefore(int videoIndex) => _slotFor(widget) == videoIndex;

  int? _slotFor(InfiniteVideoFeed feed) {
    final index = feed.interstitialIndex;
    return feed.interstitialBuilder != null &&
            index != null &&
            index > 0 &&
            index < feed.videos.length
        ? index
        : null;
  }

  int _pageForVideo(int index) {
    final slot = _slotFor(widget);
    return slot != null && index >= slot ? index + 1 : index;
  }

  int get _physicalPageCount =>
      widget.videos.length + (_slotFor(widget) == null ? 0 : 1);

  int get _currentPhysicalPage {
    final slot = _slotFor(widget);
    if (_interstitialVisible && slot != null) return slot;
    return _pageForVideo(_currentIndex);
  }

  void _onPhysicalPageChanged(int page) {
    final slot = _slotFor(widget);
    if (slot != null && page == slot) {
      if (_ignoringTransientInterstitial || _interstitialVisible) return;
      _interstitialVisible = true;
      _setPlaybackActive(false);
      _watchdog.stop(_currentIndex);
      _staleDetector.stop();
      _rebuildPage(_currentIndex);
      widget.onInterstitialChanged?.call(true);
      return;
    }
    final targetVideoIndex = slot != null && page > slot ? page - 1 : page;
    if (_interstitialVisible) {
      _interstitialVisible = false;
      widget.onInterstitialChanged?.call(false);
      if (targetVideoIndex == _currentIndex) {
        // Returning to the same video paused behind the card: resume through
        // _setPlaybackActive (which skips first-frame timing for an already
        // painted frame) without re-running _onPageChanged or duplicating
        // onActiveVideoChanged.
        _setPlaybackActive(_ownerWantsPlayback);
        _rebuildPage(_currentIndex);
        return;
      }
      // Activate the incoming video's controller below, without briefly
      // resuming the outgoing video behind the card.
      _isActive = _ownerWantsPlayback;
    } else if (_suppressSameVideoActivationOnJump &&
        targetVideoIndex == _currentIndex) {
      _suppressSameVideoActivationOnJump = false;
      return;
    }
    _suppressSameVideoActivationOnJump = false;
    _onPageChanged(targetVideoIndex);
  }

  void _jumpToCurrentVideo() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.videos.isEmpty || !_pageController.hasClients) {
        return;
      }
      final target = _pageForVideo(_currentIndex);
      if (_pageController.page?.round() != target) {
        _pageController.jumpToPage(target);
      }
      _suppressSameVideoActivationOnJump = false;
    });
  }

  /// The autoplay-gate answer this widget last acted on for [_currentIndex].
  ///
  /// Captured rather than re-derived from `oldWidget`, because the caller's
  /// [InfiniteVideoFeed.canAutoPlay] is typically a tear-off that reads live
  /// external state. Evaluating it against the old and the new widget in the
  /// same frame therefore returns the same answer, and an externally driven
  /// gate change is invisible (#6899). `null` means no decision has been
  /// applied yet, so there is no transition to react to.
  bool? _lastAppliedGate;

  /// Whether a player with
  /// [DivineVideoPlayerController.requiresExplicitPlayback] must wait for an
  /// explicit Play or navigation before starting.
  ///
  /// Starts `false` while the host is foregrounded so Mac-hosted feeds autoplay
  /// on open, swipe, and auto-advance. Becomes `true` when the host loses
  /// focus, hides, or sleeps — or when the viewer explicitly pauses — so
  /// refocusing, waking, or a background failover never starts playback on its
  /// own. Cleared by explicit Play, by navigating to another page while
  /// foregrounded, or by a full feed replacement while foregrounded.
  bool _awaitingExplicitResume = false;
  StreamSubscription<bool>? _hostForegroundSubscription;

  // Current playback volume applied to the active controller and all
  // controllers that become active. Seeded from widget.initialVolume.
  late double _volume;
  late bool _isActive;
  // Distinguish the owner's playback request from the temporary card pause.
  late bool _ownerWantsPlayback;

  // Set when a full drain (releaseCurrentWhenInactive) tore down the current
  // controller while inactive. The next activation re-initializes the window
  // instead of trying to resume a player that no longer exists.
  bool _needsReinitOnActivate = false;

  // Generation counter for the player window so async neighbour-init can
  // detect that the user scrolled away mid-load.
  int _playerWindowGeneration = 0;

  // Per-index generation token used by _initController to cancel stale
  // async work when ownership changes while awaits are in flight.
  final _controllerInitGenerations = <int, int>{};
  int _nextInitGeneration = 0;

  // Pending automatic-retry timers and per-index attempt counters for the
  // active errored video. Only the visible index is auto-retried; the
  // counter resets when the video plays or the slot is disposed.
  final _autoRetryTimers = <int, Timer>{};
  final _autoRetryAttempts = <int, int>{};

  // ─── Services ───────────────────────────────────────────────────────────

  late final PlaybackSourceRegistry _sources;
  late final DerivativeFailureCache _derivativeFailures;
  late final DiskPrefetcher _prefetcher;
  late final LoadWatchdog _watchdog;
  late final StalePlaybackDetector _staleDetector;
  late final ControllerSubscriptions _subscriptions;

  /// Whether a wait for data after playback started still goes through the
  /// stale detector's recovery: on iOS and macOS, where AVPlayer reported
  /// such waits as playing until it reported them as buffering.
  static bool get _staleDetectorWatchesBuffering =>
      !kIsWeb &&
      {
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  // ─── Public API ─────────────────────────────────────────────────────────

  /// Logical index of the last active video, retained while the card is
  /// visible.
  int get currentIndex => _currentIndex;

  /// The feed indices that currently have a live player controller.
  ///
  /// Exposed for tests that assert the live player window shrinks to the
  /// current video when the feed is released on inactivity (see
  /// [InfiniteVideoFeed.releaseNeighboursWhenInactive]).
  @visibleForTesting
  Set<int> get debugLiveControllerIndices => _controllers.keys.toSet();

  /// Number of warm controllers currently waiting in the recycle pool.
  @visibleForTesting
  int get debugRecycledControllerCount => _recycledControllers.length;

  /// Video ids with terminal playback failures that should not auto-retry.
  ///
  /// Exposed for tests that assert a confirmed unplayable video remains an
  /// error even after its off-screen controller is disposed.
  @visibleForTesting
  Set<String> get debugTerminalErrorVideoIds =>
      _terminalErrorTypesByVideoId.keys.toSet();

  int _clampIndex(int index) {
    if (widget.videos.isEmpty) return 0;
    return index.clamp(0, widget.videos.length - 1);
  }

  /// Continuous page position for scroll-driven overlay effects.
  ///
  /// Value is 0-based and includes fractional positions while the page view
  /// is between two items.
  ValueListenable<double> get pagePositionListenable => _pagePosition;

  /// Pauses the currently active video without changing the page.
  void pauseActive() {
    _ownerWantsPlayback = false;
    _setPlaybackActive(false);
  }

  /// Resumes the currently active video without changing the page.
  void resumeActive() {
    _ownerWantsPlayback = true;
    _setPlaybackActive(!_interstitialVisible);
  }

  /// Re-evaluates playback for the active video and starts it if allowed.
  ///
  /// Unlike [resumeActive], this works while the feed is already active —
  /// use it after an external [InfiniteVideoFeed.canAutoPlay] gate opens
  /// (e.g. the user dismissed a content warning) so the already
  /// initialized controller starts playing without a page change.
  ///
  /// Pass [explicitPlay] when the viewer explicitly asked to play (tap, Space,
  /// enabling Auto, or dismissing a content warning). On a Mac host that was
  /// paused by losing focus, sleeping, or an explicit pause, this clears the
  /// resume hold so playback starts again. The [InfiniteVideoFeed.canAutoPlay]
  /// gate applies either way.
  void resumeCurrentPlayback({bool explicitPlay = false}) {
    _resumeCurrentPlaybackIfReady(explicitPlay: explicitPlay);
  }

  /// Pauses the active video without changing the page or the feed's active
  /// state.
  ///
  /// The imperative counterpart to [resumeCurrentPlayback]. Unlike
  /// [pauseActive], this leaves [_isActive] untouched, so the owner can resume
  /// the current video without reactivating the entire feed.
  void pauseCurrentPlayback() {
    _pauseCurrentPlayback();
  }

  /// Sets the playback volume (0.0 silent, 1.0 full).
  ///
  /// Only an initialized active controller is updated immediately. Every other
  /// controller, including an active one whose `initialize()` is still in
  /// flight, reads the new volume when [_initController] applies it, so there
  /// is no need to touch them here.
  ///
  /// Calls [InfiniteVideoFeed.onVolumeChanged] with the new value.
  void setVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (_volume == clamped) return;
    _volume = clamped;
    final active = _controllers[_currentIndex];
    if (active != null && active.isInitialized) {
      unawaited(active.setVolume(clamped));
    }
    widget.onVolumeChanged?.call(clamped);
  }

  /// Animate the page view to [index].
  Future<void> animateToPage(int index) async {
    if (!mounted || widget.videos.isEmpty) return;

    final targetIndex = index.clamp(0, widget.videos.length - 1);
    _ignoringTransientInterstitial = true;
    try {
      await _pageController.animateToPage(
        _pageForVideo(targetIndex),
        duration: _pageJumpDuration,
        curve: _pageJumpCurve,
      );
    } finally {
      _ignoringTransientInterstitial = false;
    }
  }

  /// Jumps the page view directly to [index] without a scroll animation.
  void jumpToPage(int index) {
    if (!mounted || widget.videos.isEmpty) return;
    if (!_pageController.hasClients) return;

    final targetIndex = index.clamp(0, widget.videos.length - 1);
    final targetPage = _pageForVideo(targetIndex);
    _ignoringTransientInterstitial = true;
    try {
      _pageController.jumpToPage(targetPage);
    } finally {
      _ignoringTransientInterstitial = false;
    }
  }

  /// Animates to the next page (video or armed interstitial), or calls
  /// [InfiniteVideoFeed.onForwardBoundary] when already on the last video.
  Future<void> nextPage() => _stepPage(1);

  /// Animates to the previous page (video or armed interstitial). Does nothing
  /// on the first one.
  Future<void> previousPage() => _stepPage(-1);

  Future<void> _stepPage(int step) async {
    if (!mounted || widget.videos.isEmpty) return;
    final currentPage = _currentPhysicalPage;
    final from = _stepTargetPage ?? currentPage;
    final target = (from + step).clamp(0, _physicalPageCount - 1);
    if (target == from) {
      if (step > 0 && from == currentPage) {
        widget.onForwardBoundary?.call();
      }
      return;
    }
    _stepTargetPage = target;
    try {
      await _pageController.animateToPage(
        target,
        duration: _pageJumpDuration,
        curve: _pageJumpCurve,
      );
    } finally {
      if (_stepTargetPage == target) _stepTargetPage = null;
    }
  }

  /// Claims wheel and browser trackpad scrolls before the nested page view.
  ///
  /// The page view would apply raw deltas and cut short an ongoing animation.
  /// The enclosing scrollable can handle input when the feed is at a true end.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final modifiers = ScrollConfiguration.of(context).pointerAxisModifiers;
    final scrollsAcross =
        event.kind == PointerDeviceKind.mouse &&
        HardwareKeyboard.instance.logicalKeysPressed.any(modifiers.contains);
    final Offset(:dx, :dy) = event.scrollDelta;
    final (along, across) = widget.scrollDirection == Axis.vertical
        ? (dy, dx)
        : (dx, dy);
    final position = _pageController.position;
    final acceptsOffset = position.physics.shouldAcceptUserOffset(position);
    final direction = axisDirectionIsReversed(position.axisDirection) ? -1 : 1;
    final delta = !scrollsAcross && along.abs() > across.abs()
        ? along * direction
        : 0.0;
    if (delta == 0) {
      // Keep the burst together even when some of it goes sideways. A
      // Scrollable can still bid on one component of the rejected delta.
      _pointerScrollPager.observe(event.timeStamp);
      final nativeDelta = (scrollsAcross ? across : along) * direction;
      final target = (position.pixels + nativeDelta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (acceptsOffset && nativeDelta != 0 && target != position.pixels) {
        // Block the native PageView fallback. Raw listeners, including
        // horizontal feed tuning, still see the event before it resolves.
        GestureBinding.instance.pointerSignalResolver.register(
          event,
          (rejected) => rejected.respond(allowPlatformDefault: true),
        );
      }
      return;
    }

    final atEnd = delta < 0
        ? position.pixels <= position.minScrollExtent
        : position.pixels >= position.maxScrollExtent;
    if (!acceptsOffset ||
        (atEnd && (delta < 0 || widget.onForwardBoundary == null))) {
      _pointerScrollPager.observe(event.timeStamp);
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (_) => _onPointerScroll(event, delta),
    );
  }

  void _onPointerScroll(PointerScrollEvent scroll, double delta) {
    final step = _pointerScrollPager.add(
      delta,
      timeStamp: scroll.timeStamp,
      threshold: scroll.kind == PointerDeviceKind.trackpad
          ? _trackpadScrollStepThreshold
          : 0,
      canStep: !_pageController.position.isScrollingNotifier.value,
    );
    // Keeps a browser from also scrolling the page the app is embedded in.
    scroll.respond(allowPlatformDefault: false);
    if (step != 0) unawaited(_stepPage(step));
  }

  /// Activates [index] without waiting for a scroll animation.
  ///
  /// Device benchmarks use this hook because a continuously-rendering native
  /// texture prevents the integration-test binding from settling a synthetic
  /// drag. Production callers should use [animateToPage] or [jumpToPage].
  @visibleForTesting
  void debugActivatePage(int index) {
    if (!mounted || widget.videos.isEmpty) return;
    _onPhysicalPageChanged(
      _pageForVideo(index.clamp(0, widget.videos.length - 1)),
    );
  }

  /// Marks [index] as having hit a source failure during loading, for widget
  /// tests that run without platform player channels.
  @visibleForTesting
  void debugMarkLoadingSourceFailed(int index) {
    _markLoadingSourceFailed(index);
  }

  void _syncPagePosition() {
    late final double page;
    if (_pageController.hasClients) {
      page = _pageController.page ?? _currentIndex.toDouble();
    } else {
      page = _currentIndex.toDouble(); // coverage:ignore-line
    }
    final slot = _slotFor(widget);
    final videoPosition = slot == null || page <= slot - 1
        ? page
        : page <= slot
        ? (slot - 1).toDouble()
        : page - 1;
    if ((_pagePosition.value - videoPosition).abs() < 0.0001) return;
    _pagePosition.value = videoPosition;
  }

  // ─── Lifecycle ──────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _currentIndex = _clampIndex(widget.initialIndex);
    _volume = widget.initialVolume;
    _isActive = widget.isActive;
    _ownerWantsPlayback = widget.isActive;
    _awaitingExplicitResume = !widget.isHostForeground;
    _hostForegroundSubscription = DivineVideoPlayerController
        .hostForegroundChanges
        .listen((foreground) {
          if (!foreground) _awaitingExplicitResume = true;
        });
    _pagePosition = ValueNotifier<double>(_currentIndex.toDouble());
    _pageController = PageController(initialPage: _pageForVideo(_currentIndex))
      ..addListener(_syncPagePosition);

    _sources = PlaybackSourceRegistry();
    _derivativeFailures = DerivativeFailureCache();
    _prefetcher = DiskPrefetcher(
      cache: widget.cache,
      log: _log,
      onDownload: (bytes, elapsed) =>
          widget.onPrefetchDownload?.call(bytes, elapsed),
    );
    // coverage:ignore-start
    // Callback wiring only; exercised transitively by watchdog/detector tests
    // but not counted in optimized widget coverage.
    _watchdog = LoadWatchdog(
      threshold: widget.slowLoadThreshold,
      onSlowLoad: (index) => unawaited(
        _retryWithNextSource(index, detectedStall: true),
      ),
      log: _log,
    );
    _staleDetector = StalePlaybackDetector(
      onSeekRecovery: _seekKick,
      onSourceFailover: (index) => unawaited(
        _retryWithNextSource(index, detectedStall: true),
      ),
      log: _log,
      watchesBuffering: _staleDetectorWatchesBuffering,
    );
    // coverage:ignore-end
    _subscriptions = ControllerSubscriptions();

    _beginFirstFrameMeasurement(_currentIndex);
    unawaited(_onIndexChanged(_currentIndex));
    if (widget.prefetchOnMount) _scheduleNearEndCheckIfNeeded();
  }

  @override
  void didUpdateWidget(InfiniteVideoFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_slotFor(widget) != _slotFor(oldWidget)) {
      if (_interstitialVisible) {
        _interstitialVisible = false;
        _suppressSameVideoActivationOnJump = true;
        _setPlaybackActive(_ownerWantsPlayback);
        _rebuildPage(_currentIndex);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onInterstitialChanged?.call(false);
        });
      }
      _jumpToCurrentVideo();
    }
    if (widget.isHostForeground != oldWidget.isHostForeground &&
        !widget.isHostForeground) {
      _awaitingExplicitResume = true;
    }
    if (widget.isActive != oldWidget.isActive) {
      _ownerWantsPlayback = widget.isActive;
      _setPlaybackActive(widget.isActive && !_interstitialVisible);
    } else if (!widget.isActive) {
      _reconcileInactiveReleasePolicy(oldWidget);
    }
    _syncCurrentAutoPlayGate();
    if (widget.isSurfaceVisible != oldWidget.isSurfaceVisible) {
      _updateSurfaceActivity(_currentIndex);
    }
    final bunnyPathsChanged = !setEquals(
      widget.bunnyPlaybackPaths,
      oldWidget.bunnyPlaybackPaths,
    );
    final bunnyRoutingChanged =
        widget.bunnyPlaybackSelector != oldWidget.bunnyPlaybackSelector ||
        bunnyPathsChanged;
    final routingChanged =
        bunnyRoutingChanged ||
        widget.preferB2Original != oldWidget.preferB2Original;
    if (widget.videos == oldWidget.videos && !routingChanged) {
      if (widget.preloadWrapToStart != oldWidget.preloadWrapToStart &&
          widget.videos.isNotEmpty) {
        unawaited(_updatePlayerWindow(_currentIndex));
      }
      return;
    }

    // How many leading items are unchanged — same id AND same resolved
    // playback source. A changed resolved URL for an existing index (e.g. the
    // caller swapped the playback source for the same id) ends the common
    // prefix there, so its stale controller is rebuilt below.
    final commonPrefix = routingChanged
        ? 0
        : _commonPrefixLength(oldWidget, widget);

    // The active video and everything before it are unchanged when the common
    // prefix extends past the current index. Keep those controllers and only
    // rebuild the changed tail (indices >= commonPrefix), so the active video
    // does not restart. This covers append-only pagination and a tail
    // replacement (fresh feed spliced in after the current video). Disposing
    // the changed tail first lets _onIndexChanged re-init any stale controller
    // that falls inside the live window; out-of-window ones it disposes itself.
    if (commonPrefix > _currentIndex) {
      if (commonPrefix < oldWidget.videos.length) {
        // The old cycle still holds the previous list until the new window
        // finishes preparing. Cancelling only its current download would
        // let it advance into the removed tail.
        _prefetcher.cancelCycle();
      }
      _clearChangedTailPlaybackState(oldWidget, widget, commonPrefix);
      _controllers.keys
          .where((index) => index >= commonPrefix)
          .toList()
          .forEach(_disposeAt);
      unawaited(_onIndexChanged(_currentIndex));
      if (widget.videos.length != oldWidget.videos.length) {
        _scheduleNearEndCheckIfNeeded();
      }
      return;
    }

    // The change reaches the current video (or before it) — e.g. a tab switch
    // forYou → following or a full feed replacement. Tear down all live
    // controllers, reset to the caller's intended starting index, and jump the
    // PageController so the next frame opens on the right item instead of
    // whatever stale page the previous feed was on.
    _log(
      'Non-append-only video list change — tearing down all controllers '
      '(old=${oldWidget.videos.length} new=${widget.videos.length})',
    );

    _terminalErrorTypesByVideoId.clear();
    _terminalPlaybackErrorsByVideoId.clear();
    _endPlaybackSession(FeedPlaybackSessionEnd.replaced);
    final sameVideos = identical(widget.videos, oldWidget.videos);
    _teardownAllControllers(
      keepViewerHeaders: sameVideos && bunnyRoutingChanged,
    );

    _suppressSameVideoActivationOnJump = false;
    if (_interstitialVisible) {
      _interstitialVisible = false;
      _isActive = _ownerWantsPlayback;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onInterstitialChanged?.call(false);
      });
    }
    _currentIndex = _clampIndex(
      sameVideos && bunnyRoutingChanged ? _currentIndex : widget.initialIndex,
    );
    _lastAppliedGate = null;
    _awaitingExplicitResume = !widget.isHostForeground;
    _pagePosition.value = _currentIndex.toDouble();
    _beginFirstFrameMeasurement(_currentIndex);

    _rebuild();

    // The PageController is shared across rebuilds, so its current page
    // does not reset on its own. Jump after the rebuild schedules a
    // frame, once the PageView has re-attached against the new item
    // count. If the controller has no clients (e.g. videos became empty)
    // skip the jump — the next mount will pick up _currentIndex via
    // PageController.initialPage on a fresh attach.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.videos.isEmpty) return;
      if (!_pageController.hasClients) return;
      final target = _pageForVideo(_currentIndex);
      if (_pageController.page?.round() == target) return;
      _pageController.jumpToPage(target);
    });

    unawaited(_onIndexChanged(_currentIndex));
    if (widget.videos.length != oldWidget.videos.length) {
      _scheduleNearEndCheckIfNeeded();
    }
  }

  /// Requests the next page after frame commit when the opening or updated
  /// list leaves at most [InfiniteVideoFeed.nearEndThreshold] videos ahead.
  void _scheduleNearEndCheckIfNeeded() {
    if (widget.onNearEnd == null || widget.videos.isEmpty) return;
    final distanceFromEnd = widget.videos.length - _currentIndex - 1;
    if (distanceFromEnd > widget.nearEndThreshold) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.videos.isEmpty) return;
      final remaining = widget.videos.length - _currentIndex - 1;
      if (remaining <= widget.nearEndThreshold) {
        widget.onNearEnd?.call();
      }
    });
  }

  String? _resolvedSourceFor(
    VideoEvent video,
    String? Function(VideoEvent video)? resolver,
  ) => resolver?.call(video) ?? video.videoUrl;

  /// Number of leading items shared by [oldWidget] and [widget] — equal id and
  /// equal resolved playback source at each index.
  int _commonPrefixLength(
    InfiniteVideoFeed oldWidget,
    InfiniteVideoFeed newWidget,
  ) {
    final maxLength = oldWidget.videos.length < newWidget.videos.length
        ? oldWidget.videos.length
        : newWidget.videos.length;
    var i = 0;
    while (i < maxLength) {
      final oldVideo = oldWidget.videos[i];
      final newVideo = newWidget.videos[i];
      if (oldVideo.id != newVideo.id ||
          _resolvedSourceFor(oldVideo, oldWidget.urlResolver) !=
              _resolvedSourceFor(newVideo, newWidget.urlResolver)) {
        break;
      }
      i++;
    }
    return i;
  }

  /// Clears playback failure state for the changed tail (index >=
  /// [startIndex]), so fresh videos do not inherit stale index-scoped errors
  /// or terminal errors from videos that used to occupy those slots.
  void _clearChangedTailPlaybackState(
    InfiniteVideoFeed oldWidget,
    InfiniteVideoFeed newWidget,
    int startIndex,
  ) {
    for (var i = startIndex; i < oldWidget.videos.length; i++) {
      _terminalErrorTypesByVideoId.remove(oldWidget.videos[i].id);
      _terminalPlaybackErrorsByVideoId.remove(oldWidget.videos[i].id);
    }
    for (var i = startIndex; i < newWidget.videos.length; i++) {
      _terminalErrorTypesByVideoId.remove(newWidget.videos[i].id);
      _terminalPlaybackErrorsByVideoId.remove(newWidget.videos[i].id);
    }
    for (var i = startIndex; i < oldWidget.videos.length; i++) {
      _errors.remove(i);
      _loadingSourceFailures.remove(i);
      _errorTypes.remove(i);
      _cancelAutoRetry(i);
    }
  }

  @override
  void dispose() {
    unawaited(_hostForegroundSubscription?.cancel());
    _hostForegroundSubscription = null;
    _endPlaybackSession(FeedPlaybackSessionEnd.closed);
    _cancelPreloadGraceTimers();
    _cancelRapidSwipeSettleTimers();
    _completeAllPrefetchPromotions();
    _telemetryLoads.clear();
    for (final subscription in _networkSubscriptions.values) {
      unawaited(subscription.cancel());
    }
    _networkSubscriptions.clear();
    _prefetcher.dispose();
    _watchdog.disposeAll();
    _staleDetector.disposeAll();
    _subscriptions.disposeAll();
    // coverage:ignore-start
    // Pending timer cancellation is covered through deactivation/disposal
    // behavior; optimized coverage does not hit this defensive dispose loop.
    for (final timer in _autoRetryTimers.values) {
      timer.cancel();
    }
    // coverage:ignore-end
    _autoRetryTimers.clear();
    _autoRetryAttempts.clear();
    _sources.clear();
    _pagePosition.dispose();
    _pageController.dispose();
    for (final revision in _pageRevisions.values) {
      revision.dispose();
    }
    _pageRevisions.clear();
    for (final controller in _controllers.values) {
      unawaited(controller.dispose());
    }
    _controllers.clear();
    _drainRecycledPool();
    _sourceReadyIndices.clear();
    _streamingNetworkIndices.clear();
    _controllerInitGenerations.clear();
    _selectedBunnyPaths.clear();
    super.dispose();
  }

  // ─── Logging / setState wrapper ─────────────────────────────────────────

  void _log(String message) =>
      Log.debug(message, name: _logName, category: LogCategory.video);

  /// Rebuilds every page. Reserved for changes that touch the whole feed —
  /// the video list, the active flag, release on backgrounding.
  void _rebuild() {
    if (mounted) setState(() {});
  }

  /// Rebuilds one page. See [_pageRevisions].
  void _rebuildPage(int index) {
    if (!mounted) return;
    _pageRevision(index).value++;
  }

  ValueNotifier<int> _pageRevision(int index) =>
      _pageRevisions.putIfAbsent(index, () => ValueNotifier<int>(0));

  /// Keeps native foreground repainting limited to the visible current page,
  /// including while a sheet or composer pauses playback over it.
  void _updateSurfaceActivity(int index) {
    final controller = _controllers[index];
    if (controller == null || !controller.isInitialized) return;
    unawaited(
      controller.setSurfaceActive(
        active: widget.isSurfaceVisible && index == _currentIndex,
      ),
    );
  }

  void _setPlaybackActive(bool isActive) {
    if (_isActive == isActive) {
      // A card already pauses playback, but an owner hiding the feed still
      // needs to release its players, including a simultaneous codec drain.
      if (!isActive) _releasePlayersForInactiveOwner();
      return;
    }
    _isActive = isActive;
    _rebuildPage(_currentIndex);
    if (_isActive) {
      final currentController = _controllers[_currentIndex];
      // A player that kept its painted frame while the feed was hidden has no
      // first frame left to wait for, so timing it would publish a ~0 ms
      // sample for a video the viewer never waited on. Likewise, an already
      // failed slot that will not re-initialize on reactivation is not
      // starting a new playback attempt, so timing it would emit a bogus
      // abandoned sample when the viewer leaves the error tile.
      final alreadyPainted =
          currentController != null &&
          currentController.state.isFirstFrameRendered;
      final alreadyFailed =
          _errors.contains(_currentIndex) &&
          !_needsReinitOnActivate &&
          !(widget.releaseNeighboursWhenInactive &&
              currentController == null &&
              !_hasTerminalError(_currentIndex));
      if (alreadyPainted || alreadyFailed) {
        _activeFirstFrameTimer = null;
      } else {
        _beginFirstFrameMeasurement(_currentIndex);
      }
      if (_needsReinitOnActivate) {
        // A full drain dropped the current player while inactive. Re-build the
        // live window from scratch instead of resuming a disposed controller.
        _needsReinitOnActivate = false;
        unawaited(_onIndexChanged(_currentIndex));
        return;
      }
      if (!alreadyPainted &&
          currentController != null &&
          currentController.isInitialized) {
        unawaited(_recordFirstFrame(_currentIndex, currentController));
      }
      _resumeCurrentPlaybackIfReady();
      if (widget.releaseNeighboursWhenInactive) {
        // Re-expand the live window and resume disk prefetch now that the
        // feed is visible again.
        unawaited(_onIndexChanged(_currentIndex));
      }
    } else {
      _endPlaybackSession(FeedPlaybackSessionEnd.hidden);
      _cancelPreloadGraceTimers();
      _pauseActiveController(
        requireExplicitResume: !widget.isHostForeground,
      );
      _cancelAutoRetry(_currentIndex);
      _releasePlayersForInactiveOwner();
    }
  }

  void _releasePlayersForInactiveOwner() {
    // An in-feed card is not a backgrounded feed. Keep its next video warm.
    if (_ownerWantsPlayback) return;
    if (widget.releaseCurrentWhenInactive) {
      _fullyReleaseWhileInactive();
    } else if (widget.releaseNeighboursWhenInactive) {
      _releaseNeighboursAndPrefetch();
    } else {
      // The live window can stay warm without holding a spare player.
      _drainRecycledPool();
    }
  }

  /// Applies the release policy when a flag changes while the feed stays
  /// inactive (its [InfiniteVideoFeed.isActive] did not flip this update).
  void _reconcileInactiveReleasePolicy(InfiniteVideoFeed oldWidget) {
    // A codec-heavy surface just opened over a backgrounded feed: drop the
    // current player too. Takes precedence over the neighbour policy.
    if (widget.releaseCurrentWhenInactive) {
      if (!oldWidget.releaseCurrentWhenInactive) {
        _fullyReleaseWhileInactive();
      }
      return;
    }
    // The surface closed again while the feed is still inactive. The pool was
    // already drained; there is nothing to re-acquire until reactivation, which
    // re-inits via [_needsReinitOnActivate].
    if (oldWidget.releaseCurrentWhenInactive) return;

    if (widget.releaseNeighboursWhenInactive ==
        oldWidget.releaseNeighboursWhenInactive) {
      return;
    }
    if (widget.releaseNeighboursWhenInactive) {
      _releaseNeighboursAndPrefetch();
    } else {
      unawaited(_onIndexChanged(_currentIndex));
    }
  }

  /// Tears down every live controller (current + neighbours) and cancels disk
  /// prefetch while the feed is inactive, flagging a re-init so the current
  /// video reloads when the feed becomes active again.
  ///
  /// Driven by [InfiniteVideoFeed.releaseCurrentWhenInactive] when a
  /// codec-heavy surface (camera, video editor, exporter) needs the hardware
  /// decoders this backgrounded feed is holding.
  void _fullyReleaseWhileInactive() {
    if (_controllers.isEmpty && _needsReinitOnActivate) return;
    _log('Releasing all players while inactive (codec-heavy surface open)');
    _teardownAllControllers();
    _needsReinitOnActivate = true;
    _rebuild();
  }

  /// Disposes the neighbour controllers and cancels the in-flight disk
  /// prefetch, keeping only the current controller alive. Called when the
  /// feed becomes inactive while
  /// [InfiniteVideoFeed.releaseNeighboursWhenInactive] is set, so a feed that
  /// stays mounted in the background stops holding off-screen players and
  /// downloading upcoming videos.
  void _releaseNeighboursAndPrefetch() {
    _resetSwipeCadence();
    _prefetcher.cancelCycle();
    _cancelRapidSwipeSettleTimers();
    _completeAllPrefetchPromotions();
    _drainRecycledPool();
    // Bump the window generation so any in-flight neighbour init aborts
    // instead of re-adding a controller we are about to drop.
    _playerWindowGeneration++;
    _controllers.keys
        .where((index) => index != _currentIndex)
        .toList()
        .forEach(_disposeAt);
    _rebuild();
  }

  void _pauseCurrentPlayback() {
    _pauseActiveController(requireExplicitResume: true);
  }

  void _pauseActiveController({required bool requireExplicitResume}) {
    if (requireExplicitResume) _awaitingExplicitResume = true;
    _subscriptions.resetLoopDetection(_currentIndex);
    _watchdog.stop(_currentIndex);
    _staleDetector.stop();
    final controller = _controllers[_currentIndex];
    if (controller != null && controller.isInitialized) {
      unawaited(controller.pause());
    }
  }

  void _resumeCurrentPlaybackIfReady({bool explicitPlay = false}) {
    final controller = _controllers[_currentIndex];
    if (controller == null || !controller.isInitialized) return;
    if (!_sourceReadyIndices.contains(_currentIndex)) {
      // Preserve a viewer's Play while the source is still opening. The
      // initializer rechecks the gate and foreground before starting.
      if (explicitPlay &&
          widget.isHostForeground &&
          _canAutoPlayGateAllows(_currentIndex)) {
        _awaitingExplicitResume = false;
      }
      _watchOpeningSource(_currentIndex, controller);
      return;
    }
    unawaited(
      _activateCurrentController(
        controller,
        _currentIndex,
        explicitPlay: explicitPlay,
      ),
    );
  }

  /// Watches a source the viewer is waiting for. Playback starts once it is
  /// ready, so a load that hangs would otherwise never reach a retry.
  void _watchOpeningSource(int index, DivineVideoPlayerController controller) {
    if (!_errors.contains(index) && _canAutoPlayAt(index)) {
      _watchdog.start(index, controller);
    }
  }

  /// Whether [InfiniteVideoFeed.canAutoPlay] allows the video at [index]
  /// to play, ignoring the host explicit-Play requirement.
  bool _canAutoPlayGateAllows(int index) {
    final gate = widget.canAutoPlay;
    if (gate == null) return true;
    if (index < 0 || index >= widget.videos.length) return true;
    return gate(widget.videos[index]);
  }

  /// Whether the feed may start the video at [index] on its own: the
  /// [InfiniteVideoFeed.canAutoPlay] gate allows it, and a player that waits
  /// for an explicit Play has had one since the feed last paused it.
  bool _canAutoPlayAt(int index) =>
      _viewerAllowsPlayback(_controllers[index]) &&
      _canAutoPlayGateAllows(index);

  bool _viewerAllowsPlayback(DivineVideoPlayerController? controller) =>
      controller == null ||
      !controller.requiresExplicitPlayback ||
      (widget.isHostForeground && !_awaitingExplicitResume);

  /// Starts or stops the current video when its autoplay gate has flipped
  /// since the last decision this widget applied.
  ///
  /// Compares against [_lastAppliedGate] rather than re-evaluating the gate
  /// against `oldWidget`: both widgets share the caller's live-reading
  /// predicate, so that comparison always collapses and cannot see an
  /// external change (#6899).
  ///
  /// Deliberately acts only on a transition. The caller may pause the active
  /// controller directly — outside an explicit-Play host a tap-to-pause never
  /// reaches this widget — so reconciling against actual playback state on
  /// every rebuild would resume a video the viewer deliberately paused.
  ///
  /// Only the [InfiniteVideoFeed.canAutoPlay] gate counts: an explicit-Play
  /// host holding its player is no transition, and a warning that arrives
  /// after the viewer pressed Play must still pause.
  void _syncCurrentAutoPlayGate() {
    if (!_isActive) return;
    final wasAllowed = _lastAppliedGate;
    final isAllowed = _canAutoPlayGateAllows(_currentIndex);
    _lastAppliedGate = isAllowed;
    if (wasAllowed == null || wasAllowed == isAllowed) return;
    _firstFrameTimerFor(_currentIndex)?.markAutoPlay(
      allowed: isAllowed && _canAutoPlayAt(_currentIndex),
    );
    if (isAllowed) {
      _resumeCurrentPlaybackIfReady();
    } else {
      _activeFirstFrameTimer?.finish(outcome: FeedPlaybackOutcome.cancelled);
      _cancelPreloadGraceTimers();
      _pauseActiveController(requireExplicitResume: false);
    }
  }

  Future<void> _activateCurrentController(
    DivineVideoPlayerController controller,
    int index, {
    bool applyVolume = true,
    bool explicitPlay = false,
  }) async {
    // The captured [controller] can be disposed mid-await by a window update,
    // failover, or re-init — each removes it from [_controllers] before
    // disposing. Re-checking identity (not just _isActive/_currentIndex, which
    // miss a same-index controller swap) avoids calling setVolume()/play() on a
    // disposed controller, which throws StateError from _ensureInitialized().
    // Unlike ownsInit()/ownsRetry(), `mounted` is intentionally omitted:
    // dispose() clears [_controllers] before super.dispose(), so the identity
    // check already fails after unmount.
    // A round trip through the pool can return the same controller to
    // the same index while a previous activation is awaiting volume.
    final generation = _controllerInitGenerations[index];
    bool stillOwnsController() =>
        _controllerInitGenerations[index] == generation &&
        _isActive &&
        index == _currentIndex &&
        identical(_controllers[index], controller);

    if (!stillOwnsController() || !controller.isInitialized) return;
    final gateAllowed = _canAutoPlayGateAllows(index);
    if (index == _currentIndex) _lastAppliedGate = gateAllowed;
    if (explicitPlay &&
        gateAllowed &&
        widget.isHostForeground &&
        controller.requiresExplicitPlayback) {
      _awaitingExplicitResume = false;
    }
    final epoch = DivineVideoPlayerController.hostPlaybackEpoch;
    final allowed = gateAllowed && _viewerAllowsPlayback(controller);
    _firstFrameTimerFor(index)?.markAutoPlay(allowed: allowed);
    if (applyVolume) {
      await controller.setVolume(_volume);
      if (!stillOwnsController() ||
          !_viewerAllowsPlayback(controller) ||
          (controller.requiresExplicitPlayback &&
              epoch != DivineVideoPlayerController.hostPlaybackEpoch)) {
        return;
      }
    }
    if (!allowed) return;
    _firstFrameTimerFor(index)?.markPlaybackRequested();
    await controller.play();
    if (!stillOwnsController() ||
        !_viewerAllowsPlayback(controller) ||
        (controller.requiresExplicitPlayback &&
            epoch != DivineVideoPlayerController.hostPlaybackEpoch)) {
      return;
    }
    // Playback resumed cleanly — clear any auto-retry budget spent on this
    // slot so a later, unrelated stall starts from a fresh backoff.
    _autoRetryAttempts.remove(index);
    _watchdog.start(index, controller);
    _staleDetector.start(index, controller);
  }

  final _selectedBunnyPaths = <int, Set<String>>{};

  bool _hasViewerHeaders(int? index) =>
      _httpHeadersByIndex[index]?.isNotEmpty ?? false;

  bool _canSelectBunny(VideoEvent video) =>
      !widget.preferB2Original &&
      bunnyProgressivePath(video.videoUrl) != null &&
      unsignedCanonicalMediaPath(_resolveUrl(video)) != null;

  List<String> _playbackSources(VideoEvent video, {int? index}) =>
      resolvePlaybackSources(
        video,
        urlResolver: widget.urlResolver,
        // The B2 canary serves public originals only. Signed retries need
        // Blossom's canonical authorization path, including for the raw blob.
        preferB2Original: widget.preferB2Original && !_hasViewerHeaders(index),
        bunnyPlaybackPaths: _hasViewerHeaders(index)
            ? const {}
            : {...widget.bunnyPlaybackPaths, ...?_selectedBunnyPaths[index]},
        derivativeFailureCache: _derivativeFailures,
      );

  bool _bypassesDiskCache(List<String> sources) =>
      sources.any(isBunnyPlaybackSource) ||
      (sources.isNotEmpty && isB2OriginalPlaybackSource(sources.first));

  bool _canaryStopsFallback(
    int index,
    String? source,
    NativePlayerErrorCode? code,
    String? message,
  ) {
    if (source != null && isBunnyPlaybackSource(source)) {
      return !canFailOverBunny(errorCode: code, errorMessage: message);
    }
    final isB2Source = isB2OriginalPlaybackSource(source ?? '');
    if (isB2Source && !canFailOverB2Original(code)) return true;
    final sources = _playbackSources(widget.videos[index], index: index);
    final hasBunnySource = sources.any(isBunnyPlaybackSource);
    return (hasBunnySource ||
            isB2Source ||
            sources.any(isB2OriginalPlaybackSource)) &&
        blocksCanaryFallback(
          errorCode: code,
          errorMessage: message,
          denyNotFound: hasBunnySource,
        );
  }

  // coverage:ignore-start
  // Simple resolver wrapper; behavior is covered via callers, but optimized
  // coverage reports the declaration line itself as uncovered.
  String? _resolveUrl(VideoEvent video) =>
      widget.urlResolver?.call(video) ?? video.videoUrl;
  // coverage:ignore-end

  // ─── Index change → window + prefetch ───────────────────────────────────

  Future<void> _onIndexChanged(int index) async {
    if (widget.videos.isEmpty) return;
    final generation = await _updatePlayerWindow(index);
    // A second jump can retire a ready window before this await resumes.
    if (!mounted || generation != _playerWindowGeneration) return;
    unawaited(_runPrefetch(index));
  }

  Map<String, String> _sourceHeaders(int index, String source) {
    if (isBunnyPlaybackSource(source)) {
      _telemetryLoads.remove(index);
      _firstFrameTimerFor(index)?.attachLoad(null);
      return const {};
    }
    final supportsTelemetry =
        _controllers[index]?.supportsPlaybackTelemetry ?? false;
    final nativeNetwork =
        supportsTelemetry &&
        !kIsWeb &&
        {
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
          TargetPlatform.windows,
        }.contains(defaultTargetPlatform) &&
        !(Uri.tryParse(source)?.path.toLowerCase().endsWith('.m3u8') ?? false);
    final load = FeedPlaybackTelemetry.startLoad(
      networkSupported: nativeNetwork,
    );
    if (load == null) {
      _telemetryLoads.remove(index);
    } else {
      _telemetryLoads[index] = load;
    }
    _firstFrameTimerFor(index)?.attachLoad(load);
    final bypassesCache = _playbackSources(widget.videos[index], index: index)
        .any(
          isBunnyPlaybackSource,
        );
    return {
      ...?_httpHeadersByIndex[index],
      // Bypass the native client cache for the pilot's canonical requests.
      if (bypassesCache) 'Cache-Control': 'no-store',
      if (load != null && supportsTelemetry) 'X-Playback-Load-Id': load.id,
    };
  }

  /// Ends the active video's playback session, which publishes its sample.
  void _endPlaybackSession(FeedPlaybackSessionEnd reason) {
    final timer = _activeFirstFrameTimer;
    if (timer == null) {
      if (reason != FeedPlaybackSessionEnd.swipe) _reportPrefetch();
      return;
    }
    _activeFirstFrameTimer = null;
    final session = timer.end(
      reason,
      loadedFromCache: _loadedFromCache.contains(timer.index),
    );
    _prefetcher.recordActivation(
      timer.videoId,
      skipped:
          reason == FeedPlaybackSessionEnd.swipe &&
          session?.outcome == FeedPlaybackSessionOutcome.abandoned,
    );
    if (reason != FeedPlaybackSessionEnd.swipe) _reportPrefetch();
    if (reason == FeedPlaybackSessionEnd.swipe && session?.watched != null) {
      widget.onPlaybackSwipe?.call(
        timer.videoId,
        timer.index,
        session!.watched!,
      );
    }
  }

  void _reportPrefetch() {
    final summary = _prefetcher.takeSummary();
    if (summary.totalBytes > 0) widget.onPrefetchSummary?.call(summary);
  }

  void _beginFirstFrameMeasurement(int index) {
    _endPlaybackSession(FeedPlaybackSessionEnd.swipe);
    if (index < 0 || index >= widget.videos.length || !_isActive) return;
    _activeFirstFrameTimer =
        FeedFirstFrameMetrics.start(
            videoId: widget.videos[index].id,
            index: index,
          )
          ..attachLoad(_telemetryLoads[index])
          ..markAutoPlay(allowed: _canAutoPlayAt(index));
  }

  FeedFirstFrameTimer? _firstFrameTimerFor(int index) {
    final timer = _activeFirstFrameTimer;
    return timer?.index == index ? timer : null;
  }

  Future<void> _recordFirstFrame(
    int index,
    DivineVideoPlayerController controller,
  ) async {
    final timer = _activeFirstFrameTimer;
    if (timer == null || timer.index != index) return;
    final rendered = await controller.firstFrameRendered;
    // The feed can go inactive while the native player is still decoding. A
    // frame that lands afterwards did not cost the viewer this wait, so drop
    // the sample rather than reporting the hidden span as activation latency.
    if (!rendered ||
        !mounted ||
        !_isActive ||
        index != _currentIndex ||
        !identical(_controllers[index], controller) ||
        !identical(_activeFirstFrameTimer, timer)) {
      return;
    }
    timer
      ..complete(loadedFromCache: _loadedFromCache.contains(index))
      ..observePlayback(controller, reportsStalls: _reportsStalls);
  }

  /// Whether the feed counts stalls on this platform. On iOS and macOS the
  /// player also reports buffering for a streamed clip whose picture fell
  /// behind a running clock, which AVPlayer itself does not wait for.
  static bool get _reportsStalls =>
      !kIsWeb &&
      {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  bool get _canRecycleControllers =>
      _isActive &&
      _ownerWantsPlayback &&
      !kIsWeb &&
      {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  void _drainRecycledPool() {
    for (final controller in _recycledControllers.keys) {
      unawaited(controller.dispose());
    }
    _recycledControllers.clear();
  }

  void _cancelRapidSwipeSettleTimers() {
    for (final entry in _rapidSwipeSettleTimers.entries) {
      entry.key.cancel();
      if (!entry.value.isCompleted) entry.value.complete();
    }
    _rapidSwipeSettleTimers.clear();
    _previousLoadExpiry?.cancel();
    _previousLoadExpiry = null;
  }

  void _completeAllPrefetchPromotions() {
    for (final completer in _prefetchCoalescePromotions.values) {
      if (!completer.isCompleted) completer.complete();
    }
    _prefetchCoalescePromotions.clear();
  }

  void _promotePrefetchWait(int index) {
    final completer = _prefetchCoalescePromotions.remove(index);
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  // Only wait a full grace period for a substantial transfer at a
  // steady viewing pace. At faster cadences leave time for the player to
  // open and decode the next clip. Swiping onto it always ends the wait.
  Duration get _prefetchWaitBudget {
    final grace = widget.preloadGracePeriod;
    if (_prefetcher.activeDownloadedBytes <
        _prefetchCoalesceProgressThresholdBytes) {
      return grace < _prefetchCoalesceShortTimeout
          ? grace
          : _prefetchCoalesceShortTimeout;
    }
    const fastBudget = Duration(seconds: 1);
    if ((_recentDwell ?? grace) < grace && fastBudget < grace) {
      return fastBudget;
    }
    return grace;
  }

  void _resetSwipeCadence() {
    _lastPageChangeAt = null;
    _recentDwell = null;
    _rapidSwipe = false;
    _lastAbandonedNetworkIndex = null;
  }

  Future<void> _waitForRapidSwipeSettle() async {
    if (!mounted || !_isActive) return;
    final settled = Completer<void>();
    final timer = Timer(_rapidSwipeSettleDelay, () {
      if (!settled.isCompleted) settled.complete();
    });
    _rapidSwipeSettleTimers[timer] = settled;
    try {
      await settled.future;
    } finally {
      _rapidSwipeSettleTimers.remove(timer);
      timer.cancel();
    }
  }

  /// Returns the window allowed to prefetch, or null to skip disk work.
  Future<int?> _updatePlayerWindow(int index) async {
    final generation = ++_playerWindowGeneration;

    // Full drain: a codec-heavy surface is open over this inactive feed, so it
    // must hold no native players at all. An index change, a first mount, or a
    // video-list update while drained must not re-allocate a decoder the
    // camera/editor needs. Flag a re-init so the window rebuilds from the
    // current list once the feed becomes active again.
    if (widget.releaseCurrentWhenInactive && !_ownerWantsPlayback) {
      _drainRecycledPool();
      _controllers.keys.toList().forEach(_disposeAt);
      _needsReinitOnActivate = true;
      return null;
    }
    _needsReinitOnActivate = false;

    final lastIndex = widget.videos.length - 1;
    // Neighbour players are kept alive while the feed is active. When the feed
    // is hidden and configured to release them
    // ([InfiniteVideoFeed.releaseNeighboursWhenInactive]), the window collapses
    // to the current video so a background feed holds only one native player;
    // the neighbours re-initialize when it becomes active again.
    final keepNeighbours =
        !widget.releaseNeighboursWhenInactive || _ownerWantsPlayback;
    final start = widget.keepPreviousAlive && keepNeighbours
        ? (index - 1).clamp(0, lastIndex)
        : index;
    final end = widget.keepNextAlive && keepNeighbours
        ? (index + 1).clamp(0, lastIndex)
        : index;
    final wrapTarget =
        widget.preloadWrapToStart &&
            widget.keepNextAlive &&
            keepNeighbours &&
            index == lastIndex &&
            lastIndex > 0
        ? 0
        : null;

    // Evict controllers outside the live window, recycling a warm native
    // player into the bounded pool during active scrolling so the incoming
    // slot skips player/texture creation and decoder cold start.
    final canRecycle = _canRecycleControllers && keepNeighbours;
    _controllers.keys
        .where((i) => (i < start || i > end) && i != wrapTarget)
        .toList()
        .forEach((i) => _releaseOrRecycleAt(i, allowRecycle: canRecycle));

    // Initialize the current index first for instant playback.
    Future<bool>? activeInit;
    if (!_controllers.containsKey(index) && !_restoreTerminalErrorAt(index)) {
      activeInit = _initController(index);
    }

    // A local next clip needs no link bandwidth. Give it time to decode
    // even when the active stream is slow or the viewer is swiping rapidly.
    // A selector or viewer headers may require a different network source.
    final nextTarget = index + 1 <= lastIndex ? index + 1 : wrapTarget;
    if (widget.keepNextAlive &&
        keepNeighbours &&
        nextTarget != null &&
        !_controllers.containsKey(nextTarget) &&
        !_hasTerminalError(nextTarget) &&
        !_hasViewerHeaders(nextTarget) &&
        !(widget.bunnyPlaybackSelector != null &&
            _canSelectBunny(widget.videos[nextTarget])) &&
        widget.cache.getCachedFileSync(widget.videos[nextTarget].id) != null &&
        !_bypassesDiskCache(
          _playbackSources(widget.videos[nextTarget], index: nextTarget),
        )) {
      unawaited(_initController(nextTarget).then((_) {}));
    }

    if (activeInit != null) await activeInit;
    if (_playerWindowGeneration != generation || !mounted) return null;

    // If the active controller already existed (preloaded neighbour) but its
    // `setSource` is still awaiting network readiness, give it exclusive link
    // priority until its first frame lands (or the grace period expires)
    // before starting any off-screen neighbour loads. Once `setSource` is
    // ready, `nextTarget` can start preparing right away so it is warm before
    // the next swipe, while `prev` and `DiskPrefetcher` still wait for the
    // active first frame.
    final currentController = _controllers[index];
    if (currentController != null &&
        !_sourceReadyIndices.contains(index) &&
        !currentController.state.isFirstFrameRendered) {
      await _waitForFirstFrameOrGracePeriod(currentController);
      if (_playerWindowGeneration != generation || !mounted) return null;
    }

    // During rapid swipe bursts, wait briefly for the viewer to settle before
    // spending network bandwidth and decoder work on off-screen neighbours or
    // disk prefetch. Bypassed when preloadGracePeriod is zero (tests).
    if (_rapidSwipe && widget.preloadGracePeriod > Duration.zero) {
      await _waitForRapidSwipeSettle();
      if (_playerWindowGeneration != generation || !mounted) return null;
    }

    if (widget.keepNextAlive &&
        keepNeighbours &&
        nextTarget != null &&
        !_controllers.containsKey(nextTarget) &&
        !_restoreTerminalErrorAt(nextTarget)) {
      unawaited(_initController(nextTarget).then((_) {}));
    }

    // Wait for the active video's first frame (or the grace period) before
    // preparing the previous video or launching background disk prefetch.
    if (currentController != null &&
        !currentController.state.isFirstFrameRendered) {
      await _waitForFirstFrameOrGracePeriod(currentController);
      if (_playerWindowGeneration != generation || !mounted) return null;
    }

    if (widget.keepPreviousAlive &&
        keepNeighbours &&
        index - 1 >= 0 &&
        index - 1 != _lastAbandonedNetworkIndex &&
        !_controllers.containsKey(index - 1) &&
        !_restoreTerminalErrorAt(index - 1)) {
      unawaited(_initController(index - 1).then((_) {}));
    }

    // After a burst that abandoned network playback, keep the link for
    // the current and next players until a normal swipe resumes prefetch.
    if (_rapidSwipe && _lastAbandonedNetworkIndex != null) {
      return null;
    }

    // The controller owns its first-frame future across pagination. Bound
    // the entire wait, including source setup, so processing retries cannot
    // hold up disk prefetch. A cached neighbour needs no bandwidth priority.
    if (widget.prefetchCount > 0 && nextTarget != null) {
      final nextController = _controllers[nextTarget];
      if (nextController != null &&
          !_loadedFromCache.contains(nextTarget) &&
          !nextController.state.isFirstFrameRendered) {
        await _waitForFirstFrameOrGracePeriod(nextController);
      }
    }

    return generation;
  }

  void _cancelPreloadGraceTimers() {
    for (final entry in _preloadGraceTimers.entries) {
      entry.key.cancel();
      if (!entry.value.isCompleted) entry.value.complete();
    }
    _preloadGraceTimers.clear();
  }

  Future<void> _waitForFirstFrameOrGracePeriod(
    DivineVideoPlayerController controller,
  ) async {
    if (!mounted || !_isActive) return;
    final gracePeriodElapsed = Completer<void>();
    final graceTimer = Timer(widget.preloadGracePeriod, () {
      if (!gracePeriodElapsed.isCompleted) {
        gracePeriodElapsed.complete();
      }
    });

    _preloadGraceTimers[graceTimer] = gracePeriodElapsed;
    try {
      await Future.any([
        controller.firstFrameRendered,
        gracePeriodElapsed.future,
      ]);
    } finally {
      _preloadGraceTimers.remove(graceTimer);
      graceTimer.cancel();
    }
  }

  Future<void> _runPrefetch(int index) async {
    // Pause disk prefetch while a hidden feed is releasing players (neighbours
    // only, or a full drain under a codec-heavy surface) so it stops
    // downloading upcoming videos. It resumes from the current index on
    // reactivation.
    if (!_ownerWantsPlayback &&
        (widget.releaseNeighboursWhenInactive ||
            widget.releaseCurrentWhenInactive)) {
      return;
    }
    if (widget.prefetchCount <= 0) return;

    // coverage:ignore-start
    // Exercised indirectly by widget tests and DiskPrefetcher tests, but the
    // optimized coverage run misses these nested local-helper lines.
    final lastIndex = widget.videos.length - 1;
    final prefetchStart = widget.keepNextAlive ? index + 2 : index + 1;
    final prefetchEnd = (index + widget.prefetchCount).clamp(0, lastIndex);

    bool isHlsManifest(String url) {
      try {
        final uri = Uri.parse(url);
        final lastSegment = uri.pathSegments.isEmpty
            ? ''
            : uri.pathSegments.last;
        return lastSegment.endsWith('.m3u8');
      } on FormatException {
        return false;
      }
    }

    await _prefetcher.run(
      startIndex: prefetchStart,
      endIndex: prefetchEnd,
      videos: widget.videos,
      excludeIndices: _streamingNetworkIndices,
      resolveUrls: (video) {
        // Keep speculative downloads away from server-selected media.
        if (widget.bunnyPlaybackSelector != null && _canSelectBunny(video)) {
          return const [];
        }
        final sources = _playbackSources(video);
        // Event-key disk bytes can mask the Bunny attempt or its policy denial.
        if (sources.any(isBunnyPlaybackSource)) return const [];
        final prefetchUrl = widget.prefetchUrlResolver?.call(video);
        return orderedUniqueSources([prefetchUrl, ...sources])
            // Keep B2's normal rendition prefetch before a B2 original.
            .takeWhile((url) => !isB2OriginalPlaybackSource(url))
            // HLS needs streaming the manifest and its segments.
            .where((url) => !isHlsManifest(url))
            .toList();
      },
    );
    // coverage:ignore-end
  }

  void _teardownAllControllers({bool keepViewerHeaders = false}) {
    _resetSwipeCadence();
    _cancelPreloadGraceTimers();
    _cancelRapidSwipeSettleTimers();
    _completeAllPrefetchPromotions();
    _prefetcher.cancelCycle();
    _playerWindowGeneration++;

    _watchdog.disposeAll();
    _staleDetector.disposeAll();
    _subscriptions.disposeAll();
    _sources.clear();

    // coverage:ignore-start
    // Same defensive cancellation as dispose(), but for full feed replacement.
    for (final timer in _autoRetryTimers.values) {
      timer.cancel();
    }
    // coverage:ignore-end
    _autoRetryTimers.clear();
    _autoRetryAttempts.clear();

    _failoverInFlight.clear();
    _processingRetryInFlight.clear();
    _processingRetryAttempts.clear();
    _loadedFromCache.clear();
    _errors.clear();
    _loadingSourceFailures.clear();
    _errorTypes.clear();
    if (!keepViewerHeaders) _httpHeadersByIndex.clear();
    _telemetryLoads.clear();
    for (final subscription in _networkSubscriptions.values) {
      unawaited(subscription.cancel());
    }
    _networkSubscriptions.clear();

    for (final controller in _controllers.values) {
      unawaited(controller.dispose());
    }
    _controllers.clear();
    _drainRecycledPool();
    _sourceReadyIndices.clear();
    _streamingNetworkIndices.clear();
    _controllerInitGenerations.clear();
    _selectedBunnyPaths.clear();
  }

  // coverage:ignore-start
  // Disposal is driven by live controller-window churn. Widget tests can
  // cover the call sites, but the native-controller disposal path itself is
  // not observable in package tests without platform players.
  void _disposeAt(int index) => _releaseOrRecycleAt(index, allowRecycle: false);

  void _releaseOrRecycleAt(int index, {required bool allowRecycle}) {
    _promotePrefetchWait(index);
    _sourceReadyIndices.remove(index);
    _streamingNetworkIndices.remove(index);
    final hadError = _errors.contains(index);
    final hadFailover = _failoverInFlight.contains(index);
    final wasRetrying = _processingRetryInFlight.contains(index);
    _subscriptions.unsubscribe(index);
    _watchdog.stop(index);
    if (index == _currentIndex) _staleDetector.stop();
    _staleDetector.forget(index);
    _cancelAutoRetry(index);
    _errors.remove(index);
    _loadingSourceFailures.remove(index);
    _failoverInFlight.remove(index);
    _processingRetryInFlight.remove(index);
    _processingRetryAttempts.remove(index);
    _loadedFromCache.remove(index);
    _errorTypes.remove(index);
    unawaited(_networkSubscriptions.remove(index)?.cancel());
    _telemetryLoads.remove(index);
    _httpHeadersByIndex.remove(index);
    _sources.remove(index);
    _controllerInitGenerations.remove(index);
    _selectedBunnyPaths.remove(index);
    final controller = _controllers.remove(index);
    if (controller != null) {
      final canPool =
          allowRecycle &&
          !hadError &&
          !hadFailover &&
          !wasRetrying &&
          !controller.state.hasError &&
          controller.isInitialized &&
          !controller.isDisposed &&
          _recycledControllers.length < _maxRecycledControllers;
      if (canPool) {
        _log('Recycling player from index $index into pool');
        _recycledControllers[controller] = controller
            .prepareForReuse()
            .catchError((Object error) {
              // Checkout can take the player out of the pool before the native
              // reset replies. Retire it in either case.
              _log('Player reset failed at index $index: $error');
              unawaited(_recycledControllers.remove(controller));
              unawaited(controller.dispose());
            });
      } else {
        _log('Disposing player at index $index');
        unawaited(controller.dispose());
      }
    }
    _rebuildPage(index);
  }
  // coverage:ignore-end

  // ─── Controller init / retry ────────────────────────────────────────────

  Future<bool> _initController(int index, {bool skipCache = false}) async {
    if (index < 0 || index >= widget.videos.length) return false;

    if (_restoreTerminalErrorAt(index)) return false;

    final video = widget.videos[index];

    // A pooled player can return to the same index before an earlier
    // operation finishes. Removing a slot must not reset its generation.
    final initGeneration = ++_nextInitGeneration;
    _controllerInitGenerations[index] = initGeneration;
    _sourceReadyIndices.remove(index);
    _loadedFromCache.remove(index);
    // A retry deliberately ignores any cached file, even while waiting
    // for a reset or source selection. Retire it like any other cold open.
    if (skipCache) {
      _streamingNetworkIndices.add(index);
    } else {
      _streamingNetworkIndices.remove(index);
    }

    var playbackSources = _playbackSources(video, index: index);
    var usesBunny = playbackSources.any(isBunnyPlaybackSource);

    // Prefer recycling a warm, already-initialized controller from the bounded
    // pool over creating a brand-new native player/texture/decoder on every
    // swipe. Falls back to allocating a fresh controller when the pool is
    // empty.
    DivineVideoPlayerController? recycled;
    Future<void>? pendingReset;
    while (_recycledControllers.isNotEmpty) {
      final candidate = _recycledControllers.keys.last;
      final reset = _recycledControllers.remove(candidate);
      if (candidate.isInitialized && !candidate.isDisposed) {
        recycled = candidate;
        pendingReset = reset;
        break;
      }
      // coverage:ignore-start
      // Defensive cleanup if a pooled controller was disposed externally
      // while parked in the pool.
      unawaited(reset);
      unawaited(candidate.dispose());
      // coverage:ignore-end
    }
    final reusedFromPool = recycled != null;

    // Render through Android's `SurfaceProducer` (ImageReader-backed, the
    // controller's default), not the legacy `SurfaceTextureEntry` this feed
    // opted into under Skia with `useLegacySurface: true`. On
    // Impeller/Vulkan the legacy surface is no longer zero-copy: every frame
    // of every visible player goes through the engine's GL→Vulkan trampoline
    // — a synchronous fence wait, a blit and two layout transitions — which
    // profiled at 10–12 ms of raster time per frame (16+ ms with two pages
    // visible mid-swipe) and held the feed at 30–40 fps. SurfaceProducer
    // imports the decoder's AHardwareBuffer directly; the same scroll costs
    // ~1 ms. The legacy path was kept for a one-frame ghost on Exynos C2 —
    // a sibling decoder's release leaking a stale frame through the
    // ImageReader pool — which did not reproduce on Flutter 3.47.2 with the
    // pool trims the engine has since added; if it returns, that is the
    // driver class to look at first. The producer also brings the
    // surface-recreate callback back, so playback survives OEM compositor
    // events. No effect on iOS/macOS.
    final controller =
        recycled ??
        DivineVideoPlayerController(
          useTexture: true,
          // Up to three feed players stay live at once; bound each one's native
          // read-ahead buffer so short-form playback doesn't OOM on low-RAM
          // Android devices (#3419).
          bufferProfile: VideoBufferProfile.feed,
          debugLabel: 'feed[$index]',
        );
    if (recycled != null) _awaitingHandoffFrame[controller] = true;
    _controllers[index] = controller;

    bool ownsInit() {
      return mounted &&
          _controllerInitGenerations[index] == initGeneration &&
          identical(_controllers[index], controller);
    }

    bool guardInitOwnership(String step) {
      if (ownsInit()) return true;
      // coverage:ignore-start
      // Stale-init cleanup only fires when an in-flight await races a widget
      // unmount or a rapid re-init for the same index. Both are observable in
      // production, but not reproducible in package widget tests without
      // microsecond-precise control over native platform-channel timing.
      _log('Abort stale init at index $index (${video.id}) during $step');
      // The slot may already belong to a new load, even on the same player.
      // Its owner is responsible for the slot's network and readiness flags.
      if (!_recycledControllers.containsKey(controller) &&
          !_controllers.values.contains(controller)) {
        unawaited(controller.dispose());
      }
      return false;
      // coverage:ignore-end
    }

    String? lastFailedSource;
    void rememberFailedSource(String source) {
      lastFailedSource = source;
      if (ownsInit()) {
        _markLoadingSourceFailed(index);
      }
    }

    try {
      // A failed reset disposes the player. Replace it before selection or
      // prefetch can suspend this slot while the viewer swipes onto it.
      if (reusedFromPool) {
        await pendingReset;
        if (!guardInitOwnership('resetForReuse')) return false;
        if (controller.isDisposed) {
          return await _initController(index, skipCache: skipCache);
        }
      }
      final selector = widget.bunnyPlaybackSelector;
      final canSelect =
          selector != null &&
          !_hasViewerHeaders(index) &&
          _canSelectBunny(video);
      final preselectedCachedFile = canSelect && !skipCache
          ? widget.cache.getCachedFileSync(video.id)
          : null;
      if (canSelect) {
        final paths = await selector(
          video,
          opensCachedBytes: preselectedCachedFile != null,
        );
        if (!guardInitOwnership('Bunny selection')) return false;
        _selectedBunnyPaths[index] = paths;
      }
      playbackSources = _playbackSources(video, index: index);
      usesBunny = playbackSources.any(isBunnyPlaybackSource);
      final allowDiskCache =
          !skipCache &&
          !_hasViewerHeaders(index) &&
          !_bypassesDiskCache(playbackSources);
      var cachedFile = !allowDiskCache
          ? null
          : canSelect
          ? preselectedCachedFile
          : widget.cache.getCachedFileSync(video.id);

      // Coalesce off-screen next-neighbour init with an already-running
      // DiskPrefetcher download of the same video instead of opening a
      // duplicate HTTP stream. If the viewer swipes onto this index before the
      // download finishes, `_onPageChanged` completes the promotion signal and
      // cancels the prefetch so this slot immediately falls through to
      // progressive network streaming.
      if (cachedFile == null &&
          allowDiskCache &&
          index != _currentIndex &&
          !canSelect &&
          !_rapidSwipe) {
        final inFlightPrefetch = _prefetcher.activeOperationFor(video.id);
        if (inFlightPrefetch != null) {
          final promoted = Completer<void>();
          _prefetchCoalescePromotions[index] = promoted;
          final timer = Timer(_prefetchWaitBudget, () {
            if (!promoted.isCompleted) promoted.complete();
          });
          try {
            await Future.any<Object?>([
              inFlightPrefetch.result,
              promoted.future,
            ]);
          } finally {
            timer.cancel();
            if (identical(_prefetchCoalescePromotions[index], promoted)) {
              _prefetchCoalescePromotions.remove(index);
            }
          }
          if (!guardInitOwnership('prefetch coalesce')) return false;
          cachedFile = widget.cache.getCachedFileSync(video.id);
        }
      }

      final fromCache = cachedFile != null;
      // Remember this attempt's decision before player setup can suspend.
      // A later cache fill cannot turn this open into a local read.
      if (!fromCache) _streamingNetworkIndices.add(index);
      _log(
        'Init player index $index (${video.id}) — '
        '${fromCache ? 'from cache' : 'from network'}'
        '${reusedFromPool ? ' (pooled)' : ''}',
      );
      if (!reusedFromPool) {
        await controller.initialize();
        if (!guardInitOwnership('initialize')) return false;
      }
      _updateSurfaceActivity(index);
      unawaited(_networkSubscriptions.remove(index)?.cancel());
      _networkSubscriptions[index] = controller.playbackNetworkEvents.listen((
        sample,
      ) {
        _telemetryLoads[index]?.observeNetwork(sample);
      });
      _firstFrameTimerFor(index)?.markControllerInitialized();
      if (!reusedFromPool) {
        // Before the source: on iOS and macOS, turning looping on after the
        // load rebuilds the queue and seeks a second time. Recycled
        // controllers keep looping enabled across resets.
        await controller.setLooping(looping: true);
        if (!guardInitOwnership('setLooping')) return false;
      }

      // coverage:ignore-start
      // Native controller initialization and source selection require the
      // platform player. Package tests cover the surrounding window/update
      // orchestration, but not the end-to-end texture-backed init flow.
      // Always resolve network sources. They are used as runtime fallbacks
      // even when the video is loaded from disk cache (in case the cached
      // file is corrupt or unreadable).
      // Hash-bound auth applies to every resolved source for this index, so
      // the optimized/HLS/raw variants all authenticate, not just the bare URL.
      Map<String, String> httpHeadersForSource(String source) =>
          _sourceHeaders(index, source);

      if (fromCache) {
        final load = FeedPlaybackTelemetry.startLoad();
        if (load != null) _telemetryLoads[index] = load;
        _firstFrameTimerFor(index)?.attachLoad(load);
        try {
          await controller.setSource(
            VideoClip.file(
              cachedFile.path,
              end: widget.maxPlaybackDuration,
              trimToCommonTrackEnd: true,
            ),
          );
          if (!guardInitOwnership('setSource(cache)')) return false;
          _loadedFromCache.add(index);
          // Register network sources with prestart so a runtime parseError
          // on the cached file can still fall over to network URLs.
          if (playbackSources.isNotEmpty) {
            _sources.registerPrestart(index, playbackSources);
            _log(
              'Cache loaded index $index (${video.id}): '
              'registered ${playbackSources.length} network fallbacks',
            );
          }
        } on Object catch (cacheError, cacheStackTrace) {
          if (!guardInitOwnership('cache error')) return false;
          // The cached file is unreadable at init time — evict it from the
          // cache so future loads don't replay the corrupt bytes, then
          // fall through to the network path.
          _log(
            'Cache read failed index $index (${video.id}): $cacheError '
            '— evicting cache and falling back to network',
          );
          Log.error(
            'Cache fallback to network',
            name: _logName,
            category: LogCategory.video,
            error: cacheError,
            stackTrace: cacheStackTrace,
          );
          unawaited(_evictCachedFile(video.id));
          if (playbackSources.isEmpty) {
            throw StateError('No playback source for video ${video.id}');
          }
          _streamingNetworkIndices.add(index);
          final (openedSource, openedSourceIdx) = await setSourceWithFallbacks(
            index: index,
            controller: controller,
            sources: playbackSources,
            log: _log,
            httpHeadersForSource: httpHeadersForSource,
            isLoadCurrent: ownsInit,
            maxPlaybackDuration: widget.maxPlaybackDuration,
            trimToCommonTrackEnd: true,
            // A typed error the ladder cannot fix means every rendition of this
            // file is broken; stop rather than walk the whole ladder.
            applyTypedFailoverPolicy: true,
            onFailoverSourceFailure: _derivativeFailures.recordFailureForSource,
            onSourceLoadFailure: rememberFailedSource,
          );
          if (!guardInitOwnership('setSourceWithFallbacks(cache)')) {
            return false;
          }
          _sources.register(index, playbackSources, openedSourceIdx);
          _log(
            'Network fallback source selected index $index (${video.id}): '
            'openedSource=$openedSource '
            'attempt=$openedSourceIdx',
          );
        }
      } else {
        if (playbackSources.isEmpty) {
          throw StateError('No playback source for video ${video.id}');
        }
        // If DiskPrefetcher is currently downloading this exact video while
        // the live player is opening it over the network, cancel the duplicate
        // download immediately so both do not compete for the same bytes.
        if (_prefetcher.activeVideoId == video.id) {
          _prefetcher.cancelCycle();
        }

        final (openedSource, openedSourceIdx) = await setSourceWithFallbacks(
          index: index,
          controller: controller,
          sources: playbackSources,
          log: _log,
          httpHeadersForSource: httpHeadersForSource,
          isLoadCurrent: ownsInit,
          maxPlaybackDuration: widget.maxPlaybackDuration,
          trimToCommonTrackEnd: true,
          // A typed error the ladder cannot fix means every rendition of this
          // file is broken; stop rather than walk the whole ladder.
          applyTypedFailoverPolicy: true,
          onFailoverSourceFailure: _derivativeFailures.recordFailureForSource,
          onSourceLoadFailure: rememberFailedSource,
        );
        if (!guardInitOwnership('setSourceWithFallbacks(network)')) {
          return false;
        }
        _sources.register(index, playbackSources, openedSourceIdx);
        if (usesBunny) {
          final host = isBunnyPlaybackSource(openedSource)
              ? 'Bunny'
              : 'canonical';
          _log(
            'Bunny canary selected $host index $index attempt=$openedSourceIdx',
          );
        } else {
          _log(
            'Source selected index $index (${video.id}): '
            'openedSource=$openedSource '
            'attempt=$openedSourceIdx',
          );
        }
      }
      _firstFrameTimerFor(index)?.markSourceReady();

      await controller.setVolume(_volume);
      if (!guardInitOwnership('setVolume')) return false;
      _sourceReadyIndices.add(index);

      if (index == _currentIndex && _isActive) {
        _log('Playing index $index (${video.id})');
        unawaited(_recordFirstFrame(index, controller));
        await _activateCurrentController(
          controller,
          index,
          applyVolume: false,
        );
        if (!guardInitOwnership('play')) return false;
      }

      _errors.remove(index);
      _errorTypes.remove(index);

      _attachSubscriptions(index, controller);
    } on Object catch (e, stackTrace) {
      if (!ownsInit()) {
        guardInitOwnership('error handling');
        return false;
      }
      _watchdog.stop(index);
      _streamingNetworkIndices.remove(index);
      _sourceReadyIndices.remove(index);
      _loadingSourceFailures.remove(index);
      _firstFrameTimerFor(index)?.finish(
        outcome: FeedPlaybackOutcome.error,
        errorCategory: FeedPlaybackError.initialization,
      );
      if (usesBunny) {
        _log(
          'Bunny canary load failed index $index '
          'code=${nativePlayerErrorCodeFromError(e)}',
        );
      } else {
        final sourceDetail = lastFailedSource == null
            ? ''
            : ' failedSource=$lastFailedSource';
        _log('Error loading index $index (${video.id}):$sourceDetail $e');
        logPlaybackFailure(
          'Player init failed$sourceDetail',
          name: _logName,
          error: e,
          stackTrace: stackTrace,
        );
      }
      final errorType = classifyVideoError(
        errorCode: nativePlayerErrorCodeFromError(e),
        errorMessage: e.toString(),
      );
      unawaited(_controllers.remove(index)?.dispose());
      if (_isTerminalPlaybackFailure(e) ||
          _canaryStopsFallback(
            index,
            lastFailedSource,
            nativePlayerErrorCodeFromError(e),
            e.toString(),
          )) {
        _stopAndMarkTerminalError(
          index,
          errorType,
          errorCategory: FeedPlaybackError.initialization,
        );
      } else {
        _errorTypes[index] = errorType;
        _errors.add(index);
      }
      // The removal above means ownsInit() no longer holds, so the rebuild
      // after this block is skipped; the error layer still has to show.
      _rebuildPage(index);
      // Initialization reached a definite outcome and recorded the failure.
      // Falling through to the stale-init guard below would return `false` —
      // which `_retryController` reads as "never attempted" — and a repeated
      // age-gate rejection would then never reach `retryAt`'s caller as one.
      return true;
    }
    // coverage:ignore-end

    if (!ownsInit()) {
      // coverage:ignore-start
      // Same race as guardInitOwnership: only fires when the try block
      // completes after the widget was unmounted or the index was re-inited.
      // Not reproducible in package widget tests.
      guardInitOwnership('rebuild');
      return false;
      // coverage:ignore-end
    }
    _rebuildPage(index);
    if (_errors.contains(index)) {
      // coverage:ignore-start
      // Native init-failure auto-retry scheduling is exercised by runtime
      // integration behavior; package tests drive the runtime error path.
      _scheduleAutoRetryIfEligible(index);
      // coverage:ignore-end
    }
    return true;
  }

  /// The error the player classified for [index], or `null` when that slot is
  /// not currently in an error state.
  ///
  /// Mirrors the value handed to `errorBuilder`, so a caller that just awaited
  /// [retryAt] can tell a terminal response (401, 404) apart from a
  /// transient failure (network drop, decode error) on the same reload.
  VideoErrorType? errorTypeAt(int index) {
    if (!_errors.contains(index)) return null;
    return _terminalErrorTypeAt(index) ??
        _errorTypes[index] ??
        VideoErrorType.generic;
  }

  // coverage:ignore-start
  // Manual retry delegates back into native controller init, which is not
  // executable in package tests without platform players.
  /// Retries the video at [index] by clearing its current controller state and
  /// reinitializing it from the network.
  ///
  /// [httpHeaders] are attached to every resolved playback source for [index]
  /// (optimized, HLS, and raw variants), since the age-gate auth token is
  /// hash-bound and valid for any variant URL of the blob. Pass an empty map
  /// to retry anonymously.
  Future<VideoRetryResult> retryAt(
    int index, {
    Map<String, String> httpHeaders = const {},
  }) {
    // A manual retry resets the auto-retry budget for a fresh start.
    _cancelAutoRetry(index);
    return _retryController(index, httpHeaders: httpHeaders);
  }

  Future<VideoRetryResult> _retryController(
    int index, {
    Map<String, String> httpHeaders = const {},
  }) async {
    _errors.remove(index);
    _loadingSourceFailures.remove(index);
    _errorTypes.remove(index);
    _processingRetryInFlight.remove(index);
    _processingRetryAttempts.remove(index);
    final videoId = _videoIdAt(index);
    if (videoId != null) {
      _terminalErrorTypesByVideoId.remove(videoId);
      _terminalPlaybackErrorsByVideoId.remove(videoId);
    }
    if (httpHeaders.isEmpty) {
      _httpHeadersByIndex.remove(index);
    } else {
      _httpHeadersByIndex[index] = httpHeaders;
    }
    _watchdog.stop(index);
    if (index == _currentIndex) _staleDetector.stop();
    _sources.remove(index);
    _staleDetector.forget(index);
    _subscriptions.unsubscribe(index);
    unawaited(_controllers.remove(index)?.dispose());
    _rebuildPage(index);
    if (index == _currentIndex && _isActive && _activeFirstFrameTimer == null) {
      _beginFirstFrameMeasurement(index);
    }
    // Skip cache on manual retry so a corrupt cached file does not loop
    // the same failure indefinitely.
    final initialized = await _initController(index, skipCache: true);
    return VideoRetryResult.fromInitialization(
      initialized: initialized,
      hasError: _errors.contains(index),
    );
  }
  // coverage:ignore-end

  // ─── Source failover (called by watchdog + stale detector) ──────────────

  // coverage:ignore-start
  // Source failover depends on runtime native playback errors and source
  // switching on an initialized controller, which package tests cannot
  // simulate without the platform player backend.
  /// Advances [index] to its next playback source.
  ///
  /// Set [recordSourceFailure] only when the failover is caused by a typed
  /// source-level failure. Slow loads and stalls are transient network
  /// conditions, so they must not demote an otherwise healthy derivative —
  /// this mirrors the gate `setSourceWithFallbacks` applies before calling
  /// `onFailoverSourceFailure`.
  Future<void> _retryWithNextSource(
    int index, {
    bool detectedStall = false,
    bool recordSourceFailure = false,
    bool bunnyTransientFailure = false,
  }) async {
    if (_hasTerminalError(index)) return;
    if (!_sources.hasSources(index)) {
      _log('No sources to retry for index $index');
      // Retire the opening attempt before stop can complete setClips.
      // Its late reply must not start playback or clear the retryable error.
      _controllerInitGenerations.remove(index);
      _onVideoStalled(index);
      return;
    }

    final failedSource = _sources.activeSourceFor(index);
    final failedOnBunny = isBunnyPlaybackSource(failedSource ?? '');
    final stalledBeforeBunny =
        detectedStall &&
        isBunnyPlaybackSource(_sources.nextSourceFor(index) ?? '');
    // A stall alone cannot authorize a switch involving Bunny.
    if ((failedOnBunny && !bunnyTransientFailure) || stalledBeforeBunny) {
      _onVideoStalled(index, isTerminal: true);
      return;
    }
    if (recordSourceFailure && failedSource != null && !failedOnBunny) {
      _derivativeFailures.recordFailureForSource(failedSource);
    }
    final nextSource = _sources.advance(index);
    if (nextSource == null) {
      _log('All sources exhausted for index $index');
      _onVideoStalled(index);
      return;
    }
    _markLoadingSourceFailed(index);

    final changesBunny = failedOnBunny || isBunnyPlaybackSource(nextSource);
    if (changesBunny) {
      final host = failedOnBunny ? 'canonical' : 'Bunny';
      _log('Bunny canary runtime failover to $host index $index');
    } else {
      _log(
        'Source failover index $index: '
        'failedSource=$failedSource source=$nextSource',
      );
    }
    if (isB2OriginalPlaybackSource(failedSource ?? '')) {
      _log(
        'B2 canary fallback index $index: '
        'failedSource=$failedSource retrySource=$nextSource',
      );
    }

    // The first failover after a cache load means the cached file was
    // unplayable at runtime. Evict it so future loads hit the network.
    if (_loadedFromCache.remove(index)) {
      final video = widget.videos[index];
      _log('Evicting corrupt cache file for index $index (${video.id})');
      unawaited(_evictCachedFile(video.id));
    }

    final controller = _controllers[index];
    if (controller == null) return;

    // The feed can be unmounted, or the index re-inited, while a step below
    // is awaiting — an account switch tears the feed down mid-failover. Past
    // that point the rest of the failover, including its failure handling,
    // would run on behalf of a host that is gone (#10290). A native call on
    // the released controller throws, so the checks sit before the steps
    // that reach the host or arm a timer, and in the catch.
    bool ownsFailover([Object? error]) {
      if (mounted && identical(_controllers[index], controller)) return true;
      _log(
        'Abort stale source failover at index $index'
        '${error == null || changesBunny ? '' : ' after: $error'}',
      );
      return false;
    }

    var retryUnavailableBunny = false;
    // A processing (202/422) answer while opening the next source follows the
    // same rule as the runtime path: advance while another source is queued,
    // otherwise wait and retry the last one.
    Object? processingFailure;
    var processingCanAdvance = false;
    _failoverInFlight.add(index);
    try {
      await controller.stop();
      if (!ownsFailover()) return;
      await controller.setSource(
        VideoClip.network(
          nextSource,
          end: widget.maxPlaybackDuration,
          httpHeaders: _sourceHeaders(index, nextSource),
          trimToCommonTrackEnd: true,
        ),
      );
      if (!ownsFailover()) return;
      if (index == _currentIndex && _isActive && _canAutoPlayAt(index)) {
        await controller.setVolume(_volume);
        if (!ownsFailover() || !_viewerAllowsPlayback(controller)) return;
        await controller.play();
        if (!ownsFailover() || !_viewerAllowsPlayback(controller)) return;
        if (index == _currentIndex && _isActive) {
          _watchdog.start(index, controller);
          _staleDetector.start(index, controller);
        }
      }
    } on Object catch (e, stackTrace) {
      if (!ownsFailover(e)) return;
      _subscriptions.recheckPlaybackErrors(index, handledByCommand: true);
      final errorCode = nativePlayerErrorCodeFromError(e);
      if (changesBunny) {
        _log(
          'Bunny canary runtime failover failed index $index code=$errorCode',
        );
      } else {
        _log('Source failover failed index $index source=$nextSource: $e');
        logPlaybackFailure(
          'Source failover failed',
          name: _logName,
          error: e,
          stackTrace: stackTrace,
        );
      }
      retryUnavailableBunny =
          isBunnyPlaybackSource(nextSource) &&
          canFailOverBunny(errorCode: errorCode, errorMessage: e.toString()) &&
          _sources.canAdvance(index);
      if (!changesBunny &&
          isMediaProcessingError(e) &&
          !_canaryStopsFallback(index, nextSource, errorCode, e.toString())) {
        processingFailure = e;
        processingCanAdvance = _sources.canAdvance(index);
      }
      if (!retryUnavailableBunny && processingFailure == null) {
        _onVideoStalled(
          index,
          isTerminal:
              _isTerminalPlaybackFailure(e) ||
              _canaryStopsFallback(index, nextSource, errorCode, e.toString()),
          errorType: classifyVideoError(
            errorCode: errorCode,
            errorMessage: e.toString(),
            source: nextSource,
          ),
        );
      }
    } finally {
      if (identical(_controllers[index], controller)) {
        _failoverInFlight.remove(index);
        if (mounted) _subscriptions.recheckPlaybackErrors(index);
      }
    }
    if (retryUnavailableBunny && ownsFailover()) {
      await _retryWithNextSource(index, bunnyTransientFailure: true);
    } else if (processingFailure != null && ownsFailover()) {
      if (processingCanAdvance) {
        await _retryWithNextSource(index, recordSourceFailure: true);
      } else {
        await _retryCurrentProcessingSource(index, processingFailure);
      }
    }
  }

  Future<void> _retryCurrentProcessingSource(
    int index,
    Object? errorMessage,
  ) async {
    if (_processingRetryInFlight.contains(index)) return;

    final controller = _controllers[index];
    if (controller == null) return;
    final retryGeneration = _controllerInitGenerations[index];

    bool ownsRetry() {
      return mounted &&
          _controllerInitGenerations[index] == retryGeneration &&
          identical(_controllers[index], controller);
    }

    bool guardRetryOwnership(String step) {
      if (ownsRetry()) return true;
      _log('Abort stale processing retry at index $index during $step');
      return false;
    }

    final source = _sources.activeSourceFor(index);
    if (source == null) {
      _log('No active source to retry for processing index $index');
      if (ownsRetry()) {
        _stopAndMarkError(index, VideoErrorType.generic);
      }
      return;
    }

    final attempt = _processingRetryAttempts[index] ?? 0;
    if (attempt >= _runtimeProcessingRetryDelays.length) {
      _log(
        'Processing retry exhausted index $index: '
        'source=$source error=$errorMessage',
      );
      if (ownsRetry()) {
        _stopAndMarkError(index, VideoErrorType.generic);
      }
      return;
    }

    final delay = _runtimeProcessingRetryDelays[attempt];
    _processingRetryAttempts[index] = attempt + 1;
    _processingRetryInFlight.add(index);
    _markLoadingSourceFailed(index);
    var retryProcessingAgain = false;
    _log(
      'Processing retry index $index: '
      'source=$source retryInMs=${delay.inMilliseconds} '
      'attempt=${attempt + 1}/${_runtimeProcessingRetryDelays.length}',
    );

    try {
      await Future<void>.delayed(delay);
      if (!guardRetryOwnership('delay')) return;
      await controller.stop();
      if (!guardRetryOwnership('stop')) return;
      await controller.setSource(
        VideoClip.network(
          source,
          end: widget.maxPlaybackDuration,
          httpHeaders: _sourceHeaders(index, source),
          trimToCommonTrackEnd: true,
        ),
      );
      if (!guardRetryOwnership('setSource')) return;
      if (index == _currentIndex && _isActive && _canAutoPlayAt(index)) {
        await controller.setVolume(_volume);
        if (!guardRetryOwnership('setVolume') ||
            !_viewerAllowsPlayback(controller)) {
          return;
        }
        await controller.play();
        if (!guardRetryOwnership('play') ||
            !_viewerAllowsPlayback(controller)) {
          return;
        }
        if (index == _currentIndex && _isActive) {
          _watchdog.start(index, controller);
          _staleDetector.start(index, controller);
        }
      }
      if (!controller.state.hasError) _processingRetryAttempts.remove(index);
    } on Object catch (e, stackTrace) {
      if (!ownsRetry()) {
        guardRetryOwnership('error handling');
        return;
      }
      _subscriptions.recheckPlaybackErrors(index, handledByCommand: true);
      _log('Processing retry failed index $index source=$source: $e');
      logPlaybackFailure(
        'Processing retry failed',
        name: _logName,
        error: e,
        stackTrace: stackTrace,
      );
      if (isMediaProcessingError(e)) {
        retryProcessingAgain = true;
      } else {
        _stopAndMarkError(
          index,
          classifyVideoError(
            errorCode: nativePlayerErrorCodeFromError(e),
            errorMessage: e.toString(),
            source: source,
          ),
        );
      }
    } finally {
      if (ownsRetry()) {
        _processingRetryInFlight.remove(index);
        _subscriptions.recheckPlaybackErrors(index);
      }
    }
    if (retryProcessingAgain && ownsRetry()) {
      unawaited(_retryCurrentProcessingSource(index, errorMessage));
    }
  }
  // coverage:ignore-end

  // coverage:ignore-start
  // Stall recovery is only reached from watchdog / stale-detector callbacks
  // tied to native playback state streams.
  void _onVideoStalled(
    int index, {
    bool isTerminal = false,
    VideoErrorType errorType = VideoErrorType.generic,
  }) {
    _log('Video stalled index $index — marking error');
    if (isTerminal) {
      _stopAndMarkTerminalError(index, errorType);
    } else {
      _stopAndMarkError(index, errorType);
    }
    widget.onVideoStalled?.call(index);
  }

  /// Removes [videoId] from the on-disk media cache. Errors are logged but
  /// not rethrown — cache eviction is best-effort cleanup.
  Future<void> _evictCachedFile(String videoId) async {
    try {
      await widget.cache.removeCachedFile(videoId);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to evict cached file for $videoId',
        name: _logName,
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Stops the controller at [index] (so audio/video cease immediately) and
  /// marks the slot as an error, triggering a rebuild.
  void _stopAndMarkError(int index, VideoErrorType type) {
    _firstFrameTimerFor(index)?.finish(
      outcome: FeedPlaybackOutcome.error,
      errorCategory: FeedPlaybackError.playback,
    );
    unawaited(_controllers[index]?.stop());
    _loadingSourceFailures.remove(index);
    _errors.add(index);
    _errorTypes[index] ??= type;
    _rebuildPage(index);
    _scheduleAutoRetryIfEligible(index);
  }

  /// Like [_stopAndMarkError] but records the failure as terminal for this
  /// video id, so it will not auto-retry and is restored on revisit.
  void _stopAndMarkTerminalError(
    int index,
    VideoErrorType type, {
    FeedPlaybackError errorCategory = FeedPlaybackError.playback,
  }) {
    _firstFrameTimerFor(index)?.finish(
      outcome: FeedPlaybackOutcome.error,
      errorCategory: errorCategory,
    );
    final videoId = _videoIdAt(index);
    if (videoId != null) {
      _terminalErrorTypesByVideoId[videoId] = type;
      _terminalPlaybackErrorsByVideoId[videoId] = errorCategory;
    }
    _cancelAutoRetry(index);
    unawaited(_controllers[index]?.stop());
    _loadingSourceFailures.remove(index);
    _errors.add(index);
    _errorTypes[index] = type;
    _rebuildPage(index);
  }

  String? _videoIdAt(int index) {
    if (index < 0 || index >= widget.videos.length) return null;
    return widget.videos[index].id;
  }

  bool _hasTerminalError(int index) {
    final videoId = _videoIdAt(index);
    return videoId != null && _terminalErrorTypesByVideoId.containsKey(videoId);
  }

  bool _restoreTerminalErrorAt(int index) {
    final videoId = _videoIdAt(index);
    if (videoId == null) return false;
    final terminalType = _terminalErrorTypesByVideoId[videoId];
    if (terminalType == null) return false;
    _errors.add(index);
    _errorTypes[index] = terminalType;
    _firstFrameTimerFor(index)?.finish(
      outcome: FeedPlaybackOutcome.error,
      errorCategory: FeedPlaybackError.source,
      sessionErrorCategory: _terminalPlaybackErrorsByVideoId[videoId],
    );
    _rebuildPage(index);
    return true;
  }

  VideoErrorType? _terminalErrorTypeAt(int index) {
    final videoId = _videoIdAt(index);
    return videoId == null ? null : _terminalErrorTypesByVideoId[videoId];
  }

  bool _isTerminalPlaybackFailure(Object? error) {
    final message = error?.toString().toLowerCase() ?? '';
    return message.contains('no playable video tracks') ||
        message.contains('no video track');
  }

  void _seekKick(int index, int positionMs) {
    final controller = _controllers[index];
    if (controller == null) return;
    _subscriptions.resetLoopDetection(index);
    unawaited(controller.seekTo(Duration(milliseconds: positionMs)));
  }
  // coverage:ignore-end

  /// Schedules an automatic re-init of the errored video at [index] after a
  /// backoff, so a transient network stall doesn't strand a permanent error
  /// tile. Only the active, visible video auto-retries — off-screen errors
  /// re-init on revisit, and retrying them would add load that worsens the
  /// congestion that caused the stall. Gives up after
  /// [InfiniteVideoFeed.autoRetryMaxAttempts]; manual retry still works.
  void _scheduleAutoRetryIfEligible(int index) {
    if (index != _currentIndex || !_isActive) return;
    if (_hasTerminalError(index)) return;
    if (!_isAutoRetryableErrorType(_errorTypes[index])) return;
    final attempt = _autoRetryAttempts[index] ?? 0;
    final delay = InfiniteVideoFeed.autoRetryDelay(
      attempt: attempt,
      maxAttempts: widget.autoRetryMaxAttempts,
      baseDelay: widget.autoRetryBaseDelay,
      maxDelay: widget.autoRetryMaxDelay,
    );
    if (delay == null) return;
    _autoRetryTimers.remove(index)?.cancel();
    _autoRetryTimers[index] = Timer(delay, () {
      _autoRetryTimers.remove(index);
      if (!mounted ||
          !_isActive ||
          index != _currentIndex ||
          !_errors.contains(index)) {
        return;
      }
      _autoRetryAttempts[index] = attempt + 1;
      unawaited(
        _retryController(
          index,
          httpHeaders: _httpHeadersByIndex[index] ?? const {},
        ),
      );
    });
  }

  bool _isAutoRetryableErrorType(VideoErrorType? type) {
    return type == null || type == VideoErrorType.generic;
  }

  /// Cancels a pending auto-retry and clears the attempt budget for [index].
  void _cancelAutoRetry(int index) {
    _autoRetryTimers.remove(index)?.cancel();
    _autoRetryAttempts.remove(index);
  }

  // ─── Subscription wiring ────────────────────────────────────────────────

  // coverage:ignore-start
  // Subscription callbacks are driven by native controller streams. Package
  // tests cover the builder/callback contract around them, but not the
  // platform-emitted stream traffic itself.
  void _attachSubscriptions(int index, DivineVideoPlayerController controller) {
    _subscriptions
      ..subscribeToDimensions(
        index,
        controller,
        onDimensionsReady: () => _rebuildPage(index),
      )
      ..subscribeToFirstFrame(
        index,
        controller,
        onFirstFrame: () {
          // This listener fires once per slot. A later source failover can
          // reset frame readiness without changing the texture's owner.
          _awaitingHandoffFrame[controller] = null;
          _rebuildPage(index);
          unawaited(_recordFirstFrame(index, controller));
        },
      )
      ..subscribeToPlaybackErrors(
        index,
        controller,
        isAlreadyError: () =>
            _errors.contains(index) ||
            _hasTerminalError(index) ||
            _failoverInFlight.contains(index) ||
            _processingRetryInFlight.contains(index),
        onError: (errorCode, errorMessage) {
          final activeSource = _sources.activeSourceFor(index);
          final isBunny = isBunnyPlaybackSource(activeSource ?? '');
          if (isBunny) {
            _log('Bunny canary playback error index $index code=$errorCode');
          } else {
            _log(
              'Runtime playback error at index '
              '$index ${_resolveUrl(widget.videos[index])}: '
              'code=$errorCode message=$errorMessage',
            );
          }
          _watchdog.stop(index);
          if (index == _currentIndex) _staleDetector.stop();

          final bunnyTransientFailure =
              isBunny &&
              canFailOverBunny(
                errorCode: errorCode,
                errorMessage: errorMessage,
              );
          final canaryPolicyDenied = _canaryStopsFallback(
            index,
            activeSource,
            errorCode,
            errorMessage,
          );
          if (!canaryPolicyDenied &&
              !isBunny &&
              (errorCode == NativePlayerErrorCode.mediaProcessing ||
                  isMediaProcessingError(errorMessage))) {
            // Mirror source_loader: only wait-and-retry a processing (202/422)
            // source when no fallback remains. While another source (e.g. raw
            // blob) is queued, advance immediately instead of stalling ~19s.
            if (_sources.hasSources(index) && _sources.canAdvance(index)) {
              unawaited(
                _retryWithNextSource(
                  index,
                  recordSourceFailure: true,
                ),
              );
            } else {
              unawaited(_retryCurrentProcessingSource(index, errorMessage));
            }
            return;
          }

          // Use the typed error code for a reliable failover decision.
          // Fall back to attempting failover for unknown errors so we
          // don't give up prematurely on unclassified failures.
          final shouldFailover =
              !canaryPolicyDenied &&
              (bunnyTransientFailure ||
                  errorCode == null ||
                  errorCode == NativePlayerErrorCode.unknown ||
                  errorCode.shouldFailover ||
                  (isB2OriginalPlaybackSource(activeSource ?? '') &&
                      canFailOverB2Original(errorCode))) &&
              _sources.hasSources(index) &&
              _sources.canAdvance(index);
          if (shouldFailover) {
            unawaited(
              _retryWithNextSource(
                index,
                recordSourceFailure: errorCode?.shouldFailover ?? false,
                bunnyTransientFailure: bunnyTransientFailure,
              ),
            );
            return;
          }

          final errorType = classifyVideoError(
            errorCode: errorCode,
            errorMessage: errorMessage,
          );
          if (canaryPolicyDenied || _isTerminalPlaybackFailure(errorMessage)) {
            _stopAndMarkTerminalError(index, errorType);
          } else {
            _stopAndMarkError(index, errorType);
          }
        },
      );

    if (widget.onVideoLoopCompleted != null) {
      _subscriptions.subscribeToAutoAdvance(
        index,
        controller,
        endThreshold: _loopEndThreshold,
        startThreshold: _loopStartThreshold,
        isCurrent: () => _isActive && index == _currentIndex,
        onLoopCompleted: () => widget.onVideoLoopCompleted!.call(index),
      );
    }
  }
  // coverage:ignore-end

  // ─── Page changes ───────────────────────────────────────────────────────

  // Initialization and source selection can still be awaiting a reply
  // before the network transfer is registered. Retire a skipped cold open
  // during that interval too, but let a local file finish opening.
  bool _usesNetworkOrOpeningUncached(int index) {
    if (_streamingNetworkIndices.contains(index)) return true;
    if (_sourceReadyIndices.contains(index) ||
        _loadedFromCache.contains(index)) {
      return false;
    }
    final video = widget.videos[index];
    return _hasViewerHeaders(index) ||
        widget.cache.getCachedFileSync(video.id) == null ||
        _bypassesDiskCache(_playbackSources(video, index: index));
  }

  // coverage:ignore-start
  // Page-change side effects are coupled to controller readiness on native
  // players. Existing tests cover page replacement and callback wiring, but
  // not pause/play against real initialized platform controllers.
  void _onPageChanged(int index) {
    final previousIndex = _currentIndex;
    _subscriptions.resetLoopDetection(previousIndex);
    _log('Page changed: $previousIndex → $index');
    final now = clock.now();
    // Smooth the cadence so one long pause between swipes doesn't
    // immediately put the next clip back on a long prefetch wait.
    final previous = _lastPageChangeAt;
    if (previous != null) {
      final dwell = now.difference(previous);
      _rapidSwipe = dwell < _rapidSwipeInterval;
      _recentDwell = ((_recentDwell ?? widget.preloadGracePeriod) + dwell) ~/ 2;
    }
    _lastPageChangeAt = now;
    _cancelRapidSwipeSettleTimers();
    _promotePrefetchWait(index);

    _currentIndex = index;
    _awaitingExplicitResume = !widget.isHostForeground;
    if (previousIndex != index) _updateSurfaceActivity(previousIndex);
    _updateSurfaceActivity(index);
    _beginFirstFrameMeasurement(index);
    _lastAppliedGate = null;

    _watchdog.stop(previousIndex);
    _staleDetector.stop();

    // A reverse swipe makes the outgoing clip the next preload. Keep it
    // open. Allow a brief reversal after one forward swipe. During a
    // forward burst, drop each skipped network load immediately.
    final prevController = _controllers[previousIndex];
    _lastAbandonedNetworkIndex = null;
    if (prevController != null && prevController.isInitialized) {
      unawaited(prevController.pause());
    }
    if (previousIndex != index &&
        prevController != null &&
        !prevController.state.isFirstFrameRendered &&
        !(previousIndex == index + 1 && widget.keepNextAlive) &&
        _usesNetworkOrOpeningUncached(previousIndex)) {
      _lastAbandonedNetworkIndex = previousIndex;
      if (!_rapidSwipe &&
          previousIndex == index - 1 &&
          widget.keepPreviousAlive) {
        _previousLoadExpiry = Timer(_rapidSwipeSettleDelay, () {
          if (identical(_controllers[previousIndex], prevController) &&
              !prevController.state.isFirstFrameRendered) {
            _disposeAt(previousIndex);
          }
        });
      } else {
        _disposeAt(previousIndex);
      }
    }

    // If the incoming active video is a cache miss without a rendered frame
    // yet, yield any background DiskPrefetcher download immediately so the
    // active player gets 100% of link bandwidth until its first frame lands.
    final incomingController = _controllers[index];
    final incomingRendered =
        incomingController != null &&
        incomingController.state.isFirstFrameRendered;
    final incomingCached =
        index >= 0 &&
        index < widget.videos.length &&
        widget.cache.getCachedFileSync(widget.videos[index].id) != null;
    if (!incomingRendered && !incomingCached) {
      _prefetcher.cancelCycle();
    } else if ((_prefetcher.activeIndex ?? index) < index) {
      // A jump overtook the old cycle. Let the previous page use its
      // partial download, but never advance into the new player window.
      _prefetcher.finishAfterActive();
    }

    // The initializer activates a promoted neighbour once setup finishes.
    if (_isActive && incomingController != null) {
      if (incomingController.isInitialized &&
          _sourceReadyIndices.contains(index)) {
        unawaited(_recordFirstFrame(index, incomingController));
        unawaited(_activateCurrentController(incomingController, index));
      } else if (incomingController.isInitialized) {
        _firstFrameTimerFor(index)?.markControllerInitialized();
        _watchOpeningSource(index, incomingController);
      }
    }

    if (index < widget.videos.length) {
      widget.onActiveVideoChanged?.call(widget.videos[index], index);
    }

    final distanceFromEnd = widget.videos.length - index - 1;
    if (distanceFromEnd <= widget.nearEndThreshold) {
      widget.onNearEnd?.call();
    }

    unawaited(_onIndexChanged(index));

    // Only the outgoing and incoming pages read `isActive`; every other
    // mounted page is unchanged, so leave its overlay alone.
    _rebuildPage(previousIndex);
    _rebuildPage(index);
  }
  // coverage:ignore-end

  // Determine if the video is square from the controller's resolved
  // dimensions. Until they are available, only a video that may be a legacy
  // stretched rendition counts as square: its event already says it will be
  // laid out square, so the loading layer keeps one fit throughout.
  bool _isSquareVideo(
    DivineVideoPlayerController? controller,
    VideoEvent video,
  ) {
    final mayHaveLegacyStretch = mayHaveLegacyStretchedRendition(video);
    if (controller == null || controller.state.aspectRatio <= 0) {
      return mayHaveLegacyStretch;
    }
    final aspectRatio = displayAspectRatio(
      controller.state,
      mayHaveLegacyStretch: mayHaveLegacyStretch,
    );
    // Media3 pixel ratios arrive rounded to float32 precision.
    return (aspectRatio - 1.0).abs() < 1e-6;
  }

  // ─── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PriorityPointerSignalListener(
      onPointerSignal: _onPointerSignal,
      child: PageView.builder(
        allowImplicitScrolling: true,
        controller: _pageController,
        physics: widget.scrollPhysics,
        scrollDirection: widget.scrollDirection,
        onPageChanged: _onPhysicalPageChanged,
        itemCount: widget.videos.length + (_slotFor(widget) == null ? 0 : 1),
        itemBuilder: (context, page) {
          final slot = _slotFor(widget);
          if (page == slot) return widget.interstitialBuilder!(context);
          final index = slot != null && page > slot ? page - 1 : page;
          return ValueListenableBuilder<int>(
            valueListenable: _pageRevision(index),
            builder: (context, _, _) => _buildPage(context, index),
          );
        },
      ),
    );
  }

  void _markLoadingSourceFailed(int index) {
    if (_loadingSourceFailures.add(index)) {
      _rebuildPage(index);
    }
  }

  /// One page of the feed: loading layer, video, overlay and error layer.
  ///
  /// Rebuilt through its own revision counter (see [_pageRevision]), so a
  /// state change on this index never rebuilds its neighbours.
  Widget _buildPage(BuildContext context, int index) {
    final hasError = _errors.contains(index) || _hasTerminalError(index);
    final controller = _controllers[index];

    final overlay = widget.overlayBuilder?.call(
      context,
      index,
      controller,
      isActive: index == _currentIndex && !_interstitialVisible,
    );
    final video = widget.videos[index];
    final videoItem = VideoItemWidget(
      controller: controller,
      shouldPortraitExpand: widget.shouldPortraitExpand,
      letterboxAlignment: widget.letterboxAlignment,
      mayHaveLegacyStretch: mayHaveLegacyStretchedRendition(video),
    );

    final hasVideoSize =
        controller != null && controller.state.videoHeight != 0;
    final page = Stack(
      fit: StackFit.expand,
      children: [
        // Loading layer — shown while the video surface is not yet
        // available. Removed once the first frame is rendered so the
        // widget (and any timers it owns) are properly disposed.
        if (!hasError &&
            (!hasVideoSize || !controller.state.isFirstFrameRendered))
          ?widget.loadingBuilder?.call(
            context,
            index,
            isSquare: _isSquareVideo(controller, video),
            hasSourceFailure: _loadingSourceFailures.contains(index),
          ),

        if (!hasError &&
            hasVideoSize &&
            (_awaitingHandoffFrame[controller] != true ||
                controller.state.isFirstFrameRendered))
          widget.videoBuilder?.call(
                context,
                videoItem,
                index,
                controller,
              ) ??
              videoItem,
        // Overlay layer — consumer-provided controls, progress, etc.
        ?overlay,

        if (hasError)
          // coverage:ignore-start
          // Consumer-supplied error UI is wiring only; package tests cover
          // retry behavior elsewhere and don't need to duplicate builder
          // composition here.
          ?widget.errorBuilder?.call(
            context,
            index,
            () => unawaited(retryAt(index).then((_) {})),
            _terminalErrorTypeAt(index) ??
                _errorTypes[index] ??
                VideoErrorType.generic,
          ),
        // coverage:ignore-end
      ],
    );
    return TickerMode(
      enabled: _isActive && index == _currentIndex,
      child: page,
    );
  }
}
