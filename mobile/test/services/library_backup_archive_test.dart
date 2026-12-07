// ABOUTME: Tests writing a library backup to a file and staging it again:
// ABOUTME: file states, progress, the header, and changed or wrong inputs.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:library_backup/library_backup.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/services/library_backup_archive.dart';
import 'package:path/path.dart' as p;

import '../helpers/test_pubkeys.dart';

final String _owner = testPubkeyFromSeed(2);

final _key = LibraryBackupKey(
  bytes: List<int>.generate(backupKeyLength, (i) => i),
  wrapped: 'wrapped',
);

void main() {
  group(LibraryBackupArchive, () {
    late Directory source;
    late Directory target;
    late Directory scratch;
    late String archive;

    File writeSource(String path, List<int> bytes) =>
        File(p.join(source.path, path))
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes);

    LibraryBackupFile entry(String path) {
      final file = File(p.join(source.path, path));
      return LibraryBackupFile(
        archivePath: path,
        localPath: file.path,
        size: file.lengthSync(),
      );
    }

    LibraryBackupContents contentsOf(List<String> paths) =>
        LibraryBackupContents(
          records: [
            {
              LibraryBackupRecord.type: LibraryBackupRecord.summaryType,
              LibraryBackupRecord.totalBytes: paths
                  .map((path) => entry(path).size)
                  .fold<int>(0, (sum, size) => sum + size),
            },
            {
              LibraryBackupRecord.type: LibraryBackupRecord.clipType,
              LibraryBackupRecord.files: paths,
            },
          ],
          files: [for (final path in paths) entry(path)],
          clipCount: 1,
          draftCount: 0,
        );

    Future<void> write(
      LibraryBackupContents contents, {
      LibraryBackupProgress? onProgress,
    }) async {
      final output = File(archive).openWrite();
      try {
        await LibraryBackupArchive.write(
          contents: contents,
          sink: (bytes) async => output.add(bytes),
          ownerPubkey: _owner,
          appVersion: '2.0.0',
          key: _key,
          onProgress: onProgress,
          chunkSize: 256,
        );
      } finally {
        await output.close();
      }
    }

    Future<StagedLibraryBackup> stage({
      String? key,
      LibraryBackupProgress? onProgress,
    }) => LibraryBackupArchive.stage(
      source: File(archive).openRead(),
      key: key ?? base64Encode(_key.bytes),
      documentsPath: target.path,
      stagingPath: p.join(target.path, '.staging'),
      onProgress: onProgress,
    );

    setUp(() {
      source = Directory.systemTemp.createTempSync('archive_source_');
      target = Directory.systemTemp.createTempSync('archive_target_');
      scratch = Directory.systemTemp.createTempSync('archive_scratch_');
      archive = p.join(scratch.path, 'library.divinebackup');
    });

    tearDown(() {
      for (final dir in [source, target, scratch]) {
        dir.deleteSync(recursive: true);
      }
    });

    group('write', () {
      test('stores a header naming the owner', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        await write(contentsOf(['a.mp4']));

        final header = await LibraryBackupArchive.readHeader(
          File(archive).openRead(),
        );

        expect(header.ownerPubkey, equals(_owner));
        expect(header.wrappedKey, equals('wrapped'));
        expect(header.appVersion, equals('2.0.0'));
      });

      test('reports progress up to every byte of file content', () async {
        writeSource('a.mp4', List<int>.filled(3000, 1));
        writeSource('b.jpg', List<int>.filled(500, 2));
        final reports = <int>[];

        await write(
          contentsOf(['a.mp4', 'b.jpg']),
          onProgress: (done, total) {
            expect(total, equals(3500));
            reports.add(done);
          },
        );

        expect(reports.last, equals(3500));
        expect(reports, orderedEquals([...reports]..sort()));
      });

      test('fails when a file changed since it was collected', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        final contents = contentsOf(['a.mp4']);
        writeSource('a.mp4', const [1, 2, 3, 4]);

        expect(
          write(contents),
          throwsA(isA<BackupSourceChangedException>()),
        );
      });
    });

    group('stage', () {
      test('stages new files and reports their records', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        writeSource('library_audio_imports/x/t.m4a', const [4, 5]);
        await write(contentsOf(['a.mp4', 'library_audio_imports/x/t.m4a']));
        final reports = <(int, int)>[];

        final staged = await stage(
          onProgress: (done, total) => reports.add((done, total)),
        );

        expect(staged.records, hasLength(2));
        expect(
          staged.files,
          equals({
            'a.mp4': StagedFileState.added,
            'library_audio_imports/x/t.m4a': StagedFileState.added,
          }),
        );
        expect(
          File(
            p.join(staged.stagingPath, 'library_audio_imports/x/t.m4a'),
          ).readAsBytesSync(),
          equals(const [4, 5]),
        );
        expect(reports.last, equals((5, 5)));
        expect(File(p.join(target.path, 'a.mp4')).existsSync(), isFalse);
      });

      test('drops a copy of a file that is already in place', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        await write(contentsOf(['a.mp4']));
        File(p.join(target.path, 'a.mp4')).writeAsBytesSync(const [1, 2, 3]);

        final staged = await stage();

        expect(staged.files['a.mp4'], equals(StagedFileState.alreadyPresent));
        expect(
          File(p.join(staged.stagingPath, 'a.mp4')).existsSync(),
          isFalse,
        );
      });

      test('marks a file that differs from the one in place', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        writeSource('b.mp4', const [1, 2, 3]);
        await write(contentsOf(['a.mp4', 'b.mp4']));
        File(p.join(target.path, 'a.mp4')).writeAsBytesSync(const [1, 2]);
        File(p.join(target.path, 'b.mp4')).writeAsBytesSync(const [3, 2, 1]);

        final staged = await stage();

        expect(staged.files['a.mp4'], equals(StagedFileState.conflicting));
        expect(staged.files['b.mp4'], equals(StagedFileState.conflicting));
        expect(
          File(p.join(target.path, 'a.mp4')).readAsBytesSync(),
          equals(const [1, 2]),
        );
      });

      test('marks a directory in the file place as a conflict', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        await write(contentsOf(['a.mp4']));
        Directory(p.join(target.path, 'a.mp4')).createSync();

        expect(
          (await stage()).files['a.mp4'],
          equals(StagedFileState.conflicting),
        );
      });

      test('rejects the wrong key', () async {
        writeSource('a.mp4', const [1, 2, 3]);
        await write(contentsOf(['a.mp4']));

        expect(
          stage(key: base64Encode(List<int>.filled(backupKeyLength, 9))),
          throwsA(isA<CorruptedLibraryBackupException>()),
        );
      });

      test('rejects a backup that was cut short', () async {
        writeSource('a.mp4', List<int>.filled(2000, 7));
        await write(contentsOf(['a.mp4']));
        final bytes = File(archive).readAsBytesSync();
        File(archive).writeAsBytesSync(bytes.sublist(0, bytes.length - 300));

        expect(stage(), throwsA(isA<CorruptedLibraryBackupException>()));
      });
    });
  });
}
