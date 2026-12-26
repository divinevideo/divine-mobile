import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// A rainbow running across the letters, one turn of the color wheel across
/// the text and one turn to the right over the loop.
class RainbowTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const RainbowTextLook();

  /// How many colors the rainbow spreads across the text.
  static const int _stops = 13;

  /// How light every color of the rainbow is.
  static const double _lightness = 0.6;

  @override
  String get id => 'divine.rainbow';

  @override
  int get frameRate => 30;

  @override
  int get frameCount => 60;

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) {
    final saturation = 0.55 + 0.45 * lookStrength(effect);
    final shift = 360 * (frame % frameCount) / frameCount;
    return TextGradient(
      colors: [
        for (var i = 0; i < _stops; i++)
          _hsl((360 * i / (_stops - 1) - shift) % 360, saturation, _lightness),
      ],
    );
  }

  /// The opaque color of [hue] in degrees, [saturation] and [lightness].
  static Color _hsl(double hue, double saturation, double lightness) {
    final chroma = (1 - (2 * lightness - 1).abs()) * saturation;
    final sector = hue / 60;
    final second = chroma * (1 - (sector % 2 - 1).abs());
    final (red, green, blue) = switch (sector.floor()) {
      0 => (chroma, second, 0.0),
      1 => (second, chroma, 0.0),
      2 => (0.0, chroma, second),
      3 => (0.0, second, chroma),
      4 => (second, 0.0, chroma),
      _ => (chroma, 0.0, second),
    };
    final match = lightness - chroma / 2;
    return Color.from(
      alpha: 1,
      red: red + match,
      green: green + match,
      blue: blue + match,
    );
  }
}
