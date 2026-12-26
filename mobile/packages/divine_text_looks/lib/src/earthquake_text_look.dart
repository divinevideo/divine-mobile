import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// The ground shakes under the letters, dust flies up, and then they stand
/// still again.
class EarthquakeTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const EarthquakeTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _dust = Color(0xFFCDB08A);

  /// The frames the ground shakes for; it rests for the others.
  static const int _shakingFrames = 38;

  /// How many specks of dust fly up for each font size of a line.
  static const double _specks = 12;

  @override
  String get id => 'divine.earthquake';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 60;

  /// Early in the quake, with the letters still easy to read.
  @override
  int get stillFrame => 6;

  /// How hard the ground shakes at [frame], from `0` to `1`.
  double forceAt(int frame) {
    final step = frame % frameCount;
    if (step >= _shakingFrames) return 0;
    return math.sin(math.pi * step / _shakingFrames);
  }

  /// How far a letter is thrown at most on each axis, for text at [fontSize].
  static double throwOf(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.035 + 0.075 * lookStrength(effect));

  /// How far a letter is turned at most, in radians.
  static double tilt(TextLayerEffect effect) =>
      0.04 + 0.1 * lookStrength(effect);

  /// Where the letter at [index] is thrown at [frame] and how far it is
  /// turned.
  ({Offset offset, double angle}) throwAt(
    TextLayerEffect effect,
    double fontSize,
    int frame,
    int index,
  ) {
    final force = forceAt(frame);
    final seed = frame % frameCount * 57 + index;
    double swing(int salt) => force * (2 * steadyNoise(seed, salt) - 1);
    return (
      offset: Offset(swing(1), swing(2)) * throwOf(effect, fontSize),
      angle: swing(3) * tilt(effect),
    );
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final most = throwOf(effect, fontSize) * 2;
    final lean = math.sin(tilt(effect)) * fontSize;
    return wholePixels(
      shadowReach(shadows) * (1 + math.sin(tilt(effect))) +
          Offset(math.max(most, most / 2 + lean), most + lean / 2),
    );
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
    final force = forceAt(frame);
    if (force <= 0) {
      content
        ..paintShadows(canvas)
        ..paintGlyphs(canvas);
      return;
    }
    // The eye sees the text twice while it shakes.
    final area = content.bounds.inflate(fontSize);
    for (final side in const [-1, 1]) {
      final swing = throwAt(effect, fontSize, frame, 1000 + side).offset;
      canvas.layered(
        area,
        Paint()..color = _white.withValues(alpha: 0.28 * force),
        () => canvas.shifted(
          Offset(swing.dx.abs() * side, swing.dy) * 2,
          () => content.paintGlyphs(canvas),
        ),
      );
    }
    content.paintLetters(
      canvas,
      place: (canvas, letter) {
        final swing = throwAt(effect, fontSize, frame, letter.index);
        // A word drawn whole, as in Arabic, turns less, so its ends stay
        // within reach.
        final share = math.min<double>(
          1,
          fontSize / math.max<double>(1, letter.rect.width),
        );
        canvas
          ..translate(swing.offset.dx, swing.offset.dy)
          ..turn(letter.foot, swing.angle * share);
      },
    );
    _paintDust(canvas, content, fontSize, frame);
  }

  void _paintDust(
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    int frame,
  ) {
    final step = frame % frameCount;
    for (final (row, line) in content.lines.indexed) {
      final count = (line.width / fontSize * _specks).ceil();
      for (var i = 0; i < count; i++) {
        final seed = row * 977 + i;
        // Each speck is thrown up once and is down again before the end.
        final flown =
            (step - 4 - steadyNoise(seed, 1) * 18) / (_shakingFrames - 22);
        if (flown <= 0 || flown >= 1) continue;
        final up = math.sin(math.pi * flown) * (0.2 + steadyNoise(seed, 2));
        canvas.drawCircle(
          content.bentPoint(
            Offset(
              line.left + line.width * steadyNoise(seed, 3),
              line.bottom - fontSize * (0.1 + 0.38 * up),
            ),
          ),
          fontSize * (0.016 + 0.03 * steadyNoise(seed, 4)),
          Paint()..color = _dust.withValues(alpha: 0.85 * (1 - flown)),
        );
      }
    }
  }
}
