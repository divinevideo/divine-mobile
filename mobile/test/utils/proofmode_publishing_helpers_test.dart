// ABOUTME: Unit tests for ProofMode publishing helper functions
// ABOUTME: Tests verification level detection and Nostr tag creation from NativeProofData

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/utils/proofmode_publishing_helpers.dart';

void main() {
  group('ProofMode Publishing Helpers', () {
    late NativeProofData verifiedMobileData;
    late NativeProofData verifiedWebData;
    late NativeProofData basicProofData;
    late NativeProofData unverifiedData;

    setUp(() {
      // verified_mobile: has device attestation + signature
      verifiedMobileData = const NativeProofData(
        videoHash: 'video_hash_123',
        sensorDataCsv: 'location,network,device\n1,2,3',
        pgpSignature: 'pgp_signature_abc',
        publicKey: 'ABCD1234567890ABCD1234567890ABCD1234567890',
        deviceAttestation: 'attestation_token',
        timestamp: '2025-01-01T10:00:00Z',
      );

      // verified_web: has signature (no hardware attestation)
      verifiedWebData = const NativeProofData(
        videoHash: 'video_hash_456',
        sensorDataCsv: 'location,network,device\n1,2,3',
        pgpSignature: 'pgp_signature_def',
        publicKey: 'EFGH5678901234EFGH5678901234EFGH5678901234',
        timestamp: '2025-01-01T10:00:00Z',
      );

      // basic_proof: has some proof data but no signature
      basicProofData = const NativeProofData(
        videoHash: 'video_hash_789',
        sensorDataCsv: 'location,network,device\n1,2,3',
        timestamp: '2025-01-01T10:00:00Z',
      );

      // unverified: minimal data (no sensor data or signature)
      unverifiedData = const NativeProofData(videoHash: 'video_hash_000');
    });

    group('getVerificationLevel', () {
      test('returns verified_mobile for attestation + signature', () {
        final level = getVerificationLevel(verifiedMobileData);
        expect(level, equals('verified_mobile'));
      });

      test('returns verified_web for signature without attestation', () {
        final level = getVerificationLevel(verifiedWebData);
        expect(level, equals('verified_web'));
      });

      test('returns basic_proof for sensor data without signature', () {
        final level = getVerificationLevel(basicProofData);
        expect(level, equals('basic_proof'));
      });

      test('returns unverified for minimal data', () {
        final level = getVerificationLevel(unverifiedData);
        expect(level, equals('unverified'));
      });
    });

    group('createProofManifestTag', () {
      test('returns compact JSON string', () {
        final tag = createProofManifestTag(verifiedMobileData);

        expect(tag, isA<String>());
        expect(tag.isNotEmpty, isTrue);

        // Verify it's valid JSON
        final decoded = jsonDecode(tag);
        expect(decoded, isA<Map<String, dynamic>>());
        expect(decoded['videoHash'], equals('video_hash_123'));
      });

      test('includes every manifest field but the PGP proof', () {
        final tag = createProofManifestTag(verifiedMobileData);
        final decoded = jsonDecode(tag) as Map<String, dynamic>;

        expect(decoded.containsKey('videoHash'), isTrue);
        expect(decoded.containsKey('sensorDataCsv'), isTrue);
        expect(decoded.containsKey('deviceAttestation'), isTrue);
        expect(decoded.containsKey('timestamp'), isTrue);
        expect(decoded.containsKey('pgpSignature'), isFalse);
        expect(decoded.containsKey('publicKey'), isFalse);
      });

      test('omits null fields in JSON output', () {
        final tag = createProofManifestTag(unverifiedData);
        final decoded = jsonDecode(tag) as Map<String, dynamic>;

        expect(decoded.containsKey('videoHash'), isTrue);
        expect(decoded.containsKey('sensorDataCsv'), isFalse);
        expect(decoded.containsKey('deviceAttestation'), isFalse);
        expect(decoded.containsKey('timestamp'), isFalse);
      });
    });

    group('createDeviceAttestationTag', () {
      test('returns attestation token when present', () {
        final tag = createDeviceAttestationTag(verifiedMobileData);

        expect(tag, isNotNull);
        expect(tag, equals('attestation_token'));
      });

      test('returns null when attestation is absent', () {
        final tag = createDeviceAttestationTag(verifiedWebData);

        expect(tag, isNull);
      });

      test('returns null for basic proof data', () {
        final tag = createDeviceAttestationTag(basicProofData);

        expect(tag, isNull);
      });
    });

    group('withoutPgpProof', () {
      const signedManifest =
          '{"videoHash":"abc123","pgpSignature":"signature",'
          '"publicKey":"public key","deviceAttestation":"attestation"}';

      test('drops the signature, the public key and the fingerprint', () {
        final tags = [
          ['d', 'video'],
          ['proofmode', signedManifest],
          ['pgp_fingerprint', 'fingerprint'],
          ['verification', 'verified_mobile'],
        ];

        expect(hasPgpProof(tags), isTrue);
        final result = withoutPgpProof(tags);

        expect(result, [
          ['d', 'video'],
          [
            'proofmode',
            '{"videoHash":"abc123","deviceAttestation":"attestation"}',
          ],
          ['verification', 'verified_mobile'],
        ]);
        expect(hasPgpProof(result), isFalse);
      });

      test('drops the older signature that was an object', () {
        const oldManifest =
            '{"videoHash":"abc123",'
            '"pgpSignature":{"publicKeyFingerprint":"fingerprint"}}';

        final result = withoutPgpProof([
          ['proofmode', oldManifest],
        ]);

        expect(result, [
          ['proofmode', '{"videoHash":"abc123"}'],
        ]);
      });

      for (final MapEntry(key: name, value: tag) in {
        'a manifest without a PGP proof': [
          'proofmode',
          // Spacing that encoding it again would lose: the event id covers it.
          '{ "videoHash": "abc123" }',
        ],
        'a value that is not JSON': ['proofmode', 'opaque'],
        'a JSON value that is not an object': ['proofmode', '["a"]'],
        'a tag without a value': ['proofmode'],
        'an empty tag': <String>[],
        'another tag with the same text': ['title', signedManifest],
      }.entries) {
        test('keeps $name as it is', () {
          expect(hasPgpProof([tag]), isFalse);
          expect(withoutPgpProof([tag]).single, same(tag));
        });
      }
    });

    group('integration tests', () {
      test('verified_mobile data produces all 3 tags', () {
        final verificationLevel = getVerificationLevel(verifiedMobileData);
        final manifestTag = createProofManifestTag(verifiedMobileData);
        final attestationTag = createDeviceAttestationTag(verifiedMobileData);

        expect(verificationLevel, equals('verified_mobile'));
        expect(manifestTag, isNotEmpty);
        expect(attestationTag, isNotNull);
      });

      test('verified_web data produces 2 tags (no attestation)', () {
        final verificationLevel = getVerificationLevel(verifiedWebData);
        final manifestTag = createProofManifestTag(verifiedWebData);
        final attestationTag = createDeviceAttestationTag(verifiedWebData);

        expect(verificationLevel, equals('verified_web'));
        expect(manifestTag, isNotEmpty);
        expect(attestationTag, isNull);
      });

      test(
        'basic_proof data produces 2 tags (no attestation)',
        () {
          final verificationLevel = getVerificationLevel(basicProofData);
          final manifestTag = createProofManifestTag(basicProofData);
          final attestationTag = createDeviceAttestationTag(basicProofData);

          expect(verificationLevel, equals('basic_proof'));
          expect(manifestTag, isNotEmpty);
          expect(attestationTag, isNull);
        },
      );

      test('unverified data only produces verification level tag', () {
        final verificationLevel = getVerificationLevel(unverifiedData);
        final manifestTag = createProofManifestTag(unverifiedData);
        final attestationTag = createDeviceAttestationTag(unverifiedData);

        expect(verificationLevel, equals('unverified'));
        expect(manifestTag, isNotEmpty); // Still produces JSON, just minimal
        expect(attestationTag, isNull);
      });
    });
  });
}
