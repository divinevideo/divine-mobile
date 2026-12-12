// ABOUTME: Plays a series its creator set to play as one video: every episode
// ABOUTME: is a clip of one player, so each runs into the next with no gap.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/series_playback_providers.dart';
import 'package:openvine/providers/shell_obscured_provider.dart';
import 'package:openvine/router/app_shell.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/divine_video_metrics_tracker.dart';
import 'package:openvine/widgets/nav_rounded_shell.dart';
import 'package:openvine/widgets/video_feed_item/double_tap_heart_overlay.dart';
import 'package:openvine/widgets/video_feed_item/double_tap_like_helpers.dart';
import 'package:openvine/widgets/video_feed_item/feed_video_fit.dart';
import 'package:openvine/widgets/video_feed_item/paused_video_overlay.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:openvine/widgets/video_feed_item/video_interactions_bloc_key.dart';
import 'package:openvine/widgets/video_feed_item/video_interactions_restriction_listener.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:unified_logger/unified_logger.dart';

/// Plays [episodes] as one video from [startIndex], with the playing
/// episode's overlay over it and [bottomBarBuilder]'s bar under it.
///
/// One player holds every episode as a clip that ends where both its picture
/// and its sound do, so an episode runs into the next without a gap in the
/// sound: what a music video split into episodes needs. When the last episode
/// ends, the series starts again from the first.
///
/// Calls [onUnavailable] when the episodes cannot be played this way, so the
/// host can play them one at a time instead.
class SeriesContinuousPlayer extends ConsumerStatefulWidget {
  /// Creates the player.
  const SeriesContinuousPlayer({
    required this.episodes,
    required this.startIndex,
    required this.listName,
    required this.onExit,
    required this.onUnavailable,
    this.trafficSource = ViewTrafficSource.unknown,
    this.bottomBarBuilder,
    super.key,
  });

  /// The series' episodes in its order.
  final List<VideoEvent> episodes;

  /// The index in [episodes] of the episode to start with.
  final int startIndex;

  /// The series' name, in the bar over the player.
  final String listName;

  /// Leaves the player.
  final VoidCallback onExit;

  /// Called once when the episodes cannot play as one video.
  final VoidCallback onUnavailable;

  /// Where the viewer came from, for view analytics.
  final ViewTrafficSource trafficSource;

  /// Builds the bar under the player, such as the series' episode strip.
  final FullscreenFeedBottomBarBuilder? bottomBarBuilder;

  @override
  ConsumerState<SeriesContinuousPlayer> createState() =>
      _SeriesContinuousPlayerState();
}

