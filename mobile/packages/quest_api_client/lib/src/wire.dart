/// Parses an ISO-8601 timestamp into UTC, or returns `null`.
DateTime? parseUtc(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;
