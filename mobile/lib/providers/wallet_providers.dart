// ABOUTME: Riverpod DI providers wiring the Cashu wallet and Zap feature.
// ABOUTME: Enforces build gating, withdraw-only mode, receive-endpoint policy, and deletion guards.

import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Why permanent account deletion must wait until the user clears their wallet.
enum WalletAccountDeletionBlockReason {
  /// The account still holds a non-zero ecash balance.
  hasBalance,

  /// A mint or Lightning payment is still settling in the local WAL.
  hasPendingRecovery,

  /// An exported Cashu bearer token has not yet been confirmed spent.
  hasPendingExport,

  /// Local wallet storage exists but could not be read or decrypted.
  unreadableLocalWallet,
}

/// Evaluates whether [pubkey] has local or live wallet state that would be
/// permanently stranded if signing keys were deleted right now.
@visibleForTesting
Future<WalletAccountDeletionBlockReason?> evaluateWalletDeletionBlockReason({
  required String pubkey,
  required WalletLocalStore localStore,
  WalletRepository? repository,
}) async {
  WalletLocalState? local;
  try {
    local = await localStore.read(pubkey);
  } on Object {
    return WalletAccountDeletionBlockReason.unreadableLocalWallet;
  }

  final pendingExport =
      local?.pendingExportedToken ?? repository?.pendingExportedToken;
  if (pendingExport != null && pendingExport.trim().isNotEmpty) {
    return WalletAccountDeletionBlockReason.hasPendingExport;
  }

  final hasUnsettledLocal = local?.pendingOperations.isNotEmpty ?? false;
  final hasUnsettledLive =
      (repository?.currentSnapshot.unsettledOperationCount ?? 0) > 0;
  if (hasUnsettledLocal || hasUnsettledLive) {
    return WalletAccountDeletionBlockReason.hasPendingRecovery;
  }

  final localSats =
      local?.proofsByBucket.values
          .expand((proofs) => proofs)
          .fold<int>(0, (sum, proof) => sum + proof.amount) ??
      0;
  final liveSats = repository?.currentSnapshot.totalSats ?? 0;
  if (localSats > 0 || liveSats > 0) {
    return WalletAccountDeletionBlockReason.hasBalance;
  }
  return null;
}

/// Factory providing the encrypted local wallet store (overridable in tests).
final walletLocalStoreProvider = Provider<SecureWalletLocalStore>((ref) {
  final secureStorage = ref.watch(flutterSecureStorageProvider);
  return SecureWalletLocalStore(secureStorage: secureStorage);
});

/// Whether a local wallet file exists on disk for [pubkey].
///
/// Used so an account marked as a protected minor after wallet creation keeps
/// withdraw-only access to move existing funds rather than stranding them.
final FutureProviderFamily<bool, String> walletHasLocalStateProvider =
    FutureProvider.family<bool, String>((
      ref,
      pubkey,
    ) async {
      if (!kZapWalletCompiled) return false;
      return ref.watch(walletLocalStoreProvider).hasLocalWallet(pubkey);
    });

/// Maps the inputs that decide wallet access to a [WalletAccessMode].
///
/// Pure, so the mapping is tested with the wallet compiled out, as CI runs.
/// [hasLocalWallet] is null until the wallet file check answers.
/// [enforcementCleared] is true only once the status read for this account
/// reported no restriction: until then the wallet stays disabled, so it never
/// sends or advertises an address before an enforcement is known.
WalletAccessMode resolveWalletAccessMode({
  required bool sessionReady,
  required bool isProtectedMinor,
  required bool? hasLocalWallet,
  required bool clearedMinor,
  required bool isEnforced,
  required bool enforcementCleared,
}) {
  if (!sessionReady) return WalletAccessMode.disabled;
  if (isProtectedMinor) {
    return (hasLocalWallet ?? false)
        ? WalletAccessMode.withdrawOnly
        : WalletAccessMode.disabled;
  }
  if (!clearedMinor) return WalletAccessMode.disabled;
  if (isEnforced) return WalletAccessMode.withdrawOnly;
  if (!enforcementCleared) return WalletAccessMode.disabled;
  return WalletAccessMode.full;
}

/// What the receive-endpoint policy does about the account's public receive
/// endpoints: its Lightning address registration and its kind `10019`.
enum WalletReceiveEndpointAction {
  /// Leave them as they are.
  none,

  /// Withdraw them through the account's withdraw-only wallet.
  retract,

  /// Withdraw them for a marked minor with no wallet file on this device, as
  /// after a reinstall or on a new phone, where an earlier registration can
  /// still be live.
  retractWithoutWallet,

  /// Start the full wallet, which registers and publishes them again, after
  /// this session withdrew them.
  restore,
}

