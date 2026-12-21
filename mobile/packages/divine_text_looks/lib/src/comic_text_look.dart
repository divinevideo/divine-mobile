import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// A printed comic: halftone dots growing towards the foot of the letters, a
/// thick black outline and a hard shadow.
class ComicTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ComicTextLook();

  static const Color _ink = Color(0xFF000000);

  /// How far apart the dots lie, as a share of the font size.
  static const double _spacingShare = 0.085;

  /// How far down a line the dots start.
  static const double _start = 0.3;

  @override
  String get id => 'divine.comic';

  @override
  List<Shadow> shadowsAt(TextLayerEffect effect, double fontSize, int frame) {
    final distance = fontSize * (0.03 + 0.06 * lookStrength(effect));
    return [Shadow(offset: Offset(distance, distance))];
  }

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => (
    width: math.max(width, fontSize * 0.06),
    color: width > 0 ? color : _ink,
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
    final area = content.bounds.inflate(fontSize * 0.3);
    final paint = Paint()..color = effect.color;
    canvas.masked(
      area,
      draw: () {
        for (final line in content.lines) {
          canvas.drawPath(content.bend(_dots(line, fontSize)), paint);
        }
      },
      mask: () => content.paintFill(canvas),
    );
  }

  /// The dots across [line], every other row moved by half their distance.
  static Path _dots(Rect line, double fontSize) {
    final spacing = fontSize * _spacingShare;
    final largest = spacing * 0.72;
    final dots = Path();
    final top = line.top + line.height * _start;
    var row = 0;
    for (var y = top; y < line.bottom; y += spacing, row++) {
      // At their largest a good way above the bottom, where most letters end.
      final growth = math.min<double>(1, (y - top) / (line.height * 0.5));
      final radius = largest * growth;
      if (radius <= 0) continue;
      for (
        var x = line.left + (row.isOdd ? spacing / 2 : 0);
        x < line.right + spacing;
        x += spacing
      ) {
        dots.addOval(Rect.fromCircle(center: Offset(x, y), radius: radius));
      }
    }
    return dots;
  }
}
