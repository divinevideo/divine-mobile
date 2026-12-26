// ABOUTME: Re-issue policy for feed subscriptions that failed, timed out or
// ABOUTME: were refused by every relay.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// Re-issues the relay requests of [type] using their last-known parameters:
/// those in [requestIds], or all of them when it is null.
typedef FeedResubscribe = Future<void> Function(
  SubscriptionType type,
  Set<String>? requestIds,
);

/// Hands [type] to the relay-ready retry, which owns the wait for a usable
/// relay rather than a usable network.
typedef FeedRelayNotReady = void Function(SubscriptionType type);

/// Re-issues feed subscriptions that failed.
///
/// A subscribe that failed with a connection error, and a feed load whose relay
/// never answered (#7124), need the same thing — re-issue these filters a few
/// times, but only while a relay is reachable — and both need it to stop rather
/// than run for the life of the process. A subscribe that finds no relay at all
/// goes straight to the relay-ready retry, and so does anything waiting here
/// once the pool reads offline. That retry comes back through
/// [retryAfterReconnect].
///
/// The two budgets are deliberately separate. [scheduleWhenOnline] counts
/// re-subscribe *calls that threw*, which bounds a subscribe that cannot even
/// be issued. Writing a REQ to a relay that then stays silent does not throw,
/// so that budget resets on every attempt and cannot bound a silent relay;
/// [recordFeedLoadTimeout] counts consecutive unanswered loads instead, for each
/// request, and is what stops that loop.
///
/// A request every relay refused has no budget: [retryAfterRefusal] keeps
/// asking, with growing pauses, because the relays did answer and most refusals
/// lift with time.
class FeedRetryScheduler {
  FeedRetryScheduler({
    required ConnectionStatusService connectionService,
    required FeedResubscribe resubscribe,
    required FeedRelayNotReady onRelayNotReady,
    this.maxAttempts = 3,
    this.retryDelay = const Duration(seconds: 10),
  }) : _connectionService = connectionService,
       _resubscribe = resubscribe,
       _onRelayNotReady = onRelayNotReady;

  static const _logName = 'FeedRetryScheduler';

  final ConnectionStatusService _connectionService;
  final FeedResubscribe _resubscribe;
  final FeedRelayNotReady _onRelayNotReady;

  /// How often one request is re-issued when it cannot be sent, and how many
  /// timed-out loads in a row still get it re-issued.
  final int maxAttempts;

  /// Gap between attempts within a cycle.
  final Duration retryDelay;

  Timer? _retryTimer;

  /// The requests to re-issue. Each is tried on its own, so one that is still
  /// on its way neither holds up another nor makes it go out twice.
  final Map<_RetryKey, _OnlineRetry> _retries = {};

  /// Feed loads that hit the deadline in a row without the relay ever
  /// answering, by request id. Hashtags and profiles open side by side, so one
  /// that is answered says nothing about the others.
  final Map<String, int> _consecutiveTimeouts = {};

  /// The latest retry of each request every relay refused, by subscription id.
  final Map<String, _RefusalRetry> _refusalRetries = {};

  /// Records that request [requestId] of [type] hit its deadline unanswered,
  /// and reports whether it still has budget to be re-issued.
  ///
  /// Cleared by [clearTimeoutBudget], so a relay that recovers starts over with
  /// a full budget.
  bool recordFeedLoadTimeout(SubscriptionType type, String requestId) {
    final consecutive = (_consecutiveTimeouts[requestId] ?? 0) + 1;
    _consecutiveTimeouts[requestId] = consecutive;
    if (consecutive <= maxAttempts) return true;
    Log.warning(
      'Giving up on ${type.name} request $requestId after $consecutive '
      'consecutive timed-out loads; the next explicit subscribe starts over',
      name: _logName,
      category: LogCategory.video,
    );
    return false;
  }

  /// Clears the consecutive-timeout budget of request [requestId].
  ///
  /// Call when it was actually served — a first event or an EOSE — or when the
  /// user (or another explicit path) asks for it afresh. Without the latter, a
  /// request that exhausted [maxAttempts] stays latched until a load is served,
  /// so a navigate-back after give-up would never re-arm auto-retry.
  void clearTimeoutBudget(String requestId) {
    _consecutiveTimeouts.remove(requestId);
  }

