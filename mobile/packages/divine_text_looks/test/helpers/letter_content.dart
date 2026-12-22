import 'dart:ui';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:pro_image_editor/pro_image_editor.dart'
    show TextLayerEffectContent, TextLayerEffectLetter;

/// A text of letters 10 wide and 40 high that notes what is shown for each of
/// them, for what a picture cannot tell. Empty text stands for one that
/// cannot be taken apart.
class LetterContent extends TextLayerEffectContent {
  /// Creates a text of the lines in [text].
  LetterContent(this.text);

  /// The text, its lines separated by line breaks.
  final String text;

  /// What was shown for each letter drawn, in reading order.
  final List<String?> shown = [];

  /// How often it was drawn without picking letters.
  int drawnWhole = 0;

  @override
  Rect get bounds => lines.reduce((all, line) => all.expandToInclude(line));

  @override
  List<Rect> get lines => [
    for (final (row, line) in text.split('\n').indexed)
      Rect.fromLTWH(
        0,
        row * 40,
        line.isEmpty ? 100 : line.characters.length * 10,
        40,
      ),
  ];

  @override
  List<TextLayerEffectLetter> get letters {
    var index = 0;
    return [
      for (final (row, line) in text.split('\n').indexed)
        for (final (column, character) in line.characters.indexed)
          TextLayerEffectLetter(
            index: index++,
            text: character,
            rect: Rect.fromLTWH(column * 10, row * 40, 10, 40),
            baseline: row * 40 + 30,
          ),
    ];
  }

  @override
  Path bend(Path path) => path;

  @override
  void paintBackground(Canvas canvas) {
    // Nothing behind it.
  }

  @override
  void paintShadows(Canvas canvas) {
    // Casts none.
  }

  @override
  void paintGlyphs(Canvas canvas) => drawnWhole++;

  @override
  void paintFill(Canvas canvas) => drawnWhole++;

  @override
  void paintLetters(
    Canvas canvas, {
    bool Function(TextLayerEffectLetter letter)? where,
    void Function(Canvas canvas, TextLayerEffectLetter letter)? place,
    String? Function(TextLayerEffectLetter letter)? replace,
    Color? fillColor,
  }) {
    if (where == null) drawnWhole++;
    for (final letter in letters) {
      if (where != null && !where(letter)) continue;
      shown.add(replace?.call(letter));
    }
  }
}
