// ABOUTME: Riverpod providers exposing the non-blocking protected-minor (13-15)
// ABOUTME: state from Keycast's verified_minor flag, for #175/#176 to consume.

import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/models/protected_minor_status.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/protected_minor_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/protected_minor_override_service.dart';
import 'package:openvine/services/protected_minor_sticky_store.dart';
import 'package:unified_logger/unified_logger.dart';

/// Developer-only override service (debug builds).
final protectedMinorOverrideServiceProvider =
    Provider<ProtectedMinorOverrideService>((ref) {
      final prefs = ref.watch(sharedPreferencesProvider);
      return ProtectedMinorOverrideService(prefs: prefs);
    });

/// Repository that reads `verified_minor` from Keycast for the current session.
final protectedMinorRepositoryProvider = Provider<ProtectedMinorRepository>((
  ref,
) {
  final oauthClient = ref.watch(oauthClientProvider);
  return ProtectedMinorRepository(
    oauthClient: oauthClient,
    // Owner-bound rather than a bare getSessionOrRefresh(): a session left
    // behind by another account would otherwise answer the minor question for
    // this one.
    readAccessToken: ref.watch(authServiceProvider).activeAccountKeycastToken,
  );
});

// Keep developer previews distinguishable from a Keycast answer even if
// the override is cleared while providers still retain the old value.
final class _SimulatedMinorStatus extends ProtectedMinorStatus {
  const _SimulatedMinorStatus({required super.kind});
}

/// Non-blocking protected-minor state for the authenticated account.
///
/// Unauthenticated accounts are never protected. In debug builds a local
/// override short-circuits the real fetch. Otherwise the repository reads the
/// Keycast flag, preserving fetch failures as unknown so #175/#176 can choose
/// their own enforcement posture.
///
/// Notes for consumers (#175/#176):
/// - Resolving this may trigger a Keycast token refresh via
///   `AuthService.activeAccountKeycastToken()` (a network call + storage write)
///   when the cached session is stale. In the common case a valid session is
///   reused with no refresh. A session that is not bound to the signed-in
///   account yields no token at all, which reads as unknown — the fail-safe
///   answer for a session whose owner cannot be named.
/// - This recomputes when auth state changes or when it is invalidated: on
///   resume (`AccountStateResumeRefresher`) and, while the answer is
///   unknown, by [ProtectedMinorStatusRetry]. An account approved as a minor
///   mid-session is not refetched until one of those. When the answer may
///   just have changed, call `ProtectedMinorRecheck.requireFreshAnswer`
///   rather than invalidating directly, so the personalization gate waits for
///   the new answer.
final protectedMinorStatusProvider = FutureProvider<ProtectedMinorStatus>((
  ref,
) async {
  final authState = ref.watch(currentAuthStateProvider);
  if (authState != AuthState.authenticated) {
    return ProtectedMinorStatus.notProtected();
  }

  if (kDebugMode) {
    final override = ref
        .watch(protectedMinorOverrideServiceProvider)
        .getOverride();
    if (override != null) {
      return _SimulatedMinorStatus(
        kind: override
            ? ProtectedMinorStatusKind.protected
            : ProtectedMinorStatusKind.notProtected,
      );
    }
  }

  return ref.watch(protectedMinorRepositoryProvider).fetchCurrentStatus();
});

/// Convenience boolean seam for the protections (#175/#176).
///
/// Reads the last-known status via `.value`, so a protected minor stays
/// protected through a refetch (AsyncLoading) instead of flickering to
/// not-protected — matching the blocking review gate, which reads
/// `reviewStatusAsync.value` (`app_router.dart`). `false` only until the first
/// resolution.
///
/// Note: unknown/error status is still exposed on [protectedMinorStatusProvider]
/// for consumers that need to distinguish an unavailable check from confirmed
/// not-protected.
/// Persisted last-known protected-minor state (fail-safe backing, #175).
final protectedMinorStickyStoreProvider = Provider<ProtectedMinorStickyStore>((
  ref,
) {
  return ProtectedMinorStickyStore(prefs: ref.watch(sharedPreferencesProvider));
});

/// Whether a live protected-minor status may be trusted as a fresh signal for
/// the current account, or `null` to fall back to the persisted sticky value.
///
/// A status is only trustworthy when the session is **authenticated** and the
/// value is **freshly resolved** (`AsyncData`). This rejects two fail-safe
/// hazards: the `notProtected()` the #174 seam emits merely because auth has
/// not completed (cold start / session restore), and a stale value retained
/// from a previous account during a refetch (`AsyncLoading`/`AsyncError`).
ProtectedMinorStatus? trustedProtectedMinorStatus({
  required bool authenticated,
  required AsyncValue<ProtectedMinorStatus> live,
}) {
  if (!authenticated) return null;
  if (live is! AsyncData<ProtectedMinorStatus>) return null;
  return live.value;
}

