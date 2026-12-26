// ABOUTME: Tests for ClipLibraryService - persistent storage for video clips
// ABOUTME: Covers save, load, delete, and thumbnail generation for clips

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart'
    as models
    show AspectRatio, ClipSourceCredit, VideoEvent;
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/constants/clip_library_constants.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/clip_gallery_backup.dart';
import 'package:openvine/models/clip_trash_usage.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

import '../mocks/mock_path_provider_platform.dart';

/// Answers every frame request with a one-byte frame and records the video
/// path each request named.
class _RecordingFrameExtractor extends ProVideoEditor {
  final videoPaths = <String?>[];

  @override
  Stream<dynamic> initializeStream() => const Stream.empty();

  @override
  Future<List<Uint8List>> getThumbnails(
    ThumbnailConfigs value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    videoPaths.add(value.video.file?.path);
    return [Uint8List(1)];
  }

  @override
  Future<Uint8List?> getSingleThumbnail(
    SingleThumbnailConfigs value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    videoPaths.add(value.video.file?.path);
    return Uint8List(1);
  }
}

/// Counts the draft reference lookups that reach the database.
class _CountingDraftsDao extends DraftsDao {
  _CountingDraftsDao(super.attachedDatabase);

  int referenceLookups = 0;

  @override
  Future<Set<String>> referencedDraftFilenames(
    Set<String> filenames, {
    String? exceptOwnerPubkey,
  }) {
    referenceLookups++;
    return super.referencedDraftFilenames(
      filenames,
      exceptOwnerPubkey: exceptOwnerPubkey,
    );
  }
}

