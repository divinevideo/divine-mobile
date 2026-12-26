import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// A magnifying glass wanders over the text and enlarges the letters under
/// it.
class MagnifierTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const MagnifierTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  @override
  String get id => 'divine.magnifier';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 60;

  /// How much larger the letters are under the glass.
  static double zoom(TextLayerEffect effect) =>
      1.25 + 0.55 * lookStrength(effect);

  /// How large the glass is, for text at [fontSize].
  static double radius(double fontSize) => fontSize * 0.6;

  /// How far the glass stays away from the ends of the text.
  static double _inset(double fontSize) => fontSize * 0.35;

  /// How far the handle ends from the middle of the glass, on each axis.
  static double _handle(double fontSize) => radius(fontSize) * 1.36;

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final reach = _handle(fontSize) + fontSize * 0.07;
    return wholePixels(
      Offset(reach - _inset(fontSize), reach - fontSize * 0.42),
    );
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
    content.paintBackground(canvas);
    if (content.lines.isEmpty) return;
    final middle = content.wanderAt(
      loopProgress(frame, frameCount),
      inset: _inset(fontSize),
    );
    final glass = Rect.fromCircle(center: middle, radius: radius(fontSize));
    final inside = Path()..addOval(glass);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(content.bounds.inflate(fontSize * 4))
      ..addOval(glass);

    canvas
      ..clipped(outside, () {
        content
          ..paintShadows(canvas)
          ..paintGlyphs(canvas);
      })
      ..clipped(inside, () {
        canvas
          ..drawOval(glass, Paint()..color = _white.withValues(alpha: 0.14))
          ..stretch(middle, zoom(effect), zoom(effect));
        content
          ..paintShadows(canvas)
          ..paintGlyphs(canvas);
      });
    _paintGlass(effect, canvas, glass, fontSize);
  }

  static void _paintGlass(
    TextLayerEffect effect,
    Canvas canvas,
    Rect glass,
    double fontSize,
  ) {
    final middle = glass.center;
    final rim = fontSize * 0.075;
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;

    final start = glass.width / 2 * math.sqrt1_2;
    final end = _handle(fontSize);
    canvas
      // The glass darkens towards its rim.
      ..drawOval(
        glass,
        Paint()
          ..shader = Gradient.radial(
            middle,
            glass.width / 2,
            [_black.withValues(alpha: 0), _black.withValues(alpha: 0.28)],
            [0.72, 1],
          ),
      )
      ..drawLine(
        middle + Offset(start, start) * 1.08,
        middle + Offset(end, end),
        stroke(Color.lerp(effect.color, _black, 0.35)!, fontSize * 0.13),
      )
      ..drawOval(glass, stroke(effect.color, rim))
      ..drawArc(
        glass.deflate(rim * 1.5),
        math.pi * 1.08,
        math.pi * 0.34,
        false,
        stroke(_white.withValues(alpha: 0.8), fontSize * 0.04),
      );
  }
}
