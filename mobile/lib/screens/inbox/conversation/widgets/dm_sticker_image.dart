// ABOUTME: A Divine sticker as a direct message shows it: the bundled still
// ABOUTME: image, or the published moving one once it has loaded.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/utils/animated_sticker.dart';

/// Draws [sticker] in a square of [size].
///
/// A moving sticker shows its still image while the moving one loads, when it
/// cannot be loaded, where this build downloads no animated stickers, and
/// when the system asks for reduced motion.
class DmStickerImage extends StatelessWidget {
  const DmStickerImage({required this.sticker, required this.size, super.key});

  final DmStickerContent sticker;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = DivineSticker(sticker: sticker.name, size: size);
    if (!sticker.animated || MediaQuery.disableAnimationsOf(context)) {
      return still;
    }
    final image = animatedStickerImageAt(
      DmSticker.animatedUrlFor(sticker.name),
    );
    if (image == null) return still;

    return Image(
      image: image,
      width: size,
      height: size,
      fit: BoxFit.contain,
      // The surrounding Semantics already names the sticker.
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, _) => frame == null ? still : child,
      errorBuilder: (_, _, _) => still,
    );
  }
}
