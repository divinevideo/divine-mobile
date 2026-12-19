// ABOUTME: Riverpod infrastructure exposing Funnelcake enforcement status for the active account.
// ABOUTME: Retains only confirmed restrictions so unavailable refreshes cannot erase warnings.

import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:openvine/models/account_enforcement_status.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/repositories/account_enforcement_repository.dart';
import 'package:openvine/services/account_status_api_client.dart';
import 'package:openvine/services/auth_service.dart';

final ProviderFamily<AccountStatusApiClient, bool>
_accountStatusClientProvider = Provider.family<AccountStatusApiClient, bool>((
  ref,
  interactive,
) {
  final nip98 = ref.watch(nip98AuthServiceProvider);
  final client = AccountStatusApiClient(
    baseUri: Uri.parse(ref.watch(currentEnvironmentProvider).apiBaseUrl),
    httpClient: ref.watch(instrumentedHttpClientFactoryProvider)(),
    authHeaderProvider: ({required url, required method}) async {
      final token = await nip98.createAuthToken(
        url: url,
        method: method,
        allowUserInteraction: interactive,
      );
      return token?.authorizationHeader;
    },
  );
  ref.onDispose(client.dispose);
  return client;
});

final accountStatusApiClientProvider = Provider<AccountStatusApiClient>(
  (ref) => ref.watch(_accountStatusClientProvider(false)),
);

class _InteractiveStatusRetry {
  static const Duration _settledAdoptionWindow = Duration(seconds: 2);

  String? owner;
  String? inFlightPubkey;
  AccountStatusApiClient? inFlightClient;
  Future<AccountEnforcementStatus>? inFlightFetch;
  String? settledPubkey;
  AccountStatusApiClient? settledClient;
  AccountEnforcementStatus? settledStatus;
  Stopwatch? _settledElapsed;

  bool consume(String pubkey) {
    final interactive = owner == pubkey;
    owner = null;
    return interactive;
  }

  void clearInFlight() {
    inFlightPubkey = null;
    inFlightClient = null;
    inFlightFetch = null;
  }

  void clearSettled() {
    settledPubkey = null;
    settledClient = null;
    settledStatus = null;
    _settledElapsed = null;
  }

  void recordSettled({
    required String pubkey,
    required AccountStatusApiClient client,
    required AccountEnforcementStatus status,
  }) {
    settledPubkey = pubkey;
    settledClient = client;
    settledStatus = status;
    _settledElapsed = Stopwatch()..start();
  }

  AccountEnforcementStatus? consumeSettled({
    required String pubkey,
    required AccountStatusApiClient client,
  }) {
    final elapsed = _settledElapsed?.elapsed;
    final match =
        settledPubkey == pubkey &&
        identical(settledClient, client) &&
        elapsed != null &&
        elapsed <= _settledAdoptionWindow;
    final status = match ? settledStatus : null;
    clearSettled();
    return status;
  }

  void clearIfDifferent(String? pubkey) {
    if (owner != pubkey) owner = null;
    if (inFlightPubkey != pubkey) clearInFlight();
    if (settledPubkey != pubkey) clearSettled();
  }

  void clear() {
    owner = null;
    clearInFlight();
    clearSettled();
  }
}

final _interactiveStatusRetryProvider = Provider<_InteractiveStatusRetry>((
  ref,
) {
  final retry = _InteractiveStatusRetry();
  // A background/resume pair can arrive before Riverpod's deferred rebuild
  // consumes a queued retry. Clear unconsumed interactive permission on
  // background so passive resume never opens a signer prompt, while preserving
  // inFlightFetch and settledStatus for already-started interactive requests.
  final subscription = ref.container.listen<bool>(appForegroundProvider, (
    _,
    isInForeground,
  ) {
    if (!isInForeground) {
      retry.owner = null;
    }
  });
  ref.onDispose(subscription.close);
  ref.onDispose(retry.clear);
  return retry;
});

class _InteractiveStatusRetrySignal
    extends Notifier<({String? pubkey, int nonce})> {
  @override
  ({String? pubkey, int nonce}) build() => (pubkey: null, nonce: 0);

  void record(String pubkey) =>
      state = (pubkey: pubkey, nonce: state.nonce + 1);
}

/// Emits the retrying account pubkey and monotonic nonce whenever the user
/// explicitly retries Account Status so dependent enforcement side-effects
/// (such as pending wallet endpoint retraction for NIP-46 / interactive
/// signers) can perform one user-approved interactive signing attempt for that
/// account only.
final interactiveAccountEnforcementRetryProvider =
    NotifierProvider<
      _InteractiveStatusRetrySignal,
      ({String? pubkey, int nonce})
    >(_InteractiveStatusRetrySignal.new);

