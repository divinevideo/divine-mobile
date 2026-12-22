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

/// Letters rattle through others in the look's color until, one after the
/// other, the right ones lock in and take on the text's own color.
///
/// The stronger the look, the longer a letter keeps the color: at full
/// strength it never lets go of it.
class ScrambleTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ScrambleTextLook();

  /// The frame the first letter may lock in at.
  static const int _firstFrame = 4;

  /// The frame the last letter has locked in at.
  static const int _lastFrame = 22;

  @override
  String get id => 'divine.scramble';

  @override
  int get frameRate => 12;

  @override
  int get frameCount => 48;

  /// Every letter right, but for a weak look still in the look's color.
  @override
  int get stillFrame => _lastFrame + 1;

  /// The frame the letter at [index] of [count] locks in at.
  static int settlesAt(int index, int count) =>
      _firstFrame + ((_lastFrame - _firstFrame) * (index + 1) / count).ceil();

  /// How many frames a letter keeps the color of [effect] once it has locked
  /// in.
  int _colorFrames(TextLayerEffect effect) =>
      2 + ((frameCount - _firstFrame - 2) * lookStrength(effect)).round();

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) =>
      // A wide letter may stand in for a narrow one at either end.
      wholePixels(shadowReach(shadows) + Offset(fontSize * 0.3, 0));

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
    final step = frame % frameCount;
    final letters = content.letters;
    int settles(TextLayerEffectLetter letter) =>
        settlesAt(letter.index, letters.length);

    final colorFrames = _colorFrames(effect);

    content.paintBackground(canvas);
    if (letters.isEmpty) {
      content.paintLetters(
        canvas,
        fillColor: step < _lastFrame + colorFrames ? effect.color : null,
      );
      return;
    }
    bool isColored(TextLayerEffectLetter letter) =>
        step < settles(letter) + colorFrames;
    content
      ..paintLetters(
        canvas,
        fillColor: effect.color,
        where: isColored,
        replace: (letter) => step < settles(letter)
            ? letterStandIn(letter, letters, step)
            : null,
      )
      ..paintLetters(canvas, where: (letter) => !isColored(letter));
  }
}
