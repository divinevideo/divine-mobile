import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart'
    hide PlaybackStatus;
import 'package:flutter/foundation.dart'
    show TargetPlatform, ValueListenable, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/codec_heavy_surface/codec_heavy_surface_cubit.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/feed_loading_moderation/feed_loading_moderation_cubit.dart';
import 'package:openvine/blocs/feed_loading_moderation/feed_loading_moderation_state.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/creation_prompt/creation_prompt_card.dart';
import 'package:openvine/features/creation_prompt/creation_prompt_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart'
    show ViewTrafficSource;
import 'package:openvine/observability/performance_operation.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/bunny_playback_provider.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/playback_telemetry_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/feed/feed_auto_advance_coordinator.dart';
import 'package:openvine/screens/feed/feed_auto_advance_cubit.dart';
import 'package:openvine/screens/feed/feed_auto_advance_error_listener.dart';
import 'package:openvine/screens/feed/feed_immersive_cubit.dart';
import 'package:openvine/screens/feed/pooled_age_restricted_retry.dart';
import 'package:openvine/services/bandwidth_tracker_service.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/haptic_service.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/video_moderation_status_service.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/feed_keyboard_shortcuts.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/utils/scroll_driven_opacity.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/community_warning_preview.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_item_reporter.dart';
import 'package:openvine/widgets/divine_video_metrics_tracker.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_feed_item/double_tap_heart_overlay.dart';
import 'package:openvine/widgets/video_feed_item/double_tap_like_helpers.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:openvine/widgets/video_feed_item/feed_reactions_overlay.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_frame.dart';
import 'package:openvine/widgets/video_feed_item/feed_stage_progress_bar.dart';
import 'package:openvine/widgets/video_feed_item/feed_video_fit.dart';
import 'package:openvine/widgets/video_feed_item/moderated_content_overlay.dart';
import 'package:openvine/widgets/video_feed_item/paused_video_overlay.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/player_tap_helpers.dart';
import 'package:openvine/widgets/video_feed_item/subtitle_overlay.dart';
import 'package:openvine/widgets/video_feed_item/verifying_aware_video_error_overlay.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:openvine/widgets/video_feed_item/video_interactions_bloc_key.dart';
import 'package:openvine/widgets/video_feed_item/video_interactions_restriction_listener.dart';
import 'package:openvine/widgets/video_feed_item/video_interactions_server_counts_sync.dart';
import 'package:openvine/widgets/video_feed_item/video_loading_placeholder.dart';
import 'package:openvine/widgets/video_feed_item/video_sticker_tap_areas.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_transition_target.dart';

import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

final _bunnyPlaybackPaths = Set<String>.unmodifiable(
  const String.fromEnvironment(
    'BUNNY_PLAYBACK_PATHS',
  ).split(',').where((path) => path.isNotEmpty),
);

/// Whether a user is dragging past the forward end of a feed.
bool isFeedEndSwipe(ScrollNotification notification) => switch (notification) {
  OverscrollNotification(:final overscroll, :final dragDetails) =>
    dragDetails != null && overscroll > 0,
  ScrollUpdateNotification(:final scrollDelta, :final dragDetails) =>
    dragDetails != null &&
        (scrollDelta ?? 0) > 0 &&
        notification.metrics.pixels > notification.metrics.maxScrollExtent,
  _ => false,
};

/// Whether the route containing a feed can show its video surface.
class FeedSurfaceVisibility extends InheritedWidget {
  /// Overrides surface visibility for the feeds in [child].
  const FeedSurfaceVisibility({
    required this.isVisible,
    required super.child,
    super.key,
  });

  /// Whether these feeds can show their current video surface.
  final bool isVisible;

  /// Finds the nearest override. A feed is visible by default.
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<FeedSurfaceVisibility>()
          ?.isVisible ??
      true;

  @override
  bool updateShouldNotify(FeedSurfaceVisibility oldWidget) =>
      isVisible != oldWidget.isVisible;
}

class FeedVideos extends ConsumerStatefulWidget {
  const FeedVideos({
    required this.videos,
    required this.onNearEnd,
    this.onForwardBoundary,
    this.contextTitle,
    this.currentIndex = 0,
    this.scrollPhysics,
    this.loadMoreOnEndSwipe = false,
    this.interstitialIndex,
    this.interstitialBuilder,
    this.onInterstitialChanged,
    this.shouldPortraitExpand = true,
    this.showTopScrim = false,
    this.isActive = true,
    this.releaseNeighboursWhenInactive = false,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.prefetchOnMount = false,
    this.onActiveVideoChanged,
    this.onPlaybackSwipe,
    this.trafficSource = ViewTrafficSource.unknown,
    this.trafficSourceForVideo,
    this.messageVideoKey,
    this.sourceDetail,
    this.isAddYoursSeries = false,
    this.feedSessionRevision = 0,
    this.startPaused = false,
    this.confirmUnavailableMedia = true,
    this.stageStyle,
    this.replaceInPlaceOnAdvance = false,
    this.maxPlaybackDuration = AppConstants.maxFeedPlaybackDuration,
    super.key,
  });

  /// Draws the videos on the desktop stage: inset, rounded and shadowed over
  /// a blurred backdrop, with each video's actions beside it. Null draws the
  /// feed as everywhere else.
  final FeedStageStyle? stageStyle;

  final List<VideoEvent> videos;
  final VoidCallback onNearEnd;

  /// Requests more videos when desktop paging reaches the last loaded item.
  final VoidCallback? onForwardBoundary;
  final int currentIndex;
  final ScrollPhysics? scrollPhysics;

  /// Allows a swipe past the last video to request more, even with one video.
  final bool loadMoreOnEndSwipe;

  /// Optional non-video page; public indices remain video-only.
  final int? interstitialIndex;
  final WidgetBuilder? interstitialBuilder;
  final ValueChanged<bool>? onInterstitialChanged;
  final String? contextTitle;
  final bool shouldPortraitExpand;

  /// Whether each video gets a scrim along its top edge, for controls that
  /// sit over it there, such as a fullscreen player's app bar.
  final bool showTopScrim;

  /// Whether this feed should be playing. Set to `false` when the owning
  /// screen is obscured (tab switch, overlay open) to pause the active video
  /// without tearing down the widget tree.
  final bool isActive;

  /// See [InfiniteVideoFeed.releaseNeighboursWhenInactive].
  ///
  /// Set this for feeds that stay mounted in the background (e.g. the home
  /// feed inside a `StatefulShellRoute`) so the off-screen neighbour players
  /// and disk prefetch are released while [isActive] is `false`.
  final bool releaseNeighboursWhenInactive;

  /// Whether more videos can be loaded from the source.
  ///
  /// Used to build the [FeedAutoAdvanceSnapshot] passed to
  /// [handleFeedAutoAdvanceCompleted] and
  /// [continueFeedAutoAdvanceAfterPagination].
  final bool hasMore;

  /// Whether a pagination load is currently in progress.
  ///
  /// Used together with [hasMore] to decide whether auto-advance should
  /// wait for more content before advancing.
  final bool isLoadingMore;

  /// Whether a short opening page should request pagination before a swipe.
  final bool prefetchOnMount;

  /// Called when the active (visible) video changes.
  final void Function(VideoEvent video, int index)? onActiveVideoChanged;
  final void Function(String videoId, int index, Duration watched)?
  onPlaybackSwipe;

  final ViewTrafficSource trafficSource;

  /// Optional attribution for mixed feeds, such as a share followed by For You.
  final ViewTrafficSource Function(VideoEvent video)? trafficSourceForVideo;

  /// The clip opened from a message. Discovery clips remain public.
  final String? messageVideoKey;
  final String? sourceDetail;

  /// Whether the feed is the series an Add yours collects; see
  /// [VideoStickerTapAreas.isAddYoursSeries].
  final bool isAddYoursSeries;

  /// Identifies one feed-depth session.
  ///
  /// Change this when a source or full collection reload succeeds. Pagination
  /// keeps the same revision so unique-video depth continues across pages.
  final int feedSessionRevision;

  /// Whether the feed starts paused until the viewer plays or moves on,
  /// such as when a viewer-paused continuous player hands off to this feed.
  final bool startPaused;

  /// Whether per-item overlays run [deadMediaFeedGuardProvider] confirmation
  /// for broken videos.
  ///
  /// Defaults to `true` for surfaces without a screen-level unavailability
  /// handler (such as `VideoFeedPage`). Surfaces whose BLoC already owns
  /// unavailability confirmation, pruning, and skip navigation (such as
  /// `PooledFullscreenVideoFeedScreen`) pass `false` so a single playback
  /// failure never issues duplicate HEAD / moderation-status traffic.
  final bool confirmUnavailableMedia;

  /// Whether moves the feed makes for the viewer, as opposed to their own
  /// swipes, cut straight to the target instead of animating a page swipe:
  /// Auto and its wrap to the start, bottom-bar and tuning jumps, keyboard
  /// next/previous, and skipping an unavailable video. A move next to the
  /// interstitial still animates, so a host that sets this shows none.
  ///
  /// Also offers Auto under reduced motion, in the paused controls and when
  /// skipping a broken video, and on platforms that keep neighbouring players
  /// alive, keeps the first video warm while the last one plays.
  final bool replaceInPlaceOnAdvance;

  /// Native clip end for each video; null plays the whole file.
  final Duration? maxPlaybackDuration;

  @override
  ConsumerState<FeedVideos> createState() => FeedVideosState();
}

class FeedVideosState extends ConsumerState<FeedVideos> with RouteAware {
  /// Reads the page-scoped [FeedAutoAdvanceCubit] from context.
  ///
  /// The cubit is owned and provided by the enclosing page surface
  /// ([VideoFeedPage] / [PooledFullscreenVideoFeedScreen]) so the home
  /// feed's top-bar [FeedSettingsMenu] and this widget's internal
  /// auto-advance flow share a single instance. Creating a second cubit
  /// here would silently shadow the page-scoped one for the inner subtree
  /// and make the popover toggle a no-op.
  FeedAutoAdvanceCubit get _autoAdvanceCubit =>
      context.read<FeedAutoAdvanceCubit>();
  final _feedKey = GlobalKey<InfiniteVideoFeedState>();
  bool _routeAllowsPlayback = true;
  bool _requestedPageForDrag = false;

  /// How Space plays or pauses the video on screen; see [_PlaybackToggles].
  final _playbackToggles = _PlaybackToggles();

  /// Feed index of each completed loop of the active video, for the
  /// reactions overlay that appears after a video's first loop.
  final _loopCompletions = StreamController<int>.broadcast();

  late bool _isStartPaused = widget.startPaused;

  /// Last error type reported per video.id to
  /// [VideoPlaybackStatusCubit]. Used to dedupe at the call site so
  /// `errorBuilder` rebuilds (orientation change, parent rebuild) don't
  /// schedule a post-frame callback every frame. The cubit also dedupes
  /// internally, but skipping the callback entirely avoids the per-frame
  /// scheduler churn.
  final Map<String, VideoErrorType> _lastReportedError = {};

  // The status cubit's LRU can evict a failure before the series loops back.
  // Keep failures across laps until a retry, navigation, or session change.
  final _failedSeriesEpisodeIds = <String>{};

  /// Video ids whose content warning the user dismissed via "View Anyway".
  ///
  /// Lives at the feed level (not in the per-item overlay state) because
  /// [InfiniteVideoFeed.canAutoPlay] must consult it before starting
  /// playback — a warned video must stay paused until revealed.
  final Set<String> _revealedContentWarningVideoIds = <String>{};
  late final ConsumptionAnalyticsTracker _consumptionAnalytics;
  final Set<String> _seenVideoIds = {};
  late String _feedSessionId;
  late String _analyticsSessionBoundary;
  int? _programmaticActivationIndex;
  late int _activeIndex;

  void _resetActiveItem() {
    _activeIndex = widget.currentIndex;
  }

  void _resetSeenVideos() {
    _seenVideoIds.clear();
    _feedSessionId = const Uuid().v4();
    _analyticsSessionBoundary = _consumptionAnalytics.sessionBoundary;
    final videoId = widget.videos.elementAtOrNull(_activeIndex)?.id;
    if (videoId != null) _seenVideoIds.add(videoId);
  }

  ViewTrafficSource _trafficSourceFor(VideoEvent video) =>
      widget.trafficSourceForVideo?.call(video) ?? widget.trafficSource;

  @override
  void initState() {
    super.initState();
    // Own one subscription for this mounted feed, without rebuild churn.
    ref.listenManual<void>(
      playbackTelemetryProvider,
      (_, _) {},
      onError: (_, _) {
        // Diagnostics must not block the feed if a collector dependency fails.
        Log.warning(
          'Playback telemetry is unavailable',
          name: 'FeedVideos',
          category: LogCategory.video,
        );
      },
    );
    _consumptionAnalytics = ref.read(consumptionAnalyticsTrackerProvider);
    _resetActiveItem();
    _resetSeenVideos();
  }

