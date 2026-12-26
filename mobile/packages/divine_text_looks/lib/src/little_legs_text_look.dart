import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/letter_stand_in.dart';
import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerEffectLetter;

/// Every letter walks along on two little legs with shoes.
class LittleLegsTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const LittleLegsTextLook();

  static const Color _shoe = Color(0xFFFF5A5A);

  /// Where the legs grow out of the letters that do not stand on a round or a
  /// wide foot: how far to the right of the middle, and how far to either side
  /// of there, as shares of the width of the letter.
  static const List<({String letters, double at, double apart})> _feet = [
    // On two feet.
    (
      letters:
          'AÀÁÂÃÄÅĀĂĄHKMNÑŃŇRŘXhkmnñńňx'
          'АДЖИЙКЛМНПХЦШЩЫЯджийклмнпхцшщыя',
      at: 0,
      apart: 0.36,
    ),
    (letters: 'Ww', at: 0, apart: 0.24),
    // On a single one.
    (letters: 'FPpГҐРгґр', at: -0.3, apart: _together),
    (letters: 'rř', at: -0.17, apart: _together),
    (letters: '7', at: -0.12, apart: _together),
    (
      letters:
          'IÌÍÎÏĪİTŢŤȚVYÝŸfiìíîïīıjlłtţťțvyýÿ'
          'ІЇТУФіїтуф',
      at: 0,
      apart: _together,
    ),
    (letters: '1', at: 0.08, apart: _together),
    (letters: '4', at: 0.16, apart: _together),
    (letters: 'qЧч', at: 0.3, apart: _together),
  ];

  /// How far to either side two legs start that share a foot.
  static const double _together = 0.04;

  /// How far each letter is behind the one before it, as a share of the loop,
  /// which is two steps.
  static const double _delay = 0.18;

  @override
  String get id => 'divine.littleLegs';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 24;

  @override
  int get stillFrame => 3;

  /// How long a leg is below the line, for text at [fontSize].
  static double legLength(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.22 + 0.2 * lookStrength(effect));

  /// How far a letter bobs up with every step, for text at [fontSize].
  static double bob(double fontSize) => fontSize * 0.06;

  /// Where one foot of the letter at [index] is at [frame]: how far ahead of
  /// its hip, from `-1` to `1`, and how far off the ground, from `0` to `1`.
  /// [side] is `0` for one leg and `1` for the other.
  ({double ahead, double lifted}) footAt(int frame, int index, int side) {
    final phase = _phase(frame, index) + math.pi * side;
    return (
      ahead: math.sin(phase),
      // It swings ahead through the air and is pushed back on the ground.
      lifted: math.max<double>(0, math.cos(phase)),
    );
  }

  double _phase(int frame, int index) =>
      2 * math.pi * (loopProgress(frame, frameCount) - index * _delay);

  /// How far the letter at [index] is up at [frame], as a share of [bob], and
  /// how far it is turned in radians.
  ({double up, double angle}) bodyAt(int frame, int index) {
    final phase = _phase(frame, index);
    return (up: math.cos(phase).abs(), angle: 0.05 * math.sin(phase));
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    shadowReach(shadows) +
        Offset(
          legLength(effect, fontSize) * 0.5 + fontSize * 0.1,
          math.max(bob(fontSize), legLength(effect, fontSize) - fontSize * 0.1),
        ),
  );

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
    final ahead = content.runsLeft ? -1.0 : 1.0;
    // Behind the letters, also behind those of the next line.
    for (final letter in content.shownLetters) {
      // Commas and emoji are carried along.
      if (isSign(letter.text)) continue;
      for (final side in [0, 1]) {
        _paintLeg(
          effect,
          canvas,
          content,
          letter,
          fontSize,
          frame,
          side,
          ahead,
        );
      }
    }
    content.paintLetters(
      canvas,
      place: (canvas, letter) {
        final body = bodyAt(frame, letter.index);
        // A word drawn whole, as in Arabic, turns less, so its ends stay
        // within reach.
        final share = math.min<double>(
          1,
          fontSize / math.max<double>(1, letter.rect.width),
        );
        canvas
          ..translate(0, -body.up * bob(fontSize))
          ..turn(letter.foot, body.angle * share);
      },
    );
  }

  void _paintLeg(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    TextLayerEffectLetter letter,
    double fontSize,
    int frame,
    int side,
    double ahead,
  ) {
    final length = legLength(effect, fontSize);
    final step = footAt(frame, letter.index, side);
    final width = letter.rect.width;
    final feet = _feet
        .where((feet) => feet.letters.contains(letter.text))
        .firstOrNull;
    final apart = feet == null
        ? math.min(width * 0.18, fontSize * 0.12)
        : width * feet.apart;
    // Starts inside the letter, so it never comes loose.
    final hip =
        letter.foot +
        Offset(
          width * (feet?.at ?? 0) + (2 * side - 1) * apart,
          -fontSize * 0.05,
        );
    final foot = Offset(
      hip.dx + ahead * step.ahead * length * 0.38,
      letter.baseline + length * (0.86 - 0.24 * step.lifted),
    );
    final knee =
        Offset.lerp(hip, foot, 0.55)! +
        Offset(ahead * length * (0.06 + 0.16 * step.lifted), 0);
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = fontSize * width
      ..color = color;
    canvas
      ..drawPath(
        content.bend(
          Path()
            ..moveTo(hip.dx, hip.dy)
            ..quadraticBezierTo(knee.dx, knee.dy, foot.dx, foot.dy),
        ),
        stroke(effect.color, 0.066),
      )
      ..drawPath(
        content.bend(
          Path()
            ..moveTo(foot.dx, foot.dy)
            ..relativeLineTo(ahead * fontSize * 0.1, 0),
        ),
        stroke(_shoe, 0.1),
      );
  }
}
