// ABOUTME: Riverpod DI providers wiring the Cashu wallet and Zap feature.
// ABOUTME: Enforces build gating, minor/enforcement withdraw-only mode, and deletion guards.

import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event;
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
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
    this.otherBalances = const {},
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

  /// Balance by unit for wallet proofs denominated in anything other than sats.
  final Map<String, int> otherBalances;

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
    otherBalances,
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
  final localByUnit = _balanceByUnit(local?.balances ?? const []);
  final liveByUnit = _balanceByUnit(
    repository?.currentSnapshot.balances ?? const [],
  );
  final balanceSats = math.max(localByUnit['sat'] ?? 0, liveByUnit['sat'] ?? 0);
  final otherBalances = Map<String, int>.unmodifiable({
    for (final unit in {...localByUnit.keys, ...liveByUnit.keys})
      if (unit != 'sat')
        unit: math.max(localByUnit[unit] ?? 0, liveByUnit[unit] ?? 0),
  });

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
    if (balanceSats > 0 || otherBalances.isNotEmpty)
      WalletAccountDeletionBlockReason.hasBalance,
    if (hasUncertainWallet) WalletAccountDeletionBlockReason.hasPendingRecovery,
  ];
  final reason = reasons.firstOrNull;
  if (reason == null) return null;

  return WalletAccountDeletionBlock(
    reason: reason,
    balanceSats: balanceSats,
    otherBalances: otherBalances,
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

Map<String, int> _balanceByUnit(List<WalletUnitBalance> balances) {
  final totals = <String, int>{};
  for (final balance in balances) {
    if (balance.amount > 0) {
      totals.update(
        balance.unit,
        (amount) => amount + balance.amount,
        ifAbsent: () => balance.amount,
      );
    }
  }
  return totals;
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
    FutureProvider.autoDispose.family<bool, String>((ref, pubkey) async {
      if (!kZapWalletCompiled) return false;
      return ref.watch(walletLocalStoreProvider).hasLocalWallet(pubkey);
    });

/// Effective wallet access mode for the current session.
final walletAccessModeProvider = Provider<WalletAccessMode>((ref) {
  if (!kZapWalletCompiled) return WalletAccessMode.disabled;
  final isAuthenticated =
      ref.watch(currentAuthStateProvider) == AuthState.authenticated;
  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final ready =
      isAuthenticated &&
      session.isReadyForActiveClient &&
      pubkey != null &&
      pubkey == ref.watch(activeEnforcementPubkeyProvider);
  if (!ready) return WalletAccessMode.disabled;

  final isProtectedMinor = ref.watch(isProtectedMinorProvider);
  final isProtectedMinorCleared = ref.watch(protectedMinorClearanceProvider);
  final isAccountEnforced = ref.watch(isAccountEnforcedProvider);
  final isEnforcementCleared = ref.watch(isAccountEnforcementClearedProvider);
  // Read the file only when its presence affects the result. In full mode an
  // account can create its first wallet after this provider has already run.
  final needsLocalWallet =
      isProtectedMinor ||
      (isProtectedMinorCleared && !isAccountEnforced && !isEnforcementCleared);
  final hasLocalWallet =
      needsLocalWallet &&
      (ref.watch(walletHasLocalStateProvider(pubkey)).value ?? false);

  return resolveWalletAccessMode(
    isAuthenticated: isAuthenticated,
    isNostrSessionReady: ready,
    isProtectedMinor: isProtectedMinor,
    isProtectedMinorCleared: isProtectedMinorCleared,
    hasLocalWallet: hasLocalWallet,
    isEnforcementCleared: isEnforcementCleared,
    isAccountEnforced: isAccountEnforced,
  );
});

// UI simulations must not authorize a signed retraction. Use this same
// decision for start, retry, pending UI and every in-flight liveness check.
final Provider<bool> _receiveRetractionRequiredProvider =
    Provider.autoDispose<bool>((ref) {
      final minor = ref.watch(protectedMinorRetractionProvider);
      final enforced = ref.watch(isAccountEnforcedProvider);
      final preview =
          kDebugMode &&
          ref.watch(accountEnforcementDevOverrideProvider) != null;
      return shouldRetractWalletReceiveEndpoints(
        isAuthenticated: true,
        isNostrSessionReady: true,
        isProtectedMinor: minor,
        isAccountEnforced: enforced && !preview,
      );
    });

class _RetractionAttempt {
  _RetractionAttempt({
    required this.client,
    required this.interactive,
    required this.canPrompt,
  });

  final NostrClient client;
  final bool interactive;
  final bool Function() canPrompt;
  Future<void>? task;
  bool completed = false;
  bool failed = false;
  bool cancelled = false;

  void cancel() => cancelled = true;
}

class _ForegroundRetractionEpoch {
  _ForegroundRetractionEpoch({required this.isInForeground});

  int epoch = 0;
  bool active = true;
  bool isInForeground;

  void updateForeground(bool value) {
    isInForeground = value;
    if (!value) {
      epoch++;
    }
  }

  void dispose() {
    active = false;
    isInForeground = false;
    epoch++;
  }
}

final _foregroundRetractionEpochProvider = Provider<_ForegroundRetractionEpoch>(
  (ref) {
    final tracker = _ForegroundRetractionEpoch(
      isInForeground: ref.read(isAppInForegroundProvider),
    );
    // A background/resume pair can arrive before the next frame. Listen
    // directly to the lifecycle notifier so a derived provider cannot
    // coalesce the two transitions and retain permission to prompt.
    final grant = ref.read(_interactiveReceiveRetractionGrantProvider);
    final subscription = ref.container.listen<bool>(appForegroundProvider, (
      _,
      isInForeground,
    ) {
      tracker.updateForeground(isInForeground);
      if (!isInForeground) {
        grant.clearIfDifferent(null);
        // The status retry may still be waiting for its first rebuild.
        grant.lastHandledRetryNonce = ref
            .read(interactiveAccountEnforcementRetryProvider)
            .nonce;
      }
    });
    ref.onDispose(subscription.close);
    ref.onDispose(tracker.dispose);
    return tracker;
  },
);

class _RetractionRegistry {
  _RetractionRegistry(this._ref);

  final Ref _ref;
  final Map<String, _RetractionAttempt> attempts = {};

  bool isSessionRetractionActive(String pubkey, NostrClient client) {
    if (!_ref.mounted) return false;
    if (_ref.read(currentAuthStateProvider) != AuthState.authenticated) {
      return false;
    }
    final session = _ref.read(nostrSessionProvider);
    if (session.pubkey != pubkey ||
        !identical(session.client, client) ||
        !session.isReadyForActiveClient) {
      return false;
    }
    if (_ref.read(activeEnforcementPubkeyProvider) != pubkey) {
      return false;
    }
    return _ref.read(_receiveRetractionRequiredProvider);
  }

  bool isLiveFor(
    String pubkey,
    NostrClient client,
    _RetractionAttempt attempt,
  ) {
    if (attempt.cancelled) return false;
    if (!identical(attempts[pubkey], attempt)) return false;
    return isSessionRetractionActive(pubkey, client);
  }

  void dispose() {
    for (final attempt in attempts.values) {
      attempt.cancel();
    }
    attempts.clear();
  }
}

/// A pending or completed retraction for the signer-backed session.
final _receiveRetractionsProvider = Provider<_RetractionRegistry>((ref) {
  final registry = _RetractionRegistry(ref);
  ref.onDispose(registry.dispose);
  return registry;
});

class _InteractiveReceiveRetractionGrant {
  String? pubkey;
  int lastHandledRetryNonce = 0;

  void grant(String targetPubkey) => pubkey = targetPubkey;

  bool consume(String targetPubkey) {
    final allowed = pubkey == targetPubkey;
    if (allowed) pubkey = null;
    return allowed;
  }

  void clearIfDifferent(String? currentPubkey) {
    if (pubkey != currentPubkey) pubkey = null;
  }
}

final _interactiveReceiveRetractionGrantProvider =
    Provider<_InteractiveReceiveRetractionGrant>(
      (ref) => _InteractiveReceiveRetractionGrant(),
    );

class _InteractiveReceiveRetractionNonce extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final _interactiveReceiveRetractionNonceProvider =
    NotifierProvider<_InteractiveReceiveRetractionNonce, int>(
      _InteractiveReceiveRetractionNonce.new,
    );

class _ReceiveRetractionStatusRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final _receiveRetractionStatusRevisionProvider =
    NotifierProvider<_ReceiveRetractionStatusRevision, int>(
      _ReceiveRetractionStatusRevision.new,
    );

final _incompleteReceiveRetractionsProvider =
    Provider<Map<String, NostrClient>>((ref) => {});

/// Whether a Cashu wallet receive-endpoint retraction is currently incomplete
/// for the signed-in session and can be retried interactively by the user.
final walletReceiveEndpointRetractionPendingProvider = Provider<bool>((ref) {
  if (!kZapWalletCompiled) return false;
  ref.watch(_receiveRetractionStatusRevisionProvider);
  final incomplete = ref.read(_incompleteReceiveRetractionsProvider);
  if (incomplete.isEmpty) return false;
  final pubkey = ref.watch(activeEnforcementPubkeyProvider);
  if (pubkey == null || !incomplete.containsKey(pubkey)) return false;
  final auth = ref.watch(currentAuthStateProvider);
  final session = ref.watch(nostrSessionProvider);
  final client = session.client;
  if (auth != AuthState.authenticated ||
      session.pubkey != pubkey ||
      client == null ||
      !session.isReadyForActiveClient) {
    return false;
  }
  final shouldRetract = ref.watch(_receiveRetractionRequiredProvider);
  if (!shouldRetract) return false;
  return identical(incomplete[pubkey], client);
});

/// Explicitly retries pending wallet receive-endpoint retraction with
/// user-approved interactive signer prompts (for NIP-46 / Amber accounts).
///
/// Background retraction attempts stay silent and never prompt. Calling this
/// from an explicit user action (such as refreshing a withdraw-only wallet)
/// grants one interactive retraction attempt for the active account.
void retryWalletReceiveEndpointRetractionInteractively(
  ProviderContainer container,
) {
  if (!kZapWalletCompiled) return;
  if (container.read(currentAuthStateProvider) != AuthState.authenticated) {
    return;
  }
  final session = container.read(nostrSessionProvider);
  final pubkey = session.pubkey;
  if (pubkey == null ||
      !session.isReadyForActiveClient ||
      pubkey != container.read(activeEnforcementPubkeyProvider)) {
    return;
  }
  final shouldRetract = container.read(_receiveRetractionRequiredProvider);
  if (!shouldRetract) return;
  container.read(_interactiveReceiveRetractionGrantProvider).grant(pubkey);
  container.read(_interactiveReceiveRetractionNonceProvider.notifier).bump();
}

/// Runs on the signed-in app session even before a wallet screen is opened.
final walletReceiveEndpointRetractionProvider = Provider<void>((ref) {
  if (!kZapWalletCompiled) return;
  final auth = ref.watch(currentAuthStateProvider);
  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final client = session.client;
  final foregroundEpoch = ref.read(_foregroundRetractionEpochProvider);
  final grant = ref.read(_interactiveReceiveRetractionGrantProvider);
  final statusRetry = ref.watch(interactiveAccountEnforcementRetryProvider);
  ref.watch(_interactiveReceiveRetractionNonceProvider);
  final isNewStatusRetry = statusRetry.nonce > grant.lastHandledRetryNonce;
  if (isNewStatusRetry) {
    grant.lastHandledRetryNonce = statusRetry.nonce;
  }
  final retractionRegistry = ref.read(_receiveRetractionsProvider);
  final retractions = retractionRegistry.attempts;
  if (auth != AuthState.authenticated || pubkey == null || client == null) {
    for (final attempt in retractions.values) {
      attempt.cancel();
    }
    retractions.clear();
    ref.read(_retractedLightningAddressesProvider).clear();
    ref.read(_incompleteReceiveRetractionsProvider).clear();
    grant.clearIfDifferent(null);
    return;
  }
  grant.clearIfDifferent(pubkey);
  final retractedLightning = ref.read(_retractedLightningAddressesProvider);
  final incomplete = ref.read(_incompleteReceiveRetractionsProvider);
  final normalizedPubkey = pubkey.toLowerCase();
  retractions.removeWhere((key, entry) {
    final stale = key != pubkey || !identical(entry.client, client);
    if (stale) entry.cancel();
    return stale;
  });
  retractedLightning.removeWhere(
    (key, entryClient) =>
        key != normalizedPubkey || !identical(entryClient, client),
  );
  incomplete.removeWhere(
    (key, entryClient) => key != pubkey || !identical(entryClient, client),
  );
  final enforcementPubkey = ref.watch(activeEnforcementPubkeyProvider);
  if (!session.isReadyForActiveClient || pubkey != enforcementPubkey) {
    retractions.remove(pubkey)?.cancel();
    grant.clearIfDifferent(null);
    return;
  }
  if (isNewStatusRetry && statusRetry.pubkey == pubkey) {
    grant.grant(pubkey);
  }

  final shouldRetract = ref.watch(_receiveRetractionRequiredProvider);
  final isInForeground = ref.watch(isAppInForegroundProvider);
  if (!shouldRetract) {
    retractions.remove(pubkey)?.cancel();
    retractedLightning.remove(normalizedPubkey);
    incomplete.remove(pubkey);
    final statusLoading = ref.watch(
      accountEnforcementStatusProvider.select((status) => status.isLoading),
    );
    if (!statusLoading || !isInForeground) {
      grant.clearIfDifferent(null);
    }
    return;
  }
  foregroundEpoch.updateForeground(isInForeground);
  if (!isInForeground) {
    grant.clearIfDifferent(null);
    return;
  }

  final initialAllowInteractive = grant.consume(pubkey);
  final attemptEpoch = foregroundEpoch.epoch;
  Timer? retry;
  ref.onDispose(() {
    retry?.cancel();
  });
  bool canPromptInSession() =>
      foregroundEpoch.active &&
      foregroundEpoch.isInForeground &&
      foregroundEpoch.epoch == attemptEpoch;
  Future<void> retract({required bool allowInteractiveSigner}) async {
    if (!ref.mounted) return;
    _RetractionAttempt? attempt;
    try {
      final existing = retractions[pubkey];
      if (identical(existing?.client, client) &&
          (existing!.completed ||
              !allowInteractiveSigner ||
              (existing.interactive && existing.canPrompt()))) {
        attempt = existing;
      } else {
        existing?.cancel();
        final canPrompt = allowInteractiveSigner
            ? canPromptInSession
            : () => false;
        final created = _RetractionAttempt(
          client: client,
          interactive: allowInteractiveSigner,
          canPrompt: canPrompt,
        );
        attempt = created;
        retractions[pubkey] = created;
        bool isAttemptLive() =>
            retractionRegistry.isLiveFor(pubkey, client, created);
        created.task = _retractWalletReceiveEndpoints(
          ref,
          pubkey,
          client,
          allowInteractiveSigner: allowInteractiveSigner,
          canUseInteractiveSigner: canPrompt,
          isRetractionActive: isAttemptLive,
          isLightningAddressRetracted: () =>
              identical(retractedLightning[normalizedPubkey], client),
          onLightningAddressRetracted: () {
            if (isAttemptLive()) {
              retractedLightning[normalizedPubkey] = client;
            }
          },
        );
      }
      await attempt.task;
      final stillLive = retractionRegistry.isLiveFor(pubkey, client, attempt);
      if (stillLive) {
        attempt.completed = true;
        incomplete.remove(pubkey);
      }
      if (ref.mounted && stillLive) {
        ref.read(_receiveRetractionStatusRevisionProvider.notifier).bump();
      }
    } on Object catch (error) {
      final stillLive =
          attempt != null &&
          retractionRegistry.isLiveFor(pubkey, client, attempt);
      if (stillLive) {
        attempt.failed = true;
        retractions.remove(pubkey);
        incomplete[pubkey] = client;
      } else if (attempt != null && identical(retractions[pubkey], attempt)) {
        retractions.remove(pubkey);
      }
      if (!ref.mounted) return;
      // When an unmounted prior build's catch runs first (FIFO) and removes
      // the shared attempt from [retractions], the mounted build that joined
      // it still owns notifying pending listeners and scheduling the retry.
      final failedForCurrentSession =
          stillLive ||
          (attempt != null &&
              attempt.failed &&
              !attempt.cancelled &&
              retractions[pubkey] == null &&
              identical(incomplete[pubkey], client) &&
              retractionRegistry.isSessionRetractionActive(pubkey, client));
      if (!failedForCurrentSession) return;
      ref.read(_receiveRetractionStatusRevisionProvider.notifier).bump();
      Log.warning(
        'Wallet endpoint retraction incomplete (${error.runtimeType})',
        name: 'WalletProviders',
        category: LogCategory.system,
      );
      // Allow temporarily unavailable servers and relays to recover before
      // trying again. Background timer retries stay non-interactive so they
      // never pop up unsolicited signer prompts.
      retry?.cancel();
      retry = Timer(
        const Duration(minutes: 2),
        () => unawaited(retract(allowInteractiveSigner: false)),
      );
    }
  }

  // Let wallet repository listeners process the new access mode before starting
  // a retraction, so it can join the current repository's serialized queue.
  unawaited(
    Future<void>.microtask(
      () => retract(allowInteractiveSigner: initialAllowInteractive),
    ),
  );
});

Future<Event?> _signRetractionWithoutInteraction(
  AuthService authService,
  Event event,
) async {
  final identity = authService.currentIdentity;
  if (identity == null || identity.pubkey != event.pubkey) return null;
  return identity.signEventWithoutUserInteraction(event);
}

Future<void> _retractWalletReceiveEndpoints(
  Ref ref,
  String pubkey,
  NostrClient client, {
  bool allowInteractiveSigner = false,
  bool Function()? canUseInteractiveSigner,
  bool Function()? isRetractionActive,
  bool Function()? isLightningAddressRetracted,
  void Function()? onLightningAddressRetracted,
}) {
  final active = ref.read(_activeWalletsProvider)[pubkey];
  if (active != null && active.isEnabled) {
    return active.retractReceiveEndpoints(
      allowInteractiveSigner: allowInteractiveSigner,
      canUseInteractiveSigner: canUseInteractiveSigner,
      isRetractionActive: isRetractionActive,
      isLightningAddressRetracted: isLightningAddressRetracted,
      onLightningAddressRetracted: onLightningAddressRetracted,
    );
  }

  final closingWallets = ref.read(_closingWalletsProvider);
  final pendingRetractions = ref.read(_pendingNutzapRetractionsProvider);
  final normalizedPubkey = pubkey.toLowerCase();
  final authService = ref.read(authServiceProvider);
  final repository = CashuWalletRepository(
    accountPubkey: pubkey,
    signer: client.signer,
    nostrClient: client,
    localStore: ref.read(walletLocalStoreProvider),
    lightningAddressClient: ref
        .read(walletLightningAddressClientFactoryProvider)
        ?.call(pubkey, client),
    previousSessionClosed: closingWallets[pubkey],
    isSessionActive: () =>
        authService.currentPublicKeyHex == pubkey &&
        (isRetractionActive?.call() ?? true),
    canSendZaps: () => false,
    signRetractionEvent: (event) =>
        _signRetractionWithoutInteraction(authService, event),
    readPendingNutzapRetractionAt: () => pendingRetractions[normalizedPubkey],
    writePendingNutzapRetractionAt: (createdAt) {
      if (createdAt == null) {
        pendingRetractions.remove(normalizedPubkey);
      } else {
        pendingRetractions[normalizedPubkey] = createdAt;
      }
    },
    config: CashuWalletConfig(
      defaultMintUrl: configuredZapDefaultMintUrl(),
      lightningAddressApiBaseUrl: configuredZapLightningAddressApiBaseUrl(),
    ),
  );
  final task = repository
      .retractReceiveEndpoints(
        allowInteractiveSigner: allowInteractiveSigner,
        canUseInteractiveSigner: canUseInteractiveSigner,
        isLightningAddressRetracted: isLightningAddressRetracted,
        onLightningAddressRetracted: onLightningAddressRetracted,
      )
      .whenComplete(repository.dispose);
  // Cleanup and replacement repositories wait for the writer to drain even
  // when the retraction itself failed and needs a retry.
  final closing = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
  closingWallets[pubkey] = closing;
  unawaited(
    closing.whenComplete(() {
      closingWallets.removeWhere(
        (key, value) => key == pubkey && identical(value, closing),
      );
    }),
  );
  return task;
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

final _pendingNutzapRetractionsProvider = Provider<Map<String, int>>(
  (ref) => {},
);

final _retractedLightningAddressesProvider = Provider<Map<String, NostrClient>>(
  (ref) => {},
);

/// Optional factory override for injecting a custom [LightningAddressClient]
/// in tests without compile-time `--dart-define` flags.
@visibleForTesting
final walletLightningAddressClientFactoryProvider =
    Provider<
      LightningAddressClient? Function(String pubkey, NostrClient client)?
    >((ref) => null);

/// Guard invoked by the account deletion flow before destructive confirmation.
///
/// Returns a non-null [WalletAccountDeletionBlock] when deleting signing keys
/// now would strand ecash funds, an unreconciled deposit, or an unsettled
/// payment.
final walletAccountDeletionGuardProvider =
    Provider<Future<WalletAccountDeletionBlock?> Function(String pubkey)>((
      ref,
    ) {
      if (!kZapWalletCompiled) {
        return (_) async => null;
      }
      return (pubkey) => evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: ref.read(walletLocalStoreProvider),
        repository: ref.read(_activeWalletsProvider)[pubkey],
      );
    });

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
        ref.read(_receiveRetractionsProvider).attempts.remove(pubkey)?.cancel();
        final removedIncomplete =
            ref.read(_incompleteReceiveRetractionsProvider).remove(pubkey) !=
            null;
        if (removedIncomplete && ref.mounted) {
          ref.read(_receiveRetractionStatusRevisionProvider.notifier).bump();
        }
        await performWalletAccountCleanup(
          pubkey: pubkey,
          localStore: ref.read(walletLocalStoreProvider),
          activeWallets: ref.read(_activeWalletsProvider),
          closingWallets: ref.read(_closingWalletsProvider),
        );
        ref
            .read(_pendingNutzapRetractionsProvider)
            .remove(pubkey.toLowerCase());
        ref
            .read(_retractedLightningAddressesProvider)
            .remove(pubkey.toLowerCase());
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
  final pendingRetractions = ref.read(_pendingNutzapRetractionsProvider);
  final normalizedPubkey = pubkey.toLowerCase();

  final repository = CashuWalletRepository(
    accountPubkey: pubkey,
    signer: nostrClient.signer,
    nostrClient: nostrClient,
    localStore: localStore,
    lightningAddressClient: ref
        .read(walletLightningAddressClientFactoryProvider)
        ?.call(pubkey, nostrClient),
    previousSessionClosed: closingWallets[pubkey],
    readPendingNutzapRetractionAt: () => pendingRetractions[normalizedPubkey],
    writePendingNutzapRetractionAt: (createdAt) {
      if (createdAt == null) {
        pendingRetractions.remove(normalizedPubkey);
      } else {
        pendingRetractions[normalizedPubkey] = createdAt;
      }
    },
    isSessionActive: () =>
        ref.mounted &&
        ref.read(walletEnabledProvider) &&
        identical(ref.read(nostrSessionProvider).client, nostrClient) &&
        ref.read(authServiceProvider).currentPublicKeyHex == pubkey,
    canSendZaps: () => ref.mounted && ref.read(canSendZapsProvider),
    signRetractionEvent: (event) => ref.mounted
        ? _signRetractionWithoutInteraction(
            ref.read(authServiceProvider),
            event,
          )
        : Future.value(),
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
    // Trigger idempotent zero-setup initialization once per authenticated
    // session (Decision D3 / D3a / D13).
    unawaited(
      repository
          .ensureInitialized()
          .then((result) {
            if (result.isReady) {
              if (ref.mounted) {
                ref.invalidate(walletHasLocalStateProvider(pubkey));
              }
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
    // Withdraw-only access loads existing funds without creating a wallet.
    unawaited(
      repository.refresh().then<void>(
        (_) {},
        onError: (Object error, StackTrace _) {
          Log.warning(
            'Withdraw-only wallet sync skipped (${error.runtimeType})',
            name: 'WalletProviders',
            category: LogCategory.system,
          );
        },
      ),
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
