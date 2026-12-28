import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// The height lines of a hiking map running across the letters, which keep
/// their own color as the paper.
class ContourLinesTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ContourLinesTextLook();

  /// Every how many lines one is drawn thicker, as on a map.
  static const int _thickEvery = 4;

  /// The hills: waves that run across the text, how fast they turn along x
  /// and y in radians per font size, and where they start.
  static const List<({double x, double y, double start})> _waves = [
    (x: 2.6, y: 1.9, start: 0.4),
    (x: -1.7, y: 3.1, start: 2.1),
    (x: 3.9, y: -2.2, start: 4),
    (x: 0.9, y: 4.4, start: 1.2),
  ];

  /// How large the squares are the lines are traced through, as a share of
  /// the font size, and how many at most.
  static const double _squareShare = 0.07;
  static const int _mostSquares = 7000;

  @override
  String get id => 'divine.contourLines';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How many lines lie between a hill and the valley beside it.
  static double steepness(TextLayerEffect effect) =>
      0.9 + 1.1 * lookStrength(effect);

  /// How high the land is at [point], in lines. [point] is in font sizes.
  static double heightAt(TextLayerEffect effect, Offset point) {
    var height = 0.0;
    for (final wave in _waves) {
      height += math.sin(wave.x * point.dx + wave.y * point.dy + wave.start);
    }
    return height * steepness(effect);
  }

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.03, color: effect.color);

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

    final area = content.bounds.inflate(fontSize * 0.3);
    // All lines wander by until each thick one is where the next was.
    final risen = loopProgress(frame, frameCount) * _thickEvery;
    final (:thin, :thick) = _linesIn(effect, area, fontSize, risen);
    canvas.layered(area, Paint(), () {
      content.paintGlyphs(canvas);
      for (final (lines, width) in [(thin, 0.02), (thick, 0.044)]) {
        if (lines.isEmpty) continue;
        canvas.drawRawPoints(
          PointMode.lines,
          Float32List.fromList(lines),
          Paint()
            // On the letters only.
            ..blendMode = BlendMode.srcATop
            ..strokeCap = StrokeCap.round
            ..strokeWidth = fontSize * width
            ..color = effect.color,
        );
      }
    });
  }

  /// The lines in [area] once the land has [risen] by so many of them, as
  /// short pieces that each go from one x and y to another.
  static ({List<double> thin, List<double> thick}) _linesIn(
    TextLayerEffect effect,
    Rect area,
    double fontSize,
    double risen,
  ) {
    final square = squareSize(
      area,
      fontSize * _squareShare,
      most: _mostSquares,
    );
    final columns = (area.width / square).ceil();
    final rows = (area.height / square).ceil();
    ({Offset at, double height}) corner(int column, int row) {
      final along = Offset(column * square, row * square);
      return (
        at: area.topLeft + along,
        height: heightAt(effect, along / fontSize) + risen,
      );
    }

    final thin = <double>[];
    final thick = <double>[];
    var above = [for (var x = 0; x <= columns; x++) corner(x, 0)];
    for (var row = 1; row <= rows; row++) {
      final below = [for (var x = 0; x <= columns; x++) corner(x, row)];
      for (var column = 0; column < columns; column++) {
        for (final triangle in [
          [above[column], above[column + 1], below[column]],
          [above[column + 1], below[column + 1], below[column]],
        ]) {
          _trace(triangle, thin, thick);
        }
      }
      above = below;
    }
    return (thin: thin, thick: thick);
  }

  /// Adds the pieces of line that cross [triangle] to [thin] or [thick].
  static void _trace(
    List<({Offset at, double height})> triangle,
    List<double> thin,
    List<double> thick,
  ) {
    final [low, middle, high] = [...triangle]
      ..sort((a, b) => a.height.compareTo(b.height));
    for (var line = low.height.ceil(); line < high.height; line++) {
      Offset crossing(
        ({Offset at, double height}) from,
        ({Offset at, double height}) to,
      ) => Offset.lerp(
        from.at,
        to.at,
        (line - from.height) / (to.height - from.height),
      )!;
      final start = crossing(low, high);
      final end = line < middle.height
          ? crossing(low, middle)
          : crossing(middle, high);
      (line % _thickEvery == 0 ? thick : thin)
        ..add(start.dx)
        ..add(start.dy)
        ..add(end.dx)
        ..add(end.dy);
    }
  }
}
