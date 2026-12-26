import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Letters built from colorful toy bricks with studs, which fall apart and
/// build themselves up again.
class BricksTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const BricksTextLook();

  static const List<Color> _colors = [
    Color(0xFFE3322B),
    Color(0xFFFFC91F),
    Color(0xFF1F78D1),
    Color(0xFF2FA84F),
    Color(0xFFFF8A1F),
  ];
  static const Color _black = Color(0xFF000000);
  static const Color _white = Color(0xFFFFFFFF);

  /// The frame the first brick comes loose, and how many frames later the
  /// last one does.
  static const int _breakFrame = 12;
  static const int _breakSpread = 10;

  /// The frame the first brick comes back, and how many frames later the last
  /// one does.
  static const int _buildFrame = 20;
  static const int _buildSpread = 23;

  /// The frames a brick falls for.
  static const int _fallFrames = 5;

  static const int _mostBricks = 6000;

  @override
  String get id => 'divine.bricks';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How large a brick is, for text at [fontSize].
  static double brickSize(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.065 + 0.04 * lookStrength(effect));

  /// How far a brick falls, for text at [fontSize].
  static double fall(double fontSize) => fontSize * 0.7;

  /// How far the brick [index] is above its place at [frame], as a share of
  /// the way it falls, and how strongly it shows; `null` while it is gone.
  ///
  /// [height] is how high up in the text it belongs, from `0` to `1`: the
  /// text builds itself up from the bottom.
  ({double above, double opacity})? brickAt(
    int frame,
    int index,
    double height,
  ) {
    final step = frame % frameCount;
    final loose =
        (step - _breakFrame - _breakSpread * steadyNoise(index, 1)) /
        _fallFrames;
    if (loose <= 0) return (above: 0, opacity: 1);
    if (loose < 1) return (above: -loose * loose, opacity: 1 - loose);
    final order = 0.75 * height + 0.25 * steadyNoise(index, 2);
    final back = (step - _buildFrame - _buildSpread * order) / _fallFrames;
    if (back <= 0) return null;
    if (back >= 1) return (above: 0, opacity: 1);
    return (above: 1 - back * back, opacity: math.min(1, back * 2));
  }

  /// How strongly the shadow of the text shows at [frame], from `0` to `1`:
  /// it goes and comes back with the wall that casts it.
  double shadowAt(int frame) {
    final step = frame % frameCount;
    final broken = (step - _breakFrame) / (_breakSpread + _fallFrames);
    final built = (step - _buildFrame) / (_buildSpread + _fallFrames);
    return math.max(1 - broken, built).clamp(0.0, 1.0);
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final brick = brickSize(effect, fontSize) * 2;
    return wholePixels(Offset(brick, brick + fall(fontSize)));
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
    canvas.layered(
      content.bounds.inflate(fontSize * 2),
      Paint()..color = _white.withValues(alpha: shadowAt(frame)),
      () => content.paintShadows(canvas),
    );
    // Slanted letters reach past the text.
    final bounds = content.bounds.inflate(fontSize * 0.3);
    final brick = squareSize(
      bounds,
      brickSize(effect, fontSize),
      most: _mostBricks,
    );
    final columns = math.max(1, (bounds.width / brick).ceil());
    final rows = math.max(1, (bounds.height / brick).ceil());
    final area = bounds.topLeft & Size(columns * brick, rows * brick);
    final shape = coarseGlyphs(
      content,
      area,
      pixel: brick,
      columns: columns,
      rows: rows,
    );
    void wall(Canvas canvas) => _paintWall(canvas, area, brick, shape);

    final step = frame % frameCount;
    if (step <= _breakFrame ||
        step >= _buildFrame + _buildSpread + _fallFrames) {
      wall(canvas);
    } else {
      canvas.inSquares(
        area,
        brick,
        draw: wall,
        place: (column, row) {
          final placed = brickAt(
            step,
            row * columns + column,
            1 - row / rows,
          );
          return placed == null
              ? null
              : (
                  move: Offset(0, -placed.above * fall(fontSize)),
                  opacity: placed.opacity,
                );
        },
      );
    }
    shape.dispose();
  }

  /// Draws [area] full of bricks of [brick], those that belong to [shape]
  /// alone.
  static void _paintWall(Canvas canvas, Rect area, double brick, Image shape) {
    final columns = shape.width;
    final centers = [for (final _ in _colors) <double>[]];
    for (var row = 0; row < shape.height; row++) {
      for (var column = 0; column < columns; column++) {
        // Two studs to a brick, every other row half a brick aside.
        final seed = (column + row % 2) ~/ 2 + row * columns;
        centers[(steadyNoise(seed, 3) * _colors.length).floor()]
          ..add(area.left + (column + 0.5) * brick)
          ..add(area.top + (row + 0.5) * brick);
      }
    }
    canvas.masked(
      area,
      draw: () {
        for (final (index, color) in _colors.indexed) {
          List<double> moved(double by) => [
            for (final value in centers[index]) value + by * brick,
          ];
          Paint paint(Color color, [StrokeCap cap = StrokeCap.square]) =>
              Paint()
                ..strokeCap = cap
                ..color = color;
          canvas
            ..dots(moved(0), brick, paint(Color.lerp(color, _black, 0.42)!))
            ..dots(moved(-0.05), brick * 0.9, paint(color))
            ..dots(
              moved(0.02),
              brick * 0.58,
              paint(Color.lerp(color, _black, 0.3)!, StrokeCap.round),
            )
            ..dots(
              moved(-0.06),
              brick * 0.54,
              paint(Color.lerp(color, _white, 0.3)!, StrokeCap.round),
            );
        }
      },
      mask: () => canvas.drawImageRect(
        shape,
        Offset.zero & Size(columns.toDouble(), shape.height.toDouble()),
        area,
        Paint()..color = _black,
      ),
    );
  }
}
