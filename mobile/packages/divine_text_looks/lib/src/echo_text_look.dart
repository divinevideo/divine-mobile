import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect;

/// Fading copies of the letters trailing down and to the right.
class EchoTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const EchoTextLook();

  /// How strongly each copy shows, nearest first.
  static const List<double> _fades = [0.55, 0.32, 0.16];

  @override
  String get id => 'divine.echo';

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final spacing = fontSize * lerpDouble(0.05, 0.14, lookStrength(effect))!;
    const direction = Offset(math.sqrt1_2, math.sqrt1_2);
    final color = effect.color;
    return [
      // The furthest and faintest copy is painted first, under the rest.
      for (var i = _fades.length; i >= 1; i--)
        Shadow(
          color: color.withValues(alpha: color.a * _fades[i - 1]),
          offset: direction * (spacing * i),
        ),
    ];
  }
}
