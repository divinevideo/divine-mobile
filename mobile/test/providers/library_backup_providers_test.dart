// ABOUTME: Tests that a library backup signs each file for the account whose
// ABOUTME: library it is, even when another account signs in meanwhile.

import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart' show ManifestStoreInfo;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AspectRatio;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show NostrSigner;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_provenance_providers.dart';
import 'package:openvine/providers/library_backup_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockClient extends Mock implements NostrClient {}

class _MockSigner extends Mock implements NostrSigner {}

class _MockClips extends Mock implements ClipLibraryService {}

class _MockDrafts extends Mock implements DraftStorageService {}

class _MockVerifier extends Mock implements ClipProvenanceVerifier {}

class _ReadySession extends NostrSession {
  _ReadySession(this.ready);
  final NostrSessionReadiness ready;

  @override
  NostrSessionReadiness build() => ready;
}

NostrCreatorBindingAssertion _bindingOf(String pubkey) =>
    NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{"pubkey":"$pubkey"}',
      signature: 'signature',
      pubkey: pubkey,
    );

/// Binds whichever account [live] names when a file is signed.
class _LiveBinding extends C2paCreatorBindingFactory {
  _LiveBinding(this._live)
    : super(
        bindingService: () => throw UnsupportedError('reads no service'),
        nip05: () => null,
      );

  final String Function() _live;

  @override
  Future<NostrCreatorBindingAssertion?> create(String filePath) async =>
      _bindingOf(_live());
}

class _BackupSigner extends C2paSigningService {
  final signed = <(String, String?)>[];
  void Function()? afterSigning;

  @override
  Future<ManifestStoreInfo?> readManifest(String filePath) async => null;

  @override
  Future<C2paSigningResult> signPhotoInPlace({
    required String photoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
  }) async {
    return _record(photoPath, creatorBindingAssertion);
  }

  @override
  Future<C2paSigningResult> signVideoInPlace({
    required String videoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    Map<String, dynamic>? cawgIdentityAssertion,
    bool enableAdvancedCawgEmbedding = false,
  }) async => _record(videoPath, creatorBindingAssertion);

  @override
  Future<C2paSigningResult> signEditInPlace({
    required String outputPath,
    required List<C2paEditSource> sources,
    List<String> actions = const [C2paEditActions.edited],
    NostrCreatorBindingAssertion? creatorBindingAssertion,
  }) async => _record(outputPath, creatorBindingAssertion);

  C2paSigningResult _record(
    String path,
    NostrCreatorBindingAssertion? binding,
  ) {
    signed.add((path, binding?.pubkey));
    afterSigning?.call();
    return C2paSigningResult(
      signedFilePath: path,
      success: true,
      manifest: const ManifestStoreInfo(activeManifest: 'synthetic'),
    );
  }
}

