import 'package:models/src/engagement_count_parser.dart';
import 'package:test/test.dart';

void main() {
  group('tryParseEngagementCount', () {
    test('returns null for unusable values', () {
      expect(tryParseEngagementCount(null), isNull);
      expect(tryParseEngagementCount(''), isNull);
      expect(tryParseEngagementCount('   '), isNull);
      expect(tryParseEngagementCount(-1), isNull);
      expect(tryParseEngagementCount('2147483647'), isNull);
      expect(tryParseEngagementCount('9223372036854775807'), isNull);
      expect(tryParseEngagementCount('18446744073709551615'), isNull);
    });

    test('returns parsed non-negative counts', () {
      expect(tryParseEngagementCount(0), equals(0));
      expect(tryParseEngagementCount('0'), equals(0));
      expect(tryParseEngagementCount('1,000'), equals(1000));
      expect(tryParseEngagementCount('42.9'), equals(42));
      expect(tryParseEngagementCount(7.8), equals(7));
    });
  });

  group('tryParseArchivalLoopCount', () {
    test('returns whole non-negative ints and doubles', () {
      expect(tryParseArchivalLoopCount(0), equals(0));
      expect(tryParseArchivalLoopCount(123000000), equals(123000000));
      expect(tryParseArchivalLoopCount(42.0), equals(42));
    });

    test('parses plain and three-digit comma-grouped digit strings', () {
      expect(tryParseArchivalLoopCount('80000000'), equals(80000000));
      expect(tryParseArchivalLoopCount('123,000,000'), equals(123000000));
      expect(tryParseArchivalLoopCount(' 1,000 '), equals(1000));
      expect(tryParseArchivalLoopCount('007'), equals(7));
    });

    test('rejects negative and fractional numbers', () {
      expect(tryParseArchivalLoopCount(-5), isNull);
      expect(tryParseArchivalLoopCount(-5.0), isNull);
      expect(tryParseArchivalLoopCount(-0.5), isNull);
      expect(tryParseArchivalLoopCount(12.9), isNull);
      expect(tryParseArchivalLoopCount('42.0'), isNull);
    });

    test('rejects max-int missing-count sentinels in every form', () {
      expect(tryParseArchivalLoopCount(4294967295), isNull);
      expect(tryParseArchivalLoopCount(4294967295.0), isNull);
      expect(tryParseArchivalLoopCount('2147483647'), isNull);
      expect(tryParseArchivalLoopCount('04,294,967,295'), isNull);
    });

    test('accepts 2^53 - 1 and rejects anything larger', () {
      expect(
        tryParseArchivalLoopCount('9,007,199,254,740,991'),
        equals(9007199254740991),
      );
      expect(tryParseArchivalLoopCount(9007199254740992), isNull);
      expect(tryParseArchivalLoopCount(9007199254740992.0), isNull);
      expect(tryParseArchivalLoopCount('9,007,199,254,740,992'), isNull);
    });

    test('rejects malformed comma grouping', () {
      expect(tryParseArchivalLoopCount('1,0000'), isNull);
      expect(tryParseArchivalLoopCount('12,34'), isNull);
      expect(tryParseArchivalLoopCount(',123'), isNull);
      expect(tryParseArchivalLoopCount('123,'), isNull);
      expect(tryParseArchivalLoopCount('1,,0,000'), isNull);
    });

    test('rejects empty, signed and non-numeric values', () {
      expect(tryParseArchivalLoopCount(null), isNull);
      expect(tryParseArchivalLoopCount(''), isNull);
      expect(tryParseArchivalLoopCount('+123'), isNull);
      expect(tryParseArchivalLoopCount('loops'), isNull);
      expect(tryParseArchivalLoopCount(true), isNull);
    });
  });

  group('parseEngagementCount', () {
    test('normalizes unusable values to zero', () {
      expect(parseEngagementCount(null), equals(0));
      expect(parseEngagementCount(''), equals(0));
      expect(parseEngagementCount(-1), equals(0));
      expect(parseEngagementCount('4294967295'), equals(0));
    });

    test('preserves parsed non-negative counts', () {
      expect(parseEngagementCount('0'), equals(0));
      expect(parseEngagementCount('1,000'), equals(1000));
      expect(parseEngagementCount('42.9'), equals(42));
    });
  });
}
