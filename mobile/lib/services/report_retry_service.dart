// ABOUTME: Delivers durable reports independently of the reporting screen.
// ABOUTME: Retries on reconnect, foreground, and bounded backoff, and gives up on
// ABOUTME: a channel that refuses the report or keeps failing.

import 'dart:async';
import 'dart:math' as math;

import 'package:db_client/db_client.dart';
import 'package:meta/meta.dart';
import 'package:unified_logger/unified_logger.dart';

abstract interface class ReportChannelDriver {
  /// Attempts one delivery of [report] to [channel] and returns whether it
  /// was delivered.
  ///
  /// Throws [ReportChannelRejectedException] when the destination refused the
  /// report itself, so the channel is given up on instead of retried.
  Future<bool> deliverReportChannel(
    PendingReport report,
    ReportChannel channel,
  );
}

/// Thrown by a [ReportChannelDriver] when a destination refused a report, so
/// sending it again would get the same answer.
class ReportChannelRejectedException implements Exception {
  const ReportChannelRejectedException(this.reason);

  /// Why the destination refused the report. Stored on the device only.
  final String reason;

  @override
  String toString() => 'ReportChannelRejectedException: $reason';
}

class ReportRetryConfig {
  const ReportRetryConfig({
    this.maxReportsPerSweep = 25,
    this.initialDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
    this.backoffMultiplier = 2.0,
    this.attemptTimeout = const Duration(seconds: 30),
    this.maxAttemptsPerChannel = 12,
  });

  final int maxReportsPerSweep;
  final Duration initialDelay;
  final Duration maxDelay;
  final double backoffMultiplier;

  /// Bound an attempt so a silent native SDK cannot stop the whole outbox.
  final Duration attemptTimeout;

  /// After this many failed attempts a destination is given up on rather than
  /// retried forever. Sweeps fire on foreground and reconnect, so this spans
  /// many sessions before it trips. Without it, a destination that can never
  /// succeed — a build with no support-ticket credentials, a message the
  /// policy gate refuses — keeps its report row, and the identifying payloads
  /// inside it, on the device for the life of the install.
  final int maxAttemptsPerChannel;

  Duration backoffFor(int attempts) {
    if (attempts <= 0) return Duration.zero;
    var ms = initialDelay.inMilliseconds.toDouble();
    for (var i = 1; i < attempts; i++) {
      ms *= backoffMultiplier;
      if (ms >= maxDelay.inMilliseconds) return maxDelay;
    }
    return Duration(milliseconds: ms.round());
  }
}

/// Each channel retains its pending intent until it delivers the report, refuses
/// it, or has failed [ReportRetryConfig.maxAttemptsPerChannel] times.
/// Connectivity is a wake-up signal, not proof that the relay or support server
/// is reachable.
class ReportRetryService {
  ReportRetryService({
    required ReportChannelDriver driver,
    required PendingReportsDao pendingReportsDao,
    required String userPubkey,
    required Stream<bool> appForegroundStream,
    Stream<void>? retryTriggerStream,
    Stream<void>? reportQueuedStream,
    ReportRetryConfig retryConfig = const ReportRetryConfig(),
    DateTime Function() now = DateTime.now,
    Future<bool> Function()? isOffline,
  }) : _driver = driver,
       _dao = pendingReportsDao,
       _userPubkey = userPubkey,
       _appForegroundStream = appForegroundStream,
       _retryTriggerStream = retryTriggerStream,
       _reportQueuedStream = reportQueuedStream,
       _config = retryConfig,
       _now = now,
       _isOffline = isOffline;

  final ReportChannelDriver _driver;
  final PendingReportsDao _dao;
  final String _userPubkey;
  final Stream<bool> _appForegroundStream;
  final Stream<void>? _retryTriggerStream;

  /// Fires when the driver has just saved a report, so its first attempt
  /// happens now rather than on the next reconnect or foreground transition.
  final Stream<void>? _reportQueuedStream;
  final ReportRetryConfig _config;
  final DateTime Function() _now;

  /// Reports whether the device has no network. Offline, a sweep attempts
  /// nothing and charges nothing: in the foreground each pass otherwise spent
  /// an attempt per channel, and the report was given up on and deleted
  /// undelivered after about 23 minutes (#8389).
  final Future<bool> Function()? _isOffline;
  StreamSubscription<bool>? _foregroundSubscription;
  StreamSubscription<void>? _retrySubscription;
  StreamSubscription<void>? _queuedSubscription;
  Timer? _timer;
  bool _isInitialized = false;
  bool _isSweeping = false;
  bool _foreground = true;
  bool _disposed = false;
  bool _sweepAgain = false;
  bool _forceNext = false;

  bool get isInitialized => _isInitialized;
  @visibleForTesting
  bool get isSweeping => _isSweeping;

  Future<void> initialize() async {
    if (_isInitialized || _disposed) return;
    _isInitialized = true;
    _foregroundSubscription = _appForegroundStream.listen((foreground) {
      _foreground = foreground;
      if (foreground) {
        unawaited(sweep());
      } else {
        _timer?.cancel();
        _timer = null;
      }
    });
    _retrySubscription = _retryTriggerStream?.listen((_) {
      if (_foreground) unawaited(sweep(force: true));
    });
    // A new row is due immediately; rows already in backoff keep their delay.
    _queuedSubscription = _reportQueuedStream?.listen(
      (_) => unawaited(sweep()),
    );
    unawaited(sweep());
  }

  Future<void> dispose() async {
    _disposed = true;
    _isInitialized = false;
    _timer?.cancel();
    _timer = null;
    await _foregroundSubscription?.cancel();
    await _retrySubscription?.cancel();
    await _queuedSubscription?.cancel();
  }