  /// Warn labels for [video] merging creator/trusted labels with any
  /// crossed-threshold community labels (#4771), so the autoplay gate and
  /// the blur overlay always agree on whether the video is warned.
  ///
  /// The community half is gated on the kill-switch: with the flag off, only
  /// the creator/trusted labels apply, so already-cached community warnings
  /// stop blurring and gating the moment the flag flips off (the read path is
  /// gated, not just prefetch). `build` watches the same flag so a flip
  /// re-evaluates the gate without a restart.
  List<String> _effectiveWarnLabels(VideoEvent video) {
    if (!ref.read(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    )) {
      return video.warnLabels;
    }
    return <String>{
      ...video.warnLabels,
      ...ref.read(communityContentLabelServiceProvider).warnLabelsFor(video),
    }.toList();
  }

  /// Whether [video] may start after the initial-pause and content-warning
  /// gates.
  bool _canAutoPlayVideo(VideoEvent video) =>
      !_isStartPaused &&
      (!shouldShowContentWarningOverlay(
            contentWarningLabels: video.contentWarningLabels,
            warnLabels: _effectiveWarnLabels(video),
          ) ||
          _revealedContentWarningVideoIds.contains(video.id));

  /// Marks [videoId] as revealed and starts playback of the active video.
  void _revealContentWarning(String videoId) {
    _isStartPaused = false;
    setState(() {
      _revealedContentWarningVideoIds.add(videoId);
    });
    _feedKey.currentState?.resumeCurrentPlayback(explicitPlay: true);
  }

  /// Animates the underlying feed to [index].
  ///
  /// Used by parent screens that hold a [GlobalKey<FeedVideosState>] to
  /// programmatically skip to a specific video (e.g. after a 404 removal).
  Future<void> animateToPage(int index) => _animateToPage(index);

  /// Jumps the underlying feed directly to [index] without a swipe animation.
  void jumpToPage(int index) => _jumpToPage(index);

  /// Advances after an explicit user action, including a tuning swipe or Skip.
  Future<void> advanceFromUserAction(int index) async {
    _failedSeriesEpisodeIds.clear();
    _isStartPaused = false;
    if (widget.replaceInPlaceOnAdvance) {
      _feedKey.currentState?.jumpToPage(index);
      return;
    }
    await _feedKey.currentState?.animateToPage(index);
  }

  Future<void> _animateToPage(int index) async {
    final feedState = _feedKey.currentState;
    if (feedState == null) return;
    _programmaticActivationIndex = index;
    try {
      await feedState.animateToPage(index);
    } finally {
      if (_programmaticActivationIndex == index) {
        _programmaticActivationIndex = null;
      }
    }
  }

  void _jumpToPage(int index) {
    final feedState = _feedKey.currentState;
    if (feedState == null) return;
    _programmaticActivationIndex = index;
    try {
      feedState.jumpToPage(index);
    } finally {
      if (_programmaticActivationIndex == index) {
        _programmaticActivationIndex = null;
      }
    }
  }

  Future<void> _autoAdvanceToPage(int currentIndex, int targetIndex) async {
    final feedState = _feedKey.currentState;
    if (feedState == null) return;
    if (targetIndex == currentIndex + 1 &&
        feedState.hasInterstitialBefore(targetIndex)) {
      await feedState.nextPage();
      return;
    }
    if (widget.replaceInPlaceOnAdvance) {
      _jumpToPage(targetIndex);
      return;
    }
    await _animateToPage(targetIndex);
  }

  void _skipAfterPlaybackFailure(int index, String videoId) {
    if (!widget.replaceInPlaceOnAdvance) {
      unawaited(_animateToPage(index + 1));
      return;
    }

    if (_feedKey.currentState?.currentIndex != index ||
        widget.videos.elementAtOrNull(index)?.id != videoId ||
        !_autoAdvanceCubit.state.isEffectivelyActive ||
        _isStartPaused ||
        _holdsViewerOnVideo) {
      return;
    }

    _failedSeriesEpisodeIds.add(videoId);
    _jumpToNextSeriesEpisode(index);
  }

  void _jumpToNextSeriesEpisode(int index) {
    final statuses = context.read<VideoPlaybackStatusCubit>().state;
    final length = widget.videos.length;
    for (var offset = 1; offset < length; offset++) {
      final nextIndex = (index + offset) % length;
      final nextId = widget.videos[nextIndex].id;
      if (_failedSeriesEpisodeIds.contains(nextId)) continue;
      // These are the failures the ordinary error listener advances past.
      // Keep warning and access overlays on their existing paths.
      if (statuses.statusFor(nextId)
          case PlaybackStatus.generic || PlaybackStatus.notFound) {
        _failedSeriesEpisodeIds.add(nextId);
        continue;
      }
      _jumpToPage(nextIndex);
      return;
    }
  }

  Future<PooledRetryOutcome> _retryPooledVideoAt(
    int index,
    Map<String, String> httpHeaders,
  ) => _retryFeedItem(_feedKey.currentState, index, httpHeaders);

  void _skipPooledVideoAt(int index) {
    unawaited(advanceFromUserAction(index + 1));
  }