class _SeriesContinuousPlayerState
    extends ConsumerState<SeriesContinuousPlayer> {
  final _controller = DivineVideoPlayerController(
    useTexture: true,
    debugLabel: 'series-continuous',
  );
  final _heartTrigger = ValueNotifier<HeartTrigger?>(null);
  var _heartTriggerId = 0;
  Future<void>? _initializing;
  StreamSubscription<DivineVideoPlayerState>? _states;
  StreamSubscription<VideoVolumeState>? _volumes;

  /// The episode a jump goes to, until the player reports it: what the
  /// player reported before the jump must not move the overlay back.
  int? _jumpTarget;

  /// The episode ids the player's clips hold, in their order.
  List<String> _loadedIds = const [];

  /// The episode playing, an index into [SeriesContinuousPlayer.episodes].
  late int _episodeIndex = widget.startIndex.clamp(
    0,
    widget.episodes.length - 1,
  );

  /// Whether the player holds the episodes and stands at the right one.
  bool _loaded = false;

  /// Whether the picture of the starting episode moves, so its thumbnail
  /// can make way for it.
  bool _pictureShown = false;
  bool _failed = false;
  bool _pausedByViewer = false;
  bool _exposed = false;
  bool? _playing;
  ValueNotifier<PlaybackProgress?>? _progress;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _progress = PlaybackProgressScope.maybeOf(context);
  }

  @override
  void didUpdateWidget(SeriesContinuousPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An episode that resolved late, or one the creator added, joins the
    // player at the episode playing.
    if (_loaded && !_failed && !_holdsEpisodesOf(widget.episodes)) {
      final playing = oldWidget.episodes[_episodeIndex].id;
      final index = widget.episodes.indexWhere((e) => e.id == playing);
      unawaited(_loadClips(startIndex: index < 0 ? 0 : index));
    }
  }

  bool _holdsEpisodesOf(List<VideoEvent> episodes) =>
      episodes.length == _loadedIds.length &&
      [
        for (var i = 0; i < episodes.length; i++)
          episodes[i].id == _loadedIds[i],
      ].every((same) => same);

  Future<void> _start() async {
    try {
      _initializing = _controller.initialize();
      await _initializing;
      if (!mounted) return;
      _states = _controller.stateStream.listen(_onState);
      // Muted in the feed is muted here too.
      final volume = context.read<VideoVolumeCubit>();
      _volumes = volume.stream.listen((state) {
        if (_controller.isInitialized) {
          unawaited(_controller.setVolume(state.volume));
        }
      });
      await _controller.setVolume(volume.state.volume);
      await _controller.setLooping(looping: true);
      await _loadClips(startIndex: _episodeIndex);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Series could not play as one video: $error',
        name: 'SeriesContinuousPlayer',
        category: LogCategory.video,
      );
      Log.debug(
        '$stackTrace',
        name: 'SeriesContinuousPlayer',
        category: LogCategory.video,
      );
      _fail();
    }
  }

  /// Loads every episode as a clip of the player and stands it at the start
  /// of the episode at [startIndex].
  Future<void> _loadClips({required int startIndex}) async {
    final episodes = widget.episodes;
    final clipFor = ref.read(continuousEpisodeClipProvider);
    final clips = [for (final episode in episodes) clipFor(episode)];
    if (clips.contains(null)) {
      _fail();
      return;
    }
    _loaded = false;
    _playing = null;
    _jumpTarget = startIndex > 0 ? startIndex : null;
    await _controller.setClips(clips.cast<VideoClip>());
    if (!mounted) return;
    if (startIndex > 0) await _controller.jumpToClip(startIndex);
    if (!mounted) return;
    _loadedIds = [for (final episode in episodes) episode.id];
    setState(() {
      _loaded = true;
      _episodeIndex = startIndex;
    });
    _syncPlayback();
  }

  void _onState(DivineVideoPlayerState state) {
    if (!mounted || _failed) return;
    if (state.hasError) {
      Log.warning(
        'Series stopped playing as one video: ${state.errorMessage}',
        name: 'SeriesContinuousPlayer',
        category: LogCategory.video,
      );
      _fail();
      return;
    }
    if (!_loaded) return;
    final index = state.currentClipIndex;
    if (index < 0 || index >= widget.episodes.length) return;
    final jumpTarget = _jumpTarget;
    if (jumpTarget != null) {
      if (index != jumpTarget) return;
      _jumpTarget = null;
    }
    _reportProgress(widget.episodes[index].id, state);
    final pictureShown =
        _pictureShown ||
        (state.isPictureAdvancing && state.isFirstFrameRendered);
    if (index != _episodeIndex || pictureShown != _pictureShown) {
      setState(() {
        _episodeIndex = index;
        _pictureShown = pictureShown;
      });
    }
  }

  void _reportProgress(String videoId, DivineVideoPlayerState state) {
    final progress = _progress;
    final position = state.clipPosition;
    final duration = state.clipDuration;
    if (progress == null || position == null || duration == null) return;
    if (duration <= Duration.zero) return;
    progress.value = (
      videoId: videoId,
      fraction: (position.inMicroseconds / duration.inMicroseconds).clamp(
        0.0,
        1.0,
      ),
    );
  }

  void _fail() {
    if (_failed) return;
    _failed = true;
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onUnavailable();
    });
  }

  /// Plays while the player is on screen and the viewer has not paused it.
  void _syncPlayback() {
    if (!_loaded || _failed || !_controller.isInitialized) return;
    final shouldPlay = _exposed && !_pausedByViewer;
    if (shouldPlay == _playing) return;
    _playing = shouldPlay;
    unawaited(shouldPlay ? _controller.play() : _controller.pause());
  }

  void _togglePlayback() {
    if (!_loaded) return;
    _pausedByViewer = !_pausedByViewer;
    _syncPlayback();
  }

  void _jumpTo(int index) {
    if (!_loaded || index < 0 || index >= widget.episodes.length) return;
    _pausedByViewer = false;
    setState(() => _episodeIndex = index);
    _jumpTarget = index;
    // The player can still report the episode it left after the jump
    // returns: at the boundary iOS reports the end of the one before.
    unawaited(
      _controller.jumpToClip(index).catchError((Object error) {
        Log.warning(
          'Series jump to episode $index failed: $error',
          name: 'SeriesContinuousPlayer',
          category: LogCategory.video,
        );
        if (_jumpTarget == index) _jumpTarget = null;
      }),
    );
    _syncPlayback();
  }

  void _likeOnDoubleTap(
    BuildContext context,
    TapDownDetails details, {
    required bool isOwnVideo,
  }) {
    final bloc = context.read<VideoInteractionsBloc>();
    final action = resolveDoubleTapLikeAction(
      isOwnVideo: isOwnVideo,
      // Episodes behind a warning never play here.
      contentWarningBlocking: false,
      alreadyLiked: bloc.state.isLiked,
    );
    if (action == DoubleTapLikeAction.ignore) return;
    if (action == DoubleTapLikeAction.likeAndAnimate) {
      bloc.add(const VideoInteractionsLikeToggled());
    }
    _heartTrigger.value = (
      offset: details.localPosition,
      id: ++_heartTriggerId,
    );
  }

  @override
  void dispose() {
    unawaited(_states?.cancel());
    unawaited(_volumes?.cancel());
    _heartTrigger.dispose();
    unawaited(_disposeController());
    super.dispose();
  }

  Future<void> _disposeController() async {
    try {
      await _initializing;
    } on Object {
      // A failed creation still needs the controller's own cleanup.
    }
    await _controller.dispose();
  }

  bool _isExposed() {
    final branchSelected = AppShellBranchActivity.selectionOf(context);
    final overlay = ref.watch(overlayVisibilityProvider);
    final branchCovered =
        branchSelected != null &&
        (ref.watch(shellObscuredProvider) || overlay.hasVisibleOverlay);
    final routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    return routeCurrent &&
        branchSelected != false &&
        !branchCovered &&
        ref.watch(playbackEligibleProvider);
  }

  @override
  Widget build(BuildContext context) {
    final exposed = _isExposed();
    if (exposed != _exposed) {
      _exposed = exposed;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncPlayback();
      });
    }
    final episode = widget.episodes[_episodeIndex];
    final bottomBar = widget.bottomBarBuilder?.call(
      context,
      FullscreenFeedBottomBarState(
        videos: widget.episodes,
        currentIndex: _episodeIndex,
        jumpTo: _jumpTo,
      ),
    );
    final colors = context.vineColors;
    final starting =
        widget.episodes[widget.startIndex.clamp(
          0,
          widget.episodes.length - 1,
        )];

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: DiVineAppBar(
        title: widget.listName,
        showBackButton: true,
        onBackPressed: widget.onExit,
        backgroundMode: DiVineAppBarBackgroundMode.transparent,
        forceMaterialTransparency: true,
        systemOverlayStyle: VineTheme.statusBarStyle,
        expandLeadingHitArea: true,
        style: DiVineAppBarStyle.overMediaStyle.copyWith(
          horizontalPadding: 12,
          leadingWidth: 72,
          titleStyle: VineTheme.titleMediumFont(color: VineTheme.whiteText),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: NavRoundedShell(
              innerColor: colors.surfaceContainerHigh,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_controller.isInitialized)
                    VideoItemWidget(
                      controller: _controller,
                      shouldPortraitExpand: feedFillsViewport(
                        shouldPortraitExpand: true,
                        largeScreenLayout: AdaptiveLayoutScope.isEnabledOf(
                          context,
                        ),
                        window: MediaQuery.sizeOf(context),
                      ),
                    ),
                  if (!_pictureShown && starting.thumbnailUrl != null)
                    IgnorePointer(
                      child: VineCachedImage(imageUrl: starting.thumbnailUrl!),
                    ),
                  _EpisodeOverlay(
                    key: ValueKey(episode.id),
                    episode: episode,
                    episodeIndex: _episodeIndex,
                    controller: _loaded ? _controller : null,
                    listName: widget.listName,
                    isVisible: exposed,
                    trafficSource: widget.trafficSource,
                    heartTrigger: _heartTrigger,
                    onTap: _togglePlayback,
                    onDoubleTapDown: _likeOnDoubleTap,
                  ),
                ],
              ),
            ),
          ),
          ?bottomBar,
        ],
      ),
    );
  }
}