/// Effective protected-minor seam for the protections (#175/#176), fail-safe.
///
/// The effective value is a trusted live status when available, else the
/// persisted last-known (sticky). A trusted status is also persisted for the
/// next cold start. Unknown/error and any untrusted status never weaken
/// protection: an account confirmed a protected minor stays protected offline
/// and at cold start, and lifts only on a positive not-a-minor signal from an
/// authenticated check (age-up / revocation).
final isProtectedMinorProvider = Provider<bool>((ref) {
  final authState = ref.watch(currentAuthStateProvider);
  final pubkey = ref.watch(authServiceProvider).currentPublicKeyHex;
  final store = ref.watch(protectedMinorStickyStoreProvider);
  final live = ref.watch(protectedMinorStatusProvider);

  // Account-switch safety relies on the invariant that every account swap
  // transits a non-authenticated authState (authenticating/checking), which
  // invalidates protectedMinorStatusProvider (it watches currentAuthStateProvider)
  // back into AsyncLoading before authState returns to authenticated for the new
  // account. That is why a stale AsyncData from a previous account can never be
  // trusted here. A future silent same-authState pubkey swap would need to also
  // invalidate the status provider to preserve this guarantee.
  final trusted = trustedProtectedMinorStatus(
    authenticated: authState == AuthState.authenticated,
    live: live,
  );
  if (trusted != null) {
    if (trusted is _SimulatedMinorStatus) return trusted.isProtectedMinor;
    // Persist trusted transitions for future cold starts (fire-and-forget).
    runProviderDetached(
      store.applyLiveStatus(pubkey, trusted),
      'persist protected-minor status',
      logName: 'ProtectedMinorProviders',
    );
    if (trusted.kind == ProtectedMinorStatusKind.protected) return true;
    if (trusted.kind == ProtectedMinorStatusKind.notProtected) return false;
  }
  // Untrusted / unknown -> last-known persisted value (sticky).
  return store.isProtectedMinorFor(pubkey);
});

/// Public wallet changes must never be authorized by a developer preview.
/// Older debug builds could also persist previews in the sticky store, so
/// require an actual live answer in debug. Release keeps its offline policy.
final protectedMinorRetractionProvider = Provider<bool>((ref) {
  if (!ref.watch(isProtectedMinorProvider)) return false;
  if (!kDebugMode) return true;
  final live = ref.watch(protectedMinorStatusProvider).unwrapPrevious().value;
  return live != null &&
      live is! _SimulatedMinorStatus &&
      live.isProtectedMinor;
});

class _AuthSessionResetCounter {
  int resets = 0;
}

/// Counts transitions away from [AuthState.authenticated] across the container
/// lifetime, even when no widget is watching the intermediate frame.
///
/// Relies on the same account-switch invariant as [isProtectedMinorProvider]:
/// every account swap transits a non-authenticated [AuthState].
final _authSessionResetCounterProvider = Provider<_AuthSessionResetCounter>((
  ref,
) {
  final counter = _AuthSessionResetCounter();
  final subscription = ref.container.listen<AuthState>(
    currentAuthStateProvider,
    (_, next) {
      if (next != AuthState.authenticated) {
        counter.resets++;
      }
    },
  );
  ref.onDispose(subscription.close);
  return counter;
});

/// Re-reads the protected-minor status when the answer may just have changed.
///
/// [confirmedNotProtectedMinorProvider] keeps an earlier confirmation open
/// while an ordinary resume refresh reloads, so playback does not flicker. The
/// minor-account review flow and the developer override reload exactly when an
/// account may have become protected, so they go through
/// [requireFreshAnswer] instead, which also closes that gate until Keycast
/// answers again.
class ProtectedMinorRecheck extends Notifier<int> {
  @override
  int build() => 0;

  /// Invalidates [protectedMinorStatusProvider] and withholds the existing
  /// confirmation until the reloaded status confirms it again.
  void requireFreshAnswer() {
    ref.invalidate(protectedMinorStatusProvider);
    state++;
  }
}

/// See [ProtectedMinorRecheck].
final protectedMinorRecheckProvider =
    NotifierProvider<ProtectedMinorRecheck, int>(ProtectedMinorRecheck.new);