  @override
  void didUpdateWidget(covariant FeedVideos oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sessionChanged =
        widget.feedSessionRevision != oldWidget.feedSessionRevision ||
        widget.trafficSource != oldWidget.trafficSource ||
        widget.sourceDetail != oldWidget.sourceDetail;
    if (sessionChanged || !widget.replaceInPlaceOnAdvance) {
      _failedSeriesEpisodeIds.clear();
    } else if (widget.videos != oldWidget.videos &&
        _failedSeriesEpisodeIds.isNotEmpty) {
      _failedSeriesEpisodeIds.retainAll(widget.videos.map((video) => video.id));
    }
    if (sessionChanged || widget.videos != oldWidget.videos) {
      // Seed from the child's reconciled visible index: unchanged items keep
      // their page even when the parent's initial index is stale.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _activeIndex =
            _feedKey.currentState?.currentIndex ?? widget.currentIndex;
        if (sessionChanged) _resetSeenVideos();
      });
    }
    // When pagination settles (hasMore / isLoadingMore changed), flush any
    // pending auto-advance that was waiting on more content, or drop it while
    // something holds the viewer on the video.
    if (widget.hasMore != oldWidget.hasMore ||
        widget.isLoadingMore != oldWidget.isLoadingMore) {
      if (_holdsViewerOnVideo) {
        _autoAdvanceCubit.clearPendingPaginationAdvance();
        return;
      }
      final currentIndex = _feedKey.currentState?.currentIndex ?? 0;
      continueFeedAutoAdvanceAfterPagination(
        cubit: _autoAdvanceCubit,
        snapshot: FeedAutoAdvanceSnapshot(
          currentIndex: currentIndex,
          itemCount: widget.videos.length,
          hasMore: widget.hasMore,
          isLoadingMore: widget.isLoadingMore,
        ),
        animateToPage: (index) =>
            unawaited(_autoAdvanceToPage(currentIndex, index)),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    unawaited(_loopCompletions.close());
    super.dispose();
  }

  @override
  void didPushNext() {
    if (!_routeAllowsPlayback) return;
    setState(() => _routeAllowsPlayback = false);
  }

  @override
  void didPopNext() {
    if (_routeAllowsPlayback) return;
    setState(() => _routeAllowsPlayback = true);
  }

  /// Shows the video before the current one, as the Up arrow key does.
  void showPreviousVideo() => _showPreviousVideo();

  /// Shows the video after the current one, as the Down arrow key does.
  void showNextVideo() => _showNextVideo();

  void _showPreviousVideo() {
    final feed = _feedKey.currentState;
    if (feed == null) return;
    if (widget.replaceInPlaceOnAdvance && !feed.isShowingInterstitial) {
      final previous = feed.currentIndex - 1;
      if (previous >= 0) feed.jumpToPage(previous);
      return;
    }
    unawaited(feed.previousPage());
  }

  void _showNextVideo() {
    final feed = _feedKey.currentState;
    if (feed == null) return;
    if (widget.replaceInPlaceOnAdvance &&
        !feed.isShowingInterstitial &&
        !feed.hasInterstitialBefore(feed.currentIndex + 1)) {
      final next = feed.currentIndex + 1;
      if (next < widget.videos.length) {
        feed.jumpToPage(next);
      } else {
        widget.onForwardBoundary?.call();
      }
      return;
    }
    unawaited(feed.nextPage());
  }

  void _togglePlayback() {
    final feed = _feedKey.currentState;
    if (feed != null) _playbackToggles.toggle(feed.currentIndex);
  }

  void _toggleMute() {
    final volume = context.read<VideoVolumeCubit>();
    final wasMuted = volume.state.isMuted;
    volume.toggleMute();
    announceDetached(
      context,
      wasMuted ? context.l10n.videoPlayerUnmute : context.l10n.videoPlayerMute,
      description: 'announce mute toggle',
      logName: 'FeedVideos',
    );
  }

  void _suppressAutoAdvanceForInteraction() {
    _autoAdvanceCubit.suppressForInteraction();
  }

  void _resumeAutoAdvanceAfterSwipe() => _autoAdvanceCubit.resumeAfterSwipe();

  /// Hands a play tap to the feed after a paused start, so its playback
  /// monitors start, and on an [explicitPlayHost], where the feed starts its
  /// watchdog and resumes the player after a failover only once the viewer
  /// asked. Returns whether the feed took the tap; other play taps use their
  /// existing path.
  bool _resumeFromPlaybackTap({required bool explicitPlayHost}) {
    final wasPaused = _isStartPaused;
    _isStartPaused = false;
    _resumeAutoAdvanceAfterSwipe();
    if (!wasPaused && !explicitPlayHost) return false;
    _feedKey.currentState?.resumeCurrentPlayback(explicitPlay: true);
    return true;
  }

  /// Pauses through the feed on an explicit-Play host, so it forgets the
  /// viewer's Play and nothing restarts the video without a new one.
  void _pauseFromPlaybackTap() => _feedKey.currentState?.pauseCurrentPlayback();

  bool _onEndSwipe(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (!widget.loadMoreOnEndSwipe) return false;
    if (notification is ScrollStartNotification ||
        notification is ScrollEndNotification) {
      _requestedPageForDrag = false;
    }
    if (isFeedEndSwipe(notification) &&
        !_requestedPageForDrag &&
        widget.hasMore &&
        !widget.isLoadingMore &&
        _feedKey.currentState?.currentIndex == widget.videos.length - 1) {
      _requestedPageForDrag = true;
      widget.onNearEnd();
    }
    return false;
  }

  /// Whether something holds the viewer on the current video, so Auto does
  /// not advance: Reactions mode, on every video, and the comments beside
  /// the desktop stage, which the next video would replace with its own,
  /// dropping a comment being written. Reduced motion also holds sliding
  /// feeds in place. In-place series transitions can continue.
  bool get _holdsViewerOnVideo =>
      (!widget.replaceInPlaceOnAdvance &&
          MediaQuery.disableAnimationsOf(context)) ||
      (context.read<FeedReactionsCubit?>()?.state ?? false) ||
      context.read<DesktopStageCubit?>()?.state.tab ==
          DesktopStageTab.comments ||
      (SuspendedDesktopStage.maybeOf(context, listen: false)?.holdsViewer ??
          false);

  void _handleVideoLoopCompleted(int currentIndex) {
    if (_isStartPaused) return;
    _failedSeriesEpisodeIds.remove(
      widget.videos.elementAtOrNull(currentIndex)?.id,
    );
    _loopCompletions.add(currentIndex);

    if (_holdsViewerOnVideo) return;
    if (widget.replaceInPlaceOnAdvance && !widget.hasMore) {
      if (_autoAdvanceCubit.state.isEffectivelyActive) {
        _jumpToNextSeriesEpisode(currentIndex);
      }
      return;
    }
    handleFeedAutoAdvanceCompleted(
      cubit: _autoAdvanceCubit,
      snapshot: FeedAutoAdvanceSnapshot(
        currentIndex: currentIndex,
        itemCount: widget.videos.length,
        hasMore: widget.hasMore,
        isLoadingMore: widget.isLoadingMore,
      ),
      animateToPage: (index) =>
          unawaited(_autoAdvanceToPage(currentIndex, index)),
      requestLoadMore: widget.onNearEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferB2Original = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.b2PlaybackCanary),
    );
    final preferBunny = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.bunnyPlaybackCanary),
    );
    final serverBunnyEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.bunnyPlayback),
    );
    final nativeMobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final bunnySelector =
        serverBunnyEnabled && nativeMobile && !preferB2Original
        ? ref.watch(bunnyPlaybackSelectorProvider).select
        : null;
    // Keep the transport experiments on their existing rendition ladder.
    final adaptive =
        nativeMobile &&
        !preferB2Original &&
        !preferBunny &&
        bunnySelector == null;
    final largeDisplay = MediaQuery.sizeOf(context).shortestSide >= 600;
    final monitor = ref.read(performanceMonitoringServiceProvider);
    final playbackEligible = ref.watch(playbackEligibleProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    // A grid tile's picture flying over the page uncovers the video when it
    // lands, so playback waits until it is about to.
    final isFeedActive =
        widget.isActive &&
        _routeAllowsPlayback &&
        playbackEligible &&
        VideoTileTransitionScope.mayPlayOf(context);
    // A focus-only pause leaves the visible feed warm for the next swipe.
    // Route/tab changes and actual backgrounding still apply its release policy,
    // including when they happen after focus has already been lost.
    final focusOnlyPause =
        widget.isActive &&
        _routeAllowsPlayback &&
        ref.watch(appForegroundProvider) &&
        !playbackEligible;
    // Rebuild when a community-label prefetch resolves, and when the
    // kill-switch flips, so InfiniteVideoFeed re-syncs the autoplay gate from
    // didUpdateWidget. The package captures the gate answer per rebuild
    // (#6899), so both directions follow from these watches: a newly crossed
    // warning pauses the current video, and a warning that lapses resumes it.
    ref.watch(communityContentLabelServiceProvider);
    ref.watch(isFeatureEnabledProvider(FeatureFlag.communityContentWarnings));
    // While a codec-heavy surface (camera, video editor, exporter) is open, a
    // backgrounded feed must release even its warm current player so the editor
    // can claim the device's scarce hardware decoders/encoder. Selected so the
    // feed re-evaluates the moment the surface opens or closes. Nullable lookup:
    // the signal is an optimization, so a feed mounted without the cubit (tests,
    // isolated previews) simply never force-drains rather than crashing.
    final codecHeavySurfaceActive = context
        .select<CodecHeavySurfaceCubit?, bool>(
          (cubit) => cubit?.state.isActive ?? false,
        );
    // Whether the feed fills the window with each video or shows the whole
    // video on a blurred backdrop (see feedFillsViewport).
    final fillsViewport = feedFillsViewport(
      shouldPortraitExpand: widget.shouldPortraitExpand,
      largeScreenLayout: AdaptiveLayoutScope.isEnabledOf(context),
      window: MediaQuery.sizeOf(context),
    );
    final stageStyle = widget.stageStyle;
    final letterboxAlignment =
        stageStyle?.letterboxAlignment ?? feedLetterboxAlignment;
    final feed = MultiBlocListener(
      listeners: [
        // The comments beside the desktop stage hold the viewer on the video,
        // so an advance queued before they opened is dropped.
        if (context.read<DesktopStageCubit?>() case final stageCubit?)
          BlocListener<DesktopStageCubit, DesktopStageState>(
            bloc: stageCubit,
            listenWhen: (previous, current) =>
                previous.tab != DesktopStageTab.comments &&
                current.tab == DesktopStageTab.comments,
            listener: (_, _) =>
                _autoAdvanceCubit.clearPendingPaginationAdvance(),
          ),
        BlocListener<VideoVolumeCubit, VideoVolumeState>(
          // Sync volume when hardware buttons change system volume.
          listener: (_, state) {
            _feedKey.currentState?.setVolume(state.volume);
          },
        ),
        BlocListener<VideoPlaybackStatusCubit, VideoPlaybackStatusState>(
          listenWhen: (previous, current) => previous != current,
          // Once a video recovers to `ready` (e.g. after age verification),
          // forget its last reported error so a later re-error re-surfaces
          // through the errorBuilder dedupe instead of being suppressed.
          listener: (_, state) {
            _lastReportedError.removeWhere(
              (videoId, _) => state.statusFor(videoId) == PlaybackStatus.ready,
            );
          },
        ),
        // Turning Auto on is a request to keep watching: resume the current
        // video so playback — and the loop that drives the advance — actually
        // starts, instead of leaving it paused until the viewer taps to play.
        BlocListener<FeedAutoAdvanceCubit, FeedAutoAdvanceState>(
          listenWhen: (previous, current) =>
              !previous.enabled && current.enabled,
          listener: (_, _) {
            _isStartPaused = false;
            _feedKey.currentState?.resumeCurrentPlayback(explicitPlay: true);
          },
        ),
      ],
      child: FeedKeyboardShortcuts(
        isActive: isFeedActive,
        commandsEnabled: !context.select(
          (FeedAutoAdvanceCubit cubit) => cubit.state.settingsMenuOpen,
        ),
        onPreviousVideo: _showPreviousVideo,
        onNextVideo: _showNextVideo,
        onTogglePlayback: _togglePlayback,
        onToggleMute: _toggleMute,
        child: InfiniteVideoFeed(
          key: _feedKey,
          videos: widget.videos,
          isActive: isFeedActive,
          isHostForeground: playbackEligible,
          isSurfaceVisible: FeedSurfaceVisibility.of(context),
          // On web, each live HtmlElementView <video> splits the CanvasKit
          // layer tree into an extra WebGL overlay surface and triggers shader
          // recompilation during swipes. Initialize only the active video's
          // player, not its neighbours'.
          keepPreviousAlive: !kIsWeb,
          keepNextAlive: !kIsWeb,
          preloadWrapToStart: widget.replaceInPlaceOnAdvance,
          releaseNeighboursWhenInactive:
              widget.releaseNeighboursWhenInactive && !focusOnlyPause,
          releaseCurrentWhenInactive: codecHeavySurfaceActive,
          // mediaCacheProvider is a keepAlive singleton; identity is stable for
          // the app lifetime, so ref.read is safe here. See
          // .claude/rules/state_management.md → "Bridging Riverpod-provided
          // dependencies into BlocProvider" → exception #1.
          cache: ref.read(mediaCacheProvider),
          urlResolver: (video) => adaptive
              ? video.feedVideoUrl(largeDisplay: largeDisplay)
              : video.getOptimalVideoUrlForPlatform(),
          prefetchUrlResolver: adaptive
              ? (video) => video.feedVideoUrl(
                  prefetch: true,
                  largeDisplay: largeDisplay,
                )
              : null,
          onPrefetchDownload: adaptive
              ? (bytes, elapsed) {
                  // Small responses are dominated by connection setup.
                  if (bytes >= 64 * 1024) {
                    bandwidthTracker.recordSample(
                      videoSizeBytes: bytes,
                      loadTimeMs: elapsed.inMilliseconds,
                    );
                  }
                }
              : null,
          onPrefetchSummary: (summary) {
            PerformanceOperation(monitor, 'feed_disk_prefetch').finish(
              metrics: {
                'total_bytes': summary.totalBytes,
                'swiped_before_frame_bytes': summary.skippedBytes,
                'unclaimed_bytes': summary.unclaimedBytes,
              },
            );
          },
          preferB2Original: preferB2Original,
          bunnyPlaybackSelector: bunnySelector,
          bunnyPlaybackPaths: preferBunny && nativeMobile
              ? _bunnyPlaybackPaths
              : const {},
          initialIndex: widget.currentIndex,
          scrollPhysics: widget.loadMoreOnEndSwipe
              ? const AlwaysScrollableScrollPhysics()
              : widget.scrollPhysics,
          interstitialIndex: widget.interstitialIndex,
          interstitialBuilder: widget.interstitialBuilder,
          onInterstitialChanged: (visible) {
            if (visible) {
              _suppressAutoAdvanceForInteraction();
            } else {
              _resumeAutoAdvanceAfterSwipe();
            }
            widget.onInterstitialChanged?.call(visible);
          },
          onNearEnd: widget.onNearEnd,
          onForwardBoundary: widget.onForwardBoundary,
          prefetchOnMount: widget.prefetchOnMount,
          initialVolume: context.read<VideoVolumeCubit>().state.volume,
          onVolumeChanged: context
              .read<VideoVolumeCubit>()
              .onPlaybackVolumeChanged,
          onActiveVideoChanged: (video, index) {
            // The comments panel beside the feed (wide landscape windows)
            // follows only the video it was opened for, also while it is
            // hidden by a narrow window.
            CommentsPanelScope.closeUnlessShowing(context, video.id);
            _resumeAutoAdvanceAfterSwipe();
            if (_analyticsSessionBoundary !=
                _consumptionAnalytics.sessionBoundary) {
              _resetSeenVideos();
            }
            // An animated move also reports the pages it passes.
            final isProgrammaticActivation =
                index == _activeIndex || _programmaticActivationIndex != null;
            if (index == _programmaticActivationIndex) {
              _programmaticActivationIndex = null;
            }
            _activeIndex = index;
            if (!isProgrammaticActivation) _failedSeriesEpisodeIds.clear();
            if (_isStartPaused && !isProgrammaticActivation) {
              // The feed checked its gate before reporting the page change.
              // Open it now that a manual move actually reached another page.
              _isStartPaused = false;
              _feedKey.currentState?.resumeCurrentPlayback();
            }
            final source = _trafficSourceFor(video);
            if (!isProgrammaticActivation &&
                video.feedDedupKey != widget.messageVideoKey &&
                _seenVideoIds.add(video.id)) {
              unawaited(
                _consumptionAnalytics.feedDepthReached(
                  trafficSource: source,
                  feedSessionId: _feedSessionId,
                  depth: _seenVideoIds.length,
                  sourceDetail: widget.sourceDetail,
                ),
              );
            }
            widget.onActiveVideoChanged?.call(video, index);
          },
          // A Vine-length cap applied as a native clip end keeps the loop seam
          // in the platform player (#5544, #6421).
          maxPlaybackDuration: widget.maxPlaybackDuration,
          onVideoLoopCompleted: _handleVideoLoopCompleted,
          onPlaybackSwipe: widget.onPlaybackSwipe,
          shouldPortraitExpand: fillsViewport,
          letterboxAlignment: letterboxAlignment,
          canAutoPlay: _canAutoPlayVideo,
          videoBuilder: (context, child, index, controller) {
            if (index < 0 || index >= widget.videos.length) {
              return const SizedBox.shrink();
            }
            final video = widget.videos[index];
            final aspectRatio = backdropAspectRatio(video.width, video.height);
            return VideoTileTransitionTarget(
              // The loading layer above is the same widget type, and goes at
              // the first frame: unkeyed, the page would hand its element to
              // this layer and rebuild the player from scratch.
              key: const ValueKey('video-layer'),
              videoId: video.id,
              aspectRatio: aspectRatio,
              coversViewport: videoCoversFeedViewport(
                aspectRatio: aspectRatio,
                shouldPortraitExpand: fillsViewport,
              ),
              showsVideo: true,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // The loading layer owns the backdrop until the first
                  // frame, including when a source failure gates its poster.
                  if (stageStyle != null) ...[
                    if (controller?.state.isFirstFrameRendered ?? false)
                      FeedStageBackdrop(video: video),
                  ] else
                    _LetterboxBackdrop(
                      video: video,
                      shouldPortraitExpand: fillsViewport,
                    ),
                  if (stageStyle != null)
                    FeedStageVideoFrame(
                      style: stageStyle,
                      aspectRatio: aspectRatio,
                      showScrim: true,
                      progressBar: controller == null
                          ? null
                          : FeedStageProgressBar(controller: controller),
                      child: child,
                    )
                  else
                    child,
                ],
              ),
            );
          },
          loadingBuilder:
              (
                context,
                index, {
                required bool isSquare,
                required bool hasSourceFailure,
              }) {
                if (index < 0 || index >= widget.videos.length) {
                  return const SizedBox.shrink();
                }
                final video = widget.videos[index];
                final aspectRatio = backdropAspectRatio(
                  video.width,
                  video.height,
                );
                return VideoTileTransitionTarget(
                  key: const ValueKey('loading-layer'),
                  videoId: video.id,
                  aspectRatio: aspectRatio,
                  coversViewport: videoCoversFeedViewport(
                    aspectRatio: aspectRatio,
                    shouldPortraitExpand: fillsViewport,
                  ),
                  child: _FeedLoadingOrRestrictedOverlay(
                    stageStyle: stageStyle,
                    video: video,
                    index: index,
                    feedMode: widget.contextTitle,
                    // The feed only knows a video is square once its player
                    // has read the stream. Until then the dimension tags
                    // already say so, and the poster must sit where the
                    // video will, rather than fill the screen and jump into
                    // its band on first frame.
                    isSquare: isSquare || aspectRatio == 1,
                    shouldPortraitExpand: fillsViewport,
                    hasSourceFailure: hasSourceFailure,
                    onSkip: () => _skipPooledVideoAt(index),
                  ),
                );
              },
          errorBuilder: (context, index, onRetry, errorType) {
            if (index < 0 || index >= widget.videos.length) {
              return const SizedBox.shrink();
            }
            final video = widget.videos[index];
            final cubit = context.read<VideoPlaybackStatusCubit>();

            // Dedupe at the call site so `errorBuilder` rebuilds don't
            // schedule a post-frame callback every frame. See
            // _lastReportedError doc above.
            if (_lastReportedError[video.id] != errorType) {
              _lastReportedError[video.id] = errorType;
              // Capture the status eagerly so the post-frame callback doesn't
              // walk the ancestor tree on a potentially-deactivated element.
              final playbackStatus = playbackStatusFromError(
                errorType,
                isModerationSource:
                    VideoModerationStatusService.shouldCheckModeration(
                      video.videoUrl,
                    ),
              );
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                cubit.report(video.id, playbackStatus);
              });
            }
            // Mirror the BoxFit logic of VideoLoadingPlaceholder /
            // VideoItemWidget so the error thumbnail respects the same
            // square / portrait-expand rules as the live video.
            final width = video.width;
            final height = video.height;
            final isSquare = width != null && height != null && width == height;
            return VerifyingAwareVideoErrorOverlay(
              stageStyle: stageStyle,
              video: video,
              index: index,
              resolveSha256: VideoModerationStatusService.resolveSha256,
              onRetry: () {
                _failedSeriesEpisodeIds.clear();
                _lastReportedError.remove(video.id);
                cubit.report(video.id, PlaybackStatus.ready);
                onRetry();
              },
              onSkip: () => _skipPooledVideoAt(index),
              retryPlayback: (httpHeaders) =>
                  _retryPooledVideoAt(index, httpHeaders),
              errorType: errorType,
              shouldPortraitExpand: fillsViewport,
              isSquare: isSquare,
            );
          },
          overlayBuilder:
              (context, index, controller, {required bool isActive}) {
                if (index < 0 || index >= widget.videos.length) {
                  return const SizedBox.shrink();
                }
                final video = widget.videos[index];
                return BlocProvider(
                  key: ValueKey((video.id, videosRepository)),
                  create: (_) => VideoLoopsCubit(
                    video: video,
                    videosRepository: videosRepository,
                  ),
                  child: Builder(
                    builder: (context) => DivineVideoMetricsTracker(
                      loopCounts: context.read<VideoLoopsCubit>(),
                      video: video,
                      controller: controller,
                      isActive: isActive,
                      isFeedVisible: isFeedActive,
                      position: index,
                      trafficSource: _trafficSourceFor(video),
                      fromMessage: video.feedDedupKey == widget.messageVideoKey,
                      sourceDetail: widget.sourceDetail,
                      child: _Overlay(
                        isAddYoursSeries: widget.isAddYoursSeries,
                        controller: controller,
                        video: video,
                        index: index,
                        isActive: isActive,
                        isFeedActive: isFeedActive,
                        contextTitle: widget.contextTitle,
                        contentWarningRevealed: _revealedContentWarningVideoIds
                            .contains(
                              video.id,
                            ),
                        onContentWarningRevealed: () =>
                            _revealContentWarning(video.id),
                        loopCompletions: _loopCompletions.stream
                            .where((loopedIndex) => loopedIndex == index)
                            .map((_) {}),
                        onSuppressAutoAdvance:
                            _suppressAutoAdvanceForInteraction,
                        onResumePlayback: _resumeFromPlaybackTap,
                        onPauseExplicitPlayback: _pauseFromPlaybackTap,
                        onSkipToNextVideo: () => _skipPooledVideoAt(index),
                        onAutomaticSkipToNextVideo: () =>
                            _skipAfterPlaybackFailure(index, video.id),
                        replaceInPlaceOnAdvance: widget.replaceInPlaceOnAdvance,
                        shouldPortraitExpand: fillsViewport,
                        showTopScrim: widget.showTopScrim,
                        confirmUnavailableMedia: widget.confirmUnavailableMedia,
                        playbackToggles: _playbackToggles,
                        stageStyle: stageStyle,
                      ),
                    ),
                  ),
                );
              },
        ),
      ),
    );
    return NotificationListener<ScrollNotification>(
      onNotification: _onEndSwipe,
      // The posters and sticker buttons below sit where the player does.
      child: FeedLetterboxAlignment(
        alignment: letterboxAlignment,
        child: feed,
      ),
    );
  }
}

