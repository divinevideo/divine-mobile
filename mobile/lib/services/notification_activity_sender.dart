import 'dart:async';

import 'package:clock/clock.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:openvine/services/nip98_auth_service.dart';

/// Signs visibility updates for the captured owner immediately before sending.
class NotificationActivitySender {
  NotificationActivitySender({
    required FunnelcakeApiClient client,
    required Nip98AuthService authService,
    Duration backgroundTimeout = defaultBackgroundTimeout,
  }) : _client = client,
       _authService = authService,
       _backgroundTimeout = backgroundTimeout;

  /// Tight per-request budget for `background` updates so a stalled socket or
  /// remote signer cannot hold an iOS background task until OS expiration.
  static const defaultBackgroundTimeout = Duration(seconds: 5);

  final FunnelcakeApiClient _client;
  final Nip98AuthService _authService;
  final Duration _backgroundTimeout;

  /// Discards superseded lifecycle work and signatures from retired accounts.
  Future<void> send(
    String owner,
    NotificationActivityUpdate update,
    bool Function() isCurrent,
  ) async {
    var timedOut = false;
    bool current() =>
        !timedOut && isCurrent() && _authService.isCurrentOwner(owner);
    if (!current()) return;

    final isBackground = update.state == NotificationActivityState.background;
    final elapsed = isBackground ? (clock.stopwatch()..start()) : null;

    final Nip98Token? token;
    try {
      final tokenFuture = _authService.createAuthToken(
        url: _client.notificationActivityUri.toString(),
        method: HttpMethod.post,
        payload: update.body,
        reuseCached: false,
        allowUserInteraction: false,
      );
      token = isBackground
          ? await tokenFuture.timeout(_backgroundTimeout)
          : await tokenFuture;
    } on TimeoutException {
      timedOut = true;
      throw FunnelcakeTimeoutException(
        _client.notificationActivityUri.toString(),
      );
    }

    if (!current()) return;
    if (token == null || token.signedEvent.pubkey != owner) {
      throw const Nip98AuthException(
        'Notification activity signer unavailable',
      );
    }

    Duration? requestTimeout;
    if (isBackground) {
      final remaining = _backgroundTimeout - elapsed!.elapsed;
      if (remaining <= Duration.zero) {
        timedOut = true;
        throw FunnelcakeTimeoutException(
          _client.notificationActivityUri.toString(),
        );
      }
      requestTimeout = remaining;
    }

    try {
      await _client.recordNotificationActivity(
        update,
        authHeaders: {'Authorization': token.authorizationHeader},
        isCurrent: current,
        timeout: requestTimeout,
      );
    } on FunnelcakeTimeoutException {
      timedOut = true;
      rethrow;
    }
  }
}
