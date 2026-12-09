// ABOUTME: Tests for levenshteinDistance against a plain edit-distance matrix,
// ABOUTME: and for how many typos maxTypoDistanceFor forgives a typed word.

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/levenshtein.dart';

/// The edit distance by the textbook matrix, one cell at a time.
int _referenceDistance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final current = [i, ...List<int>.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final substitution =
          previous[j - 1] +
          (a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1);
      current[j] = min(substitution, min(previous[j], current[j - 1]) + 1);
    }
    previous = current;
  }
  return previous[b.length];
}

void main() {
  group('levenshteinDistance', () {
    test('is 0 for the same string', () {
      expect(levenshteinDistance('dart', 'dart'), equals(0));
      expect(levenshteinDistance('', ''), equals(0));
    });

    test('counts a single insertion, deletion or substitution as 1', () {
      expect(levenshteinDistance('dart', 'darts'), equals(1));
      expect(levenshteinDistance('darts', 'dart'), equals(1));
      expect(levenshteinDistance('dart', 'cart'), equals(1));
    });

    test('counts a swap of two letters as 2', () {
      expect(levenshteinDistance('dart', 'drat'), equals(2));
    });

    test('is the length of the other string against an empty one', () {
      expect(levenshteinDistance('', 'abc'), equals(3));
      expect(levenshteinDistance('abc', ''), equals(3));
    });

    test('counts only what differs around a shared start and end', () {
      expect(levenshteinDistance('dart', 'dartlang'), equals(4));
      expect(levenshteinDistance('testing', 'test'), equals(3));
      expect(levenshteinDistance('kaleidoskope', 'kaleidoscope'), equals(1));
    });

    test('counts every letter of strings with nothing in common', () {
      expect(levenshteinDistance('a', 'b'), equals(1));
      expect(levenshteinDistance('ab', 'cd'), equals(2));
      expect(levenshteinDistance('abc', 'xyz'), equals(3));
    });

    test('is symmetric', () {
      expect(
        levenshteinDistance('glich', 'glitch'),
        equals(levenshteinDistance('glitch', 'glich')),
      );
    });

    test('matches the textbook matrix for random strings of every length, '
        'past the four columns it fills at a time', () {
      final random = Random(7);
      String randomString() => String.fromCharCodes([
        for (var i = 0, n = random.nextInt(14); i < n; i++)
          // A small alphabet, so the strings share letters to skip and align.
          0x61 + random.nextInt(4),
      ]);
      for (var run = 0; run < 2000; run++) {
        final a = randomString();
        final b = randomString();
        expect(
          levenshteinDistance(a, b),
          equals(_referenceDistance(a, b)),
          reason: '"$a" → "$b"',
        );
      }
    });
  });

  group('maxTypoDistanceFor', () {
    test('forgives no typo in a word shorter than four characters', () {
      expect(maxTypoDistanceFor(0), equals(0));
      expect(maxTypoDistanceFor(3), equals(0));
    });

    test('forgives a typo for every three characters from four on', () {
      expect(maxTypoDistanceFor(4), equals(1));
      expect(maxTypoDistanceFor(5), equals(1));
      expect(maxTypoDistanceFor(6), equals(2));
      expect(maxTypoDistanceFor(8), equals(2));
    });

    test('forgives no more than levenshteinMaxDistance', () {
      expect(maxTypoDistanceFor(9), equals(levenshteinMaxDistance));
      expect(maxTypoDistanceFor(40), equals(levenshteinMaxDistance));
    });
  });
}