/// Decides [WalletReceiveEndpointAction] from the account's posture.
///
/// Pure, so the decision is tested with the wallet compiled out. Only a
/// withdraw-only wallet or a marked minor ever has endpoints withdrawn; an
/// unmarked account that is merely disabled is left alone.
WalletReceiveEndpointAction resolveWalletReceiveEndpointAction({
  required WalletAccessMode mode,
  required bool sessionReady,
  required bool isProtectedMinor,
  required bool? hasLocalWallet,
  required bool withdrawnThisSession,
}) {
  switch (mode) {
    case WalletAccessMode.withdrawOnly:
      return WalletReceiveEndpointAction.retract;
    case WalletAccessMode.disabled:
      if (sessionReady && isProtectedMinor && hasLocalWallet == false) {
        return WalletReceiveEndpointAction.retractWithoutWallet;
      }
      return WalletReceiveEndpointAction.none;
    case WalletAccessMode.full:
      return withdrawnThisSession
          ? WalletReceiveEndpointAction.restore
          : WalletReceiveEndpointAction.none;
  }
}

/// Withdraws [pubkey]'s receive endpoints without a local wallet.
typedef WalletReceiveRetractor = Future<void> Function({
  required String pubkey,
  required NostrClient client,
});

/// Retracts receive endpoints for an account with no wallet file here.
///
/// The repository writes no wallet file when there is nothing cached to
/// clear, so the account stays without a wallet on this device.
final walletReceiveRetractorProvider = Provider<WalletReceiveRetractor>((ref) {
  if (!kZapWalletCompiled) {
    return ({required pubkey, required client}) async {};
  }
  return ({required pubkey, required client}) async {
    final repository = CashuWalletRepository(
      accountPubkey: pubkey,
      signer: client.signer,
      nostrClient: client,
      localStore: ref.read(walletLocalStoreProvider),
      config: _walletConfig(),
    );
    try {
      await repository.retractReceiveEndpoints();
    } finally {
      await repository.dispose();
    }
  };
});

/// Keeps the account's public receive endpoints in line with its posture
/// (divine-mobile#12091): an enforced account or a marked minor can't be
/// paid, and an account whose enforcement lifts can be again.
///
/// Activated from the app root, so it runs without the person opening the
/// wallet. With the wallet compiled out it does nothing.
final walletReceiveEndpointPolicyProvider = Provider<void>((ref) {
  if (!kZapWalletCompiled) return;
  applyWalletReceiveEndpointPolicy(ref);
});

/// Accounts whose receive endpoints this process withdrew through a
/// withdraw-only wallet, so the full wallet republishes them when the
/// restriction lifts.
final _receiveWithdrawnPubkeysProvider = Provider<Set<String>>(
  (ref) => <String>{},
);

/// Wallets already asked to retract, so a rebuild for an unrelated change
/// doesn't retract again.
final Expando<bool> _retractedWallets = Expando<bool>('retracted wallet');

/// Accounts retracted without a wallet, per client, so a rebuild doesn't
/// repeat it while a new sign-in does.
final Expando<Set<String>> _retractedWithoutWallet = Expando<Set<String>>(
  'retracted without wallet',
);

/// Body of [walletReceiveEndpointPolicyProvider], callable with the wallet
/// compiled out so tests can reach it.
@visibleForTesting
void applyWalletReceiveEndpointPolicy(Ref ref) {
  final mode = ref.watch(walletAccessModeProvider);
  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final client = session.client;
  if (pubkey == null) return;
  final isProtectedMinor = ref.watch(isProtectedMinorProvider);
  final withdrawn = ref.read(_receiveWithdrawnPubkeysProvider);
  final action = resolveWalletReceiveEndpointAction(
    mode: mode,
    sessionReady: session.isReadyForActiveClient && client != null,
    isProtectedMinor: isProtectedMinor,
    // Read only for a marked minor, so no other account pays for the check.
    hasLocalWallet: isProtectedMinor
        ? ref.watch(walletHasLocalStateProvider(pubkey)).value
        : null,
    withdrawnThisSession: withdrawn.contains(pubkey),
  );

  switch (action) {
    case WalletReceiveEndpointAction.none:
      return;
    case WalletReceiveEndpointAction.retract:
      withdrawn.add(pubkey);
      final repository = ref.watch(walletRepositoryProvider);
      if (_retractedWallets[repository] ?? false) return;
      _retractedWallets[repository] = true;
      unawaited(
        repository.retractReceiveEndpoints().catchError(_logRetractFailure),
      );
    case WalletReceiveEndpointAction.retractWithoutWallet:
      final done = _retractedWithoutWallet[client!] ??= <String>{};
      if (!done.add(pubkey)) return;
      unawaited(
        ref
            .read(walletReceiveRetractorProvider)(
              pubkey: pubkey,
              client: client,
            )
            .catchError(_logRetractFailure),
      );
    case WalletReceiveEndpointAction.restore:
      // Building the wallet in full mode registers the Lightning address and
      // publishes the 10019 again.
      ref.watch(walletRepositoryProvider);
  }
}

