// ABOUTME: Shares one project importer so repeat taps cannot race a save.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_provenance_providers.dart';
import 'package:openvine/providers/documents_path_provider.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/draft_transfer_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';

final draftTransferServiceProvider = Provider<DraftTransferService>((ref) {
  // A draft is signed before it is sent only where the platform reads C2PA
  // and this build can sign, as for a library backup.
  final canSign =
      ClipProvenanceVerifier.isSupportedPlatform &&
      C2paSigningService.isSigningConfigured &&
      C2paSigningService.hasSigningToken;
  // Signing outlasts the share sheet, so an account switch or a key import
  // can land while it runs. Every file is bound to the sender's account
  // only, never to whichever identity is signed in by then.
  final binding = ref.read(c2paCreatorBindingFactoryProvider);
  return DraftTransferService(
    documentsPath: ref.watch(documentsPathProvider),
    verifier: ClipProvenanceVerifier.isSupportedPlatform
        ? ref.watch(clipProvenanceVerifierProvider)
        : null,
    signOwnPhotos: canSign
        ? (photos, senderPubkey) =>
              NativeProofModeService.withCreatorBindingFactory(
                binding.boundTo(senderPubkey),
                () => NativeProofModeService.signOwnPhotos(photos),
              )
        : null,
    signOwnClips: canSign
        ? (clips, senderPubkey) =>
              NativeProofModeService.withCreatorBindingFactory(
                binding.boundTo(senderPubkey),
                () => NativeProofModeService.signOwnClips(clips),
              )
        : null,
    signEditSteps: canSign
        ? (steps, senderPubkey) =>
              NativeProofModeService.withCreatorBindingFactory(
                binding.boundTo(senderPubkey),
                () => NativeProofModeService.signEditSteps(steps),
              )
        : null,
  );
});