  Future<void> sweep({bool force = false}) async {
    if (_disposed || !_foreground) return;
    if (_isSweeping) {
      _sweepAgain = true;
      _forceNext |= force;
      return;
    }
    _isSweeping = true;
    _timer?.cancel();
    _timer = null;
    var offline = false;
    try {
      final rows = await _dao.getRetryableForUser(userPubkey: _userPubkey);
      // Filter before limiting: an old report in backoff must not starve a
      // newly queued report behind it.
      final due = rows
          .where((row) => force || _delayFor(row) <= Duration.zero)
          .take(_config.maxReportsPerSweep);
      for (final candidate in due) {
        if (_disposed || !_foreground) break;
        // A late acknowledgement may retire a later row during this sweep.
        final row = await _dao.getById(candidate.reportId);
        if (row == null) continue;
        // A sweep can spend time delivering earlier rows. Check again before
        // each report so a mid-sweep disconnect leaves later rows uncharged.
        offline = await _isOfflineSafely();
        if (_disposed || !_foreground) break;
        if (offline) {
          Log.debug(
            'device offline; keeping due reports without charging an attempt',
            name: 'ReportRetryService',
            category: LogCategory.system,
          );
          // Do not arm a timer; reconnect drives the remaining reports.
          break;
        }
        // A hung relay does not hold the support ticket or moderation DM.
        await Future.wait(
          ReportChannel.values
              .where(
                (c) => row.statusOf(c) == PendingReportChannelStatus.pending,
              )
              .map((c) => _driveChannel(row, c)),
        );
        if (_disposed) break;
      }
    } catch (e) {
      Log.warning(
        'Report retry pass failed; pending reports are retained: $e',
        name: 'ReportRetryService',
        category: LogCategory.system,
      );
    } finally {
      _isSweeping = false;
      if (_sweepAgain && !_disposed && _foreground) {
        final forceNext = _forceNext;
        _sweepAgain = false;
        _forceNext = false;
        unawaited(sweep(force: forceNext));
      } else if (!offline) {
        await _scheduleNext();
      }
    }
  }

  /// Probes connectivity, treating a missing or throwing probe as online so a
  /// broken platform channel cannot stall delivery. Mirrors
  /// `DmReactionRetryService._isOfflineSafely`.
  Future<bool> _isOfflineSafely() async {
    final probe = _isOffline;
    if (probe == null) return false;
    try {
      return await probe();
    } on Object catch (e) {
      Log.warning(
        'offline probe failed; assuming online: $e',
        name: 'ReportRetryService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  Duration _delayFor(PendingReport row) {
    final last = row.lastAttemptAt;
    if (last == null) return Duration.zero;
    final attempts = ReportChannel.values
        .where((c) => row.statusOf(c) == PendingReportChannelStatus.pending)
        .map(row.attemptsOf)
        .reduce(math.min);
    return _config.backoffFor(attempts) - _now().difference(last);
  }

  Future<void> _scheduleNext() async {
    if (!_isInitialized || _disposed || !_foreground || _isSweeping) return;
    var delay = _config.maxDelay;
    try {
      final rows = await _dao.getRetryableForUser(userPubkey: _userPubkey);
      if (rows.isEmpty) return;
      for (final row in rows) {
        final remaining = _delayFor(row);
        if (remaining < delay) delay = remaining;
      }
    } catch (e) {
      Log.warning(
        'Could not schedule pending reports: $e',
        name: 'ReportRetryService',
        category: LogCategory.system,
      );
    }
    if (!_isInitialized || _disposed || !_foreground || _isSweeping) return;
    if (delay < _config.initialDelay) delay = _config.initialDelay;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(sweep()));
  }

  Future<void> _driveChannel(PendingReport row, ReportChannel channel) async {
    if (_disposed) return;
    bool delivered;
    ReportChannelRejectedException? rejection;
    try {
      delivered = await _driver
          .deliverReportChannel(row, channel)
          .then((delivered) async {
            // Persist late acknowledgements even after this sweep stops waiting.
            if (delivered) {
              await _dao.markChannelDone(
                reportId: row.reportId,
                channel: channel,
              );
              await _dao.deleteIfDelivered(row.reportId);
            }
            return delivered;
          })
          .timeout(_config.attemptTimeout);
    } on ReportChannelRejectedException catch (e) {
      delivered = false;
      rejection = e;
    } catch (e) {
      delivered = false;
    }
    if (_disposed) return;
    if (delivered) return;

    // `row` is this sweep's snapshot, so count from it rather than re-reading.
    final attempts = row.attemptsOf(channel) + 1;
    if (rejection != null) {
      // Resending gets the same refusal on every sweep, so stop here. The
      // other destinations of the report are unaffected and keep retrying.
      await _dao.markChannelDeadLetter(
        reportId: row.reportId,
        channel: channel,
        error: '${channel.name} refused the report: ${rejection.reason}',
      );
      Log.warning(
        '${channel.name} refused report ${row.reportId}; not retrying it',
        name: 'ReportRetryService',
        category: LogCategory.system,
      );
    } else if (attempts >= _config.maxAttemptsPerChannel) {
      await _dao.markChannelDeadLetter(
        reportId: row.reportId,
        channel: channel,
        error: '${channel.name} delivery gave up after $attempts attempts',
      );
      Log.warning(
        'Gave up delivering ${channel.name} for report ${row.reportId} '
        'after $attempts attempts',
        name: 'ReportRetryService',
        category: LogCategory.system,
      );
    } else {
      await _dao.recordChannelFailure(
        reportId: row.reportId,
        channel: channel,
        error: '${channel.name} delivery failed',
      );
    }
    // Retire the row once nothing is still waiting, whether every destination
    // succeeded or the rest were given up on.
    await _dao.deleteIfSettled(row.reportId);
  }
}
