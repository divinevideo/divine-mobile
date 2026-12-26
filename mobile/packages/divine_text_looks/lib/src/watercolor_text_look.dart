import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Paper letters on which drops of watercolor spread and run into each other.
class WatercolorTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const WatercolorTextLook();

  static const Color _paper = Color(0xFFF7F2E7);
  static const Color _edge = Color(0xFF3B4F8A);
  static const List<Color> _paints = [
    Color(0xFF2678C8),
    Color(0xFFDC3C78),
    Color(0xFF7846BE),
    Color(0xFF14A096),
    Color(0xFFF08C32),
  ];

  /// How far apart the drops fall, as a share of the font size, and how many
  /// places they fall on at most.
  static const double _dropShare = 0.5;
  static const int _mostPlaces = 80;

  /// How many drops fall on the same place over the loop.
  static const int _dropsEach = 2;

  @override
  String get id => 'divine.watercolor';

  @override
  int get frameRate => 12;

  @override
  int get frameCount => 60;

  /// How far a drop has spread at [frame], and how strongly it shows, both
  /// from `0` to `1`. [phase] is how much of its loop it has behind it at the
  /// first frame.
  ({double spread, double opacity}) dropAt(int frame, double phase) {
    final age = (loopProgress(frame, frameCount) + phase) % 1;
    final left = 1 - age;
    return (
      // Quick at first, then slower and slower.
      spread: 1 - left * left * left,
      opacity: math.min(1, math.min(age / 0.12, left / 0.35)),
    );
  }

  /// How strong the paint is. It is half as strong where it is thinnest.
  static double strength(TextLayerEffect effect) =>
      0.45 + 0.4 * lookStrength(effect);

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.016, color: _edge);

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
    // Slanted letters reach past the text.
    final area = content.bounds.inflate(fontSize * 0.3);
    canvas.masked(
      area,
      draw: () {
        canvas.drawRect(area, Paint()..color = _paper);
        _paintDrops(effect, canvas, area, fontSize, frame);
      },
      mask: () => content.paintFill(canvas),
    );
  }

  void _paintDrops(
    TextLayerEffect effect,
    Canvas canvas,
    Rect area,
    double fontSize,
    int frame,
  ) {
    final place = squareSize(area, fontSize * _dropShare, most: _mostPlaces);
    final columns = (area.width / place).ceil();
    final rows = (area.height / place).ceil();
    for (var i = 0; i < columns * rows * _dropsEach; i++) {
      final at = i ~/ _dropsEach;
      final drop = dropAt(
        frame,
        steadyNoise(at, 1) + i % _dropsEach / _dropsEach,
      );
      if (drop.opacity <= 0) continue;
      final middle =
          area.topLeft +
          Offset(
                at % columns + steadyNoise(i, 2),
                at ~/ columns + steadyNoise(i, 3),
              ) *
              place;
      final radius =
          place * (0.75 + 0.6 * steadyNoise(i, 4)) * (0.2 + 0.8 * drop.spread);
      final paint = _paints[(steadyNoise(i, 5) * _paints.length).floor()];
      Color wash(double amount) => paint.withValues(
        alpha: math.min(1, amount * strength(effect)) * drop.opacity,
      );
      canvas.drawCircle(
        middle,
        radius,
        Paint()
          ..shader = Gradient.radial(
            middle,
            radius,
            // The paint gathers at the edge of the drop, where it dries last.
            [wash(0.7), wash(0.5), wash(1.3), wash(0)],
            [0, 0.7, 0.92, 1],
          ),
      );
    }
  }
}