void _logRetractFailure(Object error) {
  Log.warning(
    'Receive endpoint retraction failed (${error.runtimeType})',
    name: 'WalletProviders',
    category: LogCategory.system,
  );
}

CashuWalletConfig _walletConfig() => CashuWalletConfig(
  defaultMintUrl: configuredZapDefaultMintUrl(),
  lightningAddressApiBaseUrl: configuredZapLightningAddressApiBaseUrl(),
  nutzapsEnabled: configuredZapNutzapsEnabled(),
);

/// Effective wallet access mode for the current session.
///
/// - [WalletAccessMode.disabled]: compiled out, signed out, unverified minor
///   clearance (fail-closed), confirmed minor with no existing local wallet,
///   or enforcement status not yet confirmed for this account (fail-closed:
///   cold start, or the status read failed).
/// - [WalletAccessMode.withdrawOnly]: enforced account (suspended/banned/
///   age-review-closed) or confirmed minor with existing local wallet state
///   (receive endpoints retracted, sending Zaps blocked, withdraw/export open).
/// - [WalletAccessMode.full]: cleared adult account the status confirmed has
///   no active enforcement.
final walletAccessModeProvider = Provider<WalletAccessMode>((ref) {
  if (!kZapWalletCompiled) return WalletAccessMode.disabled;
  final authState = ref.watch(currentAuthStateProvider);
  if (authState != AuthState.authenticated) return WalletAccessMode.disabled;
  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  if (!session.isReadyForActiveClient || pubkey == null) {
    return WalletAccessMode.disabled;
  }

  final isProtectedMinor = ref.watch(isProtectedMinorProvider);
  return resolveWalletAccessMode(
    sessionReady: true,
    isProtectedMinor: isProtectedMinor,
    hasLocalWallet: isProtectedMinor
        ? ref.watch(walletHasLocalStateProvider(pubkey)).value
        : null,
    clearedMinor: ref.watch(protectedMinorClearanceProvider),
    isEnforced: ref.watch(isAccountEnforcedProvider),
    enforcementCleared: ref.watch(isAccountConfirmedUnrestrictedProvider),
  );
});

/// Whether the Cashu wallet hub is accessible for the current session
/// (either [WalletAccessMode.full] or [WalletAccessMode.withdrawOnly]).
final walletEnabledProvider = Provider<bool>(
  (ref) => ref.watch(walletAccessModeProvider) != WalletAccessMode.disabled,
);

/// Whether sending Zaps (and normal deposits / auto-receive) is permitted for
/// the current session.
final canSendZapsProvider = Provider<bool>(
  (ref) => ref.watch(walletAccessModeProvider) == WalletAccessMode.full,
);

final _activeWalletsProvider = Provider<Map<String, WalletRepository>>(
  (ref) => {},
);

final _closingWalletsProvider = Provider<Map<String, Future<void>>>(
  (ref) => {},
);

/// Guard invoked by the account deletion flow before destructive confirmation.
///
/// Returns a non-null [WalletAccountDeletionBlockReason] when deleting signing
/// keys now would strand ecash funds or an unsettled payment.
final walletAccountDeletionGuardProvider =
    Provider<Future<WalletAccountDeletionBlockReason?> Function(String pubkey)>(
      (ref) {
        if (!kZapWalletCompiled) {
          return (_) async => null;
        }
        return (pubkey) async {
          final active = ref.read(_activeWalletsProvider)[pubkey];
          if (active != null &&
              active.isEnabled &&
              !active.currentSnapshot.isInitialized) {
            try {
              await active.refresh().timeout(const Duration(seconds: 2));
            } on Object {
              // Offline or relay timeout: fall back to local encrypted store.
            }
          }
          return evaluateWalletDeletionBlockReason(
            pubkey: pubkey,
            localStore: ref.read(walletLocalStoreProvider),
            repository: active,
          );
        };
      },
    );

