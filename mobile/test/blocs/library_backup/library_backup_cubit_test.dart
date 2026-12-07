// ABOUTME: Tests the library backup cubit: the backup and restore flows, the
// ABOUTME: progress it reports, cancelling, and how each failure is named.

import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_backup/library_backup.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/library_backup/library_backup_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/library_backup_archive.dart';
import 'package:openvine/services/library_backup_files.dart';
import 'package:openvine/services/library_backup_jobs.dart';
import 'package:openvine/services/library_backup_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/test_pubkeys.dart';

class _MockService extends Mock implements LibraryBackupService {}

class _MockFiles extends Mock implements LibraryBackupFiles {}

class _MockJobs extends Mock implements LibraryBackupJobs {}

class _FakeJob<T> implements LibraryBackupJob<T> {
  _FakeJob(this.result);

  @override
  final Future<T> result;

  bool cancelled = false;

  @override
  void cancel() => cancelled = true;
}

final String _owner = testPubkeyFromSeed(4);
const _export = LibraryBackupDocumentLocation('content://docs/new');
const _import = LibraryBackupDocumentLocation('content://docs/old');
final _key = LibraryBackupKey(
  bytes: List<int>.filled(backupKeyLength, 1),
  wrapped: 'wrapped',
);

LibraryBackupContents _contents({int clips = 2}) => LibraryBackupContents(
  records: const [],
  files: [
    if (clips > 0)
      const LibraryBackupFile(
        archivePath: 'a.mp4',
        localPath: '/docs/a.mp4',
        size: 100,
      ),
  ],
  clipCount: clips,
  draftCount: 1,
);

LibraryBackupCollection _collection({
  int clips = 2,
  List<LibraryBackupLeftOutClip> leftOut = const [],
}) => LibraryBackupCollection(
  contents: _contents(clips: clips),
  leftOut: leftOut,
);

final _unsigned = LibraryBackupLeftOutClip(
  DivineVideoClip(
    id: 'unsigned',
    video: EditorVideo.file('/docs/unsigned.mp4'),
    duration: const Duration(seconds: 3),
    recordedAt: DateTime.utc(2026, 12, 7),
    targetAspectRatio: .vertical,
    originalAspectRatio: 9 / 16,
  ),
  LibraryBackupLeftOutReason.signingUnavailable,
);

final _foreignDraft = LibraryBackupLeftOutDraft(
  DivineVideoDraft.create(
    id: 'foreign',
    clips: [_unsigned.clip],
    title: 'Foreign',
    description: '',
    hashtags: const {},
    selectedApproach: 'native',
  ),
  LibraryBackupLeftOutReason.noProof,
);

const _staged = StagedLibraryBackup(
  stagingPath: '/docs/.library_restore_x',
  records: [],
  files: {},
);

const _result = LibraryRestoreResult(restoredClips: 3, alreadyPresent: 1);

LibraryBackupHeader _header() => LibraryBackupHeader(
  createdAt: DateTime.utc(2026, 12, 7),
  appVersion: '1.0.0',
  ownerPubkey: _owner,
  ownerSalt: List<int>.filled(backupOwnerSaltLength, 1),
  wrappedKey: 'wrapped',
  chunkSize: defaultBackupChunkSize,
  noncePrefix: List<int>.filled(backupNoncePrefixLength, 0),
);

