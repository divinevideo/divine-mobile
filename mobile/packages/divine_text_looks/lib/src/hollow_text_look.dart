import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// Letters drawn as their outline alone, in the look's color.
class HollowTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const HollowTextLook();

  /// The fill of the letters: none.
  static const TextGradient _clear = TextGradient(
    colors: [Color(0x00000000), Color(0x00000000)],
  );

  @override
  String get id => 'divine.hollow';

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => (
    // At least as thick as the strength asks, so the letters stay readable.
    width: math.max(width, fontSize * (0.025 + 0.045 * lookStrength(effect))),
    color: effect.color,
  );

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => _clear;
}