/// What goes over the playing episode: its creator, caption and actions,
/// counted and liked as that episode.
class _EpisodeOverlay extends ConsumerWidget {
  const _EpisodeOverlay({
    required this.episode,
    required this.episodeIndex,
    required this.controller,
    required this.listName,
    required this.isVisible,
    required this.trafficSource,
    required this.heartTrigger,
    required this.onTap,
    required this.onDoubleTapDown,
    super.key,
  });

  final VideoEvent episode;
  final int episodeIndex;

  /// The player, once it holds the episodes.
  final DivineVideoPlayerController? controller;
  final String listName;

  /// Whether the player is on screen, uncovered.
  final bool isVisible;
  final ViewTrafficSource trafficSource;
  final ValueNotifier<HeartTrigger?> heartTrigger;
  final VoidCallback onTap;
  final void Function(
    BuildContext context,
    TapDownDetails details, {
    required bool isOwnVideo,
  })
  onDoubleTapDown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videosRepository = ref.watch(videosRepositoryProvider);
    // Keep the BlocProvider keyed by repository identities. #3503.
    final likesRepository = ref.watch(likesRepositoryProvider);
    final commentsRepository = ref.watch(commentsRepositoryProvider);
    final repostsRepository = ref.watch(repostsRepositoryProvider);
    final currentUserPubkey = ref.watch(
      authServiceProvider.select((service) => service.currentPublicKeyHex),
    );
    final isOwnVideo =
        currentUserPubkey != null && currentUserPubkey == episode.pubkey;
    final controller = this.controller;

