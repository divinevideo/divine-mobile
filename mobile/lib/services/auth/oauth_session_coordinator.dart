// ABOUTME: Single-flight coordinator for Divine/Keycast OAuth session refresh.
// ABOUTME: Owns the dedup futures + timeouts so concurrent 401s, app-resume,
// ABOUTME: and expired-session recovery share one refresh-token exchange.

import 'dart:async';

import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:unified_logger/unified_logger.dart';

/// Outcome of one shared refresh attempt.
///
/// [rejected] is true when `KeycastOAuth.refreshSession` returned no usable
/// session without throwing: Keycast refused the refresh token, none was left
/// to use, or sign-out cleared storage while the request was in flight.
/// Unreachable-server failures throw [OAuthNetworkException] instead, and
/// unexpected errors leave it false.
typedef _RefreshOutcome = ({KeycastSession? session, bool rejected});

/// A shared refresh attempt and the signer that was live when it started.
typedef _SharedRefresh = ({
  Future<_RefreshOutcome> outcome,
  KeycastRpc? startedBy,
});

/// Coordinates OAuth session refresh so concurrent callers never race on a
/// one-time-use refresh token.
///
/// Extracted from `AuthService` (#4741, repository tier). Unlike the other
/// collaborators this one is STATEFUL: it owns the two single-flight futures
/// ([_pendingOAuthRefresh]/[_pendingRefresh]) — process-lifetime concurrency
/// state, not per-call snapshots. The facade retains ownership of the
/// `_hasExpiredOAuthSession` flag (written by restore orchestration, and by a
/// rejected mid-session refresh through the `onRefreshRejected` port) and all
/// result application (rebuilding the signer, `signInWithDivineOAuth`), reached
/// here through the injected ports so behavior is preserved exactly.
class OAuthSessionCoordinator {
  OAuthSessionCoordinator({
    required KeycastOAuth? oauthClient,
    required Duration oauthRefreshTimeout,
    required Duration expiredSessionRefreshTimeout,
    required String? Function() currentPubkeyFallback,
    required bool Function() hasExpiredSession,
    required KeycastRpc? Function() currentRpcSigner,
    required void Function() onRefreshRejected,
  }) : _oauthClient = oauthClient,
       _oauthRefreshTimeout = oauthRefreshTimeout,
       _expiredSessionRefreshTimeout = expiredSessionRefreshTimeout,
       _currentPubkeyFallback = currentPubkeyFallback,
       _hasExpiredSession = hasExpiredSession,
       _currentRpcSigner = currentRpcSigner,
       _onRefreshRejected = onRefreshRejected;

  final KeycastOAuth? _oauthClient;
  final Duration _oauthRefreshTimeout;
  final Duration _expiredSessionRefreshTimeout;
  final String? Function() _currentPubkeyFallback;
  final bool Function() _hasExpiredSession;

  /// The signed-in session's Keycast signer, or null when signed out.
  final KeycastRpc? Function() _currentRpcSigner;
  final void Function() _onRefreshRejected;

  Future<bool>? _pendingRefresh;
  _SharedRefresh? _pendingOAuthRefresh;

  /// The last shared refresh whose stale rejection [refreshAccessToken]
  /// logged. Every 401 that joined it gets the same outcome, so this keeps the
  /// log to one line per refresh rather than one per caller.
  Future<_RefreshOutcome>? _loggedStaleRefresh;

  /// Runs [attempt] under an outer single-flight, bounded by
  /// [expiredSessionRefreshTimeout], to silently refresh an expired OAuth
  /// session. [attempt] performs the refresh + result application (the caller
  /// wires it to `_tryRefreshOAuthSession`).
  ///
  /// No-ops (returns false) unless [hasExpiredSession] and an OAuth client are
  /// both present. Concurrent callers share the in-flight attempt; the shared
  /// future always releases the slot even on a hung request (#4942).
  Future<bool> refreshExpiredSession({
    required Future<bool> Function() attempt,
  }) {
    if (!_hasExpiredSession() || _oauthClient == null) {
      return Future.value(false);
    }
    final pending = _pendingRefresh;
    if (pending != null) return pending;

    late final Future<bool> refresh;
    refresh = attempt()
        .timeout(
          _expiredSessionRefreshTimeout,
          onTimeout: () {
            Log.warning(
              'tryRefreshExpiredSession: timed out after '
              '${_expiredSessionRefreshTimeout.inMilliseconds}ms — '
              'treating as failed',
              name: 'OAuthSessionCoordinator',
              category: LogCategory.auth,
            );
            return false;
          },
        )
        .whenComplete(() {
          // Only release the slot if it still holds this attempt — signOut
          // may have detached it and a fresh attempt may already be in
          // flight.
          if (identical(_pendingRefresh, refresh)) {
            _pendingRefresh = null;
          }
        });
    return _pendingRefresh = refresh;
  }