class _Overlay extends ConsumerStatefulWidget {
  const _Overlay({
    required this.contextTitle,
    required this.controller,
    required this.video,
    required this.index,
    required this.isActive,
    required this.isFeedActive,
    required this.contentWarningRevealed,
    required this.onContentWarningRevealed,
    required this.onSkipToNextVideo,
    required this.onAutomaticSkipToNextVideo,
    required this.shouldPortraitExpand,
    required this.showTopScrim,
    required this.confirmUnavailableMedia,
    required this.loopCompletions,
    required this.playbackToggles,
    required this.onResumePlayback,
    required this.onPauseExplicitPlayback,
    this.onSuppressAutoAdvance,
    this.isAddYoursSeries = false,
    this.stageStyle,
    this.replaceInPlaceOnAdvance = false,
  });

  /// See [FeedVideos.stageStyle].
  final FeedStageStyle? stageStyle;

  final String? contextTitle;

  /// See [VideoStickerTapAreas.isAddYoursSeries].
  final bool isAddYoursSeries;

  /// See [FeedVideos.replaceInPlaceOnAdvance].
  final bool replaceInPlaceOnAdvance;
  final DivineVideoPlayerController? controller;

  /// Whether the feed fills the item with a video that is not square, which
  /// decides where on the item the video's stickers stand.
  final bool shouldPortraitExpand;

  /// See [FeedVideos.showTopScrim].
  final bool showTopScrim;

  /// See [FeedVideos.confirmUnavailableMedia].
  final bool confirmUnavailableMedia;
  final VideoEvent video;
  final int index;

  /// Whether this item is the current page of the feed.
  final bool isActive;

  /// Whether the feed itself may play: the home tab is current, no route or
  /// overlay covers it, and the app is foregrounded. A paused player while
  /// this is `false` is a temporary pause that resumes on its own, so the
  /// paused affordance stays hidden.
  final bool isFeedActive;

  /// Whether the user already dismissed this video's content warning.
  /// Owned by [FeedVideosState] so the autoplay gate can read it too.
  final bool contentWarningRevealed;

  /// Called when the user taps "View Anyway" on the content warning.
  final VoidCallback onContentWarningRevealed;

  final VoidCallback onSkipToNextVideo;
  final VoidCallback onAutomaticSkipToNextVideo;

  /// Fires each time this item's video finishes a loop.
  final Stream<void> loopCompletions;

  final VoidCallback? onSuppressAutoAdvance;

  /// Lifts Auto suppression and returns whether the feed has already resumed
  /// the player for this explicit play request. Pass `explicitPlayHost` when
  /// the player waits for the viewer's Play, so the feed starts it.
  final bool Function({required bool explicitPlayHost}) onResumePlayback;

  /// Pauses through the feed when the player waits for the viewer's Play.
  final VoidCallback onPauseExplicitPlayback;

  /// Where this item offers its play/pause to the Space key while it shows a
  /// player that a tap would play or pause.
  final _PlaybackToggles playbackToggles;

  @override
  ConsumerState<_Overlay> createState() => __OverlayState();
}

sealed class _OverlayMode {
  const _OverlayMode();
}

class _OverlayForbiddenMode extends _OverlayMode {
  const _OverlayForbiddenMode();
}

class _OverlayAgeRestrictedMode extends _OverlayMode {
  const _OverlayAgeRestrictedMode();
}

class _OverlayUnavailableMode extends _OverlayMode {
  const _OverlayUnavailableMode();
}

/// Retries [index] on [feedState] and reports the error the player classified
/// afterwards, so the age-gate retry can tell a 401 or 404 apart from a
/// transient playback failure. #6253
Future<PooledRetryOutcome> _retryFeedItem(
  InfiniteVideoFeedState? feedState,
  int index,
  Map<String, String> httpHeaders,
) async {
  if (feedState == null) {
    return (status: VideoRetryResult.notAttempted, errorType: null);
  }
  final status = await feedState.retryAt(index, httpHeaders: httpHeaders);
  return (
    status: status,
    errorType: status == VideoRetryResult.failed
        ? feedState.errorTypeAt(index)
        : null,
  );
}

class _OverlayContentWarningMode extends _OverlayMode {
  const _OverlayContentWarningMode(this.labels);

  final List<String> labels;
}

class _OverlayInteractiveMode extends _OverlayMode {
  const _OverlayInteractiveMode({required this.isReady});

  final bool isReady;
}

class __OverlayState extends ConsumerState<_Overlay> {
  final _heartTrigger = ValueNotifier<HeartTrigger?>(null);
  int _heartTriggerId = 0;
  InfiniteVideoFeedState? _feedState;
  ValueListenable<double>? _pagePositionListenable;

  /// Page-scoped immersive state, cached so [dispose] can lower the flag
  /// without reaching through a deactivated [BuildContext].
  FeedImmersiveCubit? _immersiveCubit;

  /// Tracks safety transitions, not rebuilds: once a warning has been shown,
  /// the viewer can deliberately hide the controls again on that video.
  (String, bool)? _activeSafetySurface;

  /// Whether *this* item raised the immersive flag. Guards enter/exit so an
  /// unrelated pointer can't clear a hold we never started.
  bool _isHoldingForImmersive = false;

  /// The player this item paused when a hold began, or `null` when no hold
  /// pause is in effect. Only a pause the hold made is undone on release, and
  /// only on that same player, so a video the viewer paused stays paused and a
  /// recycled controller is never resumed for a video it no longer shows.
  ///
  /// Listenable so the paused-playback affordance can stand down for it: the
  /// hold undoes this pause itself, so a play button over it, or a pause
  /// flash as it ends, would contradict the gesture.
  final _pausedForHold = ValueNotifier<DivineVideoPlayerController?>(null);
  int? _holdPlaybackEpoch;

  /// Pointers currently down over this item, with each one's latest local
  /// position. The peek ends only when the last one lifts, so an incidental
  /// second finger (a resting thumb, a pinch attempt) can't restore the chrome
  /// while the hold finger is still down; the positions measure a pinch.
  final Map<int, Offset> _immersivePointers = <int, Offset>{};

  /// Separation between the two pinch fingers when the second one landed, in
  /// logical pixels. `null` until at least two pointers are down, and again
  /// once the pinch has toggled the pin so one continuous pinch cannot fire
  /// repeatedly. A pinch is measured against this so only a real spread or
  /// squeeze toggles the pin, not the incidental placement of two fingers.
  double? _pinchBaselineDistance;

  /// Whether the touch in progress, or the one that just ended, ever had two
  /// fingers down. A tap recognizer follows its first finger through a second
  /// one landing, so a pinch whose first finger stayed inside touch slop still
  /// ends as a tap; that tap must not act on the pin, playback or a like.
  bool _touchWasMultiTouch = false;

  /// How far the pinch fingers must spread or squeeze from their landing
  /// separation before the pin toggles. Large enough to ignore a two-finger
  /// scroll settling, small enough to feel deliberate.
  static const double _pinchToggleDistance = 64;

  StreamSubscription<bool>? _controllerReadySubscription;

  static bool _isControllerInteractiveReady(
    DivineVideoPlayerController? controller, [
    DivineVideoPlayerState? state,
  ]) {
    if (controller == null) return false;
    final current = state ?? controller.state;
    if (current.hasError) return false;
    if (current.isFirstFrameRendered) return true;
    return controller.requiresExplicitPlayback &&
        controller.isInitialized &&
        (current.status.isReady ||
            current.status.isPaused ||
            current.status.isCompleted);
  }

  void _syncControllerReadySubscription() {
    unawaited(_controllerReadySubscription?.cancel());
    _controllerReadySubscription = null;
    final controller = widget.controller;
    if (controller == null || !controller.requiresExplicitPlayback) return;
    var lastReady = _isControllerInteractiveReady(controller);
    _controllerReadySubscription = controller.stateStream
        .map((state) => _isControllerInteractiveReady(controller, state))
        .distinct()
        .listen((ready) {
          if (!mounted || ready == lastReady) return;
          lastReady = ready;
          setState(() {});
        });
  }

  @override
  void initState() {
    super.initState();
    _prefetchCommunityLabels();
    _syncControllerReadySubscription();
  }

