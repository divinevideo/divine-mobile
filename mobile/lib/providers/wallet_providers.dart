// ABOUTME: Riverpod DI providers wiring the Cashu wallet and Zap feature.
// ABOUTME: Enforces build gating, minor/enforcement withdraw-only mode, and deletion guards.

import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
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

/// Why permanent account deletion must warn before deleting signing keys.
enum WalletAccountDeletionBlockReason {
  /// The account still holds a non-zero ecash balance.
  hasBalance,

  /// A mint or Lightning payment is still settling in the local WAL.
  hasPendingRecovery,

  /// An exported Cashu bearer token has not yet been confirmed spent.
  hasPendingExport,

  /// An unexpired Lightning deposit invoice is still awaiting payment or claim.
  hasPendingDeposit,

  /// Local wallet storage exists but could not be read or decrypted.
  unreadableLocalWallet,
}

/// Wallet losses that the user needs to acknowledge before permanent deletion.
///
/// The primary [reason] selects the warning. Equality includes the other known
/// losses so that a new balance or payment also triggers another warning while
/// the same primary reason still applies.
class WalletAccountDeletionBlock extends Equatable {
  /// Creates a [WalletAccountDeletionBlock].
  const WalletAccountDeletionBlock({
    required this.reason,
    this.balanceSats = 0,
    this.pendingDepositSats = 0,
    this.pendingDeposits = 0,
    this.pendingOperations = 0,
    this.hasPendingExport = false,
    this.hasUncertainWallet = false,
  });

  /// Primary blocking reason.
  final WalletAccountDeletionBlockReason reason;

  /// Satoshi balance confirmed in the local store or live snapshot.
  final int balanceSats;

  /// Face value of saved, unreconciled deposit quotes.
  final int pendingDepositSats;

  /// Count of saved, unreconciled deposit quotes.
  final int pendingDeposits;

  /// Count of unsettled wallet operations.
  final int pendingOperations;

  /// Whether losing local state would discard a pending token export.
  final bool hasPendingExport;

  /// Whether the current balance of a known wallet could not be refreshed.
  final bool hasUncertainWallet;

  @override
  List<Object> get props => [
    reason,
    balanceSats,
    pendingDepositSats,
    pendingDeposits,
    pendingOperations,
    hasPendingExport,
    hasUncertainWallet,
  ];
}

/// Pure resolver for [walletAccessModeProvider], testable without enabling
/// [kZapWalletCompiled].
///
/// - Unauthenticated or unready Nostr session -> [WalletAccessMode.disabled].
/// - Confirmed protected minor -> [WalletAccessMode.withdrawOnly] if a local
///   wallet already exists on disk, else [WalletAccessMode.disabled].
/// - Unverified minor clearance (fail-closed) -> [WalletAccessMode.disabled].
/// - Confirmed enforced account -> [WalletAccessMode.withdrawOnly].
/// - Enforcement status not yet confirmed -> [WalletAccessMode.withdrawOnly]
///   if a local wallet exists on disk (no sending/deposits/sync until
///   confirmed), else [WalletAccessMode.disabled].
/// - Cleared adult with confirmed `noRestrictionReported` ->
///   [WalletAccessMode.full].
@visibleForTesting
WalletAccessMode resolveWalletAccessMode({
  required bool isAuthenticated,
  required bool isNostrSessionReady,
  required bool isProtectedMinor,
  required bool isProtectedMinorCleared,
  required bool hasLocalWallet,
  required bool isEnforcementCleared,
  required bool isAccountEnforced,
}) {
  if (!isAuthenticated || !isNostrSessionReady) {
    return WalletAccessMode.disabled;
  }
  if (isProtectedMinor) {
    return hasLocalWallet
        ? WalletAccessMode.withdrawOnly
        : WalletAccessMode.disabled;
  }
  if (!isProtectedMinorCleared) {
    return WalletAccessMode.disabled;
  }
  if (isAccountEnforced) {
    return WalletAccessMode.withdrawOnly;
  }
  if (!isEnforcementCleared) {
    return hasLocalWallet
        ? WalletAccessMode.withdrawOnly
        : WalletAccessMode.disabled;
  }
  return WalletAccessMode.full;
}

