import 'dart:convert';
import 'dart:typed_data';

import 'package:library_backup/library_backup.dart';
import 'package:test/test.dart';

import '../helpers/archive_fixtures.dart';

Future<LibraryBackupWriter> _start({
  BytesBuilder? out,
  int chunkSize = testChunkSize,
}) async => LibraryBackupWriter.start(
  sink: (bytes) async => (out ?? BytesBuilder()).add(bytes),
  ownerPubkey: testOwner,
  appVersion: '1.2.3',
  key: await LibraryBackupKey.generate(fakeWrapKey),
  chunkSize: chunkSize,
);

void main() {
  group(LibraryBackupWriter, () {
    group('start', () {
      test('rejects a chunk size the reader would refuse', () {
        expect(
          () => _start(chunkSize: minBackupChunkSize - 1),
          throwsRangeError,
        );
        expect(
          () => _start(chunkSize: maxBackupChunkSize + 1),
          throwsRangeError,
        );
      });

      test('stores only the wrapped form of a fresh random key', () async {
        final first = BytesBuilder();
        final second = BytesBuilder();
        await _start(out: first);
        await _start(out: second);

        final archive = first.takeBytes();
        final header = LibraryBackupHeader.parse(
          archive.sublist(0, backupPreambleLength),
          archive.sublist(backupPreambleLength),
        );
        final key = base64Decode(fakeUnwrapKey(header));

        expect(header.belongsTo(testOwner), isTrue);
        expect(header.appVersion, equals('1.2.3'));
        expect(key, hasLength(backupKeyLength));
        expect(archive, isNot(containsAllInOrder(key)));
        expect(second.takeBytes(), isNot(equals(archive)));
      });

      test('names the owner only by a hash with a fresh salt', () async {
        final first = BytesBuilder();
        final second = BytesBuilder();
        await _start(out: first);
        await _start(out: second);

        LibraryBackupHeader parse(Uint8List archive) =>
            LibraryBackupHeader.parse(
              archive.sublist(0, backupPreambleLength),
              archive.sublist(backupPreambleLength),
            );
        final firstArchive = first.takeBytes();
        final firstHeader = parse(firstArchive);
        final secondHeader = parse(second.takeBytes());

        expect(
          utf8.decode(firstArchive, allowMalformed: true),
          isNot(contains(testOwner)),
        );
        expect(firstHeader.belongsTo(testOwner), isTrue);
        expect(secondHeader.belongsTo(testOwner), isTrue);
        expect(firstHeader.ownerHash, isNot(equals(secondHeader.ownerHash)));
      });
    });

    group('addJson', () {
      test('rejects a record larger than a reader accepts', () async {
        final writer = await _start();

        expect(
          () => writer.addJson({'a': 'x' * maxBackupJsonRecordBytes}),
          throwsArgumentError,
        );
      });
    });

    group('addFile', () {
      test('rejects a path that could leave the restore directory', () async {
        final writer = await _start();

        expect(
          () => writer.addFile('../a.mp4', 0, const Stream.empty()),
          throwsArgumentError,
        );
      });

      test('rejects a size out of range', () async {
        final writer = await _start();

        expect(
          () => writer.addFile('a.mp4', -1, const Stream.empty()),
          throwsRangeError,
        );
        expect(
          () => writer.addFile(
            'a.mp4',
            maxBackupFileBytes + 1,
            const Stream.empty(),
          ),
          throwsRangeError,
        );
      });

      test('fails when the file grows while it is copied', () async {
        final writer = await _start();

        expect(
          () => writer.addFile('a.mp4', 2, Stream.value(const [1, 2, 3])),
          throwsA(
            isA<BackupSourceChangedException>().having(
              (e) => e.path,
              'path',
              'a.mp4',
            ),
          ),
        );
      });

      test('fails when the file shrinks while it is copied', () async {
        final writer = await _start();

        expect(
          () => writer.addFile('a.mp4', 4, Stream.value(const [1, 2, 3])),
          throwsA(isA<BackupSourceChangedException>()),
        );
      });
    });
  });
}
