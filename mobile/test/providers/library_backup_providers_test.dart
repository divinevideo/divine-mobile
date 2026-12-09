// ABOUTME: Tests that a library backup signs each file for the account whose
// ABOUTME: library it is, even when another account signs in meanwhile.

import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart' show ManifestStoreInfo;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/providers/library_backup_providers.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';

import '../helpers/test_pubkeys.dart';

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

class _PhotoSigner extends C2paSigningService {
  final signed = <(String, String?)>[];
  void Function()? afterSigning;

  @override
  Future<ManifestStoreInfo?> readManifest(String filePath) async => null;

  @override
  Future<C2paSigningResult> signPhotoInPlace({
    required String photoPath,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
  }) async {
    signed.add((photoPath, creatorBindingAssertion?.pubkey));
    afterSigning?.call();
    return C2paSigningResult(signedFilePath: photoPath, success: true);
  }
}

void main() {
  group('libraryBackupSigners', () {
    const proofModeChannel = MethodChannel('org.openvine/proofmode');
    final owner = testPubkeyFromSeed(1);
    final other = testPubkeyFromSeed(2);
    late Directory directory;
    late _PhotoSigner c2pa;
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
      c2pa = _PhotoSigner();
      live = owner;
      NativeProofModeService.c2paSigningServiceFactoryOverride = () => c2pa;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(proofModeChannel, (call) async {
            final args = call.arguments as Map<Object?, Object?>?;
            switch (call.method) {
              case 'isAvailable':
                return true;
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
