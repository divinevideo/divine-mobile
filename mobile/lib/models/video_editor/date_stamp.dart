// ABOUTME: The date stamps of the camcorder and security cam effects: the day
// ABOUTME: and time they show, how they write them, and the atlas glyphs.

import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// The glyph atlas the camcorder effect draws its date stamp and its REC
/// from, and the security cam its CAM 01 and its running timestamp:
/// [dateStampGlyphCount] cells of 12x16 texels side by side, each a 5x7 dot
/// character two texels to a dot, with a one-texel border around it. Red
/// holds the character and green the character grown by a texel, half a dot,
/// for its dark outline.
/// `tools/generate_date_stamp_glyphs.dart` writes it. The native
/// `CamcorderVideoEffect` and `CctvVideoEffect` read the same asset, and the
/// picker tiles bind it to `shaders/camcorder.frag` and `shaders/cctv.frag`.
const dateStampGlyphsAsset = 'assets/effects/date_stamp_glyphs.png';

/// The characters of [dateStampGlyphsAsset], in atlas order: a character's
/// index in this string is its glyph's. New ones only ever go at the end, so
/// the glyphs a renderer already draws keep their index.
const dateStampGlyphCharacters = '0123456789./-RECAM:';

/// How many glyphs [dateStampGlyphsAsset] holds.
const int dateStampGlyphCount = dateStampGlyphCharacters.length;

/// How many glyphs of a date stamp the renderers can draw: three vectors of
/// four. A stamp takes ten.
const int dateStampSlots = 12;

/// How a date stamp writes its day: the order of day, month and year, and
/// what parts them. Day and month always take two digits and the year four,
/// as a camcorder's stamp did, so every stamp is ten characters wide.
///
/// The index is what an effect stores (see `EffectDateFormatSetting`), so a
/// layout is only ever added at the end.
enum DateStampLayout {
  /// 02.12.2026, as most of Europe writes it.
  dayMonthYearDots(DateStampOrder.dayMonthYear, '.'),

  /// 02/12/2026, as the UK, France, Spain and much of the world write it.
  dayMonthYearSlashes(DateStampOrder.dayMonthYear, '/'),

  /// 02-12-2026, as the Netherlands writes it.
  dayMonthYearDashes(DateStampOrder.dayMonthYear, '-'),

  /// 12/02/2026, as the US writes it.
  monthDayYearSlashes(DateStampOrder.monthDayYear, '/'),

  /// 2026/12/02, as Japan and China write it.
  yearMonthDaySlashes(DateStampOrder.yearMonthDay, '/'),

  /// 2026.12.02, as Korea and Hungary write it.
  yearMonthDayDots(DateStampOrder.yearMonthDay, '.'),

  /// 2026-12-02, as Sweden and Canada write it, and ISO 8601.
  yearMonthDayDashes(DateStampOrder.yearMonthDay, '-');

  const DateStampLayout(this.order, this._separator);

  /// The order of day, month and year.
  final DateStampOrder order;

  final String _separator;

  /// The layout [localeName] writes a short numeric date in, such as `de` or
  /// `en_US`: the one with its order of day, month and year and its
  /// separator. A locale the date data does not know falls back to its
  /// language, then to US English; an order with a separator no layout has
  /// takes that order's first layout.
  static DateStampLayout forLocale(String localeName) {
    final language = localeName.split(RegExp('[_-]')).first;
    final locale = [
      localeName,
      language,
    ].firstWhere(DateFormat.localeExists, orElse: () => 'en_US');
    final String pattern;
    try {
      pattern = DateFormat.yMd(locale).pattern ?? '';
    } on Exception {
      // The date data was not loaded; the stamp still needs a layout.
      return DateStampLayout.monthDayYearSlashes;
    }
    // Quoted text, such as Bulgarian's 'г', is a word, not a field.
    final fields = pattern.replaceAll(RegExp("'[^']*'"), '');
    int at(String field) {
      final index = fields.indexOf(field);
      return index < 0 ? fields.length : index;
    }

    final day = at('d');
    final month = at('M');
    final year = at('y');
    final order = year < month && year < day
        ? DateStampOrder.yearMonthDay
        : month < day
        ? DateStampOrder.monthDayYear
        : DateStampOrder.dayMonthYear;
    final separator = RegExp('[./-]').firstMatch(fields)?.group(0);
    final layouts = values.where((layout) => layout.order == order);
    return layouts.firstWhere(
      (layout) => layout._separator == separator,
      orElse: () => layouts.first,
    );
  }

