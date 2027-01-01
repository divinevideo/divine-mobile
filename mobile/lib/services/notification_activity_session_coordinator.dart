import 'dart:async';

import 'package:clock/clock.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:openvine/services/ios_background_task_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// Sends only while the captured owner and lifecycle update remain current.
typedef NotificationActivitySend = Future<void> Function(
  String owner,
  NotificationActivityUpdate update,
  bool Function() isCurrent,
);

/// Reports visits and presence independently of analytics and inbox read state.
class NotificationActivitySessionCoordinator {
  /// [stopsUntilReturn] marks errors that may need the person to act outside
  /// the app. Five in a row, the first failure and four retries, stop all
  /// reports until the app regains focus or returns to the foreground.
  NotificationActivitySessionCoordinator({
    required NotificationActivitySend send,
    bool Function(Object error)? stopsUntilReturn,
    BackgroundTaskGuard? backgroundTaskGuard,
    Duration backgroundSendTimeout = defaultBackgroundSendTimeout,
  }) : _send = send,
       _stopsUntilReturn = stopsUntilReturn,
       _backgroundTaskGuard = backgroundTaskGuard,
       _backgroundSendTimeout = backgroundSendTimeout;

  // Server presence expires at 180 seconds. Leave time for a failed refresh
  // to retry without signing another request every minute.
  static const heartbeatInterval = Duration(seconds: 90);

  /// Fallback upper bound on a `background` send attempt so a stalled
  /// transport releases the iOS background task before OS expiration.
  static const defaultBackgroundSendTimeout = Duration(seconds: 6);

