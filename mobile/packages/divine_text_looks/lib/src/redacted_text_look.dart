import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Bars slide over the words, as over the secrets in a file, and off again.
class RedactedTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const RedactedTextLook();

  /// The frame the first bar slides over its word at, and the one it slides
  /// off again at.
  static const int _coverFrame = 14;
  static const int _revealFrame = 40;

  /// The frames a bar takes for either.
  static const int _slideFrames = 7;

  /// The frames between the first bar and the last.
  static const int _spreadFrames = 8;

  /// How far apart letters are, as a share of the font size, that belong to
  /// different words.
  static const double _gap = 0.12;

  @override
  String get id => 'divine.redacted';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// The first word half covered, so the text can still be read.
  @override
  int get stillFrame => _coverFrame + 4;

  /// How much of its word bar [index] of [count] covers at [frame], from
  /// where to where, as shares of the word.
  ({double from, double to}) barAt(int frame, int index, int count) {
    final step =
        frame % frameCount -
        index * math.min(2, _spreadFrames / math.max(1, count - 1));
    double slid(int since) {
      final share = ((step - since) / _slideFrames).clamp(0.0, 1.0);
      return share * share * (3 - 2 * share);
    }

    return (from: slid(_revealFrame), to: slid(_coverFrame));
  }

  /// Which of [count] words are covered, by their place in the text: all of
  /// them at full strength, about half at none, and always one at least.
  static List<int> covered(TextLayerEffect effect, int count) {
    final bars = math.max(
      1,
      (count * (0.45 + 0.55 * lookStrength(effect))).round(),
    );
    final picked = [for (var i = 0; i < count; i++) i]
      ..sort((a, b) => steadyNoise(a, 1).compareTo(steadyNoise(b, 1)));
    return picked.take(bars).toList()..sort();
  }

  /// How far a bar reaches past its word, for text at [fontSize].
  static double overshoot(double fontSize) => fontSize * 0.07;

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(Offset(overshoot(fontSize), 0));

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
    content.paint(canvas);
    final words = _words(content, fontSize);
    final bars = covered(effect, words.length);
    for (final (index, word) in bars.indexed) {
      final bar = barAt(frame, index, bars.length);
      if (bar.to <= bar.from) continue;
      final room = words[word];
      final over = overshoot(fontSize);
      final width = room.width + 2 * over;
      double at(double share) => content.runsLeft
          ? room.right + over - width * share
          : room.left - over + width * share;
      canvas.drawPath(
        content.bend(
          Path()..addRect(
            Rect.fromPoints(
              Offset(at(bar.from), room.top + room.height * 0.06),
              Offset(at(bar.to), room.bottom),
            ),
          ),
        ),
        Paint()..color = effect.color,
      );
    }
  }

  /// The room each word takes, or each line of a text that cannot be taken
  /// apart.
  static List<Rect> _words(TextLayerEffectContent content, double fontSize) {
    if (content.letters.isEmpty) return content.lines;
    final words = <Rect>[];
    double? baseline;
    for (final letter in content.shownLetters) {
      final room = letter.rect;
      final last = words.lastOrNull;
      final belongs =
          last != null &&
          letter.baseline == baseline &&
          last.inflate(fontSize * _gap).overlaps(room);
      if (belongs) {
        words.last = last.expandToInclude(room);
      } else {
        words.add(room);
      }
      baseline = letter.baseline;
    }
    return words;
  }
}
