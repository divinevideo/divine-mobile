// ABOUTME: Owns retries for incomplete moderation label history.
// ABOUTME: Coalesces identities while keeping retry timers cancellable.
import 'dart:async';

import 'package:openvine/utils/async_utils.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Retries history reads until they recover or their owner disposes this queue.
///
/// [reload] returns the identities whose history still needs recovery. It owns
/// identity/generation checks for reads already in flight when [remove] runs.
class ModerationLabelHistoryRecovery {
  ModerationLabelHistoryRecovery({
    required Future<Set<String>> Function(Set<String>) reload,
    Duration initialDelay = const Duration(seconds: 2),
    Duration maxDelay = const Duration(minutes: 1),
  }) : _reload = reload,
       _initialDelay = initialDelay,
       _maxDelay = maxDelay,
       _nextDelay = initialDelay {
    if (initialDelay <= Duration.zero) {
      throw ArgumentError.value(
        initialDelay,
        'initialDelay',
        'Must be positive',
      );
    }
    if (maxDelay < initialDelay) {
      throw ArgumentError.value(
        maxDelay,
        'maxDelay',
        'Must be at least initialDelay',
      );
    }
  }

  final Future<Set<String>> Function(Set<String>) _reload;
  final Duration _initialDelay;
  final Duration _maxDelay;
  final _async = AsyncScope(debugName: 'ModerationLabelHistoryRecovery');
  final _pending = <String>{};
  Duration _nextDelay;
  bool _running = false;
  bool _immediate = false;
  bool _disposed = false;

  /// Coalesces requests without losing faults reported during a current read.
  void request(Iterable<String> pubkeys, {bool immediately = false}) {
    if (_disposed) return;
    _pending.addAll(pubkeys);
    _immediate = _immediate || immediately;
    _start();
  }

  /// Stops scheduled recovery for [pubkey].
  void remove(String pubkey) {
    _pending.remove(pubkey);
    if (_pending.isEmpty) {
      _nextDelay = _initialDelay;
      _immediate = false;
      _async.cancelAll();
    }
  }

  /// Cancels waits and discards results from any read already in flight.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _pending.clear();
    _async.dispose();
  }

  void _start() {
    if (_disposed || _running || _pending.isEmpty) return;
    _running = true;
    runDetached(
      _run(),
      'recover moderation label history',
      logName: 'ModerationLabelHistoryRecovery',
      category: LogCategory.system,
    );
  }

  Future<void> _run() async {
    try {
      while (!_disposed && _pending.isNotEmpty) {
        // A newly settled live-only REQ needs its first history immediately;
        // subsequent failed reads still use the same bounded retry schedule.
        if (!_immediate) await _async.delay(_nextDelay);
        _immediate = false;
        if (_disposed || _pending.isEmpty) return;

        // A fresh set receives requests during this read, even for a key in
        // this batch: a new fault must outlive a successful older read.
        final batch = Set<String>.unmodifiable(_pending);
        _pending.clear();
        Set<String> retry;
        try {
          retry = await _reload(batch);
        } catch (_) {
          if (_disposed) return;
          // Errors can contain label payloads, so log the failure without
          // serializing the exception or history being recovered.
          Log.warning(
            'Moderation history recovery failed; retrying with backoff',
            name: 'ModerationLabelHistoryRecovery',
            category: LogCategory.system,
          );
          retry = batch;
        }
        if (_disposed) return;
        _pending.addAll(retry);
        _nextDelay = retry.isEmpty
            ? _initialDelay
            : boundedLabelRecoveryDelay(
                baseDelay: _nextDelay,
                maxDelay: _maxDelay,
                attempt: 1,
              );
      }
    } on AsyncCancelledException {
      // Removing the last pending key or disposing owns this stop signal.
    } finally {
      _running = false;
      // A request can arrive after cancellation but before this loop unwinds.
      _start();
    }
  }
}

/// Owns reconnect backoff independently of preview completeness evidence.
class ModerationLabelTailRecovery {
  ModerationLabelTailRecovery({
    required Duration initialDelay,
    required Duration maxDelay,
    required bool Function(int generation) isCurrent,
    required void Function() reconnect,
  }) : _initialDelay = initialDelay,
       _maxDelay = maxDelay,
       _isCurrent = isCurrent,
       _reconnect = reconnect;

  final Duration _initialDelay;
  final Duration _maxDelay;
  final bool Function(int generation) _isCurrent;
  final void Function() _reconnect;
  Timer? _timer;
  int _attempt = 0;
  bool _disposed = false;

  bool schedule(int generation, {bool dropped = false, Object? error}) {
    if (_disposed || _timer != null || !_isCurrent(generation)) return false;
    final delay = boundedLabelRecoveryDelay(
      baseDelay: _initialDelay,
      maxDelay: _maxDelay,
      attempt: _attempt,
    );
    if (dropped) {
      final reason = error == null
          ? 'stream closed'
          : 'subscription error: $error';
      Log.warning(
        'Moderation label tail dropped ($reason)',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
      Log.info(
        'Re-subscribing to moderation labels in ${delay.inSeconds}s',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    }
    _timer = Timer(delay, () {
      _timer = null;
      if (!_disposed && _isCurrent(generation)) _reconnect();
    });
    _attempt++;
    return true;
  }

  void resetBackoff() => _attempt = 0;

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    cancel();
  }
}

/// Doubles a recovery delay per attempt, clamped before arithmetic can overflow.
///
/// Nonpositive bases remain immediate for callers that explicitly allow them.
/// The queue itself requires a positive delay to prevent an endless retry spin.
Duration boundedLabelRecoveryDelay({
  required Duration baseDelay,
  required Duration maxDelay,
  required int attempt,
}) {
  if (baseDelay <= Duration.zero) return Duration.zero;
  if (baseDelay >= maxDelay) return maxDelay;
  var current = baseDelay.inMicroseconds;
  final maximum = maxDelay.inMicroseconds;
  for (var step = 0; step < attempt; step++) {
    // Comparing against remaining headroom avoids overflowing on doubling.
    if (current >= maximum - current) return maxDelay;
    current *= 2;
  }
  return Duration(microseconds: current);
}