  /// The stamp of [day], a day as [dateStampDayOf] gives it, written this
  /// way, or `null` for a [day] that is not one.
  String? text(int day) {
    final date = dateStampDateOf(day);
    if (date == null) return null;
    String two(int value) => value.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');
    final parts = switch (order) {
      DateStampOrder.dayMonthYear => [two(date.day), two(date.month), year],
      DateStampOrder.monthDayYear => [two(date.month), two(date.day), year],
      DateStampOrder.yearMonthDay => [year, two(date.month), two(date.day)],
    };
    return parts.join(_separator);
  }

  /// The atlas glyphs of [day]'s stamp written this way, in order, or none
  /// for a [day] that is not one.
  List<int> glyphs(int day) => [
    for (final character in (text(day) ?? '').split(''))
      dateStampGlyphCharacters.indexOf(character),
  ];
}

/// The order a date stamp writes day, month and year in.
enum DateStampOrder { dayMonthYear, monthDayYear, yearMonthDay }

/// The earliest and the latest day a date stamp can show, as
/// [dateStampDayOf] gives them.
const int minDateStampDay = 19000101;
const int maxDateStampDay = 20991231;

/// [date]'s day as a date stamp stores it: `yyyymmdd`, such as 20261202 for
/// 2 December 2026. Kept without a time zone, so it reads the same anywhere.
int dateStampDayOf(DateTime date) =>
    date.year * 10000 + date.month * 100 + date.day;

/// The day [day] stores (see [dateStampDayOf]), at midnight, or `null` for a
/// number that is not a day between [minDateStampDay] and [maxDateStampDay].
DateTime? dateStampDateOf(int day) {
  if (day < minDateStampDay || day > maxDateStampDay) return null;
  final date = DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100);
  return dateStampDayOf(date) == day ? date : null;
}

/// How many seconds a day has, the range of a time of day a date stamp shows
/// (see [dateStampSecondOf]).
const int dateStampSecondsPerDay = 24 * 60 * 60;

/// [date]'s time of day as a date stamp stores it: whole seconds since
/// midnight, from 0 to [dateStampSecondsPerDay] - 1.
int dateStampSecondOf(DateTime date) =>
    date.hour * 3600 + date.minute * 60 + date.second;

/// The atlas glyphs of the time of day [second] seconds after midnight,
/// written `hh:mm:ss` on a 24-hour clock; a [second] past the end of the day
/// carries on into the next.
List<int> dateStampTimeGlyphs(int second) {
  final time = second % dateStampSecondsPerDay;
  String two(int value) => value.toString().padLeft(2, '0');
  final text = '${two(time ~/ 3600)}:${two(time ~/ 60 % 60)}:${two(time % 60)}';
  return [
    for (final character in text.split(''))
      dateStampGlyphCharacters.indexOf(character),
  ];
}

/// What a new camcorder's or security cam's date stamp starts with: the
/// [day] the video's first clip was recorded on, written in the [layout] of
/// the creator's locale, and the time of day it was recorded at,
/// [secondOfDay], when the editor knows it.
class DateStampDefaults extends Equatable {
  const DateStampDefaults({
    required this.day,
    required this.layout,
    this.secondOfDay,
  });

  /// The day, as [dateStampDayOf] gives it.
  final int day;

  final DateStampLayout layout;

  /// The time of day, as [dateStampSecondOf] gives it, or `null` when the
  /// editor does not know it.
  final int? secondOfDay;

  @override
  List<Object?> get props => [day, layout, secondOfDay];
}