  /// Single-flight OAuth session refresh. Every code path that needs a fresh
  /// [KeycastSession] MUST call this instead of `KeycastOAuth.refreshSession()`
  /// directly.
  ///
  /// Guarantees:
  /// - Only one `refreshSession()` call in flight at a time (concurrent
  ///   callers share the same [Future]).
  /// - The shared future is bounded by [oauthRefreshTimeout] and ALWAYS
  ///   releases the single-flight slot, even if the underlying request hangs
  ///   on a dead socket — so the next attempt gets a fresh refresh instead of
  ///   joining a poisoned one (#4942).
  /// - `userPubkey` is bound before the session is persisted, so ownership
  ///   checks on restore stay valid.
  /// - The caller owns result application after any account-currentness checks.
  ///
  /// [expectedOwnerPubkey] binds the refreshed session to a specific account.
  /// Callers that hold a stored session should pass its `userPubkey`;
  /// mid-session callers (401 retry, app resume) may omit it — the method
  /// falls back to [currentPubkeyFallback].
  ///
  /// Returns the refreshed session on success, or `null` when refresh is not
  /// possible or the server rejects the token.
  ///
  /// Throws [OAuthNetworkException] when the refresh cannot reach Keycast,
  /// times out, or gets a temporary server error. The refresh token is
  /// preserved for a later retry in that case.
  Future<KeycastSession?> refreshSession({
    String? expectedOwnerPubkey,
    Duration? timeout,
    Future<KeycastSession?> Function()? storedSessionReader,
    String? caller,
  }) {
    final pending = _pendingOAuthRefresh;
    if (pending != null) {
      return _guardRefreshForCaller(
        pending.outcome,
        expectedOwnerPubkey: expectedOwnerPubkey,
        timeout: timeout,
        storedSessionReader: storedSessionReader,
        caller: caller,
      );
    }

    return _startRefresh(
      expectedOwnerPubkey: expectedOwnerPubkey,
      storedSessionReader: storedSessionReader,
      caller: caller,
    ).outcome.then((outcome) => outcome.session);
  }

  /// Starts a new shared refresh attempt and claims the single-flight slot.
  _SharedRefresh _startRefresh({
    String? expectedOwnerPubkey,
    Future<KeycastSession?> Function()? storedSessionReader,
    String? caller,
  }) {
    late final Future<_RefreshOutcome> refresh;
    refresh =
        _doRefreshSession(
              expectedOwnerPubkey: expectedOwnerPubkey,
              storedSessionReader: storedSessionReader,
              caller: caller,
            )
            .timeout(
              _oauthRefreshTimeout,
              onTimeout: () {
                Log.warning(
                  '_refreshOAuthSession: timed out after '
                  '${_oauthRefreshTimeout.inMilliseconds}ms — '
                  'treating as network failure',
                  name: 'OAuthSessionCoordinator',
                  category: LogCategory.auth,
                );
                throw OAuthNetworkException('OAuth refresh timed out');
              },
            )
            .whenComplete(() {
              // Only release the slot if it still holds this attempt — signOut
              // may have detached it and a fresh attempt may already be in
              // flight.
              if (identical(_pendingOAuthRefresh?.outcome, refresh)) {
                _pendingOAuthRefresh = null;
              }
            });
    return _pendingOAuthRefresh = (
      outcome: refresh,
      startedBy: _currentRpcSigner(),
    );
  }

