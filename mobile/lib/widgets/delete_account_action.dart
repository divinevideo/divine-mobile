// ABOUTME: Shared entry point that opens the account deletion flow
// ABOUTME: Called by every screen that offers deletion so the gates cannot drift

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/account_deletion_recovery/account_deletion_recovery_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_deletion_attempt.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/owned_divine_username_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/repositories/account_deletion_recovery_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/widgets/delete_account_confirmation.dart';
import 'package:openvine/widgets/delete_account_dialog.dart';
import 'package:openvine/widgets/modal_progress_overlay.dart';

/// How long to wait for the profile behind the confirmation gate.
///
/// Cache-first, so this is usually instant. A miss degrades to npub + DELETE
/// rather than hanging the tap.
const Duration _profileResolveTimeout = Duration(seconds: 3);

/// How long the blocked-delete explanation stays up when it has no action.
///
/// A snackbar without an action dismisses itself after four seconds, too short
/// for two sentences. One with an action persists and ignores this.
const Duration _blockedDeleteSnackBarDuration = Duration(seconds: 12);

/// Open the account deletion flow: resolve the identity to confirm against,
/// show the type-to-confirm gate, then run the deletion.
///
/// Every entry point calls this rather than rebuilding the sequence, so the
/// confirmation gate, the mandatory username release and the step ordering
/// cannot drift between screens. [screenName] only labels the logs.
///
/// Returns without doing anything when no account is signed in.
///
/// [context] must resolve to the app-root [ProviderContainer] — a route
/// outside the shell's per-branch [ProviderScope] (`branchPage` in
/// `router/routes/shell.dart`). The deletion callbacks capture that
/// container once, before the confirmation sheet opens, and keep using it
/// after [context]'s widget may be gone; a caller nested inside a shell
/// branch would instead capture that branch's scoped container, which is
/// disposed whenever the branch's subject changes.
Future<void> startAccountDeletionFlow({
  required BuildContext context,
  required WidgetRef ref,
  required String screenName,
}) async {
  final deletionService = ref.read(accountDeletionServiceProvider);
  final authService = ref.read(authServiceProvider);
  final deletionRecoveryRepository = ref.read(
    accountDeletionRecoveryRepositoryProvider,
  );
  final pubkey = authService.currentPublicKeyHex;
  if (pubkey == null || pubkey.isEmpty) return;
  final pendingDeletion = ref.read(submittedAccountDeletionAttemptProvider);
  if (pendingDeletion != null && pendingDeletion.pubkeyHex != pubkey) {
    final monitor = ref.read(submittedAccountDeletionMonitorProvider);
    final monitorState = monitor?.state;
    final overdue = monitorState?.pollingPaused ?? false;
    // Support is offered only once the other deletion is overdue or has
    // failed; a normal deletion can take up to a day to finish.
    final offerSupport =
        overdue ||
        monitorState?.status == AccountDeletionRecoveryStatus.terminalFailure;
    if (overdue) {
      unawaited(monitor!.resume(pendingDeletion.attempt));
    }
    final router = GoRouter.maybeOf(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.accountDeletionOtherAccountPending),
        duration: _blockedDeleteSnackBarDuration,
        action: offerSupport
            ? SnackBarAction(
                label: context.l10n.supportContactSupport,
                onPressed: () {
                  if (router != null) {
                    unawaited(router.push(RoutePaths.supportCenter));
                  } else if (context.mounted) {
                    unawaited(context.push(RoutePaths.supportCenter));
                  }
                },
              )
            : null,
      ),
    );
    return;
  }

  final initialWalletBlock = await ref.read(walletAccountDeletionGuardProvider)(
    pubkey,
  );
  if (!context.mounted) return;
  if (initialWalletBlock != null) {
    final confirmedForfeit = await _showWalletDeletionBlockedSheet(
      context: context,
      block: initialWalletBlock,
    );
    if (!confirmedForfeit || !context.mounted) return;
  }

  // Kick off the owned-name lookup but do not await it here: the dialog opens
  // immediately and the future is resolved at the deletion boundary, where an
  // undetermined result fails the deletion closed. A slow name-server call
  // never blocks the tap.
  final ownedUsernameLookup = ref.read(ownedDivineUsernameProvider.future);

  final overlay = ModalProgressOverlay.show(context);
  UserProfile? profile;
  try {
    profile = await ref
        .read(fetchUserProfileProvider(pubkey).future)
        .timeout(_profileResolveTimeout, onTimeout: () => null);
  } catch (_) {
    profile = null;
  } finally {
    overlay.dismiss();
  }
  if (!context.mounted) return;

  // The gate anchors on the shown profile identity (displayNip05) to confirm
  // *which account* is being erased — deliberately distinct from the release
  // target (the owned @divine.video handle). The two can differ for an
  // external-NIP-05 user who also owns a divine username; that divergence is
  // intended, not a mismatch to reconcile.
  final confirmation = DeleteAccountConfirmation(
    pubkeyHex: pubkey,
    displayName:
        profile?.bestDisplayName ?? UserProfile.defaultDisplayNameFor(pubkey),
    avatarUrl: profile?.picture,
    handle: profile?.displayNip05,
  );

  // Deletion can replace this route before its callbacks finish.
  final container = ProviderScope.containerOf(context, listen: false);

  await showDeleteAllContentWarningSheet(
    context: context,
    confirmation: confirmation,
    onConfirm: () async {
      // Re-check wallet state at confirmation time so newly settled funds,
      // deposits, or exports arriving while the sheet was open cannot be lost
      // unacknowledged.
      final recheck = await container.read(walletAccountDeletionGuardProvider)(
        pubkey,
      );
      if (recheck != null &&
          (initialWalletBlock == null || recheck != initialWalletBlock)) {
        if (context.mounted) {
          await _showWalletDeletionBlockedSheet(
            context: context,
            block: recheck,
            allowForfeit: false,
          );
        }
        return;
      }
      if (!context.mounted) return;
      await executeAccountDeletion(
        context: context,
        deletionService: deletionService,
        authService: authService,
        deletionRecoveryRepository: deletionRecoveryRepository,
        ownedUsernameLookup: ownedUsernameLookup,
        confirmedPubkey: pubkey,
        screenName: screenName,
        // The gate reads this record instead of refetching: the coordinator
        // deletes the Keycast user right after accepting, and a lookup signed
        // through that signer fails, which used to leave the user signed in on
        // the settings screen (#8583).
        onDeletionSubmitted:
            (attempt, vanishEventId, contentDeletionUnverified) async {
              await container
                  .read(submittedAccountDeletionAttemptProvider.notifier)
                  .record(
                    pubkeyHex: pubkey,
                    attempt: attempt,
                    vanishEventId: vanishEventId,
                    contentDeletionUnverified: contentDeletionUnverified,
                  );
              final owner = container.read(
                submittedAccountDeletionMonitorProvider,
              );
              if (owner == null) {
                throw const AccountDeletionRecoveryException(
                  'Could not start account deletion recovery',
                );
              }
              await owner.resume(attempt, signOutWhenProcessing: false);
              final submittedStatus = owner.state.attempt?.status;
              if (submittedStatus != AccountDeletionAttemptStatus.processing &&
                  submittedStatus != AccountDeletionAttemptStatus.completed) {
                throw const AccountDeletionRecoveryException(
                  'Could not submit durable deletion attempt',
                );
              }
              if (submittedStatus == AccountDeletionAttemptStatus.processing) {
                await owner.switchAccount();
              }
              // The owner now owns both success and incomplete sign-out. Its
              // recovery screen keeps the receipt and offers a bounded retry.
              return true;
            },
      );
      container.invalidate(currentAccountDeletionAttemptProvider);
    },
  );
}

