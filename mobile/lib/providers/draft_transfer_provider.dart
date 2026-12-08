// ABOUTME: Shares one project importer so repeat taps cannot race a save.

import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  return DraftTransferService(
    documentsPath: ref.watch(documentsPathProvider),
    signOwnClips: canSign ? NativeProofModeService.signOwnClips : null,
    signEditSteps: canSign ? NativeProofModeService.signEditSteps : null,
  );
});
