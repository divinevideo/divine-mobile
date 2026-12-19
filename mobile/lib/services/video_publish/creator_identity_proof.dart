// ABOUTME: Adds the poster's identity to the proof of a video about to be
// ABOUTME: posted: the creator binding, and the identity a verifier confirms.

import 'dart:convert';
import 'dart:io';

import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/services/cawg_verifier_client.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// Returns [proofManifestJson], the proof of the video at [filePath], with
/// the identity of the account posting it.
typedef AttachCreatorIdentity = Future<String?> Function({
  required String filePath,
  String? proofManifestJson,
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
  static bool isMissingFrom(String? proofManifestJson) {
    if (proofManifestJson == null || proofManifestJson.isEmpty) return true;
    try {
      final decoded = jsonDecode(proofManifestJson);
      if (decoded is! Map<String, dynamic>) return true;
      return !NativeProofData.fromJson(decoded).hasCreatorIdentityMetadata;
    } on Object {
      // A proof that does not parse names nobody.
      return true;
    }
  }

  /// Returns [proofManifestJson] with the identity of the account posting
  /// the video at [filePath].
  ///
  /// Without a binding to give, such as signed out or with a signer that
  /// cannot sign one, or when proving fails, [proofManifestJson] comes back
  /// unchanged: the video is posted without the identity rather than not at
  /// all. The verifier is optional too.
  Future<String?> attach({
    required String filePath,
    String? proofManifestJson,
  }) async {
    Log.info(
      '🔐 Adding the creator identity to the proof of $filePath',
      name: 'CreatorIdentityProof',
      category: LogCategory.video,
    );
    try {
      final binding = await _createBinding(filePath);
      if (binding == null) return proofManifestJson;

      final nip05 = _nip05();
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
          '⚠️ Proving $filePath with the creator identity returned nothing',
          name: 'CreatorIdentityProof',
          category: LogCategory.video,
        );
        return proofManifestJson;
      }
      return jsonEncode(proofData);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Failed to add the creator identity to the proof of $filePath',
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
}
