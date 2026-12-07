// ABOUTME: Writes and reads library backup archives with plain file I/O, so
// ABOUTME: the encryption can run on a background isolate away from the UI.

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:library_backup/library_backup.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:path/path.dart' as p;

/// Reports how many bytes of file content are done out of [totalBytes].
typedef LibraryBackupProgress = void Function(int doneBytes, int totalBytes);

/// Archive I/O for library backups.
///
/// Touches only the bytes, paths and values it is given, never the database,
/// so every method can run on a background isolate.
abstract final class LibraryBackupArchive {
  /// Writes [contents] as a backup for [ownerPubkey] to [sink], encrypted
  /// with [key]. The caller closes whatever [sink] writes to.
  ///
  /// Throws [BackupSourceChangedException] when a file changed size since
  /// [contents] was collected, [FileSystemException] when a file cannot be
  /// read, and whatever [sink] throws.
  static Future<void> write({
    required LibraryBackupContents contents,
    required BackupByteSink sink,
    required String ownerPubkey,
    required String appVersion,
    required LibraryBackupKey key,
    LibraryBackupProgress? onProgress,
    int chunkSize = defaultBackupChunkSize,
  }) async {
    final writer = await LibraryBackupWriter.start(
      sink: sink,
      ownerPubkey: ownerPubkey,
      appVersion: appVersion,
      key: key,
      chunkSize: chunkSize,
    );
    for (final record in contents.records) {
      await writer.addJson(record);
    }
    final total = contents.totalBytes;
    var done = 0;
    for (final file in contents.files) {
      await writer.addFile(
        file.archivePath,
        file.size,
        File(file.localPath).openRead().map((chunk) {
          done += chunk.length;
          onProgress?.call(done, total);
          return chunk;
        }),
      );
    }
    await writer.close();
  }

  /// Reads the cleartext header of the backup [source] yields, then stops
  /// reading it.
  ///
  /// Throws [NotALibraryBackupException] or
  /// [UnsupportedLibraryBackupException].
  static Future<LibraryBackupHeader> readHeader(
    Stream<List<int>> source,
  ) async {
    final reader = LibraryBackupReader(source);
    try {
      return await reader.readHeader();
    } finally {
      await reader.cancel();
    }
  }

  /// Reads the whole backup [source] yields with the base64 [key] and writes
  /// every file it carries below [stagingPath], unless an identical file is
  /// already at the same place below [documentsPath].
  ///
  /// Nothing is moved into [documentsPath]: the backup is only authenticated
  /// once its last chunk is read, so the caller commits after this returns.
  ///
  /// Throws what [LibraryBackupReader] throws, and [FileSystemException] when
  /// a file cannot be written. Whatever was staged stays for the caller to
  /// delete.
  static Future<StagedLibraryBackup> stage({
    required Stream<List<int>> source,
    required String key,
    required String documentsPath,
    required String stagingPath,
    LibraryBackupProgress? onProgress,
  }) async {
    final reader = LibraryBackupReader(source);
    final records = <Map<String, dynamic>>[];
    final files = <String, StagedFileState>{};
    var total = 0;
    var done = 0;
    try {
      await reader.readHeader();
      await reader.readContents(
        key: key,
        onJson: (json) async {
          if (records.isEmpty &&
              json[LibraryBackupRecord.type] ==
                  LibraryBackupRecord.summaryType) {
            final bytes = json[LibraryBackupRecord.totalBytes];
            if (bytes is int) total = bytes;
          }
          records.add(json);
        },
        onFile: (path, size, bytes) async {
          // A path stored twice keeps its first copy; the reader skips the
          // rest of this one.
          if (files.containsKey(path)) return;
          final staged = File(p.join(stagingPath, path));
          await staged.parent.create(recursive: true);
          final digest = await _writeHashed(bytes, staged, (count) {
            done += count;
            onProgress?.call(done, total);
          });
          files[path] = await _settle(
            staged: staged,
            existing: p.join(documentsPath, path),
            size: size,
            digest: digest,
          );
        },
      );
    } finally {
      await reader.cancel();
    }
    return StagedLibraryBackup(
      stagingPath: stagingPath,
      records: records,
      files: files,
    );
  }

  static Future<Digest> _writeHashed(
    Stream<List<int>> bytes,
    File target,
    void Function(int count) onWritten,
  ) async {
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    final output = await target.open(mode: FileMode.writeOnly);
    try {
      await for (final chunk in bytes) {
        hasher.add(chunk);
        await output.writeFrom(chunk);
        onWritten(chunk.length);
      }
    } finally {
      await output.close();
    }
    hasher.close();
    return digest.value!;
  }

  /// Decides what happens to [staged] given what is already at [existing].
  static Future<StagedFileState> _settle({
    required File staged,
    required String existing,
    required int size,
    required Digest digest,
  }) async {
    final type = FileSystemEntity.typeSync(existing);
    if (type == FileSystemEntityType.notFound) return StagedFileState.added;
    final state =
        type == FileSystemEntityType.file &&
            File(existing).lengthSync() == size &&
            await _hashOf(File(existing)) == digest
        ? StagedFileState.alreadyPresent
        : StagedFileState.conflicting;
    await staged.delete();
    return state;
  }

  static Future<Digest> _hashOf(File file) async {
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    await file.openRead().forEach(hasher.add);
    hasher.close();
    return digest.value!;
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {
    // Intentional no-op: the digest is read from [value].
  }
}
