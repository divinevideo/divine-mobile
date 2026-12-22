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

/// Polished gold with a glint that wanders across it.
class GoldTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const GoldTextLook();

  static const List<Color> _gold = [
    Color(0xFFFFF4C2),
    Color(0xFFF6CF57),
    Color(0xFFA86D0C),
    Color(0xFFFFE594),
    Color(0xFFC58A1B),
  ];

  /// Where the colors sit: the dark edge lies a little below the middle.
  static const List<double> _stops = [0, 0.38, 0.56, 0.64, 1];

  static const Color _rim = Color(0xFF6B4306);
  static const Color _glint = Color(0xFFFFFDF2);

  /// The frames the glint takes to cross the text; it rests for the others.
  static const int _sweepFrames = 28;

  @override
  String get id => 'divine.gold';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 56;

  /// The glint across the middle of the text.
  @override
  int get stillFrame => _sweepFrames ~/ 2;

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => const TextGradient(colors: _gold, stops: _stops, angle: math.pi / 2);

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
    final step = frame % frameCount;
    if (step >= _sweepFrames) return;

    final bounds = content.bounds;
    final width = fontSize * 0.55;
    // Leans to the right, so it enters at the top first.
    final lean = Offset(width, bounds.height * 0.25);
    final travel = bounds.width + width * 2 + bounds.height * 0.5;
    final start = Offset(
      bounds.left - width * 1.5 + travel * step / (_sweepFrames - 1) - width,
      bounds.top,
    );
    final glint = _glint.withValues(alpha: 0.55 + 0.45 * lookStrength(effect));
    canvas.masked(
      bounds.inflate(fontSize * 0.3),
      draw: () => canvas.drawRect(
        bounds.inflate(fontSize * 0.3),
        Paint()
          ..shader = Gradient.linear(
            start,
            start + lean,
            [glint.withValues(alpha: 0), glint, glint.withValues(alpha: 0)],
            [0, 0.5, 1],
          ),
      ),
      mask: () => content.paintFill(canvas),
    );
  }
}
