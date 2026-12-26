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

/// Every letter gets a pair of googly eyes that roll while it bobs about.
class GooglyEyesTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const GooglyEyesTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF14171B);

  /// How far each letter is behind the one before it, as a share of the loop.
  static const double _delay = 0.16;

  /// How far above the line the eyes sit, as a share of the font size, on
  /// letters without a stem that reaches up and on the others.
  static const String _lowLetters = 'acegmnopqrsuvwxyz';
  static const double _low = 0.56;
  static const double _high = 0.72;

  @override
  String get id => 'divine.googlyEyes';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 40;

  @override
  int get stillFrame => 6;

  /// How large an eye is on a letter of [width], for text at [fontSize].
  static double eyeRadius(
    TextLayerEffect effect,
    double fontSize,
    double width,
  ) {
    final largest = fontSize * (0.095 + 0.08 * lookStrength(effect));
    return (width * 0.3).clamp(largest * 0.6, largest);
  }

  /// How high a letter hops, for text at [fontSize].
  static double hop(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.03 + 0.07 * lookStrength(effect));

  /// How far the letter at [index] is up at [frame], as a share of [hop], and
  /// how far it is turned in radians.
  ({double up, double angle}) bobAt(int frame, int index) {
    final phase =
        2 * math.pi * (loopProgress(frame, frameCount) - index * _delay);
    return (up: math.sin(phase).abs(), angle: 0.06 * math.sin(phase));
  }

  /// Which way the pupil of the letter at [index] has rolled at [frame], in
  /// radians; [side] is `0` for its left eye and `1` for its right one.
  double lookAt(int frame, int index, int side) {
    final turn = 2 * math.pi * loopProgress(frame, frameCount);
    // Goes around once, but in fits and starts as loose pupils do.
    return turn +
        0.8 * math.sin(2 * turn + index) +
        2 * math.pi * steadyNoise(index, 1) +
        0.4 * side;
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // On a narrow letter the eyes stand out on both sides.
    final aside = 2 * eyeRadius(effect, fontSize, 0);
    return wholePixels(
      shadowReach(shadows) +
          Offset(aside, hop(effect, fontSize) + fontSize * 0.1),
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
    // A word drawn whole, as in Arabic, turns less, so its ends stay within
    // reach.
    double angle(TextLayerEffectLetter letter) =>
        bobAt(frame, letter.index).angle *
        math.min(1, fontSize / math.max<double>(1, letter.rect.width));
    double up(TextLayerEffectLetter letter) =>
        bobAt(frame, letter.index).up * hop(effect, fontSize);

    content
      ..paintBackground(canvas)
      ..paintLetters(
        canvas,
        place: (canvas, letter) => canvas
          ..translate(0, -up(letter))
          ..turn(letter.foot, angle(letter)),
      );

    for (final letter in content.shownLetters) {
      // An emoji has eyes of its own, and a comma needs none.
      if (isSign(letter.text)) continue;
      final radius = eyeRadius(effect, fontSize, letter.rect.width);
      final height = _lowLetters.contains(letter.text) ? _low : _high;
      for (final side in [0, 1]) {
        final from = Offset(
          (2 * side - 1) * radius * 0.98,
          -height * fontSize,
        );
        final turned = Offset.fromDirection(
          from.direction + angle(letter),
          from.distance,
        );
        final eye = content.bentPoint(
          letter.foot - Offset(0, up(letter)) + turned,
        );
        final pupil =
            eye +
            Offset.fromDirection(
              lookAt(frame, letter.index, side),
              radius * 0.4,
            );
        canvas
          ..drawCircle(eye, radius * 1.1, Paint()..color = _black)
          ..drawCircle(eye, radius * 0.97, Paint()..color = _white)
          ..drawCircle(pupil, radius * 0.52, Paint()..color = _black)
          ..drawCircle(
            pupil - Offset(radius, radius) * 0.16,
            radius * 0.13,
            Paint()..color = _white,
          );
      }
    }
  }
}
