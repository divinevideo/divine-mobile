// ABOUTME: Priority concurrency limiter for NostrClient one-shot relay queries.
// ABOUTME: Reserves foreground slots so background work never starves UI reads.

import 'dart:async';
import 'dart:collection';

/// Priority of a one-shot relay query competing for `NostrClient`'s query pool.
///
/// Foreground UI queries ([high] and [normal]) are admitted ahead of [low]
/// background queries and always retain reserved concurrency slots so
/// background work (such as DM history drains, catch-up debt walks, or
/// background sync) cannot starve interactive screens or thumbnail checks.
enum QueryPriority {
  /// Interactive foreground reads whose latency directly delays visible UI
  /// (such as content-warning checks gating visible previews).
  high,

  /// Standard foreground reads (feeds, profiles, follow lists).
  normal,

  /// Background maintenance and sync reads (DM history drain, catch-up debt
  /// walks, background inbox checks) that must yield to foreground UI.
  low,
}

final Object _queryPriorityZoneKey = Object();

/// Returns the [QueryPriority] active in the current [Zone], defaulting to
/// [QueryPriority.normal] when no [runWithNostrQueryPriority] scope is active.
QueryPriority currentNostrQueryPriority() =>
    Zone.current[_queryPriorityZoneKey] as QueryPriority? ??
    QueryPriority.normal;

/// Runs [body] inside a [Zone] whose default `NostrClient` query priority is
/// [priority]. Explicit `priority:` arguments passed to individual query calls
/// still take precedence over the zone default.
R runWithNostrQueryPriority<R>(QueryPriority priority, R Function() body) =>
    runZoned(body, zoneValues: {_queryPriorityZoneKey: priority});

/// A granted slot in a [PriorityQueryPool]. Must be released via [release].
class PriorityPoolResource {
  PriorityPoolResource._(this._onRelease);

  final void Function() _onRelease;
  bool _released = false;

  /// Releases this slot back to the pool. Idempotent.
  void release() {
    if (_released) return;
    _released = true;
    _onRelease();
  }
}

/// A pending or granted slot acquisition in a [PriorityQueryPool].
class PriorityPoolLease {
  PriorityPoolLease._({
    required this.future,
    required void Function() onCancel,
  }) : _onCancel = onCancel;

  /// Completes with the granted [PriorityPoolResource] once a slot is
  /// available.
  final Future<PriorityPoolResource> future;
  final void Function() _onCancel;

  /// Removes this request from the wait queue if it has not been granted yet,
  /// or releases the resource if it was already granted.
  void cancel() => _onCancel();
}

/// Bounded concurrency pool with strict priority ordering and reserved
/// foreground capacity.
class PriorityQueryPool {
  /// Creates a pool allowing at most [maxConcurrent] simultaneous leases.
  ///
  /// When [maxConcurrent] is at least 3, 2 slots are reserved for
  /// [QueryPriority.high] and [QueryPriority.normal] queries so
  /// [QueryPriority.low] background queries can occupy at most
  /// `maxConcurrent - 2` slots.
  /// When [maxConcurrent] is 2, 1 slot is reserved for foreground queries.
  /// When [maxConcurrent] is 1, low-priority queries can still run when idle,
  /// while foreground waiters are always admitted first.
  PriorityQueryPool(this.maxConcurrent, {int? reservedForForeground})
    : assert(maxConcurrent >= 1, 'maxConcurrent must be at least 1'),
      reservedForForeground =
          reservedForForeground ??
          (maxConcurrent >= 3
              ? 2
              : maxConcurrent == 2
              ? 1
              : 0) {
    assert(
      this.reservedForForeground >= 0 &&
          this.reservedForForeground < maxConcurrent,
      'reservedForForeground must be in [0, maxConcurrent)',
    );
  }

  /// Maximum number of simultaneously active leases across all priorities.
  final int maxConcurrent;

  /// Number of slots withheld from [QueryPriority.low] queries so foreground
  /// work can always proceed immediately.
  final int reservedForForeground;

  /// Maximum concurrent leases available to [QueryPriority.low] queries.
  int get lowPriorityLimit => maxConcurrent - reservedForForeground;

