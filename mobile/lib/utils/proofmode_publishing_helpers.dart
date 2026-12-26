// ABOUTME: Helper functions for publishing ProofMode data to Nostr events
// ABOUTME: Extracts verification levels and creates Nostr tags from NativeProofData

import 'dart:convert';

import 'package:models/models.dart' show NativeProofData;

/// Extract proof-verification-level from NativeProofData
///
/// Returns one of:
/// - 'verified_mobile': has device attestation + signature
/// - 'verified_web': has signature (no hardware attestation)
/// - 'basic_proof': has some proof data but no signature, or was edited from
///   footage without a camera proof
/// - 'unverified': no meaningful proof data
String getVerificationLevel(NativeProofData proofData) {
  if (proofData.c2paManifestId != null) {
    return 'verified_mobile'; // if it has c2pa, that means mobile device verified
  } else {
    return proofData.verificationLevel;
  }
}

/// Manifest fields of the PGP proof, which stays on the device.
///
/// Nobody else can check the signature, because its public key is not
/// available to them. The app still uses it to work out the
/// [getVerificationLevel] it publishes.
const _pgpManifestFields = {'pgpSignature', 'publicKey'};

/// Create proof-manifest tag value (compact JSON)
///
/// Serializes the NativeProofData to JSON for inclusion in Nostr events,
/// without its PGP proof.
String createProofManifestTag(NativeProofData proofData) {
  return jsonEncode(
    proofData.toJson()
      ..removeWhere((field, _) => _pgpManifestFields.contains(field)),
  );
}

/// Copy of [tags] without the PGP proof that earlier app versions published.
///
/// Every other tag, and a `proofmode` manifest that holds none, is kept
/// exactly as it is.
List<List<String>> withoutPgpProof(List<List<String>> tags) => [
  for (final tag in tags) ?_withoutPgpProof(tag),
];

/// Whether [withoutPgpProof] would change [tags].
bool hasPgpProof(List<List<String>> tags) =>
    tags.any((tag) => !identical(_withoutPgpProof(tag), tag));

/// [tag] itself when it holds no PGP proof, null when it holds nothing else.
List<String>? _withoutPgpProof(List<String> tag) {
  if (tag.length < 2) return tag;
  switch (tag[0]) {
    case 'pgp_fingerprint':
      return null;
    case 'proofmode':
      final Object? manifest;
      try {
        manifest = jsonDecode(tag[1]);
      } on FormatException {
        return tag;
      }
      if (manifest is! Map<String, dynamic> ||
          !manifest.keys.any(_pgpManifestFields.contains)) {
        return tag;
      }
      manifest.removeWhere((field, _) => _pgpManifestFields.contains(field));
      return [tag[0], jsonEncode(manifest), ...tag.skip(2)];
    default:
      return tag;
  }
}

/// Create proof-device-attestation tag value
///
/// Returns the device attestation token if available, null otherwise
String? createDeviceAttestationTag(NativeProofData proofData) {
  return proofData.deviceAttestation;
}
