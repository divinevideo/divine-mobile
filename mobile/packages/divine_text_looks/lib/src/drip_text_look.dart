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

/// Wet paint running down from the letters, with a drop falling now and then.
///
/// A run is the shape of the letters smeared down in a narrow column, so it
/// starts at whatever edge the letters have there, in any font.
class DripTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const DripTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// How many copies of the letters the longest run is smeared from.
  static const int _steps = 14;

  /// How far apart the places a run may start at lie, as a share of the font
  /// size.
  static const double _spacingShare = 0.17;

  /// The share of those places that stay dry.
  static const double _dry = 0.3;

  @override
  String get id => 'divine.drip';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How long the longest run gets, for text at [fontSize].
  static double longestRun(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.22 + 0.4 * lookStrength(effect));

  /// How far below the letters a drop falls before it is gone, for text at
  /// [fontSize].
  static double fall(TextLayerEffect effect, double fontSize) =>
      longestRun(effect, fontSize) + fontSize * 0.35;

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => TextGradient(
    colors: [
      Color.lerp(effect.color, _white, 0.3)!,
      effect.color,
      Color.lerp(effect.color, _black, 0.12)!,
    ],
    angle: math.pi / 2,
  );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(Offset(0, fall(effect, fontSize)));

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

    final time = loopProgress(frame, frameCount);
    final longest = longestRun(effect, fontSize);
    final area = content.bounds.inflate(
      fall(effect, fontSize) + fontSize * 0.2,
    );
    final paint = Color.lerp(effect.color, _black, 0.12)!;
    canvas.layered(
      area,
      Paint()
        ..imageFilter = liquid(fontSize * 0.016)
        ..colorFilter = ColorFilter.mode(paint, BlendMode.srcIn),
      () {
        final runs = _runs(content.bounds, fontSize, time);
        for (var step = 0; step <= _steps; step++) {
          final share = step / _steps;
          final wet = Path();
          for (final run in runs) {
            if (run.length < share) continue;
            // Slimmer half way down and round and heavy at the end.
            final along = run.length == 0 ? 0.0 : share / run.length;
            final width = run.width * (along > 0.75 ? 1.25 : 1 - 0.35 * along);
            wet.addRect(
              Rect.fromLTRB(
                run.x - width / 2,
                area.top,
                run.x + width / 2,
                area.bottom,
              ),
            );
          }
          canvas.clipped(
            wet,
            () => canvas.shifted(
              Offset(0, longest * share),
              () => content.paintGlyphs(canvas),
            ),
          );
        }
        _paintDrops(canvas, content, effect, fontSize, time);
      },
    );
    content.paintGlyphs(canvas);
  }

  /// Where paint runs down across [bounds], and how long each run is at
  /// [time], as a share of the longest one.
  static List<({double x, double width, double length})> _runs(
    Rect bounds,
    double fontSize,
    double time,
  ) {
    final spacing = fontSize * _spacingShare;
    final count = math.max(1, (bounds.width / spacing).floor());
    return [
      for (var i = 0; i < count; i++)
        if (steadyNoise(i, 1) >= _dry)
          (
            x: bounds.left + spacing * (i + 0.2 + 0.6 * steadyNoise(i, 2)),
            width: fontSize * (0.05 + 0.035 * steadyNoise(i, 3)),
            length:
                (0.25 + 0.6 * steadyNoise(i, 4)) *
                (0.85 +
                    0.15 * math.sin(2 * math.pi * (time + steadyNoise(i, 5)))),
          ),
    ];
  }

  /// Draws a drop falling from about every other letter.
  void _paintDrops(
    Canvas canvas,
    TextLayerEffectContent content,
    TextLayerEffect effect,
    double fontSize,
    double time,
  ) {
    final paint = Paint()..color = _white;
    for (final letter in content.letters) {
      if (letter.index.isOdd) continue;
      final progress = (time + steadyNoise(letter.index, 6)) % 1;
      if (progress < 0.45) continue;
      final falling = (progress - 0.45) / 0.55;
      final start = longestRun(effect, fontSize) * 0.6;
      final end = fall(effect, fontSize) - fontSize * 0.06;
      final center = Offset(
        letter.rect.left +
            letter.rect.width * (0.3 + 0.4 * steadyNoise(letter.index, 7)),
        // Falls faster the longer it falls.
        letter.baseline + start + (end - start) * falling * falling,
      );
      final radius = fontSize * 0.042 * (1 - 0.35 * falling);
      canvas.drawPath(
        content.bend(
          Path()..addOval(
            Rect.fromCenter(
              center: center,
              width: radius * 2,
              height: radius * 2.6,
            ),
          ),
        ),
        paint,
      );
    }
  }
}