  final Queue<_PoolWaiter> _highWaiters = Queue<_PoolWaiter>();
  final Queue<_PoolWaiter> _normalWaiters = Queue<_PoolWaiter>();
  final Queue<_PoolWaiter> _lowWaiters = Queue<_PoolWaiter>();

  int _active = 0;
  int _activeLow = 0;
  bool _closed = false;
  Completer<void>? _closeCompleter;

  /// Whether [close] has been called.
  bool get isClosed => _closed;

  /// Acquires a slot at [priority].
  ///
  /// If the caller abandons the wait (for example due to a timeout or ended
  /// `ReadScope`), call [PriorityPoolLease.cancel] so the waiter is removed
  /// immediately rather than sitting in the queue.
  PriorityPoolLease request({
    QueryPriority priority = QueryPriority.normal,
  }) {
    if (_canAcquire(priority)) {
      final resource = _allocate(priority);
      return PriorityPoolLease._(
        future: Future<PriorityPoolResource>.value(resource),
        onCancel: resource.release,
      );
    }

    final waiter = _PoolWaiter(priority);
    _queueFor(priority).addLast(waiter);
    return PriorityPoolLease._(
      future: waiter.completer.future,
      onCancel: () {
        if (waiter.grantedResource case final resource?) {
          resource.release();
          return;
        }
        if (waiter.cancelled) return;
        waiter.cancelled = true;
        _queueFor(priority).remove(waiter);
      },
    );
  }

  /// Marks this pool closed and returns a future that completes once all
  /// currently active leases have been released.
  ///
  /// Queued waiters are woken immediately so callers checking [isClosed] can
  /// release and fail fast without waiting for in-flight work.
  Future<void> close() {
    if (_closed) {
      return _closeCompleter?.future ?? Future<void>.value();
    }
    _closed = true;
    _wakeAllWaitersForClose();
    if (_active == 0) {
      return Future<void>.value();
    }
    return (_closeCompleter ??= Completer<void>()).future;
  }

  bool _canAcquire(QueryPriority priority) {
    if (_active >= maxConcurrent) return false;
    if (priority == QueryPriority.low && _activeLow >= lowPriorityLimit) {
      return false;
    }
    return true;
  }

  PriorityPoolResource _allocate(QueryPriority priority) {
    _active++;
    if (priority == QueryPriority.low) _activeLow++;
    return PriorityPoolResource._(() {
      _active--;
      if (priority == QueryPriority.low) _activeLow--;
      _drain();
      if (_closed && _active == 0) {
        final completer = _closeCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      }
    });
  }

  Queue<_PoolWaiter> _queueFor(QueryPriority priority) => switch (priority) {
    QueryPriority.high => _highWaiters,
    QueryPriority.normal => _normalWaiters,
    QueryPriority.low => _lowWaiters,
  };

  void _drain() {
    if (_closed) {
      _wakeAllWaitersForClose();
      return;
    }
    while (_active < maxConcurrent) {
      final waiter = _nextEligibleWaiter();
      if (waiter == null) break;
      final resource = _allocate(waiter.priority);
      waiter.grantedResource = resource;
      waiter.completer.complete(resource);
    }
  }

  _PoolWaiter? _nextEligibleWaiter() {
    final high = _popLive(_highWaiters);
    if (high != null) return high;
    final normal = _popLive(_normalWaiters);
    if (normal != null) return normal;
    if (_activeLow < lowPriorityLimit) {
      return _popLive(_lowWaiters);
    }
    return null;
  }

  _PoolWaiter? _popLive(Queue<_PoolWaiter> queue) {
    while (queue.isNotEmpty) {
      final waiter = queue.removeFirst();
      if (!waiter.cancelled) return waiter;
    }
    return null;
  }

  void _wakeAllWaitersForClose() {
    for (final queue in [_highWaiters, _normalWaiters, _lowWaiters]) {
      while (queue.isNotEmpty) {
        final waiter = queue.removeFirst();
        if (waiter.cancelled) continue;
        final resource = _allocate(waiter.priority);
        waiter.grantedResource = resource;
        waiter.completer.complete(resource);
      }
    }
  }
}

class _PoolWaiter {
  _PoolWaiter(this.priority);

  final QueryPriority priority;
  final Completer<PriorityPoolResource> completer =
      Completer<PriorityPoolResource>();
  bool cancelled = false;
  PriorityPoolResource? grantedResource;
}