void main() {
  setUpAll(() {
    registerFallbackValue(_export);
    registerFallbackValue(_contents());
    registerFallbackValue(_key);
    registerFallbackValue(_header());
    registerFallbackValue(_staged);
  });

  group(LibraryBackupCubit, () {
    late _MockService service;
    late _MockFiles files;
    late _MockJobs jobs;

    LibraryBackupCubit build() => LibraryBackupCubit(
      service: service,
      appVersion: '1.0.0',
      files: files,
      jobs: jobs,
      now: () => DateTime(2026, 12, 7, 15),
    );

    /// Answers the write with a job that runs [work] once it started.
    void stubWrite(Future<void> Function(LibraryBackupProgress report) work) {
      when(
        () => jobs.write(
          contents: any(named: 'contents'),
          location: any(named: 'location'),
          ownerPubkey: any(named: 'ownerPubkey'),
          appVersion: any(named: 'appVersion'),
          key: any(named: 'key'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((call) {
        final report =
            call.namedArguments[#onProgress]! as LibraryBackupProgress;
        return _FakeJob<void>(Future(() => work(report)));
      });
    }

    /// Answers the stage with a job that runs [work] once it started.
    void stubStage(
      Future<StagedLibraryBackup> Function(LibraryBackupProgress report) work,
    ) {
      when(
        () => jobs.stage(
          location: any(named: 'location'),
          key: any(named: 'key'),
          documentsPath: any(named: 'documentsPath'),
          stagingPath: any(named: 'stagingPath'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((call) {
        final report =
            call.namedArguments[#onProgress]! as LibraryBackupProgress;
        return _FakeJob<StagedLibraryBackup>(Future(() => work(report)));
      });
    }

    setUp(() {
      service = _MockService();
      files = _MockFiles();
      jobs = _MockJobs();
    });

    /// A library to back up, its key, and a place the user picks to save it.
    void stubBackUpPath() {
      when(() => service.ownerPubkey).thenReturn(_owner);
      when(() => service.collect()).thenAnswer((_) async => _collection());
      when(() => service.newKey()).thenAnswer((_) async => _key);
      when(() => files.createExport(any())).thenAnswer((_) async => _export);
      when(() => files.finishExport(any())).thenAnswer((_) async => true);
      when(() => files.discardExport(any())).thenAnswer((_) async {});
    }

    /// A backup the user picks, whose key this account can unwrap.
    void stubRestorePath() {
      when(() => service.documentsPath).thenReturn('/docs');
      when(() => service.newStagingPath()).thenReturn(_staged.stagingPath);
      when(() => service.deleteStaleStaging()).thenAnswer((_) async {});
      when(() => service.unwrapKey(any())).thenAnswer((_) async => 'key');
      when(() => service.restore(any())).thenAnswer((_) async => _result);
      when(() => files.pickImport()).thenAnswer(
        (_) async => const LibraryBackupImportSource(
          location: _import,
          name: 'old.divinebackup',
        ),
      );
      when(
        () => files.openRead(any()),
      ).thenAnswer((_) => Stream.value(_header().encode()));
      when(() => files.releaseImport(any())).thenAnswer((_) async {});
    }

    group('backUp', () {
      setUp(stubBackUpPath);

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'writes the library and reports its progress until saved',
        setUp: () => stubWrite((report) async => report(40, 100)),
        build: build,
        act: (cubit) => cubit.backUp(),
        expect: () => const [
          LibraryBackupState(status: LibraryBackupStatus.preparing),
          LibraryBackupState(
            status: LibraryBackupStatus.writing,
            totalBytes: 100,
            clipCount: 2,
            draftCount: 1,
          ),
          LibraryBackupState(
            status: LibraryBackupStatus.writing,
            doneBytes: 40,
            totalBytes: 100,
            clipCount: 2,
            draftCount: 1,
          ),
          LibraryBackupState(
            status: LibraryBackupStatus.saved,
            doneBytes: 100,
            totalBytes: 100,
            clipCount: 2,
            draftCount: 1,
          ),
        ],
        verify: (_) {
          verify(
            () => files.createExport('divine-library-2026-12-07.divinebackup'),
          ).called(1);
          verify(
            () => jobs.write(
              contents: any(named: 'contents'),
              location: _export,
              ownerPubkey: _owner,
              appVersion: '1.0.0',
              key: _key,
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
          verify(() => files.finishExport(_export)).called(1);
          verifyNever(() => files.discardExport(any()));
        },
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'says so when there is nothing to back up',
        setUp: () =>
            when(
              () => service.collect(),
            ).thenAnswer(
              (_) async => LibraryBackupCollection(
                contents: _contents(clips: 0).copyWithNoDrafts(),
              ),
            ),
        build: build,
        act: (cubit) => cubit.backUp(),
        expect: () => const [
          LibraryBackupState(status: LibraryBackupStatus.preparing),
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.nothingToBackUp,
          ),
        ],
        verify: (_) => verifyNever(() => files.createExport(any())),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'stops to name the clips it leaves out before writing',
        setUp: () => when(
          () => service.collect(),
        ).thenAnswer((_) async => _collection(leftOut: [_unsigned])),
        build: build,
        act: (cubit) => cubit.backUp(),
        expect: () => [
          const LibraryBackupState(status: LibraryBackupStatus.preparing),
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            clipCount: 2,
            draftCount: 1,
            leftOut: [_unsigned],
            pendingContents: _contents(),
          ),
        ],
        verify: (_) {
          verifyNever(() => service.newKey());
          verifyNever(() => files.createExport(any()));
        },
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'stops to name the drafts it leaves out',
        setUp: () => when(() => service.collect()).thenAnswer(
          (_) async => LibraryBackupCollection(
            contents: _contents(),
            leftOutDrafts: [_foreignDraft],
          ),
        ),
        build: build,
        act: (cubit) => cubit.backUp(),
        skip: 1,
        expect: () => [
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            clipCount: 2,
            draftCount: 1,
            leftOutDrafts: [_foreignDraft],
            pendingContents: _contents(),
          ),
        ],
        verify: (_) => verifyNever(() => service.newKey()),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'names the left-out clips even when nothing else is left',
        setUp: () => when(() => service.collect()).thenAnswer(
          (_) async => LibraryBackupCollection(
            contents: _contents(clips: 0).copyWithNoDrafts(),
            leftOut: [_unsigned],
          ),
        ),
        build: build,
        act: (cubit) => cubit.backUp(),
        skip: 1,
        expect: () => [
          isA<LibraryBackupState>()
              .having((s) => s.status, 'status', LibraryBackupStatus.reviewing)
              .having((s) => s.leftOut, 'leftOut', [_unsigned]),
        ],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'goes back when the user picks no place to save',
        setUp: () =>
            when(() => files.createExport(any())).thenAnswer((_) async => null),
        build: build,
        act: (cubit) => cubit.backUp(),
        expect: () => const [
          LibraryBackupState(status: LibraryBackupStatus.preparing),
          LibraryBackupState(),
        ],
        verify: (_) => verifyNever(
          () => jobs.write(
            contents: any(named: 'contents'),
            location: any(named: 'location'),
            ownerPubkey: any(named: 'ownerPubkey'),
            appVersion: any(named: 'appVersion'),
            key: any(named: 'key'),
            onProgress: any(named: 'onProgress'),
          ),
        ),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'goes back when the user does not keep the written file',
        setUp: () {
          stubWrite((_) async {});
          when(() => files.finishExport(any())).thenAnswer((_) async => false);
        },
        build: build,
        act: (cubit) => cubit.backUp(),
        skip: 2,
        expect: () => const [LibraryBackupState()],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'reports a signer that does not wrap the key',
        setUp: () => when(
          () => service.newKey(),
        ).thenThrow(const LibraryBackupSignerException()),
        build: build,
        act: (cubit) => cubit.backUp(),
        skip: 1,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.signer,
          ),
        ],
        errors: () => [isA<LibraryBackupSignerException>()],
        verify: (_) => verifyNever(() => files.createExport(any())),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'deletes the unfinished file when writing fails',
        setUp: () =>
            stubWrite((_) async => throw const FileSystemException('full')),
        build: build,
        act: (cubit) => cubit.backUp(),
        skip: 2,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.storage,
          ),
        ],
        errors: () => [isA<FileSystemException>()],
        verify: (_) => verify(() => files.discardExport(_export)).called(1),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'reports a defect as reportable',
        setUp: () =>
            when(() => service.collect()).thenThrow(StateError('broken')),
        build: build,
        act: (cubit) => cubit.backUp(),
        skip: 1,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.unknown,
          ),
        ],
        errors: () => [
          isA<Reportable<Object>>().having(
            (error) => error.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
      );

      test('stops and deletes the file when cancelled', () async {
        final written = Completer<void>();
        late _FakeJob<void> job;
        when(
          () => jobs.write(
            contents: any(named: 'contents'),
            location: any(named: 'location'),
            ownerPubkey: any(named: 'ownerPubkey'),
            appVersion: any(named: 'appVersion'),
            key: any(named: 'key'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((_) => job = _FakeJob<void>(written.future));
        final cubit = build();

        final running = cubit.backUp();
        await pumpEventQueue();
        expect(cubit.state.status, equals(LibraryBackupStatus.writing));
        cubit.cancel();
        written.completeError(const LibraryBackupCancelledException());
        await running;

        expect(job.cancelled, isTrue);
        expect(cubit.state, equals(const LibraryBackupState()));
        verify(() => files.discardExport(_export)).called(1);
        await cubit.close();
      });

      test('ignores a second backup while one runs', () async {
        final written = Completer<void>();
        stubWrite((_) => written.future);
        final cubit = build();

        final running = cubit.backUp();
        await pumpEventQueue();
        await cubit.backUp();
        written.complete();
        await running;

        verify(() => service.collect()).called(1);
        await cubit.close();
      });
    });

    group('backUpRest', () {
      setUp(stubBackUpPath);

      LibraryBackupState reviewing({int clips = 2}) => LibraryBackupState(
        status: LibraryBackupStatus.reviewing,
        clipCount: clips,
        draftCount: clips > 0 ? 1 : 0,
        leftOut: [_unsigned],
        leftOutDrafts: [_foreignDraft],
        pendingContents: clips > 0
            ? _contents(clips: clips)
            : _contents(clips: 0).copyWithNoDrafts(),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'writes what was prepared and keeps naming what it left out',
        setUp: () => stubWrite((_) async {}),
        build: build,
        seed: reviewing,
        act: (cubit) => cubit.backUpRest(),
        expect: () => [
          reviewing().copyWith(status: LibraryBackupStatus.preparing),
          LibraryBackupState(
            status: LibraryBackupStatus.writing,
            totalBytes: 100,
            clipCount: 2,
            draftCount: 1,
            leftOut: [_unsigned],
            leftOutDrafts: [_foreignDraft],
          ),
          LibraryBackupState(
            status: LibraryBackupStatus.saved,
            doneBytes: 100,
            totalBytes: 100,
            clipCount: 2,
            draftCount: 1,
            leftOut: [_unsigned],
            leftOutDrafts: [_foreignDraft],
          ),
        ],
        verify: (_) {
          verifyNever(() => service.collect());
          verify(
            () => jobs.write(
              contents: _contents(),
              location: _export,
              ownerPubkey: _owner,
              appVersion: '1.0.0',
              key: _key,
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
        },
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'does nothing unless clips are being reviewed',
        build: build,
        act: (cubit) => cubit.backUpRest(),
        expect: () => const <LibraryBackupState>[],
        verify: (_) => verifyNever(() => service.newKey()),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'does nothing when every clip is left out',
        build: build,
        seed: () => reviewing(clips: 0),
        act: (cubit) => cubit.backUpRest(),
        expect: () => const <LibraryBackupState>[],
        verify: (_) => verifyNever(() => service.newKey()),
      );

      test('asks for a place only once on a second tap', () async {
        final picked = Completer<LibraryBackupLocation?>();
        when(() => files.createExport(any())).thenAnswer((_) => picked.future);
        when(
          () => service.collect(),
        ).thenAnswer((_) async => _collection(leftOut: [_unsigned]));
        final cubit = build();
        addTearDown(cubit.close);
        await cubit.backUp();

        final running = cubit.backUpRest();
        await pumpEventQueue();
        await cubit.backUpRest();
        picked.complete(null);
        await running;

        verify(() => files.createExport(any())).called(1);
      });
    });

    group('restore', () {
      setUp(stubRestorePath);

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'restores the picked backup and reports what it did',
        setUp: () => stubStage((report) async {
          report(30, 60);
          return _staged;
        }),
        build: build,
        act: (cubit) => cubit.restore(),
        expect: () => const [
          LibraryBackupState(status: LibraryBackupStatus.reading),
          LibraryBackupState(status: LibraryBackupStatus.restoring),
          LibraryBackupState(
            status: LibraryBackupStatus.restoring,
            doneBytes: 30,
            totalBytes: 60,
          ),
          LibraryBackupState(
            status: LibraryBackupStatus.restored,
            doneBytes: 30,
            totalBytes: 60,
            restoreResult: _result,
          ),
        ],
        verify: (_) {
          verify(
            () => jobs.stage(
              location: _import,
              key: 'key',
              documentsPath: '/docs',
              stagingPath: _staged.stagingPath,
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
          verify(() => service.restore(_staged)).called(1);
          verify(() => files.releaseImport(_import)).called(1);
        },
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'does nothing when the user picks no backup',
        setUp: () =>
            when(() => files.pickImport()).thenAnswer((_) async => null),
        build: build,
        act: (cubit) => cubit.restore(),
        expect: () => const <LibraryBackupState>[],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'reports a picker that cannot open',
        setUp: () => when(
          () => files.pickImport(),
        ).thenThrow(const LibraryBackupFilesException('NO_ACTIVITY')),
        build: build,
        act: (cubit) => cubit.restore(),
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.storage,
          ),
        ],
        errors: () => [isA<LibraryBackupFilesException>()],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'refuses a backup of another account',
        setUp: () => when(
          () => service.unwrapKey(any()),
        ).thenThrow(const LibraryBackupWrongAccountException()),
        build: build,
        act: (cubit) => cubit.restore(),
        skip: 1,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.wrongAccount,
          ),
        ],
        errors: () => [isA<LibraryBackupWrongAccountException>()],
        verify: (_) => verify(() => files.releaseImport(_import)).called(1),
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'refuses a file that is not a backup',
        setUp: () => when(
          () => files.openRead(any()),
        ).thenAnswer((_) => Stream.value('not a backup at all'.codeUnits)),
        build: build,
        act: (cubit) => cubit.restore(),
        skip: 1,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.notABackup,
          ),
        ],
        errors: () => [isA<NotALibraryBackupException>()],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'refuses a backup from a newer version',
        setUp: () => when(() => files.openRead(any())).thenAnswer(
          (_) => Stream.value(
            LibraryBackupHeader(
              createdAt: DateTime.utc(2026),
              appVersion: '9.0.0',
              ownerPubkey: _owner,
              ownerSalt: List<int>.filled(backupOwnerSaltLength, 1),
              wrappedKey: 'w',
              chunkSize: defaultBackupChunkSize,
              noncePrefix: List<int>.filled(backupNoncePrefixLength, 0),
              version: libraryBackupFormatVersion + 1,
            ).encode(),
          ),
        ),
        build: build,
        act: (cubit) => cubit.restore(),
        skip: 1,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.newerVersion,
          ),
        ],
        errors: () => [isA<UnsupportedLibraryBackupException>()],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'names a damaged backup and removes what it staged',
        setUp: () => stubStage(
          (_) async =>
              throw const CorruptedLibraryBackupException('chunk failed'),
        ),
        build: build,
        act: (cubit) => cubit.restore(),
        skip: 2,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.damaged,
          ),
        ],
        errors: () => [isA<CorruptedLibraryBackupException>()],
        verify: (_) {
          // Once before reading, once after the failure.
          verify(() => service.deleteStaleStaging()).called(2);
          verifyNever(() => service.restore(any()));
        },
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'names a restore that could not check credentials',
        setUp: () {
          stubStage((_) async => _staged);
          when(
            () => service.restore(any()),
          ).thenThrow(const LibraryBackupUncheckedException());
        },
        build: build,
        act: (cubit) => cubit.restore(),
        skip: 2,
        expect: () => const [
          LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.unchecked,
          ),
        ],
        errors: () => [isA<LibraryBackupUncheckedException>()],
        verify: (_) {
          verify(() => service.deleteStaleStaging()).called(2);
        },
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'goes back when cancelled',
        setUp: () => stubStage(
          (_) async => throw const LibraryBackupCancelledException(),
        ),
        build: build,
        act: (cubit) => cubit.restore(),
        skip: 2,
        expect: () => const [LibraryBackupState()],
        errors: () => <Object>[],
      );
    });

    group('dismiss', () {
      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'returns to the start after a failure',
        build: build,
        seed: () => const LibraryBackupState(
          status: LibraryBackupStatus.failed,
          failure: LibraryBackupFailure.damaged,
        ),
        act: (cubit) => cubit.dismiss(),
        expect: () => const [LibraryBackupState()],
      );

      blocTest<LibraryBackupCubit, LibraryBackupState>(
        'leaves a running step alone',
        build: build,
        seed: () =>
            const LibraryBackupState(status: LibraryBackupStatus.writing),
        act: (cubit) => cubit.dismiss(),
        expect: () => const <LibraryBackupState>[],
      );
    });

    group('keepScreenAwake', () {
      late List<bool> awake;

      LibraryBackupCubit buildAwake({Future<void> Function()? onCall}) =>
          LibraryBackupCubit(
            service: service,
            appVersion: '1.0.0',
            files: files,
            jobs: jobs,
            keepScreenAwake: ({required enabled}) async {
              awake.add(enabled);
              await onCall?.call();
            },
          );

      setUp(() {
        awake = [];
        stubBackUpPath();
        stubRestorePath();
      });

      test('holds the screen on while a backup is written', () async {
        late bool awakeWhileWriting;
        stubWrite((_) async => awakeWhileWriting = awake.last);
        final cubit = buildAwake();
        addTearDown(cubit.close);

        await cubit.backUp();

        expect(awakeWhileWriting, isTrue);
        expect(awake, equals([true, false]));
        expect(cubit.state.status, equals(LibraryBackupStatus.saved));
      });

      test('holds the screen on while a backup is restored', () async {
        late bool awakeWhileStaging;
        stubStage((_) async {
          awakeWhileStaging = awake.last;
          return _staged;
        });
        final cubit = buildAwake();
        addTearDown(cubit.close);

        await cubit.restore();

        expect(awakeWhileStaging, isTrue);
        expect(awake, equals([true, false]));
        expect(cubit.state.status, equals(LibraryBackupStatus.restored));
      });

      test('lets the screen sleep again after a failed backup', () async {
        stubWrite((_) async => throw const FileSystemException('full'));
        final cubit = buildAwake();
        addTearDown(cubit.close);

        await cubit.backUp();

        expect(awake, equals([true, false]));
        expect(cubit.state.failure, equals(LibraryBackupFailure.storage));
      });

      test('backs up even when the screen cannot be held on', () async {
        stubWrite((_) async {});
        final cubit = buildAwake(
          onCall: () async => throw PlatformException(code: 'wakelock'),
        );
        addTearDown(cubit.close);

        await cubit.backUp();

        expect(awake, equals([true, false]));
        expect(cubit.state.status, equals(LibraryBackupStatus.saved));
      });
    });

    group('close', () {
      setUp(stubBackUpPath);

      test('stops a running job', () async {
        final written = Completer<void>();
        late _FakeJob<void> job;
        when(
          () => jobs.write(
            contents: any(named: 'contents'),
            location: any(named: 'location'),
            ownerPubkey: any(named: 'ownerPubkey'),
            appVersion: any(named: 'appVersion'),
            key: any(named: 'key'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((_) => job = _FakeJob<void>(written.future));
        final cubit = build();

        final running = cubit.backUp();
        await pumpEventQueue();
        await cubit.close();
        written.completeError(const LibraryBackupCancelledException());
        await running;

        expect(job.cancelled, isTrue);
      });
    });
  });

  group(LibraryBackupState, () {
    test('reports progress only once the total is known', () {
      expect(const LibraryBackupState().progress, isNull);
      expect(
        const LibraryBackupState(doneBytes: 25, totalBytes: 100).progress,
        equals(0.25),
      );
    });
  });
}

extension on LibraryBackupContents {
  LibraryBackupContents copyWithNoDrafts() => LibraryBackupContents(
    records: records,
    files: files,
    clipCount: clipCount,
    draftCount: 0,
  );
}