/// Permanent-deletion cleanup port that drains any active wallet writer and
/// removes the local encrypted wallet blob and Keystore encryption key.
///
/// Invoked only on permanent account deletion (`deleteUserData: true`), never
/// on ordinary sign-out or account switch.
final walletAccountCleanupProvider =
    Provider<Future<void> Function(String pubkey)>((ref) {
      if (!kZapWalletCompiled) {
        return (_) async {};
      }
      return (pubkey) async {
        final activeWallets = ref.read(_activeWalletsProvider);
        final closingWallets = ref.read(_closingWalletsProvider);
        final active = activeWallets.remove(pubkey);
        if (active != null) {
          try {
            await active.clearLocalState();
          } finally {
            await active.dispose();
          }
        }
        final closing = closingWallets[pubkey];
        if (closing != null) {
          await closing;
        }
        await ref.read(walletLocalStoreProvider).delete(pubkey);
        ref.invalidate(walletHasLocalStateProvider(pubkey));
      };
    });

/// Account-scoped [WalletRepository].
///
/// Uses a compile-time `if (!kZapWalletCompiled)` branch so iOS, macOS, and
/// Play release builds tree-shake [CashuWalletRepository] and
/// [SecureWalletLocalStore] out completely.
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  if (!kZapWalletCompiled) {
    return const DisabledWalletRepository();
  }
  final accessMode = ref.watch(walletAccessModeProvider);
  if (accessMode == WalletAccessMode.disabled) {
    return const DisabledWalletRepository();
  }

  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final nostrClient = session.client;
  if (pubkey == null || nostrClient == null) {
    return const DisabledWalletRepository();
  }

  final localStore = ref.watch(walletLocalStoreProvider);
  final activeWallets = ref.read(_activeWalletsProvider);
  final closingWallets = ref.read(_closingWalletsProvider);

  final repository = CashuWalletRepository(
    accountPubkey: pubkey,
    signer: nostrClient.signer,
    nostrClient: nostrClient,
    localStore: localStore,
    previousSessionClosed: closingWallets[pubkey],
    isSessionActive: () =>
        ref.mounted &&
        ref.read(walletEnabledProvider) &&
        identical(ref.read(nostrSessionProvider).client, nostrClient) &&
        ref.read(authServiceProvider).currentPublicKeyHex == pubkey,
    canSendZaps: () => ref.mounted && ref.read(canSendZapsProvider),
    isSenderBlocked: (senderPubkey) =>
        ref.mounted &&
        ref.read(contentBlocklistRepositoryProvider).isBlocked(senderPubkey),
    config: _walletConfig(),
  );
  activeWallets[pubkey] = repository;

  if (accessMode == WalletAccessMode.full) {
    // Trigger idempotent zero-setup initialization once per authenticated
    // session (Decision D3 / D3a / D13).
    unawaited(
      repository
          .ensureInitialized()
          .then((result) {
            if (result.isReady) {
              return repository.refresh();
            }
            return result.snapshot;
          })
          .catchError((Object error) {
            Log.warning(
              'Wallet auto-init skipped (${error.runtimeType})',
              name: 'WalletProviders',
              category: LogCategory.system,
            );
            return WalletSnapshot.disabled;
          }),
    );
  } else {
    // Withdraw-only mode: never create a new wallet, and keep local proofs
    // spendable. walletReceiveEndpointPolicyProvider retracts the receive
    // endpoints (Lightning address + kind 10019); refresh here neither
    // collects payments nor registers the address in this mode.
    unawaited(
      repository.refresh().then<void>((_) {}).catchError((Object error) {
        Log.warning(
          'Withdraw-only wallet sync skipped (${error.runtimeType})',
          name: 'WalletProviders',
          category: LogCategory.system,
        );
      }),
    );
  }

  ref.onDispose(() {
    if (identical(activeWallets[pubkey], repository)) {
      activeWallets.remove(pubkey);
    }
    final closing = repository.dispose().catchError((Object error) {
      Log.warning(
        'Wallet disposal failed (${error.runtimeType})',
        name: 'WalletProviders',
        category: LogCategory.system,
      );
    });
    closingWallets[pubkey] = closing;
    unawaited(
      closing.whenComplete(() {
        closingWallets.removeWhere(
          (key, value) => key == pubkey && identical(value, closing),
        );
      }),
    );
  });
  return repository;
});

/// Live [WalletSnapshot] stream for UI slots (Settings tile, Wallet hub, Zap
/// sheet). Returns [WalletSnapshot.disabled] when disabled.
final walletSnapshotProvider = StreamProvider<WalletSnapshot>((ref) {
  if (!kZapWalletCompiled) {
    return Stream<WalletSnapshot>.value(WalletSnapshot.disabled);
  }
  final repository = ref.watch(walletRepositoryProvider);
  if (!repository.isEnabled) {
    return Stream<WalletSnapshot>.value(WalletSnapshot.disabled);
  }
  return _emitCurrentThenStream(repository);
});

Stream<WalletSnapshot> _emitCurrentThenStream(
  WalletRepository repository,
) async* {
  yield repository.currentSnapshot;
  yield* repository.snapshotStream;
}
