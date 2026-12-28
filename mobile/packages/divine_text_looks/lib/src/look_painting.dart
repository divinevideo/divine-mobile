import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:pro_image_editor/pro_image_editor.dart'
    show TextLayerEffectContent, TextLayerEffectLetter;

/// How far through a loop of [count] frames [frame] is, from `0` to below
/// `1`.
double loopProgress(int frame, int count) => (frame % count) / count;

/// A number from `0` to below `1` that looks random but is always the same
/// for the same [seed] and [salt], so every draw of a frame matches.
double steadyNoise(int seed, [int salt = 0]) {
  var hash = (seed * 73856093) ^ (salt * 19349663);
  hash = (hash ^ (hash >> 13)) & 0x7fffffff;
  hash = (hash * 1103515 + 12345) & 0x7fffffff;
  hash = (hash ^ (hash >> 16)) & 0x7fffffff;
  return hash / 0x80000000;
}

/// How far [shadows] reach beyond the letters on each axis. A look that moves
/// the letters moves them along.
Offset shadowReach(List<Shadow> shadows) {
  var dx = 0.0;
  var dy = 0.0;
  for (final shadow in shadows) {
    // A gaussian blur fades out within three sigma.
    final blur = shadow.blurRadius > 0
        ? Shadow.convertRadiusToSigma(shadow.blurRadius) * 3
        : 0.0;
    dx = math.max(dx, shadow.offset.dx.abs() + blur);
    dy = math.max(dy, shadow.offset.dy.abs() + blur);
  }
  return Offset(dx, dy);
}

/// [offset] with both axes rounded up to whole pixels, for a look's reach.
Offset wholePixels(Offset offset) =>
    Offset(offset.dx.ceilToDouble(), offset.dy.ceilToDouble());

/// A filter that makes everything it draws opaque, however faint it is, so
/// translucent letters give a solid shape.
const ColorFilter solidShape = ColorFilter.matrix([
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 20, 0, //
]);

/// A filter that rounds the corners of whatever it draws and lets shapes that
/// nearly touch flow together, by [softness] pixels.
ImageFilter liquid(double softness) => ImageFilter.compose(
  // Cuts the blur off again where it falls below about half.
  outer: const ColorFilter.matrix([
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 12, -1275, //
  ]),
  inner: ImageFilter.blur(sigmaX: softness, sigmaY: softness),
);

/// How large the squares are that a look covers [area] with: [size], or larger
/// where that takes more than [most] of them.
double squareSize(Rect area, double size, {required int most}) =>
    math.max(size, math.sqrt(area.width * area.height / most));

