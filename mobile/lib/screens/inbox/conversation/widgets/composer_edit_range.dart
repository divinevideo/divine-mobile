// ABOUTME: Maps UTF-16 selection offsets to whole characters before a composer edit.
// ABOUTME: Keeps emoji picks, deletes and formatting from splitting a grapheme.

import 'package:characters/characters.dart';
import 'package:flutter/services.dart';

/// A partial selection covers the entire character it touches. A caret inside
/// a character stays a caret, immediately after that character, so insertion
/// preserves it and backspace removes it as a unit.
TextRange composerEditRange(TextEditingValue value) {
  final selection = value.selection;
  final text = value.text;
  if (!selection.isValid || selection.end > text.length) {
    return TextRange.collapsed(text.length);
  }

  final range = CharacterRange.at(text, selection.start, selection.end);
  final end = text.length - range.stringAfterLength;
  return TextRange(
    start: selection.isCollapsed ? end : range.stringBeforeLength,
    end: end,
  );
}