void main() {
  group('libraryBackupSigners', () {
    const proofModeChannel = MethodChannel('org.openvine/proofmode');
    final owner = testPubkeyFromSeed(1);
    final other = testPubkeyFromSeed(2);
    late Directory directory;
    late _BackupSigner c2pa;
    late String live;

    /// A photo the camera took, with the proof that lets it be signed.
    Future<String> cameraPhoto(String name) async {
      final photo = File('${directory.path}/$name.jpg');
      await photo.writeAsBytes(name.codeUnits);
      final hash = await NativeProofModeService.generateSha256FileHash(
        photo.path,
      );
      final proof = Directory('${directory.path}/$hash')..createSync();
      File('${proof.path}/$hash.asc').writeAsStringSync('signature');
      return photo.path;
    }

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('backup_signers_');
      c2pa = _BackupSigner();
      live = owner;
      NativeProofModeService.c2paSigningServiceFactoryOverride = () => c2pa;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            final args = call.arguments as Map<Object?, Object?>?;
            switch (call.method) {
              case 'isAvailable':
                return true;
              case 'generateProof':
                return 'synthetic';
              case 'getProofDir':
                final dir = Directory(
                  '${directory.path}/${args!['proofHash']}',
                );
                return dir.existsSync() ? dir.path : null;
              default:
                fail('Unexpected proof mode method call: ${call.method}');
            }
          });
    });

    tearDown(() async {
      NativeProofModeService.c2paSigningServiceFactoryOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, null);
      await directory.delete(recursive: true);
    });

    group('libraryBackupServiceProvider wiring', () {
      for (final mode in ['photos', 'clips', 'edit steps']) {
        for (final switched in [false, true]) {
          test('$mode ${switched ? 'refuse the incoming account' : 'use the owner'}', () async {
            final previousPaths = PathProviderPlatform.instance;
            final previousBinding =
                NativeProofModeService.creatorBindingFactory;
            addTearDown(() {
              PathProviderPlatform.instance = previousPaths;
              NativeProofModeService.creatorBindingFactory = previousBinding;
            });
            addTearDown(() => debugDefaultTargetPlatformOverride = null);
            debugDefaultTargetPlatformOverride = TargetPlatform.android;
            PathProviderPlatform.instance = MockPathProviderPlatform()
              ..setApplicationDocumentsPath(directory.path);
            // The old unbound callbacks would read this incoming account.
            NativeProofModeService.creatorBindingFactory = (_) async =>
                _bindingOf(other);
            final client = _MockClient();
            final clips = _MockClips();
            final drafts = _MockDrafts();
            final verifier = _MockVerifier();
            when(() => client.hasKeys).thenReturn(true);
            when(() => client.publicKey).thenReturn(owner);
            when(() => client.signer).thenReturn(_MockSigner());
            when(() => drafts.getDraftsByPublishStatuses(any()))
                .thenAnswer((_) async => []);
            when(clips.getCategories).thenAnswer((_) async => []);
            when(() => verifier.verify(any())).thenAnswer(
              (_) async =>
                  const ClipProvenanceResult(ClipProvenanceStatus.verified),
            );
            final video = File('${directory.path}/take.mp4')
              ..writeAsBytesSync([1, 2]);
            final source = File('${directory.path}/source.mp4')
              ..writeAsBytesSync([3]);
            final photo = await cameraPhoto('backdrop');
            final take = DivineVideoClip(
              id: 'take',
              video: EditorVideo.file(video.path),
              duration: const Duration(seconds: 1),
              recordedAt: DateTime.utc(2026),
              targetAspectRatio: AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              recordingSha256: mode == 'clips'
                  ? await NativeProofModeService.generateSha256FileHash(
                      video.path,
                    )
                  : null,
              derivedFrom: mode == 'edit steps'
                  ? [C2paEditSource(path: source.path)]
                  : null,
              chromaKey: mode == 'photos'
                  ? const ClipChromaKey(key: ChromaKey.greenScreen())
                        .withImageBackground(photo)
                  : null,
            );
            when(clips.getAllClips).thenAnswer((_) async => [take]);
            final container = ProviderContainer(
              overrides: [
                nostrSessionProvider.overrideWith(
                  () => _ReadySession(
                    NostrSessionReadiness.nostrReady(
                      pubkey: owner,
                      client: client,
                    ),
                  ),
                ),
                clipLibraryServiceProvider.overrideWith((ref) => clips),
                draftStorageServiceProvider.overrideWith((ref) => drafts),
                clipProvenanceVerifierProvider.overrideWithValue(verifier),
                c2paCreatorBindingFactoryProvider.overrideWithValue(
                  _LiveBinding(() => live),
                ),
              ],
            );
            addTearDown(container.dispose);
            final subscription = container.listen(
              libraryBackupServiceProvider,
              (_, _) {},
            );
            addTearDown(subscription.close);
            final backup = (await container.read(
              libraryBackupServiceProvider.future,
            ))!;
            expect(backup.ownerPubkey, equals(owner));
            if (switched) live = other;

            await backup.collect();

            // A synthetic --dart-define=PROOFMODE_SIGNING_SERVER_TOKEN enables
            // the store-build branch without any network signer or credential.
            // Ordinary source builds exercise the existing unsigned-build gate.
            if (C2paSigningService.hasSigningToken &&
                C2paSigningService.isSigningConfigured &&
                !switched) {
              expect(
                c2pa.signed,
                equals([(mode == 'photos' ? photo : video.path, owner)]),
              );
            } else {
              expect(c2pa.signed, isEmpty);
            }
          });
        }
      }
    });

    test('binds the owner photos to the owner', () async {
      final first = await cameraPhoto('first');
      final second = await cameraPhoto('second');
      final sign = libraryBackupSigners(
        binding: _LiveBinding(() => live),
        ownerPubkey: owner,
      );

      final pending = await sign.photos([first, second]);

      expect(c2pa.signed, equals([(first, owner), (second, owner)]));
      expect(pending, isEmpty);
    });

    test('leaves the owner photos unsigned once another account signs '
        'in', () async {
      final first = await cameraPhoto('first');
      final second = await cameraPhoto('second');
      c2pa.afterSigning = () => live = other;
      final sign = libraryBackupSigners(
        binding: _LiveBinding(() => live),
        ownerPubkey: owner,
      );

      final pending = await sign.photos([first, second]);

      expect(c2pa.signed, equals([(first, owner)]));
      expect(pending, equals({second}));
    });

    test('signs clips and edit steps for the owner only', () async {
      final photo = await cameraPhoto('probe');
      live = other;
      // Each stands in for its signing and signs a photo the same way, so
      // the binding it runs under shows.
      Future<Set<String>> probe(Object? _) =>
          NativeProofModeService.signOwnPhotos([photo]);
      final sign = libraryBackupSigners(
        binding: _LiveBinding(() => live),
        ownerPubkey: owner,
        signClips: probe,
        signEditSteps: probe,
      );

      expect(await sign.clips(const []), equals({photo}));
      expect(await sign.editSteps(const []), equals({photo}));
      expect(c2pa.signed, isEmpty);
    });
  });
}