typedef _ConfirmationState = ({int resetCount, int rechecks, bool confirmed});

class _ConfirmedNotProtectedMinorNotifier extends Notifier<_ConfirmationState> {
  @override
  _ConfirmationState build() {
    final counter = ref.read(_authSessionResetCounterProvider);
    final authState = ref.watch(currentAuthStateProvider);
    final rechecks = ref.watch(protectedMinorRecheckProvider);
    final live = ref.watch(protectedMinorStatusProvider);
    final resetCount = counter.resets;
    if (authState != AuthState.authenticated) {
      return (resetCount: resetCount, rechecks: rechecks, confirmed: false);
    }
    // Fail closed immediately on errors, including Riverpod 3 retry backoffs
    // where `isLoading` and `hasError` are both true.
    if (live.hasError) {
      return (resetCount: resetCount, rechecks: rechecks, confirmed: false);
    }
    if (live.isLoading) {
      // Preserve an in-session confirmation across same-account resume
      // refreshes (`isRefreshing` carries `isLoading: true` on AsyncData, and
      // `isReloading` emits AsyncLoading) so active feeds do not flicker or
      // tear down while Keycast re-validates. Require all four:
      // 1) sameAuthSession (auth has not left authenticated),
      // 2) no recheck since (a review-flow reload must answer afresh),
      // 3) previous.confirmed (previously confirmed while authenticated), and
      // 4) retainedNotProtected (the status being reloaded is still
      //    notProtected, catching any unwatched flip to protected/unknown).
      final previous = stateOrNull;
      final sameAuthSession =
          previous != null &&
          previous.resetCount == resetCount &&
          previous.rechecks == rechecks;
      final retainedNotProtected = live.value?.isConfirmedNotProtected ?? false;
      return (
        resetCount: resetCount,
        rechecks: rechecks,
        confirmed:
            sameAuthSession && previous.confirmed && retainedNotProtected,
      );
    }
    final trusted = trustedProtectedMinorStatus(
      authenticated: true,
      live: live,
    );
    return (
      resetCount: resetCount,
      rechecks: rechecks,
      // A reply without an explicit verified_minor is not a confirmation.
      confirmed: trusted?.isConfirmedNotProtected ?? false,
    );
  }
}

final _confirmedNotProtectedMinorSessionProvider =
    NotifierProvider<_ConfirmedNotProtectedMinorNotifier, _ConfirmationState>(
      _ConfirmedNotProtectedMinorNotifier.new,
    );

/// Whether the current account is freshly confirmed as not a protected minor.
///
/// Features that personalize from private viewing data require this positive
/// signal. Unlike [isProtectedMinorProvider], an unauthenticated session, an
/// initial loading or failed lookup, an unknown status (for example a
/// non-OAuth signer session with no Keycast token) and a protected status all
/// read as `false`, so callers fail closed until an authenticated Keycast
/// check says otherwise. A same-account resume refresh preserves an existing
/// in-session confirmation while reloading, and immediately closes if the
/// refresh resolves protected, unknown, or fails. A
/// [ProtectedMinorRecheck.requireFreshAnswer] reload does not preserve it.
final confirmedNotProtectedMinorProvider = Provider<bool>(
  (ref) => ref.watch(_confirmedNotProtectedMinorSessionProvider).confirmed,
);

/// Whether a Keycast-backed protected-minor verdict can apply to the current
/// account. Returns `true` only for OAuth-authenticated accounts and for
/// accounts that have previously been marked as Keycast-custodial.
///
/// Key management (#182) and the 18+ gate, both through
/// [protectedMinorClearanceProvider], use this to distinguish accounts that
/// may have an unknown verdict from Keycast (and must fail closed) from pure
/// self-custody accounts that Keycast can never produce a verdict for (and must
/// not be permanently restricted by an unanswerable check).
final keycastSignalApplicableProvider = Provider<bool>((ref) {
  // AuthService mutates its pubkey and auth-source fields in place, so watch
  // the auth state so applicability recomputes across the current account-swap
  // invariant: every swap transits a non-authenticated state. A future silent
  // same-state pubkey swap must also invalidate this provider explicitly.
  ref.watch(currentAuthStateProvider);
  final authService = ref.watch(authServiceProvider);
  final pubkey = authService.currentPublicKeyHex;
  final authSource = authService.authenticationSource;
  final store = ref.watch(protectedMinorStickyStoreProvider);

  // OAuth accounts can receive a Keycast verdict, so key management and the
  // 18+ gate fail closed on unknown.
  if (authSource == AuthenticationSource.divineOAuth) {
    return true;
  }

  // Key management and the 18+ gate stay fail-closed for self-custody accounts
  // that were previously seen by Keycast, since a pubkey can flip between auth
  // sources on the same device.
  if (pubkey != null && store.wasKeycastAccountFor(pubkey)) {
    return true;
  }

  // Keep this exhaustive so every new auth source requires an explicit
  // fail-direction decision for key management and the 18+ gate at this
  // child-safety boundary.
  return switch (authSource) {
    AuthenticationSource.divineOAuth => true,
    AuthenticationSource.none ||
    AuthenticationSource.automatic ||
    AuthenticationSource.importedKeys ||
    AuthenticationSource.bunker ||
    AuthenticationSource.amber ||
    AuthenticationSource.nip07 => false,
  };
});

