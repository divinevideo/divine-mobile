// ABOUTME: Shared fixtures for library backup tests: writing and reading
// ABOUTME: whole archives, and sealing hand-built plaintext into one.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:library_backup/library_backup.dart';
import 'package:library_backup/src/backup_stream_cipher.dart';

/// The owner every fixture archive is written for.
final String testOwner = '3' * 64;

/// The salt hand-built headers hash [testOwner] with.
final List<int> testOwnerSalt = List<int>.generate(
  backupOwnerSaltLength,
  (i) => i,
);

/// The chunk size fixtures use, small enough that records span chunks.
const int testChunkSize = 64;

const String _wrapPrefix = 'wrapped:';

/// Wraps a key reversibly, standing in for NIP-44 to self.
Future<String> fakeWrapKey(String key) async => '$_wrapPrefix$key';

/// Undoes [fakeWrapKey].
String fakeUnwrapKey(LibraryBackupHeader header) =>
    header.wrappedKey.substring(_wrapPrefix.length);

/// A file record as a reader saw it.
typedef ReadFile = ({String path, int size, List<int> bytes});

/// Everything a reader returned for one archive.
typedef ReadArchive = ({
  LibraryBackupHeader header,
  List<Object> records,
  int count,
});

/// Writes an archive whose records [body] adds, and returns its bytes.
Future<Uint8List> writeArchive(
  Future<void> Function(LibraryBackupWriter writer) body, {
  int chunkSize = testChunkSize,
}) async {
  final out = BytesBuilder();
  final writer = await LibraryBackupWriter.start(
    sink: (bytes) async => out.add(bytes),
    ownerPubkey: testOwner,
    appVersion: '1.2.3',
    key: await LibraryBackupKey.generate(fakeWrapKey, random: Random(3)),
    chunkSize: chunkSize,
    now: () => DateTime.utc(2026, 12, 7, 10),
    random: Random(7),
  );
  await body(writer);
  await writer.close();
  return out.takeBytes();
}

/// Splits [bytes] into pieces of [size], the way a file stream arrives.
Stream<List<int>> streamOf(List<int> bytes, {int size = 1 << 20}) async* {
  for (var i = 0; i < bytes.length; i += size) {
    yield bytes.sublist(i, min(i + size, bytes.length));
  }
}

/// Reads every record of [bytes], with [key] or the fixture's own.
Future<ReadArchive> readArchive(
  List<int> bytes, {
  String? key,
  int pieceSize = 1 << 20,
}) async {
  final reader = LibraryBackupReader(streamOf(bytes, size: pieceSize));
  try {
    final header = await reader.readHeader();
    final records = <Object>[];
    final count = await reader.readContents(
      key: key ?? fakeUnwrapKey(header),
      onJson: (json) async => records.add(json),
      onFile: (path, size, data) async {
        final read = <int>[];
        await data.forEach(read.addAll);
        records.add((path: path, size: size, bytes: read));
      },
    );
    return (header: header, records: records, count: count);
  } finally {
    await reader.cancel();
  }
}

/// The byte offset where the encrypted part of [archive] starts.
int encryptedStart(List<int> archive) =>
    backupPreambleLength + LibraryBackupHeader.jsonLengthOf(archive);

/// The key [sealPlaintext] encrypts with.
final List<int> craftedKey = List<int>.generate(32, (i) => i);

/// Seals hand-built [plaintext] behind a valid header, so a test can reach
/// record errors that a [LibraryBackupWriter] never produces.
Future<Uint8List> sealPlaintext(List<int> plaintext) async {
  final header = LibraryBackupHeader(
    createdAt: DateTime.utc(2026, 12, 7),
    appVersion: '1.2.3',
    ownerPubkey: testOwner,
    ownerSalt: testOwnerSalt,
    wrappedKey: 'unused',
    chunkSize: testChunkSize,
    noncePrefix: List<int>.filled(backupNoncePrefixLength, 9),
  );
  final out = BytesBuilder()..add(header.encode());
  final encryptor = BackupChunkEncryptor(
    key: SecretKey(craftedKey),
    noncePrefix: header.noncePrefix,
    associatedData: header.associatedData,
    chunkSize: testChunkSize,
    output: (chunk) async => out.add(chunk),
  );
  await encryptor.add(plaintext);
  await encryptor.close();
  return out.takeBytes();
}

/// Reads an archive built by [sealPlaintext].
Future<ReadArchive> readSealed(List<int> archive) =>
    readArchive(archive, key: base64Encode(craftedKey));

/// A JSON record framing [body].
List<int> jsonRecordBytes(List<int> body) => [
  0x01,
  ..._uint(body.length, 4),
  ...body,
];

/// A file record claiming [size] bytes, followed by [data].
List<int> fileRecordBytes(List<int> path, List<int> size, List<int> data) => [
  0x02,
  ..._uint(path.length, 2),
  ...path,
  ...size,
  ...data,
];

/// A u64 big-endian [value].
List<int> u64(int value) => _uint(value, 8);

/// The end record with [count].
List<int> endRecordBytes(int count) => [0xFF, ...u64(count)];

List<int> _uint(int value, int length) {
  final data = ByteData(8)..setUint64(0, value);
  return data.buffer.asUint8List(8 - length);
}
