/// Parses an ISO-8601 timestamp into UTC, or returns `null`.
///
/// The timestamp must carry `Z` or a `±hh:mm` offset. Without one, Dart reads
/// it in the device's local zone, so the same value would mean a different
/// instant on every device.
DateTime? parseUtc(Object? value) {
  if (value is! String || !_hasOffset.hasMatch(value)) return null;
  final parsed = DateTime.tryParse(value);
  // The suffix can also match the month and day of a compact date.
  return parsed != null && parsed.isUtc ? parsed : null;
}

final _hasOffset = RegExp(
  r'(?:Z|[+-](?:[01]\d|2[0-3]):?[0-5]\d)$',
  caseSensitive: false,
);