/// Whether the current account has an affirmative protected-minor designation
/// and must use the restricted DM experience (#176, #8561).
///
/// Divine treats accounts as 16+ for messaging unless a previously approved
/// Divine Greenlight account is marked as a protected minor. An unavailable or
/// unresolved Keycast check must therefore not restrict an account with no
/// prior protected verdict. The
/// sticky behavior in [isProtectedMinorProvider] still keeps a previously
/// confirmed protected minor restricted through startup, refreshes, and
/// outages until a trusted not-protected verdict clears the designation.
final isDmRestrictedProvider = Provider<bool>(
  (ref) => ref.watch(isProtectedMinorProvider),
);

/// Whether the current DM restriction comes from a confirmed protected-minor
/// verdict. DM restrictions now require that affirmative verdict, so this
/// named seam remains for policy consumers while sharing the same answer.
final hasConfirmedDmRestrictionProvider = Provider<bool>(
  (ref) => ref.watch(isDmRestrictedProvider),
);

/// Whether the current account is cleared of protected-minor status.
///
/// `true` once Keycast says the account is not a protected minor, when that was
/// its last answer on this device, or for a self-custody account Keycast can
/// never answer for. A protected minor, and any account Keycast could answer
/// for but has not, read as `false`.
///
/// Gates that must stay closed on an unknown answer read this. It does not mean
/// the opposite of [isProtectedMinorProvider]: while the answer is unknown both
/// are `false`, so use that one to say an account *is* a protected minor.
final protectedMinorClearanceProvider = Provider<bool>((ref) {
  final authState = ref.watch(currentAuthStateProvider);
  final authService = ref.watch(authServiceProvider);
  final pubkey = authService.currentPublicKeyHex;
  final authSource = authService.authenticationSource;
  final store = ref.watch(protectedMinorStickyStoreProvider);
  final live = ref.watch(protectedMinorStatusProvider);
  final keycastApplicable = ref.watch(keycastSignalApplicableProvider);

  if (authSource == AuthenticationSource.divineOAuth) {
    // Intentional fire-and-forget monotonic marker; SharedPreferences updates
    // its in-memory cache before the Future completes, so later synchronous
    // wasKeycastAccountFor() reads see it in-session.
    runProviderDetached(
      store.markKeycastAccount(pubkey),
      'persist Keycast account history',
      logName: 'ProtectedMinorProviders',
    );
  }

  final trusted = trustedProtectedMinorStatus(
    authenticated: authState == AuthState.authenticated,
    live: live,
  );
  if (trusted != null) {
    if (trusted is _SimulatedMinorStatus) {
      return trusted.isConfirmedNotProtected;
    }
    // Same fire-and-forget persistence as isProtectedMinorProvider (idempotent
    // there and here; whichever seam resolves first records the verdict).
    runProviderDetached(
      store.applyLiveStatus(pubkey, trusted),
      'persist protected-minor clearance',
      logName: 'ProtectedMinorProviders',
    );
    if (trusted.kind == ProtectedMinorStatusKind.protected) return false;
    if (trusted.kind == ProtectedMinorStatusKind.notProtected) return true;
  }
  // No trusted answer: an explicit persisted verdict wins. Otherwise, fail
  // closed only when Keycast could apply to this account now or historically.
  final lastKnown = store.lastKnownFor(pubkey);
  if (lastKnown != null) return !lastKnown;
  if (authState != AuthState.authenticated || pubkey == null) return false;

  // The auth source is restored asynchronously after the pubkey, so `none`
  // means we do not yet know whether Keycast applies to this account. Fail
  // closed rather than guess in the permissive direction.
  if (authSource == AuthenticationSource.none) return false;

  // Fail closed only when Keycast signals are applicable to this account.
  return !keycastApplicable;
});

