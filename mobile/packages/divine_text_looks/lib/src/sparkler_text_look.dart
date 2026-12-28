import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextGradient,
        TextLayerEffect,
        TextLayerEffectContent;

/// A sparkler writes the text in light, line by line; embers fall from what it
/// has written.
class SparklerTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SparklerTextLook();

  static const Color _white = Color(0xFFFFFFFF);

  /// The frames the sparkler takes to write the whole text.
  static const int _writeFrames = 40;

  /// The frames the light takes to fade at the end of the loop.
  static const int _fadeFrames = 12;

  /// How many sparks fly off the sparkler at a time.
  static const int _sparks = 34;

  /// How many sparks fly off each font size of the written text, and how many
  /// at most.
  static const double _cracklePerLetter = 16;
  static const int _mostCrackle = 280;

  /// How often each of those sparks flies over the loop.
  static const int _flights = 10;

  @override
  String get id => 'divine.sparkler';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 80;

  /// The whole text written, embers still falling.
  @override
  int get stillFrame => _writeFrames;

  /// How much of the text is written at [frame], from `0` to `1`.
  double writtenAt(int frame) =>
      math.min(1, (frame % frameCount + 1) / _writeFrames);

  /// How strongly the light shows at [frame], from `0` to `1`.
  double opacityAt(int frame) {
    final left = frameCount - frame % frameCount;
    final share = math.min<double>(1, left / (_fadeFrames + 1));
    return share * share;
  }

  /// How far sparks fly off the sparkler, for text at [fontSize].
  static double burst(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.4 + 0.4 * lookStrength(effect));

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => (
    width: math.max(width, fontSize * 0.022),
    color: Color.lerp(effect.color, _white, 0.72)!,
  );

  /// Only the lines the sparkler draws, the letters stay empty.
  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => const TextGradient(colors: [Color(0x00000000), Color(0x00000000)]);

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final spark = burst(effect, fontSize) + fontSize * 0.05;
    return wholePixels(Offset(spark, spark));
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
    final step = frame % frameCount;
    final written = writtenAt(step);
    final area = content.bounds.inflate(fontSize * 1.5);
    canvas.layered(
      area,
      Paint()..color = _white.withValues(alpha: opacityAt(step)),
      () {
        void light() => _paintLight(effect, canvas, content, area, fontSize);
        if (written < 1) {
          canvas.masked(
            area,
            draw: light,
            mask: () => canvas.drawPath(
              content.writtenBetween(null, written, room: fontSize),
              // The glow does not end at an edge.
              Paint()
                ..maskFilter = MaskFilter.blur(
                  BlurStyle.normal,
                  fontSize * 0.05,
                ),
            ),
          );
        } else {
          light();
        }
        _paintCrackle(effect, canvas, content, fontSize, step, written);
        if (written < 1) {
          _paintBurst(effect, canvas, content, fontSize, step, written);
        }
      },
    );
  }

  /// Draws the lines of the letters and their glow.
  static void _paintLight(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    Rect area,
    double fontSize,
  ) {
    content.paintShadows(canvas);
    final k = lookStrength(effect);
    for (final sigma in [0.07 + 0.05 * k, 0.025]) {
      canvas.layered(
        area,
        Paint()
          ..colorFilter = ColorFilter.mode(effect.color, BlendMode.srcIn)
          ..imageFilter = ImageFilter.blur(
            sigmaX: fontSize * sigma,
            sigmaY: fontSize * sigma,
          ),
        () => content.paintGlyphs(canvas),
      );
    }
    content.paintGlyphs(canvas);
  }

  /// Draws the sparks that fly off what is [written], most of them where the
  /// sparkler has just been.
  void _paintCrackle(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    int step,
    double written,
  ) {
    final length = content.lines.fold<double>(
      0,
      (sum, line) => sum + line.width,
    );
    final count = math.min(
      _mostCrackle,
      (length / fontSize * _cracklePerLetter).ceil(),
    );
    final reach = burst(effect, fontSize) * 0.6;
    for (var i = 0; i < count; i++) {
      final from = steadyNoise(i, 1);
      if (from >= written) continue;
      final flights = loopProgress(step, frameCount) * _flights;
      final flight = flights + steadyNoise(i, 2);
      final flown = flight % 1;
      // Another way each time.
      final seed = i * _flights + flight.floor() % _flights;
      final since = (step + 1) / _writeFrames - from;
      final heat = 0.65 + 0.35 * math.exp(-since * 5);
      final start = content.writingAt(
        from,
        drop: steadyNoise(i, 3) * 0.4 - 0.2,
      );
      final way = Offset.fromDirection(
        2 * math.pi * steadyNoise(seed, 4),
        reach * (0.3 + 0.7 * steadyNoise(seed, 5)),
      );
      Offset at(double flown) =>
          start + way * flown + Offset(0, flown * flown * reach * 0.4);
      final color = Color.lerp(effect.color, _white, i.isEven ? 0.7 : 0.25)!;
      canvas.drawLine(
        at(math.max(0, flown - 0.3)),
        at(flown),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = fontSize * 0.028 * (1 - flown * 0.5)
          ..color = color.withValues(
            alpha: color.a * heat * (1 - flown * flown),
          ),
      );
    }
  }

  /// Draws the burning end of the sparkler.
  void _paintBurst(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    int step,
    double written,
  ) {
    final middle = content.writingAt(written, drop: math.sin(step * 0.9) * 0.2);
    final reach = burst(effect, fontSize);
    canvas.drawCircle(
      middle,
      reach,
      Paint()
        ..shader = Gradient.radial(
          middle,
          reach,
          [
            _white,
            effect.color.withValues(alpha: 0.6),
            effect.color.withValues(alpha: 0),
          ],
          [0, 0.3, 1],
        ),
    );
    for (var i = 0; i < _sparks; i++) {
      final seed = step * _sparks + i;
      final way = Offset.fromDirection(
        2 * math.pi * (i + steadyNoise(seed, 6)) / _sparks,
        reach * (0.35 + 0.65 * steadyNoise(seed, 7)),
      );
      final color = Color.lerp(effect.color, _white, i.isEven ? 0.85 : 0.4)!;
      canvas
        ..drawLine(
          middle + way * 0.25,
          middle + way,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = fontSize * 0.02
            ..color = color.withValues(alpha: 0.9),
        )
        ..drawCircle(middle + way, fontSize * 0.024, Paint()..color = color);
    }
    canvas.drawCircle(middle, fontSize * 0.09, Paint()..color = _white);
  }
}
