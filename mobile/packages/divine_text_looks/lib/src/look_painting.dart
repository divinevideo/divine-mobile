import 'dart:math' as math;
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

  /// Runs [draw] on what lies inside [path].
  void clipped(Path path, void Function() draw) {
    save();
    clipPath(path);
    draw();
    restore();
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
