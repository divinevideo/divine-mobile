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
import 'package:openvine/extensions/draft_local_audio_extensions.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/clip_gallery_backup.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_boomerang.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_stabilization.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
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
    LibraryBackupPhotoSigner? signOwnPhotos,
    LibraryBackupClipSigner? signOwnClips,
    LibraryBackupEditStepSigner? signEditSteps,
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
      signOwnPhotos: signOwnPhotos,
      signOwnClips: signOwnClips,
      signEditSteps: signEditSteps,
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

/// The clip `<id>-take`, reversed in the editor: it plays `<id>-reversed.mp4`
/// and can swap the forward take back in.
DivineVideoClip _reversedTake(_Device device, String id) {
  final take = _clip(device, '$id-take');
  final forward = take.video!.file!.path;
  final reversed = device.write('$id-reversed.mp4', const [5, 6, 7]);
  // A new id makes a new logical clip, which drops the reverse caches.
  return take
      .copyWith(id: id)
      .copyWith(
        video: EditorVideo.file(reversed.path),
        reversed: true,
        forwardVideoPath: forward,
        reversedVideoPath: reversed.path,
        derivedFrom: [C2paEditSource(path: forward)],
      );
}

/// The dual-camera take `<id>`, whose second camera recorded
/// `<id>-second.mp4`.
DivineVideoClip _dualTake(_Device device, String id) =>
    _clip(
      device,
      id,
    ).copyWith(
      secondaryCamera: SecondaryCameraTake(clip: _clip(device, '$id-second')),
    );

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

/// The files below [device]'s documents directory, relative to it.
Set<String> _filesOn(_Device device) => {
  for (final entity in device.documents.listSync(recursive: true))
    if (entity is File) p.relative(entity.path, from: device.documents.path),
};

