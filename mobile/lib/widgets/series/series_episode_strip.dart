// ABOUTME: The strip of a series' episodes under the player: each episode's
// ABOUTME: number and how much was watched, with a tap to jump to it.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/widgets/series/series_episodes_sheet.dart';
import 'package:openvine/widgets/series/series_start_nudge.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// The bell after a series' last episode: whether the viewer is told about
/// new episodes, whether a tap is asking the relays for that again, and the
/// toggle, null while it cannot be tapped.
typedef SeriesFollowControl = ({
  bool isFollowing,
  bool isChecking,
  VoidCallback? onToggle,
});

/// Whether a video's thumbnail must be withheld behind a content warning.
typedef ThumbnailWarningCheck = bool Function(VideoEvent video);

bool _defaultIsThumbnailWarned(VideoEvent video) => video.warnLabels.isNotEmpty;

/// The episodes of a series in a row under the player.
///
/// Reads its slots from the nearest [SeriesEpisodeStripCubit], which it keeps
/// in step with [series] and [player], and the playing episode's progress from the
/// nearest [PlaybackProgressScope]. Keeps the playing episode in view, and
/// shows the cubit's offer to start from the first episode above itself.
/// Given [follow], a bell for the next episode closes the row.
class SeriesEpisodeStrip extends StatefulWidget {
  /// Creates a [SeriesEpisodeStrip].
  const SeriesEpisodeStrip({
    required this.series,
    required this.player,
    required this.onOpenSeries,
    this.follow,
    this.isThumbnailWarned = _defaultIsThumbnailWarned,
    super.key,
  });

  /// The bell after the last episode that asks to be told about the next
  /// one, or null to leave it out.
  final SeriesFollowControl? follow;

  /// Whether an episode's thumbnail must be withheld behind a content warning.
  final ThumbnailWarningCheck isThumbnailWarned;

  /// Leaves the player for the series' page, from the episodes sheet.
  final VoidCallback onOpenSeries;

  /// How far up the strip is dragged before it opens the episodes sheet.
  static const double openDragDistance = 24;

  /// How fast an upward fling opens the episodes sheet, in points per second.
  static const double openFlingVelocity = 300;

  /// The series whose episodes the strip shows.
  final CuratedList series;

  /// The player the strip sits under.
  final FullscreenFeedBottomBarState player;

  /// Space between the top of the strip and the thumbnails.
  static const double topPadding = 14;

  /// Space before the first thumbnail and after the last.
  static const double sidePadding = 16;

  /// Space under the thumbnails when the device has no bottom inset.
  static const double minBottomPadding = 12;

  /// Width of the fade over each edge that has more episodes past it.
  static const double edgeFadeWidth = 48;

  /// Distance from one thumbnail to the next: the design's 44 wide plus 8
  /// apart, with each touch target 48 wide.
  static const double pitch = DivineEpisodeThumb.thumbnailWidth + 8;

  /// Height of the strip above the bottom safe area.
  static const double contentHeight = topPadding + DivineEpisodeThumb.height;

  /// The margin that floats a snack bar above the strip, where the start
  /// nudge sits, instead of over the episodes and the bell.
  ///
  /// A floating snack bar already clears the bottom safe area.
  static EdgeInsets snackBarMarginOf(BuildContext context) {
    final safeArea = MediaQuery.viewPaddingOf(context).bottom;
    return EdgeInsets.only(
      left: SeriesStartNudge.sideMargin,
      right: SeriesStartNudge.sideMargin,
      bottom:
          contentHeight +
          math.max(0, minBottomPadding - safeArea) +
          SeriesStartNudge.gap,
    );
  }

  @override
  State<SeriesEpisodeStrip> createState() => _SeriesEpisodeStripState();
}

class _SeriesEpisodeStripState extends State<SeriesEpisodeStrip> {
  final _scrollController = ScrollController();

  /// Places the start nudge above the strip, over the player.
  final _startNudgeLink = LayerLink();
  final _startNudgePortal = OverlayPortalController();

  /// How far up the current vertical drag has gone.
  double _dragDistance = 0;

  /// Whether the episodes sheet is open, so one drag opens it once.
  bool _isSheetOpen = false;