  /// Calls [reopen] after every relay refused request [subscriptionId].
  ///
  /// The pauses are those of [RefusalRetryingSubscription]: they double up to
  /// its longest one, and start over once a retry has stayed open that long.
  ///
  /// [reasonCategory] is the refusal's NIP-01 category. Never pass the relay's
  /// own text, which is logged here and can carry the user's IP address.
  void retryAfterRefusal(
    SubscriptionType type,
    String subscriptionId, {
    required String reasonCategory,
    required Future<void> Function() reopen,
  }) {
    const maxDelay = RefusalRetryingSubscription.defaultMaxDelay;
    // Every request that stayed open starts over, and one that was left since
    // would otherwise be remembered for good.
    final now = clock.now();
    _refusalRetries.removeWhere((_, retry) {
      final reopenedAt = retry.reopenedAt;
      return reopenedAt != null && now.difference(reopenedAt) >= maxDelay;
    });
    final last = _refusalRetries[subscriptionId]?..timer.cancel();
    final doubled = last == null
        ? RefusalRetryingSubscription.defaultInitialDelay
        : last.delay * 2;
    final delay = doubled > maxDelay ? maxDelay : doubled;
    Log.warning(
      'Every relay refused the ${type.name} feed (reason=$reasonCategory); '
      'retrying in ${delay.inSeconds}s',
      name: _logName,
      category: LogCategory.video,
    );
    _refusalRetries[subscriptionId] = _RefusalRetry(
      delay,
      Timer(delay, () => _reopenRefused(type, subscriptionId, reopen)),
    );
  }

  void _reopenRefused(
    SubscriptionType type,
    String subscriptionId,
    Future<void> Function() reopen,
  ) {
    unawaited(
      reopen().catchError((Object error) {
        Log.error(
          'Reopening the refused ${type.name} feed failed: $error',
          name: _logName,
          category: LogCategory.video,
        );
        if (error is RelayNotReadyException) {
          _onRelayNotReady(type);
        } else {
          scheduleWhenOnline(type);
        }
      }),
    );
  }

  /// Records that request [subscriptionId] just went out to the relays.
  ///
  /// What was left of its pause after a refusal would only cut it off, and how
  /// long it stays open counts from here.
  void recordSent(String subscriptionId) {
    _refusalRetries[subscriptionId]
      ?..timer.cancel()
      ..reopenedAt = clock.now();
  }

  /// Forgets what happened to request [subscriptionId], which was left or is
  /// asked for right away: its refusal retry, whose pauses start over with the
  /// shortest one, its timeouts and the retry it waits for on its own.
  void startOver(String subscriptionId) {
    _refusalRetries.remove(subscriptionId)?.timer.cancel();
    clearTimeoutBudget(subscriptionId);
    _retries.removeWhere((key, _) => key.requestId == subscriptionId);
    _stopWhenNothingWaits();
  }

