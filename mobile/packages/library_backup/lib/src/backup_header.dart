// ABOUTME: The cleartext header that opens every library backup file.
// ABOUTME: Lets the owner recognise it and carries the wrapped key and cipher.

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:library_backup/src/backup_exceptions.dart';
import 'package:meta/meta.dart';

/// The bytes every backup file starts with: `DVBK`.
const List<int> libraryBackupMagic = [0x44, 0x56, 0x42, 0x4B];

/// The format this build writes, and the newest it reads.
const int libraryBackupFormatVersion = 1;

/// The only cipher format 1 uses.
const String libraryBackupCipher = 'chacha20-poly1305';

/// Plaintext bytes per encrypted chunk unless a writer picks another size.
const int defaultBackupChunkSize = 1024 * 1024;

/// Smallest chunk size a reader accepts.
const int minBackupChunkSize = 64;

/// Largest chunk size a reader accepts, which bounds its memory use.
const int maxBackupChunkSize = 16 * 1024 * 1024;

/// Bytes of the per-file random prefix of every chunk nonce.
const int backupNoncePrefixLength = 7;

/// Bytes of the random salt the owner's public key is hashed with.
const int backupOwnerSaltLength = 16;

/// Largest header JSON a reader accepts.
const int maxBackupHeaderBytes = 64 * 1024;

/// Bytes before the header JSON: magic, version (u16) and JSON length (u32).
const int backupPreambleLength = 10;

/// The cleartext header of a backup.
///
/// Everything here is readable without the key: it lets an import tell
/// whether a file belongs to the signed-in account before it asks a signer
/// anything. The account appears only as a salted hash ([ownerHash]), so a
/// file found on a shared drive does not say whose it is. Its exact bytes are
/// bound to every encrypted chunk as associated data ([associatedData]), so a
/// changed header fails authentication like a changed chunk.
@immutable
class LibraryBackupHeader {
  /// Creates a header for the account with the hex public key [ownerPubkey],
  /// which it stores only hashed with [ownerSalt].
  ///
  /// Throws [ArgumentError] when [ownerSalt] is not [backupOwnerSaltLength]
  /// bytes.
  LibraryBackupHeader({
    required this.createdAt,
    required this.appVersion,
    required String ownerPubkey,
    required List<int> ownerSalt,
    required this.wrappedKey,
    required this.chunkSize,
    required List<int> noncePrefix,
    this.version = libraryBackupFormatVersion,
  }) : ownerSalt = List.unmodifiable(_checkedSalt(ownerSalt)),
       ownerHash = ownerHashOf(ownerPubkey, ownerSalt),
       noncePrefix = List.unmodifiable(noncePrefix),
       _storedBytes = null;

  LibraryBackupHeader._read({
    required this.createdAt,
    required this.appVersion,
    required List<int> ownerSalt,
    required this.ownerHash,
    required this.wrappedKey,
    required this.chunkSize,
    required List<int> noncePrefix,
    required this.version,
    required Uint8List storedBytes,
  }) : ownerSalt = List.unmodifiable(ownerSalt),
       noncePrefix = List.unmodifiable(noncePrefix),
       _storedBytes = storedBytes;

