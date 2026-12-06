// ABOUTME: Delivers the editor's playback steps in a frame at wall-clock times
// ABOUTME: its owner picks, instead of asking for a frame on every refresh.

import 'dart:async';

import 'package:flutter/scheduler.dart';

/// Runs [onStep] in the first frame after a delay its owner picks.
///
/// A running [Ticker] asks for a frame on every display refresh, and every
/// frame redraws the whole editor. While a 30 fps preview played, the
/// playhead clock and the timeline's glide kept a 120 Hz phone drawing 88
/// frames a second (#11766). The editor's playback clocks step once per
/// frame of the video instead: a [Timer] waits until the next step is due,
/// then a [Ticker] runs it in the next frame.
///
/// The ticker still matters: a step waits while tickers are muted, behind a
/// route that covers the editor or with the app in the background, and is
/// delivered once they run again. Nothing is scheduled meanwhile.
class PlayheadStepScheduler {
  /// Creates a scheduler that runs [onStep] on frames of [vsync].
  PlayheadStepScheduler({
    required TickerProvider vsync,
    required this.onStep,
  }) : _vsync = vsync;

  /// Called once per scheduled step, inside a frame.
  final VoidCallback onStep;

  final TickerProvider _vsync;
  Timer? _timer;
  Ticker? _ticker;

  /// Whether a step is scheduled or waiting for its frame.
  bool get isScheduled => _timer != null || (_ticker?.isActive ?? false);

  /// Runs [onStep] in the first frame after [delay], replacing a step that is
  /// scheduled but not yet due.
  ///
  /// A step already waiting for its frame is kept and runs first; its owner
  /// schedules the next one from there.
  void scheduleIn(Duration delay) {
    _timer?.cancel();
    _timer = null;
    if (_ticker?.isActive ?? false) return;
    // Timers count whole milliseconds. Rounding down would run the step just
    // before the time it is due.
    final milliseconds =
        (delay.inMicroseconds / Duration.microsecondsPerMillisecond).ceil();
    _timer = Timer(Duration(milliseconds: milliseconds), _requestFrame);
  }

  /// Drops the step that is scheduled or waiting for its frame.
  void cancel() {
    _timer?.cancel();
    _timer = null;
    if (_ticker?.isActive ?? false) _ticker!.stop();
  }

  /// Releases the timer and the ticker. The instance cannot be reused
  /// afterwards.
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _ticker?.dispose();
    _ticker = null;
  }

  void _requestFrame() {
    _timer = null;
    final ticker = _ticker ??= _vsync.createTicker(_onFrame);
    if (!ticker.isActive) ticker.start();
  }

  void _onFrame(Duration _) {
    // Stopped before the step, so the step can schedule the next one.
    _ticker!.stop();
    onStep();
  }
}
