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
/// never comes here; it goes straight to the relay-ready retry, and so does
/// anything waiting here once the pool reads offline.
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

  /// How many re-issues one cycle may attempt, and how many unanswered loads
  /// in a row a feed may cost before it is left alone.
  final int maxAttempts;

  /// Gap between attempts within a cycle.
  final Duration retryDelay;

  Timer? _retryTimer;

  /// The feeds to re-issue, each with the requests that need it, or null for
  /// all of them.
  final Map<SubscriptionType, Set<String>?> _awaitingRetry = {};
  int _attempts = 0;

  /// Feed loads that hit the deadline in a row without the relay ever
  /// answering, by request id. Hashtags open side by side, so one that is
  /// answered says nothing about the others.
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
      'Giving up on ${type.name} after $consecutive consecutive timed-out '
      'loads; the next explicit subscribe starts over',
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
    _refusalRetries[subscriptionId]?.reopenedAt = clock.now();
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

  /// Forgets what happened to request [subscriptionId], which was left or is
  /// asked for right away: its refusal retry, whose pauses start over with the
  /// shortest one, its timeouts and the retry it waits for on its own.
  void startOver(String subscriptionId) {
    _refusalRetries.remove(subscriptionId)?.timer.cancel();
    clearTimeoutBudget(subscriptionId);
    for (final type in [..._awaitingRetry.keys]) {
      _stopWaiting(type, {subscriptionId});
    }
  }

  /// Takes [requestIds] of [type], or all of them when null, off the waiting
  /// list, and ends the online cycle once nothing waits.
  ///
  /// A type that waits with all its requests keeps waiting when only some of
  /// them are taken off.
  void _stopWaiting(SubscriptionType type, Set<String>? requestIds) {
    final waiting = _awaitingRetry[type];
    if (requestIds == null) {
      _awaitingRetry.remove(type);
    } else if (waiting != null) {
      final left = waiting.difference(requestIds);
      if (left.isEmpty) {
        _awaitingRetry.remove(type);
      } else {
        _awaitingRetry[type] = left;
      }
    }
    if (_awaitingRetry.isEmpty) {
      _retryTimer?.cancel();
      _attempts = 0;
    }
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
    final isWaiting = _awaitingRetry.containsKey(subscriptionType);
    final waiting = _awaitingRetry[subscriptionType];
    _awaitingRetry[subscriptionType] =
        requestId == null || (isWaiting && waiting == null)
        ? null
        : {...?waiting, requestId};

    if (!_connectionService.isOnline) {
      _handOffToRelayReady();
      return;
    }

    // An active cycle keeps its attempt budget. A fresh cycle starts
    // over — previously an exhausted counter was never reset, leaving
    // retries dead for the rest of the session.
    if (_retryTimer?.isActive ?? false) return;
    _attempts = 0;

    _retryTimer = Timer.periodic(retryDelay, (timer) {
      if (!_connectionService.isOnline) {
        _handOffToRelayReady();
        return;
      }
      if (_awaitingRetry.isEmpty || _attempts >= maxAttempts) {
        _awaitingRetry.clear();
        timer.cancel();
        return;
      }

      _attempts++;
      Log.warning(
        'Attempting to resubscribe to '
        '${_awaitingRetry.keys.map((t) => t.name).join(", ")} '
        '(attempt $_attempts/$maxAttempts)',
        name: _logName,
        category: LogCategory.video,
      );

      [..._awaitingRetry.keys].forEach(_retrySubscription);
    });
  }

  /// Ends the online cycle and hands every waiting feed to the relay-ready
  /// retry, which owns the wait for a usable relay and dials the pool.
  void _handOffToRelayReady() {
    final pending = [..._awaitingRetry.keys];
    _awaitingRetry.clear();
    _retryTimer?.cancel();
    _retryTimer = null;
    _attempts = 0;
    Log.info(
      'No relay reachable; handing ${pending.map((t) => t.name).join(", ")} '
      'to the relay-ready retry',
      name: _logName,
      category: LogCategory.video,
    );
    pending.forEach(_onRelayNotReady);
  }

  /// Re-issue the waiting relay requests of [type] using their last-known
  /// parameters, forcing past duplicate detection (the dead subscription
  /// is still registered after an onError, so a non-forced call no-ops).
  void _retrySubscription(SubscriptionType type) {
    final requestIds = _awaitingRetry[type];
    unawaited(
      _resubscribe(type, requestIds)
          .then((_) {
            _stopWaiting(type, requestIds);
            Log.info(
              'Successfully resubscribed to ${type.name} feed',
              name: _logName,
              category: LogCategory.video,
            );
            // What still waits failed while this retry was on its way, so it
            // has not been tried yet.
            if (_awaitingRetry.containsKey(type)) _attempts = 0;
          })
          .catchError((Object e) {
            Log.error(
              'Retry attempt $_attempts for ${type.name} failed: $e',
              name: _logName,
              category: LogCategory.video,
            );
            if (e is RelayNotReadyException) {
              _stopWaiting(type, null);
              _onRelayNotReady(type);
              return;
            }
            if (_attempts >= maxAttempts) {
              _awaitingRetry.clear();
              _retryTimer?.cancel();
              Log.warning(
                'Max retry attempts reached for video feed subscription',
                name: _logName,
                category: LogCategory.video,
              );
            }
          }),
    );
  }

  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _awaitingRetry.clear();
    for (final retry in _refusalRetries.values) {
      retry.timer.cancel();
    }
    _refusalRetries.clear();
  }
}

/// One wait before a refused request is sent again.
class _RefusalRetry {
  _RefusalRetry(this.delay, this.timer);

  final Duration delay;
  final Timer timer;

  /// When the request was sent again, once [timer] has fired.
  DateTime? reopenedAt;
}
