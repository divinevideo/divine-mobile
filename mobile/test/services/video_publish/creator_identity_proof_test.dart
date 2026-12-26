import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/video_publish/creator_identity_proof.dart';

import '../../helpers/test_pubkeys.dart';

typedef _ProofCall = ({
  String path,
  NostrCreatorBindingAssertion? binding,
  List<C2paEditSource>? derivedFrom,
});

const _existingProof = '{"videoHash":"render"}';

void main() {
  group(CreatorIdentityProof, () {
    final binding = NostrCreatorBindingAssertion(
      assertionLabel: NostrCreatorBindingService.assertionLabel,
      payloadJson: '{"version":1}',
      signature: 'signature',
      pubkey: testPubkeyFromSeed(1),
    );
    final provenWithIdentity = NativeProofData(
      videoHash: 'part',
      c2paManifestId: 'urn:c2pa:part',
      creatorBindingAssertionLabel: binding.assertionLabel,
      creatorBindingPayloadJson: binding.payloadJson,
    );

    group('isMissingFrom', () {
      test('is true for a missing or unreadable proof', () {
        expect(CreatorIdentityProof.isMissingFrom(null), isTrue);
        expect(CreatorIdentityProof.isMissingFrom(''), isTrue);
        expect(CreatorIdentityProof.isMissingFrom('not json'), isTrue);
        expect(CreatorIdentityProof.isMissingFrom('[]'), isTrue);
      });

      test('is true for a proof that does not name the creator', () {
        expect(
          CreatorIdentityProof.isMissingFrom(
            jsonEncode(const NativeProofData(videoHash: 'abc123').toJson()),
          ),
          isTrue,
        );
      });

      test('is false for a proof that names the creator', () {
        expect(
          CreatorIdentityProof.isMissingFrom(
            jsonEncode(provenWithIdentity.toJson()),
          ),
          isFalse,
        );
      });
    });

    group('attach', () {
      late List<_ProofCall> proofCalls;
      late Future<NativeProofData?> Function() proofResult;

      setUp(() {
        proofCalls = [];
        proofResult = () async => provenWithIdentity;
        NativeProofModeService.proofFileOverride =
            (
              videoFile, {
              required enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) {
              proofCalls.add((
                path: videoFile.path,
                binding: creatorBindingAssertion,
                derivedFrom: derivedFrom,
              ));
              return proofResult();
            };
      });

      tearDown(() => NativeProofModeService.proofFileOverride = null);

      CreatorIdentityProof identityProof({
        NostrCreatorBindingAssertion? Function(String filePath)? createBinding,
      }) => CreatorIdentityProof(
        createBinding: (filePath) async =>
            createBinding == null ? binding : createBinding(filePath),
      );

      test(
        'proves the video with its own binding as an edit of nothing',
        () async {
          final boundPaths = <String>[];

          final proof =
              await identityProof(
                createBinding: (filePath) {
                  boundPaths.add(filePath);
                  return binding;
                },
              ).attach(
                filePath: '/tmp/part.mp4',
                proofManifestJson: _existingProof,
              );

          expect(boundPaths, ['/tmp/part.mp4']);
          final call = proofCalls.single;
          expect(call.path, '/tmp/part.mp4');
          expect(call.binding, same(binding));
          // Never signed as a fresh capture: a posted video is an edit (#9893).
          expect(call.derivedFrom, isEmpty);
          expect(proof, jsonEncode(provenWithIdentity));
        },
      );

      test('keeps why its earlier proof left the video unsigned', () async {
        // Proving with the identity never signs, so it takes the video for
        // footage without a camera proof.
        proofResult = () async => NativeProofData(
          videoHash: 'part',
          creatorBindingAssertionLabel: binding.assertionLabel,
          unattestedSources: true,
          missingC2paReason: 'sourceUnattested.noSourceVideo',
        );
        const cutWhileOffline = NativeProofData(
          videoHash: 'part',
          missingC2paReason: 'network.timeout',
        );

        final json = await identityProof().attach(
          filePath: '/tmp/part.mp4',
          proofManifestJson: jsonEncode(cutWhileOffline),
        );

        final proof = NativeProofData.fromJson(
          jsonDecode(json!) as Map<String, dynamic>,
        );
        expect(proof.creatorBindingAssertionLabel, binding.assertionLabel);
        expect(proof.missingC2paReason, 'network.timeout');
        expect(proof.unattestedSources, isFalse);
      });

      test('keeps the proof when there is no binding to give', () async {
        final proof = await identityProof(
          createBinding: (_) => null,
        ).attach(filePath: '/tmp/part.mp4', proofManifestJson: _existingProof);

        expect(proof, _existingProof);
        expect(proofCalls, isEmpty);
      });

      test('keeps the proof when proving returns nothing', () async {
        proofResult = () async => null;

        final proof = await identityProof().attach(
          filePath: '/tmp/part.mp4',
          proofManifestJson: _existingProof,
        );

        expect(proofCalls, hasLength(1));
        expect(proof, _existingProof);
      });

      test('keeps the proof when proving fails', () async {
        proofResult = () async => throw StateError('proofmode failed');

        final proof = await identityProof().attach(
          filePath: '/tmp/part.mp4',
          proofManifestJson: _existingProof,
        );

        expect(proofCalls, hasLength(1));
        expect(proof, _existingProof);
      });
    });
  });
}
