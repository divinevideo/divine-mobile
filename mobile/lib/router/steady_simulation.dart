// ABOUTME: Route animation that never skips ahead over a slow frame, so a
// ABOUTME: heavy page still shows where its transition starts.

import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Runs from 0 to 1 in [duration], or back to 0, but moves on by at most
/// [maxStep] per frame.
///
/// A page's first frames can take long to build. An animation following the
/// clock would skip its start for them, which is the part that shows where a
/// picture flying into the page comes from. This one takes a little longer
/// instead.
class SteadySimulation extends Simulation {
  SteadySimulation({required Duration duration})
    : this._(duration: duration, from: 0, to: 1);

  /// Runs back to 0 from [from], at the speed that takes [duration] from 1.
  SteadySimulation.back({required Duration duration, required double from})
    : this._(duration: duration, from: from, to: 0);

  SteadySimulation._({
    required Duration duration,
    required double from,
    required double to,
  }) : _from = from,
       _to = to,
       _perSecond = Duration.microsecondsPerSecond / duration.inMicroseconds,
       _length =
           (to - from).abs() *
           duration.inMicroseconds /
           Duration.microsecondsPerSecond;

  /// Two frames at 60 Hz: one dropped frame passes unnoticed.
  static const double maxStep = 2 / 60;

  final double _from;
  final double _to;
  final double _perSecond;

  /// How long it runs without a slow frame, in seconds.
  final double _length;
  double _lastTime = 0;
  double _elapsed = 0;

  double get _velocity => _to < _from ? -_perSecond : _perSecond;

  @override
  double x(double time) {
    final step = time - _lastTime;
    _lastTime = time;
    if (step > 0) _elapsed += step < maxStep ? step : maxStep;
    return _elapsed >= _length ? _to : _from + _elapsed * _velocity;
  }

  @override
  double dx(double time) => isDone(time) ? 0 : _velocity;

  @override
  bool isDone(double time) => _elapsed >= _length;
}
