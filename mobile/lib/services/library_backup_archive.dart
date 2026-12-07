// ABOUTME: Writes and reads library backup archives with plain file I/O, so
// ABOUTME: the encryption can run on a background isolate away from the UI.

import 'dart:io';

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
  /// every file it carries below [stagingPath], under its archive path.
  ///
  /// Nothing is moved into the documents directory: the backup is only
  /// authenticated once its last chunk is read, so the caller commits after
  /// this returns.
  ///
  /// Throws what [LibraryBackupReader] throws, and [FileSystemException] when
  /// a file cannot be written. Whatever was staged stays for the caller to
  /// delete.
  static Future<StagedLibraryBackup> stage({
    required Stream<List<int>> source,
    required String key,
    required String stagingPath,
    LibraryBackupProgress? onProgress,
  }) async {
    final reader = LibraryBackupReader(source);
    final records = <Map<String, dynamic>>[];
    final files = <String>{};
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
          if (!files.add(path)) return;
          final staged = File(p.join(stagingPath, path));
          await staged.parent.create(recursive: true);
          await _write(bytes, staged, (count) {
            done += count;
            onProgress?.call(done, total);
          });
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

  static Future<void> _write(
    Stream<List<int>> bytes,
    File target,
    void Function(int count) onWritten,
  ) async {
    final output = await target.open(mode: FileMode.writeOnly);
    try {
      await for (final chunk in bytes) {
        await output.writeFrom(chunk);
        onWritten(chunk.length);
      }
    } finally {
      await output.close();
    }
  }
}
