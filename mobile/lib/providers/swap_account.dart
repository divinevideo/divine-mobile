// ABOUTME: Orchestrates an in-place account switch — build a container, sign it
// ABOUTME: in as the target account, then swap; roll back on failure.

import 'dart:async';

import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/container_swap_host.dart';
import 'package:openvine/providers/device_scope.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/notifications_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/account_session_store.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/curated_lists/curated_list_session_coordinator.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:unified_logger/unified_logger.dart';

/// Signs [container]'s fresh [AuthService] in as [account].
///
/// Reuses the existing `signInForAccount` — the container gets its own
/// `AuthService` instance, so the sign-in's global-session mutation lands on
/// the new instance, never the live one. That is what lets the in-place swap
/// skip the side-effect-free `activate()` refactor (design §8.2 correction).
typedef AccountSignIn = Future<void> Function(
  ProviderContainer container,
  KnownAccount account,
);

const _accountSwitchPushCleanupTimeout = Duration(seconds: 15);
const _accountSwitchLiveActivityEndTimeout = Duration(seconds: 5);

/// How long the swap waits for the outgoing account's kept video DMs to be
/// pruned, the same budget sign-out gives its own cleanups.
const _accountSwitchDmVideoPruneTimeout = Duration(seconds: 5);

/// Stops the outgoing account's DM ingest before the incoming container signs
/// in and wipes shared DM state.
///
/// The identity-change cleanup runs from the *incoming* container, where
/// `dmListeningStopProvider` finds no repository and returns early — while the
/// outgoing container's repository is still draining history into the
/// `DeviceScope`-shared database and `SharedPreferences`. The invariant is
/// that no writer for an account may be live while that account's
/// device-scoped data is wiped, and the scope that owns the data is the device,
/// not either container. See #7318.
Future<bool> _quiesceOutgoingDmIngest(ProviderContainer? outgoing) async {
  if (outgoing == null || !outgoing.exists(dmRepositoryProvider)) return false;
  try {
    await outgoing.read(dmListeningStopProvider)();
    return true;
  } catch (error) {
    Log.warning(
      'Stopping the outgoing account DM ingest before the swap failed: $error',
      name: 'swapAccount',
    );
    return false;
  }
}

/// Prunes the outgoing account's kept video DMs while its DM rows still show
/// which messages were retracted, before the incoming sign-in clears them.
/// Otherwise a retracted video stays until that account signs in again.
Future<void> _pruneOutgoingDmVideos(ProviderContainer? outgoing) async {
  if (outgoing == null || !outgoing.exists(dmVideoStoreProvider)) return;
  Future<void>? prune;
  try {
    prune = outgoing.read(dmVideoStoreProvider)?.prune();
    await prune?.timeout(_accountSwitchDmVideoPruneTimeout);
  } on TimeoutException {
    Log.warning(
      'Pruning the outgoing account kept video DMs outlasted the wait before '
      'the swap; it goes on',
      name: 'swapAccount',
    );
    // No longer waited for, but a failure of it still shows in the log.
    if (prune != null) {
      runDetached(
        prune,
        'prune the outgoing account kept video DMs',
        logName: 'swapAccount',
        category: LogCategory.video,
      );
    }
  } catch (error) {
    Log.warning(
      'Pruning the outgoing account kept video DMs before the swap failed: '
      '$error',
      name: 'swapAccount',
    );
  }
}

/// Re-opens the outgoing account's DM ingest after a failed swap, so the
/// rollback does not leave the still-signed-in user without DMs.
Future<void> _resumeOutgoingDmIngest(ProviderContainer? outgoing) async {
  if (outgoing == null || !outgoing.exists(dmRepositoryProvider)) return;
  try {
    await outgoing.read(dmRepositoryProvider).startListening();
  } catch (error) {
    Log.warning(
      'Resuming the outgoing account DM ingest after a failed swap '
      'failed: $error',
      name: 'swapAccount',
    );
  }
}

