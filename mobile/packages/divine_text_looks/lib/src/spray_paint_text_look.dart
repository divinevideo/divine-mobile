import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Someone sprays the text on from left to right, line by line, in soft paint
/// with a mist of droplets around it.
class SprayPaintTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SprayPaintTextLook();

  static const Color _white = Color(0xFFFFFFFF);

  /// Has the blurred letters reach further before they fade.
  static const ColorFilter _boost = ColorFilter.matrix([
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 5, 0, //
  ]);

  /// The frames the can takes to spray the whole text.
  static const int _sprayFrames = 28;

  /// The frames the paint takes to fade at the end of the loop.
  static const int _fadeFrames = 8;

  /// How many droplets land around each square of the font size, and how many
  /// at most.
  static const int _dropletsPerSquare = 110;
  static const int _mostDroplets = 1600;

  /// How many droplets fly out of the can at a time.
  static const int _burst = 40;

  @override
  String get id => 'divine.sprayPaint';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// The whole text sprayed.
  @override
  int get stillFrame => _sprayFrames + 1;

  /// How much of the text is sprayed at [frame], from `0` to `1`.
  double sprayedAt(int frame) =>
      math.min(1, (frame % frameCount + 1) / _sprayFrames);

  /// How strongly the paint shows at [frame], from `0` to `1`.
  double opacityAt(int frame) {
    final left = frameCount - frame % frameCount;
    final share = math.min<double>(1, left / (_fadeFrames + 1));
    return share * share;
  }

  /// How far the mist reaches beyond the letters, for text at [fontSize].
  static double mist(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.1 + 0.22 * lookStrength(effect));

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final reach = mist(effect, fontSize) + fontSize * 0.06;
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
    content.paintBackground(canvas);
    if (content.lines.isEmpty) return;
    final reach = mist(effect, fontSize);
    final area = content.bounds.inflate(fontSize);
    final sprayed = sprayedAt(frame);
    canvas.layered(
      area,
      Paint()..color = _white.withValues(alpha: opacityAt(frame)),
      () {
        canvas.masked(
          area,
          draw: () => _paintPaint(effect, canvas, content, fontSize, reach),
          // Its end is as soft as the edge of a spray cone.
          mask: () => canvas.drawPath(
            content.writtenBetween(null, sprayed, room: fontSize),
            Paint()
              ..maskFilter = sprayed < 1
                  ? MaskFilter.blur(BlurStyle.normal, fontSize * 0.1)
                  : null,
          ),
        );
        if (sprayed < 1) {
          _paintBurst(effect, canvas, content, fontSize, reach, frame);
        }
      },
    );
  }

  /// Draws the whole text in paint.
  static void _paintPaint(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    double reach,
  ) {
    final bounds = content.bounds;
    final area = bounds.inflate(fontSize);
    final color = effect.color;
    void tone(Color tone, Offset by, {ImageFilter? blur}) => canvas.layered(
      area,
      Paint()
        ..imageFilter = blur
        ..colorFilter = ColorFilter.mode(tone, BlendMode.srcIn),
      () => canvas.shifted(by, () => content.paintGlyphs(canvas)),
    );

    content.paintShadows(canvas);
    // The mist, thick near the letters and thin further out.
    for (final share in [0.33, 0.14]) {
      tone(
        color,
        Offset.zero,
        blur: ImageFilter.blur(
          sigmaX: reach * share,
          sigmaY: reach * share,
          tileMode: TileMode.decal,
        ),
      );
    }
    // Fewer droplets land the further away from the letters.
    canvas.masked(
      area,
      draw: () =>
          _paintDroplets(canvas, bounds.inflate(reach), color, fontSize),
      mask: () => canvas.layered(
        area,
        Paint()
          ..colorFilter = _boost
          ..imageFilter = ImageFilter.blur(
            sigmaX: reach * 0.36,
            sigmaY: reach * 0.36,
            tileMode: TileMode.decal,
          ),
        () => content.paintGlyphs(canvas),
      ),
    );

    // Lit from the upper left, where the paint lies thickest.
    tone(Color.lerp(color, _white, 0.6)!, Offset.zero);
    canvas.masked(
      area,
      draw: () => tone(color, Offset(fontSize, fontSize) * 0.022),
      mask: () => content.paintGlyphs(canvas),
    );
  }

  static void _paintDroplets(
    Canvas canvas,
    Rect area,
    Color color,
    double fontSize,
  ) {
    final count = math.min(
      _mostDroplets,
      (area.width * area.height / (fontSize * fontSize) * _dropletsPerSquare)
          .round(),
    );
    const sizes = [0.022, 0.034, 0.052];
    final droplets = [for (final _ in sizes) <double>[]];
    for (var i = 0; i < count; i++) {
      // Most of them are small.
      final large = steadyNoise(i, 3);
      droplets[large > 0.93
            ? 2
            : large > 0.65
            ? 1
            : 0]
        ..add(area.left + area.width * steadyNoise(i, 1))
        ..add(area.top + area.height * steadyNoise(i, 2));
    }
    for (final (index, size) in sizes.indexed) {
      if (droplets[index].isEmpty) continue;
      canvas.dots(
        droplets[index],
        fontSize * size,
        Paint()
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.75),
      );
    }
  }

  /// Draws the droplets on their way out of the can.
  void _paintBurst(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    double reach,
    int frame,
  ) {
    final middle = content.writingAt(
      sprayedAt(frame),
      drop: math.sin(frame * 1.7) * 0.22,
    );
    final bounds = content.bounds.inflate(reach);
    final droplets = <double>[];
    for (var i = 0; i < _burst; i++) {
      final seed = frame % frameCount * _burst + i;
      final way = steadyNoise(seed, 5);
      final droplet =
          middle +
          Offset.fromDirection(
            2 * math.pi * steadyNoise(seed, 4),
            // Closer together in the middle.
            fontSize * 0.42 * way * way,
          );
      if (!bounds.contains(droplet)) continue;
      droplets
        ..add(droplet.dx)
        ..add(droplet.dy);
    }
    if (droplets.isEmpty) return;
    canvas.dots(
      droplets,
      fontSize * 0.036,
      Paint()
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(effect.color, _white, 0.35)!,
    );
  }
}
