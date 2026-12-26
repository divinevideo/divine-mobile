// ABOUTME: Folds text typed into a local search and the names it is matched
// ABOUTME: against to one form: lower case, no accents, single spaces.

import 'package:unorm_dart/unorm_dart.dart' as unicode;

// Letters with no decomposition, folded so they match like accented ones.
const _undecomposable = {'đ': 'd', 'ł': 'l', 'ø': 'o', 'ß': 'ss', 'ı': 'i'};

/// [value] lower-cased, its Latin and Cyrillic letters without their accents,
/// and its runs of whitespace collapsed to single spaces, trimmed.
///
/// Decomposes, then drops U+0300-U+036F: Latin and Cyrillic letters lose
/// their accents and breves, while Indic, Arabic, Hebrew and kana marks are
/// kept.
String normalizeSearchText(String value) => unicode
    .nfd(
      _undecomposable.entries.fold(
        value.toLowerCase(),
        (text, letter) => text.replaceAll(letter.key, letter.value),
      ),
    )
    .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
