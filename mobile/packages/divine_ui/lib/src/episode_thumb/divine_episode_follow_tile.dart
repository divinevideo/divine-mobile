// ABOUTME: The slot after a series' last episode in its episode strip: a
// ABOUTME: bell for the next episode, to follow the series until it drops.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The tile after the last [DivineEpisodeThumb] in a series' strip, standing
/// for the episode still to come.
///
/// Shows a bell and the next episode's [episodeLabel] inside a dashed
/// outline, sized like an episode thumb with an empty bar. While
/// [isFollowing], the outline turns solid and it and the bell turn green.
class DivineEpisodeFollowTile extends StatelessWidget {
  /// Creates a [DivineEpisodeFollowTile].
  const DivineEpisodeFollowTile({
    required this.episodeLabel,
    required this.isFollowing,
    this.isBusy = false,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  /// Width of the outline.
  static const double borderWidth = 1.5;

  /// Length of each dash in the outline.
  static const double dashLength = 4;

  /// Length of each gap between the outline's dashes.
  static const double dashGap = 3;

  /// Size of the bell.
  static const double bellSize = 20;

  /// Space above the bell.
  static const double bellTop = 22;

  /// The next episode's number, already formatted for the viewer's locale.
  final String episodeLabel;

  /// Whether the viewer follows the series.
  final bool isFollowing;

  /// Whether a progress indicator takes the bell's place while a tap is being
  /// worked on. Pass a [semanticLabel] that says so.
  final bool isBusy;

  /// Called when the tile is tapped.
  final VoidCallback? onTap;

  /// What a screen reader announces, such as "Get notified when episode 13
  /// drops". Pass a localized label; the fallback is the bare episode label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final accent = colors.isLight
        ? VineTheme.primaryDarkGreen
        : VineTheme.vineGreen;
    return Semantics(
      button: true,
      toggled: isFollowing,
      label: semanticLabel ?? episodeLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: DivineEpisodeThumb.minTouchWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DivineEpisodeThumb.barGap,
            children: [
              SizedBox(
                width: DivineEpisodeThumb.thumbnailWidth,
                height: DivineEpisodeThumb.thumbnailHeight,
                child: CustomPaint(
                  painter: _OutlinePainter(
                    color: isFollowing ? accent : colors.outlineMuted,
                    dashed: !isFollowing,
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: bellTop,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: isBusy
                              ? SizedBox.square(
                                  dimension: bellSize,
                                  child: DivineCircularProgressIndicator(
                                    color: colors.onSurfaceVariant,
                                    strokeWidth: 2,
                                  ),
                                )
                              : DivineIcon(
                                  icon: DivineIconName.bellSimple,
                                  size: bellSize,
                                  color: isFollowing
                                      ? accent
                                      : colors.onSurfaceVariant,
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
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: DivineEpisodeThumb.barHeight),
            ],
          ),
        ),
      ),
    );
  }
}

/// Strokes the tile's rounded outline, dashed or solid.
class _OutlinePainter extends CustomPainter {
  const _OutlinePainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  static const _radius = Radius.circular(8);

  @override
  void paint(Canvas canvas, Size size) {
    const inset = DivineEpisodeFollowTile.borderWidth / 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(inset),
          _radius,
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = DivineEpisodeFollowTile.borderWidth;
    if (!dashed) {
      canvas.drawPath(outline, paint);
      return;
    }
    for (final metric in outline.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(
            distance,
            distance + DivineEpisodeFollowTile.dashLength,
          ),
          paint,
        );
        distance +=
            DivineEpisodeFollowTile.dashLength +
            DivineEpisodeFollowTile.dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) =>
      color != oldDelegate.color || dashed != oldDelegate.dashed;
}
