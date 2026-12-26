import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextGradient,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerEffectLetter;

/// Letters of jelly: something nudges them, one after the other, and they
/// wobble until they stand still.
class JellyTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const JellyTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// How many times a letter swings back and forth before it rests.
  static const int _swings = 4;

  /// How much later each letter is nudged than the one before it, as a share
  /// of the loop.
  static const double _delay = 0.025;

  @override
  String get id => 'divine.jelly';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 48;

  /// How far a letter is squashed at most, as a share of its size.
  static double squash(TextLayerEffect effect) =>
      0.12 + 0.2 * lookStrength(effect);

  /// How far the letter at [index] is squashed at [frame]: wider and lower
  /// above `0`, narrower and higher below it.
  double wobbleAt(TextLayerEffect effect, int frame, int index) {
    final time = (loopProgress(frame, frameCount) - index * _delay) % 1;
    // Falls to nothing at the end, so the loop closes without a jump.
    final rest = math.exp(-3 * time) * (1 - time);
    return squash(effect) * math.sin(2 * math.pi * _swings * time) * rest;
  }

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => TextGradient(
    colors: [
      Color.lerp(effect.color, _white, 0.55)!,
      effect.color,
      Color.lerp(effect.color, _black, 0.25)!,
    ],
    angle: math.pi / 2,
  );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final most = squash(effect) * fontSize;
    return wholePixels(shadowReach(shadows) * 1.35 + Offset(most, most * 1.2));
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
      ..paintLetters(
        canvas,
        place: (canvas, letter) => _nudge(
          canvas,
          letter,
          wobbleAt(effect, frame, letter.index),
          fontSize,
        ),
      );
  }

  static void _nudge(
    Canvas canvas,
    TextLayerEffectLetter letter,
    double wobble,
    double fontSize,
  ) {
    // A word drawn whole, as in Arabic, widens no further than a letter.
    final share = math.min<double>(
      1,
      fontSize / math.max<double>(1, letter.rect.width),
    );
    final foot = letter.foot;
    canvas
      ..translate(foot.dx, foot.dy)
      ..skew(wobble * 0.5, 0)
      ..scale(1 + wobble * share, 1 - wobble)
      ..translate(-foot.dx, -foot.dy);
  }
}