  static const _backgroundTaskName = 'notification_activity_background';
  static const _retryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];
  static const _maximumSequence = 2147483647;

  final NotificationActivitySend _send;
  final bool Function(Object error)? _stopsUntilReturn;
  final BackgroundTaskGuard? _backgroundTaskGuard;
  final Duration _backgroundSendTimeout;
  String? _owner;
  String? _sessionId;
  int _sequence = 0;
  int _visit = 0;
  bool _ready = false;
  bool _foreground = false;
  bool _heartbeatPaused = false;
  Duration? _heartbeatAt;
  bool _disposed = false;
  bool _reportingDisabled = false;
  bool _waitingForReturn = false;
  bool _sending = false;
  int _retryCount = 0;
  int _stoppingFailures = 0;
  NotificationActivityUpdate? _pending;
  Timer? _heartbeat;
  Timer? _retry;
  final Stopwatch _elapsed = clock.stopwatch()..start();
  Duration? _retryAt;
  BackgroundTaskHandle? _backgroundTask;
  Future<void>? _acquiringBackgroundTask;
  int _backgroundTaskEpoch = 0;

  bool get _canSend =>
      !_disposed && _ready && (!_foreground || !_heartbeatPaused);

  /// Changes signing readiness without inventing a visit on reconnection.
  void setAccount({required String? owner, required bool ready}) {
    if (_disposed || _reportingDisabled) return;
    final changedOwner = owner != _owner;
    final becameReady = ready && !_ready;
    if (changedOwner) {
      _stopTimers();
      _pending = null;
      _owner = owner;
      _sessionId = owner == null ? null : const Uuid().v4();
      _sequence = 0;
      _visit = _foreground ? 1 : 0;
      _retryCount = 0;
      _heartbeatAt = null;
    }
    _ready = ready && owner != null;
    if (!_ready) {
      _stopTimers();
      _pending = null;
    } else if (_foreground && (changedOwner || becameReady)) {
      _emit(NotificationActivityState.foreground);
    } else if (becameReady && _visit > 0) {
      _emit(NotificationActivityState.background);
    }
  }

  /// Applies real visibility transitions; transient inactive states stay outside.
  void setForeground(bool foreground) {
    if (_disposed || _reportingDisabled || foreground == _foreground) return;
    _foreground = foreground;
    _heartbeat?.cancel();
    _heartbeat = null;
    if (foreground) {
      // App is active in the foreground again; release any held background
      // execution window immediately rather than waiting for an in-flight
      // superseded request to finish.
      _releaseBackgroundTask();
      if (_visit == _maximumSequence) return;
      _visit++;
    } else {
      _heartbeatPaused = false;
    }
    if (!_ready) return;
    if (foreground) {
      _emit(NotificationActivityState.foreground);
    } else if (_sequence > 0 && !_waitingForReturn) {
      _emit(NotificationActivityState.background);
    }
  }

  /// Pauses refreshes during transient focus loss without ending the visit.
  void setHeartbeatPaused({required bool paused}) {
    if (_disposed || _reportingDisabled || paused == _heartbeatPaused) return;
    _heartbeatPaused = paused;
    if (paused) {
      _heartbeat?.cancel();
      _heartbeat = null;
      if (_foreground) {
        _retry?.cancel();
        _retry = null;
      }
    } else if (_ready && _foreground) {
      _waitingForReturn = false;
      _scheduleHeartbeat();
      if (_retryAt == null) {
        unawaited(_drain());
      } else {
        _armRetry();
      }
    }
  }

  void _scheduleHeartbeat() {
    final heartbeatAt = _heartbeatAt;
    if (_heartbeatPaused || heartbeatAt == null) return;
    final remaining = heartbeatAt - _elapsed.elapsed;
    if (remaining <= Duration.zero) {
      // Refresh an overdue lease without advancing the visit or resetting
      // any pending retry.
      _emit(NotificationActivityState.foreground, isHeartbeat: true);
      return;
    }
    _heartbeat = Timer(remaining, () {
      _heartbeat = null;
      _emit(NotificationActivityState.foreground, isHeartbeat: true);
    });
  }

  void _emit(NotificationActivityState state, {bool isHeartbeat = false}) {
    final sessionId = _sessionId;
    if (_disposed || _reportingDisabled || !_ready || sessionId == null) return;
    // Exhausting an integer sequence cannot grant a new visit allowance.
    if (_sequence == _maximumSequence) {
      _stopTimers();
      return;
    }
    // A real transition starts its own backoff; heartbeats keep the failing one.
    if (!isHeartbeat) {
      _waitingForReturn = false;
      _stoppingFailures = 0;
      _retry?.cancel();
      _retry = null;
      _retryAt = null;
      _retryCount = 0;
    }
    if (state == NotificationActivityState.foreground) {
      _heartbeatAt = _elapsed.elapsed + heartbeatInterval;
      _scheduleHeartbeat();
    }
    // Offline visits still advance their epoch, even without emitted updates.
    _sequence = _visit > _sequence ? _visit : _sequence + 1;
    _pending = NotificationActivityUpdate(
      sessionId: sessionId,
      sequence: _sequence,
      visit: _visit,
      state: state,
    );
    if (state == NotificationActivityState.background &&
        _sending &&
        _backgroundTaskGuard != null) {
      // A prior send is still in flight as the app backgrounds; request OS
      // background time immediately so iOS does not suspend before the
      // background update gets its turn.
      unawaited(_ensureBackgroundTask());
    }
    unawaited(_drain());
  }

  Future<void> _ensureBackgroundTask() {
    final guard = _backgroundTaskGuard;
    if (guard == null || _disposed) return Future<void>.value();
    if (_backgroundTask != null) return Future<void>.value();
    final existing = _acquiringBackgroundTask;
    if (existing != null) return existing;

    final epoch = _backgroundTaskEpoch;
    late final Future<void> acquisition;
    acquisition = _acquireBackgroundTask(guard, epoch).whenComplete(() {
      if (identical(_acquiringBackgroundTask, acquisition)) {
        _acquiringBackgroundTask = null;
      }
    });
    _acquiringBackgroundTask = acquisition;
    return acquisition;
  }

  Future<void> _acquireBackgroundTask(
    BackgroundTaskGuard guard,
    int epoch,
  ) async {
    try {
      final handle = await guard.begin(_backgroundTaskName);
      if (handle == null) return;
      if (_disposed || epoch != _backgroundTaskEpoch) {
        await _endBackgroundTaskHandle(handle);
        return;
      }
      _backgroundTask = handle;
    } on Object catch (error) {
      Log.warning(
        'Failed to begin background task for notification activity: $error',
        name: 'NotificationActivity',
        category: LogCategory.system,
      );
    }
  }

  void _releaseBackgroundTask() {
    _backgroundTaskEpoch++;
    _acquiringBackgroundTask = null;
    final handle = _backgroundTask;
    _backgroundTask = null;
    if (handle != null) {
      unawaited(_endBackgroundTaskHandle(handle));
    }
  }

  Future<void> _endBackgroundTaskHandle(BackgroundTaskHandle handle) async {
    try {
      await handle.end();
    } on Object catch (error) {
      Log.warning(
        'Failed to end background task for notification activity: $error',
        name: 'NotificationActivity',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _drain() async {
    if (_sending || _reportingDisabled || !_canSend || _retryAt != null) {
      return;
    }
    _sending = true;
    try {
      while (_canSend) {
        final update = _pending;
        final owner = _owner;
        if (update == null || owner == null) return;
        final isBackground =
            update.state == NotificationActivityState.background;
        var attemptTimedOut = false;
        bool isPendingUpdate() =>
            !_disposed &&
            _ready &&
            owner == _owner &&
            identical(update, _pending);
        bool isCurrent() => !attemptTimedOut && _canSend && isPendingUpdate();

        if (isBackground) {
          if (_backgroundTaskGuard != null) {
            await _ensureBackgroundTask();
            if (!isCurrent()) continue;
          }
        } else {
          _releaseBackgroundTask();
        }

        try {
          final sendFuture = _send(owner, update, isCurrent);
          if (isBackground) {
            await sendFuture.timeout(
              _backgroundSendTimeout,
              onTimeout: () {
                attemptTimedOut = true;
                throw TimeoutException(
                  'Background notification activity timed out',
                  _backgroundSendTimeout,
                );
              },
            );
          } else {
            await sendFuture;
          }
          if (isCurrent()) {
            _pending = null;
            _retryCount = 0;
            _stoppingFailures = 0;
          }
        } on Object catch (error) {
          if (!_disposed &&
              error is FunnelcakeApiException &&
              error.statusCode == 410) {
            _reportingDisabled = true;
            _pending = null;
            _stopTimers();
            Log.info(
              'Activity reporting disabled by the server until app restart',
              name: 'NotificationActivity',
              category: LogCategory.system,
            );
            return;
          }
          if (!isPendingUpdate()) continue;
          _stoppingFailures = (_stopsUntilReturn?.call(error) ?? false)
              ? _stoppingFailures + 1
              : 0;
          final retries = _foreground
              ? _stoppingFailures <= _retryDelays.length
              : _retryCount < _retryDelays.length;
          if (retries) {
            final delay =
                _retryDelays[_retryCount.clamp(0, _retryDelays.length - 1)];
            if (_retryCount < _retryDelays.length) _retryCount++;
            Log.warning(
              'Activity report failed (${error.runtimeType}); '
              'retry in ${delay.inSeconds}s',
              name: 'NotificationActivity',
              category: LogCategory.system,
            );
            _retryAt = _elapsed.elapsed + delay;
            _armRetry();
          } else {
            _waitingForReturn = true;
            _stopTimers();
            Log.warning(
              'Activity report failed (${error.runtimeType}); '
              'no more retries until the app returns',
              name: 'NotificationActivity',
              category: LogCategory.system,
            );
          }
          return;
        }
      }
    } finally {
      _sending = false;
      _releaseBackgroundTask();
    }
  }

  void _armRetry() {
    final retryAt = _retryAt;
    if (retryAt == null || !_canSend) return;
    final remaining = retryAt - _elapsed.elapsed;
    if (remaining <= Duration.zero) {
      _retryAt = null;
      unawaited(_drain());
      return;
    }
    _retry ??= Timer(remaining, () {
      _retry = null;
      _retryAt = null;
      unawaited(_drain());
    });
  }

  void _stopTimers() {
    _heartbeat?.cancel();
    _heartbeat = null;
    _retry?.cancel();
    _retry = null;
    _retryAt = null;
  }

  /// Retires signing callbacks and stops all scheduled network work.
  void dispose() {
    _disposed = true;
    _pending = null;
    _stopTimers();
    _releaseBackgroundTask();
  }
}
