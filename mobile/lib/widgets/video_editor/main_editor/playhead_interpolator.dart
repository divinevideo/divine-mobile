// ABOUTME: Frame-by-frame playhead clock between the native player's coarse
// ABOUTME: position reports, so timed layers move with the picture.

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:openvine/utils/video_editor_playhead.dart';
import 'package:openvine/widgets/video_editor/main_editor/playhead_step_scheduler.dart';

/// Advances the layer-overlay play time one video frame at a time between the
/// native player's position reports.
///
/// The native player reports position only ~5×/s (`addPeriodicTimeObserver`,
/// 0.2 s), and the overlay's enter/leave animations are driven solely by the
/// play time — so at the raw report rate they visibly step. Each report
/// re-[anchor]s this clock (correcting drift); between reports it steps
/// forward from the anchor by the wall-clock elapsed, scaled by playback
/// speed and clamped to the composition's duration — or, when the anchor
/// asks for it, wrapped around the duration like the looping player.
///
/// It steps only at the start of each frame on the editor's 30 fps grid, the
/// times the export renders the layers at, and at the composition's end:
/// every step redraws the whole editor, and stepping on every display refresh
/// drew 88 frames a second on a 120 Hz phone for a 30 fps picture (#11766).
///
/// Runs only while playing. The owner calls [stop] the moment playback ends or
/// a seek / trim / drag gesture takes over the play time, so the interpolator
/// can never overwrite a target those paths pinned.
///
/// Positions in and out are in the player's own (composite) space; mapping to
/// editor-timeline space is the owner's job.
class PlayheadInterpolator {
  /// Creates an interpolator stepping on frames of [vsync].
  ///
  /// [createStopwatch] is the seam for driving the clock from fake time in
  /// tests (`clock.stopwatch`); production keeps the monotonic [Stopwatch].
  PlayheadInterpolator({
    required TickerProvider vsync,
    required this.onTick,
    required this.onAdvancingChanged,
    Stopwatch Function() createStopwatch = Stopwatch.new,
  }) : _stopwatch = createStopwatch() {
    _steps = PlayheadStepScheduler(vsync: vsync, onStep: _onStep);
  }

  /// Receives the player-space position of each frame the playhead reaches:
  /// the start of the frame, or the duration once the clock parks there.
  final ValueChanged<Duration> onTick;

  /// Reports whether this clock is advancing the playhead: `true` on every
  /// [anchor], `false` on every [stop] — including redundant ones, so the
  /// owner's notifier is always written from the same place.
  final ValueChanged<bool> onAdvancingChanged;

  final Stopwatch _stopwatch;
  late final PlayheadStepScheduler _steps;

  /// Authoritative player position captured at the last [anchor].
  Duration _anchor = Duration.zero;

  /// Player playback-speed multiplier captured at the last [anchor].
  double _speed = 1;

  /// Player duration captured at the last [anchor], clamping interpolation.
  Duration _maxDuration = Duration.zero;

  /// Whether interpolation wraps around [_maxDuration] instead of stopping.
  bool _wrap = false;

  /// Whether the clock is running, from an [anchor] to the next [stop].
  bool _isRunning = false;

  /// The position the last step passed to [onTick], so a re-anchor that lands
  /// on the same frame does not report it twice.
  Duration? _lastTick;

  /// Whether the clock is running.
  bool get isActive => _isRunning;

  /// Captures an authoritative player report as the interpolation anchor,
  /// restarts the wall-clock used to advance from it, and (re)starts
  /// stepping.
  ///
  /// A non-positive [speed] is treated as 1×: the player reports `0` while
  /// paused, and interpolating at 0× would freeze the overlay.
  ///
  /// With [wrap] the clock loops around [maxDuration] instead of parking
  /// there until the next report: on a loop of a few frames the park would
  /// be most of the loop.
  void anchor({
    required Duration position,
    required double speed,
    required Duration maxDuration,
    bool wrap = false,
  }) {
    _anchor = position;
    _speed = speed > 0 ? speed : 1;
    _maxDuration = maxDuration;
    _wrap = wrap;
    _stopwatch
      ..reset()
      ..start();
    _isRunning = true;
    _scheduleNextStep();
    onAdvancingChanged(true);
  }

  /// Stops advancing the play time. Safe to call when already stopped.
  void stop() {
    _stopwatch.stop();
    _isRunning = false;
    _lastTick = null;
    _steps.cancel();
    onAdvancingChanged(false);
  }

  /// Releases the step scheduler. The instance cannot be reused afterwards.
  void dispose() {
    _isRunning = false;
    _steps.dispose();
  }

  Duration get _position => interpolatePlayheadPosition(
    anchor: _anchor,
    elapsed: _stopwatch.elapsed,
    speed: _speed,
    maxDuration: _maxDuration,
    wrap: _wrap,
  );

  /// Whether the clock has run into the end and waits there for a report.
  bool _isParked(Duration position) =>
      _maxDuration <= Duration.zero || (!_wrap && position >= _maxDuration);

  void _onStep() {
    final position = _position;
    final tick = _isParked(position) ? position : playheadFrameStart(position);
    if (tick != _lastTick) {
      _lastTick = tick;
      onTick(tick);
    }
    _scheduleNextStep();
  }

  void _scheduleNextStep() {
    final position = _position;
    if (_isParked(position)) return;
    _steps.scheduleIn(
      playheadStepDelay(position: position, end: _maxDuration, speed: _speed),
    );
  }
}
