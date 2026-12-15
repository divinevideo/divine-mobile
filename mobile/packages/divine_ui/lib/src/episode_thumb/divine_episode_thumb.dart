// ABOUTME: One episode in a series' episode strip: its picture, its number
// ABOUTME: and a bar showing how much of it the viewer has watched.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Where the viewer is with one episode of a series.
enum DivineEpisodeThumbStatus {
  /// Watched to the end before: the picture is dimmed and the bar full.
  watched,

  /// Playing now: outlined, with the bar showing how far it has played.
  current,

  /// Not watched yet: the bar is empty.
  unwatched,
}

/// An episode thumbnail for a series' episode strip.
///
/// Shows [thumbnail] at 44×78 with the episode's [episodeLabel] in its
/// corner and a progress bar under it, so a row of them reads like a stories
/// paginator. Without [showsProgress] it is the picture alone, for a strip
/// where no one has watched anything yet. The touch target is at least 48 dp
/// wide. The empty picture and
/// bar follow the appearance; the label and scrim sit on the picture, so they
/// stay fixed.
class DivineEpisodeThumb extends StatelessWidget {
  /// Creates a [DivineEpisodeThumb].
  const DivineEpisodeThumb({
    required this.episodeLabel,
    required this.status,
    this.progress = 0,
    this.showsProgress = true,
    this.isNew = false,
    this.thumbnail,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  /// Thumbnail width, as in the design.
  static const double thumbnailWidth = 44;

  /// Thumbnail height, as in the design.
  static const double thumbnailHeight = 78;

  /// The narrowest a thumb's touch target gets.
  static const double minTouchWidth = 48;

  /// Space between the picture and the progress bar.
  static const double barGap = 6;

  /// Height of the progress bar.
  static const double barHeight = 3;

  /// The thumb's full height: picture, gap and bar.
  static const double height = thumbnailHeight + barGap + barHeight;

  /// Darkens a watched episode's picture, as in the design.
  static const watchedDim = Color(0x73000000);

  /// The episode number, already formatted for the viewer's locale.
  final String episodeLabel;

  /// Whether the episode is watched, playing or not watched yet.
  final DivineEpisodeThumbStatus status;

  /// How far the current episode has played, from 0 to 1. Ignored unless
  /// [status] is [DivineEpisodeThumbStatus.current].
  final double progress;

  /// Whether the progress bar shows under the picture. Turn it off where
  /// watching has no meaning, such as a creator's own unposted episodes.
  final bool showsProgress;

  /// Whether the episode came out since the viewer last watched the series.
  final bool isNew;

  /// The episode's picture. A plain surface shows while it is null, as for
  /// an episode that has not loaded.
  final Widget? thumbnail;

  /// Called when the thumb is tapped.
  final VoidCallback? onTap;

  /// What a screen reader announces, such as "Episode 4, watched". Pass a
  /// localized label; the fallback is the bare episode label.
  final String? semanticLabel;

  double get _filled => switch (status) {
    DivineEpisodeThumbStatus.watched => 1,
    DivineEpisodeThumbStatus.current => progress.clamp(0, 1).toDouble(),
    DivineEpisodeThumbStatus.unwatched => 0,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // The playing episode takes no tap, so it is not announced as a button.
      button: onTap != null,
      selected: status == DivineEpisodeThumbStatus.current,
      label: semanticLabel ?? episodeLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: minTouchWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: barGap,
            children: [
              _Picture(
                episodeLabel: episodeLabel,
                status: status,
                isNew: isNew,
                thumbnail: thumbnail,
              ),
              if (showsProgress) _ProgressBar(filled: _filled),
            ],
          ),
        ),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture({
    required this.episodeLabel,
    required this.status,
    required this.isNew,
    required this.thumbnail,
  });

  final String episodeLabel;
  final DivineEpisodeThumbStatus status;
  final bool isNew;
  final Widget? thumbnail;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return SizedBox(
      width: DivineEpisodeThumb.thumbnailWidth,
      height: DivineEpisodeThumb.thumbnailHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: context.vineColors.containerLow),
                  // The scrim keeps the white number legible over a picture.
                  if (thumbnail case final thumbnail?) ...[
                    thumbnail,
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), VineTheme.scrim50],
                          stops: [0.5, 1],
                        ),
                      ),
                    ),
                  ],
                  if (status == DivineEpisodeThumbStatus.watched)
                    const ColoredBox(color: DivineEpisodeThumb.watchedDim),
                ],
              ),
            ),
          ),
          if (status == DivineEpisodeThumbStatus.current)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: VineTheme.vineGreen, width: 2),
                ),
              ),
            ),
          PositionedDirectional(
            start: 6,
            bottom: 6,
            child: MediaQuery.withNoTextScaling(
              child: Text(
                episodeLabel,
                style: VineTheme.labelSmallFont(
                  // Without a picture the number sits on the bare surface.
                  color: thumbnail == null
                      ? context.vineColors.primaryText
                      : VineTheme.whiteText,
                ),
              ),
            ),
          ),
          if (isNew)
            const PositionedDirectional(top: 5, end: 5, child: _NewDot()),
        ],
      ),
    );
  }
}

class _NewDot extends StatelessWidget {
  const _NewDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: VineTheme.vineGreen,
        shape: BoxShape.circle,
        border: Border.all(color: context.vineColors.surface, width: 2),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.filled});

  final double filled;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        width: DivineEpisodeThumb.thumbnailWidth,
        height: DivineEpisodeThumb.barHeight,
        child: ColoredBox(
          color: context.vineColors.containerLow,
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: filled,
            heightFactor: 1,
            child: const ColoredBox(color: VineTheme.vineGreen),
          ),
        ),
      ),
    );
  }
}
