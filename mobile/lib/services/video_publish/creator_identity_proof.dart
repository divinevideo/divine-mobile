// ABOUTME: Adds the poster's identity to the proof of a video about to be
// ABOUTME: posted: the creator binding, and the identity a verifier confirms.

import 'dart:convert';
import 'dart:io';

import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/services/cawg_verifier_client.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';

/// Returns [proofManifestJson], the proof of the video at [filePath], with
/// the identity of the account posting it.
typedef AttachCreatorIdentity = Future<String?> Function({
  required String filePath,
  required String? proofManifestJson,
});

/// Adds who posts a video to its proof.
///
/// The proof names its creator with a binding signed over the file posted,
/// plus the identity the verifier confirms when the account claims a NIP-05.
/// The binding covers one file, so every video posted needs its own, each
/// episode of a series included (#12201).
class CreatorIdentityProof {
  /// Creates the step. [createBinding], [nip05] and [verifyClaims] are called
  /// per video, so each one names the account signed in when it is posted.
  CreatorIdentityProof({
    required Future<NostrCreatorBindingAssertion?> Function(String filePath)
    createBinding,
    required String? Function() nip05,
    required Future<VerifierClaimBundle?> Function(VerifierClaimRequest request)
    verifyClaims,
  }) : _createBinding = createBinding,
       _nip05 = nip05,
       _verifyClaims = verifyClaims;

  final Future<NostrCreatorBindingAssertion?> Function(String filePath)
  _createBinding;
  final String? Function() _nip05;
  final Future<VerifierClaimBundle?> Function(VerifierClaimRequest request)
  _verifyClaims;

  /// Whether [proofManifestJson] does not name the creator yet.
  static bool isMissingFrom(String? proofManifestJson) =>
      !(_decodeProof(proofManifestJson)?.hasCreatorIdentityMetadata ?? false);

  /// Returns [proofManifestJson] with the identity of the account posting
  /// the video at [filePath].
  ///
  /// Without a binding to give, such as signed out or with a signer that
  /// cannot sign one, or when proving fails, [proofManifestJson] comes back
  /// unchanged: the video is posted without the identity rather than not at
  /// all. The verifier is optional too.
  Future<String?> attach({
    required String filePath,
    required String? proofManifestJson,
  }) async {
    // Log exports redact full paths. The name alone still tells the videos
    // apart: an episode's starts with the id of its draft.
    final fileName = p.basename(filePath);
    try {
      // Keep the verifier claim with the same account as the file signer.
      final nip05 = _nip05();
      final binding = await _createBinding(filePath);
      if (binding == null) {
        Log.info(
          'Posting $fileName without the creator identity: '
          'the account gave no binding',
          name: 'CreatorIdentityProof',
          category: LogCategory.video,
        );
        return proofManifestJson;
      }

      final verified = nip05 == null
          ? null
          : await _verifiedIdentity(
              VerifierClaimRequest(
                pubkey: binding.pubkey,
                nip05: nip05,
                creatorBindingAssertionLabel: binding.assertionLabel,
                creatorBindingPayloadJson: binding.payloadJson,
              ),
            );

      final proofData = await NativeProofModeService.proofFile(
        File(filePath),
        creatorBindingAssertion: binding,
        cawgIdentityAssertion: verified?.identityAssertionPayload,
        verifiedIdentityBundle: verified?.toJson(),
        // A posted video is an edit. Its render signed it against its clips;
        // when that did not happen, signing it here as a fresh capture would
        // vouch for footage nobody recorded (#9893), so it stays unsigned and
        // only gains the identity metadata.
        derivedFrom: const [],
      );
      if (proofData == null) {
        Log.warning(
          'Posting $fileName without the creator identity: '
          'proving it returned nothing',
          name: 'CreatorIdentityProof',
          category: LogCategory.video,
        );
        return proofManifestJson;
      }
      final proof = jsonEncode(
        _withC2paOutcomeOf(proofData, proofManifestJson),
      );
      Log.info(
        '🔐 Added the creator identity to the proof of $fileName',
        name: 'CreatorIdentityProof',
        category: LogCategory.video,
      );
      return proof;
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Posting $fileName without the creator identity: adding it failed',
        name: 'CreatorIdentityProof',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return proofManifestJson;
    }
  }

  Future<VerifierClaimBundle?> _verifiedIdentity(
    VerifierClaimRequest request,
  ) async {
    final bundle = await _verifyClaims(request);
    if (bundle == null) {
      Log.info(
        'Identity verifier unavailable, continuing without CAWG overlay',
        name: 'CreatorIdentityProof',
        category: LogCategory.video,
      );
    }
    return bundle;
  }

  /// [refreshed] saying why the video has no C2PA manifest as its earlier
  /// proof, [provenProofJson], did.
  ///
  /// Adding the identity never signs the video, so on its own it calls every
  /// unsigned video footage without a camera proof, one that was only offline
  /// while rendering included.
  static NativeProofData _withC2paOutcomeOf(
    NativeProofData refreshed,
    String? provenProofJson,
  ) {
    if (refreshed.c2paManifestId != null) return refreshed;
    final proven = _decodeProof(provenProofJson);
    return refreshed.withMissingC2paReason(
      proven?.missingC2paReason ?? NativeProofData.missingC2paReasonNotRecorded,
      unattestedSources: proven?.unattestedSources ?? false,
    );
  }

  static NativeProofData? _decodeProof(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic>
          ? NativeProofData.fromJson(decoded)
          : null;
    } on Object {
      // A proof that does not parse names nobody and says nothing about why
      // the video is unsigned.
      return null;
    }
  }
}