/// The letters of [content] in [area] as [columns] by [rows] coarse pixels,
/// each whole where the letters cover more than [least] of it and otherwise
/// empty. The caller disposes it.
Image coarseGlyphs(
  TextLayerEffectContent content,
  Rect area, {
  required double pixel,
  required int columns,
  required int rows,
  double least = 0.42,
}) {
  final recorder = PictureRecorder();
  final small = Canvas(recorder)
    ..scale(1 / pixel)
    ..translate(-area.left, -area.top);
  small.layered(
    area,
    Paint()..colorFilter = _wholeOrNone(least),
    () => content.paintGlyphs(small),
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(columns, rows);
  picture.dispose();
  return image;
}

/// Turns what covers more than [least] of a pixel into a whole one, the rest
/// into none. It starts at a whole step of the alpha, so none comes out faint.
ColorFilter _wholeOrNone(double least) => ColorFilter.matrix([
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 255, -255 * (255 * least).ceilToDouble(), //
]);

/// Drawing helpers shared by the looks. [Rect]s bound the layers they open,
/// so they must hold everything drawn inside.
extension LookCanvas on Canvas {
  /// Runs [draw] inside a layer drawn with [paint].
  void layered(Rect bounds, Paint paint, void Function() draw) {
    saveLayer(bounds, paint);
    draw();
    restore();
  }

  /// Draws whatever [draw] draws in [color].
  void tinted(Rect bounds, Color color, void Function() draw) => layered(
    bounds,
    Paint()..colorFilter = ColorFilter.mode(color, BlendMode.srcIn),
    draw,
  );

  /// Draws [draw] only where [mask] draws.
  void masked(
    Rect bounds, {
    required void Function() draw,
    required void Function() mask,
  }) => layered(bounds, Paint(), () {
    draw();
    layered(bounds, Paint()..blendMode = BlendMode.dstIn, mask);
  });

  /// Draws [draw] except where [shape] draws, however faint that is.
  void except(
    Rect bounds, {
    required void Function() draw,
    required void Function() shape,
  }) => layered(bounds, Paint(), () {
    draw();
    layered(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..colorFilter = solidShape,
      shape,
    );
  });

  /// Runs [draw] with the canvas moved by [offset].
  void shifted(Offset offset, void Function() draw) {
    save();
    translate(offset.dx, offset.dy);
    draw();
    restore();
  }

  /// Turns everything drawn from here on by [angle] around [pivot].
  void turn(Offset pivot, double angle) => this
    ..translate(pivot.dx, pivot.dy)
    ..rotate(angle)
    ..translate(-pivot.dx, -pivot.dy);

  /// Stretches everything drawn from here on by [x] and [y] away from
  /// [pivot].
  void stretch(Offset pivot, double x, double y) => this
    ..translate(pivot.dx, pivot.dy)
    ..scale(x, y)
    ..translate(-pivot.dx, -pivot.dy);

  /// Runs [draw] with the canvas moved the way [letter] of [content] is, so
  /// what it draws in the coordinates of the straight text stays with the
  /// letter where the text is bent.
  void onLetter(
    TextLayerEffectContent content,
    TextLayerEffectLetter letter,
    void Function() draw,
  ) {
    final (:foot, :angle) = content.standing(letter);
    save();
    translate(foot.dx, foot.dy);
    rotate(angle);
    translate(-letter.foot.dx, -letter.foot.dy);
    draw();
    restore();
  }

  /// Runs [draw] on what lies inside [path].
  void clipped(Path path, void Function() draw) {
    save();
    clipPath(path);
    draw();
    restore();
  }

  /// Draws a square of [size] around each of [centers], given as x and y in
  /// turn; round dots where [paint] has a round stroke cap.
  void dots(List<double> centers, double size, Paint paint) => drawRawPoints(
    PointMode.points,
    Float32List.fromList(centers),
    paint..strokeWidth = size,
  );

  /// Cuts what [draw] draws in [area] into squares of [size] and draws each
  /// where [place] puts it, or not at all where that is `null`, and [scale]
  /// times as large around its middle.
  void inSquares(
    Rect area,
    double size, {
    required void Function(Canvas canvas) draw,
    required ({Offset move, double opacity})? Function(int column, int row)
    place,
    double Function(int column, int row)? scale,
  }) {
    final columns = (area.width / size).ceil();
    final rows = (area.height / size).ceil();
    // Sharp enough for a screen with three pixels to the point, within what a
    // texture can hold.
    final pixels = math.min(
      (size * 3).ceil().clamp(4, 16),
      math.max(1, 4096 ~/ math.max(columns, rows)),
    );
    final recorder = PictureRecorder();
    draw(
      Canvas(recorder)
        ..scale(pixels / size)
        ..translate(-area.left, -area.top),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(columns * pixels, rows * pixels);
    picture.dispose();

    final transforms = <double>[];
    final sources = <double>[];
    final colors = <int>[];
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final placed = place(column, row);
        if (placed == null) continue;
        final grown = scale?.call(column, row) ?? 1;
        final to =
            area.topLeft +
            Offset(column + (1 - grown) / 2, row + (1 - grown) / 2) * size +
            placed.move;
        transforms.addAll([size * grown / pixels, 0, to.dx, to.dy]);
        sources.addAll([
          for (final (x, y) in [(column, row), (column + 1, row + 1)]) ...[
            (x * pixels).toDouble(),
            (y * pixels).toDouble(),
          ],
        ]);
        colors.add(
          Color.fromRGBO(255, 255, 255, placed.opacity).toARGB32(),
        );
      }
    }
    if (colors.isNotEmpty) {
      drawRawAtlas(
        image,
        Float32List.fromList(transforms),
        Float32List.fromList(sources),
        Int32List.fromList(colors),
        BlendMode.modulate,
        null,
        Paint()..filterQuality = FilterQuality.low,
      );
    }
    image.dispose();
  }

  /// Cuts horizontal lines out of what this layer holds in [bounds], one
  /// every [spacing], [offset] down from the top.
  void cutScanlines(
    Rect bounds, {
    required double spacing,
    required double thickness,
    required double opacity,
    double offset = 0,
  }) {
    final paint = Paint()
      ..color = Color.fromRGBO(0, 0, 0, opacity)
      ..blendMode = BlendMode.dstOut;
    final first = bounds.top + offset % spacing - spacing;
    for (var y = first; y < bounds.bottom; y += spacing) {
      drawRect(
        Rect.fromLTRB(bounds.left, y, bounds.right, y + thickness),
        paint,
      );
    }
  }
}

