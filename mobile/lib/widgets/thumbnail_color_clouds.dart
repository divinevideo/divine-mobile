// ABOUTME: Soft colour clouds that stand in for a video's missing picture
// ABOUTME: Shared by feed thumbnails, list fans, and library clips and drafts

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Soft, low-brightness colour clouds drawn in place of a video's picture.
///
/// [seed] picks one of [VineTheme.darkThumbnailPlaceholderPalettes], so the
/// same seed always draws the same clouds.
class ThumbnailColorClouds extends StatelessWidget {
  const ThumbnailColorClouds({required this.seed, super.key});

  /// Picks the palette; pass a stable id, such as a video's, clip's or
  /// draft's, or a list's id with the fan slot's index.
  final String seed;

  @override
  Widget build(BuildContext context) {
    final hash = seed.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    const palettes = VineTheme.darkThumbnailPlaceholderPalettes;
    final palette = palettes[hash % palettes.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: palette.tintCenter,
          radius: 1,
          colors: [palette.tint, palette.base],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: palette.glowCenter,
            radius: 0.9,
            colors: [palette.glow, palette.glow.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