  /// Parses the header [json] that followed [preamble].
  ///
  /// Throws [NotALibraryBackupException] when a field is missing, has the
  /// wrong type or is out of range.
  factory LibraryBackupHeader.parse(List<int> preamble, List<int> json) {
    final version = ByteData.sublistView(
      Uint8List.fromList(preamble),
    ).getUint16(4);
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(json));
    } on FormatException {
      throw const NotALibraryBackupException('header is not JSON');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const NotALibraryBackupException('header is not an object');
    }
    final map = decoded;
    T field<T>(String key) {
      final value = map[key];
      if (value is! T) {
        throw NotALibraryBackupException('header field $key is invalid');
      }
      return value;
    }

    if (field<String>('cipher') != libraryBackupCipher) {
      throw const NotALibraryBackupException('unknown cipher');
    }
    final chunkSize = field<int>('chunkSize');
    if (chunkSize < minBackupChunkSize || chunkSize > maxBackupChunkSize) {
      throw const NotALibraryBackupException('chunk size out of range');
    }
    final createdAt = DateTime.tryParse(field<String>('createdAt'));
    if (createdAt == null) {
      throw const NotALibraryBackupException('creation time is invalid');
    }
    final List<int> noncePrefix;
    try {
      noncePrefix = base64Decode(field<String>('noncePrefix'));
    } on FormatException {
      throw const NotALibraryBackupException('nonce prefix is not base64');
    }
    if (noncePrefix.length != backupNoncePrefixLength) {
      throw const NotALibraryBackupException('nonce prefix length is wrong');
    }
    final List<int> ownerSalt;
    try {
      ownerSalt = base64Decode(field<String>('ownerSalt'));
    } on FormatException {
      throw const NotALibraryBackupException('owner salt is not base64');
    }
    if (ownerSalt.length != backupOwnerSaltLength) {
      throw const NotALibraryBackupException('owner salt length is wrong');
    }
    final ownerHash = field<String>('ownerHash');
    if (!_hexSha256.hasMatch(ownerHash)) {
      throw const NotALibraryBackupException('owner hash is not a SHA-256');
    }
    final wrappedKey = field<String>('wrappedKey');
    if (wrappedKey.isEmpty) {
      throw const NotALibraryBackupException('wrapped key is empty');
    }
    return LibraryBackupHeader._read(
      createdAt: createdAt,
      appVersion: field<String>('appVersion'),
      ownerSalt: ownerSalt,
      ownerHash: ownerHash,
      wrappedKey: wrappedKey,
      chunkSize: chunkSize,
      noncePrefix: noncePrefix,
      version: version,
      storedBytes:
          (BytesBuilder(copy: false)
                ..add(preamble)
                ..add(json))
              .takeBytes(),
    );
  }

  /// When the backup was written.
  final DateTime createdAt;

  /// The app version that wrote it, for support.
  final String appVersion;

  /// The random salt [ownerHash] was computed with, new for every backup so
  /// that two backups of one account do not share a hash.
  final List<int> ownerSalt;

  /// The SHA-256, as lower-case hex, of [ownerSalt] followed by the owner's
  /// hex public key: only someone who already knows the key can tell whose
  /// backup this is.
  final String ownerHash;

  /// The file key, encrypted to the owner by the owner's own signer.
  final String wrappedKey;

  /// Plaintext bytes per encrypted chunk.
  final int chunkSize;

  /// The random prefix of every chunk nonce.
  final List<int> noncePrefix;

  /// The format the file is written in.
  final int version;

  /// The bytes this header was read from, when it was read from a file.
  final Uint8List? _storedBytes;

  /// Whether the backup belongs to the account with the hex public key
  /// [pubkey], in either case.
  bool belongsTo(String pubkey) => ownerHashOf(pubkey, ownerSalt) == ownerHash;

  /// The [ownerHash] of the account with the hex public key [pubkey] under
  /// [salt].
  static String ownerHashOf(String pubkey, List<int> salt) => sha256.convert([
    ...salt,
    ...utf8.encode(pubkey.toLowerCase()),
  ]).toString();

  static List<int> _checkedSalt(List<int> salt) {
    if (salt.length != backupOwnerSaltLength) {
      throw ArgumentError.value(
        salt.length,
        'ownerSalt',
        'must be $backupOwnerSaltLength bytes',
      );
    }
    return salt;
  }

  /// The header as stored: magic, version, JSON length and JSON.
  Uint8List encode() {
    final json = utf8.encode(
      jsonEncode({
        'createdAt': createdAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'ownerSalt': base64Encode(ownerSalt),
        'ownerHash': ownerHash,
        'wrappedKey': wrappedKey,
        'cipher': libraryBackupCipher,
        'chunkSize': chunkSize,
        'noncePrefix': base64Encode(noncePrefix),
      }),
    );
    final preamble = ByteData(backupPreambleLength);
    for (var i = 0; i < libraryBackupMagic.length; i++) {
      preamble.setUint8(i, libraryBackupMagic[i]);
    }
    preamble
      ..setUint16(4, version)
      ..setUint32(6, json.length);
    return (BytesBuilder(copy: false)
          ..add(preamble.buffer.asUint8List())
          ..add(json))
        .takeBytes();
  }

  /// The associated data every chunk is authenticated with: the SHA-256 of
  /// the header bytes exactly as stored, so a reader never depends on
  /// re-encoding them the same way.
  List<int> get associatedData =>
      sha256.convert(_storedBytes ?? encode()).bytes;

  /// Reads the version from a [preamble] of [backupPreambleLength] bytes and
  /// returns the length of the JSON that follows.
  ///
  /// Throws [NotALibraryBackupException] when the magic does not match or the
  /// length is out of range, and [UnsupportedLibraryBackupException] for a
  /// newer format.
  static int jsonLengthOf(List<int> preamble) {
    if (preamble.length < backupPreambleLength) {
      throw const NotALibraryBackupException('file is too short');
    }
    for (var i = 0; i < libraryBackupMagic.length; i++) {
      if (preamble[i] != libraryBackupMagic[i]) {
        throw const NotALibraryBackupException('magic does not match');
      }
    }
    final data = ByteData.sublistView(Uint8List.fromList(preamble));
    final version = data.getUint16(4);
    if (version == 0) {
      throw const NotALibraryBackupException('format 0 does not exist');
    }
    if (version > libraryBackupFormatVersion) {
      throw UnsupportedLibraryBackupException(version);
    }
    final length = data.getUint32(6);
    if (length == 0 || length > maxBackupHeaderBytes) {
      throw const NotALibraryBackupException('header length out of range');
    }
    return length;
  }

  static final RegExp _hexSha256 = RegExp(r'^[0-9a-f]{64}$');
}
