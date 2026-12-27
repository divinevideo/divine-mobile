import 'dart:async';

/// Serializes people-list cache writes and account cleanup across repositories.
///
/// Repositories and the account-clear port share one coordinator so cleanup
/// cannot finish while an earlier refresh or owner operation can still write
/// a cached row. Followed-list refreshes read outside the queue and recheck
/// follows when applying. Owned-list operations keep relay reads and signing
/// outside this coordinator and recheck their owner generation inside the
/// local cache queue, so account removal never waits on network or signer I/O.
class FollowedPeopleListsWriteCoordinator {
  final _followed = _AccountQueue();
  final _ownedCache = _AccountQueue();
  final Map<String, int> _ownedGenerations = {};
  final Map<String, _FollowedListsRefresh> _refreshes = {};

  /// Shares a relay refresh while at least one caller remains active.
  /// A fully canceled refresh retires permanently; a new caller starts fresh.
  /// An unavailable operation client also retires its query. Live joiners
  /// retry using their own operation instead of accepting that no-op result.
  Future<void> refresh({
    required String viewerPubkey,
    required Future<void> Function(bool Function() isCancelled) operation,
    bool Function()? isCancelled,
    bool Function()? isOperationUnavailable,
  }) {
    final active = _refreshes[viewerPubkey];
    if (active != null && !active.isCancelled) {
      active.callers.add(isCancelled ?? _neverCancelled);
      return _joinRefresh(
        active,
        viewerPubkey: viewerPubkey,
        operation: operation,
        isCancelled: isCancelled,
        isOperationUnavailable: isOperationUnavailable,
      );
    }
    final pending = _FollowedListsRefresh(
      isCancelled ?? _neverCancelled,
      isOperationUnavailable ?? _neverCancelled,
    );
    _refreshes[viewerPubkey] = pending;
    return pending.future =
        Future<void>.sync(
          () => operation(() => pending.isCancelled),
        ).whenComplete(() {
          if (identical(_refreshes[viewerPubkey], pending)) {
            final _ = _refreshes.remove(viewerPubkey);
          }
        });
  }

  // A joining repository may have a live client even if the client which
  // started the shared query retires while that query is in flight.
  Future<void> _joinRefresh(
    _FollowedListsRefresh active, {
    required String viewerPubkey,
    required Future<void> Function(bool Function() isCancelled) operation,
    bool Function()? isCancelled,
    bool Function()? isOperationUnavailable,
  }) async {
    await active.future;
    if (!active.isOperationUnavailable ||
        (isCancelled?.call() ?? false) ||
        (isOperationUnavailable?.call() ?? false)) {
      return;
    }
    await refresh(
      viewerPubkey: viewerPubkey,
      operation: operation,
      isCancelled: isCancelled,
      isOperationUnavailable: isOperationUnavailable,
    );
  }

  static bool _neverCancelled() => false;

  /// Queues [operation] after earlier writes for [viewerPubkey].
  ///
  /// Errors propagate to the caller without poisoning subsequent writes.
  Future<T> run<T>({
    required String viewerPubkey,
    required Future<T> Function() operation,
  }) => _followed.run(viewerPubkey, operation);

  /// Snapshot for a newly constructed repository. An old repository must
  /// never adopt the next session's generation on a later call.
  Map<String, int> snapshotOwnedGenerations() =>
      Map.unmodifiable(_ownedGenerations);

  /// Current owner cache generation, incremented whenever [clearOwned] runs.
  int ownedGeneration(String ownerPubkey) =>
      _ownedGenerations[ownerPubkey] ?? 0;

  /// Runs a local owned-list cache write only if [ownerPubkey] has not been
  /// cleared since [generation] was captured.
  ///
  /// Returns `true` when [operation] ran and `false` when it was skipped.
  Future<bool> writeOwnedIfCurrent({
    required String ownerPubkey,
    required int generation,
    required Future<void> Function() operation,
  }) => _ownedCache.run(ownerPubkey, () async {
    if (ownedGeneration(ownerPubkey) != generation) return false;
    await operation();
    return true;
  });

  /// Invalidates in-flight owned-list cache writes for [ownerPubkey] and runs
  /// [operation] on the owner's local cache queue without waiting for relay
  /// reads or external signing.
  Future<T> clearOwned<T>({
    required String ownerPubkey,
    required Future<T> Function() operation,
  }) => _ownedCache.run(ownerPubkey, () {
    _ownedGenerations[ownerPubkey] = ownedGeneration(ownerPubkey) + 1;
    return operation();
  });
}

class _AccountQueue {
  final Map<String, Future<void>> _tails = {};

  Future<T> run<T>(String account, Future<T> Function() operation) async {
    final previous = _tails[account];
    final completed = Completer<void>();
    final tail = completed.future;
    _tails[account] = tail;
    if (previous != null) await previous;
    try {
      return await operation();
    } finally {
      completed.complete();
      if (identical(_tails[account], tail)) {
        final _ = _tails.remove(account);
      }
    }
  }
}

class _FollowedListsRefresh {
  _FollowedListsRefresh(bool Function() caller, this._isOperationUnavailable)
    : callers = [caller];

  final bool Function() _isOperationUnavailable;
  bool get isOperationUnavailable => _isOperationUnavailable();

  final List<bool Function()> callers;
  late final Future<void> future;
  bool _retired = false;

  bool get isCancelled {
    if (_retired) return true;
    return _retired =
        isOperationUnavailable || callers.every((caller) => caller());
  }
}
