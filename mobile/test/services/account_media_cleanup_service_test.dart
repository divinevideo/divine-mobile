// ABOUTME: Tests for AccountMediaCleanupService with real rows and real files
// ABOUTME: Covers what goes with a deleted account and what others still use

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_loop_alignment.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/services/account_media_cleanup_service.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/utils/animated_sticker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as editor;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:upload_repository/upload_repository.dart';

import '../helpers/proofmode_folders.dart';
import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

void main() {
  group(AccountMediaCleanupService, () {
    final deleted = testPubkeyFromSeed(1);
    final other = testPubkeyFromSeed(2);

    late AppDatabase database;
    late SharedPreferences preferences;
    late Directory root;
    late Directory documents;
    late Directory temporary;
    late ProofModeFolders proofs;
    late List<PendingUpload> uploads;
    late PathProviderPlatform originalPathProvider;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      database = AppDatabase.test(NativeDatabase.memory());
      root = Directory.systemTemp.createTempSync('account_media_cleanup');
      documents = Directory(p.join(root.path, 'documents'))..createSync();
      temporary = Directory(p.join(root.path, 'temporary'))..createSync();
      final support = Directory(p.join(root.path, 'support'))..createSync();
      proofs = ProofModeFolders(documents: documents, support: support);
      uploads = [];
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setApplicationDocumentsPath(documents.path)
        ..setTemporaryPath(temporary.path)
        ..setApplicationSupportPath(support.path);
    });

    tearDown(() async {
      PathProviderPlatform.instance = originalPathProvider;
      await database.close();
      root.deleteSync(recursive: true);
    });

    File write(String name) => File(p.join(documents.path, name))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(name);

    AccountMediaCleanupService service({
      ClipsDao? clipsDao,
      AccountUploadsStop? stopUploads,
    }) => AccountMediaCleanupService(
      draftsDao: database.draftsDao,
      clipsDao: clipsDao ?? database.clipsDao,
      preferences: preferences,
      stopUploads:
          stopUploads ??
          (owner) async => [
            for (final upload in uploads)
              if (upload.nostrPubkey == owner) upload,
          ],
    );

    ClipLibraryService library(String owner) => ClipLibraryService(
      clipsDao: database.clipsDao,
      draftsDao: database.draftsDao,
      clipCategoriesDao: database.clipCategoriesDao,
      ownerPubkey: owner,
    );

    DraftStorageService drafts(String owner) => DraftStorageService(
      draftsDao: database.draftsDao,
      clipsDao: database.clipsDao,
      ownerPubkey: owner,
      preferences: preferences,
    );

    Future<void> saveDraft(String owner, DivineVideoDraft draft) =>
        drafts(owner).saveDraft(draft);

    Future<void> saveClipRow({
      required String? owner,
      required File video,
      File? thumbnail,
      String data = '{}',
    }) => database.clipsDao.upsertClip(
      id: 'row-${p.basename(video.path)}',
      orderIndex: 0,
      durationMs: 1000,
      recordedAt: DateTime(2026),
      data: data,
      filePath: p.basename(video.path),
      thumbnailPath: thumbnail == null ? null : p.basename(thumbnail.path),
      ownerPubkey: owner,
    );

    /// Saves one of everything that names files for [owner], the way the app
    /// does. [tag] keeps the file names of two accounts apart.
    Future<({Map<String, File> files, Map<String, Directory> folders})>
    seedAccount(
      String owner, {
      required String tag,
      String stickerName = 'ac_remote',
    }) async {
      final files = <String, File>{};
      final folders = <String, Directory>{};
      File add(String kind, String name, {bool proved = false}) {
        final file = write(name);
        if (proved) folders[kind] = proofs.prove(file);
        return files[kind] = file;
      }

      await library(owner).saveClip(
        _clip(
          'take-$tag',
          add('take', 'VID_1$tag.mp4', proved: true),
          thumbnail: add('take thumbnail', 'thumb_1$tag.jpg'),
          ghostFrame: add('ghost frame', 'ghost_1$tag.png'),
          reversed: add('reversed take', 'VID_1${tag}_r.mp4', proved: true),
        ),
      );
      await library(owner).saveClip(
        _clip('trashed-$tag', add('trashed take', 'VID_2$tag.mp4')),
      );
      await library(owner).softDelete('trashed-$tag');

      final sticker = _sticker(stickerName);
      add('sticker', keptAnimatedStickerName(sticker)!);
      await saveDraft(
        owner,
        _draft(
          'draft-$tag',
          clips: [
            _clip(
              'draft-take-$tag',
              add('draft take', 'VID_3$tag.mp4', proved: true),
            ),
          ],
          finalRender: _clip(
            'render-$tag',
            add('final render', 'divine_$tag.mp4', proved: true),
            thumbnail: add('render thumbnail', 'thumb_2$tag.jpg'),
          ),
          customThumbnail: add('custom cover', 'cover_$tag.jpg'),
          layers: [
            _detachedLayer(
              _clip(
                'detached-$tag',
                add('detached clip', 'VID_4$tag.mp4', proved: true),
                thumbnail: add('detached thumbnail', 'thumb_3$tag.jpg'),
              ),
              backdrop: add(
                'green-screen photo',
                'chroma_bg_$tag.png',
                proved: true,
              ),
            ),
            {'meta': sticker.toJson()},
          ],
          audio: [
            _localAudio(
              'local_import_voice_$tag',
              add('voice-over', 'voice_over_recordings/voice_$tag.m4a'),
            ),
            _localAudio(
              'local_extracted_$tag',
              add('extracted audio', 'extracted_clip_audio/clip_$tag.m4a'),
            ),
            _soundWithEffect(
              add('sound with an effect', 'voice_effect_audio/fx_$tag.wav'),
            ),
          ],
        ),
      );
      await SavedSoundsService(
        preferences,
        pubkeyHex: owner,
        documentsPath: documents.path,
      ).saveSound(
        _localAudio(
          'local_import_song_$tag',
          add('My Sounds import', 'library_audio_imports/song_$tag.m4a'),
        ),
      );
      uploads.add(
        PendingUpload.create(
          localVideoPath: add(
            'waiting upload',
            'stop_motion_$tag.mp4',
            proved: true,
          ).path,
          nostrPubkey: owner,
        ),
      );
      return (files: files, folders: folders);
    }

    List<String> left(Map<String, FileSystemEntity> entities) => [
      for (final MapEntry(key: kind, value: entity) in entities.entries)
        if (entity.existsSync()) kind,
    ];

    group('deleteFilesOf', () {
      test('deletes every kind of file the account has', () async {
        final account = await seedAccount(deleted, tag: 'a');

        await service().deleteFilesOf(deleted);

        expect(left(account.files), isEmpty);
      });

      test('deletes the ProofMode folders of those files', () async {
        final account = await seedAccount(deleted, tag: 'a');

        await service().deleteFilesOf(deleted);

        expect(left(account.folders), isEmpty);
      });

      test('keeps the files and ProofMode folders of another '
          'account', () async {
        final gone = await seedAccount(deleted, tag: 'a');
        final kept = await seedAccount(
          other,
          tag: 'b',
          stickerName: 'avocado',
        );

        await service().deleteFilesOf(deleted);

        expect(left(gone.files), isEmpty);
        expect(left(kept.files), kept.files.keys);
        expect(left(kept.folders), kept.folders.keys);
      });

      test('keeps the files another account uses too', () async {
        final own = write('own.mp4');
        final sticker = _sticker('heart');
        final shared = {
          'take': write('shared.mp4'),
          'ghost frame': write('shared_ghost.png'),
          'sticker': write(keptAnimatedStickerName(sticker)!),
          'voice-over': write('voice_over_recordings/shared.m4a'),
          'video behind a green screen': write('shared_backdrop.mp4'),
        };
        final folder = proofs.prove(shared['take']!);
        await library(deleted).saveClip(_clip('own', own));
        for (final owner in [deleted, other]) {
          await saveDraft(
            owner,
            _draft(
              'draft-$owner',
              clips: [
                _clip(
                  'take-$owner',
                  shared['take']!,
                  ghostFrame: shared['ghost frame'],
                ).copyWith(
                  captureChromaKey: _greenScreen.withVideoBackground(
                    shared['video behind a green screen']!.path,
                  ),
                ),
              ],
              layers: [
                {'meta': sticker.toJson()},
              ],
              audio: [_localAudio('local_import_1', shared['voice-over']!)],
            ),
          );
        }

        await service().deleteFilesOf(deleted);

        expect(own.existsSync(), isFalse);
        expect(left(shared), shared.keys);
        expect(folder.existsSync(), isTrue);
      });

      // The rows go last, so a deletion that was interrupted starts over with
      // files that are gone already.
      test("keeps the ProofMode folder of another account's copy when the "
          'deletion is tried again', () async {
        final original = write('VID_1.mp4');
        final folder = proofs.prove(original);
        await library(deleted).saveClip(_clip('original', original));
        final copy = original.copySync(p.join(documents.path, 'copy.mp4'));
        await library(other).saveClip(_clip('copy', copy));

        for (final attempt in ['first', 'second']) {
          await service().deleteFilesOf(deleted);

          expect(original.existsSync(), isFalse, reason: attempt);
          expect(copy.existsSync(), isTrue, reason: attempt);
          expect(folder.existsSync(), isTrue, reason: attempt);
        }
      });

      test('keeps the video behind a green screen on a layer of another '
          "account's draft, which still opens", () async {
        final own = write('own.mp4');
        await library(deleted).saveClip(_clip('own', own));
        final backdrop = write('backdrop.mp4');
        final folder = proofs.prove(backdrop);
        await library(deleted).saveClip(_clip('backdrop', backdrop));
        await saveDraft(
          other,
          _draft(
            'draft',
            clips: [_clip('take', write('VID_1.mp4'))],
            layers: [
              _detachedLayer(
                _clip('detached', write('VID_2.mp4')),
                videoBackdrop: backdrop,
              ),
            ],
          ),
        );

        await service().deleteFilesOf(deleted);

        expect(own.existsSync(), isFalse);
        expect(folder.existsSync(), isTrue);
        final draft = await drafts(other).getDraftById('draft');
        final layer = DetachedClipLayerData.fromMeta(
          (((draft!.editorStateHistory['history'] as List).single
                          as Map<String, dynamic>)['layers']
                      as List)
                  .single
              as Map<String, dynamic>,
          documents.path,
        );
        expect(
          File(layer!.chromaKey!.backgroundVideoPath!).existsSync(),
          isTrue,
        );
      });

      test("keeps the takes in another account's draft, whoever owns their "
          'rows', () async {
        final own = write('own.mp4');
        await saveClipRow(owner: deleted, video: own);
        final take = write('VID_1.mp4');
        final folder = proofs.prove(take);
        await saveDraft(other, _draft('draft', clips: [_clip('take', take)]));
        // What a sign-in leaves behind when it claims a clip that had no owner
        // while the draft around it already had one.
        await database.customStatement('UPDATE clips SET owner_pubkey = ?', [
          deleted,
        ]);

        await service().deleteFilesOf(deleted);

        expect(own.existsSync(), isFalse);
        expect(take.existsSync(), isTrue);
        expect(folder.existsSync(), isTrue);
      });

      test('keeps the files of rows that have no owner', () async {
        final own = write('own.mp4');
        await saveClipRow(owner: deleted, video: own);
        final ownerless = {
          'take': write('VID_1.mp4'),
          'take before its loop repair': write('VID_1_raw.mp4'),
          'detached clip': write('VID_2.mp4'),
        };
        // Only their own data names the raw take and the detached clip, where
        // the reference checks do not look.
        final repaired = _clip('take', ownerless['take']!).copyWith(
          loopAlignment: ClipLoopAlignment(
            sourcePath: ownerless['take before its loop repair']!.path,
            windowStart: Duration.zero,
            sourceDuration: const Duration(seconds: 2),
            operationId: 'repair',
          ),
        );
        await saveClipRow(
          owner: null,
          video: ownerless['take']!,
          data: jsonEncode(repaired.toJson()),
        );
        await database.draftsDao.upsertDraft(
          id: 'draft',
          title: '',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          data: jsonEncode(
            _draft(
              'draft',
              clips: const [],
              layers: [
                _detachedLayer(_clip('detached', ownerless['detached clip']!)),
              ],
            ).toJson(),
          ),
          renderedFilePath: null,
          renderedThumbnailPath: null,
        );

        await service().deleteFilesOf(deleted);

        expect(own.existsSync(), isFalse);
        expect(left(ownerless), ownerless.keys);
      });

      test('deletes the files named beside data that cannot be '
          'read', () async {
        final files = {
          'take': write('VID_1.mp4'),
          'take thumbnail': write('thumb_1.jpg'),
          'final render': write('divine_1.mp4'),
          'render thumbnail': write('thumb_2.jpg'),
          'custom cover': write('cover_1.jpg'),
        };
        await saveClipRow(
          owner: deleted,
          video: files['take']!,
          thumbnail: files['take thumbnail'],
          data: 'damaged',
        );
        await database.draftsDao.upsertDraft(
          id: 'draft',
          title: '',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          data: 'damaged',
          renderedFilePath: 'divine_1.mp4',
          renderedThumbnailPath: 'thumb_2.jpg',
          customThumbnailPath: 'cover_1.jpg',
          ownerPubkey: deleted,
        );

        await service().deleteFilesOf(deleted);

        expect(left(files), isEmpty);
      });

      test('deletes the ProofMode folders only a stored proof leads '
          'to', () async {
        // The app closed before ProofMode wrote which file a folder is for,
        // and signing changed the file afterwards.
        final folders = <String, Directory>{};
        String proofOf(File file) {
          final proof = ProofModeFolders.proofOf(file);
          folders[p.basename(file.path)] = proofs.prove(file, cutShort: true);
          file.writeAsStringSync('signed ${file.path}');
          return proof;
        }

        final take = write('take.mp4');
        final detached = write('detached.mp4');
        final render = write('render.mp4');
        final waiting = write('waiting.mp4');
        await library(
          deleted,
        ).saveClip(_clip('take', take, proof: proofOf(take)));
        await saveDraft(
          deleted,
          _draft(
            'draft',
            clips: [_clip('draft-take', write('draft_take.mp4'))],
            finalRender: _clip('render', render),
            proof: proofOf(render),
            layers: [
              _detachedLayer(
                _clip('detached', detached, proof: proofOf(detached)),
              ),
            ],
          ),
        );
        uploads.add(
          PendingUpload.create(
            localVideoPath: waiting.path,
            nostrPubkey: deleted,
            proofManifestJson: proofOf(waiting),
          ),
        );

        await service().deleteFilesOf(deleted);

        expect(left(folders), isEmpty);
      });

      test('deletes the sounds only a library clip was made with', () async {
        // The clip names them by file name alone, without their folder.
        final sounds = {
          'voice-over': write('voice_over_recordings/voice.m4a'),
          'import': write('library_audio_imports/draft_1/song.m4a'),
        };
        await library(deleted).saveClip(
          _clip(
            'from-draft',
            write('from_draft.mp4'),
            derivedFrom: [
              for (final sound in sounds.values)
                C2paEditSource(path: sound.path, kind: .audio),
            ],
          ),
        );

        await service().deleteFilesOf(deleted);

        expect(left(sounds), isEmpty);
      });

      test('keeps every sound while the draft of another account cannot be '
          'read', () async {
        final account = await seedAccount(deleted, tag: 'a');
        await database.draftsDao.upsertDraft(
          id: 'draft',
          title: '',
          description: '',
          publishStatus: 'draft',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          data: 'damaged',
          renderedFilePath: null,
          renderedThumbnailPath: null,
          ownerPubkey: other,
        );

        await service().deleteFilesOf(deleted);

        // Any of them can be a sound of that draft.
        expect(left(account.files), [
          'voice-over',
          'extracted audio',
          'sound with an effect',
          'My Sounds import',
        ]);
      });

      test('skips a folder of sounds that it cannot list', () async {
        final sounds = {
          'voice-over': write('voice_over_recordings/voice.m4a'),
          'import': write('library_audio_imports/song.m4a'),
        };
        await library(deleted).saveClip(
          _clip(
            'from-draft',
            write('from_draft.mp4'),
            derivedFrom: [
              for (final sound in sounds.values)
                C2paEditSource(path: sound.path, kind: .audio),
            ],
          ),
        );
        final unlisted = sounds['voice-over']!.parent.path;
        Process.runSync('chmod', ['333', unlisted]);
        addTearDown(() => Process.runSync('chmod', ['755', unlisted]));

        await service().deleteFilesOf(deleted);

        expect(left(sounds), ['voice-over']);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('deletes the videos behind green screens whose own clips are '
          'gone', () async {
        final backdrops = {
          'recorded': write('recorded_backdrop.mp4'),
          'applied in the editor': write('applied_backdrop.mp4'),
          'on a layer': write('layer_backdrop.mp4'),
          'recorded on a layer': write('layer_recorded_backdrop.mp4'),
        };
        await library(deleted).saveClip(
          _clip('recorded', write('recorded.mp4')).copyWith(
            captureChromaKey: _greenScreen.withVideoBackground(
              backdrops['recorded']!.path,
            ),
          ),
        );
        await library(deleted).saveClip(
          _clip('applied', write('applied.mp4')).copyWith(
            chromaKey: _greenScreen.withVideoBackground(
              backdrops['applied in the editor']!.path,
            ),
          ),
        );
        await saveDraft(
          deleted,
          _draft(
            'draft',
            clips: [_clip('take', write('VID_1.mp4'))],
            layers: [
              _detachedLayer(
                _clip('detached', write('VID_2.mp4')).copyWith(
                  captureChromaKey: _greenScreen.withVideoBackground(
                    backdrops['recorded on a layer']!.path,
                  ),
                ),
                videoBackdrop: backdrops['on a layer'],
              ),
            ],
          ),
        );

        await service().deleteFilesOf(deleted);

        expect(left(backdrops), isEmpty);
      });

      test('deletes the video an upload keeps in the temporary '
          'folder', () async {
        final merged = File(p.join(temporary.path, 'merged_1.mp4'))
          ..writeAsStringSync('merged');
        uploads.add(
          PendingUpload.create(
            // iOS moves the app's folders on an update.
            localVideoPath: '/before/the/update/${p.basename(merged.path)}',
            nostrPubkey: deleted,
          ),
        );

        await service().deleteFilesOf(deleted);

        expect(merged.existsSync(), isFalse);
      });

      test('leaves every file for a retry when the uploads cannot be '
          'stopped', () async {
        final account = await seedAccount(deleted, tag: 'a');

        await expectLater(
          service(
            stopUploads: (_) async => throw StateError('not stopped'),
          ).deleteFilesOf(deleted),
          throwsStateError,
        );

        expect(left(account.files), hasLength(account.files.length));
      });

      test('leaves a recording for a retry when it cannot tell who else '
          'uses it', () async {
        final take = write('VID_1.mp4');
        await saveClipRow(owner: deleted, video: take);

        await expectLater(
          service(
            clipsDao: _UncheckableClipsDao(database),
          ).deleteFilesOf(deleted),
          throwsStateError,
        );

        expect(take.existsSync(), isTrue);
      });

      test('says how many files it could not delete and deletes the '
          'rest', () async {
        final account = await seedAccount(deleted, tag: 'a');
        final inReadOnlyFolder = {
          for (final MapEntry(key: kind, value: file) in account.files.entries)
            if (p.equals(file.parent.path, documents.path)) kind,
        };
        Process.runSync('chmod', ['555', documents.path]);
        addTearDown(() => Process.runSync('chmod', ['755', documents.path]));
        await LogCaptureService().clearAllLogs();

        await service().deleteFilesOf(deleted);

        expect(left(account.files), inReadOnlyFolder);
        expect(
          LogCaptureService()
              .getRecentLogs(minLevel: LogLevel.warning)
              .map((entry) => entry.message),
          contains(
            allOf(
              contains('${inReadOnlyFolder.length} file(s)'),
              contains(deleted),
            ),
          ),
        );
      }, skip: !Platform.isMacOS && !Platform.isLinux);
    });

    group('retryUndeletedFiles', () {
      List<String>? remembered() => preferences.getStringList(
        AccountMediaCleanupService.undeletedFilesKey,
      );

      void lock(Directory directory) {
        Process.runSync('chmod', ['555', directory.path]);
        addTearDown(() => Process.runSync('chmod', ['755', directory.path]));
      }

      void unlock(Directory directory) =>
          Process.runSync('chmod', ['755', directory.path]);

      Future<void> deleteRowsOf(String owner) async {
        await database.draftsDao.deleteAllForUser(owner);
        await database.clipsDao.deleteAllForUser(owner);
        await preferences.remove(SavedSoundsService.accountStorageKey(owner));
      }

      test('deletes what could not be deleted before, also after the app '
          'moved', () async {
        final account = await seedAccount(deleted, tag: 'a');
        final locked = [
          for (final folder in {
            for (final file in account.files.values) file.parent.path,
            for (final folder in account.folders.values) folder.path,
          })
            Directory(folder),
        ]..forEach(lock);
        await service().deleteFilesOf(deleted);
        await deleteRowsOf(deleted);
        expect(left(account.files), account.files.keys);
        expect(left(account.folders), account.folders.keys);

        locked.forEach(unlock);
        // An iOS update moves the app's folders.
        final moved = root.renameSync('${root.path}_moved');
        addTearDown(() => moved.renameSync(root.path));
        PathProviderPlatform.instance = MockPathProviderPlatform()
          ..setApplicationDocumentsPath(p.join(moved.path, 'documents'))
          ..setTemporaryPath(p.join(moved.path, 'temporary'))
          ..setApplicationSupportPath(p.join(moved.path, 'support'));
        await service().retryUndeletedFiles();

        expect(
          [
            for (final entity in [
              ...account.files.values,
              ...account.folders.values,
            ])
              if (FileSystemEntity.typeSync(
                    p.join(
                      moved.path,
                      p.relative(entity.path, from: root.path),
                    ),
                  ) !=
                  FileSystemEntityType.notFound)
                entity.path,
          ],
          isEmpty,
        );
        expect(remembered(), isNull);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('goes on remembering a file until it is gone', () async {
        final take = write('VID_1.mp4');
        await saveClipRow(owner: deleted, video: take);
        lock(documents);
        await service().deleteFilesOf(deleted);
        await deleteRowsOf(deleted);

        await service().retryUndeletedFiles();
        expect(take.existsSync(), isTrue);

        unlock(documents);
        await service().retryUndeletedFiles();
        expect(take.existsSync(), isFalse);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('leaves a file that another account uses by now', () async {
        final take = write('VID_1.mp4');
        await saveClipRow(owner: deleted, video: take);
        lock(documents);
        await service().deleteFilesOf(deleted);
        await deleteRowsOf(deleted);
        unlock(documents);
        await saveClipRow(owner: other, video: take);

        await service().retryUndeletedFiles();
        expect(take.existsSync(), isTrue);

        // Proves that the file was remembered all along.
        await deleteRowsOf(other);
        await service().retryUndeletedFiles();
        expect(take.existsSync(), isFalse);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('looks for a ProofMode folder again when the search '
          'failed', () async {
        final take = write('VID_1.mp4');
        final folder = proofs.prove(take);
        await saveClipRow(owner: deleted, video: take);
        Process.runSync('chmod', ['000', folder.parent.path]);
        addTearDown(() => unlock(folder.parent));
        await service().deleteFilesOf(deleted);
        await deleteRowsOf(deleted);
        await service().retryUndeletedFiles();
        unlock(folder.parent);
        expect(take.existsSync(), isFalse);
        expect(folder.existsSync(), isTrue);

        await service().retryUndeletedFiles();

        expect(folder.existsSync(), isFalse);
        expect(remembered(), isNull);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('looks for a ProofMode folder again when the check of who uses the '
          'files failed', () async {
        final gone = write('VID_1.mp4');
        final folder = proofs.prove(gone);
        await saveClipRow(owner: deleted, video: gone);
        Process.runSync('chmod', ['000', folder.parent.path]);
        addTearDown(() => unlock(folder.parent));
        await service().deleteFilesOf(deleted);
        await deleteRowsOf(deleted);
        unlock(folder.parent);
        final stuck = write('VID_2.mp4');
        await saveClipRow(owner: other, video: stuck);
        lock(documents);
        await service().deleteFilesOf(other);
        await deleteRowsOf(other);
        unlock(documents);
        expect(gone.existsSync(), isFalse);
        expect(stuck.existsSync(), isTrue);

        await AccountMediaCleanupService(
          draftsDao: database.draftsDao,
          clipsDao: _UncheckableClipsDao(database),
          preferences: preferences,
          stopUploads: (_) async => const [],
        ).retryUndeletedFiles();
        expect(stuck.existsSync(), isTrue);
        expect(folder.existsSync(), isTrue);

        await service().retryUndeletedFiles();

        expect(stuck.existsSync(), isFalse);
        expect(folder.existsSync(), isFalse);
        expect(remembered(), isNull);
      }, skip: !Platform.isMacOS && !Platform.isLinux);

      test('stops the deletion when a file it cannot delete cannot be '
          'remembered', () async {
        final take = write('VID_1.mp4');
        await saveClipRow(owner: deleted, video: take);
        lock(documents);

        await expectLater(
          AccountMediaCleanupService(
            draftsDao: database.draftsDao,
            clipsDao: database.clipsDao,
            preferences: _ReadOnlyPreferences(),
            stopUploads: (_) async => const [],
          ).deleteFilesOf(deleted),
          throwsA(isA<UserDataCleanupException>()),
        );
      }, skip: !Platform.isMacOS && !Platform.isLinux);
    });

    group('deleteTransitionPreviews', () {
      test('empties both preview folders and nothing else', () async {
        final previews = {
          'frame': write('transition_frames/take_tail.jpg'),
          'seam': write('transition_seams/seam.mp4'),
        };
        final recording = write('VID_take.mp4');

        await AccountMediaCleanupService.deleteTransitionPreviews();

        expect(left(previews), isEmpty);
        expect(recording.existsSync(), isTrue);
      });
    });
  });
}

class _ReadOnlyPreferences extends Fake implements SharedPreferences {
  @override
  Set<String> getKeys() => const {};

  @override
  Object? get(String key) => null;

  @override
  String? getString(String key) => null;

  @override
  List<String>? getStringList(String key) => null;

  @override
  Future<bool> setStringList(String key, List<String> value) async => false;
}

/// Reads clips, but fails when asked which files they use.
class _UncheckableClipsDao extends ClipsDao {
  _UncheckableClipsDao(super.attachedDatabase);

  @override
  Future<Set<String>> referencedFilenames(
    Set<String> filenames, {
    String? exceptOwnerPubkey,
    bool includeTrashed = true,
  }) async => throw StateError('not checked');
}

const _greenScreen = ClipChromaKey(key: editor.ChromaKey());

DivineVideoClip _clip(
  String id,
  File video, {
  File? thumbnail,
  File? ghostFrame,
  File? reversed,
  String? proof,
  List<C2paEditSource>? derivedFrom,
}) => DivineVideoClip(
  id: id,
  video: editor.EditorVideo.file(video),
  thumbnailPath: thumbnail?.path,
  ghostFramePath: ghostFrame?.path,
  reversedVideoPath: reversed?.path,
  duration: const Duration(seconds: 2),
  recordedAt: DateTime(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
  proofManifestJson: proof,
  derivedFrom: derivedFrom,
);

DivineVideoDraft _draft(
  String id, {
  required List<DivineVideoClip> clips,
  DivineVideoClip? finalRender,
  String? proof,
  File? customThumbnail,
  List<Map<String, dynamic>> layers = const [],
  List<model.AudioEvent> audio = const [],
}) => DivineVideoDraft.create(
  id: id,
  clips: clips,
  title: id,
  description: '',
  hashtags: const {},
  selectedApproach: 'video',
  finalRenderedClip: finalRender,
  proofManifestJson: proof,
  customThumbnailPath: customThumbnail?.path,
  editorStateHistory: {
    'position': 0,
    'history': [
      {
        'layers': layers,
        'meta': {
          VideoEditorConstants.audioStateHistoryKey: [
            for (final sound in audio) sound.toJson(),
          ],
        },
      },
    ],
  },
);

Map<String, dynamic> _detachedLayer(
  DivineVideoClip clip, {
  File? backdrop,
  File? videoBackdrop,
}) => DetachedClipLayerData(
  layerId: 'layer-${clip.id}',
  clip: clip,
  chromaKey: switch ((backdrop, videoBackdrop)) {
    (final photo?, _) => _greenScreen.withImageBackground(photo.path),
    (_, final video?) => _greenScreen.withVideoBackground(video.path),
    _ => null,
  },
).toMeta();

/// An animated sticker of the bundled catalog, whose file drafts keep.
model.StickerData _sticker(String name) => model.StickerData(
  assetPath: 'assets/divine_stickers/$name.webp',
  animation: const model.StickerAnimation(width: 512, height: 256),
  description: const model.LocalizedText({'en': 'Sticker'}),
  tags: const ['sticker'],
  packData: model.StickerPackData.fallback,
);

model.AudioEvent _localAudio(String id, File file) =>
    model.AudioEvent.fromLocalImport(
      id: id,
      filePath: file.path,
      createdAt: 1790000000,
      title: 'Local audio',
      mimeType: 'audio/mp4',
    );

/// A bundled sound that plays the processed copy in [file].
model.AudioEvent _soundWithEffect(File file) => model.AudioEvent(
  id: 'bundled_beat',
  pubkey: model.AudioEvent.bundledMarker,
  createdAt: 1790000000,
  url: file.path,
  mimeType: 'audio/wav',
  title: 'Beat',
  originalUrl: 'asset://assets/sounds/beat.mp3',
  originalMimeType: 'audio/mpeg',
);
