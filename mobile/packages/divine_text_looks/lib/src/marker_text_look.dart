import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// A highlighter runs over the text, line by line.
class MarkerTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const MarkerTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _ink = Color(0xFF16181A);

  /// The frames the marker takes to run over the whole text.
  static const int _strokeFrames = 18;

  /// The frames the stroke takes to fade at the end of the loop.
  static const int _fadeFrames = 6;

  @override
  String get id => 'divine.marker';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// The whole text marked.
  @override
  int get stillFrame => frameCount ~/ 2;

  /// How far the stroke runs beyond the ends of a line, for text at
  /// [fontSize].
  static double overshoot(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.08 + 0.14 * lookStrength(effect));

  /// How much of line [line] of [count] is marked at [frame], from `0` to
  /// `1`.
  double markedAt(int frame, {required int line, required int count}) {
    final done = (frame % frameCount) / _strokeFrames * count - line;
    final share = done.clamp(0.0, 1.0);
    // Slows down towards the end of the line, as a hand does.
    return 1 - (1 - share) * (1 - share);
  }

  /// How strongly the stroke shows at [frame], from `0` to `1`.
  double opacityAt(int frame) {
    final left = frameCount - frame % frameCount;
    return math.min<double>(1, left / (_fadeFrames + 1));
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    Offset(overshoot(effect, fontSize) + fontSize * 0.06, fontSize * 0.08),
  );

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
    final lines = content.lines;
    final stroke = Path();
    for (final (index, line) in lines.indexed) {
      final marked = markedAt(frame, line: index, count: lines.length);
      if (marked <= 0) continue;
      stroke.addPath(
        content.bend(_stroke(line, marked, effect, fontSize)),
        Offset.zero,
      );
    }

    final area = content.bounds.inflate(fontSize);
    // Letters stay readable on a light marker as well as on a dark one.
    final ink = effect.color.computeLuminance() > 0.3 ? _ink : _white;
    canvas.layered(
      area,
      Paint()..color = _white.withValues(alpha: opacityAt(frame)),
      () => canvas
        ..drawPath(stroke, Paint()..color = effect.color.withValues(alpha: 1))
        ..clipped(
          stroke,
          () => canvas.tinted(area, ink, () => content.paintFill(canvas)),
        ),
    );
  }

  /// The stroke over the first [marked] of [line], slanted like one drawn by
  /// hand.
  static Path _stroke(
    Rect line,
    double marked,
    TextLayerEffect effect,
    double fontSize,
  ) {
    final over = overshoot(effect, fontSize);
    final left = line.left - over;
    final right = left + (line.width + 2 * over) * marked;
    final top = line.top + line.height * 0.06;
    final bottom = line.bottom - line.height * 0.02;
    final slant = fontSize * 0.05;
    return Path()
      ..moveTo(left, top + slant)
      ..lineTo(right + slant, top)
      ..lineTo(right, bottom - slant / 2)
      ..lineTo(left - slant, bottom)
      ..close();
  }
}
