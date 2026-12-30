// ABOUTME: Schedules redials for relays that stay down, at growing intervals.
// ABOUTME: Owns the timers only; RelayManager decides what is down and dials.

import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';

/// Keeps trying relays that stayed down after the SDK's own quick reconnects.
///
/// Each relay waits about 30 seconds, then 1, 2 and 4 minutes, then 5 minutes
/// between dials. The waits are spread at random so that clients which lost
/// the same relay together do not all come back to it at once (#11977).
///
/// A relay that accepts a connection and closes it again is also retried by
/// the SDK, which adds its few quick attempts to each of these dials.
class RelayRedialer {
  /// [dial] starts a connection attempt and returns whether it did; a relay
  /// that is already being dialled is left alone. [canDial] is asked right
  /// before each attempt, and a refusal does not lengthen the next wait.
  RelayRedialer({
    required bool Function(String url) dial,
    Future<bool> Function()? canDial,
  }) : _dial = dial,
       _canDial = canDial;

  static const _firstDelay = Duration(seconds: 30);
  static const _maxDelay = Duration(minutes: 5);

  /// Each wait is the nominal delay plus or minus this share of it.
  static const _jitter = 0.2;

  /// A connection has to last this long before the waits start over, so a
  /// relay that accepts and drops every connection is not dialled forever at
  /// the shortest interval.
  static const _stableConnection = Duration(minutes: 1);

  final bool Function(String url) _dial;
  final Future<bool> Function()? _canDial;
  final _random = Random();
  final _relays = <String, _RedialState>{};
  bool _paused = false;

  /// Records that [url] has no connection. Repeated reports do not move a
  /// redial that is already scheduled.
  void relayDown(String url) {
    final relay = _relays.putIfAbsent(url, _RedialState.new);
    final connectedAt = relay.connectedAt;
    if (connectedAt != null &&
        clock.now().difference(connectedAt) >= _stableConnection) {
      relay.dials = 0;
    }
    relay
      ..connectedAt = null
      ..isDown = true;
    _schedule(url, relay);
  }

  /// Records that [url] is connected.
  void relayUp(String url) {
    _relays.putIfAbsent(url, _RedialState.new)
      ..cancel()
      ..isDown = false
      ..connectedAt ??= clock.now();
  }

  /// Starts the waits for [url] over, for a caller that dials it now.
  void restart(String url) {
    final relay = _relays[url];
    if (relay == null) return;
    relay
      ..cancel()
      ..dials = 0;
    _schedule(url, relay);
  }

  /// Stops redialling [url] and forgets its history.
  void forget(String url) => _relays.remove(url)?.cancel();

  /// Holds every redial until [resume].
  void pause() {
    _paused = true;
    for (final relay in _relays.values) {
      relay.cancel();
    }
  }

  /// Schedules the relays that are down again.
  void resume() {
    _paused = false;
    _relays.forEach(_schedule);
  }

  void _schedule(String url, _RedialState relay) {
    if (_paused || !relay.isDown || relay.timer != null) return;
    relay.timer = Timer(
      _delayAfter(relay.dials),
      () => unawaited(_redial(url, relay)),
    );
  }

  Future<void> _redial(String url, _RedialState relay) async {
    final timer = relay.timer;
    final allowed = await _canDial?.call() ?? true;
    // The relay came back, was removed or was rescheduled during the check.
    if (!identical(relay.timer, timer)) return;
    relay.timer = null;
    if (allowed && _dial(url)) relay.dials++;
    _schedule(url, relay);
  }

  Duration _delayAfter(int dials) {
    var delay = _firstDelay;
    for (var i = 0; i < dials && delay < _maxDelay; i++) {
      delay *= 2;
    }
    if (delay > _maxDelay) delay = _maxDelay;
    return delay * (1 - _jitter + 2 * _jitter * _random.nextDouble());
  }
}

class _RedialState {
  /// The scheduled redial. It stays set while that redial is being checked.
  Timer? timer;

  /// Redials since the last connection that lasted.
  int dials = 0;
  bool isDown = false;
  DateTime? connectedAt;

  void cancel() {
    timer?.cancel();
    timer = null;
  }
}
