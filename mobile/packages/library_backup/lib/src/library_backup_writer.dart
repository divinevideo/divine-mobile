// ABOUTME: Writes a library backup: the cleartext header, then JSON entries
// ABOUTME: and files as one encrypted stream, chunk by chunk.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:library_backup/src/backup_exceptions.dart';
import 'package:library_backup/src/backup_header.dart';
import 'package:library_backup/src/backup_paths.dart';
import 'package:library_backup/src/backup_records.dart';
import 'package:library_backup/src/backup_stream_cipher.dart';
import 'package:library_backup/src/library_backup_key.dart';

/// Writes bytes to wherever the backup is stored.
typedef BackupByteSink = Future<void> Function(List<int> bytes);

/// Writes one backup to a [BackupByteSink].
///
/// The order of calls is the order a reader sees: [start], any number of
/// [addJson] and [addFile], then [close]. Nothing after a failed call is
/// valid; the caller discards what was written.
class LibraryBackupWriter {
  LibraryBackupWriter._(this._encryptor);

  /// Writes the header for [ownerPubkey] and returns a writer for the rest.
  ///
  /// [key] encrypts everything after the header, and only its wrapped form is
  /// stored. Use a fresh key for every backup.
  static Future<LibraryBackupWriter> start({
    required BackupByteSink sink,
    required String ownerPubkey,
    required String appVersion,
    required LibraryBackupKey key,
    int chunkSize = defaultBackupChunkSize,
    DateTime Function() now = DateTime.now,
    Random? random,
    Cipher? cipher,
  }) async {
    if (chunkSize < minBackupChunkSize || chunkSize > maxBackupChunkSize) {
      throw RangeError.range(
        chunkSize,
        minBackupChunkSize,
        maxBackupChunkSize,
        'chunkSize',
      );
    }
    final rng = random ?? Random.secure();
    final noncePrefix = List<int>.generate(
      backupNoncePrefixLength,
      (_) => rng.nextInt(256),
    );
    final header = LibraryBackupHeader(
      createdAt: now(),
      appVersion: appVersion,
      ownerPubkey: ownerPubkey,
      ownerSalt: List<int>.generate(
        backupOwnerSaltLength,
        (_) => rng.nextInt(256),
      ),
      wrappedKey: key.wrapped,
      chunkSize: chunkSize,
      noncePrefix: noncePrefix,
    );
    await sink(header.encode());
    return LibraryBackupWriter._(
      BackupChunkEncryptor(
        key: SecretKey(key.bytes),
        noncePrefix: header.noncePrefix,
        associatedData: header.associatedData,
        chunkSize: chunkSize,
        output: sink,
        cipher: cipher,
      ),
    );
  }

  final BackupChunkEncryptor _encryptor;
  int _records = 0;

  /// Adds a JSON object as one record.
  ///
  /// Throws [ArgumentError] when it encodes to more than
  /// [maxBackupJsonRecordBytes].
  Future<void> addJson(Map<String, Object?> json) async {
    final bytes = utf8.encode(jsonEncode(json));
    if (bytes.length > maxBackupJsonRecordBytes) {
      throw ArgumentError.value(
        bytes.length,
        'json',
        'encodes to more than $maxBackupJsonRecordBytes bytes',
      );
    }
    final frame = ByteData(5)
      ..setUint8(0, backupJsonRecord)
      ..setUint32(1, bytes.length);
    await _encryptor.add(frame.buffer.asUint8List());
    await _encryptor.add(bytes);
    _records++;
  }

  /// Adds the [size] bytes of [bytes] as a file stored under [path].
  ///
  /// Throws [ArgumentError] for a path [isValidBackupPath] rejects or a size
  /// out of range, and [BackupSourceChangedException] when [bytes] yields
  /// more or fewer than [size] bytes.
  Future<void> addFile(String path, int size, Stream<List<int>> bytes) async {
    if (!isValidBackupPath(path)) {
      throw ArgumentError.value(path, 'path', 'is not a valid backup path');
    }
    if (size < 0 || size > maxBackupFileBytes) {
      throw RangeError.range(size, 0, maxBackupFileBytes, 'size');
    }
    final encodedPath = utf8.encode(path);
    final pathFrame = ByteData(3)
      ..setUint8(0, backupFileRecord)
      ..setUint16(1, encodedPath.length);
    await _encryptor.add(pathFrame.buffer.asUint8List());
    await _encryptor.add(encodedPath);
    await _encryptor.add(
      (ByteData(8)..setUint64(0, size)).buffer.asUint8List(),
    );
    var written = 0;
    await for (final chunk in bytes) {
      written += chunk.length;
      if (written > size) throw BackupSourceChangedException(path);
      await _encryptor.add(chunk);
    }
    if (written != size) throw BackupSourceChangedException(path);
    _records++;
  }

  /// Ends the archive with the record count and seals the last chunk.
  Future<void> close() async {
    final frame = ByteData(9)
      ..setUint8(0, backupEndRecord)
      ..setUint64(1, _records);
    await _encryptor.add(frame.buffer.asUint8List());
    await _encryptor.close();
  }
}
