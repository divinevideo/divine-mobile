// ABOUTME: Tests for FileCleanupService file-existence guard behavior.
// ABOUTME: Keeps cleanup from touching shared database state when no file exists.

import 'dart:async';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/file_cleanup_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/proofmode_folders.dart';
import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockDraftsDao extends Mock implements DraftsDao {}

class _MockClipsDao extends Mock implements ClipsDao {}

class _MockFile extends Mock implements File {}

/// Runs [onFolderLookup] when the ProofMode folders are looked up.
class _PathProviderWithHook extends MockPathProviderPlatform {
  _PathProviderWithHook(this.onFolderLookup);

  final Future<void> Function() onFolderLookup;

  @override
  Future<String?> getApplicationSupportPath() async {
    await onFolderLookup();
    return super.getApplicationSupportPath();
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(<String>{});
  });

  group('FileCleanupService', () {
    late _MockDraftsDao draftsDao;
    late _MockClipsDao clipsDao;

    setUp(() {
      draftsDao = _MockDraftsDao();
      clipsDao = _MockClipsDao();
    });

    test('does not query references when the file is already absent', () async {
      await FileCleanupService.deleteFileIfUnreferenced(
        '/tmp/divine-missing-clip-file.mp4',
        draftsDao: draftsDao,
        clipsDao: clipsDao,
      );

      verifyNever(() => clipsDao.referencedFilenames(any()));
      verifyNever(() => draftsDao.referencedDraftFilenames(any()));
    });

    test(
      'deletes chroma-key source and image files when unreferenced',
      () async {
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => const {});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});
        final tempDir = Directory.systemTemp.createTempSync(
          'divine_chroma_cleanup',
        );
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });

        File writeFile(String name) =>
            File(p.join(tempDir.path, name))
              ..writeAsBytesSync(const [0, 1, 2, 3]);

        final keyed = writeFile('keyed.mp4');
        final source = writeFile('pre_key.mp4');
        final background = writeFile('chroma_bg.png');
        final clip = DivineVideoClip(
          id: 'clip_keyed',
          video: EditorVideo.file(keyed.path),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.square,
          originalAspectRatio: 1,
          chromaKeySourcePath: source.path,
          chromaKey: ClipChromaKey(
            key: ChromaKey(
              backgroundImage: EditorLayerImage.file(background.path),
            ),
          ),
        );

        await FileCleanupService.deleteRecordingClipsFiles(
          [clip],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(keyed.existsSync(), isFalse);
        expect(source.existsSync(), isFalse);
        expect(background.existsSync(), isFalse);
        final checkedFilenames =
            verify(
                  () => clipsDao.referencedFilenames(captureAny()),
                ).captured.first
                as Set<String>;
        expect(
          checkedFilenames,
          containsAll(['keyed.mp4', 'pre_key.mp4', 'chroma_bg.png']),
        );
      },
    );

    group('batch failure recovery', () {
      late Directory tempDir;

      setUp(() {
        tempDir = Directory.systemTemp.createTempSync(
          'divine_cleanup_failure',
        );
      });

      tearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      File writeFile(String name) =>
          File(p.join(tempDir.path, name))
            ..writeAsBytesSync(const [0, 1, 2, 3]);

      test('retains the whole batch when the clip lookup fails', () async {
        final first = writeFile('first.mp4');
        final second = writeFile('second.mp4');
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenThrow(StateError('database closed'));

        final unprocessed = await FileCleanupService.deleteFilesIfUnreferenced(
          [first.path, second.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(unprocessed, {first.path, second.path});
        expect(first.existsSync(), isTrue);
        expect(second.existsSync(), isTrue);
        verifyNever(() => draftsDao.referencedDraftFilenames(any()));
      });

      test('retains the whole batch when the draft lookup fails', () async {
        final first = writeFile('first.mp4');
        final second = writeFile('second.mp4');
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => const {});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenThrow(StateError('database closed'));

        final unprocessed = await FileCleanupService.deleteFilesIfUnreferenced(
          [first.path, second.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(unprocessed, {first.path, second.path});
        expect(first.existsSync(), isTrue);
        expect(second.existsSync(), isTrue);
      });

      test('continues after one existence check fails', () async {
        final inaccessiblePath = p.join(tempDir.path, 'inaccessible.mp4');
        final deletable = writeFile('deletable.mp4');
        final inaccessibleFile = _MockFile();
        when(inaccessibleFile.existsSync).thenThrow(
          const FileSystemException('unavailable'),
        );
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => const {});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});

        final unprocessed = await IOOverrides.runZoned(
          () => FileCleanupService.deleteFilesIfUnreferenced(
            [inaccessiblePath, deletable.path],
            draftsDao: draftsDao,
            clipsDao: clipsDao,
          ),
          createFile: (path) =>
              path == inaccessiblePath ? inaccessibleFile : deletable,
        );

        expect(unprocessed, {inaccessiblePath});
        expect(deletable.existsSync(), isFalse);
      });

      test('retains a path when deletion fails', () async {
        final failingPath = p.join(tempDir.path, 'undeletable.mp4');
        final failingFile = _MockFile();
        when(failingFile.existsSync).thenReturn(true);
        when(failingFile.delete).thenThrow(
          const FileSystemException('permission denied'),
        );
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => const {});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});

        final unprocessed = await IOOverrides.runZoned(
          () => FileCleanupService.deleteFilesIfUnreferenced(
            [failingPath],
            draftsDao: draftsDao,
            clipsDao: clipsDao,
          ),
          createFile: (_) => failingFile,
        );

        expect(unprocessed, {failingPath});
      });
    });

    group('batch reference checks', () {
      late Directory tempDir;

      setUp(() {
        tempDir = Directory.systemTemp.createTempSync('divine_cleanup_batch');
      });

      tearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      File writeFile(String name) =>
          File(p.join(tempDir.path, name))
            ..writeAsBytesSync(const [0, 1, 2, 3]);

      group('reference check logging', () {
        late File take;

        setUp(() async {
          await LogCaptureService().clearAllLogs();
          take = writeFile('take.mp4');
        });

        tearDown(() => LogCaptureService().clearAllLogs());

        List<LogEntry> slowCheckWarnings() => LogCaptureService()
            .getRecentLogs(minLevel: LogLevel.warning)
            .where((entry) => entry.message.contains('Reference check'))
            .toList();

        void runCheckTaking(Duration duration) {
          fakeAsync((async) {
            // Made inside the fake zone, so its completion runs on the fake
            // microtask queue that flushMicrotasks drains.
            final lookup = Completer<Set<String>>();
            when(
              () => clipsDao.referencedFilenames(any()),
            ).thenAnswer((_) => lookup.future);
            unawaited(
              FileCleanupService.deleteFilesIfUnreferenced(
                [take.path],
                draftsDao: draftsDao,
                clipsDao: clipsDao,
              ),
            );
            async.elapse(duration);
            lookup.complete({'take.mp4'});
            async.flushMicrotasks();
          });
        }

        test('warns when the check takes too long, with its size', () {
          runCheckTaking(FileCleanupService.slowReferenceCheck);

          expect(slowCheckWarnings(), hasLength(1));
          expect(
            slowCheckWarnings().single.message,
            allOf(contains('1 file(s)'), contains('1 still referenced')),
          );
          expect(take.existsSync(), isTrue);
        });

        test('does not warn about a quick check', () {
          runCheckTaking(const Duration(milliseconds: 10));

          expect(slowCheckWarnings(), isEmpty);
          expect(take.existsSync(), isTrue);
        });
      });

      test('asks both tables about a whole batch at once', () async {
        final takes = [for (var i = 0; i < 3; i++) writeFile('take_$i.mp4')];
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => {'take_0.mp4'});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => {'take_1.mp4'});

        final unprocessed = await FileCleanupService.deleteFilesIfUnreferenced(
          [for (final take in takes) take.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(unprocessed, isEmpty);
        expect(
          [for (final take in takes) take.existsSync()],
          [
            isTrue,
            isTrue,
            isFalse,
          ],
        );
        verify(
          () => clipsDao.referencedFilenames({
            'take_0.mp4',
            'take_1.mp4',
            'take_2.mp4',
          }),
        ).called(1);
        verify(
          () => draftsDao.referencedDraftFilenames({
            'take_1.mp4',
            'take_2.mp4',
          }),
        ).called(1);
      });

      test('checks every ghost frame with one query per table', () async {
        final ghosts = [for (var i = 0; i < 3; i++) writeFile('ghost_$i.jpg')];
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => const {});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});

        await FileCleanupService.deleteGhostFrameFiles(
          [for (final ghost in ghosts) ghost.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(
          [for (final ghost in ghosts) ghost.existsSync()],
          [
            isFalse,
            isFalse,
            isFalse,
          ],
        );
        verify(() => clipsDao.referencedFilenames(any())).called(1);
        verify(() => draftsDao.referencedDraftFilenames(any())).called(1);
      });
    });

    group('deleteDraftAudioFiles', () {
      late Directory tempDir;

      setUp(() {
        tempDir = Directory.systemTemp.createTempSync('divine_audio_cleanup');
      });

      tearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      File writeAudio(String name) {
        final file = File(p.join(tempDir.path, name))
          ..writeAsBytesSync(const [0, 1, 2, 3]);
        return file;
      }

      test('deletes a local audio file that nothing references', () async {
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => const {});
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});
        final audio = writeAudio('voice_over_1.m4a');

        await FileCleanupService.deleteDraftAudioFiles(
          [audio.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(audio.existsSync(), isFalse);
      });

      test(
        'keeps audio whose basename is referenced by another draft',
        () async {
          final audio = writeAudio('shared.m4a');

          await FileCleanupService.deleteDraftAudioFiles(
            [audio.path],
            draftsDao: draftsDao,
            clipsDao: clipsDao,
            referencedAudioFilenames: {'shared.m4a'},
          );

          expect(
            audio.existsSync(),
            isTrue,
            reason: 'a basename in referencedAudioFilenames must be kept',
          );
          // The cross-draft guard short-circuits before the indexed lookups.
          verifyNever(() => clipsDao.referencedFilenames(any()));
          verifyNever(() => draftsDao.referencedDraftFilenames(any()));
        },
      );

      test(
        'keeps audio still referenced by the indexed clip/draft backstop',
        () async {
          // No referencedAudioFilenames entry, so the cross-draft guard does not
          // short-circuit and the defensive indexed reference check runs.
          when(
            () => clipsDao.referencedFilenames(any()),
          ).thenAnswer((_) async => {'indexed_ref.m4a'});
          final audio = writeAudio('indexed_ref.m4a');

          await FileCleanupService.deleteDraftAudioFiles(
            [audio.path],
            draftsDao: draftsDao,
            clipsDao: clipsDao,
          );

          expect(
            audio.existsSync(),
            isTrue,
            reason:
                'the indexed reference check must still keep referenced audio',
          );
        },
      );

      test('skips empty paths without querying references', () async {
        await FileCleanupService.deleteDraftAudioFiles(
          [''],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        verifyNever(() => clipsDao.referencedFilenames(any()));
        verifyNever(() => draftsDao.referencedDraftFilenames(any()));
      });
    });

    // Regression for the multi-set stop-motion frame loss: a stop-motion clip
    // keeps its stills in the row's `data` JSON, not in an indexed file column
    // (only the first still is mirrored into thumbnail_path). Deleting the
    // autosave draft that also held the clip must NOT delete the stills the
    // surviving library row still references — otherwise a saved set silently
    // shrinks to its thumbnail and two sets merge to two frames.
    group('stop-motion frames referenced only in data', () {
      late AppDatabase database;
      late ClipLibraryService libraryService;
      late Directory tempDir;

      setUp(() {
        database = AppDatabase.test(NativeDatabase.memory());
        libraryService = ClipLibraryService(
          clipsDao: database.clipsDao,
          draftsDao: database.draftsDao,
          clipCategoriesDao: database.clipCategoriesDao,
        );
        tempDir = Directory.systemTemp.createTempSync('divine_sm_cleanup');
      });

      tearDown(() async {
        await database.close();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      DivineVideoClip writeStopMotionSet(String id, int frameCount) {
        final frames = [
          for (var i = 0; i < frameCount; i++)
            StopMotionClipFrame(
              path: (File(
                p.join(tempDir.path, '${id}_frame_$i.jpg'),
              )..writeAsBytesSync(const [1, 2, 3])).path,
              duration: const Duration(microseconds: 41667),
            ),
        ];
        return DivineVideoClip(
          id: id,
          stopMotionFrames: frames,
          duration: const Duration(milliseconds: 125),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          // The recorder uses the first still as the library thumbnail.
          thumbnailPath: frames.first.path,
        );
      }

      test(
        'keeps every still while the library row still references them',
        () async {
          final set = writeStopMotionSet('clip_sm_a', 3);
          await libraryService.saveClip(set);

          // Simulate the autosave-draft delete cleanup running on the same
          // clip while its library row (draftId == null) survives.
          await FileCleanupService.deleteRecordingClipFiles(
            set,
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );

          for (final frame in set.stopMotionFrames!) {
            expect(
              File(frame.path).existsSync(),
              isTrue,
              reason: 'still ${frame.path} is referenced by the library row',
            );
          }
        },
      );

      test(
        'deletes stills once no row references them',
        () async {
          final set = writeStopMotionSet('clip_sm_b', 3);
          // No row saved — nothing references the stills.
          await FileCleanupService.deleteRecordingClipFiles(
            set,
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );

          for (final frame in set.stopMotionFrames!) {
            expect(File(frame.path).existsSync(), isFalse);
          }
        },
      );
    });

    group('reverse caches', () {
      late AppDatabase database;
      late ClipLibraryService libraryService;
      late Directory tempDir;

      setUp(() {
        database = AppDatabase.test(NativeDatabase.memory());
        libraryService = ClipLibraryService(
          clipsDao: database.clipsDao,
          draftsDao: database.draftsDao,
          clipCategoriesDao: database.clipCategoriesDao,
        );
        tempDir = Directory.systemTemp.createTempSync('divine_rev_cleanup');
      });

      tearDown(() async {
        await database.close();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      File write(String name) =>
          File(p.join(tempDir.path, name))..writeAsBytesSync(const [1, 2, 3]);

      Future<void> saveDraftReferencing(File renderedFile) async {
        DivineVideoClip clip(String id, File file) => DivineVideoClip(
          id: id,
          video: EditorVideo.file(file.path),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        );
        final storage = DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );

        await storage.saveDraft(
          DivineVideoDraft.create(
            id: 'survivor',
            clips: [clip('timeline', write('timeline.mp4'))],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: 'video',
            finalRenderedClip: clip('rendered', renderedFile),
          ),
        );
      }

      test('deletes the reverse caches of a deleted clip', () async {
        // Reading [DivineVideoClip.ownedFilePaths] widened this delete to the
        // cached forward/reversed renders. They were previously enumerated
        // nowhere, so removing a reversed clip leaked both files.
        final video = write('clip_rev.mp4');
        final forward = write('clip_rev_forward.mp4');
        final reversed = write('clip_rev_reversed.mp4');
        final clip = DivineVideoClip(
          id: 'clip_rev',
          video: EditorVideo.file(video.path),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2024),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          forwardVideoPath: forward.path,
          reversedVideoPath: reversed.path,
        );

        await FileCleanupService.deleteRecordingClipFiles(
          clip,
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );

        expect(forward.existsSync(), isFalse);
        expect(reversed.existsSync(), isFalse);
        expect(video.existsSync(), isFalse);
      });

      test('keeps a reverse cache another clip still points at', () async {
        // The reference check reads the JSON blob, which carries
        // `forwardVideoPath` — a duplicated clip shares the cache and must
        // keep it.
        final shared = write('shared_forward.mp4');
        DivineVideoClip clipWithShare(String id, String videoName) =>
            DivineVideoClip(
              id: id,
              video: EditorVideo.file(write(videoName).path),
              duration: const Duration(seconds: 3),
              recordedAt: DateTime(2024),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              forwardVideoPath: shared.path,
            );

        await libraryService.saveClip(clipWithShare('keeper', 'keeper.mp4'));

        await FileCleanupService.deleteRecordingClipFiles(
          clipWithShare('goner', 'goner.mp4'),
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );

        expect(
          shared.existsSync(),
          isTrue,
          reason: 'the surviving library clip still points at this cache',
        );
      });

      test('batch cleanup keeps a file referenced by a draft', () async {
        final kept = write('kept.mp4');
        final goner = write('goner.mp4');
        await saveDraftReferencing(kept);
        expect(
          await database.draftsDao.isDraftFileReferenced('kept.mp4'),
          isTrue,
        );
        expect(kept.existsSync(), isTrue);
        expect(goner.existsSync(), isTrue);

        await FileCleanupService.deleteFilesIfUnreferenced(
          [kept.path, goner.path],
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );

        expect(
          kept.existsSync(),
          isTrue,
          reason: 'the surviving draft still points at this rendered file',
        );
        expect(goner.existsSync(), isFalse);
      });

      test('single-file cleanup keeps a file referenced by a draft', () async {
        final kept = write('kept.mp4');
        await saveDraftReferencing(kept);
        expect(
          await database.draftsDao.isDraftFileReferenced('kept.mp4'),
          isTrue,
        );
        expect(kept.existsSync(), isTrue);

        await FileCleanupService.deleteFileIfUnreferenced(
          kept.path,
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );

        expect(
          kept.existsSync(),
          isTrue,
          reason: 'the surviving draft still points at this rendered file',
        );
      });
    });

    group('exceptOwnerPubkey', () {
      late AppDatabase database;
      late Directory tempDir;

      setUp(() {
        database = AppDatabase.test(NativeDatabase.memory());
        tempDir = Directory.systemTemp.createTempSync('divine_owner_cleanup');
      });

      tearDown(() async {
        await database.close();
        tempDir.deleteSync(recursive: true);
      });

      Future<void> saveClip(String owner, File video) =>
          database.clipsDao.upsertClip(
            id: 'clip-$owner-${p.basename(video.path)}',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: DateTime(2026),
            data: '{}',
            filePath: p.basename(video.path),
            thumbnailPath: null,
            ownerPubkey: owner,
          );

      Future<void> saveDraft(String owner, File render) =>
          database.draftsDao.upsertDraft(
            id: 'draft-$owner-${p.basename(render.path)}',
            title: '',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2026),
            lastModified: DateTime(2026),
            data: '{}',
            renderedFilePath: p.basename(render.path),
            renderedThumbnailPath: null,
            ownerPubkey: owner,
          );

      test('deletes what only that account uses and keeps what another '
          'account uses', () async {
        final deleted = testPubkeyFromSeed(1);
        final other = testPubkeyFromSeed(2);
        File write(String name) =>
            File(p.join(tempDir.path, name))..writeAsStringSync(name);
        final ownVideo = write('own.mp4');
        final sharedVideo = write('shared.mp4');
        final ownRender = write('own_render.mp4');
        final sharedRender = write('shared_render.mp4');
        await saveClip(deleted, ownVideo);
        await saveClip(deleted, sharedVideo);
        await saveClip(other, sharedVideo);
        await saveDraft(deleted, ownRender);
        await saveDraft(deleted, sharedRender);
        await saveDraft(other, sharedRender);

        await FileCleanupService.deleteFilesIfUnreferenced(
          [
            for (final file in [ownVideo, sharedVideo, ownRender, sharedRender])
              file.path,
          ],
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
          exceptOwnerPubkey: deleted,
        );

        expect(ownVideo.existsSync(), isFalse);
        expect(ownRender.existsSync(), isFalse);
        expect(sharedVideo.existsSync(), isTrue);
        expect(sharedRender.existsSync(), isTrue);
      });
    });

    group('ProofMode folders', () {
      late PathProviderPlatform originalPathProvider;
      late Directory root;
      late ProofModeFolders proofs;

      setUp(() {
        root = Directory.systemTemp.createTempSync('divine_proof_cleanup');
        proofs = ProofModeFolders(
          documents: Directory(p.join(root.path, 'documents'))..createSync(),
          support: Directory(p.join(root.path, 'support'))..createSync(),
        );
        originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(proofs.documents.path)
          ..setApplicationSupportPath(proofs.support.path);
      });

      tearDown(() {
        PathProviderPlatform.instance = originalPathProvider;
        root.deleteSync(recursive: true);
      });

      File media(String name, {String? bytes}) =>
          File(p.join(proofs.documents.path, name))
            ..writeAsStringSync(bytes ?? name);

      void stubReferencedByClips(Set<String> filenames) {
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenAnswer((_) async => filenames);
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});
      }

      test('go with the files they were made for', () async {
        final deleted = media('VID_1.mp4');
        final deletedFolder = proofs.prove(deleted);
        final kept = media('VID_2.mp4');
        final keptFolder = proofs.prove(kept);
        stubReferencedByClips({'VID_2.mp4'});

        await FileCleanupService.deleteFilesIfUnreferenced(
          [deleted.path, kept.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(deleted.existsSync(), isFalse);
        expect(deletedFolder.existsSync(), isFalse);
        expect(kept.existsSync(), isTrue);
        expect(keptFolder.existsSync(), isTrue);
      });

      test('go with a file whose cut-short proof names no file', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video, cutShort: true);
        stubReferencedByClips(const {});

        await FileCleanupService.deleteFilesIfUnreferenced(
          [video.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(video.existsSync(), isFalse);
        expect(folder.existsSync(), isFalse);
      });

      test('go without a reference check when their file is already '
          'gone', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        video.deleteSync();

        await FileCleanupService.deleteFilesIfUnreferenced(
          [video.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(folder.existsSync(), isFalse);
        verifyNever(() => clipsDao.referencedFilenames(any()));
        verifyNever(() => draftsDao.referencedDraftFilenames(any()));
      });

      test('stay when references cannot be checked', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        when(
          () => clipsDao.referencedFilenames(any()),
        ).thenThrow(StateError('database closed'));

        await FileCleanupService.deleteFilesIfUnreferenced(
          [video.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(video.existsSync(), isTrue);
        expect(folder.existsSync(), isTrue);
      });

      test('stay with a file that a clip uses again by the time they are '
          'found', () async {
        final database = AppDatabase.test(NativeDatabase.memory());
        addTearDown(database.close);
        final unused = media('VID_1.mp4');
        final unusedFolder = proofs.prove(unused);
        // Importing the same gallery video again writes the same file name.
        final imported = media('gallery_clip_1.mp4');
        final importedFolder = proofs.prove(imported);
        PathProviderPlatform.instance =
            _PathProviderWithHook(
                () => database.clipsDao.upsertClip(
                  id: 'gallery_clip_1',
                  orderIndex: 0,
                  durationMs: 1000,
                  recordedAt: DateTime(2026),
                  data: '{}',
                  filePath: p.basename(imported.path),
                  thumbnailPath: null,
                ),
              )
              ..setApplicationDocumentsPath(proofs.documents.path)
              ..setApplicationSupportPath(proofs.support.path);

        final unprocessed = await FileCleanupService.deleteFilesIfUnreferenced(
          [unused.path, imported.path],
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );

        expect(unused.existsSync(), isFalse);
        expect(unusedFolder.existsSync(), isFalse);
        expect(imported.existsSync(), isTrue);
        expect(importedFolder.existsSync(), isTrue);
        expect(unprocessed, isEmpty);
      });

      test('stay when references cannot be checked again', () async {
        final video = media('VID_1.mp4');
        final folder = proofs.prove(video);
        var checks = 0;
        when(() => clipsDao.referencedFilenames(any())).thenAnswer((_) async {
          if (++checks > 1) throw StateError('database closed');
          return const {};
        });
        when(
          () => draftsDao.referencedDraftFilenames(any()),
        ).thenAnswer((_) async => const {});

        final unprocessed = await FileCleanupService.deleteFilesIfUnreferenced(
          [video.path],
          draftsDao: draftsDao,
          clipsDao: clipsDao,
        );

        expect(video.existsSync(), isTrue);
        expect(folder.existsSync(), isTrue);
        expect(unprocessed, {video.path});
      });

      // A verified import is a copy of the recording, so its bytes match a
      // folder that names the recording. Only the clip's proof leads there.
      for (final (name, deleteFilesOf) in [
        (
          'deleteRecordingClipFiles',
          (DivineVideoClip clip) => FileCleanupService.deleteRecordingClipFiles(
            clip,
            draftsDao: draftsDao,
            clipsDao: clipsDao,
          ),
        ),
        (
          'deleteRecordingClipsFiles',
          (DivineVideoClip clip) =>
              FileCleanupService.deleteRecordingClipsFiles(
                [clip],
                draftsDao: draftsDao,
                clipsDao: clipsDao,
              ),
        ),
        (
          'deleteSavedClipsFiles',
          (DivineVideoClip clip) => FileCleanupService.deleteSavedClipsFiles(
            [clip],
            draftsDao: draftsDao,
            clipsDao: clipsDao,
          ),
        ),
      ]) {
        test('are found by the proof a clip stores in $name', () async {
          final recording = media('VID_1.mp4', bytes: 'same');
          final folder = proofs.prove(recording);
          final copy = media('imported.mp4', bytes: 'same');
          recording.deleteSync();
          stubReferencedByClips(const {});

          await deleteFilesOf(
            DivineVideoClip(
              id: 'imported',
              video: EditorVideo.file(copy.path),
              duration: const Duration(seconds: 1),
              recordedAt: DateTime(2026),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              proofManifestJson: ProofModeFolders.proofOf(copy),
            ),
          );

          expect(copy.existsSync(), isFalse);
          expect(folder.existsSync(), isFalse);
        });
      }
    });
  });
}
