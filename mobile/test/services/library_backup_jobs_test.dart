// ABOUTME: Tests running a library backup and restore on a background isolate:
// ABOUTME: the round trip, progress, errors crossing isolates, and cancelling.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:library_backup/library_backup.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/services/library_backup_files.dart';
import 'package:openvine/services/library_backup_jobs.dart';
import 'package:path/path.dart' as p;

import '../helpers/test_pubkeys.dart';

final _key = LibraryBackupKey(
  bytes: List<int>.generate(backupKeyLength, (i) => 255 - i),
  wrapped: 'wrapped',
);

void main() {
  group(LibraryBackupJobs, () {
    late Directory dir;
    late String documents;
    late LibraryBackupFileLocation archive;
    const jobs = LibraryBackupJobs();

    setUp(() {
      dir = Directory.systemTemp.createTempSync('backup_jobs_');
      documents = p.join(dir.path, 'documents');
      Directory(documents).createSync();
      archive = LibraryBackupFileLocation(p.join(dir.path, 'backup'));
      File(archive.path).createSync();
    });

    tearDown(() => dir.deleteSync(recursive: true));

    LibraryBackupContents contentsWith(int size) {
      final file = File(p.join(dir.path, 'source.mp4'))
        ..writeAsBytesSync(List<int>.generate(size, (i) => i % 256));
      return LibraryBackupContents(
        records: [
          {
            LibraryBackupRecord.type: LibraryBackupRecord.summaryType,
            LibraryBackupRecord.totalBytes: size,
          },
        ],
        files: [
          LibraryBackupFile(
            archivePath: 'clip.mp4',
            localPath: file.path,
            size: size,
          ),
        ],
        clipCount: 1,
        draftCount: 0,
      );
    }

    test('writes and stages a backup on another isolate', () async {
      final writeProgress = <int>[];
      await jobs
          .write(
            contents: contentsWith(2 * LibraryBackupJobs.progressStepBytes),
            location: archive,
            ownerPubkey: testPubkeyFromSeed(3),
            appVersion: '1.0.0',
            key: _key,
            onProgress: (done, _) => writeProgress.add(done),
          )
          .result;

      final stageProgress = <(int, int)>[];
      final staged = await jobs
          .stage(
            location: archive,
            key: base64Encode(_key.bytes),
            documentsPath: documents,
            stagingPath: p.join(documents, '.staging'),
            onProgress: (done, total) => stageProgress.add((done, total)),
          )
          .result;

      expect(staged.files, equals({'clip.mp4': StagedFileState.added}));
      expect(
        File(p.join(staged.stagingPath, 'clip.mp4')).readAsBytesSync(),
        equals(File(p.join(dir.path, 'source.mp4')).readAsBytesSync()),
      );
      expect(
        writeProgress.last,
        equals(2 * LibraryBackupJobs.progressStepBytes),
      );
      expect(writeProgress.length, lessThanOrEqualTo(4));
      expect(
        stageProgress.last,
        equals((
          2 * LibraryBackupJobs.progressStepBytes,
          2 * LibraryBackupJobs.progressStepBytes,
        )),
      );
    });

    test('passes the error of a failed job on', () async {
      await jobs
          .write(
            contents: contentsWith(10),
            location: archive,
            ownerPubkey: testPubkeyFromSeed(3),
            appVersion: '1.0.0',
            key: _key,
          )
          .result;

      expect(
        jobs
            .stage(
              location: archive,
              key: base64Encode(List<int>.filled(backupKeyLength, 1)),
              documentsPath: documents,
              stagingPath: p.join(documents, '.staging'),
            )
            .result,
        throwsA(isA<CorruptedLibraryBackupException>()),
      );
    });

    test('names an error that cannot cross isolates', () {
      expect(
        LibraryBackupJobs.runInWorker<void>(
          (_) async => throw _Unsendable(ReceivePort()..close()),
        ).result,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('_Unsendable'),
          ),
        ),
      );
    });

    test('stops a job that is cancelled', () async {
      final job = LibraryBackupJobs.runInWorker<void>(
        (_) => Completer<void>().future,
      )..cancel();

      await expectLater(
        job.result,
        throwsA(isA<LibraryBackupCancelledException>()),
      );
    });

    test('stops a job cancelled after it started', () async {
      final started = Completer<void>();
      final job = LibraryBackupJobs.runInWorker<void>(
        (report) async {
          report(0, 1);
          await Completer<void>().future;
        },
        onProgress: (_, _) => started.complete(),
      );
      await started.future;

      job.cancel();

      await expectLater(
        job.result,
        throwsA(isA<LibraryBackupCancelledException>()),
      );
    });
  });
}

class _Unsendable implements Exception {
  _Unsendable(this.port);

  final ReceivePort port;
}
