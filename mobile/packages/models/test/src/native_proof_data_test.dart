import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  group(NativeProofData, () {
    group('unattestedSources', () {
      test('round-trips through JSON', () {
        const proof = NativeProofData(
          videoHash: 'hash',
          unattestedSources: true,
        );

        final restored = NativeProofData.fromJson(proof.toJson());

        expect(restored.unattestedSources, isTrue);
      });

      test('is absent from the JSON of an ordinary proof', () {
        const proof = NativeProofData(videoHash: 'hash');

        expect(proof.toJson().containsKey('unattestedSources'), isFalse);
        expect(
          NativeProofData.fromJson(proof.toJson()).unattestedSources,
          isFalse,
        );
      });

      test('is set from native metadata when the caller says so', () {
        final proof = NativeProofData.fromMetadata(
          {NativeProofData.metadataHashKey: 'hash'},
          unattestedSources: true,
        );

        expect(proof.unattestedSources, isTrue);
      });

      test('survives replacing the device attestation', () {
        const proof = NativeProofData(
          videoHash: 'hash',
          unattestedSources: true,
        );

        expect(proof.withDeviceAttestation('token').unattestedSources, isTrue);
      });

      test('is cleared on a copy that keeps everything else', () {
        const proof = NativeProofData(
          videoHash: 'hash',
          deviceAttestation: 'token',
          unattestedSources: true,
        );

        final copy = proof.withMissingC2paReason(
          null,
          unattestedSources: false,
        );

        expect(copy.unattestedSources, isFalse);
        expect(
          copy.toJson(),
          equals(proof.toJson()..remove('unattestedSources')),
        );
      });
    });

    group('missingC2paReason', () {
      const proof = NativeProofData(
        videoHash: 'hash',
        missingC2paReason: 'network.timeout',
      );

      test('round-trips through JSON', () {
        expect(
          NativeProofData.fromJson(proof.toJson()).missingC2paReason,
          equals('network.timeout'),
        );
      });

      test('is absent from the JSON of a signed video', () {
        const signed = NativeProofData(
          videoHash: 'hash',
          c2paManifestId: 'urn:c2pa:x',
        );

        expect(signed.toJson().containsKey('missingC2paReason'), isFalse);
      });

      test('is set from native metadata when the caller names one', () {
        final proof = NativeProofData.fromMetadata(
          {NativeProofData.metadataHashKey: 'hash'},
          missingC2paReason: 'tls',
        );

        expect(proof.missingC2paReason, equals('tls'));
      });

      test('survives replacing the device attestation', () {
        expect(
          proof.withDeviceAttestation('token').missingC2paReason,
          equals('network.timeout'),
        );
      });

      test('is replaced together with unattestedSources', () {
        final copy = proof.withMissingC2paReason(
          'sourceUnattested.notARecording',
          unattestedSources: true,
        );

        expect(
          copy.missingC2paReason,
          equals('sourceUnattested.notARecording'),
        );
        expect(copy.unattestedSources, isTrue);
      });
    });
  });
}
