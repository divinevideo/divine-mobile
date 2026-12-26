// ABOUTME: Tests the reference sweep that guards draft-local audio deletion.
// ABOUTME: Pins what counts as a reference and when reclaiming must refuse.

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AspectRatio, AudioEvent;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/local_audio_cleanup_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

/// Counts how often a sweep reads the drafts.
class _CountingDraftsDao extends DraftsDao {
  _CountingDraftsDao(super.attachedDatabase);

  int reads = 0;

  @override
  Future<List<DraftRow>> getAllDrafts({int? limit, String? ownerPubkey}) {
    reads++;
    return super.getAllDrafts(limit: limit, ownerPubkey: ownerPubkey);
  }
}

void main() {
  group(LocalAudioCleanupService, () {
    late Directory documents;
    late AppDatabase database;
    late SharedPreferences preferences;
    late PathProviderPlatform originalPathProviderInstance;

    final deletedAccount = testPubkeyFromSeed(1);
    final otherAccount = testPubkeyFromSeed(2);

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();

      documents = Directory.systemTemp.createTempSync('local_audio_cleanup');
      originalPathProviderInstance = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setApplicationDocumentsPath(documents.path);

      database = AppDatabase.test(NativeDatabase.memory());
      SavedSoundsService.resetLegacyMigrationClaimForTesting();
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    tearDown(() async {
      PathProviderPlatform.instance = originalPathProviderInstance;
      await database.close();
      if (documents.existsSync()) documents.deleteSync(recursive: true);
    });

    LocalAudioCleanupService createService({bool withPreferences = true}) =>
        LocalAudioCleanupService(
          draftsDao: database.draftsDao,
          clipsDao: database.clipsDao,
          preferences: withPreferences ? preferences : null,
        );

    File writeAudio(String relativePath) {
      final file = File(p.join(documents.path, relativePath));
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(const [0, 1, 2, 3]);
      return file;
    }

    AudioEvent localTrack({required String id, required String filePath}) =>
        AudioEvent.fromLocalImport(
          id: id,
          filePath: filePath,
          createdAt: 1700000000,
          title: 'Local audio',
          mimeType: 'audio/mp4',
        );

    DraftStorageService draftsOf(String? ownerPubkey) => DraftStorageService(
      draftsDao: database.draftsDao,
      clipsDao: database.clipsDao,
      ownerPubkey: ownerPubkey,
    );

    Future<void> saveDraftWithAudio({
      required String id,
      required String audioPath,
      required String audioId,
      int entries = 1,
      String? ownerPubkey,
    }) => draftsOf(ownerPubkey).saveDraft(
      DivineVideoDraft.create(
        id: id,
        clips: [
          DivineVideoClip(
            id: 'clip_$id',
            video: EditorVideo.file('/path/to/video.mp4'),
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2025),
            targetAspectRatio: AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ],
        title: 'Audio draft',
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        editorStateHistory: {
          'position': entries - 1,
          'history': [
            for (var i = 0; i < entries; i++)
              {
                'meta': {
                  VideoEditorConstants.audioStateHistoryKey: [
                    localTrack(id: audioId, filePath: audioPath).toJson(),
                  ],
                },
              },
          ],
        },
      ),
    );

    Future<void> saveSound({
      required String id,
      required String filePath,
      String? ownerPubkey,
    }) => SavedSoundsService(
      preferences,
      pubkeyHex: ownerPubkey,
      documentsPath: documents.path,
    ).saveSound(localTrack(id: id, filePath: filePath));

    /// Inserts a draft row whose `data` blob cannot be decoded, so the sweep
    /// cannot tell whether it referenced the file under test.
    Future<void> writeCorruptDraftRow({
      String? ownerPubkey,
    }) => database.draftsDao.upsertDraft(
      id: 'draft_corrupt',
      title: 'Corrupt',
      description: '',
      publishStatus: 'draft',
      createdAt: DateTime(2025),
      lastModified: DateTime(2025),
      renderedFilePath: null,
      renderedThumbnailPath: null,
      data: 'not json',
      ownerPubkey: ownerPubkey,
    );

    /// Replaces the current account's stored bucket with [raw], simulating a
    /// payload this build cannot decode.
    Future<void> writeRawSoundBucket(String raw) => preferences.setString(
      SavedSoundsService.accountStorageKey(''),
      raw,
    );

    group('savedSoundReferences', () {
      test('collects basenames from every account bucket', () async {
        await preferences.setString(
          SavedSoundsService.accountStorageKey('aa'),
          jsonEncode({
            'schemaVersion': 1,
            'sounds': [
              {
                'audio': localTrack(
                  id: 'local_import_other_account',
                  filePath: p.join(
                    documents.path,
                    'draft_audio_imports',
                    'd1',
                    'other.m4a',
                  ),
                ).toJson(),
              },
            ],
          }),
        );

        final references = createService().savedSoundReferences();

        expect(references.filenames, equals({'other.m4a'}));
        expect(references.isComplete, isTrue);
      });

      test('reports incomplete without preferences', () {
        final references = createService(
          withPreferences: false,
        ).savedSoundReferences();

        expect(references.filenames, isEmpty);
        expect(
          references.isComplete,
          isFalse,
          reason:
              'an instance that cannot read My Sounds has not proven '
              'anything about it',
        );
      });
    });

    group('referencedAudioFilenames', () {
      test('unions surviving drafts with every saved sound', () async {
        await saveDraftWithAudio(
          id: 'draft_a',
          audioPath: p.join(
            documents.path,
            'draft_audio_imports',
            'draft_a',
            'from_draft.m4a',
          ),
          audioId: 'local_import_draft',
        );
        await saveSound(
          id: 'local_import_saved',
          filePath: p.join(
            documents.path,
            'draft_audio_imports',
            'draft_a',
            'from_sound.m4a',
          ),
        );

        final references = await createService().referencedAudioFilenames();

        expect(
          references.filenames,
          equals({'from_draft.m4a', 'from_sound.m4a'}),
        );
        expect(references.isComplete, isTrue);
      });

      test('reports incomplete when a draft blob will not parse', () async {
        await saveDraftWithAudio(
          id: 'draft_ok',
          audioPath: p.join(
            documents.path,
            'draft_audio_imports',
            'draft_ok',
            'readable.m4a',
          ),
          audioId: 'local_import_ok',
        );
        await writeCorruptDraftRow();

        final references = await createService().referencedAudioFilenames();

        expect(
          references.filenames,
          contains('readable.m4a'),
          reason:
              'a corrupt sibling must not cost the readable draft its '
              'reference',
        );
        expect(references.isComplete, isFalse);
      });

      // A reference that resolves to nothing means the draft did not load
      // whole. It cannot hide a track on its own — compaction only points an
      // entry at a meta identical to one still in the same blob, and the
      // paths are unioned into a set — but the sweep's contract is that a
      // store it could not read makes the reference set a lower bound, and
      // reclaiming against a lower bound is what costs a user audio they
      // still play.
      test(
        'reports incomplete when a draft has an unresolved meta reference',
        () async {
          await saveDraftWithAudio(
            id: 'draft_ref',
            audioPath: p.join(
              documents.path,
              'draft_audio_imports',
              'draft_ref',
              'kept.m4a',
            ),
            audioId: 'local_import_ref',
            // Three entries: the last one is the entry the editor is on and
            // is stored whole, so the middle one is the reference.
            entries: 3,
          );

          final row = (await database.draftsDao.getAllDrafts()).firstWhere(
            (r) => r.id == 'draft_ref',
          );
          final blob = jsonDecode(row.data) as Map<String, dynamic>;
          final history =
              (blob['editorStateHistory'] as Map)['history'] as List;
          expect(
            (history[1] as Map)['divineMetaRef'],
            0,
            reason: 'the repeated meta must have been stored as a reference',
          );
          (history[1] as Map)['divineMetaRef'] = 9;
          await database.draftsDao.upsertDraft(
            id: 'draft_ref',
            title: 'Audio draft',
            description: '',
            publishStatus: 'draft',
            createdAt: DateTime(2025),
            lastModified: DateTime(2025),
            renderedFilePath: null,
            renderedThumbnailPath: null,
            data: jsonEncode(blob),
          );

          final references = await createService().referencedAudioFilenames();

          expect(references.filenames, contains('kept.m4a'));
          expect(references.isComplete, isFalse);
        },
      );

      test(
        'reports incomplete when a saved-sound bucket will not decode',
        () async {
          await writeRawSoundBucket('{ not json');

          final references = await createService().referencedAudioFilenames();

          expect(references.filenames, isEmpty);
          expect(references.isComplete, isFalse);
        },
      );

      test('leaves out the drafts and sounds of the given account', () async {
        for (final (owner, name) in [
          (deletedAccount, 'deleted'),
          (otherAccount, 'other'),
          (null, 'ownerless'),
        ]) {
          await saveDraftWithAudio(
            id: 'draft_$name',
            audioPath: p.join(
              documents.path,
              'library_audio_imports',
              '${name}_draft.m4a',
            ),
            audioId: 'local_import_$name',
            ownerPubkey: owner,
          );
          await saveSound(
            id: 'local_import_$name',
            filePath: p.join(
              documents.path,
              'library_audio_imports',
              '${name}_sound.m4a',
            ),
            ownerPubkey: owner,
          );
        }

        final references = await createService().referencedAudioFilenames(
          exceptOwnerPubkey: deletedAccount,
        );

        expect(
          references.filenames,
          equals({
            'other_draft.m4a',
            'other_sound.m4a',
            'ownerless_draft.m4a',
            'ownerless_sound.m4a',
          }),
        );
        expect(references.isComplete, isTrue);
      });

      for (final (description, owner, isComplete) in [
        ('stays complete when the given account', deletedAccount, true),
        ('reports incomplete when another account', otherAccount, false),
      ]) {
        test('$description has a draft that will not parse', () async {
          await writeCorruptDraftRow(ownerPubkey: owner);

          final references = await createService().referencedAudioFilenames(
            exceptOwnerPubkey: deletedAccount,
          );

          expect(references.isComplete, isComplete);
        });
      }
    });

    group('reclaimUnreferencedAudio', () {
      test('deletes a file nothing references', () async {
        final audio = writeAudio(
          p.join('draft_audio_imports', 'draft_gone', 'orphan.m4a'),
        );

        await createService().reclaimUnreferencedAudio(audio.path);

        expect(audio.existsSync(), isFalse);
      });

      test('keeps a file a surviving draft still references', () async {
        final audio = writeAudio(
          p.join('draft_audio_imports', 'draft_live', 'shared.m4a'),
        );
        await saveDraftWithAudio(
          id: 'draft_live',
          audioPath: audio.path,
          audioId: 'local_import_shared',
        );

        await createService().reclaimUnreferencedAudio(audio.path);

        expect(
          audio.existsSync(),
          isTrue,
          reason: 'a draft still renders and plays this track',
        );
      });

      test('keeps a file another saved sound still references', () async {
        final audio = writeAudio(
          p.join('draft_audio_imports', 'draft_autosave', 'twice_saved.m4a'),
        );
        await saveSound(id: 'local_import_survivor', filePath: audio.path);

        await createService().reclaimUnreferencedAudio(audio.path);

        expect(
          audio.existsSync(),
          isTrue,
          reason: 'a second My Sounds entry still points at this file',
        );
      });

      test('keeps a file when a draft blob could not be read', () async {
        final audio = writeAudio(
          p.join('draft_audio_imports', 'draft_gone', 'unprovable.m4a'),
        );
        await writeCorruptDraftRow();

        await createService().reclaimUnreferencedAudio(audio.path);

        expect(
          audio.existsSync(),
          isTrue,
          reason:
              'an unreadable draft may hold the last reference, so the '
              'sweep cannot prove the file is an orphan',
        );
      });

      test(
        'keeps a file when a saved-sound bucket could not be read',
        () async {
          final audio = writeAudio(
            p.join('draft_audio_imports', 'draft_gone', 'foreign.m4a'),
          );
          await writeRawSoundBucket('{ not json');

          await createService().reclaimUnreferencedAudio(audio.path);

          expect(audio.existsSync(), isTrue);
        },
      );

      test('keeps a file when built without access to My Sounds', () async {
        final audio = writeAudio(
          p.join('draft_audio_imports', 'draft_gone', 'unchecked.m4a'),
        );

        await createService(
          withPreferences: false,
        ).reclaimUnreferencedAudio(audio.path);

        expect(audio.existsSync(), isTrue);
      });

      test("keeps a file outside this app's audio storage", () async {
        final audio = writeAudio(p.join('picker_cache', 'user_original.m4a'));

        await createService().reclaimUnreferencedAudio(audio.path);

        expect(
          audio.existsSync(),
          isTrue,
          reason:
              'a path that never went through an importer is not ours to '
              'reclaim, whatever nothing references it',
        );
      });

      test('ignores a null path', () async {
        await createService().reclaimUnreferencedAudio(null);

        expect(
          documents.listSync(),
          isEmpty,
          reason: 'nothing to reclaim must not create or remove anything',
        );
      });
    });

    group('reclaimUnreferencedAudioFiles', () {
      test('deletes audio of the account being deleted unless another '
          'account uses it', () async {
        final own = writeAudio(p.join('voice_over_recordings', 'own.m4a'));
        final inOtherDraft = writeAudio(
          p.join('voice_over_recordings', 'in_other_draft.m4a'),
        );
        final inOtherSounds = writeAudio(
          p.join('library_audio_imports', 'in_other_sounds.m4a'),
        );
        for (final audio in [own, inOtherDraft, inOtherSounds]) {
          final name = p.basenameWithoutExtension(audio.path);
          await saveDraftWithAudio(
            id: 'draft_$name',
            audioPath: audio.path,
            audioId: 'local_import_$name',
            ownerPubkey: deletedAccount,
          );
        }
        await saveDraftWithAudio(
          id: 'draft_other',
          audioPath: inOtherDraft.path,
          audioId: 'local_import_other',
          ownerPubkey: otherAccount,
        );
        await saveSound(
          id: 'local_import_other',
          filePath: inOtherSounds.path,
          ownerPubkey: otherAccount,
        );

        await createService().reclaimUnreferencedAudioFiles([
          own.path,
          inOtherDraft.path,
          inOtherSounds.path,
        ], exceptOwnerPubkey: deletedAccount);

        expect(own.existsSync(), isFalse);
        expect(inOtherDraft.existsSync(), isTrue);
        expect(inOtherSounds.existsSync(), isTrue);
      });

      test('counts a library clip made with the audio, unless it belongs to '
          'the account being deleted', () async {
        final own = writeAudio(p.join('voice_over_recordings', 'own.m4a'));
        final shared = writeAudio(
          p.join('voice_over_recordings', 'shared.m4a'),
        );
        for (final (owner, audio) in [
          (deletedAccount, own),
          (deletedAccount, shared),
          (otherAccount, shared),
        ]) {
          // A draft saved as a clip while its render could not be signed.
          final clip = DivineVideoClip(
            id: 'clip_$owner${p.basename(audio.path)}',
            video: EditorVideo.file(p.join(documents.path, 'render.mp4')),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            derivedFrom: [
              C2paEditSource(path: audio.path, kind: C2paSourceKind.audio),
            ],
          );
          await database.clipsDao.upsertClip(
            id: clip.id,
            orderIndex: 0,
            durationMs: clip.duration.inMilliseconds,
            recordedAt: clip.recordedAt,
            data: jsonEncode(clip.toJson()),
            filePath: 'render.mp4',
            thumbnailPath: null,
            ownerPubkey: owner,
          );
        }

        await createService().reclaimUnreferencedAudioFiles([
          own.path,
          shared.path,
        ], exceptOwnerPubkey: deletedAccount);

        expect(own.existsSync(), isFalse);
        expect(shared.existsSync(), isTrue);
      });

      test("skips a file outside this app's audio storage", () async {
        final foreign = writeAudio(p.join('picker_cache', 'original.m4a'));
        final own = writeAudio(p.join('voice_over_recordings', 'own.m4a'));

        await createService().reclaimUnreferencedAudioFiles([
          foreign.path,
          own.path,
        ]);

        expect(foreign.existsSync(), isTrue);
        expect(own.existsSync(), isFalse);
      });

      test('reads the drafts once for all files', () async {
        final files = [
          for (var i = 0; i < 3; i++)
            writeAudio(p.join('voice_over_recordings', '$i.m4a')),
        ];
        final draftsDao = _CountingDraftsDao(database);

        await LocalAudioCleanupService(
          draftsDao: draftsDao,
          clipsDao: database.clipsDao,
          preferences: preferences,
        ).reclaimUnreferencedAudioFiles(files.map((file) => file.path));

        expect(files.where((file) => file.existsSync()), isEmpty);
        expect(draftsDao.reads, 1);
      });
    });
  });
}