  Future<_RefreshOutcome> _doRefreshSession({
    String? expectedOwnerPubkey,
    Future<KeycastSession?> Function()? storedSessionReader,
    String? caller,
  }) async {
    const notRefreshed = (session: null, rejected: false);
    final oauthClient = _oauthClient;
    if (oauthClient == null) return notRefreshed;
    try {
      if (expectedOwnerPubkey != null &&
          storedSessionReader != null &&
          !await _storedOwnerMatches(
            expectedOwnerPubkey,
            storedSessionReader,
            caller,
          )) {
        return notRefreshed;
      }

      final pubkey = expectedOwnerPubkey ?? _currentPubkeyFallback();
      final refreshed = await oauthClient.refreshSession(userPubkey: pubkey);
      // A null result without an exception means there was no refresh token
      // to use, Keycast refused it (KeycastOAuth deletes a refused token), or
      // sign-out cleared storage mid-flight. Debug only: with the refresh
      // token gone this runs on every 401, and refreshAccessToken warns once
      // when the session actually expires.
      if (refreshed == null || !refreshed.hasRpcAccess) {
        Log.debug(
          '_refreshOAuthSession: no session — refresh token refused or gone',
          name: 'OAuthSessionCoordinator',
          category: LogCategory.auth,
        );
        return (session: null, rejected: true);
      }

      Log.info(
        '_refreshOAuthSession: succeeded '
        '(userPubkey=${refreshed.userPubkey != null ? "bound" : "unbound"})',
        name: 'OAuthSessionCoordinator',
        category: LogCategory.auth,
      );
      return (session: refreshed, rejected: false);
    } on OAuthNetworkException {
      rethrow;
    } catch (e) {
      Log.error(
        '_refreshOAuthSession: failed: $e',
        name: 'OAuthSessionCoordinator',
        category: LogCategory.auth,
      );
      return notRefreshed;
    }
  }

  /// Joins the in-flight [sharedRefresh] after the caller's own owner check.
  ///
  /// Chains nothing onto [sharedRefresh] before that check: a derived future
  /// has no listener while it runs, and none at all when it refuses the
  /// caller, so a failed refresh would surface as an unhandled error.
  Future<KeycastSession?> _guardRefreshForCaller(
    Future<_RefreshOutcome> sharedRefresh, {
    String? expectedOwnerPubkey,
    Duration? timeout,
    Future<KeycastSession?> Function()? storedSessionReader,
    String? caller,
  }) async {
    if (expectedOwnerPubkey != null &&
        storedSessionReader != null &&
        !await _storedOwnerMatches(
          expectedOwnerPubkey,
          storedSessionReader,
          caller,
        )) {
      return null;
    }

    final guardedRefresh = timeout == null
        ? sharedRefresh
        : sharedRefresh.timeout(
            timeout,
            onTimeout: () {
              Log.warning(
                '_refreshOAuthSession: timed out after '
                '${timeout.inMilliseconds}ms — treating as network failure',
                name: 'OAuthSessionCoordinator',
                category: LogCategory.auth,
              );
              throw OAuthNetworkException('OAuth refresh timed out');
            },
          );
    final refreshed = (await guardedRefresh).session;
    if (expectedOwnerPubkey != null &&
        refreshed != null &&
        refreshed.userPubkey != expectedOwnerPubkey) {
      _logOwnerMismatch(
        caller,
        expectedOwnerPubkey,
        refreshed.userPubkey,
        'refreshed',
      );
      return null;
    }
    return refreshed;
  }

  Future<bool> _storedOwnerMatches(
    String expectedOwnerPubkey,
    Future<KeycastSession?> Function() storedSessionReader,
    String? caller,
  ) async {
    final activeSession = await _oauthClient?.getSession();
    if (activeSession != null &&
        activeSession.userPubkey != expectedOwnerPubkey) {
      _logOwnerMismatch(
        caller,
        expectedOwnerPubkey,
        activeSession.userPubkey,
        'active',
      );
      return false;
    }
    final storedSession = await storedSessionReader();
    if (storedSession != null &&
        storedSession.userPubkey != expectedOwnerPubkey) {
      _logOwnerMismatch(
        caller,
        expectedOwnerPubkey,
        storedSession.userPubkey,
        'stored',
      );
      return false;
    }
    return true;
  }

  void _logOwnerMismatch(
    String? caller,
    String expectedOwnerPubkey,
    String? actualOwnerPubkey,
    String source,
  ) {
    Log.warning(
      '${caller ?? '_refreshOAuthSession'}: refusing $source OAuth session '
      'for owner ${pubkeyForLogs(expectedOwnerPubkey)} because it belongs to ${pubkeyForLogs(actualOwnerPubkey)}',
      name: 'OAuthSessionCoordinator',
      category: LogCategory.auth,
    );
  }

