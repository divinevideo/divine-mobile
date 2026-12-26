import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// The letters spin around like coins, one after the other: their edge and
/// their back are in the look's color, their front in the text's own.
class CoinFlipTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const CoinFlipTextLook();

  /// The color of a gold coin, which the look starts in.
  static const Color gold = Color(0xFFFFC533);

  static const Color _black = Color(0xFF000000);

  /// The frames a letter takes to turn all the way around.
  static const int _turnFrames = 24;

  /// The frame the first letter starts to turn at.
  static const int _firstFrame = 2;

  /// The frames between the first letter and the last.
  static const int _spreadFrames = 26;

  /// How many copies the edge of a letter is drawn from.
  static const int _edgeSteps = 5;

  /// How narrow a letter gets when it is seen from the side.
  static const double _narrowest = 0.04;

  @override
  String get id => 'divine.coinFlip';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 60;

  /// The first letters mid-turn.
  @override
  int get stillFrame => _firstFrame + 9;

  /// How thick a letter is, for text at [fontSize].
  static double thickness(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.05 + 0.13 * lookStrength(effect));

  /// How far the letter at [index] of [count] has turned at [frame], in
  /// radians.
  double angleAt(int frame, int index, int count) {
    final delay = math.min(4, _spreadFrames / math.max(1, count - 1));
    final turned =
        (frame % frameCount - _firstFrame - index * delay) / _turnFrames;
    final share = turned.clamp(0.0, 1.0);
    return math.pi * (1 - math.cos(math.pi * share));
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    shadowReach(shadows) + Offset(thickness(effect, fontSize), 0),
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
    final count = content.letters.length;
    if (count == 0) {
      content.paintLetters(canvas);
      return;
    }
    double angle(int index) => angleAt(frame, index, count);
    // Seen straight from the front, a letter shows no edge.
    bool isTurning(int index) => math.cos(angle(index)) < 0.9999;
    bool isFront(int index) => math.cos(angle(index)) >= 0;
    final thick = thickness(effect, fontSize);

    void face({
      required bool Function(int index) where,
      required double depth,
      Color? color,
    }) => content.paintLetters(
      canvas,
      where: (letter) => where(letter.index),
      fillColor: color,
      place: (canvas, letter) {
        final turned = angle(letter.index);
        final width = math.cos(turned);
        canvas
          ..translate(math.sin(turned) * thick * depth, 0)
          ..stretch(
            letter.foot,
            width.abs() < _narrowest
                ? _narrowest * (width < 0 ? -1 : 1)
                : width,
            1,
          );
      },
    );

    // From the side turned away to the one that is seen.
    final edge = Color.lerp(effect.color, _black, 0.38)!;
    for (var step = 0; step < _edgeSteps; step++) {
      final depth = 0.5 - step / _edgeSteps;
      face(where: isTurning, depth: depth, color: edge);
    }
    face(
      where: (index) => isTurning(index) && !isFront(index),
      depth: -0.5,
      color: effect.color,
    );
    face(
      where: (index) => isTurning(index) && isFront(index),
      depth: -0.5,
    );
    face(where: (index) => !isTurning(index), depth: 0);
  }
}
