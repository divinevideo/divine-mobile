// ABOUTME: Flushes durable account state at startup, foreground and reconnect.
// ABOUTME: Coalesces overlapping triggers and stops callbacks after disposal.

import 'dart:async';

class AccountSyncLifecycle {
  AccountSyncLifecycle({
    required List<Future<void> Function()> flushers,
    required Future<void> Function() flushDmReadState,
    required Stream<Set<String>> connectedRelays,
  }) : _flushers = flushers,
       _flushDmReadState = flushDmReadState {
    var previous = const <String>{};
    _subscription = connectedRelays.listen((connected) {
      final wasOffline = previous.isEmpty;
      final hasNewConnection = connected.any(
        (relay) => !previous.contains(relay),
      );
      previous = connected;
      if (!hasNewConnection) return;
      // The DM repository queues its own follow-up if a send is in flight.
      unawaited(_runFlusher(_flushDmReadState));
      if (wasOffline) unawaited(_flushAccountState());
    });
    unawaited(flush());
  }

  final List<Future<void> Function()> _flushers;
  final Future<void> Function() _flushDmReadState;
  StreamSubscription<Set<String>>? _subscription;
  Future<void>? _inFlight;
  bool _closed = false;
  bool _rerunRequested = false;

  Future<void> flush() => Future.wait([
    _flushAccountState(),
    _runFlusher(_flushDmReadState),
  ]);

  Future<void> _flushAccountState() {
    if (_closed) return Future<void>.value();
    final inFlight = _inFlight;
    if (inFlight != null) {
      _rerunRequested = true;
      return inFlight;
    }
    return _inFlight = _drain().whenComplete(() {
      _inFlight = null;
      _rerunRequested = false;
    });
  }

  Future<void> _drain() async {
    await _runAccountFlushers();
    // A foreground/reconnect edge during an unavailable transport must retry
    // once after it settles. Bound the trailing pass so status chatter cannot
    // turn this into a permanent sync loop.
    if (!_closed && _rerunRequested) {
      _rerunRequested = false;
      await _runAccountFlushers();
    }
  }

  Future<void> _runAccountFlushers() => Future.wait(_flushers.map(_runFlusher));

  Future<void> _runFlusher(Future<void> Function() flusher) async {
    if (_closed) return;
    try {
      await flusher();
    } on Object {
      // Each repository retains its own durable retry intent. Independent
      // protocols start together, including when one relay query stalls.
    }
  }

  void close() {
    _closed = true;
    unawaited(_subscription?.cancel());
  }
}
