// ABOUTME: The cleartext header that opens every library backup file.
// ABOUTME: Names the account and carries the wrapped key and cipher settings.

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

/// Largest header JSON a reader accepts.
const int maxBackupHeaderBytes = 64 * 1024;

/// Bytes before the header JSON: magic, version (u16) and JSON length (u32).
const int backupPreambleLength = 10;

/// The cleartext header of a backup.
///
/// Everything here is readable without the key: it lets an import name the
/// account a file belongs to before it asks a signer anything. Its exact bytes
/// are bound to every encrypted chunk as associated data ([associatedData]),
/// so a changed header fails authentication like a changed chunk.
@immutable
class LibraryBackupHeader {
  /// Creates a header.
  LibraryBackupHeader({
    required this.createdAt,
    required this.appVersion,
    required this.ownerPubkey,
    required this.wrappedKey,
    required this.chunkSize,
    required List<int> noncePrefix,
    this.version = libraryBackupFormatVersion,
  }) : noncePrefix = List.unmodifiable(noncePrefix),
       _storedBytes = null;

  LibraryBackupHeader._read({
    required this.createdAt,
    required this.appVersion,
    required this.ownerPubkey,
    required this.wrappedKey,
    required this.chunkSize,
    required List<int> noncePrefix,
    required this.version,
    required Uint8List storedBytes,
  }) : noncePrefix = List.unmodifiable(noncePrefix),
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
    final owner = field<String>('ownerPubkey');
    if (!_hexPubkey.hasMatch(owner)) {
      throw const NotALibraryBackupException('owner is not a hex pubkey');
    }
    final wrappedKey = field<String>('wrappedKey');
    if (wrappedKey.isEmpty) {
      throw const NotALibraryBackupException('wrapped key is empty');
    }
    return LibraryBackupHeader._read(
      createdAt: createdAt,
      appVersion: field<String>('appVersion'),
      ownerPubkey: owner,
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

  /// Hex public key of the account the backup belongs to.
  final String ownerPubkey;

  /// The file key, encrypted to [ownerPubkey] by its own signer.
  final String wrappedKey;

  /// Plaintext bytes per encrypted chunk.
  final int chunkSize;

  /// The random prefix of every chunk nonce.
  final List<int> noncePrefix;

  /// The format the file is written in.
  final int version;

  /// The bytes this header was read from, when it was read from a file.
  final Uint8List? _storedBytes;

  /// The header as stored: magic, version, JSON length and JSON.
  Uint8List encode() {
    final json = utf8.encode(
      jsonEncode({
        'createdAt': createdAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'ownerPubkey': ownerPubkey,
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

  static final RegExp _hexPubkey = RegExp(r'^[0-9a-f]{64}$');
}
