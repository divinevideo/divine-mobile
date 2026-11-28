import 'dart:async';

import 'package:clock/clock.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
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
  NotificationActivitySessionCoordinator({
    required NotificationActivitySend send,
  }) : _send = send;

  // Server presence expires at 180 seconds. Leave time for a failed refresh
  // to retry without signing another request every minute.
  static const heartbeatInterval = Duration(seconds: 90);
  static const _retryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];
  static const _maximumSequence = 2147483647;

  final NotificationActivitySend _send;
  String? _owner;
  String? _sessionId;
  int _sequence = 0;
  int _visit = 0;
  bool _ready = false;
  bool _foreground = false;
  bool _heartbeatPaused = false;
  DateTime? _lastForegroundReport;
  bool _disposed = false;
  bool _reportingDisabled = false;
  bool _sending = false;
  int _retryCount = 0;
  NotificationActivityUpdate? _pending;
  Timer? _heartbeat;
  Timer? _retry;
  final Stopwatch _retryClock = clock.stopwatch()..start();
  Duration? _retryAt;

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
      _lastForegroundReport = null;
    }
    _ready = ready && owner != null;
    if (!_ready) {
      _stopTimers();
      _pending = null;
    } else if (_foreground && (changedOwner || becameReady)) {
      _emit(NotificationActivityState.foreground);
      _startHeartbeat();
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
      if (_visit == _maximumSequence) return;
      _visit++;
    }
    if (!_ready) return;
    if (foreground) {
      _emit(NotificationActivityState.foreground);
      _startHeartbeat();
    } else if (_sequence > 0) {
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
      final lastReport = _lastForegroundReport;
      if (lastReport == null ||
          clock.now().difference(lastReport) >= heartbeatInterval) {
        // An inactive window may outlive server presence. Refresh on return
        // without advancing the visit or restarting any failing backoff.
        _emit(NotificationActivityState.foreground, isHeartbeat: true);
      }
      _startHeartbeat();
      if (_retryAt == null) {
        unawaited(_drain());
      } else {
        _armRetry();
      }
    }
  }

  void _startHeartbeat() {
    if (_heartbeatPaused) return;
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(heartbeatInterval, (_) {
      if (_ready && _foreground) {
        _emit(NotificationActivityState.foreground, isHeartbeat: true);
      }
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
      _retry?.cancel();
      _retry = null;
      _retryAt = null;
      _retryCount = 0;
    }
    if (state == NotificationActivityState.foreground) {
      _lastForegroundReport = clock.now();
    }
    // Offline visits still advance their epoch, even without emitted updates.
    _sequence = _visit > _sequence ? _visit : _sequence + 1;
    _pending = NotificationActivityUpdate(
      sessionId: sessionId,
      sequence: _sequence,
      visit: _visit,
      state: state,
    );
    unawaited(_drain());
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
        bool isPendingUpdate() =>
            !_disposed &&
            _ready &&
            owner == _owner &&
            identical(update, _pending);
        bool isCurrent() => _canSend && isPendingUpdate();
        try {
          await _send(owner, update, isCurrent);
          if (isCurrent()) {
            _pending = null;
            _retryCount = 0;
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
          if (_foreground || _retryCount < _retryDelays.length) {
            final delay =
                _retryDelays[_retryCount.clamp(0, _retryDelays.length - 1)];
            if (_retryCount < _retryDelays.length) _retryCount++;
            Log.warning(
              'Activity report failed (${error.runtimeType}); '
              'retry in ${delay.inSeconds}s',
              name: 'NotificationActivity',
              category: LogCategory.system,
            );
            _retryAt = _retryClock.elapsed + delay;
            _armRetry();
          } else {
            Log.warning(
              'Activity report failed (${error.runtimeType}); '
              'background retries exhausted',
              name: 'NotificationActivity',
              category: LogCategory.system,
            );
          }
          return;
        }
      }
    } finally {
      _sending = false;
    }
  }

  void _armRetry() {
    final retryAt = _retryAt;
    if (retryAt == null || !_canSend) return;
    final remaining = retryAt - _retryClock.elapsed;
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
  }
}
