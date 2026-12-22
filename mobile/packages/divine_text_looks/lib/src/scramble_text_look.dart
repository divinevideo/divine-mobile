import 'dart:ui';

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

  static const String _upper = 'ABCDEFGHKLMNPRSTUVXYZ';
  static const String _lower = 'abcdeghknopqrsuvxyz';
  static const String _digits = '0123456789';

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
        replace: (letter) =>
            step < settles(letter) ? _standIn(letter, letters, step) : null,
      )
      ..paintLetters(canvas, where: (letter) => !isColored(letter));
  }

  /// What shows in place of [letter] at [step]: a letter of its kind, or
  /// another one of the text for a script that has no kind here.
  static String? _standIn(
    TextLayerEffectLetter letter,
    List<TextLayerEffectLetter> letters,
    int step,
  ) {
    final noise = steadyNoise(letter.index * 31 + step, 7);
    String pick(String from) => from[(noise * from.length).floor()];

    final text = letter.text;
    if (_isBetween(text, 'A', 'Z')) return pick(_upper);
    if (_isBetween(text, 'a', 'z')) return pick(_lower);
    if (_isBetween(text, '0', '9')) return pick(_digits);
    if (_isSign(text)) return null;
    final others = [
      for (final other in letters)
        if (!_isSign(other.text)) other.text,
    ];
    return others[(noise * others.length).floor()];
  }

  /// Whether [text] is punctuation, another sign or an emoji, which stay
  /// where they are.
  static bool _isSign(String text) {
    final rune = text.runes.first;
    return rune < 0xC0 ||
        (rune >= 0x2000 && rune < 0x2C00) ||
        (rune >= 0x1F000 && rune < 0x20000);
  }

  static bool _isBetween(String text, String first, String last) =>
      text.length == 1 &&
      text.compareTo(first) >= 0 &&
      text.compareTo(last) <= 0;
}
