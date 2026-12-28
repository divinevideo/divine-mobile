import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Letters made of clouds that slowly swell.
///
/// The clouds are puffs of different sizes wherever the letters are, so they
/// follow any font.
class CloudsTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const CloudsTextLook();

  /// What the shaded side of a cloud takes on.
  static const Color _shade = Color(0xFF5B83B3);

  /// How far apart the puffs lie, as a share of the font size, and how many
  /// there are room for at most.
  static const double _spacing = 0.07;
  static const int _mostPuffs = 6000;

  /// How far a puff strays from its place, as a share of the spacing.
  static const double _stray = 0.45;

  /// How far below the light side of a cloud its shaded one shows, as a share
  /// of the font size.
  static const double _drop = 0.05;

  @override
  String get id => 'divine.clouds';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How many times as wide as the spacing the largest puff gets.
  static double largest(TextLayerEffect effect) =>
      1.5 + 1.0 * lookStrength(effect);

  /// How far [puff] has swollen at [frame], from `0` to `1`.
  double swellAt(int puff, int frame) =>
      0.5 +
      0.5 *
          math.sin(
            2 *
                math.pi *
                (loopProgress(frame, frameCount) + steadyNoise(puff, 1)),
          );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // Its middle lies up to half a square off the letter.
    final aside = fontSize * _spacing * (largest(effect) / 2 + 0.5 + _stray);
    return wholePixels(Offset(aside, aside + fontSize * _drop));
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

    // Slanted letters reach past the text.
    final bounds = content.bounds.inflate(fontSize * 0.3);
    final square = squareSize(bounds, fontSize * _spacing, most: _mostPuffs);
    Color shaded(double share) => Color.lerp(
      effect.color,
      _shade,
      share,
    )!.withValues(alpha: effect.color.a);

    final columns = (bounds.width / square).ceil();
    final rows = (bounds.height / square).ceil();
    final shape = coarseGlyphs(
      content,
      bounds,
      pixel: square,
      columns: columns,
      rows: rows,
      least: 0.45,
    );
    // Drawn once, shown twice.
    final recorder = PictureRecorder();
    _paintPuffs(
      Canvas(recorder),
      effect,
      bounds,
      square,
      shape,
      frame,
      shaded,
    );
    final puffs = recorder.endRecording();
    // The clouds from below, where no light gets to.
    canvas.shifted(
      Offset(0, fontSize * _drop),
      () => canvas.tinted(bounds.inflate(square * 2), shaded(0.55), () {
        content.paintGlyphs(canvas);
        canvas.drawPicture(puffs);
      }),
    );
    // The letters themselves hold thin strokes together that a puff misses.
    canvas
      ..tinted(bounds, shaded(0), () => content.paintGlyphs(canvas))
      ..drawPicture(puffs);
    puffs.dispose();
    shape.dispose();
  }

  /// Draws the puffs of [bounds] that lie where [shape] has a pixel, one in
  /// each [square].
  void _paintPuffs(
    Canvas canvas,
    TextLayerEffect effect,
    Rect bounds,
    double square,
    Image shape,
    int frame,
    Color Function(double share) shaded,
  ) {
    final columns = shape.width;
    final rows = shape.height;
    final most = largest(effect);
    // From the top down, so the light side of a puff lies on the shaded one of
    // the puff above.
    canvas.inSquares(
      bounds,
      square,
      draw: (puffs) => puffs.masked(
        bounds,
        draw: () => _paintBalls(puffs, bounds, square, columns, rows, shaded),
        mask: () => puffs.drawImageRect(
          shape,
          Offset.zero & Size(columns.toDouble(), rows.toDouble()),
          bounds.topLeft & Size(columns * square, rows * square),
          Paint(),
        ),
      ),
      scale: (column, row) {
        final puff = row * columns + column;
        final swell = 0.6 * steadyNoise(puff, 2) + 0.4 * swellAt(puff, frame);
        return most * (0.5 + 0.5 * swell);
      },
      place: (column, row) {
        final puff = row * columns + column;
        return (
          move:
              Offset(
                steadyNoise(puff, 3) - 0.5,
                steadyNoise(puff, 4) - 0.5,
              ) *
              2 *
              _stray *
              square,
          opacity: 1,
        );
      },
    );
  }

  /// Draws a ball in every square, lit from the upper left.
  static void _paintBalls(
    Canvas canvas,
    Rect bounds,
    double square,
    int columns,
    int rows,
    Color Function(double share) shaded,
  ) {
    for (final (:share, :size, :by) in const [
      (share: 0.2, size: 0.92, by: 0.0),
      (share: 0.13, size: 0.88, by: 0.015),
      (share: 0.06, size: 0.83, by: 0.03),
      (share: 0.0, size: 0.77, by: 0.05),
    ]) {
      canvas.dots(
        [
          for (var row = 0; row < rows; row++)
            for (var column = 0; column < columns; column++) ...[
              bounds.left + (column + 0.5 - by * 0.6) * square,
              bounds.top + (row + 0.5 - by) * square,
            ],
        ],
        square * size,
        Paint()
          ..strokeCap = StrokeCap.round
          ..color = shaded(share),
      );
    }
  }
}
