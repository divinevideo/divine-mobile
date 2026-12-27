// ABOUTME: Maps UTF-16 selection offsets to whole characters before a composer edit.
// ABOUTME: Keeps emoji picks, deletes and formatting from splitting a grapheme.

import 'package:characters/characters.dart';
import 'package:flutter/services.dart';

/// A partial selection covers the entire character it touches. A caret inside
/// a character stays a caret, immediately after that character, so insertion
/// preserves it and backspace removes it as a unit.
///
/// A `\r\n` is the exception: a tap at the end of a line can land inside it. A
/// caret there goes in front of it, and so does the end of a selection, unless
/// that would leave nothing selected.
TextRange composerEditRange(TextEditingValue value) {
  final selection = value.selection;
  final text = value.text;
  if (!selection.isValid || selection.end > text.length) {
    return TextRange.collapsed(text.length);
  }

  // Counted from the start: inside a flag that an Indic letter follows,
  // CharacterRange.at runs on into that letter (dart-lang/core#1074).
  var start = 0;
  var end = 0;
  for (final character in text.characters) {
    if (end >= selection.end) break;
    if (end <= selection.start) start = end;
    end += character.length;
  }
  if (end > selection.end &&
      text.startsWith('\r\n', end - 2) &&
      (selection.isCollapsed || start < end - 2)) {
    end -= 2;
  }
  return TextRange(start: selection.isCollapsed ? end : start, end: end);
}
