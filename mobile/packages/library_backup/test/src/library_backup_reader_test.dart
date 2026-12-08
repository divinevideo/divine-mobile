import 'dart:convert';
import 'dart:typed_data';

import 'package:library_backup/library_backup.dart';
import 'package:library_backup/src/backup_stream_cipher.dart'
    show backupTagLength;
import 'package:test/test.dart';

import '../helpers/archive_fixtures.dart';

Matcher _corrupted(String message) => throwsA(
  isA<CorruptedLibraryBackupException>().having(
    (e) => e.message,
    'message',
    contains(message),
  ),
);

/// An archive of one JSON record, one file spanning several chunks and one
/// empty file.
Future<Uint8List> _sampleArchive() => writeArchive((writer) async {
  await writer.addJson({'kind': 'summary', 'clips': 1});
  await writer.addFile(
    'clips/a.mp4',
    300,
    streamOf(List<int>.generate(300, (i) => i % 251), size: 37),
  );
  await writer.addFile('clips/empty.json', 0, const Stream.empty());
});

Uint8List _flip(Uint8List bytes, int index) =>
    Uint8List.fromList(bytes)..[index] ^= 0x01;

void main() {
  group(LibraryBackupReader, () {
    group('round trip', () {
      test('reads every record in stored order', () async {
        final read = await readArchive(await _sampleArchive());

        expect(read.header.belongsTo(testOwner), isTrue);
        expect(read.header.createdAt, equals(DateTime.utc(2026, 12, 7, 10)));
        expect(read.count, equals(3));
        expect(read.records, hasLength(3));
        expect(read.records[0], equals({'kind': 'summary', 'clips': 1}));
        final file = read.records[1] as ReadFile;
        expect(file.path, equals('clips/a.mp4'));
        expect(file.size, equals(300));
        expect(file.bytes, equals(List<int>.generate(300, (i) => i % 251)));
        final empty = read.records[2] as ReadFile;
        expect(empty.path, equals('clips/empty.json'));
        expect(empty.bytes, isEmpty);
      });

      test('reads a source that arrives in small pieces', () async {
        final archive = await _sampleArchive();

        for (final pieceSize in [1, 7, testChunkSize + backupTagLength]) {
          final read = await readArchive(archive, pieceSize: pieceSize);
          expect(read.count, equals(3), reason: '$pieceSize');
        }
      });

      test('reads an archive with no records', () async {
        final read = await readArchive(await writeArchive((_) async {}));

        expect(read.count, equals(0));
        expect(read.records, isEmpty);
      });

      test('reads plaintext that ends exactly on a chunk boundary', () async {
        // 12 bytes of file frame, the file, and 9 bytes of end record.
        const size = 2 * testChunkSize - 12 - 9;
        final archive = await writeArchive(
          (writer) => writer.addFile(
            'a',
            size,
            Stream.value(List<int>.filled(size, 5)),
          ),
        );

        expect(
          archive.length - encryptedStart(archive),
          equals(2 * (testChunkSize + backupTagLength)),
        );
        final read = await readArchive(archive);
        expect((read.records.single as ReadFile).bytes, hasLength(size));
      });

      test('reads plaintext one byte past a chunk boundary', () async {
        const size = 2 * testChunkSize - 12 - 9 + 1;
        final archive = await writeArchive(
          (writer) => writer.addFile(
            'a',
            size,
            Stream.value(List<int>.filled(size, 5)),
          ),
        );

        final read = await readArchive(archive);
        expect((read.records.single as ReadFile).bytes, hasLength(size));
      });

      test('reads an archive written with the default chunk size', () async {
        final archive = await writeArchive(
          (writer) => writer.addJson({'a': 1}),
          chunkSize: defaultBackupChunkSize,
        );

        expect(
          (await readArchive(archive)).records,
          equals([
            {'a': 1},
          ]),
        );
      });
    });

    group('file visitor', () {
      test('skips a file the visitor does not read', () async {
        final reader = LibraryBackupReader(streamOf(await _sampleArchive()));
        final header = await reader.readHeader();
        final paths = <String>[];
        final json = <Map<String, dynamic>>[];

        final count = await reader.readContents(
          key: fakeUnwrapKey(header),
          onJson: (record) async => json.add(record),
          onFile: (path, size, bytes) async => paths.add(path),
        );

        expect(count, equals(3));
        expect(json, hasLength(1));
        expect(paths, equals(['clips/a.mp4', 'clips/empty.json']));
      });

      test('skips the rest of a file the visitor stops reading', () async {
        final archive = await writeArchive((writer) async {
          await writer.addFile(
            'a.mp4',
            200,
            Stream.value(List<int>.filled(200, 1)),
          );
          await writer.addJson({'after': true});
        });
        final reader = LibraryBackupReader(streamOf(archive));
        final header = await reader.readHeader();
        final json = <Map<String, dynamic>>[];

        await reader.readContents(
          key: fakeUnwrapKey(header),
          onJson: (record) async => json.add(record),
          onFile: (path, size, bytes) async => bytes.first,
        );

        expect(
          json,
          equals([
            {'after': true},
          ]),
        );
      });
    });

    group('readHeader', () {
      test('rejects a file that is not a backup', () {
        expect(
          readArchive(utf8.encode('DVD1 a draft transfer, not a backup')),
          throwsA(isA<NotALibraryBackupException>()),
        );
      });

      test('rejects a header that is cut off', () async {
        final archive = await _sampleArchive();

        expect(
          readArchive(archive.sublist(0, backupPreambleLength + 3)),
          throwsA(
            isA<NotALibraryBackupException>().having(
              (e) => e.message,
              'message',
              contains('cut off'),
            ),
          ),
        );
      });

      test('rejects a newer format before asking for a key', () {
        final header = LibraryBackupHeader(
          createdAt: DateTime.utc(2026),
          appVersion: '9.0.0',
          ownerPubkey: testOwner,
          ownerSalt: testOwnerSalt,
          wrappedKey: 'w',
          chunkSize: testChunkSize,
          noncePrefix: List<int>.filled(backupNoncePrefixLength, 0),
          version: libraryBackupFormatVersion + 1,
        );

        expect(
          LibraryBackupReader(Stream.value(header.encode())).readHeader(),
          throwsA(isA<UnsupportedLibraryBackupException>()),
        );
      });
    });

    group('readContents', () {
      test('requires the header first', () {
        expect(
          LibraryBackupReader(const Stream.empty()).readContents(
            key: base64Encode(craftedKey),
            onJson: (_) async {},
            onFile: (_, _, _) async {},
          ),
          throwsStateError,
        );
      });

      test('rejects a key that is not base64 of 32 bytes', () async {
        final archive = await _sampleArchive();

        await expectLater(
          readArchive(archive, key: '!!!'),
          _corrupted('not base64'),
        );
        await expectLater(
          readArchive(archive, key: base64Encode(const [1, 2, 3])),
          _corrupted('wrong length'),
        );
      });

      test('rejects the wrong key', () async {
        expect(
          readArchive(
            await _sampleArchive(),
            key: base64Encode(List<int>.filled(backupKeyLength, 7)),
          ),
          _corrupted('authentication'),
        );
      });

      test('rejects a changed header', () async {
        final archive = await _sampleArchive();
        final json = utf8.decode(
          archive.sublist(backupPreambleLength, encryptedStart(archive)),
        );
        final edited = utf8.encode(json.replaceFirst('1.2.3', '1.2.4'));
        final tampered = Uint8List.fromList([
          ...archive.sublist(0, backupPreambleLength),
          ...edited,
          ...archive.sublist(encryptedStart(archive)),
        ]);

        expect(readArchive(tampered), _corrupted('authentication'));
      });

      test('rejects a changed byte anywhere in the encrypted part', () async {
        final archive = await _sampleArchive();
        final start = encryptedStart(archive);

        for (final index in [start, start + 70, archive.length - 1]) {
          await expectLater(
            readArchive(_flip(archive, index)),
            _corrupted('authentication'),
            reason: '$index',
          );
        }
      });

      test('rejects chunks in another order', () async {
        final archive = await _sampleArchive();
        final start = encryptedStart(archive);
        const sealed = testChunkSize + backupTagLength;
        final swapped = Uint8List.fromList([
          ...archive.sublist(0, start),
          ...archive.sublist(start + sealed, start + 2 * sealed),
          ...archive.sublist(start, start + sealed),
          ...archive.sublist(start + 2 * sealed),
        ]);

        expect(readArchive(swapped), _corrupted('authentication'));
      });

      test('rejects an archive cut at a chunk boundary', () async {
        final archive = await _sampleArchive();
        const sealed = testChunkSize + backupTagLength;

        expect(
          readArchive(archive.sublist(0, encryptedStart(archive) + 2 * sealed)),
          _corrupted('authentication'),
        );
      });

      test('rejects an archive cut inside a chunk', () async {
        final archive = await _sampleArchive();

        await expectLater(
          readArchive(archive.sublist(0, archive.length - 5)),
          _corrupted('authentication'),
        );
        await expectLater(
          readArchive(
            archive.sublist(0, encryptedStart(archive) + backupTagLength - 1),
          ),
          _corrupted('mid-chunk'),
        );
      });

      test('rejects data appended after the last chunk', () async {
        final archive = await _sampleArchive();

        expect(
          readArchive([...archive, 0, 1, 2]),
          _corrupted('authentication'),
        );
      });
    });

    group('records', () {
      test('rejects an unknown record type', () async {
        expect(
          readSealed(await sealPlaintext(const [0x07])),
          _corrupted('type'),
        );
      });

      test('rejects a record that is cut off', () async {
        expect(
          readSealed(await sealPlaintext(const [0x01, 0, 0])),
          _corrupted('cut off'),
        );
        expect(
          readSealed(await sealPlaintext(const [])),
          _corrupted('cut off'),
        );
      });

      test('rejects a JSON record larger than the limit', () async {
        expect(
          readSealed(
            await sealPlaintext([
              0x01,
              ...u64(maxBackupJsonRecordBytes + 1).sublist(4),
            ]),
          ),
          _corrupted('too large'),
        );
      });

      test('rejects a JSON record that is not an object', () async {
        for (final body in [
          utf8.encode('[1, 2]'),
          utf8.encode('{"a":'),
          const [0xFF, 0xFE],
        ]) {
          await expectLater(
            readSealed(await sealPlaintext(jsonRecordBytes(body))),
            _corrupted('not a JSON object'),
          );
        }
      });

      test('rejects a file path that is not UTF-8', () async {
        expect(
          readSealed(
            await sealPlaintext(fileRecordBytes(const [0xFF], u64(0), [])),
          ),
          _corrupted('not UTF-8'),
        );
      });

      test(
        'rejects a file path that could leave the restore directory',
        () async {
          expect(
            readSealed(
              await sealPlaintext(
                fileRecordBytes(utf8.encode('../evil'), u64(0), []),
              ),
            ),
            _corrupted('not allowed'),
          );
        },
      );

      test('rejects a file size out of range', () async {
        for (final size in [
          u64(maxBackupFileBytes + 1),
          [0x80, 0, 0, 0, 0, 0, 0, 0],
        ]) {
          await expectLater(
            readSealed(
              await sealPlaintext(fileRecordBytes(utf8.encode('a'), size, [])),
            ),
            _corrupted('too large'),
          );
        }
      });

      test('rejects a file that ends before its size', () async {
        final archive = await sealPlaintext(
          fileRecordBytes(utf8.encode('a'), u64(10), const [1, 2, 3]),
        );

        await expectLater(readSealed(archive), _corrupted('file is cut off'));

        final reader = LibraryBackupReader(Stream.value(archive));
        await reader.readHeader();
        await expectLater(
          reader.readContents(
            key: base64Encode(craftedKey),
            onJson: (_) async {},
            onFile: (_, _, _) async {},
          ),
          _corrupted('file is cut off'),
        );
      });

      test('rejects an end record with another count', () async {
        expect(
          readSealed(
            await sealPlaintext([
              ...jsonRecordBytes(utf8.encode('{}')),
              ...endRecordBytes(2),
            ]),
          ),
          _corrupted('count'),
        );
      });

      test('rejects data after the end record', () async {
        expect(
          readSealed(await sealPlaintext([...endRecordBytes(0), 0x01])),
          _corrupted('after the end'),
        );
      });
    });
  });
}
