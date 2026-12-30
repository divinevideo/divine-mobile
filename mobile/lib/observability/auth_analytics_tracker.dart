// ABOUTME: Records privacy-safe auth method start and completion funnel events.
// ABOUTME: Uses bounded enum values only — never logs emails, pubkeys, or raw errors.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:unified_logger/unified_logger.dart';

/// Authentication method chosen by the user.
enum AuthAnalyticsMethod {
  google('google'),
  apple('apple'),
  email('email'),
  anonymous('anonymous'),
  nostrAmber('nostr_amber'),
  nostrNip07('nostr_nip07'),
  nostrBunker('nostr_bunker'),
  nostrKey('nostr_key');

  const AuthAnalyticsMethod(this.wireValue);

  final String wireValue;
}

/// High-level auth entry flow.
enum AuthAnalyticsFlow {
  signUp('sign_up'),
  signIn('sign_in'),
  social('social');

  const AuthAnalyticsFlow(this.wireValue);

  final String wireValue;
}

/// Terminal or pause outcome of an auth method attempt.
enum AuthAnalyticsOutcome {
  success('success'),
  cancelled('cancelled'),
  failure('failure'),
  verificationRequired('verification_required'),
  verificationRejected('verification_rejected');

  const AuthAnalyticsOutcome(this.wireValue);

  final String wireValue;
}

/// The boundary a social sign-in reached when it failed.
enum AuthAnalyticsFailureStage {
  terms('terms'),
  provider('provider'),
  keycast('keycast'),
  mailboxCode('mailbox_code'),
  tokenExchange('token_exchange'),
  sessionActivation('session_activation');

  const AuthAnalyticsFailureStage(this.wireValue);

  final String wireValue;
}

/// Analytics-specific failures without an existing domain reason.
enum AuthAnalyticsFailureReason {
  unexpected('unexpected'),
  oauthExchangeFailed('oauth_exchange_failed'),
  sessionActivationFailed('session_activation_failed'),
  exchangeUnexpected('exchange_unexpected'),
  anonymousCreationFailed('anonymous_creation_failed'),
  amberNotInstalled('amber_not_installed'),
  nostrSignInFailed('nostr_sign_in_failed');

  const AuthAnalyticsFailureReason(this.wireValue);

  final String wireValue;
}

/// Logs `auth_method_started` and `auth_method_completed` to an
/// [AnalyticsEventSink], skipping each event the consent check refuses.
class AuthAnalyticsTracker {
  /// Creates a tracker that sends to [analytics] while [collectionAllowed]
  /// returns true.
  const AuthAnalyticsTracker({
    required AnalyticsEventSink analytics,
    required bool Function() collectionAllowed,
    Future<void> Function()? syncAuthenticatedIdentity,
  }) : _analytics = analytics,
       _collectionAllowed = collectionAllowed,
       _syncAuthenticatedIdentity = syncAuthenticatedIdentity;

  /// No-op tracker for tests and callers without analytics configured.
  const AuthAnalyticsTracker.noop()
    : _analytics = null,
      _collectionAllowed = null,
      _syncAuthenticatedIdentity = null;

  static const startedEvent = 'auth_method_started';
  static const completedEvent = 'auth_method_completed';

  final AnalyticsEventSink? _analytics;
  final bool Function()? _collectionAllowed;
  final Future<void> Function()? _syncAuthenticatedIdentity;

  /// Records that the user initiated an auth attempt with [method] in [flow].
  void recordStarted({
    required AuthAnalyticsMethod method,
    required AuthAnalyticsFlow flow,
  }) {
    _send(startedEvent, {
      'method': method.wireValue,
      'flow': flow.wireValue,
    });
  }

  /// Records the outcome of an auth attempt with [method] in [flow].
  ///
  /// [failureReason] comes from a domain enum or [AuthAnalyticsFailureReason].
  /// It is only attached to failures and rejected verification submissions.
  void recordCompleted({
    required AuthAnalyticsMethod method,
    required AuthAnalyticsFlow flow,
    required AuthAnalyticsOutcome outcome,
    bool? newlyRegistered,
    Enum? failureReason,
    AuthAnalyticsFailureStage? failureStage,
  }) {
    final params = <String, Object>{
      'method': method.wireValue,
      'flow': flow.wireValue,
      'outcome': outcome.wireValue,
    };
    if (newlyRegistered != null && outcome == AuthAnalyticsOutcome.success) {
      params['newly_registered'] = newlyRegistered ? 1 : 0;
    }
    final describesFailure =
        outcome == AuthAnalyticsOutcome.failure ||
        outcome == AuthAnalyticsOutcome.verificationRejected;
    if (describesFailure && failureReason != null) {
      params['failure_reason'] = switch (failureReason) {
        AuthAnalyticsFailureReason(:final wireValue) => wireValue,
        _ => failureReason.name,
      };
    }
    if (describesFailure && failureStage != null) {
      params['failure_stage'] = failureStage.wireValue;
    }
    _send(
      completedEvent,
      params,
      syncIdentity: outcome == AuthAnalyticsOutcome.success,
    );
  }

  /// Records the returned outcome of a Nostr sign-in or key import.
  void recordNostrSignInResult({
    required AuthAnalyticsMethod method,
    required bool success,
    Enum? failureReason,
  }) {
    recordCompleted(
      method: method,
      flow: AuthAnalyticsFlow.signIn,
      outcome: success
          ? AuthAnalyticsOutcome.success
          : AuthAnalyticsOutcome.failure,
      newlyRegistered: false,
      failureReason:
          failureReason ?? AuthAnalyticsFailureReason.nostrSignInFailed,
    );
  }

  void _send(
    String name,
    Map<String, Object> parameters, {
    bool syncIdentity = false,
  }) {
    final sink = _analytics;
    if (sink == null) return;
    unawaited(
      _logSafe(sink, name, parameters, syncIdentity: syncIdentity),
    );
  }

  Future<void> _logSafe(
    AnalyticsEventSink sink,
    String name,
    Map<String, Object> parameters, {
    required bool syncIdentity,
  }) async {
    try {
      if (_collectionAllowed?.call() != true) return;
      if (syncIdentity) {
        try {
          await _syncAuthenticatedIdentity?.call();
        } on Object catch (error) {
          Log.warning(
            'Auth analytics identity sync failed (event=$name, '
            'error=${error.runtimeType})',
            name: 'AuthAnalyticsTracker',
            category: LogCategory.auth,
          );
        }
      }
      await sink.logEvent(name: name, parameters: parameters);
    } on Object catch (error) {
      // The type only: an error's text can carry details we must not log.
      Log.warning(
        'Auth analytics delivery failed (event=$name, '
        'error=${error.runtimeType})',
        name: 'AuthAnalyticsTracker',
        category: LogCategory.auth,
      );
    }
  }
}
