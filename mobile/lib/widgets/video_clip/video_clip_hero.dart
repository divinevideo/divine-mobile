// ABOUTME: Shared Hero helpers for video clip grid-to-preview transitions
// ABOUTME: Keeps tags and decorative fallback thumbnails consistent

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/thumbnail_color_clouds.dart';

String videoClipPreviewHeroTag(String clipId) => 'Video-Clip-Preview-$clipId';

/// The tile a clip or draft shows in place of a thumbnail it does not have:
/// soft colour clouds with an [icon] in its centre.
///
/// The colours are the feed's for a video without a picture, picked by
/// [seed], so the library's clip grid, the clip preview and the drafts list
/// match the feed and tell neighbouring items apart. They stand in for a
/// picture, so they and the icon on them stay the same in light and dark
/// mode.
///
/// It paints its own ground because the grid card's background sits
/// *outside* the card's [Hero]: a shuttle flying in the navigator overlay
/// would otherwise show a bare icon over the scrim instead of the tile the
/// user just tapped.
class VideoClipThumbnailPlaceholder extends StatelessWidget {
  const VideoClipThumbnailPlaceholder({
    required this.seed,
    this.icon = DivineIconName.videoCamera,
    this.iconSize = 24,
    super.key,
  });

  /// Picks the colours; pass the clip's or draft's id.
  final String seed;

  /// The glyph in the centre: a camera for a clip, a film slate for a draft.
  final DivineIconName icon;

  /// The glyph's size. The default suits a grid tile: the camera glyph is
  /// about 1.6 times as wide as it is tall, so anything larger crowds a
  /// five-column grid tile.
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    // Every caller hands this the tight constraints of a full tile, so the
    // icon is centred; unwrapped, it would be stretched across the tile.
    return Stack(
      fit: StackFit.expand,
      children: [
        ThumbnailColorClouds(seed: seed),
        Center(
          child: DivineIcon(
            icon: icon,
            color: VineTheme.secondaryText,
            size: iconSize,
          ),
        ),
      ],
    );
  }
}
