// ABOUTME: Tests backing up a clip library on one device and restoring it on
// ABOUTME: another: provenance, categories, drafts, conflicts and duplicates.

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_backup/library_backup.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:nostr_sdk/nostr_sdk.dart' show NostrSigner;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/clip_gallery_backup.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/library_backup_archive.dart';
import 'package:openvine/services/library_backup_service.dart';
import 'package:openvine/utils/draft_audio_path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockSigner extends Mock implements NostrSigner {}

class _MockVerifier extends Mock implements ClipProvenanceVerifier {}

/// One device: its own database and documents directory.
class _Device {
  _Device(
    String name, {
    NostrSigner? signer,
    ClipProvenanceVerifier? verifier,
    LibraryBackupClipSigner? signOwnClips,
    LibraryBackupCredentialCheck? hasCredentials,
    bool canSign = false,
  }) : documents = Directory.systemTemp.createTempSync(name) {
    final database = AppDatabase.test(NativeDatabase.memory());
    this.database = database;
    clips = ClipLibraryService(
      clipsDao: database.clipsDao,
      draftsDao: database.draftsDao,
      clipCategoriesDao: database.clipCategoriesDao,
      ownerPubkey: _owner,
    );
    drafts = DraftStorageService(
      draftsDao: database.draftsDao,
      clipsDao: database.clipsDao,
      ownerPubkey: _owner,
    );
    backup = LibraryBackupService(
      clipLibrary: clips,
      draftStorage: drafts,
      signer: signer ?? _MockSigner(),
      ownerPubkey: _owner,
      documentsPath: documents.path,
      verifier: verifier,
      signOwnClips: signOwnClips,
      hasCredentials: hasCredentials,
      canSign: canSign,
    );
  }

  final Directory documents;
  late final AppDatabase database;
  late final ClipLibraryService clips;
  late final DraftStorageService drafts;
  late final LibraryBackupService backup;

  /// Writes [bytes] to [relativePath] below the documents directory.
  File write(String relativePath, List<int> bytes) =>
      File(p.join(documents.path, relativePath))
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);

  Future<void> dispose() async {
    await database.close();
    if (documents.existsSync()) documents.deleteSync(recursive: true);
  }
}

final String _owner = testPubkeyFromSeed(1);
const _proof = '{"claim_generator":"divine","signature":"abc"}';
final String _recordingHash = 'f' * 64;

DivineVideoClip _clip(
  _Device device,
  String id, {
  List<int> bytes = const [1, 2, 3, 4],
}) {
  final video = device.write('$id.mp4', bytes);
  final thumbnail = device.write('$id.jpg', const [9, 9]);
  return DivineVideoClip(
    id: id,
    video: EditorVideo.file(video.path),
    thumbnailPath: thumbnail.path,
    duration: const Duration(seconds: 3),
    recordedAt: DateTime.utc(2026, 12, 1, 9),
    targetAspectRatio: .vertical,
    originalAspectRatio: 9 / 16,
    proofManifestJson: _proof,
    recordingSha256: _recordingHash,
  );
}