/// Stops the outgoing account's curated lists from saving before the incoming
/// sign-in clears the device-wide lists key.
///
/// The outgoing container is disposed only after the swap commits, behind push
/// deregistration, so its list sync can still finish in between and save this
/// account's lists into the key the next account reads (#10288).
CuratedListService? _suspendOutgoingCuratedLists(ProviderContainer? outgoing) {
  if (outgoing == null || !outgoing.exists(curatedListsStateProvider)) {
    return null;
  }
  return outgoing.read(curatedListsStateProvider.notifier).service?..suspend();
}

/// Stops the outgoing account's bookmarks from saving before the incoming
/// sign-in clears the device-wide bookmark keys.
///
/// For the same reason as [_suspendOutgoingCuratedLists]: a bookmark sync
/// still in flight would otherwise save this account's list into the keys the
/// next account reads, and its next Save would publish it (#8313).
BookmarksRepository? _suspendOutgoingBookmarks(ProviderContainer? outgoing) {
  if (outgoing == null || !outgoing.exists(bookmarksRepositoryProvider)) {
    return null;
  }
  final bookmarks = outgoing.read(bookmarksRepositoryProvider);
  return bookmarks..suspend();
}

/// Stops the outgoing account's seen-video history from writing the shared
/// history before the incoming sign-in clears it; see
/// [SeenVideosService.suspend].
SeenVideosService? _suspendOutgoingSeenVideos(ProviderContainer? outgoing) {
  if (outgoing == null || !outgoing.exists(seenVideosServiceProvider)) {
    return null;
  }
  final seenVideos = outgoing.read(seenVideosServiceProvider);
  return seenVideos..suspend();
}

/// Stops the outgoing account's moderation service from saving its labeler
/// subscriptions; see [ModerationLabelService.suspend].
ModerationLabelService? _suspendOutgoingModerationLabels(
  ProviderContainer? outgoing,
) {
  if (outgoing == null || !outgoing.exists(moderationLabelServiceProvider)) {
    return null;
  }
  final labels = outgoing.read(moderationLabelServiceProvider);
  return labels..suspend();
}

/// Stops the outgoing account's report history from saving; see
/// [ContentReportingService.suspend].
ContentReportingService? _suspendOutgoingReports(ProviderContainer? outgoing) {
  if (outgoing == null || !outgoing.exists(contentReportingServiceProvider)) {
    return null;
  }
  final reports = outgoing.read(contentReportingServiceProvider).value;
  return reports?..suspend();
}

/// Stops the outgoing account's deletion history from saving; see
/// [ContentDeletionService.suspend].
ContentDeletionService? _suspendOutgoingDeletions(
  ProviderContainer? outgoing,
) {
  if (outgoing == null || !outgoing.exists(contentDeletionServiceProvider)) {
    return null;
  }
  final deletions = outgoing.read(contentDeletionServiceProvider).value;
  return deletions?..suspend();
}

/// The outgoing account's preference store, if its container built one. The
/// switch suspends its projection before the incoming sign-in; see
/// [AccountPreferenceStore.suspendProjection].
AccountPreferenceStore? _outgoingPreferenceStore(ProviderContainer? outgoing) =>
    outgoing != null && outgoing.exists(accountPreferenceStoreProvider)
    ? outgoing.read(accountPreferenceStoreProvider)
    : null;

Future<void> _defaultSignIn(
  ProviderContainer container,
  KnownAccount account,
) async {
  // swapAccount has already initialized this container's environment.
  // (NostrService / relay connections still come up lazily once
  // signInForAccount authenticates — same as a cold launch.)
  await container.read(authServiceProvider).initializeForAccountSwitch();
  await container
      .read(authServiceProvider)
      .signInForAccount(
        account.pubkeyHex,
        account.authSource,
        claimLegacyRows: false,
      );
}

/// Ends the outgoing account's post Live Activities on the device once the
/// switch has committed, whether or not that account had a push coordinator.
///
/// Best effort: the target account is already live, so a failure or a stall
/// is logged and never turns the committed switch into a rollback.
Future<void> _endOutgoingLiveActivities(
  DeviceScope deviceScope,
  String? outgoingPubkey,
) async {
  final repository = deviceScope.postLiveActivity?.repository;
  if (repository == null || outgoingPubkey == null) return;
  try {
    await repository
        .endLocally(ownerPubkey: outgoingPubkey)
        .timeout(_accountSwitchLiveActivityEndTimeout);
  } catch (error) {
    Log.warning(
      'Ending the outgoing account post Live Activities failed for '
      '${pubkeyForLogs(outgoingPubkey)}: $error',
      name: 'swapAccount',
    );
  }
}

