/// Parses an ISO-8601 timestamp into UTC, or returns `null`.
///
/// The timestamp must carry `Z` or a `±hh:mm` offset. Without one, Dart reads
/// it in the device's local zone, so the same value would mean a different
/// instant on every device.
DateTime? parseUtc(Object? value) {
  if (value is! String || !_hasOffset.hasMatch(value)) return null;
  return DateTime.tryParse(value)?.toUtc();
}

final _hasOffset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false);
