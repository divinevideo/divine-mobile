/// Parses an ISO-8601 timestamp into UTC, or returns `null`.
///
/// The timestamp must carry `Z` or a `±hh:mm` offset. Without one, Dart reads
/// it in the device's local zone, so the same value would mean a different
/// instant on every device.
DateTime? parseUtc(Object? value) {
  if (value is! String) return null;
  final match = _timestamp.firstMatch(value);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  // Validate the local date before applying the offset. The Gregorian leap
  // year pattern repeats every 400 years, within DateTime's supported range.
  if (day > DateTime.utc(year % 400, month + 1, 0).day) return null;
  return DateTime.tryParse(value);
}

final _timestamp = RegExp(
  r'^([+-]?\d{4,6})-?(0[1-9]|1[0-2])-?(0[1-9]|[12]\d|3[01])'
  r'[ T](?:[01]\d|2[0-3])(?::?[0-5]\d(?::?[0-5]\d(?:[.,]\d+)?)?)?'
  r' ?(?:[zZ]|[+-](?:[01]\d|2[0-3]):?[0-5]\d)$',
);

/// Returns an unmodifiable deep copy of a JSON object.
///
/// Nested maps and lists are copied too, so neither the caller nor a reader
/// can change the copy.
///
/// Throws an [ArgumentError] when [json] holds anything that is not JSON: a
/// map key that is not a string, or a value other than a map, list, string,
/// finite number, bool or null.
Map<String, Object?> freezeJsonObject(Map<String, Object?> json) =>
    tryFreezeJsonObject(json) ??
    (throw ArgumentError.value(json, 'json', 'is not a JSON object'));

/// Like [freezeJsonObject], but returns `null` instead of throwing.
Map<String, Object?>? tryFreezeJsonObject(Map<Object?, Object?> json) {
  final keys = <String>[];
  for (final key in json.keys) {
    if (key is! String) return null;
    keys.add(key);
  }
  // Equatable folds map keys with equal hashes in insertion order, so a fixed
  // order keeps equal maps hashing equally.
  keys.sort();
  final copy = <String, Object?>{};
  for (final key in keys) {
    final (ok, frozen) = _freezeJson(json[key]);
    if (!ok) return null;
    copy[key] = frozen;
  }
  return Map.unmodifiable(copy);
}

(bool, Object?) _freezeJson(Object? value) {
  switch (value) {
    case null || String() || bool():
      return (true, value);
    case final num number when number.isFinite:
      return (true, value);
    case final Map<Object?, Object?> map:
      final frozen = tryFreezeJsonObject(map);
      return (frozen != null, frozen);
    case final List<Object?> list:
      final copy = <Object?>[];
      for (final item in list) {
        final (ok, frozen) = _freezeJson(item);
        if (!ok) return (false, null);
        copy.add(frozen);
      }
      return (true, List<Object?>.unmodifiable(copy));
    default:
      return (false, null);
  }
}
