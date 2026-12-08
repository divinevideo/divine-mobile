// ABOUTME: Levenshtein edit distance, for local searches that forgive typos:
// ABOUTME: how many single-character edits turn one string into another.

// levenshteinDistance is a Dart port of js-levenshtein
// (https://github.com/gustf/js-levenshtein), used under its MIT License:
//
// Copyright (c) 2017 Gustaf Andersson
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import 'dart:math';

/// The most typos [maxTypoDistanceFor] forgives in a word, however long.
const int levenshteinMaxDistance = 3;

/// How many typos a typed word of [length] characters may hold and still
/// find a name: none in a word shorter than four characters, which is still
/// being typed more often than misspelled and is a near miss of far too many
/// names, then one for every three characters, up to
/// [levenshteinMaxDistance].
int maxTypoDistanceFor(int length) =>
    length < 4 ? 0 : min(levenshteinMaxDistance, length ~/ 3);

/// The number of single-character insertions, deletions and substitutions
/// that turn [a] into [b].
///
/// Compares UTF-16 code units. Skips the start and the end the two share,
/// then fills the edit matrix four columns at a time, as js-levenshtein does.
int levenshteinDistance(String a, String b) {
  if (a == b) return 0;

  final (shorter, longer) = a.length <= b.length ? (a, b) : (b, a);
  var shorterLength = shorter.length;
  var longerLength = longer.length;

  while (shorterLength > 0 &&
      shorter.codeUnitAt(shorterLength - 1) ==
          longer.codeUnitAt(longerLength - 1)) {
    shorterLength--;
    longerLength--;
  }
  var offset = 0;
  while (offset < shorterLength &&
      shorter.codeUnitAt(offset) == longer.codeUnitAt(offset)) {
    offset++;
  }
  shorterLength -= offset;
  longerLength -= offset;

  // What is left of the longer string has to be inserted, or differs from
  // the shorter one at its first and its last character.
  if (shorterLength == 0 || longerLength < 3) return longerLength;

  // Pairs of the matrix's current column and the shorter string's
  // characters, side by side.
  final column = <int>[
    for (var y = 0; y < shorterLength; y++) ...[
      y + 1,
      shorter.codeUnitAt(offset + y),
    ],
  ];
  final columnLength = column.length - 1;
  var x = 0;
  var distance = -1;

  while (x < longerLength - 3) {
    final bx0 = longer.codeUnitAt(offset + x);
    final bx1 = longer.codeUnitAt(offset + x + 1);
    final bx2 = longer.codeUnitAt(offset + x + 2);
    final bx3 = longer.codeUnitAt(offset + x + 3);
    var d0 = x;
    var d1 = x + 1;
    var d2 = x + 2;
    var d3 = x + 3;
    distance = x += 4;
    for (var y = 0; y < columnLength; y += 2) {
      final dy = column[y];
      final ay = column[y + 1];
      d0 = _nextCell(dy, d0, d1, bx0, ay);
      d1 = _nextCell(d0, d1, d2, bx1, ay);
      d2 = _nextCell(d1, d2, d3, bx2, ay);
      distance = _nextCell(d2, d3, distance, bx3, ay);
      column[y] = distance;
      d3 = d2;
      d2 = d1;
      d1 = d0;
      d0 = dy;
    }
  }

  while (x < longerLength) {
    final bx0 = longer.codeUnitAt(offset + x);
    var d0 = x;
    distance = ++x;
    for (var y = 0; y < columnLength; y += 2) {
      final dy = column[y];
      distance = _nextCell(dy, d0, distance, bx0, column[y + 1]);
      column[y] = distance;
      d0 = dy;
    }
  }

  return distance;
}

/// The cell after [d1]: from the cheapest of its neighbours [d0], [d1] and
/// [d2], free when the characters [bx] and [ay] are the same.
int _nextCell(int d0, int d1, int d2, int bx, int ay) {
  if (d0 < d1 || d2 < d1) return d0 > d2 ? d2 + 1 : d0 + 1;
  return bx == ay ? d1 : d1 + 1;
}