String? _currentRouterLocation(AccountSwitchController controller) {
  final current = controller.currentContainer;
  if (current == null) return null;
  if (!current.exists(goRouterProvider)) return null;
  return current
      .read(goRouterProvider)
      .routerDelegate
      .currentConfiguration
      .uri
      .toString();
}

/// Retargets an own-account route from the leaving account to the account that
/// is about to become active.
///
/// Most routes are safe to preserve across an account-container swap. Own-
/// account URLs are identity-bearing, though: carrying one into the new
/// container renders data for the leaving account while the rest of the app
/// already reflects the target account.
///
/// The routed segment is matched with [routeIdentifiesUser] rather than
/// compared raw so equivalent npub, nprofile, hex, and relative `me` forms are
/// recognized consistently.
///
/// Supported user-identifying routes that are retargeted:
/// - `/profile/<identifier>`
/// - `/followers/<identifier>`
/// - `/following/<identifier>`
/// - `/profile-view/<identifier>`
String? accountSwitchInitialLocation({
  required String? currentLocation,
  required String? currentPubkeyHex,
  required String targetPubkeyHex,
}) {
  if (currentLocation == null) return null;

  final uri = Uri.tryParse(currentLocation);
  if (uri == null) return currentLocation;
  final segments = uri.pathSegments;
  // Routes that carry a user identity as the second segment and should be
  // retargeted when the identity matches the leaving account.
  const userRoutes = {'profile', 'followers', 'following', 'profile-view'};

  if (segments.length < 2 || !userRoutes.contains(segments.first)) {
    return currentLocation;
  }

  if (!routeIdentifiesUser(segments[1], currentPubkeyHex)) {
    return currentLocation;
  }

  final routeType = segments.first;
  // Followers/following compare this segment directly with the client's hex
  // key. Profile routes normalize the identifier and conventionally use npub.
  final targetIdentifier = routeType == 'followers' || routeType == 'following'
      ? targetPubkeyHex
      : NostrKeyUtils.encodePubKey(targetPubkeyHex);
  final targetPath =
      '/$routeType/$targetIdentifier${segments.length >= 3 ? '/${segments.skip(2).join('/')}' : ''}';
  return uri.replace(path: targetPath).toString();
}