/// The letters of the scripts written from right to left, such as Hebrew and
/// Arabic.
final RegExp _leftward = RegExp(
  r'(?=\p{L})[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]',
  unicode: true,
);
final RegExp _anyLetter = RegExp(r'\p{L}', unicode: true);

/// Where things a look adds around a text belong. Everything a look draws
/// itself is placed along the straight text and then bent with it.
extension LookContent on TextLayerEffectContent {
  /// The letters that show so far, while the text types itself out.
  List<TextLayerEffectLetter> get shownLetters {
    final shown = lines;
    return [
      for (final letter in letters)
        if (letter.text.trim().isNotEmpty &&
            shown.any((line) => line.contains(letter.rect.center)))
          letter,
    ];
  }

  /// Where [point] of the straight text lies once the text is bent.
  Offset bentPoint(Offset point) => bend(
    Path()..addOval(Rect.fromCircle(center: point, radius: 1)),
  ).getBounds().center;

  /// Where the foot of [letter] is once the text is bent, and how far the
  /// letter is turned there, in radians.
  ({Offset foot, double angle}) standing(TextLayerEffectLetter letter) {
    const aside = Offset(1, 0);
    final foot = letter.foot;
    return (
      foot: bentPoint(foot),
      angle: (bentPoint(foot + aside) - bentPoint(foot - aside)).direction,
    );
  }

  /// Whether the text runs to the left, as Arabic does. The first letter with
  /// a direction of its own decides, so digits before it do not count.
  bool get runsLeft {
    for (final letter in letters) {
      if (_leftward.hasMatch(letter.text)) return true;
      if (_anyLetter.hasMatch(letter.text)) return false;
    }
    return false;
  }

  /// The part of the text something that writes it line by line, from left to
  /// right, covers between [from], or the start, and [to], as shares of the
  /// whole text, with [room] for what the letters draw past the text.
  ///
  /// There is only room between the lines once all of them are written; before
  /// that it would show the next line too early.
  Path writtenBetween(double? from, double to, {required double room}) {
    final path = Path();
    final lines = this.lines;
    final whole = from == null && to >= 1;
    for (final (index, line) in lines.indexed) {
      double share(double progress) =>
          (progress * lines.length - index).clamp(0.0, 1.0);
      final start = from == null ? 0.0 : share(from);
      final end = share(to);
      if (end <= start) continue;
      path.addPath(
        bend(
          Path()..addRect(
            Rect.fromLTRB(
              start == 0 ? line.left - room : line.left + line.width * start,
              line.top - (whole || index == 0 ? room : 0),
              end == 1 ? line.right + room : line.left + line.width * end,
              line.bottom + (whole || index == lines.length - 1 ? room : 0),
            ),
          ),
        ),
        Offset.zero,
      );
    }
    return path;
  }

  /// Where something that writes the text, see [writtenBetween], is at
  /// [progress] below `1`, [drop] line heights below the middle of the line.
  /// The text must have [lines].
  Offset writingAt(double progress, {double drop = 0}) {
    final lines = this.lines;
    final row = (progress * lines.length).floor();
    final line = lines[row];
    return bentPoint(
      Offset(
        line.left + line.width * (progress * lines.length - row),
        line.center.dy + drop * line.height,
      ),
    );
  }

  /// Where something that reads the text over and over is at [progress]
  /// through its loop, starting in the middle of the first line.
  ///
  /// It follows one line to the right and the next one back to the left, and
  /// stays [inset] away from their ends. The text must have [lines].
  Offset wanderAt(double progress, {double inset = 0}) {
    final lines = this.lines;
    // An even number of ways, so it ends on the side it starts from.
    final ways = lines.length + lines.length % 2;
    final way = progress * ways + 0.5;
    Rect lineAt(int way) => lines[math.min(way % ways, lines.length - 1)];
    // It changes lines while it turns around, half way between two ways.
    final turn = (way + 0.5).floor();
    final turned = ((way + 0.5 - turn - 0.5) / 0.4 + 0.5).clamp(0.0, 1.0);
    final line = Rect.lerp(
      lineAt(turn - 1 + ways),
      lineAt(turn),
      turned * turned * (3 - 2 * turned),
    )!;
    return bentPoint(
      line.center -
          Offset(
            math.max<double>(0, line.width / 2 - inset) *
                math.cos(math.pi * way),
            0,
          ),
    );
  }
}
