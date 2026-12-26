// ABOUTME: Plays a series as one video: every episode is a clip of one
// ABOUTME: player, so each runs into the next with no gap.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_continuous_playback/series_continuous_playback_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_loops/video_loops_cubit.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/series_playback_providers.dart';
import 'package:openvine/providers/shell_obscured_provider.dart';
import 'package:openvine/router/app_shell.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/feed_keyboard_shortcuts.dart';
import 'package:openvine/utils/semantics_announcement.dart';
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
import 'package:openvine/widgets/video_feed_item/video_interactions_server_counts_sync.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// Plays [episodes] as one video from [startIndex], with the playing
/// episode's overlay over it and [bottomBarBuilder]'s bar under it.
///
/// One player holds every episode as a clip that ends where both its picture
/// and its sound do, so an episode runs into the next without a gap in the
/// sound: what a music video split into episodes needs. When the last episode
/// ends, the series starts again from the first. A swipe up or down, or the
/// arrow keys, move between episodes as in any feed.
///
/// Calls [onUnavailable] with the episode playing when the episodes cannot be
/// played this way, so the host can play them one at a time from there, and
/// [onEpisodeShown] whenever another episode shows, so it also can when it
/// stops playing them this way itself.
class SeriesContinuousPlayer extends ConsumerWidget {
  /// Creates the player.
  const SeriesContinuousPlayer({
    required this.episodes,
    required this.startIndex,
    required this.listName,
    required this.onExit,
    required this.onUnavailable,
    this.onEpisodeShown,
    this.onViewerPauseChanged,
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

  /// Tracks the viewer's pause or explicit-Play hold for a player handoff.
  final ValueChanged<bool>? onViewerPauseChanged;

  /// Where the viewer came from, for view analytics.
  final ViewTrafficSource trafficSource;

  /// Builds the bar under the player, such as the series' episode strip.
  final FullscreenFeedBottomBarBuilder? bottomBarBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocProvider(
      create: (context) {
        final playback = SeriesContinuousPlaybackCubit(
          player: DivineVideoPlayerController(
            useTexture: true,
            debugLabel: 'series-continuous',
          ),
          // Read at every load: the cache holds more episodes by then.
          clipFor: (episode) =>
              ref.read(continuousEpisodeClipProvider)(episode),
          episodes: episodes,
          startIndex: startIndex,
          // Muted in the feed is muted here too.
          volume: context.read<VideoVolumeCubit>().state.volume,
          isHostForeground: ref.read(playbackEligibleProvider),
        );
        unawaited(playback.start());
        return playback;
      },
      child: _SeriesContinuousView(
        episodes: episodes,
        listName: listName,
        onExit: onExit,
        onUnavailable: onUnavailable,
        onEpisodeShown: onEpisodeShown,
        onViewerPauseChanged: onViewerPauseChanged,
        trafficSource: trafficSource,
        bottomBarBuilder: bottomBarBuilder,
      ),
    );
  }
}

/// What a series playing as one video shows of its
/// [SeriesContinuousPlaybackCubit].
class _SeriesContinuousView extends ConsumerStatefulWidget {
  const _SeriesContinuousView({
    required this.episodes,
    required this.listName,
    required this.onExit,
    required this.onUnavailable,
    required this.onEpisodeShown,
    required this.onViewerPauseChanged,
    required this.trafficSource,
    required this.bottomBarBuilder,
  });

  final List<VideoEvent> episodes;
  final String listName;
  final VoidCallback onExit;
  final ValueChanged<int> onUnavailable;
  final ValueChanged<VideoEvent>? onEpisodeShown;
  final ValueChanged<bool>? onViewerPauseChanged;
  final ViewTrafficSource trafficSource;
  final FullscreenFeedBottomBarBuilder? bottomBarBuilder;

  @override
  ConsumerState<_SeriesContinuousView> createState() =>
      _SeriesContinuousViewState();
}

class _SeriesContinuousViewState extends ConsumerState<_SeriesContinuousView> {
  final _heartTrigger = ValueNotifier<HeartTrigger?>(null);
  var _heartTriggerId = 0;

  /// Whether the "…" menu is open. It covers the player like a sheet would,
  /// so the series waits on the episode its edit and delete act on.
  bool _menuOpen = false;
  bool? _lastHostForeground;

  @override
  void initState() {
    super.initState();
    final state = context.read<SeriesContinuousPlaybackCubit>().state;
    widget.onEpisodeShown?.call(state.currentEpisode);
    widget.onViewerPauseChanged?.call(state.pausedByViewer);
  }