/// Switches the live app to [account] in place: builds a new container on the
/// shared [deviceScope], signs it in, and swaps it in via [controller].
///
/// [currentAuthService] is the live container's service — the account being
/// left. Its signer credentials (OAuth session, bunker URL, Amber info) live in
/// shared secure-storage slots that the incoming account's sign-in takes over,
/// so they are archived per-account first. The sign-out this swap replaced used
/// to do that; without it a login of unknown owner would be lost.
///
/// That archive is a precondition, not a best-effort side trip: it throws if
/// the write fails, aborting while the leaving account's login is still in
/// place, because a swap that carries on past it could destroy the credentials
/// it was meant to preserve.
///
/// Prove-then-commit: nothing user-visible changes until the new account's
/// sign-in succeeds. On failure the half-built container is disposed and the
/// current account's container is left untouched — the rollback the previous
/// welcome-bounce flow could not guarantee (#4623). Rethrows so the caller can
/// surface a "couldn't switch" affordance. The archive survives that rollback
/// intentionally: every login in it is filed under the account it belongs to.
///
/// Push deregistration follows the same commit boundary. The outgoing
/// coordinator is captured before sign-in can replace shared signer storage,
/// but it runs only after [AccountSwitchController.swapTo] commits the target.
/// The swap host retains the outgoing container until cleanup settles so its
/// account-scoped signer remains usable throughout deregistration.
///
/// Rolling the container back is not enough on its own: a sign-in that got far
/// enough to fail has already restored the *target* account's signer keys over
/// the shared slots and persisted its auth source, which the live container
/// never re-reads but the next cold launch does. The rollback restores the
/// leaving account's signer credentials from the archive written above and
/// returns the primary key slot to its pre-sign-in snapshot. It cannot throw:
/// callers dispatch on the sign-in failure's type, so a rollback that escaped
/// would swap out the type they match on and cost the user the recovery route.
///
/// [signIn] is injectable for testing; production uses [signInForAccount].
Future<void> swapAccount({
  required DeviceScope deviceScope,
  required AccountSwitchController controller,
  required AuthService currentAuthService,
  required KnownAccount account,
  AccountSignIn signIn = _defaultSignIn,
}) async {
  await controller.runExclusive(() async {
    final current = controller.currentContainer;
    final outgoingCommit = controller.currentCommit;
    if (outgoingCommit == null || !outgoingCommit.isCurrent) {
      throw const AccountStorageException(
        'The outgoing account container has not committed',
      );
    }
    void ensureOutgoingCurrent() {
      if (!outgoingCommit.isCurrent) {
        throw const AccountActivationRetiredException();
      }
    }

    final refreshPause = await SecureKeycastStorage.pauseRefreshFor(
      currentAuthService.currentPublicKeyHex ?? account.pubkeyHex,
    );
    try {
      ensureOutgoingCurrent();
      currentAuthService.bindAccountActivationHost(
        () => outgoingCommit.isCurrent,
      );
      final rollbackAuthority = currentAuthService
          .captureAccountRollbackAuthority(
            hostIsCurrent: () => outgoingCommit.isCurrent,
          );
      await currentAuthService.archiveCurrentSignerInfo();
      ensureOutgoingCurrent();
      rollbackAuthority.ensureCurrent();
      final sessionSnapshot = AccountSessionSnapshot.capture(
        deviceScope.sharedPreferences,
      );
      // Read before sign-in: the outgoing account is still the live identity.
      final outgoingPubkey = currentAuthService.currentPublicKeyHex;
      final outgoingPushCoordinator =
          current != null && current.exists(pushNotificationSyncProvider)
          ? current.read(pushNotificationSyncProvider)
          : null;
      final currentLocation = accountSwitchInitialLocation(
        currentLocation: _currentRouterLocation(controller),
        currentPubkeyHex: current
            ?.read(authServiceProvider)
            .currentPublicKeyHex,
        targetPubkeyHex: account.pubkeyHex,
      );
      final container = buildAccountContainer(
        deviceScope,
        accountOverrides: [
          if (currentLocation != null)
            routerInitialLocationProvider.overrideWithValue(currentLocation),
        ],
      );
      // A swapped-in container skips the startup coordinator, so its
      // EnvironmentService still reports production. Initializing it applies the
      // build-time default or a saved override, which can rebuild
      // authServiceProvider; do it before the switch captures that service, or
      // the captured one is disposed mid-switch (#11046).
      try {
        await container
            .read(environmentServiceProvider)
            .initialize(
              sharedPreferences: container.read(sharedPreferencesProvider),
            );
      } catch (_) {
        container.dispose();
        rethrow;
      }
      final keyStorage = container.read(secureKeyStorageProvider);
      SecureKeyContainer? previousPrimary;
      var outgoingDmIngestQuiesced = false;
      var outgoingVideoSendsQuiesced = false;
      var targetSubmitted = false;
      final incomingAuth = container.read(authServiceProvider);
      CuratedListService? suspendedOutgoingLists;
      BookmarksRepository? suspendedOutgoingBookmarks;
      SeenVideosService? suspendedOutgoingSeenVideos;
      ModerationLabelService? suspendedOutgoingLabels;
      ContentReportingService? suspendedOutgoingReports;
      ContentDeletionService? suspendedOutgoingDeletions;
      AccountPreferenceStore? suspendedOutgoingPreferences;
      try {
        // Capture only while the original identity and rendered host still own
        // the device. A generated or imported account owns the primary slot, so
        // a foreign key there means storage diverged. Every other account leaves
        // the slot alone: another account's key there is expected, and the
        // rollback puts it back as it was.
        previousPrimary = await keyStorage.getKeyContainer();
        ensureOutgoingCurrent();
        rollbackAuthority.ensureCurrent();
        if (previousPrimary != null &&
            rollbackAuthority.ownsPrimaryKeySlot &&
            previousPrimary.publicKeyHex != rollbackAuthority.ownerPubkey) {
          throw const AccountStorageException(
            'Outgoing primary identity does not match its owner',
          );
        }
        rollbackAuthority.retireForSwitch();
        await incomingAuth.prepareAccountSwitchActivation(
          deviceScope.sharedPreferences,
          ownerPubkey: account.pubkeyHex,
          outgoingHostIsCurrent: () => outgoingCommit.isCurrent,
        );
        ensureOutgoingCurrent();
        // Before sign-in, because sign-in is what runs the identity-change
        // cleanup that wipes the shared DM tables. See #7318.
        if (current != null && current.exists(videoDmOutboxProvider)) {
          outgoingVideoSendsQuiesced = true;
          // The outgoing auth object still owns its old pubkey until container
          // disposal. Cancel uploads and discard its queue before shared DM
          // cleanup; an irreversible publication must finish writing first.
          await current.read(videoDmOutboxProvider).quiesce();
          ensureOutgoingCurrent();
        }
        outgoingDmIngestQuiesced = await _quiesceOutgoingDmIngest(current);
        ensureOutgoingCurrent();
        await _pruneOutgoingDmVideos(current);
        ensureOutgoingCurrent();
        suspendedOutgoingLists = _suspendOutgoingCuratedLists(current);
        suspendedOutgoingBookmarks = _suspendOutgoingBookmarks(current);
        suspendedOutgoingSeenVideos = _suspendOutgoingSeenVideos(current);
        suspendedOutgoingLabels = _suspendOutgoingModerationLabels(current);
        suspendedOutgoingReports = _suspendOutgoingReports(current);
        suspendedOutgoingDeletions = _suspendOutgoingDeletions(current);
        suspendedOutgoingPreferences = _outgoingPreferenceStore(current);
        await suspendedOutgoingPreferences?.suspendProjection();
        ensureOutgoingCurrent();
        await CuratedListSessionCoordinator.forPreferences(
          deviceScope.sharedPreferences,
        ).retireAndDrain();
        ensureOutgoingCurrent();
        await signIn(container, account);
        ensureOutgoingCurrent();
        final commitFuture = controller.swapToAndCommit(
          container,
          beforePreviousContainerDispose: outgoingPushCoordinator == null
              ? null
              : () async {
                  // The incoming account is live before cleanup starts. The
                  // backend only removes a token when the signed pubkey still
                  // owns it, so a late outgoing 3080 cannot unregister the
                  // incoming 3079. Keep using the captured outgoing coordinator:
                  // after disposal, the replacement container has no access to
                  // the signer that must authorize this cleanup.
                  try {
                    await outgoingPushCoordinator
                        .deregisterLastReadyPubkeyAfterAccountSwitch()
                        .timeout(_accountSwitchPushCleanupTimeout);
                  } catch (error) {
                    // The target account is already live. Push cleanup is
                    // best-effort and must not turn a committed switch into a
                    // rollback attempt.
                    Log.warning(
                      'Outgoing account push deregistration failed: $error',
                      name: 'swapAccount',
                    );
                  }
                },
        );
        targetSubmitted = true;
        final incomingCommit = await commitFuture;
        // Detached so a stalled platform call never delays the activation
        // commit below; the helper bounds and logs its own failure.
        runDetached(
          _endOutgoingLiveActivities(deviceScope, outgoingPubkey),
          'end the outgoing account post Live Activities',
          logName: 'swapAccount',
          category: LogCategory.system,
        );
        await incomingAuth.commitAccountSwitchActivation(
          hostIsCurrent: () => incomingCommit.isCurrent,
        );
        if (!incomingCommit.isCurrent) {
          throw const AccountActivationRetiredException();
        }
        try {
          await container
              .read(authServiceProvider)
              .claimLegacyRowsForCurrentUser();
        } catch (error) {
          // The target container is already mounted, so this post-commit
          // migration cannot be rolled back.
          Log.warning(
            'Claiming legacy user data after account swap failed: $error',
            name: 'swapAccount',
          );
        }
      } catch (_) {
        final failedTicket = incomingAuth.retireAccountSwitchActivation();
        // A completed frame cannot be rolled back by an obsolete native result.
        // Leave its activation fenced for explicit recovery, preserving evidence.
        if (targetSubmitted || !outgoingCommit.isCurrent) {
          if (!targetSubmitted) container.dispose();
          rethrow;
        }
        // The outgoing container stays live on a rollback. If this attempt
        // stopped its live subscription, restore that subscription before the
        // key restores below, which can throw. History recovery remains
        // resumable and restarts on the next inbox open. See #7318.
        if (outgoingDmIngestQuiesced) {
          await _resumeOutgoingDmIngest(current);
        }
        suspendedOutgoingLists?.resume();
        suspendedOutgoingBookmarks?.resume();
        suspendedOutgoingSeenVideos?.resume();
        suspendedOutgoingLabels?.resume();
        suspendedOutgoingReports?.resume();
        suspendedOutgoingDeletions?.resume();
        try {
          if (failedTicket == null) {
            throw const AccountActivationRetiredException();
          }
          final coordinator = AccountActivationCoordinator.forPreferences(
            deviceScope.sharedPreferences,
          );
          final rollbackTicket = await rollbackAuthority.beginRollback(
            deviceScope.sharedPreferences,
            failedTicket,
          );
          void ensureRollbackCurrent() {
            rollbackAuthority.ensureCurrent();
            coordinator.ensureCurrent(rollbackTicket);
          }

          await coordinator.runGuardedStorage(rollbackTicket, () async {
            await currentAuthService.restoreSignerInfoForCurrentAccount(
              ensureCurrent: ensureRollbackCurrent,
            );
            ensureRollbackCurrent();
            await keyStorage.restorePrimaryKeyContainer(previousPrimary);
            ensureRollbackCurrent();
            keyStorage.clearCache();
            final restoredKeys = await keyStorage.getKeyContainer();
            ensureRollbackCurrent();
            if (restoredKeys?.publicKeyHex != previousPrimary?.publicKeyHex) {
              throw const AccountStorageException(
                'Outgoing primary identity readback did not match',
              );
            }
            await sessionSnapshot.restore(
              deviceScope.sharedPreferences,
              ensureCurrent: ensureRollbackCurrent,
            );
            ensureRollbackCurrent();
          });
          // Native restoration releases the storage lease before the new
          // terminal proof enters that same queue. Never nest those leases.
          await currentAuthService.restoreCurrentAccountActivation(
            deviceScope.sharedPreferences,
            hostIsCurrent: () => outgoingCommit.isCurrent,
            previousTicket: rollbackTicket,
          );
          ensureOutgoingCurrent();
        } catch (rollbackError, rollbackStack) {
          // Swallowed on purpose: the caller dispatches on the sign-in failure's
          // type to decide between the re-auth offer and the generic snackbar,
          // and letting a rollback failure escape here replaces that type.
          Log.error(
            'Account swap rollback failed',
            name: 'swapAccount',
            error: rollbackError,
            stackTrace: rollbackStack,
          );
        } finally {
          // Session restoration reloads the shared preference cache. Resume its
          // projection afterward so that readback cannot replace freshly restored
          // account choices with the earlier empty cleanup snapshot.
          if (outgoingCommit.isCurrent) {
            suspendedOutgoingPreferences?.resumeProjection();
          }
          if (outgoingVideoSendsQuiesced && current != null) {
            // A failed switch leaves this container active. Give it a fresh
            // outbox; cancelled attempts can never rejoin the restored queue.
            current.invalidate(videoDmOutboxProvider);
          }
          // Never re-enable the retired service: old ACKs must remain invalid
          // even when this failed switch restores the same account.
          if (current != null && current.exists(curatedListsStateProvider)) {
            current.invalidate(curatedListsStateProvider);
          }
          if (!identical(controller.currentContainer, container)) {
            container.dispose();
          }
        }
        rethrow;
      }
      // getKeyContainer lends its cached object. Auth/storage still own it,
      // including while outgoing push cleanup or a restored session uses it.
      // Its owner and secure finalizer perform disposal; this caller must not.
    } finally {
      await refreshPause.resume();
    }
  });
}
