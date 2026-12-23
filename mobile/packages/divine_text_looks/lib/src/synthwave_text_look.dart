import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextGradient,
        TextLayerEffect,
        TextLayerEffectContent;

/// The striped sunset of an eighties poster, with stripes that sink behind
/// the horizon and a pink glow around the letters.
class SynthwaveTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SynthwaveTextLook();

  /// The sky from top to bottom.
  static const List<Color> _sky = [
    Color(0xFFFFF27A),
    Color(0xFFFFF27A),
    Color(0xFFFFA04D),
    Color(0xFFFF3F8E),
    Color(0xFFC93CF0),
    Color(0xFFA03CF5),
  ];
  static const Color _night = Color(0xFF240B4A);
  static const Color _rim = Color(0xFFFFE3F6);
  static const Color _neon = Color(0xFFFF2FD0);

  /// How many stripes cross a line at a time.
  static const int _stripes = 5;

  @override
  String get id => 'divine.synthwave';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 30;

  /// Where stripe [index] is at [frame]: `0` where it rises in the middle of
  /// the line, `1` where it sinks at its foot.
  double stripeAt(int index, int frame) =>
      (index + loopProgress(frame, frameCount)) / _stripes;

  /// How thick a stripe gets, as a share of the space between two.
  static double thickness(TextLayerEffect effect) =>
      0.35 + 0.35 * lookStrength(effect);

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => const TextGradient(colors: _sky, angle: math.pi / 2);

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.02, color: _rim);

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final k = lookStrength(effect);
    return [
      Shadow(color: _neon, blurRadius: fontSize * (0.06 + 0.08 * k)),
      Shadow(color: _neon, blurRadius: fontSize * (0.16 + 0.34 * k)),
    ];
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
    content.paint(canvas);
    final stripes = Path();
    for (final line in content.lines) {
      final space = line.height / 2 / _stripes;
      for (var i = 0; i < _stripes; i++) {
        final sunk = stripeAt(i, frame);
        stripes.addRect(
          Rect.fromLTWH(
            line.left - fontSize,
            line.center.dy + line.height / 2 * sunk,
            line.width + 2 * fontSize,
            // Thicker the lower they are.
            space * thickness(effect) * (0.25 + 0.75 * sunk),
          ),
        );
      }
    }
    canvas.masked(
      content.bounds.inflate(fontSize * 0.2),
      draw: () =>
          canvas.drawPath(content.bend(stripes), Paint()..color = _night),
      mask: () => content.paintFill(canvas),
    );
  }
}