/// Pure resolver indicating whether public receiving endpoints (Lightning
/// address and NIP-61 kind `10019`) must be retracted for the current session.
///
/// Applies to every confirmed protected minor and every enforced account,
/// whether or not a local wallet file exists on this device.
@visibleForTesting
bool shouldRetractWalletReceiveEndpoints({
  required bool isAuthenticated,
  required bool isNostrSessionReady,
  required bool isProtectedMinor,
  required bool isAccountEnforced,
}) =>
    isAuthenticated &&
    isNostrSessionReady &&
    (isProtectedMinor || isAccountEnforced);

/// Evaluates whether [pubkey] has local or live wallet state that would be
/// permanently stranded if signing keys were deleted right now.
///
/// When an enabled [repository] is provided, refreshes it first (bounded to 2s)
/// so paid deposit invoices claim into balance and live balances are current.
@visibleForTesting
Future<WalletAccountDeletionBlock?> evaluateWalletDeletionBlock({
  required String pubkey,
  required WalletLocalStore localStore,
  WalletRepository? repository,
  DateTime Function()? clock,
}) async {
  var refreshIncomplete = false;
  if (repository != null && repository.isEnabled) {
    try {
      await repository.refresh().timeout(const Duration(seconds: 2));
    } on Object {
      refreshIncomplete = true;
    }
  }

  WalletLocalState? local;
  var unreadable = false;
  try {
    local = await localStore.read(pubkey);
  } on Object {
    unreadable = true;
  }

  final hasPendingExport =
      (local?.pendingExportedToken?.trim().isNotEmpty ?? false) ||
      (repository?.pendingExportedToken?.trim().isNotEmpty ?? false);
  final pendingOperations = math.max(
    local?.pendingOperations.length ?? 0,
    repository?.currentSnapshot.unsettledOperationCount ?? 0,
  );
  final savedDeposits = local?.activeDepositQuotes ?? const <DepositQuote>[];
  final nowSec = (clock ?? DateTime.now)().millisecondsSinceEpoch ~/ 1000;
  final hasUnexpiredDeposit = savedDeposits.any(
    (quote) => quote.expiresAt == null || quote.expiresAt! > nowSec,
  );
  final balanceSats = math.max(
    local?.proofsByBucket.values
            .expand((proofs) => proofs)
            .fold<int>(0, (sum, proof) => sum + proof.amount) ??
        0,
    repository?.currentSnapshot.totalSats ?? 0,
  );

  final hasUncertainWallet =
      refreshIncomplete &&
      (local?.walletPrivkeyHex != null ||
          (repository?.currentSnapshot.isInitialized ?? false));
  final reasons = [
    if (unreadable) WalletAccountDeletionBlockReason.unreadableLocalWallet,
    if (hasPendingExport) WalletAccountDeletionBlockReason.hasPendingExport,
    if (pendingOperations > 0)
      WalletAccountDeletionBlockReason.hasPendingRecovery,
    if (hasUnexpiredDeposit) WalletAccountDeletionBlockReason.hasPendingDeposit,
    // Expiry prevents new payments, but the mint may still owe a paid quote.
    if (savedDeposits.isNotEmpty && !hasUnexpiredDeposit)
      WalletAccountDeletionBlockReason.hasPendingRecovery,
    if (balanceSats > 0) WalletAccountDeletionBlockReason.hasBalance,
    if (hasUncertainWallet) WalletAccountDeletionBlockReason.hasPendingRecovery,
  ];
  final reason = reasons.firstOrNull;
  if (reason == null) return null;

  return WalletAccountDeletionBlock(
    reason: reason,
    balanceSats: balanceSats,
    pendingDepositSats: savedDeposits.fold<int>(
      0,
      (sum, quote) => sum + quote.amountSats,
    ),
    pendingDeposits: savedDeposits.length,
    pendingOperations: pendingOperations,
    hasPendingExport: hasPendingExport,
    hasUncertainWallet: hasUncertainWallet,
  );
}

