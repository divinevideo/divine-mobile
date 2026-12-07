import 'dart:async';

import 'package:async/async.dart';
import 'package:cryptography/cryptography.dart';
import 'package:library_backup/library_backup.dart';
import 'package:library_backup/src/backup_stream_cipher.dart';
import 'package:test/test.dart';

import '../helpers/archive_fixtures.dart';

BackupChunkEncryptor _encryptor(List<List<int>> output) => BackupChunkEncryptor(
  key: SecretKey(craftedKey),
  noncePrefix: List<int>.filled(backupNoncePrefixLength, 1),
  associatedData: const [1, 2, 3],
  chunkSize: testChunkSize,
  output: (chunk) async => output.add(chunk),
);

void main() {
  group('backupChunkNonce', () {
    test('is the prefix, the big-endian index and the last flag', () {
      final nonce = backupChunkNonce(
        const [1, 2, 3, 4, 5, 6, 7],
        0x01020304,
        last: true,
      );

      expect(
        nonce,
        equals(const [1, 2, 3, 4, 5, 6, 7, 1, 2, 3, 4, 1]),
      );
      expect(
        backupChunkNonce(const [1, 2, 3, 4, 5, 6, 7], 0, last: false).last,
        equals(0),
      );
    });

    test('rejects an index outside u32', () {
      const prefix = [1, 2, 3, 4, 5, 6, 7];

      expect(
        () => backupChunkNonce(prefix, -1, last: false),
        throwsRangeError,
      );
      expect(
        () => backupChunkNonce(prefix, 0x100000000, last: false),
        throwsRangeError,
      );
    });
  });

  group(BackupChunkEncryptor, () {
    test('holds a full chunk back until more plaintext follows', () async {
      final output = <List<int>>[];
      final encryptor = _encryptor(output);

      await encryptor.add(List<int>.filled(testChunkSize, 0));
      expect(output, isEmpty);

      await encryptor.add(const [1]);
      expect(output.single, hasLength(testChunkSize + backupTagLength));

      await encryptor.close();
      expect(output.last, hasLength(1 + backupTagLength));
    });

    test('seals plaintext ending on a boundary as a full last chunk', () async {
      final output = <List<int>>[];
      final encryptor = _encryptor(output);

      await encryptor.add(List<int>.filled(testChunkSize, 0));
      await encryptor.close();

      expect(output.single, hasLength(testChunkSize + backupTagLength));
    });

    test('seals an empty last chunk when nothing was added', () async {
      final output = <List<int>>[];
      await _encryptor(output).close();

      expect(output.single, hasLength(backupTagLength));
    });

    test('refuses plaintext or a second close once closed', () async {
      final encryptor = _encryptor([]);
      await encryptor.close();

      expect(() => encryptor.add(const [1]), throwsStateError);
      expect(encryptor.close, throwsStateError);
    });
  });

  group('decryptBackupChunks', () {
    test('rejects a chunk shorter than its tag', () async {
      final archive = await sealPlaintext(const [1, 2, 3]);
      final header = LibraryBackupHeader.parse(
        archive.sublist(0, backupPreambleLength),
        archive.sublist(backupPreambleLength, encryptedStart(archive)),
      );
      final cut = archive.sublist(
        encryptedStart(archive),
        encryptedStart(archive) + backupTagLength - 1,
      );

      expect(
        decryptBackupChunks(
          source: ChunkedStreamReader(Stream.value(cut)),
          key: SecretKey(craftedKey),
          header: header,
        ).drain<void>(),
        throwsA(
          isA<CorruptedLibraryBackupException>().having(
            (e) => e.message,
            'message',
            contains('mid-chunk'),
          ),
        ),
      );
    });
  });
}
