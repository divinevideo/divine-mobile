import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// A polished metal fill: sky above a horizon, ground below it.
///
/// Soft silver at no strength, vivid sky and sand at full strength.
class ChromeTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ChromeTextLook();

  /// The colors from top to bottom at full strength, at [_stops].
  static const List<Color> _vivid = [
    Color(0xFF2A4A7F),
    Color(0xFFE9F3FF),
    Color(0xFF14141F),
    Color(0xFF6B4528),
    Color(0xFFF6DDB0),
  ];

  /// The colors from top to bottom at no strength, at [_stops].
  static const List<Color> _silver = [
    Color(0xFF6A717C),
    Color(0xFFF5F7FA),
    Color(0xFF34373D),
    Color(0xFF80858D),
    Color(0xFFE9EBEE),
  ];

  /// Where the colors sit: the horizon lies a little below the middle, with
  /// the ground starting right under it.
  static const List<double> _stops = [0, 0.48, 0.52, 0.56, 1];

  @override
  String get id => 'divine.chrome';

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) {
    final k = lookStrength(effect);
    return TextGradient(
      colors: [
        for (var i = 0; i < _vivid.length; i++)
          Color.lerp(_silver[i], _vivid[i], k)!,
      ],
      stops: _stops,
      angle: math.pi / 2,
    );
  }
}
