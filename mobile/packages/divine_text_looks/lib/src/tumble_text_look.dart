import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// The letters drop out of the line one by one and then plop back into it
/// from above.
class TumbleTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const TumbleTextLook();

  static const Color _white = Color(0xFFFFFFFF);

  /// The frame the first letter falls at, how many frames later the last one
  /// may, and the frames it takes.
  static const int _dropFrame = 7;
  static const int _dropSpread = 13;
  static const int _dropFrames = 8;

  /// The same for the way back, bounces included.
  static const int _returnFrame = 30;
  static const int _returnSpread = 11;
  static const int _returnFrames = 15;

  /// The share of the way back after which a letter first touches the line,
  /// and after which it does so again. It then hops once more and comes to
  /// rest at the end of the way.
  static const double _firstTouch = 0.5;
  static const double _secondTouch = 0.8;

  @override
  String get id => 'divine.tumble';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 60;

  /// The first letters on their way down.
  @override
  int get stillFrame => _dropFrame + 7;

  /// How far a letter falls, for text at [fontSize].
  static double fall(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.45 + 0.75 * lookStrength(effect));

  /// Where the letter at [index] is at [frame]: how far below its place as a
  /// share of the way it [fall]s, how far it is turned in radians, and how
  /// strongly it shows.
  ({double below, double angle, double opacity}) letterAt(
    int frame,
    int index,
  ) {
    final step = frame % frameCount;
    final back =
        (step - _returnFrame - _returnSpread * steadyNoise(index, 2)) /
        _returnFrames;
    if (back > 0) {
      return (
        below: -_bounce(math.min(1, back)),
        angle: 0,
        opacity: math.min(1, back * 5),
      );
    }
    final fallen =
        (step - _dropFrame - _dropSpread * steadyNoise(index, 1)) / _dropFrames;
    if (fallen <= 0) return (below: 0, angle: 0, opacity: 1);
    final way = math.min<double>(1, fallen);
    return (
      below: way * way,
      angle: way * (2 * steadyNoise(index, 3) - 1) * 1.1,
      opacity: 1 - way * way * way,
    );
  }

  /// How high above the line a letter is after [share] of its way back, from
  /// `1` where it starts to `0` where it rests.
  static double _bounce(double share) {
    if (share < _firstTouch) {
      final way = share / _firstTouch;
      return 1 - way * way;
    }
    final (from, to, height) = share < _secondTouch
        ? (_firstTouch, _secondTouch, 0.16)
        : (_secondTouch, 1.0, 0.035);
    final way = 2 * (share - from) / (to - from) - 1;
    return height * (1 - way * way);
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    // The shadows turn with the letters.
    shadowReach(shadows) * 1.5 +
        Offset(fontSize * 0.35, fall(effect, fontSize) + fontSize * 0.15),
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
    final height = fall(effect, fontSize);
    void letters(bool Function(int index) where) => content.paintLetters(
      canvas,
      where: (letter) => where(letter.index),
      place: (canvas, letter) {
        final at = letterAt(frame, letter.index);
        // A word drawn whole, as in Arabic, turns less, so its ends stay
        // within reach.
        final share = math.min<double>(
          1,
          fontSize / math.max<double>(1, letter.rect.width),
        );
        canvas
          ..translate(0, at.below * height)
          ..turn(letter.rect.center, at.angle * share);
      },
    );

    letters((index) => letterAt(frame, index).opacity >= 1);
    final area = content.bounds.inflate(height + fontSize);
    for (final letter in content.letters) {
      final opacity = letterAt(frame, letter.index).opacity;
      if (opacity <= 0 || opacity >= 1) continue;
      canvas.layered(
        area,
        Paint()..color = _white.withValues(alpha: opacity),
        () => letters((index) => index == letter.index),
      );
    }
  }
}