    return BlocProvider(
      key: ValueKey((episode.id, videosRepository)),
      create: (_) => VideoLoopsCubit(
        video: episode,
        videosRepository: videosRepository,
      ),
      child: Builder(
        builder: (context) => DivineVideoMetricsTracker(
          loopCounts: context.read<VideoLoopsCubit>(),
          video: episode,
          controller: controller,
          clipIndex: episodeIndex,
          isActive: true,
          isFeedVisible: isVisible,
          position: episodeIndex,
          trafficSource: trafficSource,
          child: BlocProvider<VideoInteractionsBloc>(
            key: videoInteractionsBlocKey(
              likesRepository: likesRepository,
              commentsRepository: commentsRepository,
              repostsRepository: repostsRepository,
              video: episode,
            ),
            create: (_) =>
                VideoInteractionsBloc(
                    eventId: episode.id,
                    authorPubkey: episode.pubkey,
                    likesRepository: likesRepository,
                    commentsRepository: commentsRepository,
                    repostsRepository: repostsRepository,
                    addressableId: episode.addressableId,
                    eventKind: episode.eventKind,
                    initialLikeCount: liveLikeCountSeed(episode),
                    archivedLikeCount: episode.originalLikes,
                    initialCommentCount: liveCommentCountSeed(episode),
                    initialRepostCount: liveRepostCountSeed(episode),
                    consumptionAnalytics: ref.read(
                      consumptionAnalyticsTrackerProvider,
                    ),
                  )
                  ..add(const VideoInteractionsSubscriptionRequested())
                  ..add(const VideoInteractionsFetchRequested()),
            child: VideoInteractionsRestrictionListener(
              child: Builder(
                builder: (context) => Stack(
                  children: [
                    Positioned.fill(
                      child: PlayerGestureSurface(
                        interactiveReady: controller != null,
                        isOwnVideo: isOwnVideo,
                        onTap: onTap,
                        onDoubleTapDown: (details) => onDoubleTapDown(
                          context,
                          details,
                          isOwnVideo: isOwnVideo,
                        ),
                        onLongPressStart: () {},
                      ),
                    ),
                    if (controller != null)
                      PausedVideoOverlay(
                        controller: controller,
                        isVisible: isVisible,
                      ),
                    VideoOverlayActions(
                      video: episode,
                      isVisible: true,
                      isActive: true,
                      hasBottomNavigation: false,
                      contextTitle: listName,
                      isFullscreen: true,
                      showTopGradient: true,
                      topOffset: isOwnVideo ? 64 : 8,
                      effectiveBadgeLabels: ref.watch(
                        effectiveVideoBadgeLabelsProvider(episode),
                      ),
                    ),
                    Positioned.fill(
                      child: DoubleTapHeartOverlay(trigger: heartTrigger),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
