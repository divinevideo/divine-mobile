// ABOUTME: Paces looping decorations at 30 steps a second on a time grid
// ABOUTME: every instance shares, so decorations on one screen share frames.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

/// How often looping decorations, such as the floating profile badges and the
/// supporter halo, move.
///
/// Every step redraws the whole screen. Slow decorative motion looks as
/// smooth at 30 steps a second as at the display rate, and at the display
/// rate an idle profile drew as much power as video playback on a 120 Hz
/// phone (#11764).
const ambientMotionStepInterval = Duration(
  microseconds: Duration.microsecondsPerSecond ~/ 30,
);

/// The longest time between two steps.
///
/// Timers count whole milliseconds, so a step can trail its boundary by up to
/// one; a test waiting for a step waits this long.
@visibleForTesting
const ambientMotionLongestStepGap = Duration(
  microseconds:
      Duration.microsecondsPerSecond ~/ 30 +
      Duration.microsecondsPerMillisecond,
);

/// Whether the app has a view that can draw, so looping decorations may move.
///
/// A ticker stops by itself whenever frames are disabled; a stepper does not,
/// so its owner checks this on every lifecycle change.
bool get ambientMotionAppVisible =>
    switch (WidgetsBinding.instance.lifecycleState) {
      AppLifecycleState.paused ||
      AppLifecycleState.hidden ||
      AppLifecycleState.detached => false,
      _ => true,
    };

/// Calls [onStep] every [ambientMotionStepInterval] while running.
///
/// Steps land on multiples of the interval since the epoch, not since
/// [start], so running steppers fire within about a millisecond of each other
/// and the decorations they move are usually drawn in one frame. Two steppers
/// on their own phases would ask for up to 60 frames a second between them.
///
/// Unlike a ticker, a stepper keeps running while the app is in the
/// background, so its owner stops it there.
class AmbientMotionStepper {
  AmbientMotionStepper(this.onStep);

  /// Called on each step with the current time and the time since the
  /// previous step, or since [start] for the first one.
  ///
  /// The elapsed time is never negative, even when the device clock is set
  /// back.
  final void Function(DateTime now, Duration elapsed) onStep;

  Timer? _timer;
  DateTime _previous = DateTime.fromMicrosecondsSinceEpoch(0);

  /// Whether steps are being delivered.
  bool get isRunning => _timer != null;

  /// Starts stepping; does nothing while already running.
  void start() {
    if (_timer != null) return;
    _previous = clock.now();
    _scheduleNext();
  }

  /// Stops stepping; does nothing while stopped.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _scheduleNext() {
    final now = clock.now().microsecondsSinceEpoch;
    final interval = ambientMotionStepInterval.inMicroseconds;
    final next = (now ~/ interval + 1) * interval;
    // Timers count whole milliseconds. Rounding down would fire just before
    // the boundary and schedule the same boundary again.
    final delay = ((next - now) / Duration.microsecondsPerMillisecond).ceil();
    _timer = Timer(Duration(milliseconds: delay), _step);
  }

  void _step() {
    _scheduleNext();
    final now = clock.now();
    final sincePrevious = now.difference(_previous);
    final elapsed = sincePrevious.isNegative ? Duration.zero : sincePrevious;
    _previous = now;
    onStep(now, elapsed);
  }
}