void main() {
  group('ClipLibraryService', () {
    late AppDatabase database;
    late ClipLibraryService service;

    setUp(() async {
      database = AppDatabase.test(NativeDatabase.memory());
      service = ClipLibraryService(
        clipsDao: database.clipsDao,
        draftsDao: database.draftsDao,
        clipCategoriesDao: database.clipCategoriesDao,
      );
    });

    tearDown(() async {
      await database.close();
    });

    group('retainClip', () {
      final raw = DivineVideoClip(
        id: 'recorded-take',
        video: EditorVideo.file('/tmp/raw.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      test(
        'inserts a missing take and preserves later media and metadata',
        () async {
          await service.retainClip(raw);
          expect(
            (await service.getClipById(raw.id))?.video?.file?.path,
            endsWith('raw.mp4'),
          );
          final edited = raw.copyWith(
            video: EditorVideo.file('/tmp/keyed.mp4'),
            thumbnailPath: '/tmp/keyed.jpg',
          );
          await service.saveClip(edited);

          await service.retainClip(raw);

          final retained = (await service.getClipById(raw.id))!;
          expect(retained.video?.file?.path, endsWith('keyed.mp4'));
          expect(retained.thumbnailPath, endsWith('keyed.jpg'));
        },
      );

      test('leaves an existing row owned by another account intact', () async {
        final another = ClipLibraryService(
          clipsDao: database.clipsDao,
          draftsDao: database.draftsDao,
          clipCategoriesDao: database.clipCategoriesDao,
          ownerPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        );
        await another.saveClip(raw);

        await expectLater(service.retainClip(raw), throwsStateError);

        final row = (await database.clipsDao.getClipById(raw.id))!;
        expect(row.ownerPubkey, another.ownerPubkey);
      });
    });

    group('saveClip', () {
      test('saves a clip and retrieves it', () async {
        final clip = DivineVideoClip(
          id: 'clip_123',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          thumbnailPath: '/tmp/test_thumb.jpg',
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        final clips = await service.getAllClips();

        expect(clips.length, 1);
        expect(clips.first.id, 'clip_123');
        // Path uses platform separator, so check filename
        expect(
          await clips.first.requireVideo.safeFilePath(),
          endsWith('test_video.mp4'),
        );
      });

      test(
        'saves a frames-only stop-motion clip and reloads its frames',
        () async {
          final clip = DivineVideoClip(
            id: 'sm_clip',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/tmp/frame0.jpg',
                duration: Duration(milliseconds: 167),
              ),
              StopMotionClipFrame(
                path: '/tmp/frame1.jpg',
                duration: Duration(milliseconds: 167),
              ),
            ],
            thumbnailPath: '/tmp/frame0.jpg',
            duration: const Duration(milliseconds: 334),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

          await service.saveClip(clip);
          final clips = await service.getAllClips();

          expect(clips, hasLength(1));
          expect(clips.first.id, 'sm_clip');
          expect(clips.first.isStopMotion, isTrue);
          expect(clips.first.stopMotionFrames, hasLength(2));
          expect(clips.first.video, isNull);
        },
      );

      DivineVideoClip stopMotionClip() => DivineVideoClip(
        id: 'sm_clip',
        stopMotionFrames: const [
          StopMotionClipFrame(
            path: '/tmp/frame0.jpg',
            duration: Duration(milliseconds: 167),
          ),
        ],
        thumbnailPath: '/tmp/frame0.jpg',
        duration: const Duration(milliseconds: 167),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      test(
        'stays in the library exactly once through the editor autosave flow',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          final clip = stopMotionClip();

          // 1. Recorder saves the clip to the library.
          await service.saveClip(clip);
          expect(await service.getAllClips(), hasLength(1));

          // 2. Editor autosave persists the clip into the autosave draft
          // (exactly what happens after navigating from the recorder).
          await draftService.saveDraft(
            DivineVideoDraft.create(
              id: VideoEditorConstants.autoSaveId,
              clips: [clip],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: '',
            ),
          );

          // 3. It must still be visible in the library.
          final clips = await service.getAllClips();
          expect(clips.map((c) => c.id), equals(['sm_clip']));
        },
      );

      test('updates existing clip with same ID', () async {
        final clip1 = DivineVideoClip(
          id: 'clip_123',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        final clip2 = DivineVideoClip(
          id: 'clip_123',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          thumbnailPath: '/tmp/updated_thumb.jpg',
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip1);
        await service.saveClip(clip2);
        final clips = await service.getAllClips();

        expect(clips.length, 1);
        // Path uses platform separator, so check filename
        expect(clips.first.thumbnailPath, endsWith('updated_thumb.jpg'));
      });
    });

    group('placeholder clips', () {
      DivineVideoClip placeholder({String id = 'placeholder_1'}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file('/tmp/$id.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .square,
            originalAspectRatio: 1,
            isPlaceholder: true,
          );

      test('are not listed in the library', () async {
        final real = DivineVideoClip(
          id: 'clip_real',
          video: EditorVideo.file('/tmp/clip_real.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 1,
        );
        await service.saveClip(real);
        await service.saveClip(placeholder());

        final clips = await service.getAllClips();

        // The colour or still holding a detached clip's slot travels with the
        // composition, so the autosave draft stores it — but it is a backdrop
        // the editor generated, not footage, and has no meaning on its own.
        expect(clips.map((c) => c.id), ['clip_real']);
      });

      test('are not listed in the trash either', () async {
        await service.saveClip(placeholder());
        await service.softDelete('placeholder_1');

        expect(await service.getTrashedClips(), isEmpty);
      });
    });

    group('softDelete', () {
      test('hides clip from active queries but keeps row', () async {
        final clip = DivineVideoClip(
          id: 'clip_to_trash',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        expect((await service.getAllClips()).length, 1);

        final trashed = await service.softDelete('clip_to_trash');
        expect(trashed, isTrue);
        expect(await service.getAllClips(), isEmpty);
        expect(
          (await service.getTrashedClips()).map((c) => c.id),
          contains('clip_to_trash'),
        );
      });

      test('returns false when clip ID not found', () async {
        final result = await service.softDelete('nonexistent_clip');
        expect(result, isFalse);
      });

      test(
        'also trashes the autosave-draft copy so the set does not reappear',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          final clip = DivineVideoClip(
            id: 'sm_set',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/tmp/f0.jpg',
                duration: Duration(milliseconds: 167),
              ),
            ],
            thumbnailPath: '/tmp/f0.jpg',
            duration: const Duration(milliseconds: 167),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

          // The two rows a set that went through the editor ends up with:
          // a library row (recorder) and an autosave-draft row (editor).
          await service.saveClip(clip);
          await draftService.saveDraft(
            DivineVideoDraft.create(
              id: VideoEditorConstants.autoSaveId,
              clips: [clip],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: '',
            ),
          );
          expect((await service.getAllClips()).length, 1);

          final trashed = await service.softDelete('sm_set');
          expect(trashed, isTrue);
          // Gone for good: the autosave-draft copy is trashed too, so the
          // library reload can't resurrect it.
          expect(await service.getAllClips(), isEmpty);

          // Undo restores both rows.
          await service.restore('sm_set');
          expect(
            (await service.getAllClips()).map((c) => c.id),
            equals(['sm_set']),
          );
        },
      );

      test(
        'keeps a trashed clip out of the library when the editor autosaves '
        'its copy again',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          final clip = DivineVideoClip(
            id: 'in_editor',
            video: EditorVideo.file('/tmp/test_video.mp4'),
            thumbnailPath: '/tmp/test_thumb.jpg',
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          final autosave = DivineVideoDraft.create(
            id: VideoEditorConstants.autoSaveId,
            clips: [clip],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: '',
          );

          await service.saveClip(clip);
          await draftService.saveDraft(autosave);
          await service.softDelete('in_editor');
          // The editor still holds the clip and rewrites its draft rows,
          // the trashed copy included.
          await draftService.saveDraft(autosave);

          expect(await service.getAllClips(), isEmpty);
          expect(
            (await service.getTrashedClips()).map((c) => c.id),
            equals(['in_editor']),
          );
        },
      );

      test(
        'lists the library row of a clip the recorder deleted and the trash '
        'restored',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          // Made in the editor, so it starts without a ghost frame or a
          // library row of its own.
          final clip = DivineVideoClip(
            id: 'split_layout_1',
            video: EditorVideo.file('/tmp/test_video.mp4'),
            thumbnailPath: '/tmp/test_thumb.jpg',
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );
          DivineVideoDraft autosave(List<DivineVideoClip> clips) =>
              DivineVideoDraft.create(
                id: VideoEditorConstants.autoSaveId,
                clips: clips,
                title: '',
                description: '',
                hashtags: const {},
                selectedApproach: '',
              );

          await draftService.saveDraft(autosave([clip]));
          // The recorder's delete-last-clip detaches the autosave copy.
          await service.softDelete('split_layout_1', clearDraftId: true);
          await draftService.saveDraft(autosave(const []));
          await draftService.deleteDraft(VideoEditorConstants.autoSaveId);
          await service.restore('split_layout_1');
          // What asset recovery writes for the restored clip.
          await service.saveClip(
            clip.copyWith(ghostFramePath: '/tmp/test_ghost.jpg'),
          );

          final clips = await service.getAllClips();
          expect(clips.map((c) => c.id), equals(['split_layout_1']));
          expect(clips.single.ghostFramePath, endsWith('test_ghost.jpg'));
        },
      );

      test(
        'trashing a dual-row set with clearDraftId shows once in trash',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          final clip = DivineVideoClip(
            id: 'sm_dup',
            stopMotionFrames: const [
              StopMotionClipFrame(
                path: '/tmp/f0.jpg',
                duration: Duration(milliseconds: 167),
              ),
            ],
            thumbnailPath: '/tmp/f0.jpg',
            duration: const Duration(milliseconds: 167),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

          // Library row (recorder) + autosave-draft row (editor).
          await service.saveClip(clip);
          await draftService.saveDraft(
            DivineVideoDraft.create(
              id: VideoEditorConstants.autoSaveId,
              clips: [clip],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: '',
            ),
          );

          // The recorder path nulls draft_id on both rows, so both match the
          // trashed (draftId IS NULL) query — the set must still surface once.
          await service.softDelete('sm_dup', clearDraftId: true);

          final trashed = await service.getTrashedClips();
          expect(trashed.map((c) => c.id), ['sm_dup']);
        },
      );

      test(
        'getTrashedClips skips a corrupt clip and returns valid ones',
        () async {
          final validClip = DivineVideoClip(
            id: 'valid_trashed',
            video: EditorVideo.file('/tmp/valid.mp4'),
            duration: const Duration(seconds: 1),
            recordedAt: DateTime.now(),
            targetAspectRatio: .square,
            originalAspectRatio: 9 / 16,
          );
          await service.saveClip(validClip);

          // A trashed library row whose JSON has no filePath: fromJson throws,
          // so it must be skipped rather than wiping the whole trash view
          // (regression for #fix/drafts-clips-fail-to-load).
          final corruptData = validClip.toJson()
            ..['id'] = 'corrupt_trashed'
            ..['filePath'] = null;
          await database.clipsDao.upsertClip(
            id: 'corrupt_trashed',
            orderIndex: 0,
            durationMs: 1000,
            recordedAt: DateTime.now(),
            data: jsonEncode(corruptData),
            filePath: null,
            thumbnailPath: null,
          );

          await service.softDelete('valid_trashed');
          await service.softDelete('corrupt_trashed');

          final trashed = await service.getTrashedClips();
          expect(trashed.map((c) => c.id), ['valid_trashed']);
        },
      );
    });

    group('restore', () {
      test('moves clip back from trash to active', () async {
        final clip = DivineVideoClip(
          id: 'roundtrip_clip',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        await service.softDelete('roundtrip_clip');
        expect(await service.getAllClips(), isEmpty);

        final restored = await service.restore('roundtrip_clip');
        expect(restored, isTrue);
        expect(
          (await service.getAllClips()).map((c) => c.id),
          contains('roundtrip_clip'),
        );
        expect(await service.getTrashedClips(), isEmpty);
      });
    });

    group('hardDelete', () {
      test('removes clip permanently', () async {
        final clip = DivineVideoClip(
          id: 'clip_to_delete',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        expect((await service.getAllClips()).length, 1);

        await service.hardDelete('clip_to_delete');
        expect((await service.getAllClips()).length, 0);
        expect((await service.getTrashedClips()).length, 0);
      });

      test('does nothing when clip ID not found', () async {
        final clip = DivineVideoClip(
          id: 'existing_clip',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        await service.hardDelete('nonexistent_clip');

        expect((await service.getAllClips()).length, 1);
      });
    });

    group('deleteClipRow', () {
      test('removes the library row for the given id', () async {
        final clip = DivineVideoClip(
          id: 'sm_session',
          stopMotionFrames: const [
            StopMotionClipFrame(
              path: '/tmp/frame0.jpg',
              duration: Duration(milliseconds: 83),
            ),
          ],
          duration: const Duration(milliseconds: 83),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        expect((await service.getAllClips()).length, 1);

        await service.deleteClipRow('sm_session');

        expect(await service.getAllClips(), isEmpty);
        expect(await service.getTrashedClips(), isEmpty);
      });
    });

    group('purgeExpiredTrash', () {
      const pubkeyA =
          'aaaa1111aaaa1111aaaa1111aaaa1111'
          'aaaa1111aaaa1111aaaa1111aaaa1111';
      const pubkeyB =
          'bbbb2222bbbb2222bbbb2222bbbb2222'
          'bbbb2222bbbb2222bbbb2222bbbb2222';

      test('hard-deletes trashed clips older than retention', () async {
        final clip = DivineVideoClip(
          id: 'old_trashed',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        await service.softDelete('old_trashed');

        // Backdate the deleted_at to 31 days ago so it's beyond a 30-day
        // retention window.
        await database.customStatement(
          'UPDATE clips SET deleted_at = ? WHERE id = ?',
          [
            DateTime.now()
                    .subtract(const Duration(days: 31))
                    .millisecondsSinceEpoch ~/
                1000,
            'old_trashed',
          ],
        );

        final purged = await service.purgeExpiredTrash();
        expect(purged, 1);
        expect(await service.getTrashedClips(), isEmpty);
      });

      test('keeps trashed clips within retention window', () async {
        final clip = DivineVideoClip(
          id: 'recent_trashed',
          video: EditorVideo.file('/tmp/test_video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        await service.softDelete('recent_trashed');

        final purged = await service.purgeExpiredTrash();
        expect(purged, 0);
        expect((await service.getTrashedClips()).length, 1);
      });

      test(
        'purges current owner and legacy trash without deleting other owners',
        () async {
          final serviceA = ClipLibraryService(
            clipsDao: database.clipsDao,
            draftsDao: database.draftsDao,
            clipCategoriesDao: database.clipCategoriesDao,
            ownerPubkey: pubkeyA,
          );
          final serviceB = ClipLibraryService(
            clipsDao: database.clipsDao,
            draftsDao: database.draftsDao,
            clipCategoriesDao: database.clipCategoriesDao,
            ownerPubkey: pubkeyB,
          );

          final clipA = DivineVideoClip(
            id: 'a_expired',
            video: EditorVideo.file('/tmp/a_expired.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .square,
            originalAspectRatio: 9 / 16,
          );
          final clipB = DivineVideoClip(
            id: 'b_expired',
            video: EditorVideo.file('/tmp/b_expired.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .square,
            originalAspectRatio: 9 / 16,
          );
          final legacyClip = DivineVideoClip(
            id: 'legacy_expired',
            video: EditorVideo.file('/tmp/legacy_expired.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: .square,
            originalAspectRatio: 9 / 16,
          );

          await serviceA.saveClip(clipA);
          await serviceB.saveClip(clipB);
          await database.clipsDao.upsertClip(
            id: legacyClip.id,
            orderIndex: 0,
            durationMs: legacyClip.duration.inMilliseconds,
            recordedAt: legacyClip.recordedAt,
            data: jsonEncode(legacyClip.toJson()),
            filePath: 'legacy_expired.mp4',
            thumbnailPath: null,
          );

          await serviceA.softDelete(clipA.id);
          await serviceB.softDelete(clipB.id);
          await database.clipsDao.softDeleteClip(
            id: legacyClip.id,
            deletedAt: DateTime.now(),
          );

          await database.customStatement(
            'UPDATE clips SET deleted_at = ? WHERE id IN (?, ?, ?)',
            [
              DateTime.now()
                      .subtract(const Duration(days: 31))
                      .millisecondsSinceEpoch ~/
                  1000,
              clipA.id,
              clipB.id,
              legacyClip.id,
            ],
          );

          final purged = await serviceA.purgeExpiredTrash();

          expect(purged, 2);
          expect(await database.clipsDao.getClipById(clipA.id), isNull);
          expect(await database.clipsDao.getClipById(legacyClip.id), isNull);
          expect(await database.clipsDao.getClipById(clipB.id), isNotNull);
          expect((await serviceB.getTrashedClips()).map((c) => c.id), [
            clipB.id,
          ]);
        },
      );

      group('files', () {
        late Directory documentsDir;
        late PathProviderPlatform originalPathProvider;
        late _CountingDraftsDao draftsDao;

        setUp(() {
          documentsDir = Directory.systemTemp.createTempSync('clip_trash_');
          originalPathProvider = PathProviderPlatform.instance;
          PathProviderPlatform.instance = MockPathProviderPlatform()
            ..setApplicationDocumentsPath(documentsDir.path);
          draftsDao = _CountingDraftsDao(database);
          service = ClipLibraryService(
            clipsDao: database.clipsDao,
            draftsDao: draftsDao,
            clipCategoriesDao: database.clipCategoriesDao,
          );
        });

        tearDown(() {
          PathProviderPlatform.instance = originalPathProvider;
          if (documentsDir.existsSync()) {
            documentsDir.deleteSync(recursive: true);
          }
        });

        File writeMedia(String name) =>
            File(p.join(documentsDir.path, name))
              ..writeAsBytesSync(const [0, 1, 2, 3]);

        DivineVideoClip recording(String id, {required File video}) =>
            DivineVideoClip(
              id: id,
              video: EditorVideo.file(video.path),
              thumbnailPath: writeMedia('thumb_$id.jpg').path,
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2026, 6, 14),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            );

        Future<void> trashLongAgo(String id) async {
          await service.softDelete(id);
          await database.customStatement(
            'UPDATE clips SET deleted_at = ? WHERE id = ?',
            [
              DateTime.now()
                      .subtract(const Duration(days: 31))
                      .millisecondsSinceEpoch ~/
                  1000,
              id,
            ],
          );
        }

        test('deletes the files of every expired clip without checking '
            'references for each, keeping a recording a library clip still '
            'plays', () async {
          final shared = writeMedia('VID_shared.mp4');
          final orphanGhost = writeMedia('ghost_expired.jpg');
          final sharedGhost = writeMedia('ghost_shared.jpg');
          final expired = [
            recording(
              'expired_1',
              video: writeMedia('VID_expired_1.mp4'),
            ).copyWith(ghostFramePath: orphanGhost.path),
            recording(
              'expired_2',
              video: writeMedia('VID_expired_2.mp4'),
            ).copyWith(ghostFramePath: sharedGhost.path),
            recording('expired_3', video: shared),
          ];
          final kept = recording(
            'kept',
            video: shared,
          ).copyWith(ghostFramePath: sharedGhost.path);
          for (final clip in [...expired, kept]) {
            await service.saveClip(clip);
          }
          for (final clip in expired) {
            await trashLongAgo(clip.id);
          }
          draftsDao.referenceLookups = 0;

          expect(await service.purgeExpiredTrash(), 3);

          for (final clip in expired.take(2)) {
            expect(File(clip.video!.file!.path).existsSync(), isFalse);
            expect(File(clip.thumbnailPath!).existsSync(), isFalse);
          }
          expect(File(expired.last.thumbnailPath!).existsSync(), isFalse);
          expect(orphanGhost.existsSync(), isFalse);
          expect(sharedGhost.existsSync(), isTrue);
          expect(
            shared.existsSync(),
            isTrue,
            reason: 'the library clip kept still plays this recording',
          );
          expect(
            draftsDao.referenceLookups,
            2,
            reason:
                'once to find the files and once right before deleting them; '
                'checking per file rescans every draft for each one',
          );
        });
      });
    });

    group('trash of every account', () {
      late Directory documentsDir;
      late PathProviderPlatform originalPathProvider;
      late ClipLibraryService serviceA;
      late ClipLibraryService serviceB;

      ClipLibraryService libraryOf(String pubkey) => ClipLibraryService(
        clipsDao: database.clipsDao,
        draftsDao: database.draftsDao,
        clipCategoriesDao: database.clipCategoriesDao,
        ownerPubkey: pubkey,
      );

      setUp(() {
        documentsDir = Directory.systemTemp.createTempSync('clip_all_trash_');
        originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(documentsDir.path);
        serviceA = libraryOf('a' * 64);
        serviceB = libraryOf('d' * 64);
      });

      tearDown(() {
        PathProviderPlatform.instance = originalPathProvider;
        documentsDir.deleteSync(recursive: true);
      });

      File media(String name, int bytes) =>
          File(p.join(documentsDir.path, name))
            ..writeAsBytesSync(List.filled(bytes, 0));

      DivineVideoClip clip(String id, {required File video}) => DivineVideoClip(
        id: id,
        video: EditorVideo.file(video.path),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026, 6, 14),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      test('counts what every account deleted, and only what emptying the '
          'trash frees', () async {
        final own = media('VID_own.mp4', 10);
        final other = media('VID_other.mp4', 200);
        final shared = media('VID_shared.mp4', 3000);
        await serviceA.saveClip(clip('own', video: own));
        await serviceB.saveClip(clip('other', video: other));
        await serviceB.saveClip(clip('other_shared', video: shared));
        await serviceA.saveClip(clip('kept', video: shared));

        expect(await serviceA.trashUsage(), ClipTrashUsage.empty);

        await serviceA.softDelete('own');
        expect(
          await serviceA.trashUsage(),
          const ClipTrashUsage(clipCount: 1, bytes: 10),
        );

        await serviceB.softDelete('other');
        await serviceB.softDelete('other_shared');
        expect(
          await serviceA.trashUsage(),
          const ClipTrashUsage(
            clipCount: 3,
            bytes: 210,
            includesOtherAccounts: true,
          ),
        );
      });

      test('counts a clip with an autosave copy once', () async {
        final edited = clip('edited', video: media('VID_edited.mp4', 10));
        await serviceA.saveClip(edited);
        await database.clipsDao.upsertClip(
          id: '${VideoEditorConstants.autoSaveId}:edited',
          draftId: VideoEditorConstants.autoSaveId,
          orderIndex: 0,
          durationMs: edited.duration.inMilliseconds,
          recordedAt: edited.recordedAt,
          data: jsonEncode(edited.toJson()),
          filePath: 'VID_edited.mp4',
          thumbnailPath: null,
          ownerPubkey: 'a' * 64,
        );
        await serviceA.softDelete('edited');

        expect(
          await serviceA.trashUsage(),
          const ClipTrashUsage(clipCount: 1, bytes: 10),
        );
      });

      test('empties the trash of every account and keeps what a clip outside '
          'it uses', () async {
        final own = media('VID_own.mp4', 10);
        final other = media('VID_other.mp4', 200);
        final shared = media('VID_shared.mp4', 3000);
        await serviceA.saveClip(clip('own', video: own));
        await serviceB.saveClip(clip('other', video: other));
        await serviceB.saveClip(clip('other_shared', video: shared));
        await serviceA.saveClip(clip('kept', video: shared));
        await serviceA.softDelete('own');
        await serviceB.softDelete('other');
        await serviceB.softDelete('other_shared');

        expect(await serviceA.emptyTrashOfAllAccounts(), 3);

        expect(own.existsSync(), isFalse);
        expect(other.existsSync(), isFalse);
        expect(shared.existsSync(), isTrue);
        expect(await serviceB.getTrashedClips(), isEmpty);
        expect((await serviceA.getAllClips()).map((c) => c.id), ['kept']);
        expect(await serviceA.trashUsage(), ClipTrashUsage.empty);
      });
    });

    group('purgeOrphanedDraftClips', () {
      late Directory documentsDir;
      late PathProviderPlatform originalPathProvider;
      late DraftStorageService draftService;

      setUp(() {
        documentsDir = Directory.systemTemp.createTempSync('clip_orphans_');
        originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(documentsDir.path);
        draftService = DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );
      });

      tearDown(() {
        PathProviderPlatform.instance = originalPathProvider;
        if (documentsDir.existsSync()) {
          documentsDir.deleteSync(recursive: true);
        }
      });

      File writeMedia(String name) =>
          File(p.join(documentsDir.path, name))
            ..writeAsBytesSync(const [0, 1, 2, 3]);

      DivineVideoClip recording(String id, {File? thumbnail}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file(writeMedia('VID_$id.mp4').path),
            thumbnailPath: thumbnail?.path,
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026, 6, 14),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

      File videoOf(DivineVideoClip clip) =>
          File(p.join(documentsDir.path, 'VID_${clip.id}.mp4'));

      Future<void> saveDraft(String id, List<DivineVideoClip> clips) =>
          draftService.saveDraft(
            DivineVideoDraft.create(
              id: id,
              clips: clips,
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: '',
            ),
          );

      // What deleteDraft did from 1.0.6 through 1.0.16: only the draft row.
      Future<void> deleteDraftRowOnly(String id) => database.customStatement(
        'DELETE FROM drafts WHERE id = ?',
        [id],
      );

      test('reclaims recordings only a deleted draft referenced', () async {
        final thumbnail = writeMedia('thumb_orphan.jpg');
        final orphan = recording('orphan', thumbnail: thumbnail);
        final shared = recording('shared');
        await service.saveClip(shared);
        await saveDraft('draft_1781000000000', [orphan, shared]);
        await deleteDraftRowOnly('draft_1781000000000');

        expect(await service.purgeOrphanedDraftClips(), 2);

        expect(videoOf(orphan).existsSync(), isFalse);
        expect(thumbnail.existsSync(), isFalse);
        expect(
          videoOf(shared).existsSync(),
          isTrue,
          reason: 'a library clip still plays this recording',
        );
        expect((await service.getAllClips()).map((c) => c.id), ['shared']);
        expect(await service.purgeOrphanedDraftClips(), 0);
      });

      test('keeps autosave rows and the rows of existing drafts', () async {
        final autosaved = recording('autosaved');
        final drafted = recording('drafted');
        await saveDraft(VideoEditorConstants.autoSaveId, [autosaved]);
        await deleteDraftRowOnly(VideoEditorConstants.autoSaveId);
        await saveDraft('draft_1782000000000', [drafted]);

        expect(await service.purgeOrphanedDraftClips(), 0);

        expect(videoOf(autosaved).existsSync(), isTrue);
        expect(videoOf(drafted).existsSync(), isTrue);
        expect((await service.getAllClips()).map((c) => c.id), ['autosaved']);
        expect(
          await database.clipsDao.getClipsByDraftId('draft_1782000000000'),
          hasLength(1),
        );
      });
    });

    group('recoverMissingAssets', () {
      late Directory documentsDir;
      late PathProviderPlatform originalPathProvider;
      late ProVideoEditor originalVideoEditor;
      late _RecordingFrameExtractor extractor;

      setUp(() {
        documentsDir = Directory.systemTemp.createTempSync('clip_recovery_');
        originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(documentsDir.path);
        originalVideoEditor = ProVideoEditor.instance;
        extractor = _RecordingFrameExtractor();
        ProVideoEditor.instance = extractor;
      });

      tearDown(() {
        ProVideoEditor.instance = originalVideoEditor;
        PathProviderPlatform.instance = originalPathProvider;
        if (documentsDir.existsSync()) {
          documentsDir.deleteSync(recursive: true);
        }
      });

      DivineVideoClip clipWithoutAssets(String id, {DateTime? recordedAt}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file(p.join(documentsDir.path, 'VID_$id.mp4')),
            duration: const Duration(seconds: 2),
            recordedAt: recordedAt ?? DateTime(2026, 6, 14),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          );

      test(
        'skips an empty source without spending any decoder calls',
        () async {
          final empty = clipWithoutAssets('empty');
          File(empty.video!.file!.path).createSync();
          await service.saveClip(empty);
          await service.recoverMissingAssets(await service.getAllClips());
          expect(extractor.videoPaths, isEmpty);
          final remaining = (await service.getAllClips()).single;
          expect(remaining.assetRecoveryAttempts, 1);
          expect(remaining.ghostFramePath, isNull);
          expect(remaining.thumbnailPath, isNull);
        },
      );

      test(
        'skips a clip whose video file is gone and recovers the rest',
        () async {
          final present = clipWithoutAssets('present');
          File(present.video!.file!.path).writeAsBytesSync(const [0, 1, 2, 3]);
          await service.saveClip(present);
          // Newer, so getAllClips lists it first and recovery reaches it before
          // the clip that can still be recovered.
          await service.saveClip(
            clipWithoutAssets('gone', recordedAt: DateTime(2026, 6, 15)),
          );

          final clips = await service.recoverMissingAssets(
            await service.getAllClips(),
          );

          expect(extractor.videoPaths.toSet(), {present.video!.file!.path});
          final gone = clips.singleWhere((clip) => clip.id == 'gone');
          expect(gone.thumbnailPath, isNull);
          expect(gone.ghostFramePath, isNull);
          final recovered = clips.singleWhere((clip) => clip.id == 'present');
          expect(recovered.thumbnailPath, isNotNull);
          expect(recovered.ghostFramePath, isNotNull);
        },
      );

      test(
        'logs one warning naming every clip whose video file is gone',
        () async {
          final logCapture = LogCaptureService();
          await logCapture.clearAllLogs();
          addTearDown(logCapture.clearAllLogs);
          await service.saveClip(clipWithoutAssets('gone-a'));
          await service.saveClip(clipWithoutAssets('gone-b'));

          await service.recoverMissingAssets(await service.getAllClips());

          final warnings = logCapture
              .getRecentLogs()
              .where((entry) => entry.name == 'ClipLibraryService')
              .where((entry) => entry.level == LogLevel.warning);
          expect(warnings, hasLength(1));
          expect(
            warnings.single.message,
            allOf(contains('gone-a'), contains('gone-b')),
          );
        },
      );

      test(
        'returns the same list when every incomplete clip is skipped',
        () async {
          await service.saveClip(clipWithoutAssets('gone'));
          final clips = await service.getAllClips();
          expect(clips, hasLength(1));

          final result = await service.recoverMissingAssets(clips);

          // ClipsLibraryBloc refreshes the grid only when it gets a new list
          // back, so a load that recovers nothing must return the same one.
          expect(result, same(clips));
        },
      );

      test(
        'rebuilds a thumbnail whose file is gone while the video is there',
        () async {
          final clip = clipWithoutAssets('evicted');
          File(clip.video!.file!.path).writeAsBytesSync(const [0, 1, 2, 3]);
          final ghost = File(p.join(documentsDir.path, 'ghost.jpg'))
            ..writeAsBytesSync(const [0]);
          final missingThumbnail = p.join(documentsDir.path, 'gone.jpg');
          await service.saveClip(
            clip.copyWith(
              thumbnailPath: missingThumbnail,
              ghostFramePath: ghost.path,
              assetRecoveryAttempts: 2,
            ),
          );

          final clips = await service.recoverMissingAssets(
            await service.getAllClips(),
          );

          final recovered = clips.single;
          expect(recovered.thumbnailPath, isNot(missingThumbnail));
          expect(File(recovered.thumbnailPath!).existsSync(), isTrue);
          expect(recovered.ghostFramePath, ghost.path);
          // A recovered clip starts over, should its thumbnail go again.
          expect(recovered.assetRecoveryAttempts, 0);
        },
      );

      test('gives up on a clip after the last attempt', () async {
        await service.saveClip(clipWithoutAssets('gone'));

        for (var load = 0; load < 5; load++) {
          await service.recoverMissingAssets(await service.getAllClips());
        }

        final clip = (await service.getAllClips()).single;
        expect(
          clip.assetRecoveryAttempts,
          ClipLibraryConstants.maxAssetRecoveryAttempts,
        );
        expect(ClipLibraryService.needsAssetRecovery(clip), isFalse);
      });

      test(
        'counts attempts on a clip only the autosave draft holds',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          await draftService.saveDraft(
            DivineVideoDraft.create(
              id: VideoEditorConstants.autoSaveId,
              clips: [clipWithoutAssets('just-recorded')],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: '',
            ),
          );

          for (var load = 0; load < 5; load++) {
            await service.recoverMissingAssets(await service.getAllClips());
          }

          final clip = (await service.getAllClips()).single;
          expect(
            clip.assetRecoveryAttempts,
            ClipLibraryConstants.maxAssetRecoveryAttempts,
          );
          expect(ClipLibraryService.needsAssetRecovery(clip), isFalse);
        },
      );

      test('leaves a stop-motion clip without a ghost frame alone', () {
        final clip = DivineVideoClip(
          id: 'sm_clip',
          stopMotionFrames: const [
            StopMotionClipFrame(
              path: '/tmp/frame0.jpg',
              duration: Duration(milliseconds: 167),
            ),
          ],
          duration: const Duration(milliseconds: 167),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        expect(ClipLibraryService.needsAssetRecovery(clip), isFalse);
      });
    });

    group('getAllClips', () {
      test('returns empty list when no clips saved', () async {
        final clips = await service.getAllClips();
        expect(clips, isEmpty);
      });

      test('returns clips sorted by creation date (newest first)', () async {
        final oldClip = DivineVideoClip(
          id: 'old_clip',
          video: EditorVideo.file('/tmp/old.mp4'),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime.now().subtract(const Duration(days: 1)),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        final newClip = DivineVideoClip(
          id: 'new_clip',
          video: EditorVideo.file('/tmp/new.mp4'),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(oldClip);
        await service.saveClip(newClip);

        final clips = await service.getAllClips();
        expect(clips.first.id, 'new_clip');
        expect(clips.last.id, 'old_clip');
      });

      test('skips a corrupt clip and still returns valid ones', () async {
        final validClip = DivineVideoClip(
          id: 'valid_clip',
          video: EditorVideo.file('/tmp/valid.mp4'),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );
        await service.saveClip(validClip);

        // Insert a corrupt row directly: its JSON has no filePath, so
        // DivineVideoClip.fromJson throws. It must be skipped, not wipe the
        // whole library load (regression for #fix/drafts-clips-fail-to-load).
        final corruptData = validClip.toJson()
          ..['id'] = 'corrupt_clip'
          ..['filePath'] = null;
        await database.clipsDao.upsertClip(
          id: 'corrupt_clip',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime.now(),
          data: jsonEncode(corruptData),
          filePath: null,
          thumbnailPath: null,
        );

        final clips = await service.getAllClips();
        expect(clips.map((c) => c.id), ['valid_clip']);
      });

      test('throws when the library cannot be read', () async {
        await database.customStatement('DROP TABLE clips');

        await expectLater(service.getAllClips(), throwsA(isA<Exception>()));
      });
    });

    group('findImportedClipOf', () {
      const vineAuthor =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const vineEventId =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

      final vine = models.VideoEvent(
        id: vineEventId,
        pubkey: vineAuthor,
        createdAt: 1451606400,
        content: 'classic vine',
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          1451606400 * 1000,
          isUtc: true,
        ),
        videoUrl: 'https://cdn.example.com/classic.mp4',
        rawTags: const {'platform': 'vine'},
        vineId: 'vine-123',
        addressableDTag: 'vine-123',
      );

      late Directory documentsDir;
      late PathProviderPlatform originalPathProvider;

      setUp(() {
        documentsDir = Directory.systemTemp.createTempSync('clip_import_');
        originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(documentsDir.path);
      });

      tearDown(() {
        PathProviderPlatform.instance = originalPathProvider;
        if (documentsDir.existsSync()) {
          documentsDir.deleteSync(recursive: true);
        }
      });

      /// A clip imported from [vine], with its video file written to disk
      /// unless [videoOnDisk] is false.
      DivineVideoClip clipOf({
        required String id,
        required DateTime recordedAt,
        bool importedSource = true,
        String? eventId = vineEventId,
        String? addressableId,
        bool videoOnDisk = true,
      }) {
        final videoFile = File(p.join(documentsDir.path, '$id.mp4'));
        if (videoOnDisk) videoFile.writeAsBytesSync(const [0, 1, 2, 3]);
        return DivineVideoClip(
          id: id,
          video: EditorVideo.file(videoFile.path),
          duration: const Duration(seconds: 6),
          recordedAt: recordedAt,
          targetAspectRatio: .square,
          originalAspectRatio: 1,
          importedSource: importedSource,
          sourceCredits: [
            models.ClipSourceCredit(
              authorPubkey: vineAuthor,
              eventId: eventId,
              addressableId: addressableId,
            ),
          ],
        );
      }

      test('returns null when nothing was imported from the video', () async {
        expect(await service.findImportedClipOf(vine), isNull);
      });

      test('returns the clip imported from the video', () async {
        await service.saveClip(
          clipOf(id: 'classic_vine_vine-123_1', recordedAt: DateTime(2026)),
        );

        final found = await service.findImportedClipOf(vine);

        expect(found?.id, 'classic_vine_vine-123_1');
      });

      test('returns an archived import with its archive time', () async {
        await service.saveClip(
          clipOf(id: 'classic_vine_vine-123_1', recordedAt: DateTime(2026)),
        );
        await service.setClipArchived(
          clipId: 'classic_vine_vine-123_1',
          archived: true,
        );

        final found = await service.findImportedClipOf(vine);

        expect(found?.id, 'classic_vine_vine-123_1');
        expect(found?.archivedAt, isNotNull);
      });

      test("matches an import by the video's addressable id", () async {
        await service.saveClip(
          clipOf(
            id: 'classic_vine_vine-123_1',
            recordedAt: DateTime(2026),
            eventId: 'an-older-edit-of-the-post',
            addressableId: vine.addressableId,
          ),
        );

        final found = await service.findImportedClipOf(vine);

        expect(vine.addressableId, isNotNull);
        expect(found?.id, 'classic_vine_vine-123_1');
      });

      test('returns the newest of several imports', () async {
        await service.saveClip(
          clipOf(id: 'classic_vine_vine-123_1', recordedAt: DateTime(2025)),
        );
        await service.saveClip(
          clipOf(id: 'classic_vine_vine-123_2', recordedAt: DateTime(2026)),
        );

        final found = await service.findImportedClipOf(vine);

        expect(found?.id, 'classic_vine_vine-123_2');
      });

      test(
        'returns the newest import whatever order they were saved in',
        () async {
          await service.saveClip(
            clipOf(id: 'classic_vine_vine-123_b', recordedAt: DateTime(2026)),
          );
          await service.saveClip(
            clipOf(id: 'classic_vine_vine-123_a', recordedAt: DateTime(2025)),
          );

          final found = await service.findImportedClipOf(vine);

          expect(found?.id, 'classic_vine_vine-123_b');
        },
      );

      test('ignores a merged clip that kept the import flag', () async {
        await service.saveClip(
          clipOf(id: 'merged_2', recordedAt: DateTime(2026)),
        );

        expect(await service.findImportedClipOf(vine), isNull);
      });

      test('ignores the halves of a split import in the autosave', () async {
        final draftService = DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );
        // The editor's split copies the import, keeping its flag and credit.
        final import = clipOf(
          id: 'classic_vine_vine-123_1',
          recordedAt: DateTime(2026),
        );
        await draftService.saveDraft(
          DivineVideoDraft.create(
            id: VideoEditorConstants.autoSaveId,
            clips: [
              import.copyWith(
                id: '1767225600000000_start',
                duration: const Duration(seconds: 3),
              ),
              import.copyWith(
                id: '1767225600000000_end',
                trimStart: const Duration(seconds: 3),
                minTrimStart: const Duration(seconds: 3),
              ),
            ],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: '',
          ),
        );
        expect(
          (await service.getAllClips()).map((c) => c.id),
          containsAll(['1767225600000000_start', '1767225600000000_end']),
        );

        expect(await service.findImportedClipOf(vine), isNull);
      });

      test(
        'ignores a split half the recorder detached and the trash restored',
        () async {
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          final startHalf =
              clipOf(
                id: 'classic_vine_vine-123_1',
                recordedAt: DateTime(2026),
              ).copyWith(
                id: '1767225600000000_start',
                duration: const Duration(seconds: 3),
              );
          DivineVideoDraft autosave(List<DivineVideoClip> clips) =>
              DivineVideoDraft.create(
                id: VideoEditorConstants.autoSaveId,
                clips: clips,
                title: '',
                description: '',
                hashtags: const {},
                selectedApproach: '',
              );

          await draftService.saveDraft(autosave([startHalf]));
          // The recorder's delete detaches the autosave copy from its draft,
          // and the restore brings it back as a row with no draft.
          await service.softDelete(startHalf.id, clearDraftId: true);
          await draftService.saveDraft(autosave(const []));
          await draftService.deleteDraft(VideoEditorConstants.autoSaveId);
          await service.restore(startHalf.id);
          expect(
            (await database.clipsDao.getLibraryClips()).map((row) => row.id),
            ['${VideoEditorConstants.autoSaveId}:${startHalf.id}'],
          );

          expect(await service.findImportedClipOf(vine), isNull);
        },
      );

      test(
        'ignores a trimmed copy of an import saved to the library',
        () async {
          await service.saveClip(
            clipOf(
              id: '1767225600000000_end',
              recordedAt: DateTime(2026),
            ).copyWith(
              trimStart: const Duration(seconds: 3),
              minTrimStart: const Duration(seconds: 3),
            ),
          );

          expect(await service.findImportedClipOf(vine), isNull);
        },
      );

      test('ignores a derived clip carrying the same credit', () async {
        await service.saveClip(
          clipOf(
            id: 'merged_1',
            recordedAt: DateTime(2026),
            importedSource: false,
          ),
        );

        expect(await service.findImportedClipOf(vine), isNull);
      });

      test('ignores a trashed import', () async {
        await service.saveClip(
          clipOf(id: 'classic_vine_vine-123_1', recordedAt: DateTime(2026)),
        );
        await service.softDelete('classic_vine_vine-123_1');

        expect(await service.findImportedClipOf(vine), isNull);
      });

      test('ignores an import whose video file is gone', () async {
        await service.saveClip(
          clipOf(
            id: 'classic_vine_vine-123_1',
            recordedAt: DateTime(2026),
            videoOnDisk: false,
          ),
        );

        expect(await service.findImportedClipOf(vine), isNull);
      });

      test(
        'returns an older import when the newest one has lost its file',
        () async {
          await service.saveClip(
            clipOf(id: 'classic_vine_vine-123_1', recordedAt: DateTime(2025)),
          );
          await service.saveClip(
            clipOf(
              id: 'classic_vine_vine-123_2',
              recordedAt: DateTime(2026),
              videoOnDisk: false,
            ),
          );

          final found = await service.findImportedClipOf(vine);

          expect(found?.id, 'classic_vine_vine-123_1');
        },
      );

      test('ignores an import of another video', () async {
        await service.saveClip(
          clipOf(
            id: 'classic_vine_other_1',
            recordedAt: DateTime(2026),
            eventId: 'another-event-id',
          ),
        );

        expect(await service.findImportedClipOf(vine), isNull);
      });
    });

    group('belongsToAnotherAccount', () {
      const pubkeyA =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const pubkeyB =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

      ClipLibraryService serviceFor(String? owner) => ClipLibraryService(
        clipsDao: database.clipsDao,
        draftsDao: database.draftsDao,
        clipCategoriesDao: database.clipCategoriesDao,
        ownerPubkey: owner,
      );

      DivineVideoClip clipWithId(String id) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('/tmp/$id.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime.now(),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      test("is true for a clip in another account's library", () async {
        await serviceFor(pubkeyA).saveClip(clipWithId('shared_id'));

        expect(
          await serviceFor(pubkeyB).belongsToAnotherAccount('shared_id'),
          isTrue,
        );
      });

      test("is false for a clip in the library's own account", () async {
        await serviceFor(pubkeyA).saveClip(clipWithId('own_id'));

        expect(
          await serviceFor(pubkeyA).belongsToAnotherAccount('own_id'),
          isFalse,
        );
      });

      test('is false for a legacy clip with no owner', () async {
        await serviceFor(null).saveClip(clipWithId('legacy_id'));

        expect(
          await serviceFor(pubkeyB).belongsToAnotherAccount('legacy_id'),
          isFalse,
        );
      });

      test('is false for a clip that does not exist', () async {
        expect(
          await serviceFor(pubkeyB).belongsToAnotherAccount('missing'),
          isFalse,
        );
      });

      test('is false for a library with no account', () async {
        await serviceFor(pubkeyA).saveClip(clipWithId('a_id'));

        expect(
          await serviceFor(null).belongsToAnotherAccount('a_id'),
          isFalse,
        );
      });
    });

    group('getClipById', () {
      test('returns clip when found', () async {
        final clip = DivineVideoClip(
          id: 'find_me',
          video: EditorVideo.file('/tmp/test.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        final found = await service.getClipById('find_me');

        expect(found, isNotNull);
        expect(found!.id, 'find_me');
        expect(found.targetAspectRatio, models.AspectRatio.vertical);
      });

      test('returns null when clip not found', () async {
        final found = await service.getClipById('nonexistent');
        expect(found, isNull);
      });

      test('reports a clip in the trash as deleted', () async {
        final clip = DivineVideoClip(
          id: 'trashed_clip',
          video: EditorVideo.file('/tmp/test.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        await service.saveClip(clip);
        expect((await service.getClipById('trashed_clip'))!.deletedAt, isNull);

        await service.softDelete('trashed_clip');

        expect(
          (await service.getClipById('trashed_clip'))!.deletedAt,
          isNotNull,
        );
      });

      test('returns null for a corrupt clip row', () async {
        final validClip = DivineVideoClip(
          id: 'corrupt_clip',
          video: EditorVideo.file('/tmp/corrupt.mp4'),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime.now(),
          targetAspectRatio: .square,
          originalAspectRatio: 9 / 16,
        );

        // Drop the filePath so DivineVideoClip.fromJson throws. getClipById
        // must skip-and-log and return null instead of throwing out of the
        // lookup, matching the list loaders' behaviour.
        final corruptData = validClip.toJson()..['filePath'] = null;
        await database.clipsDao.upsertClip(
          id: 'corrupt_clip',
          orderIndex: 0,
          durationMs: 1000,
          recordedAt: DateTime.now(),
          data: jsonEncode(corruptData),
          filePath: null,
          thumbnailPath: null,
        );

        expect(await service.getClipById('corrupt_clip'), isNull);
      });
    });

    group('recording hashes', () {
      final recordingHash = 'a' * 64;
      final keyedTakeHash = 'b' * 64;
      final editSourceHash = 'c' * 64;
      const key = ClipChromaKey(
        key: ChromaKey.greenScreen(backgroundColor: Color(0xFF203040)),
      );

      DivineVideoClip take(String id, String file) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('/tmp/$file'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      test('notes the hash on the library entry and keeps the rest', () async {
        await service.saveClip(
          take('take', 'take.mp4').copyWith(libraryTitle: 'Beach'),
        );

        final updated = await service.rememberRecordingHash(
          clipId: 'take',
          fileName: 'take.mp4',
          sha256: recordingHash,
        );

        expect(updated, isTrue);
        final entry = await service.getClipById('take');
        expect(entry?.recordingSha256, recordingHash);
        expect(entry?.libraryTitle, 'Beach');
      });

      test('notes the hash on an entry whose key was baked first', () async {
        await service.saveClip(
          take('take', 'keyed.mp4').copyWith(
            chromaKey: key,
            chromaKeySourcePath: '/tmp/raw.mp4',
          ),
        );

        final updated = await service.rememberRecordingHash(
          clipId: 'take',
          fileName: 'raw.mp4',
          sha256: recordingHash,
        );

        expect(updated, isTrue);
        expect(
          (await service.getClipById('take'))?.recordingSha256,
          recordingHash,
        );
      });

      test('keeps the hash when a copy read before it is saved', () async {
        await service.saveClip(take('take', 'take.mp4'));
        // Read while the capture proof is still out, as asset recovery does
        // when the library opens right after a take.
        final stale = (await service.getClipById('take'))!;
        await service.rememberRecordingHash(
          clipId: 'take',
          fileName: 'take.mp4',
          sha256: recordingHash,
        );

        await service.saveClip(stale.copyWith(thumbnailPath: '/tmp/take.jpg'));

        final entry = await service.getClipById('take');
        expect(entry?.thumbnailPath, endsWith('take.jpg'));
        expect(entry?.recordingSha256, recordingHash);
      });

      // The recorder's second save, a chroma-key bake and asset recovery can
      // all be saving a copy read earlier at the moment the proof comes back.
      for (final noteFirst in [false, true]) {
        test('keeps a hash noted while a save of an older copy is in flight '
            '(${noteFirst ? 'noted' : 'saved'} first)', () async {
          await service.saveClip(take('take', 'take.mp4'));
          final stale = (await service.getClipById('take'))!;

          Future<void> save() =>
              service.saveClip(stale.copyWith(thumbnailPath: '/tmp/take.jpg'));
          Future<bool> note() => service.rememberRecordingHash(
            clipId: 'take',
            fileName: 'take.mp4',
            sha256: recordingHash,
          );
          await Future.wait<Object?>(
            noteFirst ? [note(), save()] : [save(), note()],
          );

          final entry = await service.getClipById('take');
          expect(entry?.thumbnailPath, endsWith('take.jpg'));
          expect(entry?.recordingSha256, recordingHash);
        });
      }

      test('keeps a trashed entry in the trash', () async {
        await service.saveClip(take('take', 'take.mp4'));
        await service.softDelete('take');

        await service.rememberRecordingHash(
          clipId: 'take',
          fileName: 'take.mp4',
          sha256: recordingHash,
        );

        expect(await service.getAllClips(), isEmpty);
        expect(
          (await service.getTrashedClips()).single.recordingSha256,
          recordingHash,
        );
      });

      test('does not bring back a deleted clip', () async {
        final updated = await service.rememberRecordingHash(
          clipId: 'take',
          fileName: 'take.mp4',
          sha256: recordingHash,
        );

        expect(updated, isFalse);
        expect(await service.getClipById('take'), isNull);
      });

      test('maps every file a stored hash describes to it', () async {
        await service.saveClip(
          take(
            'recording',
            'take.mp4',
          ).copyWith(recordingSha256: recordingHash),
        );
        await service.saveClip(
          take('keyed', 'keyed.mp4').copyWith(
            chromaKey: key,
            chromaKeySourcePath: '/tmp/raw.mp4',
            recordingSha256: keyedTakeHash,
          ),
        );
        await service.saveClip(
          take('freeze', 'freeze.mp4').copyWith(
            derivedFrom: [
              C2paEditSource(
                path: '/tmp/source.mp4',
                recordingSha256: editSourceHash,
              ),
            ],
          ),
        );
        await service.saveClip(take('imported', 'imported.mp4'));

        expect(await service.recordingHashesByFileName(), {
          'take.mp4': {recordingHash},
          'keyed.mp4': {keyedTakeHash},
          'raw.mp4': {keyedTakeHash},
          'source.mp4': {editSourceHash},
        });
      });
    });

    group('recordLateProof', () {
      const unsignedProof = NativeProofData(videoHash: 'hash-before-signing');
      const lateProof = NativeProofData(
        videoHash: 'hash-after-signing',
        c2paManifestId: 'urn:c2pa:late',
      );

      DivineVideoClip take(String id, String file) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('/tmp/$file'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
        proofManifestJson: jsonEncode(unsignedProof),
      );

      String? manifestOf(DivineVideoClip? clip) => NativeProofData.fromJson(
        jsonDecode(clip!.proofManifestJson!) as Map<String, dynamic>,
      ).c2paManifestId;

      test('writes the proof onto every entry that plays the file', () async {
        final recording = take('take', 'take.mp4').copyWith(
          libraryTitle: 'Beach',
        );
        await service.saveClip(recording);
        await DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        ).saveDraft(
          DivineVideoDraft.create(
            id: VideoEditorConstants.autoSaveId,
            clips: [recording],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: '',
          ),
        );
        await service.saveClip(take('other', 'other.mp4'));

        final updated = await service.recordLateProof(
          fileName: 'take.mp4',
          proof: lateProof,
        );

        expect(updated, 2);
        final entry = await service.getClipById('take');
        expect(manifestOf(entry), 'urn:c2pa:late');
        expect(entry?.libraryTitle, 'Beach');
        expect(
          manifestOf(
            await service.getClipById(
              '${VideoEditorConstants.autoSaveId}:take',
            ),
          ),
          'urn:c2pa:late',
        );
        expect(manifestOf(await service.getClipById('other')), isNull);
      });

      test('keeps the proof when a copy read before it is saved', () async {
        final recording = take('take', 'take.mp4');
        await service.saveClip(recording);
        await service.recordLateProof(fileName: 'take.mp4', proof: lateProof);

        await service.saveClip(
          recording.copyWith(thumbnailPath: '/tmp/take_thumb.jpg'),
        );

        final entry = await service.getClipById('take');
        expect(manifestOf(entry), 'urn:c2pa:late');
        expect(entry?.thumbnailPath, endsWith('take_thumb.jpg'));
      });

      test(
        'leaves an entry that plays another file by the time it is rewritten',
        () async {
          await service.saveClip(take('take', 'take.mp4'));
          // The lookup finds entries by their file_path column, but the
          // entry's data moved on to another file before the rewrite ran.
          await database.clipsDao.rewriteClipData(
            id: 'take',
            rewrite: (_) => jsonEncode(take('take', 'moved.mp4').toJson()),
          );

          final updated = await service.recordLateProof(
            fileName: 'take.mp4',
            proof: lateProof,
          );

          expect(updated, 0);
          expect(manifestOf(await service.getClipById('take')), isNull);
        },
      );

      test('takes the saved proof once the clip plays another file', () async {
        await service.saveClip(take('take', 'take.mp4'));
        await service.recordLateProof(fileName: 'take.mp4', proof: lateProof);

        await service.saveClip(take('take', 'baked.mp4'));

        expect(manifestOf(await service.getClipById('take')), isNull);
      });
    });

    group('gallery backups', () {
      DivineVideoClip take() => DivineVideoClip(
        id: 'take',
        video: EditorVideo.file('/tmp/take.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      ClipGalleryBackup backup(ClipGalleryBackupStatus status) =>
          ClipGalleryBackup(status: status, recordingPath: '/tmp/take.mp4');

      test('notes the state on the library entry and keeps the rest', () async {
        await service.saveClip(take().copyWith(libraryTitle: 'Beach'));

        final updated = await service.setGalleryBackup(
          clipId: 'take',
          backup: backup(ClipGalleryBackupStatus.pending),
        );

        expect(updated, isTrue);
        final entry = await service.getClipById('take');
        expect(entry?.galleryBackup?.status, ClipGalleryBackupStatus.pending);
        expect(entry?.galleryBackup?.recordingPath, endsWith('take.mp4'));
        expect(entry?.libraryTitle, 'Beach');
      });

      test("keeps the entry's state over a copy read before it changed, so "
          'a recording is not copied twice', () async {
        await service.saveClip(take());
        await service.setGalleryBackup(
          clipId: 'take',
          backup: backup(ClipGalleryBackupStatus.pending),
        );
        final stale = (await service.getClipById('take'))!;
        await service.setGalleryBackup(
          clipId: 'take',
          backup: backup(ClipGalleryBackupStatus.saved),
        );

        await service.saveClip(stale.copyWith(thumbnailPath: '/tmp/take.jpg'));

        final entry = await service.getClipById('take');
        expect(entry?.thumbnailPath, endsWith('take.jpg'));
        expect(entry?.galleryBackup?.status, ClipGalleryBackupStatus.saved);
      });

      test('clears the state', () async {
        await service.saveClip(take());
        await service.setGalleryBackup(
          clipId: 'take',
          backup: backup(ClipGalleryBackupStatus.pending),
        );

        await service.setGalleryBackup(clipId: 'take', backup: null);

        expect((await service.getClipById('take'))?.galleryBackup, isNull);
      });
    });

    group('clearAllClips', () {
      test('removes all clips', () async {
        for (var i = 0; i < 5; i++) {
          await service.saveClip(
            DivineVideoClip(
              id: 'clip_$i',
              video: EditorVideo.file('/tmp/video_$i.mp4'),
              duration: const Duration(seconds: 1),
              recordedAt: DateTime.now(),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          );
        }

        expect((await service.getAllClips()).length, 5);

        await service.clearAllClips();
        expect((await service.getAllClips()).length, 0);
      });

      test('removes trashed clips too', () async {
        final clip = DivineVideoClip(
          id: 'trashed_clip',
          video: EditorVideo.file('/tmp/trashed_clip.mp4'),
          duration: const Duration(seconds: 1),
          recordedAt: DateTime.now(),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );

        await service.saveClip(clip);
        await service.softDelete('trashed_clip');

        expect((await service.getTrashedClips()).length, 1);

        await service.clearAllClips();

        expect((await service.getAllClips()).length, 0);
        expect((await service.getTrashedClips()).length, 0);
      });
    });

    group('stop-motion autosave-row cleanup', () {
      // Stop-motion frame paths are persisted as basenames resolved against the
      // documents directory. Use a UNIQUE temp dir per test and mock the path
      // provider to point at it, so this group never touches the shared
      // `/tmp/documents` — otherwise its recursive cleanup races the
      // draft_storage suite's use of the same path when `flutter test` runs the
      // files concurrently.
      late Directory documentsDir;
      late PathProviderPlatform originalPathProvider;
      late DraftStorageService draftService;

      setUp(() {
        documentsDir = Directory.systemTemp.createTempSync('clip_library_sm');
        originalPathProvider = PathProviderPlatform.instance;
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(documentsDir.path);
        draftService = DraftStorageService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
        );
      });

      tearDown(() {
        PathProviderPlatform.instance = originalPathProvider;
        if (documentsDir.existsSync()) {
          documentsDir.deleteSync(recursive: true);
        }
      });

      File writeFrame(String name) {
        final file = File(p.join(documentsDir.path, name));
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(const [0, 1, 2, 3]);
        return file;
      }

      DivineVideoClip stopMotionSet(
        List<File> frames, {
        String id = 'sm_set',
      }) => DivineVideoClip(
        id: id,
        stopMotionFrames: [
          for (final frame in frames)
            StopMotionClipFrame(
              path: frame.path,
              duration: const Duration(milliseconds: 167),
            ),
        ],
        thumbnailPath: frames.first.path,
        duration: Duration(milliseconds: frames.length * 167),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      // Recreate the two rows a set ends up with after going through the
      // editor: a library row (recorder) and a `<autoSaveId>:<clipId>` row
      // (editor autosave draft).
      Future<void> saveThroughEditor(DivineVideoClip clip) async {
        await service.saveClip(clip);
        await draftService.saveDraft(
          DivineVideoDraft.create(
            id: VideoEditorConstants.autoSaveId,
            clips: [clip],
            title: '',
            description: '',
            hashtags: const {},
            selectedApproach: 'stop_motion',
          ),
        );
      }

      test(
        'hardDelete removes the autosave-draft row and its frame files',
        () async {
          final frame0 = writeFrame('hard_f0.jpg');
          final frame1 = writeFrame('hard_f1.jpg');
          final clip = stopMotionSet([frame0, frame1], id: 'sm_hard');
          final autosaveRowId = '${VideoEditorConstants.autoSaveId}:${clip.id}';

          await saveThroughEditor(clip);
          expect((await service.getAllClips()).length, 1);
          expect(await database.clipsDao.getClipById(autosaveRowId), isNotNull);

          await service.hardDelete(clip.id);

          expect(await service.getAllClips(), isEmpty);
          expect(await database.clipsDao.getClipById(clip.id), isNull);
          expect(
            await database.clipsDao.getClipById(autosaveRowId),
            isNull,
            reason:
                'the mirrored autosave-draft row must not survive '
                'hardDelete',
          );
          expect(
            frame0.existsSync(),
            isFalse,
            reason:
                'with no row left referencing them, the frame files must '
                'be reaped',
          );
          expect(frame1.existsSync(), isFalse);
        },
      );

      test(
        'clearAllClips removes autosave-draft rows and their frame files',
        () async {
          final frame0 = writeFrame('clear_f0.jpg');
          final frame1 = writeFrame('clear_f1.jpg');
          final clip = stopMotionSet([frame0, frame1], id: 'sm_clear');
          final autosaveRowId = '${VideoEditorConstants.autoSaveId}:${clip.id}';

          await saveThroughEditor(clip);
          expect((await service.getAllClips()).length, 1);
          expect(await database.clipsDao.getClipById(autosaveRowId), isNotNull);

          await service.clearAllClips();

          expect(await service.getAllClips(), isEmpty);
          expect(
            await database.clipsDao.getClipById(autosaveRowId),
            isNull,
            reason: 'clearing the library must also drop autosave-backed rows',
          );
          expect(
            frame0.existsSync(),
            isFalse,
            reason: 'clearing the library must not leak the frame files',
          );
          expect(frame1.existsSync(), isFalse);
        },
      );
    });

    group('categories', () {
      DivineVideoClip libraryClip(String id) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('/tmp/$id.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026, 3, 5),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      test('createCategory appends after the existing ones', () async {
        final first = await service.createCategory('Travel');
        final second = await service.createCategory('Food');

        expect(first?.orderIndex, 0);
        expect(second?.orderIndex, 1);
        expect((await service.getCategories()).map((c) => c.name), [
          'Travel',
          'Food',
        ]);
      });

      test('createCategory trims the name', () async {
        final created = await service.createCategory('  Travel  ');

        expect(created?.name, 'Travel');
      });

      test('createCategory rejects a blank name', () async {
        expect(await service.createCategory('   '), isNull);
        expect(await service.getCategories(), isEmpty);
      });

      test('getCategories throws when they cannot be read', () async {
        await database.customStatement('DROP TABLE clip_categories');

        await expectLater(service.getCategories(), throwsA(isA<Exception>()));
      });

      test('renameCategory rejects a blank name', () async {
        final created = await service.createCategory('Travel');

        final renamed = await service.renameCategory(
          id: created!.id,
          rawName: '  ',
        );

        expect(renamed, isFalse);
        expect((await service.getCategories()).single.name, 'Travel');
      });

      test('setClipCategory files a clip and getAllClips reports it', () async {
        final category = await service.createCategory('Travel');
        await service.saveClip(libraryClip('clip_1'));

        await service.setClipCategory(
          clipId: 'clip_1',
          categoryId: category!.id,
        );

        expect((await service.getAllClips()).single.categoryId, category.id);
      });

      test('deleteCategory keeps the clip and unfiles it', () async {
        final category = await service.createCategory('Travel');
        await service.saveClip(libraryClip('clip_1'));
        await service.setClipCategory(
          clipId: 'clip_1',
          categoryId: category!.id,
        );

        final deleted = await service.deleteCategory(category.id);

        expect(deleted, isTrue);
        final clips = await service.getAllClips();
        expect(clips.single.id, 'clip_1');
        expect(clips.single.categoryId, isNull);
      });

      test('setClipArchived marks and clears the clip', () async {
        await service.saveClip(libraryClip('clip_1'));

        await service.setClipArchived(clipId: 'clip_1', archived: true);
        expect((await service.getAllClips()).single.archivedAt, isNotNull);

        await service.setClipArchived(clipId: 'clip_1', archived: false);
        expect((await service.getAllClips()).single.archivedAt, isNull);
      });

      test(
        'saveClip does not unfile or unarchive an already organized clip',
        () async {
          final category = await service.createCategory('Travel');
          final clip = libraryClip('clip_1');
          await service.saveClip(clip);
          await service.setClipCategory(
            clipId: 'clip_1',
            categoryId: category!.id,
          );
          await service.setClipArchived(clipId: 'clip_1', archived: true);

          // Mirrors background asset recovery re-saving the clip.
          await service.saveClip(clip.copyWith(thumbnailPath: '/tmp/t.jpg'));

          final reloaded = (await service.getAllClips()).single;
          expect(reloaded.categoryId, category.id);
          expect(reloaded.archivedAt, isNotNull);
        },
      );

      test(
        'autosave-only organization survives autosave and library-row creation',
        () async {
          final category = await service.createCategory('Travel');
          final clip = libraryClip('clip_1');
          final draftService = DraftStorageService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
          );
          Future<void> saveAutosaveDraft() {
            return draftService.saveDraft(
              DivineVideoDraft.create(
                id: VideoEditorConstants.autoSaveId,
                clips: [clip],
                title: '',
                description: '',
                hashtags: const {},
                selectedApproach: 'single_clip',
              ),
            );
          }

          await saveAutosaveDraft();
          await service.setClipCategory(
            clipId: clip.id,
            categoryId: category!.id,
          );
          await service.setClipArchived(clipId: clip.id, archived: true);

          await saveAutosaveDraft();
          var reloaded = (await service.getAllClips()).single;
          expect(reloaded.categoryId, category.id);
          expect(reloaded.archivedAt, isNotNull);

          await service.saveClip(clip);
          reloaded = (await service.getAllClips()).single;
          expect(reloaded.categoryId, category.id);
          expect(reloaded.archivedAt, isNotNull);
        },
      );

      test('archiving keeps the clip out of the trash', () async {
        await service.saveClip(libraryClip('clip_1'));

        await service.setClipArchived(clipId: 'clip_1', archived: true);

        expect(await service.getTrashedClips(), isEmpty);
        expect(await service.getAllClips(), hasLength(1));
      });

      test(
        'filing an archived clip into a category keeps it archived',
        () async {
          final category = await service.createCategory('Travel');
          await service.saveClip(libraryClip('clip_1'));
          await service.setClipCategory(
            clipId: 'clip_1',
            categoryId: category!.id,
          );
          await service.setClipArchived(clipId: 'clip_1', archived: true);

          await service.setClipCategory(
            clipId: 'clip_1',
            categoryId: category.id,
          );

          final reloaded = (await service.getAllClips()).single;
          expect(reloaded.categoryId, category.id);
          expect(reloaded.archivedAt, isNotNull);
        },
      );

      test('moving an archived clip keeps it archived', () async {
        final travel = await service.createCategory('Travel');
        final work = await service.createCategory('Work');
        await service.saveClip(libraryClip('clip_1'));
        await service.setClipCategory(
          clipId: 'clip_1',
          categoryId: travel!.id,
        );
        await service.setClipArchived(clipId: 'clip_1', archived: true);

        await service.setClipCategory(
          clipId: 'clip_1',
          categoryId: work!.id,
        );

        final reloaded = (await service.getAllClips()).single;
        expect(reloaded.categoryId, work.id);
        expect(reloaded.archivedAt, isNotNull);
      });

      test('unfiling a clip leaves it archived', () async {
        final category = await service.createCategory('Travel');
        await service.saveClip(libraryClip('clip_1'));
        await service.setClipCategory(
          clipId: 'clip_1',
          categoryId: category!.id,
        );
        await service.setClipArchived(clipId: 'clip_1', archived: true);

        await service.setClipCategory(clipId: 'clip_1', categoryId: null);

        final reloaded = (await service.getAllClips()).single;
        expect(reloaded.categoryId, isNull);
        expect(reloaded.archivedAt, isNotNull);
      });
    });
  });

  group('DivineVideoClip', () {
    test('serializes to and from JSON correctly', () async {
      final original = DivineVideoClip(
        id: 'test_clip',
        video: EditorVideo.file('/path/to/video.mp4'),
        libraryTitle: 'Saved rooftop loop',
        thumbnailPath: '/path/to/thumb.jpg',
        duration: const Duration(milliseconds: 2500),
        recordedAt: DateTime.now(),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      final json = original.toJson();
      // toJson stores only filenames for iOS compatibility
      expect(json['filePath'], 'video.mp4');
      expect(json['thumbnailPath'], 'thumb.jpg');
      expect(json['libraryTitle'], 'Saved rooftop loop');

      // Roundtrip with same base path restores paths
      final restored = DivineVideoClip.fromJson(json, '/path/to');

      expect(restored.id, original.id);
      expect(restored.libraryTitle, original.libraryTitle);
      // Path uses platform separator, check it ends with filename
      expect(await restored.requireVideo.safeFilePath(), endsWith('video.mp4'));
      expect(restored.thumbnailPath, endsWith('thumb.jpg'));
      expect(restored.duration, original.duration);
      expect(restored.recordedAt, original.recordedAt);
      expect(restored.targetAspectRatio, original.targetAspectRatio);
      expect(restored.originalAspectRatio, original.originalAspectRatio);
      expect(restored.lensMetadata, original.lensMetadata);
    });

    test('handles null thumbnailPath in JSON', () {
      final clip = DivineVideoClip(
        id: 'no_thumb',
        video: EditorVideo.file('/path/to/video.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime.now(),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      final json = clip.toJson();
      final restored = DivineVideoClip.fromJson(json, '/path/to');

      expect(restored.thumbnailPath, isNull);
    });

    test('handles missing libraryTitle in legacy JSON', () {
      final clip = DivineVideoClip(
        id: 'legacy_title',
        video: EditorVideo.file('/path/to/video.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime.now(),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      final json = clip.toJson()..remove('libraryTitle');
      final restored = DivineVideoClip.fromJson(json, '/path/to');

      expect(restored.libraryTitle, isNull);
    });

    test('durationInSeconds returns correct value', () {
      final clip = DivineVideoClip(
        id: 'test',
        video: EditorVideo.file('/test.mp4'),
        duration: const Duration(milliseconds: 2500),
        recordedAt: DateTime.now(),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      );

      expect(clip.durationInSeconds, 2.5);
    });
  });
}
