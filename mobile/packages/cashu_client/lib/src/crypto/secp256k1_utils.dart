// ABOUTME: Pure-Dart secp256k1 curve operations built on PointyCastle.
// ABOUTME: Provides point encoding/decoding, scalar validation, and D9 even-Y key helpers.

import 'dart:typed_data';

import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:pointycastle/ecc/api.dart';
import 'package:pointycastle/ecc/curves/secp256k1.dart';

/// Shared secp256k1 domain parameters.
final ECDomainParameters secp256k1Params = ECCurve_secp256k1();

/// secp256k1 generator point `G`.
final ECPoint secp256k1G = secp256k1Params.G;

/// secp256k1 curve order `n`.
final BigInt secp256k1N = secp256k1Params.n;

/// Parses a 32-byte scalar hex string in `[1, n - 1]`.
BigInt parseSecp256k1Scalar(String scalarHex) {
  if (scalarHex.length != 64 || !isValidHex(scalarHex)) {
    throw const FormatException('Scalar must be 64 hexadecimal characters');
  }
  final scalar = BigInt.parse(scalarHex, radix: 16);
  if (scalar <= BigInt.zero || scalar >= secp256k1N) {
    throw const FormatException('Scalar out of secp256k1 range [1, n-1]');
  }
  return scalar;
}

/// Generates a cryptographically secure random scalar in `[1, n - 1]`.
BigInt generateRandomScalar() {
  while (true) {
    final candidate = bytesToBigInt(randomBytes(32));
    if (candidate > BigInt.zero && candidate < secp256k1N) {
      return candidate;
    }
  }
}

/// secp256k1 field prime `p = 2^256 - 2^32 - 977`.
final BigInt _secp256k1P = BigInt.parse(
  'fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffc2f',
  radix: 16,
);

/// Decodes a compressed (33-byte) or uncompressed (65-byte) secp256k1 point
/// from raw bytes. Returns `null` if invalid, off-curve, or at infinity.
ECPoint? tryDecodeSecp256k1Point(Uint8List bytes) {
  if (bytes.length != 33 && bytes.length != 65) return null;
  if (bytes.length == 33 && bytes[0] != 0x02 && bytes[0] != 0x03) return null;
  if (bytes.length == 65 && bytes[0] != 0x04) return null;
  try {
    final point = secp256k1Params.curve.decodePoint(bytes);
    if (point == null || point.isInfinity) return null;
    final x = point.x?.toBigInteger();
    final y = point.y?.toBigInteger();
    if (x == null || y == null) return null;
    if (x.isNegative || x >= _secp256k1P || y.isNegative || y >= _secp256k1P) {
      return null;
    }
    // Verify secp256k1 curve equation y^2 == x^3 + 7 (mod p): PointyCastle
    // does not validate uncompressed (0x04) points on decode.
    final lhs = (y * y) % _secp256k1P;
    final rhs = ((x * x * x) + BigInt.from(7)) % _secp256k1P;
    if (lhs != rhs) return null;
    return point;
  } on Object {
    return null;
  }
}

/// Decodes a compressed (66-char) or uncompressed (130-char) secp256k1 point
/// from hexadecimal, throwing [FormatException] when invalid.
ECPoint decodeSecp256k1PointHex(String hex) {
  if (!isValidHex(hex) || (hex.length != 66 && hex.length != 130)) {
    throw FormatException(
      'Invalid secp256k1 point hex length: ${hex.length}',
    );
  }
  final point = tryDecodeSecp256k1Point(hexToBytes(hex));
  if (point == null) {
    throw const FormatException('Hex value is not a valid secp256k1 point');
  }
  return point;
}

/// Encodes [point] as 33-byte compressed lowercase hex (`02...` or `03...`).
String encodePointCompressedHex(ECPoint point) {
  if (point.isInfinity) {
    throw ArgumentError('Cannot encode point at infinity');
  }
  return bytesToHex(point.getEncoded());
}

/// Encodes [point] as 65-byte uncompressed lowercase hex (`04...`, 130 chars),
/// as required by NUT-12 DLEQ challenge hashing.
String encodePointUncompressedHex(ECPoint point) {
  if (point.isInfinity) {
    throw ArgumentError('Cannot encode point at infinity');
  }
  return bytesToHex(point.getEncoded(false));
}

/// Computes the 33-byte compressed public key (`02`/`03` + x) for [privkeyHex].
String compressedPubkeyFromPrivateKey(String privkeyHex) {
  final scalar = parseSecp256k1Scalar(privkeyHex);
  final point = (secp256k1G * scalar)!;
  return encodePointCompressedHex(point);
}

/// Computes the 32-byte x-only public key (64 lowercase hex chars) for
/// [privkeyHex].
String xOnlyPubkeyFromPrivateKey(String privkeyHex) =>
    compressedPubkeyFromPrivateKey(privkeyHex).substring(2);

/// Normalizes [privkeyHex] to its even-Y (`02`-prefixed public key) equivalent
/// per Decision D9: if `privkey * G` has an odd Y coordinate (`03`), returns
/// `(n - privkey)` as 64-char lowercase hex. The x-only pubkey and every
/// BIP-340 signature are unchanged.
String normalizeEvenYPrivateKey(String privkeyHex) {
  final scalar = parseSecp256k1Scalar(privkeyHex);
  final compressed = encodePointCompressedHex((secp256k1G * scalar)!);
  if (compressed.startsWith('03')) {
    final negated = secp256k1N - scalar;
    return bytesToHex(bigIntToBytes32(negated));
  }
  return privkeyHex.toLowerCase();
}

/// Generates a fresh 32-byte private key normalized to even-Y (`02` compressed
/// pubkey) per Decision D9.
String generateEvenYPrivateKey() {
  final rawHex = bytesToHex(bigIntToBytes32(generateRandomScalar()));
  return normalizeEvenYPrivateKey(rawHex);
}
