import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Every letter hops and tilts on its own, one after the other.
class DancingTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const DancingTextLook();

  /// How far each letter is behind the one before it, as a share of the loop.
  static const double _delay = 0.13;

  @override
  String get id => 'divine.dancing';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 24;

  /// The first letter on the ground, the second in the air.
  @override
  int get stillFrame => 12;

  /// How high a letter hops, for text at [fontSize].
  static double height(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.1 + 0.2 * lookStrength(effect));

  /// How far a letter tilts to each side, in radians.
  static double tilt(TextLayerEffect effect) =>
      0.07 + 0.13 * lookStrength(effect);

  /// How far the letter at [index] is up in the air and how far it is turned
  /// at [frame].
  ({double hop, double angle}) stepAt(
    TextLayerEffect effect,
    double fontSize,
    int frame,
    int index,
  ) {
    final phase =
        2 * math.pi * (loopProgress(frame, frameCount) - index * _delay);
    return (
      hop: height(effect, fontSize) * math.max<double>(0, math.sin(phase)),
      angle: tilt(effect) * math.cos(phase) * (index.isEven ? 1 : -1),
    );
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final lean = math.sin(tilt(effect)) * fontSize;
    return wholePixels(
      // The shadows turn with the letters.
      shadowReach(shadows) * (1 + math.sin(tilt(effect))) +
          Offset(lean, height(effect, fontSize) + lean / 2),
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
    content
      ..paintBackground(canvas)
      ..paintLetters(
        canvas,
        place: (canvas, letter) {
          final step = stepAt(effect, fontSize, frame, letter.index);
          // A word drawn whole, as in Arabic, turns less, so its ends stay
          // within reach.
          final share = math.min<double>(
            1,
            fontSize / math.max<double>(1, letter.rect.width),
          );
          final foot = letter.foot;
          canvas
            ..translate(foot.dx, foot.dy - step.hop)
            ..rotate(step.angle * share)
            ..translate(-foot.dx, -foot.dy);
        },
      );
  }
}