  /// [TokenRefreshCallback] passed to [KeycastRpc] so it can recover from
  /// mid-session 401s without caller involvement.
  ///
  /// Shares the single-flight refresh with [refreshSession], so multiple
  /// in-flight RPC 401s and app-resume refresh all share a single refresh
  /// token exchange.
  ///
  /// A rejected refresh runs `onRefreshRejected`, so the user is asked to sign
  /// in again (#9943), but only when the signer that started the shared
  /// refresh is the one this call started with and is still live. A rejection
  /// can be stale: `KeycastOAuth` returns the same null when sign-out cleared
  /// storage mid-flight, and a new sign-in's 401 can join a refresh the
  /// previous signer started. Sign-out drops the signer and every sign-in
  /// builds a new one, so a stale result never marks the next session, even
  /// for the same account. An unreachable Keycast never counts: the refresh
  /// token survives that for a later retry.
  ///
  /// Only the rejection that flips the session from live to expired runs
  /// `onRefreshRejected` and logs a warning. Once the refresh token is gone,
  /// every later 401 starts a new refresh that fails within a millisecond, so
  /// anything per refresh would log once per failed RPC.
  Future<String?> refreshAccessToken() async {
    final signerAtStart = _currentRpcSigner();
    final refresh = _pendingOAuthRefresh ?? _startRefresh();
    final _RefreshOutcome outcome;
    try {
      outcome = await refresh.outcome;
    } on OAuthNetworkException {
      return null;
    }
    if (!outcome.rejected) return outcome.session?.accessToken;

    final signerStillLive =
        signerAtStart != null &&
        identical(signerAtStart, refresh.startedBy) &&
        identical(signerAtStart, _currentRpcSigner());
    if (!signerStillLive) {
      if (!identical(_loggedStaleRefresh, refresh.outcome)) {
        _loggedStaleRefresh = refresh.outcome;
        Log.info(
          'refreshAccessToken: refresh rejected for a signer that is no '
          'longer live — ignoring (stale, e.g. signed out mid-refresh)',
          name: 'OAuthSessionCoordinator',
          category: LogCategory.auth,
        );
      }
    } else if (!_hasExpiredSession()) {
      Log.warning(
        'refreshAccessToken: refresh rejected — marking the OAuth session '
        'expired so the user is asked to sign in again',
        name: 'OAuthSessionCoordinator',
        category: LogCategory.auth,
      );
      _onRefreshRejected();
    }
    return null;
  }

  /// Returns an access token only when the stored OAuth session belongs to
  /// [expectedOwnerPubkey].
  ///
  /// Expired sessions are checked through [storedSessionReader] before the
  /// single-flight refresh starts, preventing a refresh token from one account
  /// being rebound to another account. Concurrent refreshes share the same
  /// operation via [refreshSession].
  Future<String?> accessTokenForOwner({
    required String expectedOwnerPubkey,
    required Future<KeycastSession?> Function() storedSessionReader,
  }) async {
    final oauthClient = _oauthClient;
    if (oauthClient == null) return null;

    final activeSession = await oauthClient.getSession();
    if (activeSession != null) {
      if (activeSession.userPubkey != expectedOwnerPubkey) return null;
      return activeSession.accessToken;
    }

    final storedSession = await storedSessionReader();
    if (storedSession != null &&
        storedSession.userPubkey != expectedOwnerPubkey) {
      return null;
    }
    // This read waits for a refresh already running, so it can return the
    // session that refresh just stored. Refreshing again would spend its token.
    if (storedSession != null && storedSession.hasRpcAccess) {
      return storedSession.accessToken;
    }

    final refreshed = await refreshSession(
      expectedOwnerPubkey: expectedOwnerPubkey,
    );
    if (refreshed?.userPubkey != expectedOwnerPubkey) return null;
    return refreshed?.accessToken;
  }

  /// Detaches any in-flight refresh so a post-sign-out login starts a fresh
  /// attempt instead of joining one issued for the outgoing session.
  ///
  /// The futures cannot be cancelled, but their completion handlers only
  /// release the slot they still own (identical check), so a late completion
  /// cannot clobber a newer attempt. Deliberately does NOT touch the facade's
  /// expired-session flag — sign-out clears the futures but not that flag.
  void detach() {
    _pendingOAuthRefresh = null;
    _pendingRefresh = null;
  }
}
