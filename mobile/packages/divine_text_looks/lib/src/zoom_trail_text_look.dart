import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Outlines of the letters fly out from behind them towards the viewer and
/// fade.
class ZoomTrailTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ZoomTrailTextLook();

  static const Color _white = Color(0xFFFFFFFF);

  /// How many outlines are on their way at any time.
  static const int _rings = 4;

  @override
  String get id => 'divine.zoomTrail';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 18;

  /// How far an outline flies beyond the letters, for text at [fontSize].
  static double distance(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.25 + 0.45 * lookStrength(effect));

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.035, color: effect.color);

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final reach = distance(effect, fontSize) + fontSize * 0.05;
    return wholePixels(Offset(reach, reach));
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

    final bounds = content.bounds;
    if (bounds.isEmpty) return;
    final area = bounds.inflate(fontSize * 0.3);
    final recorder = PictureRecorder();
    final outline = Canvas(recorder);
    outline.tinted(
      area,
      effect.color,
      () => outline.except(
        area,
        draw: () => content.paintGlyphs(outline),
        shape: () => content.paintFill(outline),
      ),
    );
    final picture = recorder.endRecording();

    final reach = distance(effect, fontSize);
    // Every outline takes the place of the next one over the loop, so it
    // closes without a jump.
    for (var ring = _rings - 1; ring >= 0; ring--) {
      final flown = (ring + loopProgress(frame, frameCount)) / _rings;
      canvas
        ..save()
        ..translate(bounds.center.dx, bounds.center.dy)
        // Grows by as much on every side, however wide the text is.
        ..scale(
          1 + 2 * reach * flown / bounds.width,
          1 + 2 * reach * flown / bounds.height,
        )
        ..translate(-bounds.center.dx, -bounds.center.dy)
        ..layered(
          area,
          Paint()..color = _white.withValues(alpha: 1 - flown),
          () => canvas.drawPicture(picture),
        )
        ..restore();
    }
    picture.dispose();
    content.paintGlyphs(canvas);
  }
}
