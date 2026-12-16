// ABOUTME: Plays a series its creator set to play as one video: every episode
// ABOUTME: is a clip of one player, so each runs into the next with no gap.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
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
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/divine_video_metrics_tracker.dart';
import 'package:openvine/widgets/nav_rounded_shell.dart';
import 'package:openvine/widgets/video_feed_item/double_tap_heart_overlay.dart';
import 'package:openvine/widgets/video_feed_item/double_tap_like_helpers.dart';
import 'package:openvine/widgets/video_feed_item/feed_video_fit.dart';
import 'package:openvine/widgets/video_feed_item/paused_video_overlay.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/video_feed_item/player_gesture_surface.dart';
import 'package:openvine/widgets/video_feed_item/subtitle_overlay.dart';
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
/// Calls [onUnavailable] with the episode playing when the episodes cannot be
/// played this way, so the host can play them one at a time from there, and
/// [onEpisodeShown] whenever another episode shows, so it also can when it
/// stops playing them this way itself.
class SeriesContinuousPlayer extends ConsumerStatefulWidget {
  /// Creates the player.
  const SeriesContinuousPlayer({
    required this.episodes,
    required this.startIndex,
    required this.listName,
    required this.onExit,
    required this.onUnavailable,
    this.onEpisodeShown,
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

  /// Called once when the episodes cannot play as one video, with the index
  /// in [episodes] of the episode playing.
  final ValueChanged<int> onUnavailable;

  /// Called with the episode shown, at the start and whenever another one
  /// shows, possibly while building: it must not rebuild anything.
  final ValueChanged<VideoEvent>? onEpisodeShown;

  /// Where the viewer came from, for view analytics.
  final ViewTrafficSource trafficSource;

  /// Builds the bar under the player, such as the series' episode strip.
  final FullscreenFeedBottomBarBuilder? bottomBarBuilder;

  /// How long the episodes may take to load before they play one at a time.
  ///
  /// Android gives up on a load after as long, but iOS waits for the network
  /// to fail, which on a stalled connection takes much longer.
  static const loadTimeout = Duration(seconds: 10);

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

  /// The clip a jump goes to, until the player reports it: what the
  /// player reported before the jump must not move the overlay back.
  int? _jumpTarget;

  /// The episode ids the player's clips hold, in their order.
  List<String> _loadedIds = const [];

  /// The episode playing, an index into [SeriesContinuousPlayer.episodes].
  ///
  /// Follows its episode when the list changes, so it always names an episode
  /// of the current list, also while the player loads it. Set it through
  /// [_showEpisode].
  late int _episodeIndex;

  /// The ids of the episodes shown since the player opened.
  ///
  /// Each keeps its viewing session while the series plays on and comes back
  /// to it, as one video left looping keeps its own: starting over is a loop
  /// of every episode, not a new view of it.
  final _shownIds = <String>{};

  /// The episode shown until the picture moves.
  late VideoEvent _startingEpisode;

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
    _showEpisode(widget.startIndex.clamp(0, widget.episodes.length - 1));
    _startingEpisode = widget.episodes[_episodeIndex];
    _runDetached(_start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _progress = PlaybackProgressScope.maybeOf(context);
  }

  @override
  void didUpdateWidget(SeriesContinuousPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final episodes = widget.episodes;
    if (episodes.isEmpty || _sameEpisodes(oldWidget.episodes, episodes)) {
      return;
    }
    // Episodes resolve late, the creator adds or removes some, and the
    // blocklist filters them: the episode playing stays the one shown, and
    // one that left gives way to its neighbour.
    final playing = oldWidget.episodes[_episodeIndex].id;
    final index = episodes.indexWhere((episode) => episode.id == playing);
    _showEpisode(
      index >= 0 ? index : _episodeIndex.clamp(0, episodes.length - 1),
    );
    // A load under way picks the new list up when it ends.
    if (_loaded && !_failed) _runDetached(_loadClips());
  }

  /// Shows the episode at [index] in [SeriesContinuousPlayer.episodes].
  void _showEpisode(int index) {
    _episodeIndex = index;
    final episode = widget.episodes[index];
    _shownIds.add(episode.id);
    widget.onEpisodeShown?.call(episode);
  }

  static bool _sameEpisodes(List<VideoEvent> a, List<VideoEvent> b) =>
      identical(a, b) ||
      (a.length == b.length &&
          [for (var i = 0; i < a.length; i++) a[i].id == b[i].id].every(
            (same) => same,
          ));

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
    } on Object catch (error, stackTrace) {
      _fallBack('Series could not play as one video', error, stackTrace);
      return;
    }
    await _loadClips();
  }