  void _stopWhenNothingWaits() {
    if (_retries.isNotEmpty) return;
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _dropRetries(SubscriptionType type) {
    _retries.removeWhere((key, _) => key.type == type);
    _stopWhenNothingWaits();
  }

  /// Schedule a retry of [subscriptionType] while a relay is reachable: of
  /// request [requestId] alone, or of all its requests when that is null.
  ///
  /// The failed type is recorded so the retry re-establishes the feed that
  /// actually broke (with its original parameters) — previously the retry
  /// hardcoded the discovery feed, so home/hashtag/profile feeds never
  /// recovered through this path.
  ///
  /// A pool that reads offline is handed to the relay-ready retry at once,
  /// and again if it goes offline mid-cycle. Offline means no relay is
  /// reachable (#8331), and a pool that has spent its self-heal budget stays
  /// down until something dials it (#8992); polling `isOnline` here would wait
  /// on a flag that cannot flip without that dial.
  void scheduleWhenOnline(
    SubscriptionType subscriptionType, {
    String? requestId,
  }) {
    if (!_isWholeFeedWaiting(subscriptionType)) {
      if (requestId == null) {
        _retries.removeWhere(
          (key, retry) => key.type == subscriptionType && !retry.isOnItsWay,
        );
      }
      final key = (type: subscriptionType, requestId: requestId);
      _retries.putIfAbsent(key, _OnlineRetry.new).isWantedAgain = true;
    }

    if (_connectionService.isOnline) {
      _retryTimer ??= Timer.periodic(retryDelay, (_) => _retryWaiting());
    } else {
      _handOffToRelayReady();
    }
  }

  /// Whether all of [type] is about to be sent. Once that is on its way, a
  /// request that fails needs a retry of its own: it can have gone out and
  /// failed while another one still reads its cache.
  bool _isWholeFeedWaiting(SubscriptionType type) =>
      _retries[(type: type, requestId: null)]?.isOnItsWay == false;

  /// Re-issues every wanted request of [type] now that a relay is back.
  ///
  /// This replaces the retries that were waiting, which would otherwise cut
  /// off the fresh requests a few seconds later. Their timeouts still count.
  void retryAfterReconnect(SubscriptionType type) {
    _dropRetries(type);
    _send(
      (type: type, requestId: null),
      _retries[(type: type, requestId: null)] = _OnlineRetry(),
    );
  }

  void _retryWaiting() {
    if (!_connectionService.isOnline) {
      _handOffToRelayReady();
      return;
    }
    for (final (key, retry) in [
      for (final entry in _retries.entries) (entry.key, entry.value),
    ]) {
      // Sending the whole feed would cut off a request still on its way.
      final mustWait =
          key.requestId == null &&
          _retries.entries.any(
            (other) => other.key.type == key.type && other.value.isOnItsWay,
          );
      if (!retry.isOnItsWay && !mustWait) _send(key, retry);
    }
  }

  /// Ends the online cycle and hands every waiting feed to the relay-ready
  /// retry, which owns the wait for a usable relay and dials the pool.
  void _handOffToRelayReady() {
    final pending = {for (final key in _retries.keys) key.type};
    _retries.clear();
    _stopWhenNothingWaits();
    Log.info(
      'No relay reachable; handing ${pending.map((t) => t.name).join(", ")} '
      'to the relay-ready retry',
      name: _logName,
      category: LogCategory.video,
    );
    pending.forEach(_onRelayNotReady);
  }

  /// Re-issues what [key] names using its last-known parameters, forcing past
  /// duplicate detection (the dead subscription is still registered after an
  /// onError, so a non-forced call no-ops).
  void _send(_RetryKey key, _OnlineRetry retry) {
    final (:type, :requestId) = key;
    final name = _nameOf(key);
    retry
      ..attempts += 1
      ..isOnItsWay = true
      ..isWantedAgain = false;
    Log.warning(
      'Attempting to resubscribe to $name '
      '(attempt ${retry.attempts}/$maxAttempts)',
      name: _logName,
      category: LogCategory.video,
    );
    unawaited(
      _resubscribe(type, requestId == null ? null : {requestId})
          .then((_) {
            if (retry.isWantedAgain) {
              retry
                ..attempts = 0
                ..isOnItsWay = false;
            } else {
              _forget(key, retry);
            }
            Log.info(
              'Successfully resubscribed to $name',
              name: _logName,
              category: LogCategory.video,
            );
          })
          .catchError((Object e) => _onSendFailed(key, retry, e)),
    );
  }

  void _onSendFailed(_RetryKey key, _OnlineRetry retry, Object error) {
    final (:type, :requestId) = key;
    Log.error(
      'Retry attempt ${retry.attempts} for ${_nameOf(key)} failed: $error',
      name: _logName,
      category: LogCategory.video,
    );
    // Dropped, or replaced by a newer retry, while it was on its way.
    if (!identical(_retries[key], retry)) return;

    if (error is RelayNotReadyException) {
      _dropRetries(type);
      _onRelayNotReady(type);
      return;
    }
    retry.isOnItsWay = false;
    final isCoveredByWholeFeed = requestId != null && _isWholeFeedWaiting(type);
    if (retry.attempts < maxAttempts && !isCoveredByWholeFeed) {
      scheduleWhenOnline(type, requestId: requestId);
      return;
    }
    _forget(key, retry);
    Log.warning(
      'Max retry attempts reached for video feed subscription',
      name: _logName,
      category: LogCategory.video,
    );
  }

  String _nameOf(_RetryKey key) => key.requestId == null
      ? '${key.type.name} feed'
      : '${key.type.name} request ${key.requestId}';

  void _forget(_RetryKey key, _OnlineRetry retry) {
    if (!identical(_retries[key], retry)) return;
    _retries.remove(key);
    _stopWhenNothingWaits();
  }

  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retries.clear();
    for (final retry in _refusalRetries.values) {
      retry.timer.cancel();
    }
    _refusalRetries.clear();
  }
}

/// One request of a feed, or all of them when [requestId] is null.
typedef _RetryKey = ({SubscriptionType type, String? requestId});

/// What the online cycle knows about one [_RetryKey].
class _OnlineRetry {
  int attempts = 0;

  /// Whether its re-issue has started and has not finished yet.
  bool isOnItsWay = false;

  /// Whether it failed again after it was last sent.
  bool isWantedAgain = false;
}

/// One wait before a refused request is sent again.
class _RefusalRetry {
  _RefusalRetry(this.delay, this.timer);

  final Duration delay;
  final Timer timer;

  /// When the request last went out again, by [timer] or by another retry.
  DateTime? reopenedAt;
}