  @override
  void didUpdateWidget(_SeriesContinuousView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.episodes, widget.episodes)) {
      context.read<SeriesContinuousPlaybackCubit>().episodesChanged(
        widget.episodes,
      );
    }
  }

  /// Plays the next episode, or the first one after the last, as the series
  /// itself does.
  void _showNextEpisode() {
    final playback = context.read<SeriesContinuousPlaybackCubit>();
    final count = playback.state.episodes.length;
    if (count < 2) return;
    playback.jumpTo((playback.state.episodeIndex + 1) % count);
  }

  /// Plays the episode before, if there is one.
  void _showPreviousEpisode() {
    final playback = context.read<SeriesContinuousPlaybackCubit>();
    playback.jumpTo(playback.state.episodeIndex - 1);
  }

  void _toggleMute() {
    final volume = context.read<VideoVolumeCubit>();
    final wasMuted = volume.state.isMuted;
    volume.toggleMute();
    announceDetached(
      context,
      wasMuted ? context.l10n.videoPlayerUnmute : context.l10n.videoPlayerMute,
      description: 'announce mute toggle',
      logName: 'SeriesContinuousPlayer',
    );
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
    _heartTrigger.dispose();
    super.dispose();
  }

  bool _isExposed({required bool hostForeground}) {
    final branchSelected = AppShellBranchActivity.selectionOf(context);
    final overlay = ref.watch(overlayVisibilityProvider);
    final branchCovered =
        branchSelected != null &&
        (ref.watch(shellObscuredProvider) || overlay.hasVisibleOverlay);
    final routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    return routeCurrent &&
        branchSelected != false &&
        !branchCovered &&
        hostForeground;
  }

  @override
  Widget build(BuildContext context) {
    final playback = context.read<SeriesContinuousPlaybackCubit>();
    final hostForeground = ref.watch(playbackEligibleProvider);
    final exposed = _isExposed(hostForeground: hostForeground) && !_menuOpen;
    if (exposed != playback.state.exposed ||
        hostForeground != _lastHostForeground) {
      _lastHostForeground = hostForeground;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          playback.exposureChanged(
            exposed: exposed,
            hostForeground: hostForeground,
          );
        }
      });
    }
    // Everything but the progress, which moves with every frame.
    final view = context.select(
      (SeriesContinuousPlaybackCubit playback) => (
        episodeIndex: playback.state.episodeIndex,
        shownIds: playback.state.shownIds,
        ready: playback.state.isReady,
        pictureShown: playback.state.pictureShown,
      ),
    );
    // The cubit holds these episodes already; the newest copies of them
    // carry the newest counts and texts.
    final episodes = widget.episodes;
    final episodeIndex = view.episodeIndex;
    final episode = episodes[episodeIndex];
    final controller = view.ready ? playback.player : null;
    final bottomBar = widget.bottomBarBuilder?.call(
      context,
      FullscreenFeedBottomBarState(
        videos: episodes,
        currentIndex: episodeIndex,
        jumpTo: playback.jumpTo,
      ),
    );
    final colors = context.vineColors;
    // Keep the first poster during a normal load. Episode navigation before
    // explicit Play or removal of that episode changes which poster belongs.
    final startingEpisode = playback.state.startingEpisode;
    final poster =
        !playback.player.requiresExplicitPlayback &&
            episodes.any((candidate) => candidate.id == startingEpisode.id)
        ? startingEpisode
        : episode;

    return MultiBlocListener(
      listeners: [
        BlocListener<
          SeriesContinuousPlaybackCubit,
          SeriesContinuousPlaybackState
        >(
          listenWhen: (previous, current) =>
              !previous.isFailed && current.isFailed,
          listener: (context, state) =>
              widget.onUnavailable(state.episodeIndex),
        ),
        BlocListener<
          SeriesContinuousPlaybackCubit,
          SeriesContinuousPlaybackState
        >(
          listenWhen: (previous, current) =>
              !identical(previous.currentEpisode, current.currentEpisode),
          listener: (context, state) =>
              widget.onEpisodeShown?.call(state.currentEpisode),
        ),
        BlocListener<
          SeriesContinuousPlaybackCubit,
          SeriesContinuousPlaybackState
        >(
          listenWhen: (previous, current) =>
              previous.pausedByViewer != current.pausedByViewer,
          listener: (context, state) =>
              widget.onViewerPauseChanged?.call(state.pausedByViewer),
        ),
        BlocListener<
          SeriesContinuousPlaybackCubit,
          SeriesContinuousPlaybackState
        >(
          listenWhen: (previous, current) =>
              previous.progress != current.progress,
          listener: (context, state) {
            final progress = PlaybackProgressScope.maybeOf(context);
            if (progress != null) progress.value = state.progress;
          },
        ),
        BlocListener<VideoVolumeCubit, VideoVolumeState>(
          listener: (context, state) => playback.setVolume(state.volume),
        ),
      ],
      child: Scaffold(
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
          // Mute, captions, and edit and delete for the creator's own
          // episodes, as over any other video.
          customActions: [
            FeedSettingsMenu(
              video: episode,
              onOpenChanged: (open) {
                if (mounted) setState(() => _menuOpen = open);
              },
            ),
          ],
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
                  child: FeedKeyboardShortcuts(
                    isActive: exposed,
                    commandsEnabled: exposed,
                    onPreviousVideo: _showPreviousEpisode,
                    onNextVideo: _showNextEpisode,
                    onTogglePlayback: playback.togglePlayback,
                    onToggleMute: _toggleMute,
                    child: _EpisodeSwipe(
                      onNext: _showNextEpisode,
                      onPrevious: _showPreviousEpisode,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (playback.player.isInitialized)
                            VideoItemWidget(
                              controller: playback.player,
                              shouldPortraitExpand: feedFillsViewport(
                                shouldPortraitExpand: true,
                                largeScreenLayout:
                                    AdaptiveLayoutScope.isEnabledOf(
                                      context,
                                    ),
                                window: MediaQuery.sizeOf(context),
                              ),
                            ),
                          if (!view.pictureShown && poster.thumbnailUrl != null)
                            IgnorePointer(
                              child: VineCachedImage(
                                imageUrl: poster.thumbnailUrl!,
                              ),
                            ),
                          for (final (index, shown) in episodes.indexed)
                            if (view.shownIds.contains(shown.id))
                              _EpisodeSession(
                                key: ValueKey(shown.id),
                                episode: shown,
                                episodeIndex: index,
                                controller: controller,
                                isVisible: exposed,
                                trafficSource: widget.trafficSource,
                                overlay: index == episodeIndex
                                    ? _EpisodeOverlay(
                                        episode: episode,
                                        episodeIndex: episodeIndex,
                                        controller: controller,
                                        listName: widget.listName,
                                        isVisible: exposed,
                                        heartTrigger: _heartTrigger,
                                        onTap: playback.togglePlayback,
                                        onDoubleTapDown: _likeOnDoubleTap,
                                      )
                                    : null,
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ?bottomBar,
          ],
        ),
      ),
    );
  }
}

