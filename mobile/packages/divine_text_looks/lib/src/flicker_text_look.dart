import 'dart:ui';

import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextGradient, TextLayerEffect;

/// A neon tube with a loose contact: it glows, goes out twice in a row and
/// comes back.
///
/// It goes out no more than twice in any second, below the three flashes a
/// second that can trigger a seizure.
class FlickerTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const FlickerTextLook();

  /// The frames the tube is out: a blink, then a longer gap.
  static const Set<int> _out = {24, 25, 31, 32, 33, 34};

  /// How dark the letters get while the tube is out.
  static const double _dim = 0.62;

  @override
  String get id => 'divine.flicker';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 54;

  /// Whether the tube glows at [frame].
  bool isLit(int frame) => !_out.contains(frame % frameCount);

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final k = lookStrength(effect);
    // Only the brightness changes, so the text keeps its size.
    final color = effect.color.withValues(
      alpha: effect.color.a * (isLit(frame) ? 1 : 0.08),
    );
    double blur(double from, double to) => fontSize * lerpDouble(from, to, k)!;
    return [
      Shadow(color: color, blurRadius: blur(0.3, 0.6)),
      Shadow(color: color, blurRadius: blur(0.12, 0.24)),
      Shadow(color: color, blurRadius: blur(0.03, 0.07)),
    ];
  }

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) {
    if (isLit(frame)) return gradient;
    Color dim(Color color) =>
        Color.lerp(color, const Color(0xFF000000), _dim)!.withValues(
          alpha: color.a,
        );
    if (gradient != null && gradient.isValid) {
      return gradient.copyWith(colors: gradient.colors.map(dim).toList());
    }
    return TextGradient(colors: [dim(textColor), dim(textColor)]);
  }
}
