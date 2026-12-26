// ABOUTME: Reads a library backup: the cleartext header first, then, once the
// ABOUTME: caller has the key, every JSON entry and file in stored order.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:async/async.dart';
import 'package:cryptography/cryptography.dart';
import 'package:library_backup/src/backup_exceptions.dart';
import 'package:library_backup/src/backup_header.dart';
import 'package:library_backup/src/backup_paths.dart';
import 'package:library_backup/src/backup_records.dart';
import 'package:library_backup/src/backup_stream_cipher.dart';
import 'package:library_backup/src/library_backup_key.dart';

/// Called for each JSON record, in stored order.
typedef BackupJsonVisitor = Future<void> Function(Map<String, dynamic> json);

/// Called for each file record, in stored order, with its [size] bytes.
///
/// [bytes] may be read once. The reader skips whatever is not read, but the
/// files after it are only reached once the visitor returns.
typedef BackupFileVisitor =
    Future<void> Function(
      String path,
      int size,
      Stream<List<int>> bytes,
    );

/// Reads one backup from a byte stream.
///
/// Call [readHeader], unwrap [LibraryBackupHeader.wrappedKey], then call
/// [readContents] with the key. Every call after an exception is invalid;
/// [cancel] releases the source either way.
class LibraryBackupReader {
  /// Creates a reader over [source].
  LibraryBackupReader(Stream<List<int>> source, {Cipher? cipher})
    : _source = ChunkedStreamReader(source),
      _cipher = cipher;

  final ChunkedStreamReader<int> _source;
  final Cipher? _cipher;
  LibraryBackupHeader? _header;

  /// Reads and validates the cleartext header.
  ///
  /// Throws [NotALibraryBackupException] or
  /// [UnsupportedLibraryBackupException].
  Future<LibraryBackupHeader> readHeader() async {
    final preamble = await _source.readBytes(backupPreambleLength);
    final length = LibraryBackupHeader.jsonLengthOf(preamble);
    final json = await _source.readBytes(length);
    if (json.length != length) {
      throw const NotALibraryBackupException('header is cut off');
    }
    return _header = LibraryBackupHeader.parse(preamble, json);
  }

  /// Decrypts the rest of the file with the base64 [key] and calls [onJson]
  /// and [onFile] for every record. Returns the number of records.
  ///
  /// Throws [CorruptedLibraryBackupException] for a wrong key, a changed or
  /// cut-off file, or a malformed record, and [StateError] before
  /// [readHeader].
  Future<int> readContents({
    required String key,
    required BackupJsonVisitor onJson,
    required BackupFileVisitor onFile,
  }) async {
    final header = _header;
    if (header == null) throw StateError('readHeader was not called');
    final List<int> keyBytes;
    try {
      keyBytes = base64Decode(key);
    } on FormatException {
      throw const CorruptedLibraryBackupException('key is not base64');
    }
    if (keyBytes.length != backupKeyLength) {
      throw const CorruptedLibraryBackupException('key has the wrong length');
    }
    final plaintext = ChunkedStreamReader(
      decryptBackupChunks(
        source: _source,
        key: SecretKey(keyBytes),
        header: header,
        cipher: _cipher,
      ),
    );
    try {
      return await _readRecords(plaintext, onJson: onJson, onFile: onFile);
    } finally {
      await plaintext.cancel();
    }
  }

  /// Releases the source stream.
  Future<void> cancel() => _source.cancel();

  Future<int> _readRecords(
    ChunkedStreamReader<int> plaintext, {
    required BackupJsonVisitor onJson,
    required BackupFileVisitor onFile,
  }) async {
    var records = 0;
    while (true) {
      final type = await _readExactly(plaintext, 1);
      switch (type[0]) {
        case backupJsonRecord:
          final length = _uint(await _readExactly(plaintext, 4));
          if (length > maxBackupJsonRecordBytes) {
            throw const CorruptedLibraryBackupException('record is too large');
          }
          await onJson(_decodeJson(await _readExactly(plaintext, length)));
        case backupFileRecord:
          final pathLength = _uint(await _readExactly(plaintext, 2));
          final path = _decodePath(await _readExactly(plaintext, pathLength));
          final size = _uint(await _readExactly(plaintext, 8));
          if (size < 0 || size > maxBackupFileBytes) {
            throw const CorruptedLibraryBackupException('file is too large');
          }
          await _visitFile(plaintext, path, size, onFile);
        case backupEndRecord:
          final count = _uint(await _readExactly(plaintext, 8));
          if (count != records) {
            throw const CorruptedLibraryBackupException('record count differs');
          }
          if ((await plaintext.readBytes(1)).isNotEmpty) {
            throw const CorruptedLibraryBackupException('data after the end');
          }
          return records;
        default:
          throw const CorruptedLibraryBackupException('unknown record type');
      }
      records++;
    }
  }

  Future<void> _visitFile(
    ChunkedStreamReader<int> plaintext,
    String path,
    int size,
    BackupFileVisitor onFile,
  ) async {
    final bytes = _TrackedBytes(plaintext.readStream(size));
    await onFile(path, size, bytes);
    if (!bytes.listened) await bytes.drain<void>();
    if (bytes.finished && bytes.received != size) {
      throw const CorruptedLibraryBackupException('file is cut off');
    }
  }

  static Future<Uint8List> _readExactly(
    ChunkedStreamReader<int> reader,
    int length,
  ) async {
    final bytes = await reader.readBytes(length);
    if (bytes.length != length) {
      throw const CorruptedLibraryBackupException('record is cut off');
    }
    return bytes;
  }

  static int _uint(Uint8List bytes) {
    var value = 0;
    for (final byte in bytes) {
      value = (value << 8) | byte;
    }
    return value;
  }

  static Map<String, dynamic> _decodeJson(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Falls through to the same error as a value that is not an object.
    }
    throw const CorruptedLibraryBackupException('record is not a JSON object');
  }

  static String _decodePath(List<int> bytes) {
    final String path;
    try {
      path = utf8.decode(bytes);
    } on FormatException {
      throw const CorruptedLibraryBackupException('path is not UTF-8');
    }
    if (!isValidBackupPath(path)) {
      throw const CorruptedLibraryBackupException('path is not allowed');
    }
    return path;
  }
}

/// A single-subscription byte stream that notes whether it was listened to
/// and how much of it was delivered.
class _TrackedBytes extends Stream<List<int>> {
  _TrackedBytes(this._inner);

  final Stream<List<int>> _inner;
  bool listened = false;
  bool finished = false;
  int received = 0;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    listened = true;
    // The transformer sees the end itself: a subscriber replacing its own
    // onDone, as asFuture and drain do, cannot hide it.
    return _inner
        .transform(
          StreamTransformer<List<int>, List<int>>.fromHandlers(
            handleData: (chunk, sink) {
              received += chunk.length;
              sink.add(chunk);
            },
            handleDone: (sink) {
              finished = true;
              sink.close();
            },
          ),
        )
        .listen(
          onData,
          onError: onError,
          onDone: onDone,
          cancelOnError: cancelOnError,
        );
  }
}
