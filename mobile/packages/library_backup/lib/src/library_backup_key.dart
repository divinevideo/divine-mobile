// ABOUTME: The random key one backup is encrypted with, kept beside the form
// ABOUTME: wrapped for its owner, which is the only form the file stores.

import 'dart:convert';
import 'dart:math';

/// Wraps the base64 file key for the backup's owner, typically with NIP-44 to
/// the owner's own public key. Throws when the signer refuses.
typedef BackupKeyWrapper = Future<String> Function(String base64Key);

/// Bytes of the random file key.
const int backupKeyLength = 32;

/// The file key of one backup and its wrapped form.
///
/// Plain data, so it can be made where the signer lives and handed to the
/// isolate that writes the file.
class LibraryBackupKey {
  /// Creates a key from its [bytes] and their [wrapped] form.
  ///
  /// Throws [ArgumentError] when [bytes] is not [backupKeyLength] long or
  /// [wrapped] is empty.
  LibraryBackupKey({required List<int> bytes, required this.wrapped})
    : bytes = List.unmodifiable(bytes) {
    if (bytes.length != backupKeyLength) {
      throw ArgumentError.value(bytes.length, 'bytes', 'must be 32 bytes');
    }
    if (wrapped.isEmpty) {
      throw ArgumentError.value(wrapped, 'wrapped', 'must not be empty');
    }
  }

  /// Draws a fresh random key and wraps it with [wrapKey].
  static Future<LibraryBackupKey> generate(
    BackupKeyWrapper wrapKey, {
    Random? random,
  }) async {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(backupKeyLength, (_) => rng.nextInt(256));
    return LibraryBackupKey(
      bytes: bytes,
      wrapped: await wrapKey(base64Encode(bytes)),
    );
  }

  /// The raw key.
  final List<int> bytes;

  /// The key as wrapped for the owner.
  final String wrapped;
}