final accountEnforcementRepositoryProvider =
    Provider<AccountEnforcementRepository>((ref) {
      return AccountEnforcementRepository(
        apiClient: ref.watch(accountStatusApiClientProvider),
      );
    });

final accountRestrictionMemoryProvider = Provider<AccountRestrictionMemory>(
  (_) => AccountRestrictionMemory(),
);

class AccountRestrictionMemory {
  final Map<String, AccountEnforcementStatus> _byPubkey = {};

  AccountEnforcementStatus? read(String pubkey) => _byPubkey[pubkey];

  void record(String pubkey, AccountEnforcementStatus status) {
    if (status.isEnforced) {
      _byPubkey[pubkey] = status;
    } else {
      _byPubkey.remove(pubkey);
    }
  }
}

/// Developer-options simulation of an enforcement state, so the status screen
/// can be seen in states Funnelcake cannot yet report (support-trust-safety#260).
///
/// Held in memory only, for the account it was turned on for: a restart, or
/// any change of account, returns to the real status. Read in debug builds
/// only, like the minor-review and protected-minor simulations.
class AccountEnforcementDevOverride
    extends Notifier<AccountEnforcementStatus?> {
  @override
  AccountEnforcementStatus? build() {
    ref.watch(activeEnforcementPubkeyProvider);
    return null;
  }

  // Each change starts the launch notice clean, so a closure simulated again
  // in the same session is shown on launch again.
  void simulate(AccountEnforcementStatus status) {
    ref.invalidate(ageReviewClosureLaunchShownProvider);
    state = status;
  }

  void clear() {
    ref.invalidate(ageReviewClosureLaunchShownProvider);
    state = null;
  }
}

final accountEnforcementDevOverrideProvider =
    NotifierProvider<AccountEnforcementDevOverride, AccountEnforcementStatus?>(
      AccountEnforcementDevOverride.new,
    );

/// Accounts already shown their age-review closure on launch this session.
///
/// In memory on purpose, so the notice comes back on the next cold launch
/// (support-trust-safety#260). Within a session it stops the notice from
/// pushing again when the shell mounts again; resume refetches do not reach
/// the notice once it has answered. Any change of account empties it, signing
/// out included, because signing in or switching to an account is opening it:
/// a closed account that comes back is told again.
class AgeReviewClosureLaunchShown extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(activeEnforcementPubkeyProvider);
    return const {};
  }

  /// Records [pubkey] and returns whether this is its first showing.
  bool markShown(String pubkey) {
    if (state.contains(pubkey)) return false;
    state = {...state, pubkey};
    return true;
  }
}

final ageReviewClosureLaunchShownProvider =
    NotifierProvider<AgeReviewClosureLaunchShown, Set<String>>(
      AgeReviewClosureLaunchShown.new,
    );

final activeEnforcementPubkeyProvider = Provider<String?>((ref) {
  final authState = ref.watch(currentAuthStateProvider);
  if (authState != AuthState.authenticated) return null;
  return ref.watch(authServiceProvider).currentPublicKeyHex;
});

final FutureProvider<AccountEnforcementStatus>
accountEnforcementStatusProvider =
    FutureProvider.autoDispose<AccountEnforcementStatus>((ref) async {
      final authState = ref.watch(currentAuthStateProvider);
      final pubkey = ref.watch(activeEnforcementPubkeyProvider);
      final retry = ref.read(_interactiveStatusRetryProvider);
      if (authState != AuthState.authenticated) {
        retry.clear();
        return const AccountEnforcementStatus(
          kind: AccountEnforcementKind.signedOut,
        );
      }
      retry.clearIfDifferent(pubkey);
      final interactive = pubkey != null && retry.consume(pubkey);
      if (kDebugMode) {
        final devOverride = ref.watch(accountEnforcementDevOverrideProvider);
        if (devOverride != null) return devOverride;
      }
      if (pubkey == null) throw const AccountStatusSignerNotReady();

      final authService = ref.watch(authServiceProvider);
      ref.watch(currentAuthRpcCapabilityProvider);
      if (!authService.canPublishNostrWritesNow) {
        throw const AccountStatusSignerNotReady();
      }

      final memory = ref.read(accountRestrictionMemoryProvider);
      final Future<AccountEnforcementStatus> fetch;
      if (interactive ||
          retry.inFlightPubkey == pubkey ||
          retry.settledPubkey == pubkey) {
        final interactiveClient = ref.watch(_accountStatusClientProvider(true));
        final existingInteractive =
            retry.inFlightPubkey == pubkey &&
                identical(retry.inFlightClient, interactiveClient)
            ? retry.inFlightFetch
            : null;
        if (existingInteractive != null) {
          // Keep an in-flight user-approved interactive fetch alive across a
          // same-account resume invalidation (e.g. returning from an external
          // signer app) instead of discarding it for a passive read whose
          // signer returns null.
          fetch = existingInteractive;
        } else if (interactive) {
          retry.clearSettled();
          final repository = AccountEnforcementRepository(
            apiClient: interactiveClient,
          );
          final started = repository.fetchCurrentStatus(pubkey: pubkey);
          retry
            ..clearInFlight()
            ..inFlightPubkey = pubkey
            ..inFlightClient = interactiveClient
            ..inFlightFetch = started;

          unawaited(
            started.then<void>(
              (resolved) {
                if (identical(retry.inFlightFetch, started)) {
                  // Retain the resolved status briefly for one-shot adoption
                  // if a resume invalidation was already queued before
                  // Riverpod's deferred rebuild flushes.
                  retry
                    ..clearInFlight()
                    ..recordSettled(
                      pubkey: pubkey,
                      client: interactiveClient,
                      status: resolved,
                    );
                }
              },
              onError: (Object _, StackTrace _) {
                if (identical(retry.inFlightFetch, started)) {
                  retry.clearInFlight();
                }
              },
            ),
          );
          fetch = started;
        } else {
          final adopted = retry.consumeSettled(
            pubkey: pubkey,
            client: interactiveClient,
          );
          if (adopted != null) {
            memory.record(pubkey, adopted);
            return adopted;
          }
          final repository = ref.watch(accountEnforcementRepositoryProvider);
          fetch = repository.fetchCurrentStatus(pubkey: pubkey);
        }
      } else {
        final repository = ref.watch(accountEnforcementRepositoryProvider);
        fetch = repository.fetchCurrentStatus(pubkey: pubkey);
      }
      final status = await fetch;
      if (!ref.mounted) return status;
      memory.record(pubkey, status);
      return status;
    }, retry: (_, _) => null);

