// ABOUTME: Pure-Dart AES-256-GCM authenticated encryption for local WAL files.
// ABOUTME: Produces versioned nonce||ciphertext||tag blobs keyed per account.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:pointycastle/export.dart';

const _blobVersion = 1;
const _nonceLength = 12;
const _tagBits = 128;

/// Encrypts UTF-8 [plaintext] using AES-256-GCM with 32-byte [key32] and a
/// fresh 12-byte random nonce (or optional [nonce12] for deterministic tests).
///
/// Format: `[version=1 (1B)] || [nonce (12B)] || [ciphertext + 16B GCM tag]`.
Uint8List encryptWalletBlob({
  required Uint8List key32,
  required String plaintext,
  Uint8List? nonce12,
}) {
  if (key32.length != 32) {
    throw ArgumentError.value(key32.length, 'key32', 'Must be 32 bytes');
  }
  final nonce = nonce12 ?? randomBytes(_nonceLength);
  if (nonce.length != _nonceLength) {
    throw ArgumentError.value(nonce.length, 'nonce12', 'Must be 12 bytes');
  }
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      true,
      AEADParameters<KeyParameter>(
        KeyParameter(key32),
        _tagBits,
        nonce,
        Uint8List(0),
      ),
    );
  final plainBytes = Uint8List.fromList(utf8.encode(plaintext));
  final encrypted = cipher.process(plainBytes);
  final out = Uint8List(1 + _nonceLength + encrypted.length)
    ..[0] = _blobVersion
    ..setRange(1, 1 + _nonceLength, nonce)
    ..setRange(
      1 + _nonceLength,
      1 + _nonceLength + encrypted.length,
      encrypted,
    );
  return out;
}

/// Decrypts and authenticates an AES-256-GCM blob produced by
/// [encryptWalletBlob]. Throws [FormatException] on version mismatch or
/// authentication tag failure.
String decryptWalletBlob({
  required Uint8List key32,
  required Uint8List blob,
}) {
  if (key32.length != 32) {
    throw ArgumentError.value(key32.length, 'key32', 'Must be 32 bytes');
  }
  // Minimum size: 1B version + 12B nonce + 16B GCM tag.
  if (blob.length < 1 + _nonceLength + 16) {
    throw const FormatException('Encrypted wallet blob is truncated');
  }
  if (blob[0] != _blobVersion) {
    throw FormatException('Unsupported wallet blob version: ${blob[0]}');
  }
  final nonce = blob.sublist(1, 1 + _nonceLength);
  final body = blob.sublist(1 + _nonceLength);
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      false,
      AEADParameters<KeyParameter>(
        KeyParameter(key32),
        _tagBits,
        nonce,
        Uint8List(0),
      ),
    );
  try {
    final plainBytes = cipher.process(body);
    return utf8.decode(plainBytes);
  } on Object catch (error) {
    throw FormatException('Wallet blob decryption failed: $error');
  }
}
