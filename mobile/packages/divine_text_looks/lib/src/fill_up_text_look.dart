import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// Empty letters that color rises in like water, sloshing as it goes, and
/// sinks again.
class FillUpTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const FillUpTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// How thick the bright line on the surface is, as a share of the height.
  static const double _surface = 0.05;

  @override
  String get id => 'divine.fillUp';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// The letters a little more than half full.
  @override
  int get stillFrame => 17;

  /// How full the letters are at [frame], from `0` to `1`.
  double levelAt(int frame) {
    final swing = -math.cos(2 * math.pi * loopProgress(frame, frameCount));
    // Rests for a moment at the bottom and at the top.
    return (0.5 + 0.62 * swing).clamp(0.0, 1.0);
  }

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) {
    final color = effect.color;
    final empty = Color.lerp(color, _black, 0.72)!;
    final foam = Color.lerp(color, _white, 0.7)!;
    final slosh = math.sin(4 * 2 * math.pi * loopProgress(frame, frameCount));
    final level = levelAt(frame);
    // The gradient runs down, so the surface lies above what is full.
    final top = 1 - level;
    final below = math.min<double>(1, top + _surface);
    return TextGradient(
      colors: [
        empty,
        empty,
        if (level > 0) ...[foam, foam, color],
        if (level > 0) Color.lerp(color, _black, 0.3)! else empty,
      ],
      stops: [
        0,
        top,
        if (level > 0) ...[top, below, below],
        1,
      ],
      angle: math.pi / 2 + slosh * (0.03 + 0.08 * lookStrength(effect)),
    );
  }

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => (
    // The rim shows the letters while they are empty.
    width: math.max(width, fontSize * 0.022),
    color: Color.lerp(effect.color, _white, 0.75)!,
  );
}