  Future<void> _openSheet() async {
    if (_isSheetOpen) return;
    _isSheetOpen = true;
    context.read<SeriesEpisodeStripCubit>().dismissStartNudge();
    await SeriesEpisodesSheet.show(
      context,
      series: widget.series,
      onJump: widget.player.jumpTo,
      onOpenSeries: widget.onOpenSeries,
      isThumbnailWarned: widget.isThumbnailWarned,
    );
    _isSheetOpen = false;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDistance -= details.delta.dy;
    if (_dragDistance >= SeriesEpisodeStrip.openDragDistance) {
      _openSheet().ignore();
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if ((details.primaryVelocity ?? 0) <=
        -SeriesEpisodeStrip.openFlingVelocity) {
      _openSheet().ignore();
    }
    _dragDistance = 0;
  }

  /// Whether episodes lie past the start edge, and past the end edge.
  ({bool start, bool end}) _overflow = (start: false, end: false);

  bool _onScrollMetrics(Notification notification) {
    final metrics = switch (notification) {
      ScrollMetricsNotification(:final metrics) => metrics,
      ScrollUpdateNotification(:final metrics) => metrics,
      _ => null,
    };
    if (metrics == null) return false;
    final overflow = (
      start: metrics.extentBefore > 0,
      end: metrics.extentAfter > 0,
    );
    if (overflow != _overflow) setState(() => _overflow = overflow);
    return false;
  }

  @override
  void initState() {
    super.initState();
    _startNudgePortal.show();
    _reportPlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = context.read<SeriesEpisodeStripCubit>().state;
      if (current.currentSlotIndex case final index?) {
        _scrollTo(index, animate: false);
      }
    });
  }

  @override
  void didUpdateWidget(SeriesEpisodeStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.series != widget.series ||
        !identical(oldWidget.player.videos, widget.player.videos) ||
        oldWidget.player.currentIndex != widget.player.currentIndex) {
      _reportPlayer();
    }
  }

  void _reportPlayer() {
    context.read<SeriesEpisodeStripCubit>().playerChanged(
      series: widget.series,
      videos: widget.player.videos,
      currentIndex: widget.player.currentIndex,
    );
  }

  void _scrollTo(int slotIndex, {bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final itemCenter =
        SeriesEpisodeStrip.sidePadding +
        slotIndex * SeriesEpisodeStrip.pitch +
        DivineEpisodeThumb.minTouchWidth / 2;
    final offset = (itemCenter - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (!animate || MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(offset);
    } else {
      _scrollController
          .animateTo(
            offset,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          )
          .ignore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slots = context.select(
      (SeriesEpisodeStripCubit cubit) => cubit.state.slots,
    );
    return CompositedTransformTarget(
      link: _startNudgeLink,
      child: OverlayPortal(
        controller: _startNudgePortal,
        overlayChildBuilder: (_) => SeriesStartNudge(
          link: _startNudgeLink,
          onJump: widget.player.jumpTo,
        ),
        child: BlocListener<SeriesEpisodeStripCubit, SeriesEpisodeStripState>(
          listenWhen: (previous, current) =>
              current.currentSlotIndex != null &&
              previous.currentSlotIndex != current.currentSlotIndex,
          listener: (context, state) =>
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _scrollTo(state.currentSlotIndex!);
              }),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (_) => _dragDistance = 0,
            onVerticalDragUpdate: _onDragUpdate,
            onVerticalDragEnd: _onDragEnd,
            child: ColoredBox(
              color: context.vineColors.surface,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(
                  bottom: SeriesEpisodeStrip.minBottomPadding,
                ),
                child: Semantics(
                  container: true,
                  label: context.l10n.seriesStripLabel,
                  customSemanticsActions: {
                    CustomSemanticsAction(
                      label: context.l10n.seriesStripShowAllEpisodes,
                    ): () =>
                        _openSheet().ignore(),
                  },
                  child: SizedBox(
                    height: SeriesEpisodeStrip.contentHeight,
                    child: Stack(
                      children: [
                        NotificationListener<Notification>(
                          onNotification: _onScrollMetrics,
                          child: ListView.separated(
                            controller: _scrollController,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsetsDirectional.only(
                              start: SeriesEpisodeStrip.sidePadding,
                              end: SeriesEpisodeStrip.sidePadding,
                              top: SeriesEpisodeStrip.topPadding,
                            ),
                            itemCount:
                                slots.length + (widget.follow == null ? 0 : 1),
                            separatorBuilder: (_, _) => const SizedBox(
                              width:
                                  SeriesEpisodeStrip.pitch -
                                  DivineEpisodeThumb.minTouchWidth,
                            ),
                            itemBuilder: (context, index) =>
                                index < slots.length
                                ? _EpisodeItem(
                                    slot: slots[index],
                                    onJump: widget.player.jumpTo,
                                    isThumbnailWarned: widget.isThumbnailWarned,
                                  )
                                : _FollowItem(
                                    nextEpisode: slots.length + 1,
                                    follow: widget.follow!,
                                  ),
                          ),
                        ),
                        _EdgeFade(
                          edge: _Edge.start,
                          isVisible: _overflow.start,
                        ),
                        _EdgeFade(
                          edge: _Edge.end,
                          isVisible: _overflow.end,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bell after the last episode, standing for the next one.
class _FollowItem extends StatelessWidget {
  const _FollowItem({required this.nextEpisode, required this.follow});

  final int nextEpisode;
  final SeriesFollowControl follow;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final episode = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(nextEpisode);
    final onToggle = follow.onToggle;
    return DivineEpisodeFollowTile(
      episodeLabel: episode,
      isFollowing: follow.isFollowing,
      isBusy: follow.isChecking,
      onTap: onToggle == null
          ? null
          : () {
              // The bell's confirmation takes the nudge's place.
              context.read<SeriesEpisodeStripCubit>().dismissStartNudge();
              onToggle();
            },
      semanticLabel: follow.isChecking
          ? l10n.commonLoading
          : l10n.seriesStripNotifyNextEpisode(episode),
    );
  }
}

/// An edge of the strip, mirrored for right-to-left text.
enum _Edge { start, end }

/// Fades the strip's [edge] into its background while more episodes lie
/// past it, as in the design.
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.edge, required this.isVisible});

  final _Edge edge;
  final bool isVisible;

  @override
  Widget build(BuildContext context) {
    final background = context.vineColors.surface;
    final isStart = edge == _Edge.start;
    return PositionedDirectional(
      top: 0,
      bottom: 0,
      start: isStart ? 0 : null,
      end: isStart ? null : 0,
      width: SeriesEpisodeStrip.edgeFadeWidth,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: isVisible ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: isStart
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                end: isStart
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                colors: [background.withValues(alpha: 0), background],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One slot of the strip, following the player's progress while it plays.
class _EpisodeItem extends StatelessWidget {
  const _EpisodeItem({
    required this.slot,
    required this.onJump,
    required this.isThumbnailWarned,
  });

  final SeriesEpisodeSlot slot;
  final ValueChanged<int> onJump;
  final ThumbnailWarningCheck isThumbnailWarned;

  @override
  Widget build(BuildContext context) {
    final progress = PlaybackProgressScope.maybeOf(context);
    final video = slot.video;
    final hideThumbnail = video != null && isThumbnailWarned(video);
    if (slot.progress != SeriesEpisodeProgress.playing ||
        progress == null ||
        video == null) {
      return _EpisodeThumb(
        slot: slot,
        onJump: onJump,
        hideThumbnail: hideThumbnail,
      );
    }
    return ValueListenableBuilder<PlaybackProgress?>(
      valueListenable: progress,
      builder: (context, value, _) => _EpisodeThumb(
        slot: slot,
        onJump: onJump,
        hideThumbnail: hideThumbnail,
        progress: value?.videoId == video.id ? value!.fraction : 0,
      ),
    );
  }
}

class _EpisodeThumb extends StatelessWidget {
  const _EpisodeThumb({
    required this.slot,
    required this.onJump,
    required this.hideThumbnail,
    this.progress = 0,
  });

  final SeriesEpisodeSlot slot;
  final ValueChanged<int> onJump;
  final bool hideThumbnail;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final episode = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(slot.number);
    final thumbnailUrl = hideThumbnail ? null : slot.video?.thumbnailUrl;
    final playerIndex = slot.playerIndex;
    final status = switch (slot.progress) {
      SeriesEpisodeProgress.watched => DivineEpisodeThumbStatus.watched,
      SeriesEpisodeProgress.playing => DivineEpisodeThumbStatus.current,
      SeriesEpisodeProgress.unwatched => DivineEpisodeThumbStatus.unwatched,
    };
    return DivineEpisodeThumb(
      episodeLabel: episode,
      status: status,
      progress: progress,
      isNew: slot.isNew,
      semanticLabel: switch (slot) {
        SeriesEpisodeSlot(video: null) => l10n.seriesStripEpisodeUnavailable(
          episode,
        ),
        SeriesEpisodeSlot(progress: SeriesEpisodeProgress.playing) =>
          l10n.seriesStripEpisodePlaying(episode),
        SeriesEpisodeSlot(progress: SeriesEpisodeProgress.watched) =>
          l10n.seriesStripEpisodeWatched(episode),
        SeriesEpisodeSlot(isNew: true) => l10n.seriesStripEpisodeNew(episode),
        _ => l10n.seriesStripEpisodeNotWatched(episode),
      },
      thumbnail: thumbnailUrl == null
          ? null
          : VineCachedImage(
              imageUrl: thumbnailUrl,
              memCacheWidth: _thumbnailCacheWidth,
            ),
      onTap: playerIndex == null || status == DivineEpisodeThumbStatus.current
          ? null
          : () => onJump(playerIndex),
    );
  }

  /// Decodes thumbnails near their drawn size at 3x.
  static const _thumbnailCacheWidth = 132;
}
