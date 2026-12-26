// ABOUTME: AES-GCM file encryption/decryption for NIP-17 Kind 15 file messages.
// ABOUTME: Encrypts files client-side before upload and decrypts after download.

import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart'
    show SecretBoxAuthenticationError;
import 'package:nostr_sdk/src/nip17/aes_gcm.dart';

// What [FileEncryption.decrypt] throws for a changed file or a wrong key, so
// a caller can catch it without depending on the cipher's package.
export 'package:cryptography/cryptography.dart'
    show SecretBoxAuthenticationError;

/// Metadata produced by encrypting a file for a Kind 15 message.
class EncryptedFileResult {
  const EncryptedFileResult({
    required this.ciphertext,
    required this.key,
    required this.nonce,
  });

  /// The encrypted file bytes (ciphertext + GCM authentication tag).
  final Uint8List ciphertext;

  /// The AES-256 key used for encryption (32 bytes, hex-encoded for tags).
  final String key;

  /// The GCM nonce/IV used for encryption (12 bytes, hex-encoded for tags).
  final String nonce;
}

/// AES-GCM file encryption for NIP-17 Kind 15 file messages.
///
/// Files are encrypted with AES-256-GCM before upload. The decryption key
/// and nonce are included in the Kind 15 event tags (which are themselves
/// encrypted via NIP-59 gift wrapping).
///
/// Flow:
/// 1. Sender: [encrypt] plaintext → upload ciphertext → Kind 15 event
/// 2. Receiver: download ciphertext → [decrypt] → plaintext
class FileEncryption {
  /// The nonce length [encrypt] generates.
  static const int _nonceLength = 12;

  /// The nonce lengths [decrypt] takes. NIP-17 fixes none, and several apps
  /// send 16 bytes.
  static const Set<int> _acceptedNonceLengths = {_nonceLength, 16};

  static final Random _random = Random.secure();

  /// Encrypts file bytes with AES-256-GCM.
  ///
  /// Generates a random 256-bit key and 96-bit nonce.
  /// Returns the ciphertext and the key/nonce as hex strings
  /// (for inclusion in Kind 15 event tags).
  Future<EncryptedFileResult> encrypt(Uint8List plaintext) async {
    final key = _randomBytes(aesGcmKeyLength);
    final nonce = _randomBytes(_nonceLength);

    return EncryptedFileResult(
      ciphertext: aesGcmEncrypt(key: key, nonce: nonce, plaintext: plaintext),
      key: _bytesToHex(key),
      nonce: _bytesToHex(nonce),
    );
  }

  /// Decrypts file bytes with AES-256-GCM.
  ///
  /// [ciphertext] is the encrypted blob (ciphertext + 16-byte GCM tag).
  /// [hexKey] is the 32-byte key as a hex string (from `decryption-key` tag).
  /// [hexNonce] is the 12- or 16-byte nonce as a hex string (from
  /// `decryption-nonce` tag).
  ///
  /// Throws [SecretBoxAuthenticationError] if the ciphertext has been tampered
  /// with or the key/nonce are incorrect, and an [ArgumentError] if the key or
  /// nonce is not hex of the right size or the ciphertext is shorter than its
  /// tag. No error quotes the key or nonce.
  Future<Uint8List> decrypt({
    required Uint8List ciphertext,
    required String hexKey,
    required String hexNonce,
  }) async {
    final keyBytes = _hexToBytes(hexKey);
    final nonceBytes = _hexToBytes(hexNonce);

    if (!_acceptedNonceLengths.contains(nonceBytes.length)) {
      throw ArgumentError(
        'hexNonce must be 12 or 16 bytes (24 or 32 hex digits)',
      );
    }

    return aesGcmDecrypt(
      key: keyBytes,
      nonce: nonceBytes,
      ciphertext: ciphertext,
    );
  }

  static Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  static String _bytesToHex(Uint8List bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static final RegExp _hexDigits = RegExp(r'^[0-9a-fA-F]*$');

  /// Decodes [hex], which may be a key or a nonce, so no error quotes it.
  static Uint8List _hexToBytes(String hex) {
    if (hex.length.isOdd || !_hexDigits.hasMatch(hex)) {
      throw ArgumentError('hex must be an even number of hex digits');
    }
    final bytes = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < hex.length; i += 2) {
      bytes[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
    }
    return bytes;
  }
}