/// The #182 key-management seam — gates nsec export ("copy private key") and
/// key import/change (swapping the account to a self-held key) for protected
/// minors.
///
/// Key management intentionally retains its fail-closed posture independently
/// of the DM policy: a protected minor — or any Keycast-backed account whose
/// status cannot be positively cleared — cannot export or replace its key.
/// Pure self-custody accounts that Keycast has never known remain unrestricted.
final isKeyManagementRestrictedProvider = Provider<bool>(
  (ref) => !ref.watch(protectedMinorClearanceProvider),
);

/// How long to wait before each repeated check when Keycast gave no answer.
const _statusRetryDelays = [
  Duration(seconds: 10),
  Duration(minutes: 1),
  Duration(minutes: 5),
];

/// How long someone who asked for the answer waits for it. The check's own
/// limits are longer, and much longer when the sign-in needs a refresh first.
const _askNowLimit = Duration(seconds: 10);

/// Asks Keycast again when it could not say whether the account is a protected
/// minor and this device has no earlier answer to go by.
///
/// [protectedMinorStatusProvider] reports a failed check as unknown instead of
/// throwing, so Riverpod never retries it, and an unknown account is not
/// cleared (see [protectedMinorClearanceProvider]). The checks are few and
/// spaced out, stop at the first real answer, and only run while the app is in
/// the foreground. Signing in, or coming back to the app, starts them over.
///
/// A repeated check is an ordinary reload: it never counts as the fresh answer
/// [ProtectedMinorRecheck.requireFreshAnswer] waits for unless Keycast gives
/// one.
class ProtectedMinorStatusRetry {
  ProtectedMinorStatusRetry._(this._ref) {
    // The container's listeners, because this has to run even while nothing
    // listens to the services that start it.
    final container = _ref.container;
    final subscriptions = [
      // Signing out or switching accounts also reloads the status below, which
      // cancels the pending check.
      container.listen(currentAuthStateProvider, (_, next) {
        if (next != AuthState.authenticated) _attempts = 0;
      }),
      container.listen(appForegroundProvider, (_, isForeground) {
        if (isForeground) _attempts = 0;
        _schedule();
      }),
      container.listen(protectedMinorStatusProvider, (_, _) => _schedule()),
    ];
    _ref.onDispose(() {
      _timer?.cancel();
      for (final subscription in subscriptions) {
        subscription.close();
      }
    });
    _schedule();
  }

  final Ref _ref;
  Timer? _timer;
  int _attempts = 0;

  /// Whether Keycast could answer for this account but never has. Signed out
  /// counts as answered.
  bool get _needsAnswer =>
      _ref.read(keycastSignalApplicableProvider) &&
      _ref
              .read(protectedMinorStickyStoreProvider)
              .lastKnownFor(
                _ref.read(authServiceProvider).currentPublicKeyHex,
              ) ==
          null &&
      !_hasLiveAnswer;

  /// While a check runs, the status still carries the previous answer, which
  /// may be another account's.
  bool get _hasLiveAnswer {
    final status = _ref.read(protectedMinorStatusProvider);
    return !status.isLoading && (status.value?.isKnown ?? false);
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (_attempts >= _statusRetryDelays.length ||
        !_ref.read(appForegroundProvider) ||
        !_needsAnswer ||
        _ref.read(protectedMinorStatusProvider).isLoading) {
      return;
    }
    _timer = Timer(_statusRetryDelays[_attempts], () {
      _attempts++;
      _ref.invalidate(protectedMinorStatusProvider);
    });
  }

  /// Asks now instead of at the next scheduled check, and completes once the
  /// answer is in or [_askNowLimit] has passed. The check carries on after
  /// that, so a late answer still counts. Joins a check that is already
  /// running, and does nothing when there is an answer to go by.
  Future<void> askNow() async {
    if (!_needsAnswer) return;
    if (!_ref.read(protectedMinorStatusProvider).isLoading) {
      _ref.invalidate(protectedMinorStatusProvider);
    }
    await _ref
        .read(protectedMinorStatusProvider.future)
        .timeout(
          _askNowLimit,
          onTimeout: () {
            Log.warning(
              'Account status check still running after '
              '${_askNowLimit.inSeconds}s; it carries on in the background',
              name: 'ProtectedMinorProviders',
              category: LogCategory.auth,
            );
            return ProtectedMinorStatus.unknown();
          },
        );
  }
}

/// See [ProtectedMinorStatusRetry].
final protectedMinorStatusRetryProvider = Provider<ProtectedMinorStatusRetry>(
  ProtectedMinorStatusRetry._,
);