/// [paths] relative to [device]'s documents directory.
Set<String> _relativeTo(_Device device, Iterable<String?> paths) => {
  for (final path in paths)
    if (path != null) p.relative(path, from: device.documents.path),
};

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
        LibraryBackupPhotoSigner? signPhotos,
        LibraryBackupClipSigner? sign,
        LibraryBackupEditStepSigner? signSteps,
        LibraryBackupCredentialCheck? hasCredentials,
        bool canSign = true,
      }) {
        final device = _Device(
          'backup_checked_',
          verifier: verifier,
          signOwnPhotos: signPhotos,
          signOwnClips: sign,
          signEditSteps: signSteps,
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

      test('signs the green-screen photos before the clips', () async {
        const key = ClipChromaKey(key: ChromaKey.greenScreen());
        final order = <String>[];
        final offered = <String>[];
        final device = checkedDevice(
          signPhotos: (paths) async {
            order.add('photos');
            offered.addAll(paths);
            statuses['backdrop'] = ClipProvenanceStatus.verified;
            return const {};
          },
          sign: (_) async {
            order.add('clips');
            return const {};
          },
        );
        final backdrop = device.write('backdrop.jpg', const [9]);
        await device.clips.saveClip(
          _clip(
            device,
            'keyed',
          ).copyWith(chromaKey: key.withImageBackground(backdrop.path)),
        );
        statuses['backdrop'] = ClipProvenanceStatus.noCredentials;

        final collection = await device.backup.collect();

        expect(order, equals(['photos', 'clips']));
        expect(offered, equals([backdrop.path]));
        final record = collection.contents.records.firstWhere(
          (record) =>
              record[LibraryBackupRecord.type] == LibraryBackupRecord.clipType,
        );
        final json = record[LibraryBackupRecord.clip]! as Map<String, dynamic>;
        expect(
          (json['chromaKey'] as Map)['backgroundImage'],
          equals('backdrop.jpg'),
        );
      });

      test(
        'signs a backdrop used only by a draft before checking it',
        () async {
          const key = ClipChromaKey(key: ChromaKey.greenScreen());
          final offered = <String>[];
          final device = checkedDevice(
            signPhotos: (paths) async {
              offered.addAll(paths);
              statuses['draft-backdrop'] = ClipProvenanceStatus.verified;
              return const {};
            },
            sign: (_) async => const {},
          );
          final backdrop = device.write('draft-backdrop.jpg', const [7]);
          statuses['draft-backdrop'] = ClipProvenanceStatus.noCredentials;
          await device.drafts.saveDraft(
            DivineVideoDraft.create(
              id: 'draft-only',
              clips: [
                _clip(device, 'draft-take').copyWith(
                  captureChromaKey: key.withImageBackground(backdrop.path),
                ),
              ],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: 'native',
            ),
          );

          final collection = await device.backup.collect();

          expect(offered, equals([backdrop.path]));
          expect(collection.leftOutDrafts, isEmpty);
          final record = collection.contents.records.singleWhere(
            (record) =>
                record[LibraryBackupRecord.type] ==
                LibraryBackupRecord.draftType,
          );
          final json =
              record[LibraryBackupRecord.draft]! as Map<String, dynamic>;
          final clip = (json['clips'] as List).single as Map;
          expect(
            (clip['captureChromaKey'] as Map)['backgroundImage'],
            equals('draft-backdrop.jpg'),
          );
          expect(
            collection.contents.files.map((file) => file.archivePath),
            contains('draft-backdrop.jpg'),
          );
        },
      );

      test('takes a green-screen photo without credentials out of its '
          'key', () async {
        const key = ClipChromaKey(key: ChromaKey.greenScreen());
        final device = checkedDevice(sign: (_) async => const {});
        final backdrop = device.write('backdrop.jpg', const [9]);
        await device.clips.saveClip(
          _clip(
            device,
            'keyed',
          ).copyWith(chromaKey: key.withImageBackground(backdrop.path)),
        );
        statuses['backdrop'] = ClipProvenanceStatus.noCredentials;

        final collection = await device.backup.collect();

        expect(collection.contents.clipCount, equals(1));
        final record = collection.contents.records.firstWhere(
          (record) =>
              record[LibraryBackupRecord.type] == LibraryBackupRecord.clipType,
        );
        final json = record[LibraryBackupRecord.clip]! as Map<String, dynamic>;
        final chromaKey = json['chromaKey'] as Map;
        expect(chromaKey['backgroundImage'], isNull);
        // The key itself stays; only its fill is gone.
        expect(chromaKey['similarity'], equals(key.key.similarity));
        expect(
          [for (final file in collection.contents.files) file.archivePath],
          isNot(contains('backdrop.jpg')),
        );
      });

      test('leaves out a clip whose green-screen photo signing could not '
          'reach yet', () async {
        const key = ClipChromaKey(key: ChromaKey.greenScreen());
        final device = checkedDevice(
          signPhotos: (paths) async => paths.toSet(),
          sign: (_) async => const {},
        );
        final backdrop = device.write('backdrop.jpg', const [9]);
        await device.clips.saveClip(
          _clip(
            device,
            'keyed',
          ).copyWith(chromaKey: key.withImageBackground(backdrop.path)),
        );
        statuses['backdrop'] = ClipProvenanceStatus.noCredentials;

        final collection = await device.backup.collect();

        expect(collection.contents.clipCount, isZero);
        expect(
          [for (final clip in collection.leftOut) (clip.clip.id, clip.reason)],
          equals([('keyed', LibraryBackupLeftOutReason.signingUnavailable)]),
        );
      });

      test('leaves out a clip whose green-screen photo was offered when '
          'photo signing failed outright', () async {
        const key = ClipChromaKey(key: ChromaKey.greenScreen());
        final device = checkedDevice(
          signPhotos: (_) async => throw const SocketException('offline'),
          sign: (_) async => const {},
        );
        final backdrop = device.write('backdrop.jpg', const [9]);
        await device.clips.saveClip(
          _clip(
            device,
            'keyed',
          ).copyWith(chromaKey: key.withImageBackground(backdrop.path)),
        );
        statuses['backdrop'] = ClipProvenanceStatus.noCredentials;

        final collection = await device.backup.collect();

        expect(collection.contents.clipCount, isZero);
        expect(
          [for (final clip in collection.leftOut) (clip.clip.id, clip.reason)],
          equals([('keyed', LibraryBackupLeftOutReason.signingUnavailable)]),
        );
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

        test('leaves out a draft whose laid-over clip fills its key with a '
            'photo signing could not reach yet', () async {
          const key = ClipChromaKey(key: ChromaKey.greenScreen());
          final device = checkedDevice(
            signPhotos: (paths) async => paths.toSet(),
            sign: (_) async => const {},
          );
          final backdrop = device.write('backdrop.jpg', const [9]);
          statuses['backdrop'] = ClipProvenanceStatus.noCredentials;

          final collection = await collectDraft(
            device,
            draft(device).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'layers': [
                      DetachedClipLayerData(
                        clip: _clip(device, 'overlay'),
                        layerId: 'layer-1',
                        chromaKey: key.withImageBackground(backdrop.path),
                      ).toMeta(),
                    ],
                  },
                ],
              },
            ),
          );

          expect(collection.contents.draftCount, isZero);
          expect(
            [
              for (final entry in collection.leftOutDrafts)
                (entry.draft.id, entry.reason),
            ],
            equals([
              ('draft-open', LibraryBackupLeftOutReason.signingUnavailable),
            ]),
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

        test('leaves out a draft whose earlier timeline holds a clip that '
            'does not verify', () async {
          final device = checkedDevice(sign: (_) async => const {});
          statuses['earlier'] = ClipProvenanceStatus.untrustedSigner;

          final collection = await collectDraft(
            device,
            draft(device).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'meta': {
                      VideoEditorConstants.clipsStateHistoryKey: [
                        _clip(device, 'earlier').toJson(),
                      ],
                    },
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

        test(
          'signs the edit steps of its own clips before checking them',
          () async {
            final offered = <C2paEditStep>[];
            final device = checkedDevice(
              sign: (_) async => const {},
              signSteps: (steps) async {
                for (final step in steps) {
                  offered.add(step);
                  statuses.remove(p.basenameWithoutExtension(step.path));
                }
                return const {};
              },
            );
            statuses['trip-reversed'] = ClipProvenanceStatus.noCredentials;
            final take = _reversedTake(device, 'trip');

            final collection = await collectDraft(
              device,
              draft(device).copyWith(clips: [take]),
            );

            // The forward take is the recording itself, not an edit of it.
            expect(
              offered.map((step) => step.path),
              equals([take.video!.file!.path]),
            );
            expect(offered.single.sources, equals(take.derivedFrom));
            expect(collection.contents.draftCount, equals(1));
            expect(
              collection.contents.files.map((file) => file.archivePath),
              containsAll(['trip-reversed.mp4', 'trip-take.mp4']),
            );
          },
        );
      });

      group('files the editor can swap in', () {
        Map<String, dynamic> clipRecord(LibraryBackupCollection collection) =>
            collection.contents.records.firstWhere(
                  (record) =>
                      record[LibraryBackupRecord.type] ==
                      LibraryBackupRecord.clipType,
                )[LibraryBackupRecord.clip]!
                as Map<String, dynamic>;

        test('carries one that verifies', () async {
          final device = checkedDevice(sign: (_) async => const {});
          await device.clips.saveClip(_reversedTake(device, 'trip'));

          final collection = await device.backup.collect();

          expect(clipRecord(collection)['forwardVideoPath'], 'trip-take.mp4');
          expect(
            collection.contents.files.map((file) => file.archivePath),
            contains('trip-take.mp4'),
          );
        });

        test('drops one that does not verify, with its field', () async {
          final device = checkedDevice(sign: (_) async => const {});
          statuses['trip-take'] = ClipProvenanceStatus.noCredentials;
          await device.clips.saveClip(_reversedTake(device, 'trip'));

          final collection = await device.backup.collect();

          expect(collection.leftOut, isEmpty);
          final json = clipRecord(collection);
          expect(json, isNot(contains('forwardVideoPath')));
          expect(json['reversedVideoPath'], equals('trip-reversed.mp4'));
          expect(
            collection.contents.files.map((file) => file.archivePath),
            unorderedEquals(['trip-reversed.mp4', 'trip-take.jpg']),
          );
        });

        test('drops one whose file is gone', () async {
          final device = checkedDevice(sign: (_) async => const {});
          final take = _clip(device, 'trip');
          final reversed = device.write('trip-reversed.mp4', const [5, 6]);
          await device.clips.saveClip(
            take.copyWith(
              reversedVideoPath: reversed.path,
              derivedFrom: [C2paEditSource(path: take.video!.file!.path)],
            ),
          );
          reversed.deleteSync();

          final collection = await device.backup.collect();

          expect(collection.leftOut, isEmpty);
          expect(clipRecord(collection), isNot(contains('reversedVideoPath')));
        });

        test('signs no edit step of footage someone sent', () async {
          final offered = <C2paEditStep>[];
          final device = checkedDevice(
            sign: (_) async => const {},
            signSteps: (steps) async {
              offered.addAll(steps);
              return const {};
            },
          );
          statuses['sent-reversed'] = ClipProvenanceStatus.noCredentials;
          await device.clips.saveClip(
            _reversedTake(device, 'sent').copyWith(importedSource: true),
          );

          expect(
            await leftOut(device),
            equals([('sent', LibraryBackupLeftOutReason.noProof)]),
          );
          expect(offered, isEmpty);
        });

        test('names a clip whose edit step signing could not reach '
            'yet', () async {
          final device = checkedDevice(
            sign: (_) async => const {},
            signSteps: (steps) async => {for (final step in steps) step.path},
          );
          statuses['trip-reversed'] = ClipProvenanceStatus.noCredentials;
          await device.clips.saveClip(_reversedTake(device, 'trip'));

          expect(
            await leftOut(device),
            equals([('trip', LibraryBackupLeftOutReason.signingUnavailable)]),
          );
        });
      });

      group('dual-camera takes', () {
        test('signs the second camera before checking it', () async {
          final offered = <String>[];
          final device = checkedDevice(
            sign: (clips) async {
              for (final clip in clips) {
                offered.add(clip.id);
                statuses.remove(clip.id);
              }
              return const {};
            },
          );
          statuses['take-second'] = ClipProvenanceStatus.noCredentials;
          await device.clips.saveClip(_dualTake(device, 'take'));

          final collection = await device.backup.collect();

          expect(offered, contains('take-second'));
          expect(collection.leftOut, isEmpty);
          expect(
            collection.contents.files.map((file) => file.archivePath),
            contains('take-second.mp4'),
          );
        });

        test('leaves out a clip whose second camera does not verify', () async {
          final device = checkedDevice(sign: (_) async => const {});
          statuses['take-second'] = ClipProvenanceStatus.untrustedSigner;
          await device.clips.saveClip(_dualTake(device, 'take'));

          expect(
            await leftOut(device),
            equals([('take', LibraryBackupLeftOutReason.notVerified)]),
          );
        });

        test('names a take whose second camera signing could not reach '
            'yet', () async {
          final device = checkedDevice(
            sign: (clips) async => {
              for (final clip in clips)
                if (clip.id == 'take-second') clip.id,
            },
          );
          statuses['take-second'] = ClipProvenanceStatus.noCredentials;
          await device.clips.saveClip(_dualTake(device, 'take'));

          expect(
            await leftOut(device),
            equals([('take', LibraryBackupLeftOutReason.signingUnavailable)]),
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

      test('takes no recording hash from the backup', () async {
        // Every clip of these tests carries one.
        await deviceA.clips.saveClip(_clip(deviceA, 'recording'));

        await transfer();

        final restored = (await deviceB.clips.getClipById('recording'))!;
        expect(restored.recordingSha256, isNull);
      });

      test('takes no edit sources from the backup, at any depth', () async {
        final source = deviceA.write('source.mp4', const [5, 5, 5]);
        await deviceA.clips.saveClip(
          _clip(deviceA, 'edit').copyWith(
            derivedFrom: [C2paEditSource(path: source.path)],
            boomerang: ClipBoomerang(
              sourcePath: deviceA.write('bounce.mp4', const [2]).path,
              sourceDuration: const Duration(seconds: 3),
              sourceDerivedFrom: [C2paEditSource(path: source.path)],
            ),
            stopMotionFrames: [
              StopMotionClipFrame(
                path: deviceA.write('turned.jpg', const [6]).path,
                duration: const Duration(milliseconds: 83),
                derivedFrom: [C2paEditSource(path: source.path)],
              ),
            ],
          ),
        );

        await transfer();

        final restored = (await deviceB.clips.getClipById('edit'))!;
        expect(restored.derivedFrom, isNull);
        expect(restored.boomerang, isNotNull);
        expect(restored.boomerang!.sourceDerivedFrom, isNull);
        expect(restored.stopMotionFrames!.single.derivedFrom, isNull);
        expect(
          restored.ownedFilePaths,
          isNot(contains(endsWith('source.mp4'))),
        );
      });

      test('takes no signing as an edit for a baked color mask', () async {
        const key = ClipChromaKey(key: ChromaKey.greenScreen());
        final overlay = _clip(deviceA, 'overlay');
        await deviceA.drafts.saveDraft(
          DivineVideoDraft.create(
            id: 'draft-1',
            clips: [_clip(deviceA, 'take')],
            title: 'Trip',
            description: '',
            hashtags: const {},
            selectedApproach: 'native',
          ).copyWith(
            editorStateHistory: {
              'history': [
                {
                  'layers': [
                    DetachedClipLayerData(
                      clip: overlay,
                      layerId: 'layer-1',
                      chromaKey: key,
                      bakedChromaKey: DetachedClipBakedChromaKey(
                        videoPath: deviceA.write('keyed.mp4', const [3]).path,
                        sourcePath: overlay.video!.file!.path,
                        chromaKey: key,
                        signsAsEdit: true,
                      ),
                    ).toMeta(),
                  ],
                },
              ],
            },
          ),
        );

        await transfer();

        final restored = (await deviceB.drafts.getDraftById('draft-1'))!;
        final layer = DetachedClipLayerData.fromMeta(
          Map<String, dynamic>.from(
            ((restored.editorStateHistory['history'] as List).single
                        as Map)['layers']
                    .single
                as Map,
          ),
          deviceB.documents.path,
        )!;
        expect(layer.bakedChromaKey, isNotNull);
        expect(layer.bakedChromaKey!.signsAsEdit, isFalse);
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

        test('takes a green-screen photo that does not verify out of its '
            'key', () async {
          await checkOnRestore();
          statuses['foreign'] = ClipProvenanceStatus.noCredentials;
          const key = ClipChromaKey(key: ChromaKey.greenScreen());
          final own = deviceA.write('own.jpg', const [7]);
          final foreign = deviceA.write('foreign.jpg', const [8]);
          final overlay = _clip(deviceA, 'overlay');
          await deviceA.clips.saveClip(
            _clip(deviceA, 'keyed').copyWith(
              chromaKey: key.withImageBackground(foreign.path),
              captureChromaKey: key.withImageBackground(own.path),
            ),
          );
          await deviceA.drafts.saveDraft(
            draft([_clip(deviceA, 'take')]).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'layers': [
                      DetachedClipLayerData(
                        clip: overlay,
                        layerId: 'layer-1',
                        chromaKey: key.withImageBackground(foreign.path),
                      ).toMeta(),
                    ],
                  },
                ],
              },
            ),
          );

          final result = await transfer();

          expect(result.restoredClips, equals(1));
          expect(result.restoredDrafts, equals(1));
          final clip = (await deviceB.clips.getClipById('keyed'))!;
          expect(clip.chromaKey, isNotNull);
          expect(clip.chromaKey!.backgroundImagePath, isNull);
          final ownPath = clip.captureChromaKey!.backgroundImagePath!;
          expect(File(ownPath).readAsBytesSync(), equals(const [7]));
          final restored = (await deviceB.drafts.getDraftById('draft-1'))!;
          final layer = DetachedClipLayerData.fromMeta(
            Map<String, dynamic>.from(
              ((restored.editorStateHistory['history'] as List).single
                          as Map)['layers']
                      .single
                  as Map,
            ),
            deviceB.documents.path,
          )!;
          expect(layer.chromaKey, isNotNull);
          expect(layer.chromaKey!.backgroundImagePath, isNull);
          expect(
            _filesOn(deviceB).where((file) => file.contains('foreign')),
            isEmpty,
          );
        });

        test(
          'refuses an unproven capture backdrop without losing footage',
          () async {
            await checkOnRestore();
            statuses['unproven-capture'] = ClipProvenanceStatus.noCredentials;
            const key = ClipChromaKey(key: ChromaKey.greenScreen());
            final backdrop = deviceA.write('unproven-capture.jpg', const [8]);
            await deviceA.clips.saveClip(
              _clip(deviceA, 'captured').copyWith(
                captureChromaKey: key.withImageBackground(backdrop.path),
              ),
            );

            final result = await transfer();

            expect(result.restoredClips, equals(1));
            final clip = (await deviceB.clips.getClipById('captured'))!;
            expect(clip.captureChromaKey, isNotNull);
            expect(clip.captureChromaKey!.backgroundImagePath, isNull);
            expect(
              File(clip.video!.file!.path).readAsBytesSync(),
              equals([1, 2, 3, 4]),
            );
            expect(checkedPaths, contains(endsWith('unproven-capture.jpg')));
            expect(
              _filesOn(deviceB)
                  .where((file) => file.contains('unproven-capture')),
              isEmpty,
            );
          },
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
            expect(_filesOn(deviceB), isEmpty);
          });
        }

        test('stops when the check cannot run and lets nothing in', () async {
          // Anyone can put a manifest in a file, and offline the signer is
          // never checked.
          await checkOnRestore(hasCredentials: (_) async => true);
          statuses['forged'] = ClipProvenanceStatus.unavailable;
          await deviceA.clips.saveClip(_clip(deviceA, 'forged'));

          await expectLater(
            transfer(),
            throwsA(isA<LibraryBackupUncheckedException>()),
          );

          expect(await deviceB.clips.getClipById('forged'), isNull);
          expect(
            deviceB.documents.listSync().map(
              (entity) => p.basename(entity.path),
            ),
            isEmpty,
          );
        });

        test('stops when a file the editor could swap in cannot be '
            'checked', () async {
          await checkOnRestore(hasCredentials: (_) async => true);
          statuses['trip-take'] = ClipProvenanceStatus.unavailable;
          await deviceA.clips.saveClip(_reversedTake(deviceA, 'trip'));

          await expectLater(
            transfer(),
            throwsA(isA<LibraryBackupUncheckedException>()),
          );

          expect(await deviceB.clips.getClipById('trip'), isNull);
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
          expect(_filesOn(deviceB), isEmpty);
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
            _filesOn(deviceB),
            equals(_relativeTo(deviceB, restored.clips.single.ownedFilePaths)),
          );
        });

        test('drops a forward copy that does not verify and leaves it '
            'out', () async {
          await checkOnRestore();
          statuses['other'] = ClipProvenanceStatus.noCredentials;
          final genuine = _clip(deviceA, 'genuine');
          final other = deviceA.write('other.mp4', const [6, 6, 6]);
          // Tapping reverse would play the other video, signed as an edit of
          // the genuine one.
          await deviceA.clips.saveClip(
            genuine.copyWith(
              reversed: true,
              forwardVideoPath: other.path,
              derivedFrom: [C2paEditSource(path: genuine.video!.file!.path)],
            ),
          );

          final result = await transfer();

          expect(result.restoredClips, equals(1));
          expect(result.unproven, isZero);
          final restored = (await deviceB.clips.getClipById('genuine'))!;
          expect(restored.forwardVideoPath, isNull);
          expect(restored.reversed, isTrue);
          expect(
            _filesOn(deviceB),
            equals(_relativeTo(deviceB, restored.ownedFilePaths)),
          );
        });

        test('keeps the undo files of a draft that verify and drops the '
            'rest', () async {
          await checkOnRestore();
          statuses['raw'] = ClipProvenanceStatus.invalid;
          statuses['keyed'] = ClipProvenanceStatus.noCredentials;
          const key = ClipChromaKey(key: ChromaKey.greenScreen());
          final take = _clip(deviceA, 'take');
          final overlay = _clip(deviceA, 'overlay');
          await deviceA.drafts.saveDraft(
            draft([
              take.copyWith(
                stabilization: ClipStabilization(
                  rawSourcePath: deviceA.write('raw.mp4', const [1]).path,
                  windowStart: Duration.zero,
                  sourceDuration: const Duration(seconds: 3),
                ),
                boomerang: ClipBoomerang(
                  sourcePath: deviceA.write('bounce.mp4', const [2]).path,
                  sourceDuration: const Duration(seconds: 3),
                ),
              ),
            ]).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'layers': [
                      DetachedClipLayerData(
                        clip: overlay,
                        layerId: 'layer-1',
                        chromaKey: key,
                        bakedChromaKey: DetachedClipBakedChromaKey(
                          videoPath: deviceA.write('keyed.mp4', const [3]).path,
                          sourcePath: overlay.video!.file!.path,
                          chromaKey: key,
                        ),
                      ).toMeta(),
                    ],
                  },
                ],
              },
            ),
          );

          final result = await transfer();

          expect(result.restoredDrafts, equals(1));
          final restored = (await deviceB.drafts.getDraftById('draft-1'))!;
          final clip = restored.clips.single;
          expect(clip.stabilization, isNull);
          expect(
            File(clip.boomerang!.sourcePath).readAsBytesSync(),
            equals(const [2]),
          );
          final layer = DetachedClipLayerData.fromMeta(
            Map<String, dynamic>.from(
              ((restored.editorStateHistory['history'] as List).single
                          as Map)['layers']
                      .single
                  as Map,
            ),
            deviceB.documents.path,
          )!;
          expect(layer.clip.id, equals('overlay'));
          expect(layer.bakedChromaKey, isNull);
          expect(
            _filesOn(deviceB),
            equals(
              _relativeTo(deviceB, [
                ...clip.ownedFilePaths,
                ...layer.clip.ownedFilePaths,
              ]),
            ),
          );
        });

        test('leaves out a clip whose second camera does not verify', () async {
          await checkOnRestore();
          statuses['take-second'] = ClipProvenanceStatus.noCredentials;
          await deviceA.clips.saveClip(_dualTake(deviceA, 'take'));

          final result = await transfer();

          expect(result.restoredClips, isZero);
          expect(result.unproven, equals(1));
          expect(await deviceB.clips.getClipById('take'), isNull);
          expect(_filesOn(deviceB), isEmpty);
        });

        test('leaves out a draft whose take has a second camera that does '
            'not verify', () async {
          await checkOnRestore();
          statuses['take-second'] = ClipProvenanceStatus.noCredentials;
          await deviceA.drafts.saveDraft(draft([_dualTake(deviceA, 'take')]));

          final result = await transfer();

          expect(result.restoredDrafts, isZero);
          expect(result.unproven, equals(1));
          expect(await deviceB.drafts.getDraftById('draft-1'), isNull);
        });

        test('leaves out a draft whose later step adds a second camera that '
            'does not verify', () async {
          await checkOnRestore();
          statuses['take-second'] = ClipProvenanceStatus.noCredentials;
          final take = _clip(deviceA, 'take');
          // Both steps play the genuine take; only undo or redo to the
          // second shows the other video over it.
          await deviceA.drafts.saveDraft(
            draft([take]).copyWith(
              editorStateHistory: {
                'history': [
                  for (final clip in [take, _dualTake(deviceA, 'take')])
                    {
                      'meta': {
                        VideoEditorConstants.clipsStateHistoryKey: [
                          clip.toJson(),
                        ],
                      },
                    },
                ],
              },
            ),
          );

          final result = await transfer();

          expect(result.restoredDrafts, isZero);
          expect(result.unproven, equals(1));
          expect(_filesOn(deviceB), isEmpty);
        });

        test('brings back a take whose second camera verifies', () async {
          await checkOnRestore();
          await deviceA.clips.saveClip(_dualTake(deviceA, 'take'));

          final result = await transfer();

          expect(result.restoredClips, equals(1));
          final restored = (await deviceB.clips.getClipById('take'))!;
          expect(restored.secondaryCamera?.clip.id, equals('take-second'));
          expect(
            File(restored.secondaryCamera!.clip.video!.file!.path).existsSync(),
            isTrue,
          );
        });

        test('leaves out a draft whose earlier timeline holds a clip that '
            'does not verify', () async {
          await checkOnRestore();
          statuses['earlier'] = ClipProvenanceStatus.noCredentials;
          await deviceA.drafts.saveDraft(
            draft([_clip(deviceA, 'signed')]).copyWith(
              editorStateHistory: {
                'history': [
                  {
                    'meta': {
                      VideoEditorConstants.clipsStateHistoryKey: [
                        _clip(deviceA, 'earlier').toJson(),
                      ],
                    },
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
        final restoredAudio = draft.localAudioFilePaths.single;
        expect(
          p.split(p.relative(restoredAudio, from: deviceB.documents.path)),
          equals([libraryAudioImportsDirName, p.basename(restoredAudio)]),
        );
        expect(
          File(restoredAudio).readAsBytesSync(),
          equals(const [7, 7, 7]),
        );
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

      group('files', () {
        /// Device B's staged copy of a backup holding the clip [json] and
        /// [files], by archive path, as a backup someone edited would.
        StagedLibraryBackup stagedClip(
          Map<String, dynamic> json,
          Map<String, List<int>> files,
        ) {
          useDevice(deviceB);
          final staging = deviceB.backup.newStagingPath();
          for (final MapEntry(:key, :value) in files.entries) {
            File(p.join(staging, key))
              ..createSync(recursive: true)
              ..writeAsBytesSync(value);
          }
          return StagedLibraryBackup(
            stagingPath: staging,
            records: [
              {
                LibraryBackupRecord.type: LibraryBackupRecord.clipType,
                LibraryBackupRecord.clip:
                    jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
                LibraryBackupRecord.files: files.keys.toList(),
              },
            ],
            files: files.keys.toSet(),
          );
        }

        test('places only the files a restored clip names', () async {
          final json = _clip(deviceA, 'clip').toJson();

          final result = await deviceB.backup.restore(
            stagedClip(json, {
              'clip.mp4': const [1, 2, 3, 4],
              'clip.jpg': const [9, 9],
              'settings.json': const [7],
              '$libraryAudioImportsDirName/x/notes.db': const [8],
            }),
          );

          expect(result.restoredClips, equals(1));
          final restored = (await deviceB.clips.getClipById('clip'))!;
          expect(
            _filesOn(deviceB),
            equals(_relativeTo(deviceB, restored.ownedFilePaths)),
          );
          expect(_filesOn(deviceB), hasLength(2));
        });

        test('names no file of this device that the backup does not '
            'carry', () async {
          final mine = deviceB.write('mine.mp4', const [6]);
          final picture = deviceB.write('mine.jpg', const [6]);
          final json = _clip(deviceA, 'clip')
              .copyWith(
                thumbnailPath: p.join(deviceA.documents.path, 'mine.jpg'),
                derivedFrom: [
                  C2paEditSource(
                    path: p.join(deviceA.documents.path, 'mine.mp4'),
                  ),
                ],
              )
              .toJson();

          await deviceB.backup.restore(
            stagedClip(json, {
              'clip.mp4': const [1, 2, 3, 4],
            }),
          );
          final restored = (await deviceB.clips.getClipById('clip'))!;
          await deviceB.clips.hardDelete('clip');

          expect(restored.thumbnailPath, isNull);
          expect(restored.derivedFrom, isNull);
          expect(mine.readAsBytesSync(), equals(const [6]));
          expect(picture.readAsBytesSync(), equals(const [6]));
        });
      });

      test('brings back a clip from the trash of this device', () async {
        await deviceA.clips.saveClip(_clip(deviceA, 'trashed'));
        useDevice(deviceB);
        await deviceB.clips.saveClip(_clip(deviceB, 'trashed'));
        await deviceB.clips.softDelete('trashed');

        final result = await transfer();

        expect(result.restoredClips, equals(1));
        expect(
          (await deviceB.clips.getClipById('trashed'))!.deletedAt,
          isNull,
        );
        expect(await deviceB.clips.getAllClips(), hasLength(1));
      });

      test('adds the recovery draft of a backup restored twice once', () async {
        await deviceA.drafts.saveDraft(
          DivineVideoDraft.create(
            id: VideoEditorConstants.autoSaveId,
            clips: [_clip(deviceA, 'take')],
            title: 'Unsaved',
            description: '',
            hashtags: const {},
            selectedApproach: 'native',
          ),
        );

        final first = await transfer();
        final second = await transfer();

        expect(first.restoredDrafts, equals(1));
        expect(second.restoredDrafts, isZero);
        final drafts = await deviceB.drafts.getAllDrafts();
        expect(drafts.map((draft) => draft.title), equals(['Unsaved']));
        expect(drafts.single.id, isNot(VideoEditorConstants.autoSaveId));
      });

      test('leaves a file here that has a backed-up name alone', () async {
        await deviceA.clips.saveClip(
          _clip(deviceA, 'clash', bytes: const [1, 1, 1]),
        );
        deviceB.write('clash.mp4', const [2, 2, 2]);

        final result = await transfer();

        expect(result.restoredClips, equals(1));
        final restored = (await deviceB.clips.getClipById('clash'))!;
        expect(
          File(restored.video!.file!.path).readAsBytesSync(),
          equals(const [1, 1, 1]),
        );
        expect(
          File(p.join(deviceB.documents.path, 'clash.mp4')).readAsBytesSync(),
          equals(const [2, 2, 2]),
        );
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
      test('preserves directories sharing only the staging prefix', () async {
        final keep = Directory(
          p.join(
            deviceA.documents.path,
            '${LibraryBackupService.stagingDirectoryPrefix}saved-footage',
          ),
        )..createSync();
        final footage = File(p.join(keep.path, 'take.mp4'))
          ..writeAsBytesSync([1, 2]);

        await deviceA.backup.deleteStaleStaging();

        expect(footage.readAsBytesSync(), equals([1, 2]));
      });

      test(
        'startup clears interrupted staging without a ready signer',
        () async {
          final stale = Directory(deviceA.backup.newStagingPath())
            ..createSync();
          File(p.join(stale.path, 'partial.mp4')).writeAsBytesSync([8]);
          final clip = _clip(deviceA, 'kept');
          await deviceA.clips.saveClip(clip);
          final outside = Directory.systemTemp.createTempSync('backup_keep_');
          addTearDown(() => outside.deleteSync(recursive: true));
          final outsideFile = File(p.join(outside.path, 'keep.mp4'))
            ..writeAsBytesSync([3]);
          final link = Link(deviceA.backup.newStagingPath())
            ..createSync(outside.path);
          final file = File(deviceA.backup.newStagingPath())
            ..writeAsBytesSync([4]);
          final lookalike = Directory('${deviceA.backup.newStagingPath()}-keep')
            ..createSync();

          await LibraryBackupService.deleteInterruptedStaging(
            documentsPath: deviceA.documents.path,
          );

          expect(stale.existsSync(), isFalse);
          expect(link.existsSync(), isTrue);
          expect(outsideFile.readAsBytesSync(), equals([3]));
          expect(file.readAsBytesSync(), equals([4]));
          expect(lookalike.existsSync(), isTrue);
          expect(
            (await deviceA.clips.getClipById('kept'))!.id,
            equals(clip.id),
          );
          expect(
            File(clip.video!.file!.path).readAsBytesSync(),
            equals([1, 2, 3, 4]),
          );
          // Repeated launches and an absent documents directory are harmless.
          await LibraryBackupService.deleteInterruptedStaging(
            documentsPath: deviceA.documents.path,
          );
          await LibraryBackupService.deleteInterruptedStaging(
            documentsPath: p.join(deviceA.documents.path, 'absent'),
          );
        },
      );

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