  /// Loads every episode as a clip of the player and stands it at the start
  /// of the episode playing, again until the list stops changing under it.
  Future<void> _loadClips() async {
    try {
      while (mounted && !_failed) {
        final episodes = widget.episodes;
        final clipFor = ref.read(continuousEpisodeClipProvider);
        final clips = [for (final episode in episodes) clipFor(episode)];
        if (clips.contains(null)) {
          _fail();
          return;
        }
        final startIndex = _episodeIndex;
        _loaded = false;
        _playing = null;
        _jumpTarget = startIndex > 0 ? startIndex : null;
        await _load(
          clips.cast<VideoClip>(),
          startIndex,
        ).timeout(SeriesContinuousPlayer.loadTimeout);
        if (!mounted) return;
        if (!_sameEpisodes(episodes, widget.episodes)) continue;
        _loadedIds = [for (final episode in episodes) episode.id];
        setState(() => _loaded = true);
        _syncPlayback();
        return;
      }
    } on Object catch (error, stackTrace) {
      _fallBack(
        'Series episodes could not load as one video',
        error,
        stackTrace,
      );
    }
  }

  /// Hands [clips] to the player and stands it at the clip [startIndex].
  Future<void> _load(List<VideoClip> clips, int startIndex) async {
    await _controller.setClips(clips);
    if (!mounted || _failed || startIndex == 0) return;
    await _controller.jumpToClip(startIndex);
  }

  /// Plays the episodes one at a time after [error], which is expected when
  /// the native player fails or the load times out, and otherwise a bug that
  /// is thrown on to be logged and reported.
  void _fallBack(String message, Object error, StackTrace stackTrace) {
    // Disposed during the load: nothing is left to fall back from.
    if (!mounted) return;
    _fail();
    if (error is! PlatformException && error is! TimeoutException) {
      Error.throwWithStackTrace(error, stackTrace);
    }
    Log.warning(
      '$message: $error',
      name: 'SeriesContinuousPlayer',
      category: LogCategory.video,
    );
  }

  void _runDetached(Future<void> operation) => runDetached(
    operation,
    'play the series as one video',
    logName: 'SeriesContinuousPlayer',
    category: LogCategory.video,
  );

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
    final clip = state.currentClipIndex;
    if (clip < 0 || clip >= _loadedIds.length) return;
    final jumpTarget = _jumpTarget;
    if (jumpTarget != null) {
      if (clip != jumpTarget) return;
      _jumpTarget = null;
    }
    final id = _loadedIds[clip];
    _reportProgress(id, state);
    final index = widget.episodes.indexWhere((episode) => episode.id == id);
    if (index < 0) return;
    final pictureShown =
        _pictureShown ||
        (state.isPictureAdvancing && state.isFirstFrameRendered);
    if (index != _episodeIndex || pictureShown != _pictureShown) {
      setState(() {
        _showEpisode(index);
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
    // After the frame, as this can run while building; a load that fails
    // on a still screen has no frame coming otherwise.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) widget.onUnavailable(_episodeIndex);
      })
      ..ensureVisualUpdate();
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
    setState(() => _showEpisode(index));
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
    final starting = _startingEpisode;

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
        // Mute, captions, and edit and delete for the creator's own episodes,
        // as over any other video.
        customActions: [FeedSettingsMenu(video: episode)],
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
              // The bar under the player already keeps clear of the home
              // indicator, so the overlay must not keep clear of it again.
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: bottomBar != null,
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
                        child: VineCachedImage(
                          imageUrl: starting.thumbnailUrl!,
                        ),
                      ),
                    for (final (index, shown) in widget.episodes.indexed)
                      if (_shownIds.contains(shown.id))
                        _EpisodeSession(
                          key: ValueKey(shown.id),
                          episode: shown,
                          episodeIndex: index,
                          controller: _loaded ? _controller : null,
                          isVisible: exposed,
                          trafficSource: widget.trafficSource,
                          overlay: index == _episodeIndex
                              ? _EpisodeOverlay(
                                  episode: episode,
                                  episodeIndex: _episodeIndex,
                                  controller: _loaded ? _controller : null,
                                  listName: widget.listName,
                                  isVisible: exposed,
                                  heartTrigger: _heartTrigger,
                                  onTap: _togglePlayback,
                                  onDoubleTapDown: _likeOnDoubleTap,
                                )
                              : null,
                        ),
                  ],
                ),
              ),
            ),
          ),
          ?bottomBar,
        ],
      ),
    );
  }
}