  @override
  void didUpdateWidget(covariant _Overlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller) ||
        (_controllerReadySubscription != null) !=
            (widget.controller?.requiresExplicitPlayback ?? false)) {
      _syncControllerReadySubscription();
    }
    if (oldWidget.video.id != widget.video.id) {
      _prefetchCommunityLabels();
      // A hold's pause belongs to this video; the pin belongs to the feed.
      _pausedForHold.value = null;
    }
    if (oldWidget.isActive && !widget.isActive) {
      // The feed pauses an inactive item on its own; releasing the hold must
      // not start it again off-screen.
      _pausedForHold.value = null;
    }
  }

  // Bounded to feed items that actually mount, so this only queries community
  // labels for videos the viewer is near. Idempotent inside the service.
  // Gated on the kill-switch: with the flag off nothing is fetched, so the
  // cache stays empty and neither the overlay nor the autoplay gate react.
  void _prefetchCommunityLabels() {
    final flagEnabled = ref.read(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    if (!flagEnabled) return;
    unawaited(
      ref.read(communityContentLabelServiceProvider).prefetch(widget.video),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _feedState = context.findAncestorStateOfType<InfiniteVideoFeedState>();
    _pagePositionListenable = _feedState?.pagePositionListenable;
    _immersiveCubit = context.read<FeedImmersiveCubit?>();
  }

  @override
  void dispose() {
    unawaited(_controllerReadySubscription?.cancel());
    _controllerReadySubscription = null;
    // An item can be torn down mid-hold (feed rebuild, route replacement).
    // Release its hold while preserving the feed-owned pin.
    _pausedForHold.value = null;
    _exitImmersive();
    // [didUpdateWidget] re-points this State at a different video, so the
    // pointers must not outlive the item that filled them.
    _immersivePointers.clear();
    _heartTrigger.dispose();
    _pausedForHold.dispose();
    super.dispose();
  }

  /// Hides the chrome for as long as the viewer keeps their finger down.
  void _enterImmersive() {
    final cubit = _immersiveCubit;
    if (cubit == null || cubit.isClosed || _isHoldingForImmersive) return;
    _isHoldingForImmersive = true;
    // Confirms the hold registered — the gesture has no other affordance.
    unawaited(HapticService.immersiveModeFeedback());
    cubit.enter();
    _pauseForHold();
  }

  /// Freezes the frame the hold is peeking at, if the video was playing.
  ///
  /// Buffering counts as playing, as it does for a tap: the viewer did not
  /// pause it, so it must come back on release.
  void _pauseForHold() {
    final controller = widget.controller;
    if (controller == null) return;
    if (resolvePlayerTapAction(controller.state.status) !=
        PlayerTapAction.pause) {
      return;
    }
    // A focus loss and return can both land before the next build.
    _holdPlaybackEpoch = controller.requiresExplicitPlayback
        ? ref.read(playbackRequestEpochProvider)
        : null;
    _pausedForHold.value = controller;
    runDetached(
      controller.pause(),
      'pause video for hold',
      logName: 'FeedVideos',
      category: LogCategory.ui,
    );
  }

  /// Resumes the player [_pauseForHold] paused, provided it still belongs to
  /// this visible item.
  void _resumeAfterHold() {
    final controller = _pausedForHold.value;
    _pausedForHold.value = null;
    if (controller == null || !mounted) return;
    if (controller != widget.controller) return;
    if (_holdPlaybackEpoch != null &&
        _holdPlaybackEpoch != ref.read(playbackRequestEpochProvider)) {
      return;
    }
    if (!widget.isActive ||
        !widget.isFeedActive ||
        !ref.read(playbackEligibleProvider)) {
      return;
    }
    // A warning that arrived during the hold keeps the video paused.
    if (_isContentWarningBlocking) return;
    runDetached(
      controller.play(),
      'resume video after hold',
      logName: 'FeedVideos',
      category: LogCategory.ui,
    );
  }

  /// Drops a lifted/cancelled pointer, resets any in-progress pinch once the
  /// gesture is no longer multi-touch, and, with none left, ends the hold.
  ///
  /// Driven off the raw [Listener] rather than the gesture callbacks.
  /// `LongPressGestureRecognizer` does not report `onLongPressEnd` for a
  /// pointer cancelled after the press was accepted (`onLongPressCancel`
  /// does fire), and neither callback can distinguish an incidental second
  /// finger lifting from the hold finger lifting — only counting pointers
  /// can. Flutter still delivers the terminal event to the down-time hit
  /// path even after the [Listener] has unmounted (a mode flip mid-hold),
  /// so this stays the reliable exit.
  void _handleImmersivePointerEnd(int pointer) {
    _immersivePointers.remove(pointer);
    if (_immersivePointers.length < 2) {
      _pinchBaselineDistance = null;
    } else if (_pinchBaselineDistance != null) {
      // A third finger was down, so the measured pair may now be a different
      // one. Re-measure from here rather than compare against the old pair.
      _pinchBaselineDistance = _pinchDistance();
    }
    if (_immersivePointers.isEmpty) _exitImmersive();
  }

  /// Records a down pointer and seeds the pinch baseline once two are down.
  void _handleImmersivePointerDown(PointerDownEvent event) {
    // No pointers means nothing is down, so any hold this item still believes
    // it owns is stale — its terminal event was lost (a touch dropped on
    // backgrounding, a platform view taking over). Without this the item could
    // never peek again.
    if (_immersivePointers.isEmpty) {
      _touchWasMultiTouch = false;
      _exitImmersive();
    }
    _immersivePointers[event.pointer] = event.localPosition;
    if (_immersivePointers.length > 1) _touchWasMultiTouch = true;
    if (_immersivePointers.length == 2) {
      _pinchBaselineDistance = _pinchDistance();
    }
  }

  /// Tracks pointer movement and toggles the pin when a two-finger pinch
  /// spreads or squeezes past [_pinchToggleDistance].
  ///
  /// Measured from the landing separation, not an absolute distance, so a
  /// two-finger scroll whose fingers drift keeps roughly the same separation
  /// and never trips it. Only the first crossing per gesture toggles; the next
  /// pair of fingers is measured afresh.
  void _handleImmersivePointerMove(PointerMoveEvent event) {
    if (!_immersivePointers.containsKey(event.pointer)) return;
    _immersivePointers[event.pointer] = event.localPosition;
    final baseline = _pinchBaselineDistance;
    // Ignore leftover fingers on an item the viewer has already swiped away.
    if (baseline == null || !widget.isActive) return;
    if ((_pinchDistance() - baseline).abs() < _pinchToggleDistance) return;
    _pinchBaselineDistance = null;
    _togglePinnedImmersive();
  }

  /// Separation between the first two down pointers, in logical pixels.
  double _pinchDistance() {
    final points = _immersivePointers.values.toList(growable: false);
    return (points[0] - points[1]).distance;
  }

  /// Toggles the persistent pin. A second pinch restores the chrome, as does
  /// tapping the video.
  void _togglePinnedImmersive() {
    final cubit = _immersiveCubit;
    if (cubit == null || cubit.isClosed) return;
    if (cubit.state.isPinned) {
      cubit.unpin();
      return;
    }
    // Confirms the pinch registered — the gesture has no other affordance.
    unawaited(HapticService.immersiveModeFeedback());
    cubit.pin();
  }

  /// Restores the feed's chrome by clearing the pin, either because the viewer
  /// undid it or because the active video carries a warning or moderation
  /// overlay the pin must not hide.
  void _clearPinnedImmersive() {
    final cubit = _immersiveCubit;
    if (cubit == null || cubit.isClosed) return;
    cubit.unpin();
  }

  /// Ends a hold, which brings the chrome back unless a pin keeps it hidden.
  /// Idempotent — the no-op guard lets [dispose] and the last-pointer-up path
  /// both call it unconditionally.
  void _exitImmersive() {
    if (!_isHoldingForImmersive) return;
    _isHoldingForImmersive = false;
    _resumeAfterHold();
    final cubit = _immersiveCubit;
    if (cubit == null || cubit.isClosed) return;
    cubit.exit();
  }

  // Single definition of "what counts as warned" for this overlay: the
  // video's own warn labels plus crossed-threshold community labels. Call
  // sites pass the service via ref.watch (build) or ref.read (handlers).
  // The community half is gated on the kill-switch so a cached warning stops
  // blurring the moment the flag flips off (build watches the same flag).
  List<String> _effectiveWarnLabels(CommunityContentLabelService service) {
    if (!ref.read(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    )) {
      return widget.video.warnLabels;
    }
    return <String>{
      ...widget.video.warnLabels,
      ...service.warnLabelsFor(widget.video),
    }.toList();
  }

  /// Whether a warning the viewer has not tapped past covers the video.
  bool get _isContentWarningBlocking =>
      shouldShowContentWarningOverlay(
        contentWarningLabels: widget.video.contentWarningLabels,
        warnLabels: _effectiveWarnLabels(
          ref.read(communityContentLabelServiceProvider),
        ),
      ) &&
      !widget.contentWarningRevealed;

  void _handleDoubleTapLike(
    BuildContext context,
    TapDownDetails details, {
    required bool isOwnVideo,
  }) {
    // Fires while the previous touch's flag is still set, so a tap that lands
    // within the double-tap window of a pinch cannot read as a double tap.
    if (_touchWasMultiTouch) return;
    final bloc = context.read<VideoInteractionsBloc>();
    final action = resolveDoubleTapLikeAction(
      isOwnVideo: isOwnVideo,
      contentWarningBlocking: _isContentWarningBlocking,
      alreadyLiked: bloc.state.isLiked,
    );

    if (action == DoubleTapLikeAction.ignore) return;

    if (action == DoubleTapLikeAction.likeAndAnimate) {
      bloc.add(const VideoInteractionsLikeToggled());
    }

    // Show heart animation at tap position (also when already liked).
    _heartTrigger.value = (
      offset: details.localPosition,
      id: ++_heartTriggerId,
    );
  }

  /// Restores pinned chrome on a tap while the player cannot yet play or pause.
  void _handleRestoreTap() {
    if (_touchWasMultiTouch) return;
    _clearPinnedImmersive();
  }

  void _handlePlayerTap() {
    if (_touchWasMultiTouch) return;
    // A tap while pinned restores the chrome instead of toggling playback.
    // Otherwise the first tap after a pinch both un-hid the controls and
    // paused the video, so the viewer could not bring the UI back without
    // also changing playback — the exit gesture has to be the tap alone.
    if (_immersiveCubit?.state.isPinned ?? false) {
      _clearPinnedImmersive();
      return;
    }
    _togglePlayback();
  }

  /// Plays or pauses this item's video, for a tap on it or the Space key.
  void _togglePlayback() {
    final controller = widget.controller;
    if (controller == null ||
        !widget.isActive ||
        !widget.isFeedActive ||
        !ref.read(playbackEligibleProvider)) {
      return;
    }
    switch (resolvePlayerTapAction(controller.state.status)) {
      // Pausing suppresses Auto so it cannot advance out from under a paused
      // frame; resuming lifts that suppression, because a tap to play is a
      // request to keep watching. Suppressing on both taps latched Auto off
      // after a pause and nothing lifted it until the next swipe.
      case PlayerTapAction.play:
        if (widget.onResumePlayback(
          explicitPlayHost: controller.requiresExplicitPlayback,
        )) {
          return;
        }
        runDetached(
          controller.play(),
          'resume video playback',
          logName: 'FeedVideos',
          category: LogCategory.ui,
        );
      case PlayerTapAction.pause:
        widget.onSuppressAutoAdvance?.call();
        if (controller.requiresExplicitPlayback) {
          widget.onPauseExplicitPlayback();
          return;
        }
        runDetached(
          controller.pause(),
          'pause video playback',
          logName: 'FeedVideos',
          category: LogCategory.ui,
        );
    }
  }

  /// Advances the feed to the next page via the cached
  /// [InfiniteVideoFeedState] reference.
  void _skipToNextVideo() {
    widget.onSkipToNextVideo();
  }

  /// Triggers age verification and retries playback with viewer auth.
  Future<void> _verifyAgeForVideo() async {
    await retryAgeRestrictedPooledVideo(
      context: context,
      ref: ref,
      video: widget.video,
      index: widget.index,
      resolveSha256: VideoModerationStatusService.resolveSha256,
      retryPlayback: (httpHeaders) =>
          _retryFeedItem(_feedState, widget.index, httpHeaders),
    );
  }

  _OverlayMode _resolveOverlayMode({
    required PlaybackStatus playbackStatus,
    required List<String> overlayLabels,
    required bool showContentWarningOverlay,
    required bool isReady,
  }) {
    return switch (playbackStatus) {
      PlaybackStatus.forbidden => const _OverlayForbiddenMode(),
      PlaybackStatus.ageRestricted => const _OverlayAgeRestrictedMode(),
      PlaybackStatus.unavailable => const _OverlayUnavailableMode(),
      _ =>
        showContentWarningOverlay && !widget.contentWarningRevealed
            ? _OverlayContentWarningMode(overlayLabels)
            : _OverlayInteractiveMode(isReady: isReady),
    };
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final pagePositionListenable = _pagePositionListenable;

    // Keep the BlocProvider keyed by repository identities. #3503.
    final likesRepository = ref.watch(likesRepositoryProvider);
    final commentsRepository = ref.watch(commentsRepositoryProvider);
    final repostsRepository = ref.watch(repostsRepositoryProvider);
    final addressableId = video.addressableId;

    final currentUserPubkey = ref.watch(
      authServiceProvider.select((service) => service.currentPublicKeyHex),
    );
    final isOwnVideo =
        currentUserPubkey != null && currentUserPubkey == widget.video.pubkey;

    // Subscribe only to `isEffectivelyActive` — the single Auto flag this
    // overlay reads — so unrelated cubit changes don't rebuild every visible
    // feed item while scrolling.
    final autoEffectivelyActive = context.select(
      (FeedAutoAdvanceCubit cubit) => cubit.state.isEffectivelyActive,
    );

    // Nullable: surfaces without the app-wide cubit (tests, isolated
    // previews) simply have reactions off.
    final reactionsEnabled = context.select<FeedReactionsCubit?, bool>(
      (cubit) => cubit?.state ?? false,
    );

    // Whether Auto may skip past this item when its video breaks: not in
    // reactions mode, which holds the viewer on each video, and not under
    // reduced motion when the skip would swipe between pages.
    final autoAdvanceAvailable =
        (widget.replaceInPlaceOnAdvance ||
            !MediaQuery.disableAnimationsOf(context)) &&
        !reactionsEnabled;

    // The comments beside the desktop stage hold the viewer on this video:
    // the next one would replace them with its own and drop a comment being
    // written. The compact feed can have the same panel hidden offstage.
    final commentsHoldViewer =
        context.select<DesktopStageCubit?, bool>(
          (cubit) => cubit?.state.tab == DesktopStageTab.comments,
        ) ||
        (SuspendedDesktopStage.maybeOf(context)?.holdsViewer ?? false);

    // Watch the kill-switch so the blur re-evaluates on a flip, and start
    // prefetching if it flips on for an already-mounted overlay (initState's
    // prefetch is a no-op while the flag is off). #5720 M3.
    ref.watch(isFeatureEnabledProvider(FeatureFlag.communityContentWarnings));
    ref.listen(isFeatureEnabledProvider(FeatureFlag.communityContentWarnings), (
      previous,
      next,
    ) {
      if (next && previous != true) {
        _prefetchCommunityLabels();
      }
    });

    // Merge community-suggested warnings (#4771) into the creator/trusted
    // warn labels so a crossed-threshold community label drives the same
    // blur overlay. Advisory only; the service returns an empty set until
    // its background prefetch resolves.
    final effectiveWarnLabels = _effectiveWarnLabels(
      ref.watch(communityContentLabelServiceProvider),
    );

    final overlayLabels = contentWarningOverlayLabels(
      contentWarningLabels: video.contentWarningLabels,
      warnLabels: effectiveWarnLabels,
    );
    final showContentWarningOverlay = shouldShowContentWarningOverlay(
      contentWarningLabels: video.contentWarningLabels,
      warnLabels: effectiveWarnLabels,
    );

    final effectiveAutoActive = autoAdvanceAvailable && autoEffectivelyActive;

    // Guard that HEAD-confirms a 404 and requires a terminal moderation verdict
    // before marking the item broken so the home feed can skip past + prune
    // dead imported-Vine media. Null until its one-time tracker init resolves,
    // or disabled when the enclosing surface (e.g. fullscreen) owns
    // confirmation directly. See #5953 / #6251.
    final deadMediaGuard = widget.confirmUnavailableMedia
        ? ref.watch(deadMediaFeedGuardProvider).asData?.value
        : null;

    final playbackStatus = context.select(
      (VideoPlaybackStatusCubit cubit) =>
          cubit.state.displayStatusFor(video.id),
    );
    final isVerifyingAge = context.select(
      (VideoPlaybackStatusCubit cubit) => cubit.state.isVerifying(video.id),
    );
    final isReady = _isControllerInteractiveReady(widget.controller);
    final mode = _resolveOverlayMode(
      playbackStatus: playbackStatus,
      overlayLabels: overlayLabels,
      showContentWarningOverlay: showContentWarningOverlay,
      isReady: isReady,
    );

    final effectiveBadgeLabels = ref.watch(
      effectiveVideoBadgeLabelsProvider(video),
    );
    final isServerAgeRestricted = context.select(
      (VideoPlaybackStatusCubit cubit) =>
          cubit.state.hasViewerAuthAuthorized(video.id),
    );

    // A pin carried from another video must not hide its warning/NSFW badge or
    // leave Report hidden after revealing a warning. Off-screen prefetched
    // items must not change the current video's chrome preference.
    final safetySurface =
        widget.isActive &&
            (video.hasContentWarning ||
                effectiveWarnLabels.isNotEmpty ||
                hasNsfwLabels(effectiveBadgeLabels) ||
                isServerAgeRestricted ||
                mode is! _OverlayInteractiveMode)
        ? (video.id, mode is! _OverlayInteractiveMode)
        : null;
    if (_activeSafetySurface != safetySurface) {
      _activeSafetySurface = safetySurface;
      if (safetySurface != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _activeSafetySurface != safetySurface) return;
          _clearPinnedImmersive();
        });
      }
    }

    switch (mode) {
      case _OverlayForbiddenMode() ||
          _OverlayAgeRestrictedMode() ||
          _OverlayUnavailableMode():
        return VideoTileTransitionTarget.safetyOverlay(
          videoId: video.id,
          isActive: widget.isActive,
          child: ModeratedContentOverlay(
            status: playbackStatus,
            onSkip: _skipToNextVideo,
            onVerifyAge:
                mode is _OverlayAgeRestrictedMode && !usesWebOnlyNsfwControls
                ? _verifyAgeForVideo
                : null,
            allowWebOnlyAgeGate: usesWebOnlyNsfwControls,
            isVerifying: isVerifyingAge,
          ),
        );
      case _OverlayContentWarningMode(:final labels):
        final hideableLabels = contentWarningOverlayLabels(
          contentWarningLabels: video.contentWarningLabels,
          warnLabels: video.warnLabels,
        );
        final canHideSimilar =
            !usesWebOnlyNsfwControls ||
            hideableLabels.any((label) => !isNsfwContentLabel(label));
        return VideoTileTransitionTarget.safetyOverlay(
          videoId: video.id,
          isActive: widget.isActive,
          child: ContentWarningBlurOverlay(
            // Display uses the merged (creator + community) labels so the
            // overlay names every warning. Hide-similar must persist ONLY the
            // creator/trusted labels: an unverified community-only warning
            // must never become a persisted global hide (#4771 warn-only v1).
            labels: labels,
            onReveal: widget.onContentWarningRevealed,
            onHideSimilar: canHideSimilar
                ? () {
                    runDetached(
                      hideContentWarningsLikeThese(
                        context: context,
                        ref: ref,
                        labels: hideableLabels,
                      ),
                      'hide similar content warnings',
                      logName: 'FeedVideos',
                      category: LogCategory.ui,
                    );
                  }
                : null,
          ),
        );
      case _OverlayInteractiveMode(isReady: final interactiveReady):
        final requiresExplicitPlayback =
            widget.controller?.requiresExplicitPlayback ?? false;
        return FeedAutoAdvancePastErrorListener(
          videoId: video.id,
          isActive: widget.isActive,
          isAutoAdvanceActive: effectiveAutoActive,
          holdsViewer:
              commentsHoldViewer ||
              (widget.replaceInPlaceOnAdvance &&
                  context.select(
                    (FeedAutoAdvanceCubit cubit) =>
                        cubit.state.settingsMenuOpen,
                  )),
          onSkipBrokenVideo: widget.onAutomaticSkipToNextVideo,
          confirmAndMarkMissing: deadMediaGuard == null
              ? null
              : () => deadMediaGuard.confirmAndMarkMissing(
                  videoId: video.id,
                  videoUrl: video.videoUrl,
                  explicitSha256: video.sha256,
                ),
          child: BlocProvider<VideoInteractionsBloc>(
            key: videoInteractionsBlocKey(
              likesRepository: likesRepository,
              commentsRepository: commentsRepository,
              repostsRepository: repostsRepository,
              video: video,
            ),
            create: (_) {
              final nostrService = ref.read(nostrServiceProvider);
              return VideoInteractionsBloc(
                  eventId: video.id,
                  authorPubkey: video.pubkey,
                  likesRepository: likesRepository,
                  commentsRepository: commentsRepository,
                  repostsRepository: repostsRepository,
                  addressableId: addressableId,
                  eventKind: video.eventKind,
                  initialLikeCount: liveLikeCountSeed(video),
                  archivedLikeCount: video.originalLikes,
                  initialCommentCount: liveCommentCountSeed(video),
                  initialRepostCount: liveRepostCountSeed(video),
                  consumptionAnalytics: ref.read(
                    consumptionAnalyticsTrackerProvider,
                  ),
                  isRelayReady: () =>
                      nostrService.isInitialized &&
                      nostrService.connectedRelayCount > 0,
                  relayReadyStream: () => nostrService.relayStatusStream.map(
                    (statuses) =>
                        statuses.values.any((status) => status.isConnected),
                  ),
                )
                ..add(const VideoInteractionsSubscriptionRequested())
                ..add(const VideoInteractionsFetchRequested());
            },
            child: VideoInteractionsServerCountsSync(
              video: video,
              child: VideoInteractionsRestrictionListener(
                child: Builder(
                  builder: (context) {
                    // The chrome layers are SIBLINGS above the gesture surface,
                    // never descendants of it. As descendants, any press held
                    // past the hold delay (`kFeedHoldToPeekDelay`) anywhere on
                    // the action rail was claimed by the video's long-press: the
                    // rail's own tap recognizer only accepts on pointer-up, so it
                    // lost the arena, and Report/More/Share swallowed the tap and
                    // faded out under the viewer's finger. Keeping them siblings
                    // lets an opaque button win the hit test outright, so the
                    // peek never sees that pointer.
                    //
                    // The player's label and hint live on the gesture surface
                    // below, not on a wrapper here: a node with no tap action
                    // cannot name the one a screen reader activates.
                    // On the desktop stage the layers that follow the video
                    // keep to its inset frame; elsewhere they fill the page.
                    final stageStyle = widget.stageStyle;
                    final stageInsets =
                        stageStyle?.videoInsets ?? EdgeInsets.zero;
                    // Tells the desktop stage, when there is one above, which
                    // video shows, so the panel beside it follows.
                    return DesktopStageItemReporter(
                      video: video,
                      isActive: widget.isActive,
                      child: FeedTopCommentHost(
                        enabled: reactionsEnabled && widget.isActive,
                        video: video,
                        loopCompletions: widget.loopCompletions,
                        child: Stack(
                          children: [
                            // The raw [Listener] owns immersive mode's release: it
                            // counts the pointers over the item and exits once the
                            // last lifts. `onLongPressEnd` alone would not do —
                            // it does not fire for a pointer cancelled after the
                            // press was accepted (`onLongPressCancel` does), and
                            // neither callback can tell an incidental second finger
                            // lifting from the hold finger lifting. A Listener also
                            // sits outside the gesture arena, so it can't steal the
                            // press.
                            Positioned.fill(
                              child: Listener(
                                // Must match the translucent child below: with
                                // `deferToChild` a press on empty video area never
                                // adds this Listener to the hit-test path (the
                                // translucent GestureDetector adds itself but
                                // still reports a miss), so the pointer events
                                // would never arrive.
                                behavior: HitTestBehavior.translucent,
                                // The raw pointer stream also owns the pinch that
                                // toggles the persistent pin. A
                                // ScaleGestureRecognizer would join the gesture
                                // arena and compete with the PageView's vertical
                                // drag, breaking feed swiping; measuring the raw
                                // pointers never enters the arena.
                                onPointerDown: _handleImmersivePointerDown,
                                onPointerMove: _handleImmersivePointerMove,
                                onPointerUp: (event) =>
                                    _handleImmersivePointerEnd(event.pointer),
                                onPointerCancel: (event) =>
                                    _handleImmersivePointerEnd(event.pointer),
                                child: _SpaceTogglesPlayback(
                                  playbackToggles: widget.playbackToggles,
                                  index: widget.index,
                                  // Space plays or pauses only while a tap on the
                                  // video would. Unlike a tap, it does so also
                                  // while the chrome is pinned: a keyboard user
                                  // has no tap to restore the chrome first.
                                  enabled: interactiveReady,
                                  onToggle: _togglePlayback,
                                  child: _PinAwareGestureSurface(
                                    interactiveReady: interactiveReady,
                                    requiresExplicitPlayback:
                                        requiresExplicitPlayback,
                                    isOwnVideo: isOwnVideo,
                                    onTap: _handlePlayerTap,
                                    onDoubleTapDown: (details) =>
                                        _handleDoubleTapLike(
                                          context,
                                          details,
                                          isOwnVideo: isOwnVideo,
                                        ),
                                    onLongPressStart: _enterImmersive,
                                    onRestoreChrome: _handleRestoreTap,
                                  ),
                                ),
                              ),
                            ),
                            // Above the gesture surface, which still sees every
                            // pointer through them, and below the chrome, whose
                            // buttons win where they cover a sticker.
                            if (widget.controller != null &&
                                video.stickerRegions.isNotEmpty)
                              Positioned.fill(
                                child: Padding(
                                  padding: stageInsets,
                                  child: VideoStickerTapAreas(
                                    video: video,
                                    controller: widget.controller!,
                                    shouldPortraitExpand:
                                        widget.shouldPortraitExpand,
                                    isActive:
                                        widget.isActive && widget.isFeedActive,
                                    isCurrent: widget.isActive,
                                    isAddYoursSeries: widget.isAddYoursSeries,
                                    onVoteStarted: widget.onSuppressAutoAdvance,
                                  ),
                                ),
                              ),
                            // Kept while inactive too: inserting it on activation,
                            // with the reactions inserted below the paused
                            // overlay, would cost that overlay its state.
                            if (widget.controller != null)
                              PlaybackProgressReporter(
                                videoId: video.id,
                                controller: widget.controller!,
                                active: widget.isActive,
                              ),
                            if (widget.controller != null)
                              // The paused play indicator is chrome too — it
                              // covers the frame the peek is meant to reveal,
                              // and the pause a hold makes is undone on release,
                              // so showing it would contradict the gesture.
                              FeedImmersiveChrome(
                                child: Padding(
                                  padding: stageInsets,
                                  child: _HoldAwarePausedVideoOverlay(
                                    controller: widget.controller!,
                                    // Only a pause the user can undo gets the
                                    // affordance. A comments/share sheet, a
                                    // pushed route or a backgrounded app pauses
                                    // the player too, but resumes it on its own —
                                    // showing a play button behind the sheet just
                                    // reads as broken.
                                    isVisible:
                                        widget.isActive && widget.isFeedActive,
                                    pausedForHold: _pausedForHold,
                                    allowAutoAdvanceWithReducedMotion:
                                        widget.replaceInPlaceOnAdvance,
                                  ),
                                ),
                              ),
                            if (reactionsEnabled && widget.isActive)
                              // Below the action chrome, so the rail and creator
                              // info stay tappable above the reaction.
                              Positioned.fill(
                                child: FeedImmersiveChrome(
                                  // On the stage the scrim darkens the whole
                                  // stage and the comment stays over the video.
                                  child: stageStyle == null
                                      ? FeedReactionsOverlay(video: video)
                                      : FeedStageReactions(
                                          style: stageStyle,
                                          video: video,
                                        ),
                                ),
                              ),
                            FeedImmersiveChrome(
                              // Where the feed shows whole videos, the action
                              // column and caption sit at the video's edges.
                              // Inside the chrome, so this Stack slot keeps the
                              // widget type it always had.
                              child: _FeedActionsBounds(
                                video: video,
                                stageStyle: stageStyle,
                                shouldPortraitExpand:
                                    widget.shouldPortraitExpand,
                                builder: (context, videoInsets) =>
                                    _FeedItemActions(
                                      video: video,
                                      index: widget.index,
                                      contextTitle: widget.contextTitle,
                                      isOwnVideo: isOwnVideo,
                                      showTopScrim: widget.showTopScrim,
                                      videoInsets: videoInsets,
                                      onSuppressAutoAdvance:
                                          widget.onSuppressAutoAdvance,
                                      // Captions fade with the rest of the
                                      // chrome, by design: the hold reveals the
                                      // frame the UI covers, and the caption is
                                      // an overlay over that same frame, so
                                      // keeping it up would re-cover exactly
                                      // what the peek exposes. It is gone while
                                      // the viewer holds, returns the instant
                                      // they release, and stays gone while a
                                      // pinch keeps the chrome pinned hidden.
                                      subtitleLayer:
                                          video.hasSubtitles &&
                                              widget.controller != null
                                          ? HiddenWhileTopCommentShown(
                                              child: _SubtitleLayer(
                                                video: video,
                                                controller: widget.controller!,
                                              ),
                                            )
                                          : null,
                                      pagePositionListenable:
                                          pagePositionListenable,
                                    ),
                              ),
                            ),
                            if (creationPromptEnabled &&
                                widget.isActive &&
                                widget.isFeedActive &&
                                safetySurface == null &&
                                stageStyle == null)
                              Positioned.fill(
                                child: FeedImmersiveChrome(
                                  child: CreationPromptCard(
                                    key: ValueKey(video.id),
                                    video: video,
                                  ),
                                ),
                              ),
                            Positioned.fill(
                              child: DoubleTapHeartOverlay(
                                trigger: _heartTrigger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
    }
  }
}

/// The play/pause of each feed item whose video a tap would play or pause, by
/// feed index, so the Space key can do the same for the video on screen.
///
/// An item under a content warning, or one that is unavailable or restricted,
/// has no entry, so Space cannot start a video the viewer has not chosen to
/// see.
class _PlaybackToggles {
  final _byIndex = <int, VoidCallback>{};

  void register(int index, VoidCallback toggle) => _byIndex[index] = toggle;

  void unregister(int index, VoidCallback toggle) {
    if (_byIndex[index] == toggle) _byIndex.remove(index);
  }

  /// Plays or pauses the item at [index], if it offers to.
  void toggle(int index) => _byIndex[index]?.call();
}

/// Offers [onToggle] to [playbackToggles] for [index] while [enabled] and
/// mounted.
class _SpaceTogglesPlayback extends StatefulWidget {
  const _SpaceTogglesPlayback({
    required this.playbackToggles,
    required this.index,
    required this.enabled,
    required this.onToggle,
    required this.child,
  });

  final _PlaybackToggles playbackToggles;
  final int index;
  final bool enabled;
  final VoidCallback onToggle;
  final Widget child;

  @override
  State<_SpaceTogglesPlayback> createState() => _SpaceTogglesPlaybackState();
}

class _SpaceTogglesPlaybackState extends State<_SpaceTogglesPlayback> {
  @override
  void initState() {
    super.initState();
    _register(widget);
  }

  @override
  void didUpdateWidget(_SpaceTogglesPlayback oldWidget) {
    super.didUpdateWidget(oldWidget);
    _unregister(oldWidget);
    _register(widget);
  }

  @override
  void dispose() {
    _unregister(widget);
    super.dispose();
  }

  void _register(_SpaceTogglesPlayback toggle) {
    if (toggle.enabled) {
      toggle.playbackToggles.register(toggle.index, toggle.onToggle);
    }
  }

  void _unregister(_SpaceTogglesPlayback toggle) =>
      toggle.playbackToggles.unregister(toggle.index, toggle.onToggle);

  @override
  Widget build(BuildContext context) => widget.child;
}

/// [PlayerGestureSurface] that offers the restore tap only while the chrome is
/// pinned. It watches the pin itself, so a pin rebuilds this surface alone
/// rather than the whole item.
class _PinAwareGestureSurface extends StatelessWidget {
  const _PinAwareGestureSurface({
    required this.interactiveReady,
    required this.requiresExplicitPlayback,
    required this.isOwnVideo,
    required this.onTap,
    required this.onDoubleTapDown,
    required this.onLongPressStart,
    required this.onRestoreChrome,
  });

  final bool interactiveReady;
  final bool requiresExplicitPlayback;
  final bool isOwnVideo;
  final VoidCallback onTap;
  final void Function(TapDownDetails details) onDoubleTapDown;
  final VoidCallback onLongPressStart;
  final VoidCallback onRestoreChrome;

  @override
  Widget build(BuildContext context) {
    final isChromePinned = context.select<FeedImmersiveCubit?, bool>(
      (cubit) => cubit?.state.isPinned ?? false,
    );
    return PlayerGestureSurface(
      interactiveReady: interactiveReady,
      requiresExplicitPlayback: requiresExplicitPlayback,
      isOwnVideo: isOwnVideo,
      onTap: onTap,
      onDoubleTapDown: onDoubleTapDown,
      onLongPressStart: onLongPressStart,
      onRestoreChrome: isChromePinned ? onRestoreChrome : null,
    );
  }
}

/// [PausedVideoOverlay] that stands down while a hold has the player paused.
/// It watches the hold's pause itself, so starting or ending one rebuilds this
/// overlay alone rather than the whole item.
class _HoldAwarePausedVideoOverlay extends StatelessWidget {
  const _HoldAwarePausedVideoOverlay({
    required this.controller,
    required this.isVisible,
    required this.pausedForHold,
    required this.allowAutoAdvanceWithReducedMotion,
  });

  final DivineVideoPlayerController controller;
  final bool isVisible;
  final bool allowAutoAdvanceWithReducedMotion;

  /// The player a hold has paused, or `null` when no hold pause is in effect.
  final ValueListenable<DivineVideoPlayerController?> pausedForHold;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DivineVideoPlayerController?>(
      valueListenable: pausedForHold,
      builder: (context, pausedFor, _) => PausedVideoOverlay(
        controller: controller,
        // A hold's pause ends on release, the way a sheet's ends on dismiss,
        // so it gets neither the play button nor the pause flash that an
        // ordinary resume shows.
        isVisible: isVisible && pausedFor == null,
        allowAutoAdvanceWithReducedMotion: allowAutoAdvanceWithReducedMotion,
      ),
    );
  }
}

/// Lays the caption and actions [builder] returns out against the video: on
/// the desktop stage beside and over its frame, elsewhere within the bounds
/// [FeedVideoFrameBounds] gives them.
class _FeedActionsBounds extends StatelessWidget {
  const _FeedActionsBounds({
    required this.video,
    required this.stageStyle,
    required this.shouldPortraitExpand,
    required this.builder,
  });

  final VideoEvent video;
  final FeedStageStyle? stageStyle;
  final bool shouldPortraitExpand;

  /// Given the video's insets, as [VideoOverlayActions.videoInsets].
  final Widget Function(BuildContext context, EdgeInsets videoInsets) builder;

  @override
  Widget build(BuildContext context) {
    final stageStyle = this.stageStyle;
    if (stageStyle != null) {
      return FeedStageActions(
        style: stageStyle,
        video: video,
        builder: builder,
      );
    }
    return FeedVideoFrameBounds(
      videoAspectRatio: backdropAspectRatio(video.width, video.height),
      shouldPortraitExpand: shouldPortraitExpand,
      child: builder(context, EdgeInsets.zero),
    );
  }
}

class _FeedItemActions extends StatelessWidget {
  const _FeedItemActions({
    required this.video,
    required this.index,
    required this.contextTitle,
    required this.isOwnVideo,
    required this.showTopScrim,
    required this.onSuppressAutoAdvance,
    this.subtitleLayer,
    this.pagePositionListenable,
    this.videoInsets = EdgeInsets.zero,
  });

  /// See [VideoOverlayActions.videoInsets].
  final EdgeInsets videoInsets;

  final VideoEvent video;
  final int index;
  final String? contextTitle;
  final bool isOwnVideo;
  final bool showTopScrim;
  final VoidCallback? onSuppressAutoAdvance;
  final Widget? subtitleLayer;
  final ValueListenable<double>? pagePositionListenable;

  @override
  Widget build(BuildContext context) {
    final listenable = pagePositionListenable;
    if (listenable == null) {
      return _FeedItemOverlayActions(
        video: video,
        contextTitle: contextTitle,
        isOwnVideo: isOwnVideo,
        showTopScrim: showTopScrim,
        onSuppressAutoAdvance: onSuppressAutoAdvance,
        subtitleLayer: subtitleLayer,
        videoInsets: videoInsets,
      );
    }

    // The overlay content (author row, every action button, caption) does
    // not depend on the scroll-driven opacity, so it is built once and
    // reused. Only [ScrollFadeOverlay]'s Opacity / IgnorePointer rebuild as
    // the page position ticks, instead of the whole overlay — the dominant
    // feed rebuild in profiling (~150 overlay rebuilds fanning out into ~900
    // action-button rebuilds).
    return ScrollFadeOverlay(
      pagePosition: listenable,
      index: index,
      child: _FeedItemOverlayActions(
        video: video,
        contextTitle: contextTitle,
        isOwnVideo: isOwnVideo,
        showTopScrim: showTopScrim,
        onSuppressAutoAdvance: onSuppressAutoAdvance,
        subtitleLayer: subtitleLayer,
        videoInsets: videoInsets,
      ),
    );
  }
}

/// Applies the scroll-driven fade to a feed item's overlay without rebuilding
/// it on every page-position tick.
///
/// [child] — the overlay content — is built once by the caller and reused;
/// only the wrapping [Opacity] / [IgnorePointer] rebuild as [pagePosition]
/// changes. This keeps a scroll frame from fanning out into a full overlay
/// (author row + all action buttons + caption) rebuild.
class ScrollFadeOverlay extends StatelessWidget {
  const ScrollFadeOverlay({
    required this.pagePosition,
    required this.index,
    required this.child,
    super.key,
  });

  /// Current fractional page offset of the enclosing [PageView].
  final ValueListenable<double> pagePosition;

  /// This item's page index; the fade is driven by the distance between
  /// [pagePosition] and [index].
  final int index;

  /// Overlay content, built once and shared across page-position ticks.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: pagePosition,
      child: child,
      builder: (context, page, child) {
        final distance = (page - index).abs().clamp(0.0, 1.0);
        final opacity = scrollDrivenOpacity(distance);
        return Opacity(
          opacity: opacity,
          child: IgnorePointer(ignoring: opacity < 0.01, child: child),
        );
      },
    );
  }
}

class _FeedItemOverlayActions extends ConsumerWidget {
  const _FeedItemOverlayActions({
    required this.video,
    required this.contextTitle,
    required this.isOwnVideo,
    required this.showTopScrim,
    required this.onSuppressAutoAdvance,
    this.subtitleLayer,
    this.videoInsets = EdgeInsets.zero,
  });

  /// See [VideoOverlayActions.videoInsets].
  final EdgeInsets videoInsets;

  final VideoEvent video;
  final String? contextTitle;
  final bool isOwnVideo;
  final bool showTopScrim;
  final VoidCallback? onSuppressAutoAdvance;
  final Widget? subtitleLayer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveBadgeLabels = ref.watch(
      effectiveVideoBadgeLabelsProvider(video),
    );
    final isServerAgeRestricted = context.select(
      (VideoPlaybackStatusCubit cubit) =>
          cubit.state.hasViewerAuthAuthorized(video.id),
    );
    // Rendered at full opacity; the scroll-driven fade is applied by the
    // enclosing ValueListenableBuilder so this subtree stays stable across
    // page-position ticks.
    return VideoOverlayActions(
      video: video,
      isVisible: true,
      isActive: true,
      hasBottomNavigation: false,
      contextTitle: contextTitle,
      isFullscreen: true,
      showTopGradient: showTopScrim,
      topOffset: isOwnVideo ? 64 : 8,
      onInteracted: onSuppressAutoAdvance,
      subtitleLayer: subtitleLayer,
      effectiveBadgeLabels: effectiveBadgeLabels,
      isServerAgeRestricted: isServerAgeRestricted,
      videoInsets: videoInsets,
      // The stage's video frame draws the bottom scrim itself, clipped to
      // its rounded corners; here it would spill into the gutters.
      showBottomGradient: videoInsets == EdgeInsets.zero,
    );
  }
}

/// Streams player position and renders subtitle text for fullscreen feed.
class _SubtitleLayer extends StatefulWidget {
  const _SubtitleLayer({required this.video, required this.controller});

  final VideoEvent video;
  final DivineVideoPlayerController controller;

  @override
  State<_SubtitleLayer> createState() => _SubtitleLayerState();
}

class _SubtitleLayerState extends State<_SubtitleLayer> {
  late Stream<Duration> _positionStream;

  @override
  void initState() {
    super.initState();
    _positionStream = _createPositionStream(widget.controller);
  }

  @override
  void didUpdateWidget(covariant _SubtitleLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _positionStream = _createPositionStream(widget.controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: videoOverlaySubtitleGap),
      child: SubtitleCueStreamPill(
        video: widget.video,
        positionStream: _positionStream,
        initialPosition: widget.controller.state.position,
      ),
    );
  }

  Stream<Duration> _createPositionStream(
    DivineVideoPlayerController controller,
  ) {
    return controller.stateStream.map((s) => s.position).distinct();
  }
}

/// The blurred fill in the letterbox bars around a video that does not cover
/// the screen, or nothing when it does.
///
/// Built under the playing video and over its loading poster, so the bars
/// are filled from the moment the page appears rather than only once the
/// player knows the video's size.
class _LetterboxBackdrop extends StatelessWidget {
  const _LetterboxBackdrop({
    required this.video,
    required this.shouldPortraitExpand,
  });

  final VideoEvent video;
  final bool shouldPortraitExpand;

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = video.thumbnailUrl;
    final blurhash = video.blurhash;
    // Metadata (dim-tag) ratio, expected to match the player's decoded
    // ratio. A wrong dim mis-sizes the bars, or — when it flips the
    // square/non-square split the cover gate below keys off — drops the
    // backdrop entirely; no publisher emits such a dim (PR #5965 review).
    // A missing dim falls back to a fullscreen fill.
    final aspectRatio = backdropAspectRatio(video.width, video.height);
    // The player covers (fills) the screen for every non-square video
    // when shouldPortraitExpand is set (see VideoItemWidget._resolveBoxFit),
    // fully occluding the backdrop — so only mount it for the
    // contain-fit (letterboxed) case where it is actually visible.
    final coversScreen = videoCoversFeedViewport(
      aspectRatio: aspectRatio,
      shouldPortraitExpand: shouldPortraitExpand,
    );
    // Either source can carry the backdrop: the blurhash path needs
    // no poster URL (PR #5957 review). The backdrop paints only in the
    // letterbox bars (each bar in its own RepaintBoundary), so no outer
    // boundary here — a fullscreen boundary would be composited whole
    // every frame and undo the per-bar isolation (PR #5957).
    // A portrait video only leaves bars beside it where the feed
    // shows whole videos instead of filling the viewport.
    final showBlurBackdrop =
        (!video.isPortrait || !shouldPortraitExpand) &&
        !coversScreen &&
        ((thumbnailUrl != null && thumbnailUrl.isNotEmpty) ||
            (blurhash != null && blurhash.isNotEmpty));
    if (!showBlurBackdrop) return const SizedBox.shrink();
    return Positioned.fill(
      child: BlurredVideoBackdrop(
        url: thumbnailUrl,
        blurhash: blurhash,
        videoAspectRatio: aspectRatio,
        videoAlignment: feedLetterboxAlignment,
      ),
    );
  }
}

/// Shows [VideoLoadingPlaceholder] while a video loads.
///
/// Healthy initial loads skip `/check-result` completely. Once a playback
/// source fails or stalls while loading continues ([hasSourceFailure]),
/// [FeedLoadingModerationCubit] queries the moderation API immediately (`0ms`)
/// so restricted or age-gated media surfaces [VerifyingAwareVideoErrorOverlay]
/// without waiting for every fallback URL to fail or time out.
class _FeedLoadingOrRestrictedOverlay extends ConsumerWidget {
  const _FeedLoadingOrRestrictedOverlay({
    required this.video,
    required this.index,
    required this.stageStyle,
    required this.feedMode,
    required this.isSquare,
    required this.shouldPortraitExpand,
    required this.hasSourceFailure,
    required this.onSkip,
  });

  final VideoEvent video;
  final int index;
  final FeedStageStyle? stageStyle;
  final String? feedMode;
  final bool isSquare;
  final bool shouldPortraitExpand;
  final bool hasSourceFailure;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the moderation service so the BlocProvider rebuilds (and the
    // captured cubit is closed and re-created) if the provider's identity or
    // the video at this slot changes. See .claude/rules/state_management.md →
    // "Bridging Riverpod-provided dependencies into BlocProvider".
    final service = ref.watch(videoModerationStatusServiceProvider);
    return BlocProvider<FeedLoadingModerationCubit>(
      key: ValueKey((service, video.id)),
      create: (_) {
        final cubit = FeedLoadingModerationCubit(
          service: service,
          explicitSha256: video.sha256,
          videoUrl: video.videoUrl,
        );
        if (hasSourceFailure) {
          cubit.start();
        }
        return cubit;
      },
      child: _FeedLoadingOrRestrictedOverlayView(
        video: video,
        index: index,
        stageStyle: stageStyle,
        feedMode: feedMode,
        isSquare: isSquare,
        shouldPortraitExpand: shouldPortraitExpand,
        hasSourceFailure: hasSourceFailure,
        onSkip: onSkip,
      ),
    );
  }
}

class _FeedLoadingOrRestrictedOverlayView extends ConsumerStatefulWidget {
  const _FeedLoadingOrRestrictedOverlayView({
    required this.video,
    required this.index,
    required this.stageStyle,
    required this.feedMode,
    required this.isSquare,
    required this.shouldPortraitExpand,
    required this.hasSourceFailure,
    required this.onSkip,
  });

  final VideoEvent video;
  final int index;
  final FeedStageStyle? stageStyle;
  final String? feedMode;
  final bool isSquare;
  final bool shouldPortraitExpand;
  final bool hasSourceFailure;
  final VoidCallback onSkip;

  @override
  ConsumerState<_FeedLoadingOrRestrictedOverlayView> createState() =>
      _FeedLoadingOrRestrictedOverlayViewState();
}

class _FeedLoadingOrRestrictedOverlayViewState
    extends ConsumerState<_FeedLoadingOrRestrictedOverlayView> {
  @override
  void didUpdateWidget(
    covariant _FeedLoadingOrRestrictedOverlayView oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.hasSourceFailure && widget.hasSourceFailure) {
      context.read<FeedLoadingModerationCubit>().start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final stageStyle = widget.stageStyle;
    final index = widget.index;
    final feedMode = widget.feedMode;
    final isSquare = widget.isSquare;
    final shouldPortraitExpand = widget.shouldPortraitExpand;
    final onSkip = widget.onSkip;
    return BlocListener<FeedLoadingModerationCubit, FeedLoadingModerationState>(
      listenWhen: (previous, current) =>
          previous.status != current.status && current.isAgeRestricted,
      listener: (context, state) {
        unawaited(
          autoRetryAgeRestrictedPooledVideo(
            context: context,
            ref: ref,
            video: video,
            index: index,
            resolveSha256: VideoModerationStatusService.resolveSha256,
            retryPlayback: (httpHeaders) => _retryFeedItem(
              context.findAncestorStateOfType<InfiniteVideoFeedState>(),
              index,
              httpHeaders,
            ),
          ),
        );
      },
      child:
          BlocBuilder<FeedLoadingModerationCubit, FeedLoadingModerationState>(
            builder: (context, state) {
              if (state.isRestricted) {
                return VerifyingAwareVideoErrorOverlay(
                  stageStyle: stageStyle,
                  video: video,
                  index: index,
                  resolveSha256: VideoModerationStatusService.resolveSha256,
                  // Retry is hidden for moderation-restricted content.
                  onRetry: () {},
                  onSkip: onSkip,
                  retryPlayback: (httpHeaders) => _retryFeedItem(
                    context.findAncestorStateOfType<InfiniteVideoFeedState>(),
                    index,
                    httpHeaders,
                  ),
                  errorType: VideoErrorType.forbidden,
                  shouldPortraitExpand: shouldPortraitExpand,
                  isSquare: isSquare,
                );
              }

              if (state.isAgeRestricted) {
                return VerifyingAwareVideoErrorOverlay(
                  stageStyle: stageStyle,
                  video: video,
                  index: index,
                  resolveSha256: VideoModerationStatusService.resolveSha256,
                  // Retry is hidden while age-gated playback uses Verify age.
                  onRetry: () {},
                  onSkip: onSkip,
                  retryPlayback: (httpHeaders) => _retryFeedItem(
                    context.findAncestorStateOfType<InfiniteVideoFeedState>(),
                    index,
                    httpHeaders,
                  ),
                  errorType: VideoErrorType.ageRestricted,
                  shouldPortraitExpand: shouldPortraitExpand,
                  isSquare: isSquare,
                );
              }

              if (stageStyle != null) {
                final withheld = _StageLoadingPoster(
                  style: stageStyle,
                  video: video,
                  index: index,
                  feedMode: feedMode,
                  isSquare: isSquare,
                  shouldPortraitExpand: shouldPortraitExpand,
                  suppressPreviewMedia: true,
                );
                if (widget.hasSourceFailure) return withheld;
                // Shown before the feed's warning can be, so the media waits
                // for a complete community label result.
                return CommunityWarningPreview(
                  video: video,
                  placeholder: withheld,
                  child: _StageLoadingPoster(
                    style: stageStyle,
                    video: video,
                    index: index,
                    feedMode: feedMode,
                    isSquare: isSquare,
                    shouldPortraitExpand: shouldPortraitExpand,
                    suppressPreviewMedia: false,
                  ),
                );
              }
              return Stack(
                fit: StackFit.expand,
                children: [
                  VideoLoadingPlaceholder(
                    videoId: video.id,
                    index: index,
                    feedMode: feedMode,
                    thumbnailUrl: video.thumbnailUrl,
                    isSquare: isSquare,
                    shouldPortraitExpand: shouldPortraitExpand,
                  ),
                  // The placeholder paints the page background, so the bars
                  // go over it; they never reach the poster between them.
                  _LetterboxBackdrop(
                    video: video,
                    shouldPortraitExpand: shouldPortraitExpand,
                  ),
                ],
              );
            },
          ),
    );
  }
}

/// The loading video on the desktop stage: its poster and spinner over the
/// blurred backdrop, or the spinner alone with [suppressPreviewMedia].
class _StageLoadingPoster extends StatelessWidget {
  const _StageLoadingPoster({
    required this.style,
    required this.video,
    required this.index,
    required this.feedMode,
    required this.isSquare,
    required this.shouldPortraitExpand,
    required this.suppressPreviewMedia,
  });

  final FeedStageStyle style;
  final VideoEvent video;
  final int index;
  final String? feedMode;
  final bool isSquare;
  final bool shouldPortraitExpand;
  final bool suppressPreviewMedia;

  @override
  Widget build(BuildContext context) => FeedStageOverlay(
    style: style,
    video: video,
    suppressPreviewMedia: suppressPreviewMedia,
    child: VideoLoadingPlaceholder(
      videoId: video.id,
      index: index,
      feedMode: feedMode,
      thumbnailUrl: suppressPreviewMedia ? null : video.thumbnailUrl,
      isSquare: isSquare,
      shouldPortraitExpand: shouldPortraitExpand,
    ),
  );
}
