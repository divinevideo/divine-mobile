// ABOUTME: Strict hex, SHA-256, BigInt byte conversion, and RNG utilities.
// ABOUTME: Pure Dart helpers shared across Cashu crypto and codec modules.

import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

final Random _secureRandom = Random.secure();
final RegExp _hexPattern = RegExp(r'^[0-9a-fA-F]+$');

/// Returns whether [value] is a non-empty even-length hexadecimal string.
bool isValidHex(String value) =>
    value.isNotEmpty && value.length.isEven && _hexPattern.hasMatch(value);

/// Encodes [bytes] as a lowercase hexadecimal string.
String bytesToHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    buffer.write((byte & 0xff).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// Decodes a hexadecimal string into raw bytes, throwing [FormatException]
/// when [hex] has odd length or non-hex characters.
Uint8List hexToBytes(String hex) {
  if (hex.isEmpty) return Uint8List(0);
  if (!isValidHex(hex)) {
    throw FormatException('Invalid hexadecimal string of length ${hex.length}');
  }
  final length = hex.length ~/ 2;
  final result = Uint8List(length);
  for (var i = 0; i < length; i++) {
    result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return result;
}

/// Converts a non-negative [BigInt] to a fixed 32-byte big-endian buffer.
Uint8List bigIntToBytes32(BigInt value) {
  if (value.isNegative) {
    throw ArgumentError.value(value, 'value', 'Must be non-negative');
  }
  final hex = value.toRadixString(16);
  if (hex.length > 64) {
    throw ArgumentError.value(value, 'value', 'Exceeds 32 bytes');
  }
  return hexToBytes(hex.padLeft(64, '0'));
}

/// Converts a big-endian unsigned byte array to a [BigInt].
BigInt bytesToBigInt(List<int> bytes) {
  if (bytes.isEmpty) return BigInt.zero;
  return BigInt.parse(bytesToHex(bytes), radix: 16);
}

/// Computes raw SHA-256 digest bytes for [bytes].
Uint8List sha256Bytes(List<int> bytes) =>
    Uint8List.fromList(sha256.convert(bytes).bytes);

/// Computes lowercase hex SHA-256 digest for [bytes].
String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

/// Generates [length] cryptographically secure random bytes.
Uint8List randomBytes(int length) {
  final result = Uint8List(length);
  for (var i = 0; i < length; i++) {
    result[i] = _secureRandom.nextInt(256);
  }
  return result;
}

/// Generates [byteLength] cryptographically secure random bytes as lowercase
/// hex.
String randomHex(int byteLength) => bytesToHex(randomBytes(byteLength));
