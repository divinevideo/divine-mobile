// ABOUTME: Loads the AES-256-GCM files OpenSSL encrypted for the NIP-17 tests.
// ABOUTME: fixtures/make_aes_gcm_vectors.mjs writes them and says how.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hex/hex.dart';

/// One file encrypted by OpenSSL, with what it takes to decrypt it.
class AesGcmVector {
  AesGcmVector._(Map<String, dynamic> json)
    : name = json['name'] as String,
      description = json['description'] as String,
      hexKey = json['key'] as String,
      hexNonce = json['nonce'] as String,
      plaintext = _bytes(json['plaintext'] as String),
      ciphertext = _bytes(json['ciphertext'] as String);

  /// What the tests look a vector up by.
  final String name;

  /// What sets this file apart, worded to follow "a file encrypted under".
  final String description;

  final String hexKey;
  final String hexNonce;
  final Uint8List plaintext;

  /// The encrypted bytes followed by the 16-byte tag.
  final Uint8List ciphertext;

  Uint8List get key => _bytes(hexKey);
  Uint8List get nonce => _bytes(hexNonce);

  static Uint8List _bytes(String hex) => Uint8List.fromList(HEX.decode(hex));
}

/// The vectors in `fixtures/aes_gcm.vectors.json`, by name.
///
/// The package's own run starts in the package and the app's pre-push hook
/// in `mobile/`, so the fixture is looked for from both.
Map<String, AesGcmVector> loadAesGcmVectors() {
  const path = 'test/nip17/fixtures/aes_gcm.vectors.json';
  final file = [
    File(path),
    File('packages/nostr_sdk/$path'),
  ].firstWhere((candidate) => candidate.existsSync());
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final vector in (json['vectors'] as List).cast<Map<String, dynamic>>())
      vector['name'] as String: AesGcmVector._(vector),
  };
}
