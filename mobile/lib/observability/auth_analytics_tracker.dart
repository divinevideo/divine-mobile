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
  verificationRequired('verification_required');

  const AuthAnalyticsOutcome(this.wireValue);

  final String wireValue;
}

/// Logs `auth_method_started` and `auth_method_completed` through the existing
/// [AnalyticsEventSink] (which obeys the Firebase consent gate).
class AuthAnalyticsTracker {
  /// Creates a tracker forwarding events to [analytics].
  const AuthAnalyticsTracker({required AnalyticsEventSink analytics})
    : _analytics = analytics;

  /// No-op tracker for tests and callers without analytics configured.
  const AuthAnalyticsTracker.noop() : _analytics = null;

  static const startedEvent = 'auth_method_started';
  static const completedEvent = 'auth_method_completed';

  final AnalyticsEventSink? _analytics;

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
  /// [failureReason] must be a bounded, non-identifying token (for example an
  /// enum `.name`) and is only attached when [outcome] is
  /// [AuthAnalyticsOutcome.failure].
  void recordCompleted({
    required AuthAnalyticsMethod method,
    required AuthAnalyticsFlow flow,
    required AuthAnalyticsOutcome outcome,
    bool? newlyRegistered,
    String? failureReason,
  }) {
    final params = <String, Object>{
      'method': method.wireValue,
      'flow': flow.wireValue,
      'outcome': outcome.wireValue,
    };
    if (newlyRegistered != null && outcome == AuthAnalyticsOutcome.success) {
      params['newly_registered'] = newlyRegistered ? 1 : 0;
    }
    if (outcome == AuthAnalyticsOutcome.failure &&
        failureReason != null &&
        failureReason.isNotEmpty) {
      params['failure_reason'] = _sanitizeToken(failureReason);
    }
    _send(completedEvent, params);
  }

  void _send(String name, Map<String, Object> parameters) {
    final sink = _analytics;
    if (sink == null) return;
    unawaited(_logSafe(sink, name, parameters));
  }

  Future<void> _logSafe(
    AnalyticsEventSink sink,
    String name,
    Map<String, Object> parameters,
  ) async {
    try {
      await sink.logEvent(name: name, parameters: parameters);
    } on Object {
      Log.warning(
        'Auth analytics delivery failed (event=$name)',
        name: 'AuthAnalyticsTracker',
        category: LogCategory.auth,
      );
    }
  }

  static final RegExp _nonTokenChars = RegExp('[^a-zA-Z0-9_]');

  static String _sanitizeToken(String value) {
    final cleaned = value.replaceAll(_nonTokenChars, '_');
    if (cleaned.length <= 40) return cleaned;
    return cleaned.substring(0, 40);
  }
}