/// Moves between episodes on a vertical swipe over [child], as a feed does.
class _EpisodeSwipe extends StatefulWidget {
  const _EpisodeSwipe({
    required this.onNext,
    required this.onPrevious,
    required this.child,
  });

  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final Widget child;

  @override
  State<_EpisodeSwipe> createState() => _EpisodeSwipeState();
}

class _EpisodeSwipeState extends State<_EpisodeSwipe> {
  /// How fast a swipe must end, in logical pixels a second, to count however
  /// short it was.
  static const _minFlingVelocity = 300.0;

  /// How much of the height a slower drag must cover to count.
  static const _minDragFraction = 0.2;

  double _dragged = 0;

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final height = context.size?.height ?? 0;
    final flung = velocity.abs() >= _minFlingVelocity;
    if (!flung && _dragged.abs() < height * _minDragFraction) return;
    final direction = flung ? velocity : _dragged;
    if (direction < 0) {
      widget.onNext();
    } else if (direction > 0) {
      widget.onPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: (_) => _dragged = 0,
      onVerticalDragUpdate: (details) => _dragged += details.delta.dy,
      onVerticalDragEnd: _onDragEnd,
      child: widget.child,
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
              isRelayReady: () {
                final client = ref.read(nostrServiceProvider);
                return client.isInitialized && client.connectedRelayCount > 0;
              },
              relayReadyStream: () => ref
                  .read(nostrServiceProvider)
                  .relayStatusStream
                  .map(
                    (statuses) =>
                        statuses.values.any((status) => status.isConnected),
                  ),
            )
            ..add(const VideoInteractionsSubscriptionRequested())
            ..add(const VideoInteractionsFetchRequested()),
      child: VideoInteractionsServerCountsSync(
        video: episode,
        child: VideoInteractionsRestrictionListener(
          child: Builder(
            builder: (context) => Stack(
              children: [
                Positioned.fill(
                  child: PlayerGestureSurface(
                    interactiveReady: controller != null,
                    requiresExplicitPlayback:
                        controller?.requiresExplicitPlayback ?? false,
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
