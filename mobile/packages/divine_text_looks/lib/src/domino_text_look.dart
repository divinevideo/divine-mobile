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

/// The letters knock each other over like dominoes and then stand up again.
class DominoTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const DominoTextLook();

  static const int _firstFrame = 8;

  /// The frames a letter takes to fall over, and to stand up.
  static const int _fallFrames = 8;
  static const int _riseFrames = 9;

  /// The frames between the fall of the first letter and the last.
  static const int _spreadFrames = 20;

  /// The frame the last letter starts to stand up at, and how many frames
  /// later the first one does.
  static const int _riseFrame = 38;
  static const int _riseSpread = 10;

  @override
  String get id => 'divine.domino';

  @override
  int get frameRate => 24;

  @override
  int get frameCount => 60;

  /// The first letters fallen, the others about to.
  @override
  int get stillFrame => _firstFrame + 7;

  /// How far a letter falls over, in radians.
  static double tilt(TextLayerEffect effect) =>
      0.4 + 0.55 * lookStrength(effect);

  /// How far the letter at [index] of [count] has fallen at [frame], from
  /// `0` to `1`.
  double fallenAt(int frame, int index, int count) {
    final step = frame % frameCount;
    final gaps = math.max(1, count - 1);
    final falls = _firstFrame + index * math.min(3, _spreadFrames / gaps);
    final rises =
        _riseFrame + (count - 1 - index) * math.min(1.5, _riseSpread / gaps);
    final fallen = ((step - falls) / _fallFrames).clamp(0.0, 1.0);
    final risen = ((step - rises) / _riseFrames).clamp(0.0, 1.0);
    // Falls faster and faster, stands up gently.
    return fallen * fallen * (0.5 + 0.5 * math.cos(math.pi * risen));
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
          Offset(lean, lean * 0.7),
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
    final letters = content.letters;
    final side = _fallsLeft(letters) ? -1 : 1;
    content
      ..paintBackground(canvas)
      ..paintLetters(
        canvas,
        place: (canvas, letter) {
          final room = letter.rect;
          // A word drawn whole, as in Arabic, falls less, so its ends stay
          // within reach.
          final share = math.min<double>(
            1,
            fontSize / math.max<double>(1, room.width),
          );
          canvas.turn(
            Offset(
              room.center.dx + side * room.width * 0.4,
              letter.baseline,
            ),
            side *
                tilt(effect) *
                share *
                fallenAt(frame, letter.index, letters.length),
          );
        },
      );
  }

  /// Whether the text runs to the left, as Arabic does, so its letters fall
  /// that way.
  static bool _fallsLeft(List<TextLayerEffectLetter> letters) {
    for (var i = 1; i < letters.length; i++) {
      if (letters[i].baseline != letters[i - 1].baseline) continue;
      return letters[i].rect.left < letters[i - 1].rect.left;
    }
    return false;
  }
}
