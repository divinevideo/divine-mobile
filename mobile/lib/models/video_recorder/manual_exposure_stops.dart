// ABOUTME: The ISO and shutter speed steps of the manual exposure sliders
// ABOUTME: Third stops inside the camera's ranges, ordered dark to bright

import 'dart:math' as math;

/// The values the manual ISO and shutter speed sliders step through.
///
/// Both run in third stops, the steps a camera's own dials use, from the
/// darker end to the brighter one: ISO from low to high, shutter speed from
/// fast to slow. A camera's limits rarely land on a standard value, so a
/// range's own ends are steps too.
abstract final class ManualExposureStops {
  /// Standard ISO values in third stops.
  static const List<double> _isoThirdStops = [
    25, 32, 40, 50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, //
    800, 1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400, 8000, 10000,
    12800, 16000, 20000, 25600,
  ];

  /// Standard shutter speeds in third stops, as fractions of a second from
  /// 1/16000 to 1/30; the recorder runs at 30 fps, so none is longer.
  static const List<int> _shutterDenominators = [
    16000, 12800, 10000, 8000, 6400, 5000, 4000, 3200, 2500, 2000, 1600, //
    1250, 1000, 800, 640, 500, 400, 320, 250, 200, 160, 125, 100, 80, 60,
    50, 40, 30,
  ];

  /// A value closer than this many stops to a standard one is that one.
  static const double _sameStop = 1 / 6;

  /// The ISO steps from [min] to [max], or an empty list for no range.
  static List<double> isoStops({required double min, required double max}) {
    if (min <= 0 || max <= min) return const [];
    return _withEnds(_isoThirdStops, min, max);
  }

  /// The shutter speed steps from [min] to [max], fastest first, or an empty
  /// list for no range.
  static List<Duration> shutterStops({
    required Duration min,
    required Duration max,
  }) {
    if (min <= Duration.zero || max <= min) return const [];
    final stops = _withEnds(
      [
        for (final denominator in _shutterDenominators)
          (Duration.microsecondsPerSecond / denominator).roundToDouble(),
      ],
      min.inMicroseconds.toDouble(),
      max.inMicroseconds.toDouble(),
    );
    return [for (final us in stops) Duration(microseconds: us.round())];
  }

  /// The index of the step in [stops] nearest to [value], measured in stops
  /// rather than linearly, or 0 for an empty list.
  static int nearestIndex(List<double> stops, double value) {
    if (stops.isEmpty || value <= 0) return 0;
    var nearest = 0;
    var distance = double.infinity;
    for (var i = 0; i < stops.length; i++) {
      final next = _stopsBetween(stops[i], value);
      if (next < distance) {
        nearest = i;
        distance = next;
      }
    }
    return nearest;
  }

  /// The index of the step in [stops] nearest to [value]; see
  /// [nearestIndex].
  static int nearestShutterIndex(List<Duration> stops, Duration value) =>
      nearestIndex(
        [for (final stop in stops) stop.inMicroseconds.toDouble()],
        value.inMicroseconds.toDouble(),
      );

  /// The denominator a shutter speed shows as: 60 for 1/60 of a second.
  ///
  /// A duration that whole microseconds only round off a standard speed,
  /// such as 156 µs for 1/6400, shows as that speed.
  static int shutterDenominator(Duration duration) {
    if (duration.inMicroseconds <= 0) return 0;
    final exact = Duration.microsecondsPerSecond / duration.inMicroseconds;
    for (final denominator in _shutterDenominators) {
      if ((exact / denominator - 1).abs() < _roundingSlack) return denominator;
    }
    return exact.round();
  }

  /// How far whole microseconds can move the fastest standard speed,
  /// 1/16000 at 62.5 µs, off its value.
  static const double _roundingSlack = 0.01;

  /// The [standard] values inside [min] to [max], with [min] and [max]
  /// themselves where no standard value is within [_sameStop] of them.
  static List<double> _withEnds(List<double> standard, double min, double max) {
    final inside = standard
        .where(
          (stop) =>
              stop > min &&
              stop < max &&
              _stopsBetween(stop, min) >= _sameStop &&
              _stopsBetween(stop, max) >= _sameStop,
        )
        .toList();
    return [min, ...inside, max];
  }

  static double _stopsBetween(double a, double b) =>
      (math.log(a / b) / math.ln2).abs();
}
