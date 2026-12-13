import 'dart:convert';

/// Decodes JSON that will be retained in an ecash model.
Object? decodeCashuJson(String source) {
  final Object? decoded = jsonDecode(source);
  validateCashuJsonDepth(decoded);
  return decoded;
}

/// Bounds nesting before recursive consumers hash or serialize the data.
void validateCashuJsonDepth(Object? value, [int depth = 0]) {
  if (depth > 32) {
    throw const FormatException('Cashu JSON nesting exceeds depth limit');
  }
  if (value is Map<String, dynamic>) {
    for (final child in value.values) {
      validateCashuJsonDepth(child, depth + 1);
    }
  } else if (value is List<dynamic>) {
    for (final child in value) {
      validateCashuJsonDepth(child, depth + 1);
    }
  }
}
