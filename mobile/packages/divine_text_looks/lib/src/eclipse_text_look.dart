import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// Dark letters in front of a light that circles behind them.
class EclipseTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const EclipseTextLook();

  static const Color _dark = Color(0xFF08080C);

  @override
  String get id => 'divine.eclipse';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How far behind the letters the light stands off center, for text at
  /// [fontSize].
  static double orbit(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.05 + 0.07 * lookStrength(effect));

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final angle = 2 * math.pi * (loopProgress(frame, frameCount) - 0.125);
    final offset = Offset.fromDirection(angle, orbit(effect, fontSize));
    final k = lookStrength(effect);
    double blur(double from, double to) => fontSize * lerpDouble(from, to, k)!;
    final hot = Color.lerp(effect.color, const Color(0xFFFFFFFF), 0.55)!;
    return [
      Shadow(
        color: effect.color,
        offset: offset,
        blurRadius: blur(0.35, 0.65),
      ),
      Shadow(color: effect.color, offset: offset, blurRadius: blur(0.14, 0.3)),
      Shadow(color: hot, offset: offset, blurRadius: blur(0.04, 0.09)),
    ];
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // The light reaches as far on every side once it has gone around.
    final widest = shadowsAt(effect, fontSize, 0).first;
    final reach =
        orbit(effect, fontSize) +
        Shadow.convertRadiusToSigma(widest.blurRadius) * 3;
    return wholePixels(Offset(reach, reach));
  }

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => (
    // A thin rim keeps the dark letters readable on a dark video.
    width: math.max(width, fontSize * 0.014),
    color: Color.lerp(effect.color, const Color(0xFFFFFFFF), 0.35)!,
  );

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => const TextGradient(colors: [_dark, _dark]);
}
