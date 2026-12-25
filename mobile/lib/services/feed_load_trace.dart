// ABOUTME: Owns a single started feed-load performance trace until it reports
// ABOUTME: Keeps completion first-wins so any teardown path can close the trace

import 'dart:async';

import 'package:openvine/observability/performance_operation.dart';
import 'package:openvine/observability/performance_phase_timer.dart';
import 'package:openvine/services/performance_monitoring_service.dart';

/// A started feed-load trace, held by its owner until it reports.
///
/// Starting a trace takes a native handle the plugin only releases on stop, so
/// a load abandoned mid-flight — the owning service is disposed before any
/// completion path runs — would keep a live trace for the process lifetime.
/// Reporting it as `disposed` releases the handle and keeps an honestly
/// attributed sample instead of dropping it (#7151).
class FeedLoadTrace {
  FeedLoadTrace({
    required PerformanceTrace trace,
    required int Function() eventCount,
  }) : _trace = trace,
       _eventCount = eventCount,
       _phases = PerformancePhaseTimer(trace)..startPhase('cache_read_ms');

  final PerformanceTrace _trace;
  final PerformancePhaseTimer _phases;

  /// Read at completion time: the count keeps rising after the trace starts.
  final int Function() _eventCount;

  bool _completed = false;

  /// Advances the breakdown only while this load is still pending.
  void startPhase(String metric) {
    if (_completed) return;
    _phases.startPhase(metric);
  }

  /// Reports the trace under [completion], first caller wins.
  ///
  /// Later callers are no-ops, so an abandoned-load sweep cannot re-attribute
  /// or double-stop a load that already reported.
  void complete(String completion, {int? eventTotal}) {
    if (_completed) return;
    _completed = true;
    try {
      _trace.putAttribute('terminal_phase', _phases.currentPhase ?? 'unknown');
      _phases.finishPhase();
      _trace
        ..setMetric('event_count', eventTotal ?? _eventCount())
        ..putAttribute('completion', completion);
    } finally {
      unawaited(_trace.stop());
    }
  }
}

/// Starts [phase] on [trace] once this future completes successfully.
extension FeedLoadFuturePhase<T> on Future<T> {
  Future<T> startPhaseAfter(FeedLoadTrace trace, String phase) => then((value) {
    trace.startPhase(phase);
    return value;
  });
}

/// Pending feed-load bookkeeping for the owning service.
extension PendingFeedLoadTraces on Map<String, FeedLoadTrace> {
  /// Registers [trace] under [subscriptionId] and returns the function that
  /// releases its entry and reports the trace once.
  void Function(String completion, {int? eventTotal}) track(
    String subscriptionId,
    FeedLoadTrace trace,
  ) {
    this[subscriptionId] = trace;
    return (String completion, {int? eventTotal}) {
      remove(subscriptionId);
      trace.complete(completion, eventTotal: eventTotal);
    };
  }
}

/// One attempt, including work before a subscription id can be claimed.
/// A setup that never starts a load still contributes an outcome.
class FeedSetupTrace {
  FeedSetupTrace(
    PerformanceTraceMonitor monitor, {
    required this.feedType,
    required this.retry,
  }) : _operation = PerformanceOperation(monitor, 'feed_subscription_setup');

  final String feedType;
  final bool retry;
  final PerformanceOperation _operation;
  final _metrics = <String, int>{};
  final _watch = Stopwatch();
  String? _phase;

  void startPhase(String metric) {
    _phase = metric;
    _watch
      ..reset()
      ..start();
  }

  void finishPhase() {
    final phase = _phase;
    if (phase == null) return;
    _watch.stop();
    _metrics[phase] = _watch.elapsedMilliseconds;
    _phase = null;
  }

  void complete(String outcome) {
    finishPhase();
    _operation.finish(
      attributes: {
        'feed_type': feedType,
        'attempt': retry ? 'retry' : 'explicit',
        'outcome': outcome,
      },
      metrics: _metrics,
    );
  }
}
