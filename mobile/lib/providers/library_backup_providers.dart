// ABOUTME: Provides the library backup service for the signed-in account once
// ABOUTME: its signer can wrap and unwrap backup keys.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/library_backup/library_backup_cubit.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_provenance_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/library_backup_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// The backup service of the signed-in account, or `null` while no
/// signer-backed client is ready to wrap a backup's key.
///
/// Rebuilt on every account change, so a backup is never written or read
/// with another account's signer.
final FutureProvider<LibraryBackupService?> libraryBackupServiceProvider =
    FutureProvider.autoDispose<LibraryBackupService?>((ref) async {
      // Only the ready client and its owner: any other session change would
      // rebuild the service and cancel a backup that is running.
      final ready = ref.watch(
        nostrSessionProvider.select(
          (s) => s.isReadyForActiveClient ? (s.client, s.pubkey) : null,
        ),
      );
      final clipLibrary = ref.watch(clipLibraryServiceProvider);
      final draftStorage = ref.watch(draftStorageServiceProvider);
      // Clips are signed and checked only where the platform reads C2PA,
      // as when they are saved to the gallery.
      final verifier = ClipProvenanceVerifier.isSupportedPlatform
          ? ref.watch(clipProvenanceVerifierProvider)
          : null;
      if (ready case (final client?, final pubkey?)) {
        final sign = libraryBackupSigners(
          binding: ref.read(c2paCreatorBindingFactoryProvider),
          ownerPubkey: pubkey,
        );
        return LibraryBackupService(
          clipLibrary: clipLibrary,
          draftStorage: draftStorage,
          signer: client.signer,
          ownerPubkey: pubkey,
          documentsPath: await getDocumentsPath(),
          verifier: verifier,
          signOwnPhotos: sign.photos,
          signOwnClips: sign.clips,
          signEditSteps: sign.editSteps,
          hasCredentials: (path) async =>
              (await C2paSigningService().readManifest(path))?.activeManifest !=
              null,
          canSign:
              C2paSigningService.isSigningConfigured &&
              C2paSigningService.hasSigningToken,
        );
      }
      return null;
    });

/// The signing a backup of [ownerPubkey]'s library runs, each file bound to
/// that account only.
///
/// A backup keeps preparing after an account switch rebuilds
/// [libraryBackupServiceProvider], and the live binding names whichever
/// account is signed in by then. Bound to the owner, a binding for anyone
/// else leaves the file unsigned instead of crediting it to the incoming
/// account.
@visibleForTesting
({
  LibraryBackupPhotoSigner photos,
  LibraryBackupClipSigner clips,
  LibraryBackupEditStepSigner editSteps,
})
libraryBackupSigners({
  required C2paCreatorBindingFactory binding,
  required String ownerPubkey,
  LibraryBackupPhotoSigner signPhotos = NativeProofModeService.signOwnPhotos,
  LibraryBackupClipSigner signClips = NativeProofModeService.signOwnClips,
  LibraryBackupEditStepSigner signEditSteps =
      NativeProofModeService.signEditSteps,
}) {
  final bound = binding.boundTo(ownerPubkey);
  Future<T> asOwner<T>(Future<T> Function() sign) =>
      NativeProofModeService.withCreatorBindingFactory(bound, sign);
  return (
    photos: (paths) => asOwner(() => signPhotos(paths)),
    clips: (clips) => asOwner(() => signClips(clips)),
    editSteps: (steps) => asOwner(() => signEditSteps(steps)),
  );
}

/// Keeps the display awake while a backup is written or restored.
final libraryBackupScreenAwakeProvider = Provider<LibraryBackupScreenAwake>(
  (ref) =>
      ({required enabled}) => WakelockPlus.toggle(enable: enabled),
);
