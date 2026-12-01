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

/// Returns an unmodifiable deep copy of a decoded JSON object.
///
/// Every nested map, list and set is copied too, whatever its type arguments,
/// so neither the caller nor a reader can change the copy.
Map<String, Object?> freezeJsonObject(Map<String, Object?> json) =>
    Map.unmodifiable({
      for (final MapEntry(:key, :value) in json.entries)
        key: _freezeJson(value),
    });

Object? _freezeJson(Object? value) => switch (value) {
  final Map<String, Object?> map => freezeJsonObject(map),
  final Map<Object?, Object?> map => Map<Object?, Object?>.unmodifiable({
    for (final MapEntry(:key, :value) in map.entries) key: _freezeJson(value),
  }),
  final List<Object?> list => List<Object?>.unmodifiable(list.map(_freezeJson)),
  final Set<Object?> set => Set<Object?>.unmodifiable(set.map(_freezeJson)),
  _ => value,
};
