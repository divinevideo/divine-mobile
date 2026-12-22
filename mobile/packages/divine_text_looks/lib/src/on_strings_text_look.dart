import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerEffectLetter;

/// Every letter hangs from a string of its own and swings on it.
class OnStringsTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const OnStringsTextLook();

  /// How far each letter swings behind the one before it, in radians of its
  /// swing.
  static const double _delay = 0.45;

  /// How high above the line a letter meets its string where it is not the
  /// height of a capital, as a share of the font size: letters without a
  /// stem that reaches up, and those that are open at the top.
  static const Map<String, double> _tops = {
    'acegmnopqrsz\u00DFhbd': 0.5,
    'HMNWXKk': 0.36,
    'wx': 0.28,
    'uvyUVYJL': 0.12,
  };
  static const double _capital = 0.68;

  @override
  String get id => 'divine.onStrings';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 60;

  /// How long the strings are above the line, for text at [fontSize].
  static double length(double fontSize) => fontSize * 0.5;

  /// How far a letter swings to each side, in radians.
  static double swing(TextLayerEffect effect) =>
      0.04 + 0.13 * lookStrength(effect);

  /// How far the letter at [index] is turned around the top of its string at
  /// [frame], in radians.
  double angleAt(TextLayerEffect effect, int frame, int index) =>
      swing(effect) *
      math.sin(
        2 * math.pi * loopProgress(frame, frameCount) - index * _delay + 0.6,
      );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final way = math.sin(swing(effect)) * (length(fontSize) + fontSize * 1.2);
    return wholePixels(
      shadowReach(shadows) * (1 + math.sin(swing(effect))) +
          Offset(way, length(fontSize)),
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
    // A word drawn whole, as in Arabic, swings less, so its ends stay within
    // reach.
    double angle(TextLayerEffectLetter letter) =>
        angleAt(effect, frame, letter.index) *
        math.min(1, fontSize / math.max<double>(1, letter.rect.width));

    content.paintBackground(canvas);
    for (final letter in content.shownLetters) {
      _paintString(effect, canvas, content, letter, angle(letter), fontSize);
    }
    content.paintLetters(
      canvas,
      place: (canvas, letter) =>
          canvas.turn(_hook(letter, fontSize), angle(letter)),
    );
  }

  /// Where the string of [letter] hangs from.
  static Offset _hook(TextLayerEffectLetter letter, double fontSize) =>
      letter.rect.topCenter - Offset(0, length(fontSize));

  static void _paintString(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    TextLayerEffectLetter letter,
    double angle,
    double fontSize,
  ) {
    final hook = _hook(letter, fontSize);
    final knot = letter.foot - Offset(0, _topOf(letter.text) * fontSize);
    final long = knot.dy - hook.dy;
    Offset hanging(double distance) => content.bentPoint(
      hook + Offset(-math.sin(angle), math.cos(angle)) * distance,
    );
    final from = hanging(0);
    final to = hanging(long);
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..strokeWidth = fontSize * 0.043
          // Fades in from nowhere, so it does not look cut off.
          ..shader = Gradient.linear(
            from,
            to,
            [effect.color.withValues(alpha: 0), effect.color],
            [0, 0.4],
          ),
      )
      ..drawCircle(to, fontSize * 0.06, Paint()..color = effect.color);
  }

  static double _topOf(String letter) {
    for (final MapEntry(key: letters, value: top) in _tops.entries) {
      if (letters.contains(letter)) return top;
    }
    return _capital;
  }
}