Future<bool> _showWalletDeletionBlockedSheet({
  required BuildContext context,
  required WalletAccountDeletionBlock block,
  bool allowForfeit = true,
}) async {
  final l10n = context.l10n;
  final colors = context.vineColors;
  final message = _walletDeletionBlockMessage(l10n, block);
  var requestedForfeit = false;
  await VineBottomSheet.show<void>(
    context: context,
    contentTitle: l10n.walletDeleteAccountBlockedTitle,
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              message,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            ),
            DivineButton(
              label: l10n.walletOpenWalletAction,
              expanded: true,
              onPressed: () {
                final router = GoRouter.maybeOf(context);
                Navigator.of(context).pop();
                if (router != null) {
                  unawaited(router.push(RoutePaths.wallet));
                } else if (context.mounted) {
                  unawaited(context.push(RoutePaths.wallet));
                }
              },
            ),
            if (allowForfeit)
              DivineButton(
                label: l10n.walletDeleteAccountAnywayAction,
                type: DivineButtonType.error,
                expanded: true,
                onPressed: () {
                  requestedForfeit = true;
                  Navigator.of(context).pop();
                },
              ),
            DivineButton(
              label: l10n.zapCancelAction,
              type: DivineButtonType.ghost,
              expanded: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ],
  );
  if (!requestedForfeit || !context.mounted) return false;
  return _confirmWalletForfeitSheet(context: context, block: block);
}

Future<bool> _confirmWalletForfeitSheet({
  required BuildContext context,
  required WalletAccountDeletionBlock block,
}) async {
  final l10n = context.l10n;
  final colors = context.vineColors;
  final warning =
      block.reason == WalletAccountDeletionBlockReason.hasBalance &&
          !block.hasUncertainWallet &&
          block.otherBalances.isEmpty &&
          block.balanceSats > 0
      ? l10n.walletDeleteAccountForfeitWarningAmount(block.balanceSats)
      : l10n.walletDeleteAccountForfeitWarning;
  var confirmed = false;
  await VineBottomSheet.show<void>(
    context: context,
    contentTitle: l10n.walletDeleteAccountForfeitTitle,
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(
              warning,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            ),
            DivineButton(
              label: l10n.walletDeleteAccountConfirmForfeitAction,
              type: DivineButtonType.error,
              expanded: true,
              onPressed: () {
                confirmed = true;
                Navigator.of(context).pop();
              },
            ),
            DivineButton(
              label: l10n.zapCancelAction,
              type: DivineButtonType.ghost,
              expanded: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ],
  );
  return confirmed;
}

String _walletDeletionBlockMessage(
  AppLocalizations l10n,
  WalletAccountDeletionBlock block,
) => switch (block.reason) {
  WalletAccountDeletionBlockReason.hasBalance =>
    block.otherBalances.isNotEmpty
        ? l10n.walletDeleteAccountForfeitWarning
        : !block.hasUncertainWallet && block.balanceSats > 0
        ? l10n.walletDeleteAccountBlockedBalanceAmount(block.balanceSats)
        : l10n.walletDeleteAccountBlockedBalance,
  WalletAccountDeletionBlockReason.hasPendingRecovery =>
    l10n.walletDeleteAccountBlockedPending,
  WalletAccountDeletionBlockReason.hasPendingExport =>
    l10n.walletDeleteAccountBlockedExport,
  WalletAccountDeletionBlockReason.hasPendingDeposit =>
    l10n.walletDeleteAccountBlockedDeposit,
  WalletAccountDeletionBlockReason.unreadableLocalWallet =>
    l10n.walletDeleteAccountBlockedUnreadable,
};
