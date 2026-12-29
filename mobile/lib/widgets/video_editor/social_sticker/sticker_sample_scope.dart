// ABOUTME: Tells a sticker's preview which of its texts are a sample standing
// ABOUTME: in for what the creator has not filled in, and draws those lighter.

import 'package:flutter/widgets.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';

/// Marks the sticker in [child] as a preview that shows a sample wherever
/// [filledIn], the sticker as its creator has it so far, is still empty.
///
/// Nothing provides one on the canvas, in the frames or in the player, where
/// a sticker shows only what its creator filled in.
class StickerSampleScope extends InheritedWidget {
  const StickerSampleScope({
    required this.filledIn,
    required super.child,
    super.key,
  });

  final SocialStickerData filledIn;

  /// Whether the text drawn for what [textOf] reads off a sticker is a
  /// sample: the creator has left it blank.
  static bool isSample(
    BuildContext context,
    String? Function(SocialStickerData filledIn) textOf,
  ) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<StickerSampleScope>();
    return scope != null && (textOf(scope.filledIn)?.trim().isEmpty ?? true);
  }

  @override
  bool updateShouldNotify(StickerSampleScope oldWidget) =>
      filledIn != oldWidget.filledIn;
}

/// Draws [child] lighter while it [isSample], so a sample does not pass for
/// something the creator filled in.
class StickerSampleFade extends StatelessWidget {
  const StickerSampleFade({
    required this.isSample,
    required this.child,
    super.key,
  });

  /// How much of a sample shows.
  static const double opacity = 0.45;

  /// [style] as light as a sample is drawn, for a part of a line of text.
  static TextStyle styleOf(TextStyle style) {
    Color faded(Color color) => color.withValues(alpha: color.a * opacity);
    return style.copyWith(
      color: switch (style.color) {
        final color? => faded(color),
        null => null,
      },
      shadows: [
        for (final shadow in style.shadows ?? const <Shadow>[])
          Shadow(
            color: faded(shadow.color),
            offset: shadow.offset,
            blurRadius: shadow.blurRadius,
          ),
      ],
    );
  }

  final bool isSample;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      isSample ? Opacity(opacity: opacity, child: child) : child;
}