/// Drains any active or closing wallet repository for [pubkey] and wipes the
/// encrypted wallet blob and Keystore key on permanent account deletion.
@visibleForTesting
Future<void> performWalletAccountCleanup({
  required String pubkey,
  required WalletLocalStore localStore,
  required Map<String, WalletRepository> activeWallets,
  required Map<String, Future<void>> closingWallets,
}) async {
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
  await localStore.delete(pubkey);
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

/// Tracks `(pubkey -> nostrClient)` pairs whose receive endpoints have already
/// been retracted during the current session.
final _retractedReceiveSessionsProvider = Provider<Map<String, Object>>(
  (ref) => {},
);

/// Whether the current authenticated session must retract public receiving
/// endpoints (Lightning address and NIP-61 kind `10019`).
final _walletShouldRetractProvider = Provider<bool>((ref) {
  if (!kZapWalletCompiled) return false;
  final isAuthenticated =
      ref.watch(currentAuthStateProvider) == AuthState.authenticated;
  final session = ref.watch(nostrSessionProvider);
  final isNostrSessionReady =
      session.isReadyForActiveClient &&
      session.pubkey != null &&
      session.pubkey == ref.watch(activeEnforcementPubkeyProvider);
  return shouldRetractWalletReceiveEndpoints(
    isAuthenticated: isAuthenticated,
    isNostrSessionReady: isNostrSessionReady,
    isProtectedMinor: ref.watch(isProtectedMinorProvider),
    isAccountEnforced: ref.watch(isAccountEnforcedProvider),
  );
});

/// Effective wallet access mode for the current session.
final walletAccessModeProvider = Provider<WalletAccessMode>((ref) {
  if (!kZapWalletCompiled) return WalletAccessMode.disabled;
  final isAuthenticated =
      ref.watch(currentAuthStateProvider) == AuthState.authenticated;
  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final nostrClient = session.client;
  final isNostrSessionReady =
      session.isReadyForActiveClient &&
      pubkey != null &&
      pubkey == ref.watch(activeEnforcementPubkeyProvider);

  final isProtectedMinor = ref.watch(isProtectedMinorProvider);
  final isProtectedMinorCleared = ref.watch(protectedMinorClearanceProvider);
  final hasLocalWallet =
      pubkey != null &&
      (ref.watch(walletHasLocalStateProvider(pubkey)).value ?? false);
  final isAccountEnforced = ref.watch(isAccountEnforcedProvider);
  final isEnforcementCleared = ref.watch(isAccountEnforcementClearedProvider);
  final shouldRetract = ref.watch(_walletShouldRetractProvider);

  final mode = resolveWalletAccessMode(
    isAuthenticated: isAuthenticated,
    isNostrSessionReady: isNostrSessionReady,
    isProtectedMinor: isProtectedMinor,
    isProtectedMinorCleared: isProtectedMinorCleared,
    hasLocalWallet: hasLocalWallet,
    isEnforcementCleared: isEnforcementCleared,
    isAccountEnforced: isAccountEnforced,
  );

  if (mode == WalletAccessMode.full && pubkey != null) {
    // Allow future retraction if enforcement or minor status is applied later.
    ref.read(_retractedReceiveSessionsProvider).remove(pubkey);
  } else if (shouldRetract && pubkey != null && nostrClient != null) {
    // Retract previously published receive endpoints even when no screen is
    // watching [walletRepositoryProvider] (e.g., feed-only session or a
    // confirmed protected minor on a fresh install with no local wallet file).
    // Defer to a microtask so any watching [walletRepositoryProvider] claims
    // retraction on its live repository first.
    unawaited(
      Future<void>.microtask(() {
        if (!ref.mounted) return;
        _scheduleBackgroundEndpointRetractionIfNeeded(
          ref,
          pubkey: pubkey,
          nostrClient: nostrClient,
        );
      }),
    );
  }
  return mode;
});

void _scheduleBackgroundEndpointRetractionIfNeeded(
  Ref ref, {
  required String pubkey,
  required NostrClient nostrClient,
}) {
  final retractedSessions = ref.read(_retractedReceiveSessionsProvider);
  if (identical(retractedSessions[pubkey], nostrClient)) return;
  if (ref.read(_activeWalletsProvider)[pubkey] != null) return;
  retractedSessions[pubkey] = nostrClient;

  final localStore = ref.read(walletLocalStoreProvider);
  final closingWallets = ref.read(_closingWalletsProvider);
  final authService = ref.read(authServiceProvider);

  final tempRepo = CashuWalletRepository(
    accountPubkey: pubkey,
    signer: nostrClient.signer,
    nostrClient: nostrClient,
    localStore: localStore,
    previousSessionClosed: closingWallets[pubkey],
    isSessionActive: () => authService.currentPublicKeyHex == pubkey,
    canSendZaps: () => false,
    config: CashuWalletConfig(
      defaultMintUrl: configuredZapDefaultMintUrl(),
      lightningAddressApiBaseUrl: configuredZapLightningAddressApiBaseUrl(),
    ),
  );
  final task = Future<void>(() async {
    try {
      await tempRepo.retractReceiveEndpoints();
    } on Object catch (error) {
      Log.warning(
        'Background wallet endpoint retraction skipped (${error.runtimeType})',
        name: 'WalletProviders',
        category: LogCategory.system,
      );
    } finally {
      await tempRepo.dispose();
    }
  });
  closingWallets[pubkey] = task;
  unawaited(
    task.whenComplete(() {
      closingWallets.removeWhere(
        (key, value) => key == pubkey && identical(value, task),
      );
    }),
  );
}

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
/// Returns a non-null [WalletAccountDeletionBlock] when deleting signing keys
/// now would strand ecash funds, an unreconciled deposit, or an unsettled
/// payment.
final walletAccountDeletionGuardProvider =
    Provider<Future<WalletAccountDeletionBlock?> Function(String pubkey)>(
      (ref) {
        if (!kZapWalletCompiled) {
          return (_) async => null;
        }
        return (pubkey) => evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: ref.read(walletLocalStoreProvider),
          repository: ref.read(_activeWalletsProvider)[pubkey],
        );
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
        await performWalletAccountCleanup(
          pubkey: pubkey,
          localStore: ref.read(walletLocalStoreProvider),
          activeWallets: ref.read(_activeWalletsProvider),
          closingWallets: ref.read(_closingWalletsProvider),
        );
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
  final shouldRetract = ref.watch(_walletShouldRetractProvider);

  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final nostrClient = session.client;
  if (pubkey == null || nostrClient == null) {
    return const DisabledWalletRepository();
  }

  final localStore = ref.watch(walletLocalStoreProvider);
  final activeWallets = ref.read(_activeWalletsProvider);
  final closingWallets = ref.read(_closingWalletsProvider);
  final retractedSessions = ref.read(_retractedReceiveSessionsProvider);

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
    config: CashuWalletConfig(
      defaultMintUrl: configuredZapDefaultMintUrl(),
      lightningAddressApiBaseUrl: configuredZapLightningAddressApiBaseUrl(),
      nutzapsEnabled: configuredZapNutzapsEnabled(),
    ),
  );
  activeWallets[pubkey] = repository;

  if (accessMode == WalletAccessMode.full) {
    // Allow future retraction if enforcement or minor status is applied later.
    retractedSessions.remove(pubkey);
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
    // Withdraw-only mode: never create a new wallet. Whenever the account is
    // confirmed enforced or a marked protected minor, retract public receive
    // endpoints (Lightning address + kind 10019) while keeping local proofs
    // spendable for withdrawal.
    final needsRetraction =
        shouldRetract && !identical(retractedSessions[pubkey], nostrClient);
    if (needsRetraction) {
      retractedSessions[pubkey] = nostrClient;
    }
    unawaited(
      Future<void>(() async {
        if (needsRetraction) {
          await repository.retractReceiveEndpoints();
        }
        await repository.refresh();
      }).catchError((Object error) {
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
