// ABOUTME: Coordinates complete storage operations with a process-wide file lease
// ABOUTME: Nested backend operations retain ordering inside the owning transaction

import 'dart:async';
import 'dart:io';

/// A storage operation may contain multiple platform calls that must not be
/// interleaved with another process's read/modify/write operation.
abstract interface class StorageTransaction {
  Future<T> run<T>(Future<T> Function() operation);
}

/// Cooperating processes use the same persistent lock file. Never delete or
/// replace it: doing so would let a new process lock a different file identity.
/// Current Windows secure-storage calls run on the main isolate; the local
/// queue also excludes concurrent calls in that isolate.
class FileStorageTransaction implements StorageTransaction {
  FileStorageTransaction(this.lockFile);

  final File lockFile;
  final Object _zoneKey = Object();
  Future<void> _tail = Future<void>.value();

  @override
  Future<T> run<T>(Future<T> Function() operation) async {
    final inherited = Zone.current[_zoneKey] as _TransactionLease?;
    if (inherited != null && inherited.active) return operation();

    final previous = _tail;
    final finished = Completer<void>();
    _tail = finished.future;
    await previous;
    try {
      await lockFile.parent.create(recursive: true);
      final file = await lockFile.open(mode: FileMode.append);
      try {
        await file.lock(FileLock.blockingExclusive);
        final lease = _TransactionLease();
        try {
          return await runZoned(operation, zoneValues: {_zoneKey: lease});
        } finally {
          // An unawaited callback must acquire a new lease after its originating
          // transaction returns. Finish any already-enqueued platform calls
          // before releasing this one.
          lease.active = false;
          await lease.tail;
          await file.unlock();
        }
      } finally {
        await file.close();
      }
    } finally {
      finished.complete();
    }
  }

  /// The Windows backend rewrites a complete map per platform call. Even
  /// sibling calls inside one transaction (for example Future.wait cleanup)
  /// must therefore run in sequence.
  Future<T> runPlatformOperation<T>(Future<T> Function() operation) => run(() {
    final lease = Zone.current[_zoneKey]! as _TransactionLease;
    return lease.enqueue(operation);
  });
}

class _TransactionLease {
  bool active = true;
  Future<void> tail = Future<void>.value();

  Future<T> enqueue<T>(Future<T> Function() operation) async {
    final previous = tail;
    final finished = Completer<void>();
    tail = finished.future;
    await previous;
    try {
      return await operation();
    } finally {
      finished.complete();
    }
  }
}