/// An episode shown since the player opened: its loop count and its viewing
/// session, kept while other episodes play, with [overlay] over the video
/// while it is the one playing.
class _EpisodeSession extends ConsumerWidget {
  const _EpisodeSession({
    required this.episode,
    required this.episodeIndex,
    required this.controller,
    required this.isVisible,
    required this.trafficSource,
    required this.overlay,
    super.key,
  });

  final VideoEvent episode;

  /// The episode's clip in [controller].
  final int episodeIndex;

  /// The player, once it holds the episodes.
  final DivineVideoPlayerController? controller;

  /// Whether the player is on screen, uncovered.
  final bool isVisible;
  final ViewTrafficSource trafficSource;

  /// What goes over the video while this episode plays.
  final Widget? overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videosRepository = ref.watch(videosRepositoryProvider);
    return BlocProvider(
      key: ValueKey(videosRepository),
      create: (_) => VideoLoopsCubit(
        video: episode,
        videosRepository: videosRepository,
      ),
      child: Builder(
        // The player moving on to another clip pauses the session rather
        // than ending it, and coming back to this one after the series
        // started over is its loop.
        builder: (context) => DivineVideoMetricsTracker(
          loopCounts: context.read<VideoLoopsCubit>(),
          video: episode,
          controller: controller,
          clipIndex: episodeIndex,
          isActive: true,
          isFeedVisible: isVisible,
          position: episodeIndex,
          trafficSource: trafficSource,
          child: overlay ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// What goes over the playing episode: its creator, caption and actions,
/// liked as that episode.
class _EpisodeOverlay extends ConsumerWidget {
  const _EpisodeOverlay({
    required this.episode,
    required this.episodeIndex,
    required this.controller,
    required this.listName,
    required this.isVisible,
    required this.heartTrigger,
    required this.onTap,
    required this.onDoubleTapDown,
  });

  final VideoEvent episode;
  final int episodeIndex;

  /// The player, once it holds the episodes.
  final DivineVideoPlayerController? controller;
  final String listName;

  /// Whether the player is on screen, uncovered.
  final bool isVisible;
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

    return BlocProvider<VideoInteractionsBloc>(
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
                subtitleLayer: controller != null && episode.hasSubtitles
                    ? _EpisodeSubtitles(
                        episode: episode,
                        clipIndex: episodeIndex,
                        controller: controller,
                      )
                    : null,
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
    );
  }
}

/// The playing episode's subtitles, timed by where playback is inside it.
class _EpisodeSubtitles extends StatefulWidget {
  const _EpisodeSubtitles({
    required this.episode,
    required this.clipIndex,
    required this.controller,
  });

  final VideoEvent episode;

  /// The episode's clip in [controller].
  final int clipIndex;
  final DivineVideoPlayerController controller;

  @override
  State<_EpisodeSubtitles> createState() => _EpisodeSubtitlesState();
}

class _EpisodeSubtitlesState extends State<_EpisodeSubtitles> {
  late Stream<Duration> _positions;

  @override
  void initState() {
    super.initState();
    _positions = _positionsIn(widget.controller, widget.clipIndex);
  }

  @override
  void didUpdateWidget(covariant _EpisodeSubtitles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.clipIndex != widget.clipIndex) {
      _positions = _positionsIn(widget.controller, widget.clipIndex);
    }
  }

  /// Where playback is inside the clip at [clipIndex], while it plays.
  static Stream<Duration> _positionsIn(
    DivineVideoPlayerController controller,
    int clipIndex,
  ) => controller.stateStream
      .where(
        (state) =>
            state.currentClipIndex == clipIndex && state.clipPosition != null,
      )
      .map((state) => state.clipPosition!)
      .distinct();

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    return Padding(
      padding: const EdgeInsets.only(bottom: videoOverlaySubtitleGap),
      child: SubtitleCueStreamPill(
        video: widget.episode,
        positionStream: _positions,
        initialPosition: state.currentClipIndex == widget.clipIndex
            ? state.clipPosition ?? Duration.zero
            : Duration.zero,
      ),
    );
  }
}
