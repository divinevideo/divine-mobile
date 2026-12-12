// ABOUTME: NUT-02 keyset ID derivation (v1 00 and v2 01) and D12 guard.
// ABOUTME: Refuses unsupported keyset versions and maps cashuB short IDs.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';

/// Maximum keyset version byte supported in v1 (Decision D12: `00` and `01`).
const int kMaxSupportedKeysetVersionByte = 1;

/// Validates that [keysetId] is a supported full Cashu keyset ID (`00` v1
/// 16-char hex or `01` v2 66-char hex).
///
/// Throws [UnsupportedKeysetVersionException] for `02` (v3 BLS12-381) or any
/// other unsupported version byte or invalid length.
String assertSupportedKeysetId(String keysetId) {
  final lower = keysetId.toLowerCase();
  if (!isValidHex(lower) || lower.length < 2) {
    throw UnsupportedKeysetVersionException(
      'Invalid keyset ID format: "$keysetId"',
    );
  }
  final versionByte = int.parse(lower.substring(0, 2), radix: 16);
  if (versionByte == 0x00) {
    if (lower.length != 16) {
      throw UnsupportedKeysetVersionException(
        'Keyset ID v1 (00) must be 16 hex chars, got ${lower.length}',
      );
    }
    return lower;
  }
  if (versionByte == 0x01) {
    if (lower.length != 66) {
      throw UnsupportedKeysetVersionException(
        'Keyset ID v2 (01) must be 66 hex chars, got ${lower.length}',
      );
    }
    return lower;
  }
  throw UnsupportedKeysetVersionException(
    'Unsupported Cashu keyset version byte '
    '0x${lower.substring(0, 2)} (v1 supports 00 and 01 only)',
  );
}

/// Returns whether [keysetId] is a valid v1 (`00`) or v2 (`01`) full keyset ID.
bool isSupportedKeysetId(String keysetId) {
  try {
    assertSupportedKeysetId(keysetId);
    return true;
  } on UnsupportedKeysetVersionException {
    return false;
  }
}

/// Derives a NUT-02 v1 (`00...`, 16 lowercase hex chars) keyset ID from
/// [keys] (map of denomination amount to 33-byte compressed pubkey hex).
String deriveKeysetIdV1(Map<int, String> keys) => deriveKeysetIdV1FromAmounts(
  keys.map((amount, key) => MapEntry(BigInt.from(amount), key)),
);

/// Derives a v1 ID without narrowing unsigned wire denominations to [int].
String deriveKeysetIdV1FromAmounts(Map<BigInt, String> keys) {
  if (keys.isEmpty) {
    throw ArgumentError.value(keys, 'keys', 'Keyset keys must not be empty');
  }
  final sortedAmounts = keys.keys.toList()..sort();
  final builder = BytesBuilder(copy: false);
  for (final amount in sortedAmounts) {
    final pkHex = keys[amount]!;
    final pkBytes = hexToBytes(pkHex);
    if (pkBytes.length != 33) {
      throw FormatException(
        'Keyset pubkey for amount $amount must be 33 bytes compressed',
      );
    }
    builder.add(pkBytes);
  }
  final digestHex = sha256Hex(builder.takeBytes());
  return '00${digestHex.substring(0, 14)}';
}

/// Derives a NUT-02 v2 (`01...`, 66 lowercase hex chars) keyset ID from
/// [keys], [unit], optional [inputFeePpk], and optional [finalExpiry].
String deriveKeysetIdV2({
  required Map<int, String> keys,
  required String unit,
  int inputFeePpk = 0,
  int? finalExpiry,
}) => deriveKeysetIdV2FromAmounts(
  keys: keys.map((amount, key) => MapEntry(BigInt.from(amount), key)),
  unit: unit,
  inputFeePpk: inputFeePpk,
  finalExpiry: finalExpiry,
);

/// Derives a v2 ID without narrowing unsigned wire denominations to [int].
String deriveKeysetIdV2FromAmounts({
  required Map<BigInt, String> keys,
  required String unit,
  int inputFeePpk = 0,
  int? finalExpiry,
}) {
  if (keys.isEmpty) {
    throw ArgumentError.value(keys, 'keys', 'Keyset keys must not be empty');
  }
  final sortedAmounts = keys.keys.toList()..sort();
  final pairs = sortedAmounts
      .map((amount) => '$amount:${keys[amount]!.toLowerCase()}')
      .join(',');
  final buffer = StringBuffer('$pairs|unit:${unit.toLowerCase()}');
  if (inputFeePpk > 0) {
    buffer.write('|input_fee_ppk:$inputFeePpk');
  }
  if (finalExpiry != null && finalExpiry != 0) {
    buffer.write('|final_expiry:$finalExpiry');
  }
  final digestHex = sha256Hex(utf8.encode(buffer.toString()));
  return '01$digestHex';
}

/// Returns the 8-byte short keyset ID representation stored in a `cashuB`
/// token for [fullKeysetId].
Uint8List shortKeysetIdBytes(String fullKeysetId) {
  final validated = assertSupportedKeysetId(fullKeysetId);
  return hexToBytes(validated.substring(0, 16));
}

/// Resolves a keyset ID extracted from a `cashuB` token (which stores 8 bytes /
/// 16 hex chars for both v1 and v2 keysets) to a full keyset ID using
/// [knownKeysetIds].
///
/// - For `00` (v1), returns the 16-char ID directly without needing
///   [knownKeysetIds].
/// - For `01` (v2) short IDs (16 chars), requires a unique matching 66-char ID
///   in [knownKeysetIds] and throws [CashuTokenCodecException] if unmapped or
///   ambiguous. Never returns an unexpanded 16-char v2 short ID.
/// - For `02` or other version bytes, throws
///   [UnsupportedKeysetVersionException].
String resolveTokenKeysetId(
  String rawKeysetIdHex, {
  Iterable<String> knownKeysetIds = const <String>[],
}) {
  final lower = rawKeysetIdHex.toLowerCase();
  if (!isValidHex(lower) || lower.length < 2) {
    throw CashuTokenCodecException(
      'Invalid token keyset ID hex: "$rawKeysetIdHex"',
    );
  }
  final versionByte = int.parse(lower.substring(0, 2), radix: 16);
  if (versionByte == 0x00) {
    return assertSupportedKeysetId(lower);
  }
  if (versionByte == 0x01) {
    if (lower.length == 66) {
      return lower;
    }
    if (lower.length != 16) {
      throw CashuTokenCodecException(
        'Unexpected v2 token keyset ID length: ${lower.length}',
      );
    }
    final matches = knownKeysetIds
        .map((id) => id.toLowerCase())
        .where((id) => id.length == 66 && id.startsWith(lower))
        .toSet();
    if (matches.isEmpty) {
      throw CashuTokenCodecException(
        'A short keyset ID v2 ($lower) was encountered, '
        'but no matching full keyset ID was provided',
      );
    }
    if (matches.length > 1) {
      throw CashuTokenCodecException(
        'Ambiguous short keyset ID v2 ($lower): matched ${matches.length} '
        'keysets',
      );
    }
    return matches.first;
  }
  throw UnsupportedKeysetVersionException(
    'Unsupported Cashu keyset version byte 0x${lower.substring(0, 2)} '
    'in token (v1 supports 00 and 01 only)',
  );
}
