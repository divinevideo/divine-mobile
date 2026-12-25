import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/services/cawg_verifier_client.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/video_publish/creator_identity_proof.dart';

import '../../helpers/test_pubkeys.dart';

typedef _ProofCall = ({
  String path,
  NostrCreatorBindingAssertion? binding,
  Map<String, dynamic>? cawgIdentityAssertion,
  Map<String, dynamic>? verifiedIdentityBundle,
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
                cawgIdentityAssertion: cawgIdentityAssertion,
                verifiedIdentityBundle: verifiedIdentityBundle,
                derivedFrom: derivedFrom,
              ));
              return proofResult();
            };
      });

      tearDown(() => NativeProofModeService.proofFileOverride = null);

      test(
        'a switch during binding cannot substitute a different verifier claim',
        () async {
          var claim = 'first@example.com';
          final requests = <VerifierClaimRequest>[];
          await CreatorIdentityProof(
            createBinding: (_) async {
              final signed = (binding: binding, nip05: claim);
              claim = 'next@example.com';
              return signed;
            },
            verifyClaims: (request) async {
              requests.add(request);
              return null;
            },
          ).attach(
            filePath: '/tmp/part.mp4',
            proofManifestJson: _existingProof,
          );

          expect(requests.single.pubkey, binding.pubkey);
          expect(requests.single.nip05, 'first@example.com');
        },
      );

      CreatorIdentityProof identityProof({
        NostrCreatorBindingAssertion? Function(String filePath)? createBinding,
        String? nip05,
        Future<VerifierClaimBundle?> Function(VerifierClaimRequest request)?
        verifyClaims,
      }) => CreatorIdentityProof(
        createBinding: (filePath) async {
          final signed = createBinding == null
              ? binding
              : createBinding(filePath);
          return signed == null ? null : (binding: signed, nip05: nip05);
        },
        verifyClaims:
            verifyClaims ??
            (_) async => fail('asked the verifier without a NIP-05'),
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
          expect(call.cawgIdentityAssertion, isNull);
          expect(call.verifiedIdentityBundle, isNull);
          expect(proof, jsonEncode(provenWithIdentity));
        },
      );

      test(
        'adds the identity the verifier confirms for a claimed NIP-05',
        () async {
          final requests = <VerifierClaimRequest>[];
          const bundle = VerifierClaimBundle(
            issuer: 'https://verifyer.divine.video',
            status: 'verified',
            identityAssertionLabel: 'cawg.identity',
            identityAssertionPayload: {
              'sig_type': 'cawg.identity_claims_aggregation',
            },
          );

          await identityProof(
            nip05: 'alice@divine.video',
            verifyClaims: (request) async {
              requests.add(request);
              return bundle;
            },
          ).attach(
            filePath: '/tmp/part.mp4',
            proofManifestJson: _existingProof,
          );

          final request = requests.single;
          expect(request.pubkey, binding.pubkey);
          expect(request.nip05, 'alice@divine.video');
          expect(request.creatorBindingAssertionLabel, binding.assertionLabel);
          expect(request.creatorBindingPayloadJson, binding.payloadJson);
          final call = proofCalls.single;
          expect(call.binding, same(binding));
          expect(call.cawgIdentityAssertion, bundle.identityAssertionPayload);
          expect(call.verifiedIdentityBundle, bundle.toJson());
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

      test('keeps the binding when the verifier confirms nothing', () async {
        final proof = await identityProof(
          nip05: 'alice@divine.video',
          verifyClaims: (_) async => null,
        ).attach(filePath: '/tmp/part.mp4', proofManifestJson: _existingProof);

        final call = proofCalls.single;
        expect(call.binding, same(binding));
        expect(call.cawgIdentityAssertion, isNull);
        expect(call.verifiedIdentityBundle, isNull);
        expect(proof, jsonEncode(provenWithIdentity));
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
