// ABOUTME: Serializes device credential mutations across OAuth clients.
// ABOUTME: Supports awaited nested work without retaining an expired lease.

import 'dart:async';

/// An async transaction shared by every adapter for the same credential store.
/// All nested work must be awaited before its enclosing operation completes.
class CredentialTransaction {
  final Object _zoneKey = Object();
  Future<void>? _tail;

  bool get isHeldByCurrentContext =>
      (Zone.current[_zoneKey] as _CredentialLease?)?.active ?? false;

  Future<T> run<T>(Future<T> Function() operation) {
    if (isHeldByCurrentContext) return Future<T>.sync(operation);

    final previous = _tail;
    final finished = Completer<void>();
    _tail = finished.future;
    return () async {
      if (previous != null) await previous;
      final lease = _CredentialLease();
      try {
        return await runZoned(
          () => Future<T>.sync(operation),
          zoneValues: {_zoneKey: lease},
        );
      } finally {
        lease.active = false;
        // Do not keep a completed Future tied to a caller's Zone alive when
        // the queue is idle (that Zone may stop scheduling, e.g. widget tests).
        if (identical(_tail, finished.future)) _tail = null;
        finished.complete();
      }
    }();
  }
}

class _CredentialLease {
  bool active = true;
}