/// Whether [lastConfirmedRestrictionProvider] knows of a restriction, so the
/// Settings row and the profile agree with what Account Status shows.
final Provider<bool> isAccountEnforcedProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(lastConfirmedRestrictionProvider) != null,
);

/// The restriction this session last confirmed for the active account, or
/// null when it knows of none.
///
/// Use the freshly resolved status, or fall back to memory for this pubkey
/// during a reload or failed read. An async value can retain the previous
/// account's result when the account changes.
final Provider<AccountEnforcementStatus?> lastConfirmedRestrictionProvider =
    Provider.autoDispose<AccountEnforcementStatus?>((ref) {
      final pubkey = ref.watch(activeEnforcementPubkeyProvider);
      if (pubkey == null) return null;
      final current = ref
          .watch(accountEnforcementStatusProvider)
          .unwrapPrevious()
          .value;
      if (current != null) return current.isEnforced ? current : null;
      return ref.read(accountRestrictionMemoryProvider).read(pubkey);
    });

/// Whether the active account has a current unrestricted Funnelcake result.
///
/// A same-account refresh (resume, explicit retry) keeps the previous answer
/// until it lands, so a cleared wallet is not torn down on every foreground.
/// An account change or an explicit restriction signal reloads instead of
/// refreshing, and an error drops the answer, so none inherits a clearance.
final Provider<bool> isAccountEnforcementClearedProvider =
    Provider.autoDispose<bool>((ref) {
      final async = ref.watch(accountEnforcementStatusProvider);
      final status = async.isRefreshing && !async.hasError
          ? async.value
          : async.unwrapPrevious().value;
      return status?.kind == AccountEnforcementKind.noRestrictionReported;
    });

/// Retries from an explicit user action, which may request signer approval.
void retryAccountEnforcementStatus(ProviderContainer container) {
  final pubkey = container.read(activeEnforcementPubkeyProvider);
  container.read(_interactiveStatusRetryProvider).owner = pubkey;
  if (pubkey != null) {
    container
        .read(interactiveAccountEnforcementRetryProvider.notifier)
        .record(pubkey);
  }
  container.invalidate(accountEnforcementStatusProvider);
}

/// Refreshes a settled status when the user opens Account Status again.
/// The short-lived interactive result is reserved for resume invalidation.
void refreshAccountEnforcementOnVisit(ProviderContainer container) {
  container.read(_interactiveStatusRetryProvider).clearSettled();
  container.invalidate(accountEnforcementStatusProvider);
}

void refreshAccountEnforcementAfterRestriction(ProviderContainer container) {
  // Drop the in-flight interactive read as well as the settled one: it was
  // sent before the restriction, so joining it or adopting its answer could
  // restore a clearance the restriction just revoked.
  container.read(_interactiveStatusRetryProvider)
    ..clearInFlight()
    ..clearSettled();
  // The server has explicitly rejected a write as restricted. A reload must
  // drop the prior all-clear immediately, unlike a benign resume refresh.
  container.invalidate(accountEnforcementStatusProvider, asReload: true);
}
