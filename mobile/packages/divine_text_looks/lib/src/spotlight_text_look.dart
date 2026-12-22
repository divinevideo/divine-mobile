import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Letters in the dark with a round light wandering over them.
class SpotlightTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SpotlightTextLook();

  static const Color _white = Color(0xFFFFFFFF);

  @override
  String get id => 'divine.spotlight';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 60;

  /// How large the light is, for text at [fontSize].
  static double radius(double fontSize) => fontSize * 0.95;

  /// How bright the letters are where the light is not, from `0` to `1`.
  static double darkness(TextLayerEffect effect) =>
      0.5 - 0.34 * lookStrength(effect);

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // The light turns around before the end of the text.
    final reach = radius(fontSize) - fontSize * 0.4;
    return wholePixels(Offset(reach, reach));
  }

  @override
  bool get paintsContent => true;

  @override
  void paintContent(
    TextLayerEffect effect,
    Canvas canvas,
    Size size, {
    required double fontSize,
    required int frame,
    required TextLayerEffectContent content,
  }) {
    content.paintBackground(canvas);
    if (content.lines.isEmpty) return;
    final light = content.wanderAt(
      loopProgress(frame, frameCount),
      inset: fontSize * 0.4,
    );
    final size = radius(fontSize);
    final disc = Rect.fromCircle(center: light, radius: size);
    Paint shine(double strength) => Paint()
      ..shader = Gradient.radial(
        light,
        size,
        [
          effect.color.withValues(alpha: strength),
          effect.color.withValues(alpha: strength * 0.8),
          effect.color.withValues(alpha: 0),
        ],
        [0, 0.6, 1],
      );

    final area = content.bounds.inflate(fontSize);
    final dark = darkness(effect);
    void glyphs() => content.paintGlyphs(canvas);
    content.paintShadows(canvas);
    canvas
      ..drawOval(disc, shine(0.18 + 0.2 * lookStrength(effect)))
      ..layered(
        area,
        Paint()
          ..colorFilter = ColorFilter.matrix([
            dark, 0, 0, 0, 0, //
            0, dark, 0, 0, 0, //
            0, 0, dark, 0, 0, //
            0, 0, 0, 1, 0, //
          ]),
        glyphs,
      )
      ..layered(area, Paint(), () {
        glyphs();
        canvas
          // The light colors what it falls on, more so dark letters.
          ..drawOval(disc, shine(0.55)..blendMode = BlendMode.srcATop)
          ..drawRect(
            area,
            Paint()
              ..blendMode = BlendMode.dstIn
              ..shader = Gradient.radial(
                light,
                size,
                [_white, _white, _white.withValues(alpha: 0)],
                [0, 0.55, 1],
              ),
          );
      });
  }
}
