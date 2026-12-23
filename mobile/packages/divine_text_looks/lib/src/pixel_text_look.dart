import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Letters in the coarse pixels of an old video game, with a dark edge one
/// pixel to the right and below.
class PixelTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const PixelTextLook();

  /// Turns the colors of the letters into those of their dark edge.
  static const ColorFilter _shade = ColorFilter.matrix([
    0.28, 0, 0, 0, 0, //
    0, 0.28, 0, 0, 0, //
    0, 0, 0.28, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  String get id => 'divine.pixel';

  /// How large a pixel is, for text at [fontSize].
  static double pixelSize(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.045 + 0.045 * lookStrength(effect));

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final pixel = pixelSize(effect, fontSize) * 2;
    return wholePixels(Offset(pixel, pixel));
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
    content
      ..paintBackground(canvas)
      ..paintShadows(canvas);

    final pixel = pixelSize(effect, fontSize);
    final area = content.bounds.inflate(fontSize * 0.3);
    final columns = math.max(1, (area.width / pixel).ceil());
    final rows = math.max(1, (area.height / pixel).ceil());
    final image = coarseGlyphs(
      content,
      area,
      pixel: pixel,
      columns: columns,
      rows: rows,
    );

    final source = Rect.fromLTWH(0, 0, columns.toDouble(), rows.toDouble());
    final target = area.topLeft & Size(columns * pixel, rows * pixel);
    canvas
      ..drawImageRect(
        image,
        source,
        target.shift(Offset(pixel, pixel)),
        Paint()..colorFilter = _shade,
      )
      ..drawImageRect(image, source, target, Paint());
    image.dispose();
  }
}
