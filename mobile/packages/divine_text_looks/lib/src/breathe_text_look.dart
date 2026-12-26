import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect;

/// A glow that slowly swells and fades.
///
/// Only its brightness changes, so the glow keeps its size and the text the
/// room around it.
class BreatheTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const BreatheTextLook();

  @override
  String get id => 'divine.breathe';

  @override
  int get frameRate => 30;

  @override
  int get frameCount => 60;

  /// The glow at its brightest, half way through the loop.
  @override
  int get stillFrame => frameCount ~/ 2;

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final step = frame % frameCount;
    final swell = 0.5 - 0.5 * math.cos(2 * math.pi * step / frameCount);
    final color = effect.color.withValues(
      alpha: effect.color.a * (0.15 + 0.85 * swell),
    );
    final k = lookStrength(effect);
    double blur(double from, double to) => fontSize * lerpDouble(from, to, k)!;
    // One wide shadow thins out as it widens and barely shows over video,
    // so a tight core and stacked soft layers keep it bright.
    return [
      Shadow(color: color, blurRadius: blur(0.06, 0.12)),
      Shadow(color: color, blurRadius: blur(0.15, 0.3)),
      Shadow(color: color, blurRadius: blur(0.25, 0.6)),
      Shadow(color: color, blurRadius: blur(0.25, 0.6)),
    ];
  }
}
