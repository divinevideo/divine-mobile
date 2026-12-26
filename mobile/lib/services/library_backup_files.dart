// ABOUTME: Asks the system where a library backup is saved or read from, and
// ABOUTME: moves its bytes: plain files on iOS, the Storage Access Framework on Android.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:library_backup/library_backup.dart';

/// Where a backup is written to or read from.
///
/// Plain data, so it can be handed to the isolate that moves the bytes.
sealed class LibraryBackupLocation {
  const LibraryBackupLocation();
}

/// A file this app may open by path: on iOS, a temporary file before it is
/// exported, or a picked file it holds access to.
final class LibraryBackupFileLocation extends LibraryBackupLocation {
  /// Creates the location of the file at [path].
  const LibraryBackupFileLocation(this.path);

  /// The file's path.
  final String path;
}

/// A document of the Android Storage Access Framework, which only the
/// platform can open.
final class LibraryBackupDocumentLocation extends LibraryBackupLocation {
  /// Creates the location of the document [uri].
  const LibraryBackupDocumentLocation(this.uri);

  /// The document's content URI.
  final String uri;
}

/// A backup the user picked to restore.
class LibraryBackupImportSource {
  /// Creates the source.
  const LibraryBackupImportSource({required this.location, required this.name});

  /// Where it is read from.
  final LibraryBackupLocation location;

  /// Its file name, as the system shows it.
  final String name;
}

/// Thrown when the platform could not open, read or write a backup location.
class LibraryBackupFilesException implements Exception {
  /// Creates the exception with the platform's [code].
  const LibraryBackupFilesException(this.code);

  /// What failed, as the platform named it.
  final String code;

  @override
  String toString() => 'LibraryBackupFilesException: $code';
}

/// The platform side of saving and opening library backups.
///
/// The picker calls run on the main isolate. [openWrite] and [openRead] can
/// run on a background isolate once it has a
/// `BackgroundIsolateBinaryMessenger`.
class LibraryBackupFiles {
  /// Creates the client.
  const LibraryBackupFiles({MethodChannel channel = defaultChannel})
    : _channel = channel;

  /// The channel the Android plugin and the iOS app delegate answer on.
  static const MethodChannel defaultChannel = MethodChannel(
    'divine/library_backup_files',
  );

  /// Bytes asked for in one read of an Android document.
  static const int readChunkBytes = 1024 * 1024;

  final MethodChannel _channel;

  /// Prepares a backup named [fileName] for writing.
  ///
  /// On Android the user picks where it is saved first, and `null` means they
  /// cancelled. On iOS it is a temporary file that [finishExport] hands to the
  /// user afterwards.
  Future<LibraryBackupLocation?> createExport(String fileName) async =>
      _locationOf(
        await _invoke<Map<Object?, Object?>>('createExport', {
          'fileName': fileName,
        }),
      );

  /// Completes an export once every byte is written. On iOS this asks the
  /// user where to keep the file, and `false` means they cancelled; the file
  /// is then gone.
  Future<bool> finishExport(LibraryBackupLocation location) async =>
      await _invoke<bool>('finishExport', _argsOf(location)) ?? false;

  /// Deletes an export that failed or was cancelled.
  Future<void> discardExport(LibraryBackupLocation location) =>
      _invoke<void>('discardExport', _argsOf(location));

  /// Asks the user for a backup to restore, or returns `null` when they
  /// cancelled.
  Future<LibraryBackupImportSource?> pickImport() async {
    final picked = await _invoke<Map<Object?, Object?>>('pickImport');
    final location = _locationOf(picked);
    if (location == null) return null;
    final name = picked!['name'];
    return LibraryBackupImportSource(
      location: location,
      name: name is String ? name : '',
    );
  }

  /// Gives up the access [pickImport] was granted.
  Future<void> releaseImport(LibraryBackupLocation location) =>
      _invoke<void>('releaseImport', _argsOf(location));

  /// Opens [location] for writing and returns a sink for the writer.
  ///
  /// Throws [LibraryBackupFilesException] or [FileSystemException] when it
  /// cannot be opened.
  Future<LibraryBackupOutput> openWrite(LibraryBackupLocation location) async {
    switch (location) {
      case LibraryBackupFileLocation(:final path):
        final file = await File(path).open(mode: FileMode.writeOnly);
        return LibraryBackupOutput._(
          (bytes) async {
            await file.writeFrom(bytes);
          },
          () async {
            await file.flush();
            await file.close();
          },
        );
      case LibraryBackupDocumentLocation(:final uri):
        final handle = await _invoke<int>('openWrite', {'uri': uri});
        if (handle == null) throw const LibraryBackupFilesException('OPEN');
        return LibraryBackupOutput._(
          (bytes) => _invoke<void>('write', {
            'handle': handle,
            'bytes': bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
          }),
          () => _invoke<void>('closeWrite', {'handle': handle}),
        );
    }
  }

  /// The bytes of the backup at [location].
  ///
  /// Throws [LibraryBackupFilesException] or [FileSystemException] through
  /// the stream when it cannot be read.
  Stream<List<int>> openRead(LibraryBackupLocation location) =>
      switch (location) {
        LibraryBackupFileLocation(:final path) => File(path).openRead(),
        LibraryBackupDocumentLocation(:final uri) => _readDocument(uri),
      };

  Stream<List<int>> _readDocument(String uri) async* {
    final handle = await _invoke<int>('openRead', {'uri': uri});
    if (handle == null) throw const LibraryBackupFilesException('OPEN');
    try {
      while (true) {
        final bytes = await _invoke<Uint8List>('read', {
          'handle': handle,
          'count': readChunkBytes,
        });
        if (bytes == null || bytes.isEmpty) return;
        yield bytes;
      }
    } finally {
      await _invoke<void>('closeRead', {'handle': handle});
    }
  }

  Future<T?> _invoke<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw LibraryBackupFilesException(e.code);
    }
  }

  static Map<String, Object?> _argsOf(LibraryBackupLocation location) =>
      switch (location) {
        LibraryBackupFileLocation(:final path) => {'path': path},
        LibraryBackupDocumentLocation(:final uri) => {'uri': uri},
      };

  static LibraryBackupLocation? _locationOf(Map<Object?, Object?>? reply) {
    if (reply == null) return null;
    final path = reply['path'];
    if (path is String && path.isNotEmpty) {
      return LibraryBackupFileLocation(path);
    }
    final uri = reply['uri'];
    if (uri is String && uri.isNotEmpty) {
      return LibraryBackupDocumentLocation(uri);
    }
    return null;
  }
}

/// An open backup location bytes are written to.
class LibraryBackupOutput {
  LibraryBackupOutput._(this.sink, this._close);

  /// Writes bytes, in order.
  final BackupByteSink sink;

  final Future<void> Function() _close;

  /// Flushes and closes the location.
  Future<void> close() => _close();
}
