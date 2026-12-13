// ABOUTME: Shared parsing for video engagement counters from API/Nostr data.
// ABOUTME: Keeps absent or sentinel count values from surfacing in the UI.

const _invalidEngagementCountStrings = {
  // Common max-int sentinels/underflow values that mean "no count" in
  // upstream analytics stores, not real human engagement.
  '2147483647',
  '4294967295',
  '9223372036854775807',
  '18446744073709551615',
};

/// Parses an engagement counter and returns a display-safe non-negative value.
///
/// Engagement counts are user-visible numbers. Negative values and known
/// max-int sentinel values are treated as absent and normalized to zero.
int parseEngagementCount(dynamic value) {
  final parsed = tryParseEngagementCount(value);
  if (parsed == null) return 0;
  return parsed;
}

/// Parses an engagement counter and preserves missing/unparseable values.
///
/// This is used by fallback search paths that need to keep looking when a
/// matching field is present but does not contain a usable count.
int? tryParseEngagementCount(dynamic value) {
  final parsed = _parseCount(value);
  if (parsed == null || parsed < 0) return null;
  return parsed;
}

// Matches JavaScript Number.MAX_SAFE_INTEGER (2^53 - 1) so archival loop counts
// stay exact and never mask 64-bit sentinels on Flutter Web.
const _maxSafeArchivalLoopCount = 9007199254740991;
final _validArchivalLoopString = RegExp(r'^(?:\d+|\d{1,3}(?:,\d{3})+)$');
final _leadingZeros = RegExp(r'^0+(?=\d)');

/// Parses an archived Vine loop count, returning null for anything that is
/// not one.
///
/// Accepts a non-negative int, a whole-number double, or a string of digits
/// written plain or in 3-digit comma groups, ignoring surrounding whitespace
/// and leading zeros. Returns null for negative or fractional numbers,
/// decimal strings such as `'42.0'`, values above 2^53 - 1, and the known
/// max-int missing-count sentinels.
int? tryParseArchivalLoopCount(dynamic value) {
  if (value is int) {
    if (value < 0 || value > _maxSafeArchivalLoopCount) return null;
    return _invalidEngagementCountStrings.contains(value.toString())
        ? null
        : value;
  }
  if (value is double) {
    if (!value.isFinite ||
        value < 0 ||
        value > _maxSafeArchivalLoopCount ||
        value.truncateToDouble() != value) {
      return null;
    }
    final asInt = value.toInt();
    return _invalidEngagementCountStrings.contains(asInt.toString())
        ? null
        : asInt;
  }
  if (value is String) {
    final trimmed = value.trim();
    if (!_validArchivalLoopString.hasMatch(trimmed)) return null;
    final canonical = trimmed
        .replaceAll(',', '')
        .replaceFirst(_leadingZeros, '');
    if (canonical.length > 16 ||
        _invalidEngagementCountStrings.contains(canonical)) {
      return null;
    }
    final parsed = int.tryParse(canonical);
    if (parsed == null || parsed > _maxSafeArchivalLoopCount) return null;
    return parsed;
  }
  return null;
}

int? _parseCount(dynamic value) {
  if (value is int) {
    return _invalidEngagementCountStrings.contains(value.toString())
        ? null
        : value;
  }
  if (value is double) {
    if (!value.isFinite) return null;
    final parsed = value.toInt();
    return _invalidEngagementCountStrings.contains(parsed.toString())
        ? null
        : parsed;
  }
  if (value is String) {
    final normalized = value.replaceAll(',', '').trim();
    if (normalized.isEmpty) return null;
    if (_invalidEngagementCountStrings.contains(normalized)) return null;
    final asInt = int.tryParse(normalized);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(normalized);
    if (asDouble == null || !asDouble.isFinite) return null;
    return asDouble.toInt();
  }
  return null;
}