void main() {
  group(LibraryBackupService, () {
    late PathProviderPlatform originalPathProvider;
    late MockPathProviderPlatform pathProvider;
    late _Device deviceA;
    late _Device deviceB;
    late Directory scratch;
    late bool previousDriftWarning;

    void useDevice(_Device device) =>
        pathProvider.setApplicationDocumentsPath(device.documents.path);

    /// Backs up device A and restores the file on device B.
    Future<LibraryRestoreResult> transfer() async {
      useDevice(deviceA);
      final contents = (await deviceA.backup.collect()).contents;
      final archive = p.join(scratch.path, 'library.divinebackup');
      final key = LibraryBackupKey(
        bytes: List<int>.filled(backupKeyLength, 4),
        wrapped: 'wrapped',
      );
      final output = File(archive).openWrite();
      await LibraryBackupArchive.write(
        contents: contents,
        sink: (bytes) async => output.add(bytes),
        ownerPubkey: _owner,
        appVersion: '1.0.0',
        key: key,
      );
      await output.close();
      useDevice(deviceB);
      final staged = await LibraryBackupArchive.stage(
        source: File(archive).openRead(),
        key: base64Encode(key.bytes),
        documentsPath: deviceB.documents.path,
        stagingPath: deviceB.backup.newStagingPath(),
      );
      return deviceB.backup.restore(staged);
    }

    setUp(() {
      // Two devices means two databases of one class, on purpose.
      previousDriftWarning = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      originalPathProvider = PathProviderPlatform.instance;
      pathProvider = MockPathProviderPlatform();
      PathProviderPlatform.instance = pathProvider;
      deviceA = _Device('backup_device_a_');
      deviceB = _Device('backup_device_b_');
      scratch = Directory.systemTemp.createTempSync('backup_scratch_');
      useDevice(deviceA);
    });

    tearDown(() async {
      PathProviderPlatform.instance = originalPathProvider;
      await deviceA.dispose();
      await deviceB.dispose();
      scratch.deleteSync(recursive: true);
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = previousDriftWarning;
    });

    group('collect', () {
      test('carries a clip with its files and provenance', () async {
        await deviceA.clips.saveClip(_clip(deviceA, 'clip-a'));

        final collection = await deviceA.backup.collect();

        final contents = collection.contents;
        expect(contents.clipCount, equals(1));
        expect(collection.leftOut, isEmpty);
        expect(
          contents.files.map((file) => file.archivePath),
          unorderedEquals(['clip-a.mp4', 'clip-a.jpg']),
        );
        expect(contents.totalBytes, equals(6));
        final record = contents.records.firstWhere(
          (record) =>
              record[LibraryBackupRecord.type] == LibraryBackupRecord.clipType,
        );
        final json = record[LibraryBackupRecord.clip]! as Map<String, dynamic>;
        expect(json['proofManifestJson'], equals(_proof));
        expect(json['recordingSha256'], equals(_recordingHash));
      });

      test('leaves out a clip whose footage is gone', () async {
        final clip = _clip(deviceA, 'gone');
        await deviceA.clips.saveClip(clip);
        File(clip.video!.file!.path).deleteSync();

        final collection = await deviceA.backup.collect();

        expect(collection.contents.clipCount, equals(0));
        expect(collection.contents.files, isEmpty);
        expect(
          collection.leftOut.map((clip) => (clip.clip.id, clip.reason)),
          equals([('gone', LibraryBackupLeftOutReason.missingFootage)]),
        );
      });

      test('carries drafts but not published ones', () async {
        await deviceA.drafts.saveDraft(
          DivineVideoDraft.create(
            id: 'draft-open',
            clips: [_clip(deviceA, 'draft-clip')],
            title: 'Open',
            description: '',
            hashtags: const {},
            selectedApproach: 'native',
          ),
        );
        await deviceA.drafts.saveDraft(
          DivineVideoDraft.create(
            id: 'draft-posted',
            clips: [_clip(deviceA, 'posted-clip')],
            title: 'Posted',
            description: '',
            hashtags: const {},
            selectedApproach: 'native',
          ).copyWith(publishStatus: PublishStatus.published),
        );

        final contents = (await deviceA.backup.collect()).contents;

        expect(contents.draftCount, equals(1));
        expect(
          contents.files.map((file) => file.archivePath),
          unorderedEquals(['draft-clip.mp4', 'draft-clip.jpg']),
        );
      });
    });

    group('credentials', () {
      late _MockVerifier verifier;
      late Map<String, ClipProvenanceStatus> statuses;

      setUp(() {
        verifier = _MockVerifier();
        statuses = {};
        when(() => verifier.verify(any())).thenAnswer(
          (invocation) async => ClipProvenanceResult(
            statuses[p.basenameWithoutExtension(
                  invocation.positionalArguments.single as String,
                )] ??
                ClipProvenanceStatus.verified,
          ),
        );
      });

      /// A device that checks every clip with [verifier].
      _Device checkedDevice({
        LibraryBackupClipSigner? sign,
        LibraryBackupCredentialCheck? hasCredentials,
        bool canSign = true,
      }) {
        final device = _Device(
          'backup_checked_',
          verifier: verifier,
          signOwnClips: sign,
          hasCredentials: hasCredentials,
          canSign: canSign,
        );
        addTearDown(device.dispose);
        useDevice(device);
        return device;
      }

      Future<List<(String, LibraryBackupLeftOutReason)>> leftOut(
        _Device device,
      ) async => [
        for (final clip in (await device.backup.collect()).leftOut)
          (clip.clip.id, clip.reason),
      ];

      test('backs up a clip whose credentials verify', () async {
        final device = checkedDevice();
        await device.clips.saveClip(_clip(device, 'signed'));

        final collection = await device.backup.collect();

        expect(collection.contents.clipCount, equals(1));
        expect(collection.leftOut, isEmpty);
      });

      test('signs the own unsigned clips before checking them', () async {
        const lateProof = '{"claim_generator":"divine","signature":"late"}';
        final offered = <String>[];
        late _Device device;
        device = checkedDevice(
          sign: (clips) async {
            for (final clip in clips) {
              offered.add(clip.id);
              await device.clips.saveClip(
                clip.copyWith(proofManifestJson: lateProof),
              );
              statuses[clip.id] = ClipProvenanceStatus.verified;
            }
            return const {};
          },
        );
        await device.clips.saveClip(_clip(device, 'unsigned'));
        statuses['unsigned'] = ClipProvenanceStatus.noCredentials;

        final collection = await device.backup.collect();

        expect(offered, equals(['unsigned']));
        expect(collection.leftOut, isEmpty);
        final record = collection.contents.records.firstWhere(
          (record) =>
              record[LibraryBackupRecord.type] == LibraryBackupRecord.clipType,
        );
        final json = record[LibraryBackupRecord.clip]! as Map<String, dynamic>;
        expect(json['proofManifestJson'], equals(lateProof));
      });

      test('names a clip that signing could not reach yet', () async {
        final device = checkedDevice(
          sign: (clips) async => {for (final clip in clips) clip.id},
        );
        await device.clips.saveClip(_clip(device, 'offline'));
        statuses['offline'] = ClipProvenanceStatus.noCredentials;

        expect(
          await leftOut(device),
          equals([('offline', LibraryBackupLeftOutReason.signingUnavailable)]),
        );
      });

      test('counts every clip as not reached when signing fails', () async {
        final device = checkedDevice(
          sign: (_) async => throw const SocketException('offline'),
        );
        await device.clips.saveClip(_clip(device, 'offline'));
        statuses['offline'] = ClipProvenanceStatus.noCredentials;

        expect(
          await leftOut(device),
          equals([('offline', LibraryBackupLeftOutReason.signingUnavailable)]),
        );
      });

      test('names a clip this build cannot sign, without signing', () async {
        var signed = false;
        final device = checkedDevice(
          canSign: false,
          sign: (_) async {
            signed = true;
            return const {};
          },
        );
        await device.clips.saveClip(_clip(device, 'unsigned'));
        statuses['unsigned'] = ClipProvenanceStatus.noCredentials;

        expect(
          await leftOut(device),
          equals([('unsigned', LibraryBackupLeftOutReason.signingUnsupported)]),
        );
        expect(signed, isFalse);
      });

      test('names a clip without credentials that signing skips', () async {
        final device = checkedDevice(sign: (_) async => const {});
        await device.clips.saveClip(_clip(device, 'foreign'));
        statuses['foreign'] = ClipProvenanceStatus.noCredentials;

        expect(
          await leftOut(device),
          equals([('foreign', LibraryBackupLeftOutReason.noProof)]),
        );
      });

      for (final status in [
        ClipProvenanceStatus.untrustedSigner,
        ClipProvenanceStatus.invalid,
        ClipProvenanceStatus.notCameraCapture,
      ]) {
        test('names a clip whose check ends ${status.name}', () async {
          final device = checkedDevice(sign: (_) async => const {});
          await device.clips.saveClip(_clip(device, 'rejected'));
          statuses['rejected'] = status;

          expect(
            await leftOut(device),
            equals([('rejected', LibraryBackupLeftOutReason.notVerified)]),
          );
        });
      }

      test('looks for a manifest when the check cannot run', () async {
        final device = checkedDevice(
          sign: (_) async => const {},
          hasCredentials: (path) async =>
              p.basenameWithoutExtension(path) == 'carried',
        );
        await device.clips.saveClip(_clip(device, 'carried'));
        await device.clips.saveClip(_clip(device, 'bare'));
        statuses['carried'] = ClipProvenanceStatus.unavailable;
        statuses['bare'] = ClipProvenanceStatus.unavailable;

        final collection = await device.backup.collect();

        expect(collection.contents.clipCount, equals(1));
        expect(
          [for (final clip in collection.leftOut) (clip.clip.id, clip.reason)],
          equals([('bare', LibraryBackupLeftOutReason.noProof)]),
        );
      });

      group('drafts', () {
        DivineVideoDraft draft(_Device device, {String id = 'draft-open'}) =>
            DivineVideoDraft.create(
              id: id,
              clips: [_clip(device, '$id-clip')],
              title: 'Open',
              description: '',
              hashtags: const {},
              selectedApproach: 'native',
            );

        Future<LibraryBackupCollection> collectDraft(
          _Device device,
          DivineVideoDraft draft,
        ) async {
          await device.drafts.saveDraft(draft);
          return device.backup.collect();
        }

        test('backs up a draft whose clips all verify', () async {
          final device = checkedDevice(sign: (_) async => const {});

          final collection = await collectDraft(device, draft(device));

          expect(collection.contents.draftCount, equals(1));
          expect(collection.leftOutDrafts, isEmpty);
        });

        test('leaves out a draft with a clip lacking credentials', () async {
          final device = checkedDevice(sign: (_) async => const {});
          statuses['draft-open-clip'] = ClipProvenanceStatus.noCredentials;

          final collection = await collectDraft(device, draft(device));

          expect(collection.contents.draftCount, equals(0));
          expect(collection.contents.files, isEmpty);
          expect(
            [
              for (final entry in collection.leftOutDrafts)
                (entry.draft.id, entry.reason),
            ],
            equals([('draft-open', LibraryBackupLeftOutReason.noProof)]),
          );
        });

        test('signs the own clips of a draft before checking them', () async {
          final offered = <String>[];
          final device = checkedDevice(
            sign: (clips) async {
              for (final clip in clips) {
                offered.add(clip.id);
                statuses[clip.id] = ClipProvenanceStatus.verified;
              }
              return const {};
            },
          );
          statuses['draft-open-clip'] = ClipProvenanceStatus.noCredentials;

          final collection = await collectDraft(device, draft(device));

          expect(offered, contains('draft-open-clip'));
          expect(collection.contents.draftCount, equals(1));
          expect(collection.leftOutDrafts, isEmpty);
        });

        test('leaves out a draft whose overlay clip does not verify', () async {
          final device = checkedDevice(sign: (_) async => const {});
          final overlay = _clip(device, 'overlay');
          statuses['overlay'] = ClipProvenanceStatus.untrustedSigner;

          final collection = await collectDraft(
            device,
            draft(device).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'layers': [
                      DetachedClipLayerData(
                        clip: overlay,
                        layerId: 'layer-1',
                      ).toMeta(),
                    ],
                  },
                ],
              },
            ),
          );

          expect(
            [
              for (final entry in collection.leftOutDrafts)
                (entry.draft.id, entry.reason),
            ],
            equals([('draft-open', LibraryBackupLeftOutReason.notVerified)]),
          );
        });

        test('drops a cached render that does not verify', () async {
          final device = checkedDevice(sign: (_) async => const {});
          final render = _clip(device, 'render');
          statuses['render'] = ClipProvenanceStatus.noCredentials;

          final collection = await collectDraft(
            device,
            draft(device).copyWith(finalRenderedClip: render),
          );

          expect(collection.leftOutDrafts, isEmpty);
          final record = collection.contents.records.firstWhere(
            (record) =>
                record[LibraryBackupRecord.type] ==
                LibraryBackupRecord.draftType,
          );
          final json =
              record[LibraryBackupRecord.draft]! as Map<String, dynamic>;
          expect(json, isNot(contains('finalRenderedClip')));
          expect(
            collection.contents.files.map((file) => file.archivePath),
            unorderedEquals(['draft-open-clip.mp4', 'draft-open-clip.jpg']),
          );
        });

        test('keeps a cached render that verifies', () async {
          final device = checkedDevice(sign: (_) async => const {});
          final render = _clip(device, 'render');

          final collection = await collectDraft(
            device,
            draft(device).copyWith(finalRenderedClip: render),
          );

          expect(
            collection.contents.files.map((file) => file.archivePath),
            containsAll(['render.mp4', 'render.jpg']),
          );
        });
      });

      test('leaves out a stop-motion clip without checking it', () async {
        final device = checkedDevice();
        final frame = device.write('motion-frame.jpg', const [1, 2]);
        final thumbnail = device.write('motion.jpg', const [3]);
        await device.clips.saveClip(
          DivineVideoClip(
            id: 'motion',
            stopMotionFrames: [
              StopMotionClipFrame(
                path: frame.path,
                duration: const Duration(milliseconds: 66),
              ),
            ],
            thumbnailPath: thumbnail.path,
            duration: const Duration(milliseconds: 66),
            recordedAt: DateTime.utc(2026, 12, 1, 9),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
        );

        expect(
          await leftOut(device),
          equals([('motion', LibraryBackupLeftOutReason.stopMotion)]),
        );
        verifyNever(() => verifier.verify(any()));
      });
    });

    group('restore', () {
      test('brings back clips with identical files and provenance', () async {
        await deviceA.clips.saveClip(
          _clip(
            deviceA,
            'clip-a',
            bytes: List<int>.generate(5000, (i) => i % 256),
          ),
        );

        final result = await transfer();

        expect(result.restoredClips, equals(1));
        final restored = (await deviceB.clips.getAllClips()).single;
        expect(restored.proofManifestJson, equals(_proof));
        // Late signing would trust a hash from the file, which its owner
        // can edit.
        expect(restored.recordingSha256, isNull);
        expect(
          p.dirname(restored.video!.file!.path),
          equals(deviceB.documents.path),
        );
        expect(
          File(restored.video!.file!.path).readAsBytesSync(),
          equals(List<int>.generate(5000, (i) => i % 256)),
        );
        expect(File(restored.thumbnailPath!).existsSync(), isTrue);
      });

      test('files clips under categories of the same name', () async {
        final travel = (await deviceA.clips.createCategory('Travel'))!;
        await deviceA.clips.saveClip(_clip(deviceA, 'filed'));
        await deviceA.clips.setClipCategory(
          clipId: 'filed',
          categoryId: travel.id,
        );
        await deviceA.clips.setClipArchived(clipId: 'filed', archived: true);
        useDevice(deviceB);
        final existing = (await deviceB.clips.createCategory('Travel'))!;

        await transfer();

        final restored = (await deviceB.clips.getClipById('filed'))!;
        expect(restored.categoryId, equals(existing.id));
        expect(restored.archivedAt, isNotNull);
        expect(await deviceB.clips.getCategories(), hasLength(1));
      });

      test('drops what only describes the other device', () async {
        await deviceA.clips.saveClip(
          _clip(deviceA, 'saved').copyWith(
            galleryBackup: const ClipGalleryBackup(
              status: ClipGalleryBackupStatus.saved,
              recordingPath: 'saved.mp4',
            ),
          ),
        );

        await transfer();

        expect(
          (await deviceB.clips.getClipById('saved'))!.galleryBackup,
          isNull,
        );
      });

      test('takes no recording hash from the backup, at any depth', () async {
        final source = deviceA.write('source.mp4', const [5, 5, 5]);
        await deviceA.clips.saveClip(
          _clip(deviceA, 'edit').copyWith(
            derivedFrom: [
              C2paEditSource(
                path: source.path,
                recordingSha256: _recordingHash,
              ),
            ],
          ),
        );

        await transfer();

        final restored = (await deviceB.clips.getClipById('edit'))!;
        expect(restored.derivedFrom, hasLength(1));
        expect(restored.derivedFrom!.single.recordingSha256, isNull);
      });

      group('credentials', () {
        late _MockVerifier verifier;
        late Map<String, ClipProvenanceStatus> statuses;
        late List<String> checkedPaths;

        /// Device B checks every restored video; device A checked nothing, as
        /// a backup changed after it was written did not go through a check.
        Future<void> checkOnRestore({
          LibraryBackupCredentialCheck? hasCredentials,
        }) async {
          verifier = _MockVerifier();
          statuses = {};
          checkedPaths = [];
          when(() => verifier.verify(any())).thenAnswer((invocation) async {
            final path = invocation.positionalArguments.single as String;
            checkedPaths.add(path);
            return ClipProvenanceResult(
              statuses[p.basenameWithoutExtension(path)] ??
                  ClipProvenanceStatus.verified,
            );
          });
          // The group's tearDown disposes the replacement.
          await deviceB.dispose();
          deviceB = _Device(
            'backup_restore_checked_',
            verifier: verifier,
            hasCredentials: hasCredentials,
          );
        }

        DivineVideoDraft draft(List<DivineVideoClip> clips) =>
            DivineVideoDraft.create(
              id: 'draft-1',
              clips: clips,
              title: 'Trip',
              description: '',
              hashtags: const {},
              selectedApproach: 'native',
            );

        test('brings back a clip whose video verifies', () async {
          await checkOnRestore();
          await deviceA.clips.saveClip(_clip(deviceA, 'signed'));

          final result = await transfer();

          expect(result.restoredClips, equals(1));
          expect(result.unproven, isZero);
          // Checked before it is moved into the library.
          expect(
            checkedPaths.single,
            startsWith(
              p.join(
                deviceB.documents.path,
                LibraryBackupService.stagingDirectoryPrefix,
              ),
            ),
          );
        });

        for (final status in [
          ClipProvenanceStatus.noCredentials,
          ClipProvenanceStatus.untrustedSigner,
          ClipProvenanceStatus.invalid,
          ClipProvenanceStatus.notCameraCapture,
        ]) {
          test('leaves out a clip whose check is ${status.name}', () async {
            await checkOnRestore();
            statuses['forged'] = status;
            await deviceA.clips.saveClip(_clip(deviceA, 'forged'));

            final result = await transfer();

            expect(result.restoredClips, isZero);
            expect(result.unproven, equals(1));
            expect(await deviceB.clips.getClipById('forged'), isNull);
            expect(
              File(p.join(deviceB.documents.path, 'forged.mp4')).existsSync(),
              isFalse,
            );
          });
        }

        test('leaves out a clip without a manifest when the check cannot '
            'run', () async {
          await checkOnRestore(hasCredentials: (_) async => false);
          statuses['forged'] = ClipProvenanceStatus.unavailable;
          await deviceA.clips.saveClip(_clip(deviceA, 'forged'));

          final result = await transfer();

          expect(result.unproven, equals(1));
          expect(await deviceB.clips.getClipById('forged'), isNull);
        });

        test('leaves out a draft with a clip whose video does not '
            'verify', () async {
          await checkOnRestore();
          statuses['forged'] = ClipProvenanceStatus.noCredentials;
          await deviceA.drafts.saveDraft(
            draft([_clip(deviceA, 'signed'), _clip(deviceA, 'forged')]),
          );

          final result = await transfer();

          expect(result.restoredDrafts, isZero);
          expect(result.unproven, equals(1));
          expect(await deviceB.drafts.getDraftById('draft-1'), isNull);
          expect(
            File(p.join(deviceB.documents.path, 'signed.mp4')).existsSync(),
            isFalse,
          );
        });

        test('brings back a clip and a draft that share a video', () async {
          await checkOnRestore();
          await deviceA.clips.saveClip(_clip(deviceA, 'shared'));
          await deviceA.drafts.saveDraft(draft([_clip(deviceA, 'shared')]));

          final result = await transfer();

          expect(result.restoredClips, equals(1));
          expect(result.restoredDrafts, equals(1));
          expect(result.unproven, isZero);
        });

        test('brings back both halves of a split clip', () async {
          await checkOnRestore();
          final half = _clip(deviceA, 'half');
          await deviceA.clips.saveClip(half);
          await deviceA.clips.saveClip(half.copyWith(id: 'half-2'));

          final result = await transfer();

          expect(result.restoredClips, equals(2));
          expect(result.unproven, isZero);
        });

        test('leaves out a draft whose overlay clip does not verify', () async {
          await checkOnRestore();
          statuses['overlay'] = ClipProvenanceStatus.noCredentials;
          await deviceA.drafts.saveDraft(
            draft([_clip(deviceA, 'signed')]).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'layers': [
                      DetachedClipLayerData(
                        clip: _clip(deviceA, 'overlay'),
                        layerId: 'layer-1',
                      ).toMeta(),
                    ],
                  },
                ],
              },
            ),
          );

          final result = await transfer();

          expect(result.restoredDrafts, isZero);
          expect(result.unproven, equals(1));
          expect(await deviceB.drafts.getDraftById('draft-1'), isNull);
        });

        test('drops a cached render that does not verify and leaves its '
            'files out', () async {
          await checkOnRestore();
          statuses['render'] = ClipProvenanceStatus.noCredentials;
          await deviceA.drafts.saveDraft(
            draft([
              _clip(deviceA, 'signed'),
            ]).copyWith(finalRenderedClip: _clip(deviceA, 'render')),
          );

          final result = await transfer();

          expect(result.restoredDrafts, equals(1));
          final restored = (await deviceB.drafts.getDraftById('draft-1'))!;
          expect(restored.finalRenderedClip, isNull);
          expect(restored.clips.single.id, equals('signed'));
          expect(
            File(p.join(deviceB.documents.path, 'render.mp4')).existsSync(),
            isFalse,
          );
          expect(
            File(p.join(deviceB.documents.path, 'signed.mp4')).existsSync(),
            isTrue,
          );
        });
      });

      test('brings back a draft with its clips and local audio', () async {
        final audio = deviceA.write(
          p.join(libraryAudioImportsDirName, 'track.m4a'),
          const [7, 7, 7],
        );
        await deviceA.drafts.saveDraft(
          DivineVideoDraft.create(
            id: 'draft-1',
            clips: [_clip(deviceA, 'draft-clip')],
            title: 'Trip',
            description: 'Day one',
            hashtags: const {'travel'},
            selectedApproach: 'native',
            selectedSound: AudioEvent.fromLocalImport(
              id: '${AudioEvent.localImportMarker}_track',
              filePath: audio.path,
              createdAt: 1,
              title: 'Track',
              mimeType: 'audio/mp4',
            ),
          ),
        );

        final result = await transfer();

        expect(result.restoredDrafts, equals(1));
        final draft = (await deviceB.drafts.getDraftById('draft-1'))!;
        expect(draft.title, equals('Trip'));
        expect(draft.clips.single.proofManifestJson, equals(_proof));
        expect(
          File(draft.clips.single.video!.file!.path).existsSync(),
          isTrue,
        );
        final restoredAudio = File(
          p.join(
            deviceB.documents.path,
            libraryAudioImportsDirName,
            'track.m4a',
          ),
        );
        expect(restoredAudio.readAsBytesSync(), equals(const [7, 7, 7]));
      });

      test('keeps a clip this device already has', () async {
        await deviceA.clips.saveClip(_clip(deviceA, 'shared'));
        useDevice(deviceB);
        final local = _clip(deviceB, 'shared').copyWith(libraryTitle: 'Mine');
        await deviceB.clips.saveClip(local);

        final result = await transfer();

        expect(result.restoredClips, equals(0));
        expect(result.alreadyPresent, equals(1));
        expect(
          (await deviceB.clips.getClipById('shared'))!.libraryTitle,
          equals('Mine'),
        );
      });

      test('leaves out a clip whose file differs from one here', () async {
        await deviceA.clips.saveClip(
          _clip(deviceA, 'clash', bytes: const [1, 1, 1]),
        );
        deviceB.write('clash.mp4', const [2, 2, 2]);

        final result = await transfer();

        expect(result.conflicting, equals(1));
        expect(await deviceB.clips.getClipById('clash'), isNull);
        expect(
          File(p.join(deviceB.documents.path, 'clash.mp4')).readAsBytesSync(),
          equals(const [2, 2, 2]),
        );
      });

      test('reuses an identical file that is already here', () async {
        await deviceA.clips.saveClip(
          _clip(deviceA, 'same', bytes: const [5, 5]),
        );
        deviceB.write('same.mp4', const [5, 5]);

        final result = await transfer();

        expect(result.restoredClips, equals(1));
      });

      test('keeps this device recovery draft and adds the other', () async {
        DivineVideoDraft autosave(_Device device, String title) =>
            DivineVideoDraft.create(
              id: VideoEditorConstants.autoSaveId,
              clips: [_clip(device, '${device.hashCode}-take')],
              title: title,
              description: '',
              hashtags: const {},
              selectedApproach: 'native',
            );
        await deviceA.drafts.saveDraft(autosave(deviceA, 'From A'));
        useDevice(deviceB);
        await deviceB.drafts.saveDraft(autosave(deviceB, 'From B'));

        final result = await transfer();

        expect(result.restoredDrafts, equals(1));
        final titles = (await deviceB.drafts.getAllDrafts())
            .map((draft) => draft.title)
            .toList();
        expect(titles, unorderedEquals(['From A', 'From B']));
        expect(
          (await deviceB.drafts.getDraftById(
            VideoEditorConstants.autoSaveId,
          ))!.title,
          equals('From B'),
        );
      });

      test('deletes the staging directory when done', () async {
        await deviceA.clips.saveClip(_clip(deviceA, 'clip-a'));

        await transfer();

        expect(
          deviceB.documents.listSync().whereType<Directory>().where(
            (dir) => p
                .basename(dir.path)
                .startsWith(LibraryBackupService.stagingDirectoryPrefix),
          ),
          isEmpty,
        );
      });

      test('counts a record that cannot be read', () async {
        final staging = deviceB.backup.newStagingPath();
        Directory(staging).createSync();

        final result = await deviceB.backup.restore(
          StagedLibraryBackup(
            stagingPath: staging,
            records: const [
              {'type': 'clip', 'clip': 'not a clip', 'files': <String>[]},
              {
                'type': 'draft',
                'draft': {'title': 'no id'},
                'files': <String>[],
              },
            ],
            files: const {},
          ),
        );

        expect(result.unreadable, equals(2));
        expect(Directory(staging).existsSync(), isFalse);
      });
    });

    group('keys', () {
      late _MockSigner signer;
      late _Device device;

      LibraryBackupHeader headerFor(LibraryBackupKey key, String owner) =>
          LibraryBackupHeader(
            createdAt: DateTime.utc(2026),
            appVersion: '1.0.0',
            ownerPubkey: owner,
            ownerSalt: List<int>.filled(backupOwnerSaltLength, 1),
            wrappedKey: key.wrapped,
            chunkSize: defaultBackupChunkSize,
            noncePrefix: List<int>.filled(backupNoncePrefixLength, 0),
          );

      setUp(() {
        signer = _MockSigner();
        when(() => signer.nip44Encrypt(any(), any())).thenAnswer(
          (call) async =>
              'to:${call.positionalArguments[0]}:'
              '${call.positionalArguments[1]}',
        );
        when(() => signer.nip44Decrypt(any(), any())).thenAnswer((call) async {
          final wrapped = call.positionalArguments[1] as String;
          return wrapped.substring('to:$_owner:'.length);
        });
        device = _Device('backup_keys_', signer: signer);
      });

      tearDown(() => device.dispose());

      test('wraps the key to the account itself and unwraps it', () async {
        final key = await device.backup.newKey();

        expect(key.wrapped, startsWith('to:$_owner:'));
        expect(
          await device.backup.unwrapKey(headerFor(key, _owner)),
          equals(base64Encode(key.bytes)),
        );
      });

      test('refuses a backup of another account', () async {
        final key = await device.backup.newKey();

        await expectLater(
          device.backup.unwrapKey(headerFor(key, testPubkeyFromSeed(9))),
          throwsA(isA<LibraryBackupWrongAccountException>()),
        );
        verifyNever(() => signer.nip44Decrypt(any(), any()));
      });

      test('reports a signer that does not answer', () async {
        final key = await device.backup.newKey();
        when(
          () => signer.nip44Encrypt(any(), any()),
        ).thenAnswer((_) async => null);
        when(
          () => signer.nip44Decrypt(any(), any()),
        ).thenThrow(Exception('bunker offline'));

        await expectLater(
          device.backup.newKey(),
          throwsA(isA<LibraryBackupSignerException>()),
        );
        await expectLater(
          device.backup.unwrapKey(headerFor(key, _owner)),
          throwsA(isA<LibraryBackupSignerException>()),
        );
      });

      test('reports a signer that refuses to wrap', () async {
        when(
          () => signer.nip44Encrypt(any(), any()),
        ).thenThrow(Exception('refused'));
        when(
          () => signer.nip44Decrypt(any(), any()),
        ).thenAnswer((_) async => '');

        await expectLater(
          device.backup.newKey(),
          throwsA(isA<LibraryBackupSignerException>()),
        );
        await expectLater(
          device.backup.unwrapKey(
            headerFor(
              LibraryBackupKey(
                bytes: List<int>.filled(backupKeyLength, 1),
                wrapped: 'w',
              ),
              _owner,
            ),
          ),
          throwsA(isA<LibraryBackupSignerException>()),
        );
      });
    });

    group('deleteStaleStaging', () {
      test('removes staging directories only', () async {
        final stale = Directory(deviceA.backup.newStagingPath())
          ..createSync(recursive: true);
        final other = Directory(p.join(deviceA.documents.path, 'keep'))
          ..createSync();

        await deviceA.backup.deleteStaleStaging();

        expect(stale.existsSync(), isFalse);
        expect(other.existsSync(), isTrue);
      });
    });
  });
}
