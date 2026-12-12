import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';

void main() {
  setUpAll(initializeDateFormatting);

  group(DateStampLayout, () {
    group('forLocale', () {
      test("picks the order and separator each of the app's languages writes "
          'a date in', () {
        const expected = {
          'am': DateStampLayout.dayMonthYearSlashes,
          'ar': DateStampLayout.dayMonthYearSlashes,
          'bg': DateStampLayout.dayMonthYearDots,
          'de': DateStampLayout.dayMonthYearDots,
          'en': DateStampLayout.monthDayYearSlashes,
          'es': DateStampLayout.dayMonthYearSlashes,
          'fil': DateStampLayout.monthDayYearSlashes,
          'fr': DateStampLayout.dayMonthYearSlashes,
          'id': DateStampLayout.dayMonthYearSlashes,
          'it': DateStampLayout.dayMonthYearSlashes,
          'ja': DateStampLayout.yearMonthDaySlashes,
          'ko': DateStampLayout.yearMonthDayDots,
          'ms': DateStampLayout.dayMonthYearSlashes,
          'nl': DateStampLayout.dayMonthYearDashes,
          'pl': DateStampLayout.dayMonthYearDots,
          'pt': DateStampLayout.dayMonthYearSlashes,
          'ro': DateStampLayout.dayMonthYearDots,
          'sv': DateStampLayout.yearMonthDayDashes,
          'te': DateStampLayout.dayMonthYearSlashes,
          'tr': DateStampLayout.dayMonthYearDots,
          'ur': DateStampLayout.dayMonthYearSlashes,
          'vi': DateStampLayout.dayMonthYearSlashes,
          'zh': DateStampLayout.yearMonthDaySlashes,
        };
        for (final MapEntry(key: locale, value: layout) in expected.entries) {
          expect(DateStampLayout.forLocale(locale), layout, reason: locale);
        }
      });

      test("follows the region's conventions where the date data knows "
          'them', () {
        expect(
          DateStampLayout.forLocale('en_GB'),
          DateStampLayout.dayMonthYearSlashes,
        );
        expect(
          DateStampLayout.forLocale('fr_CA'),
          DateStampLayout.yearMonthDayDashes,
        );
      });

      test('falls back to the language, then to US English', () {
        expect(
          DateStampLayout.forLocale('de_XX'),
          DateStampLayout.dayMonthYearDots,
        );
        expect(
          DateStampLayout.forLocale('xx'),
          DateStampLayout.monthDayYearSlashes,
        );
      });
    });

    group('text', () {
      test('writes day and month in two digits and the year in four', () {
        expect(DateStampLayout.dayMonthYearDots.text(20260305), '05.03.2026');
        expect(
          DateStampLayout.monthDayYearSlashes.text(20260305),
          '03/05/2026',
        );
        expect(
          DateStampLayout.yearMonthDayDashes.text(20260305),
          '2026-03-05',
        );
      });

      test('writes nothing for a number that is not a day', () {
        expect(DateStampLayout.dayMonthYearDots.text(0), isNull);
        expect(DateStampLayout.dayMonthYearDots.text(20260230), isNull);
      });
    });

    test('writes every layout in glyphs of the atlas, ten to a stamp', () {
      for (final layout in DateStampLayout.values) {
        final glyphs = layout.glyphs(19981224);
        expect(glyphs, hasLength(10), reason: layout.name);
        expect(
          glyphs.map((glyph) => dateStampGlyphCharacters[glyph]).join(),
          layout.text(19981224),
          reason: layout.name,
        );
        expect(glyphs.length, lessThanOrEqualTo(dateStampSlots));
      }
    });

    test('keeps the stored order of its layouts', () {
      // Effects store a layout by its index.
      expect(DateStampLayout.values.map((layout) => layout.text(20261202)), [
        '02.12.2026',
        '02/12/2026',
        '02-12-2026',
        '12/02/2026',
        '2026/12/02',
        '2026.12.02',
        '2026-12-02',
      ]);
    });
  });

  group('dateStampGlyphCharacters', () {
    test('keeps the glyphs the camcorder draws where they were, and adds the '
        "security cam's after them", () {
      expect(dateStampGlyphCharacters, startsWith('0123456789./-REC'));
      expect(dateStampGlyphCharacters.substring(16), 'AM:');
      expect(dateStampGlyphCount, 19);
    });
  });

  group('dateStampDayOf', () {
    test('stores a date as yyyymmdd, and reads it back at midnight', () {
      final day = dateStampDayOf(DateTime(1998, 12, 24, 18, 30));

      expect(day, 19981224);
      expect(dateStampDateOf(day), DateTime(1998, 12, 24));
    });

    test('reads nothing outside the days a stamp can show', () {
      expect(dateStampDateOf(minDateStampDay), DateTime(1900));
      expect(dateStampDateOf(maxDateStampDay), DateTime(2099, 12, 31));
      expect(dateStampDateOf(minDateStampDay - 1), isNull);
      expect(dateStampDateOf(21000101), isNull);
    });
  });

  group('dateStampSecondOf', () {
    test('stores a time of day as whole seconds since midnight', () {
      expect(dateStampSecondOf(DateTime(2026, 3, 5)), 0);
      expect(dateStampSecondOf(DateTime(2026, 3, 5, 14, 23, 5, 900)), 51785);
      expect(dateStampSecondOf(DateTime(2026, 3, 5, 23, 59, 59)), 86399);
    });
  });

  group('dateStampTimeGlyphs', () {
    test('writes the time of day as hh:mm:ss in glyphs of the atlas', () {
      final glyphs = dateStampTimeGlyphs(51785);

      expect(
        glyphs.map((glyph) => dateStampGlyphCharacters[glyph]).join(),
        '14:23:05',
      );
    });

    test('carries a time past the end of the day on into the next', () {
      expect(dateStampTimeGlyphs(86400 + 61), dateStampTimeGlyphs(61));
      expect(
        dateStampTimeGlyphs(61).map((g) => dateStampGlyphCharacters[g]).join(),
        '00:01:01',
      );
    });
  });
}
