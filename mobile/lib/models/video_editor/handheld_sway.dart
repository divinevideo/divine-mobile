// ABOUTME: How far the handheld sway moves and rolls the picture at a moment,
// ABOUTME: as the native HandheldSway objects compute it, for the picker tile.

import 'dart:math' as math;

/// How far the handheld sway moves and rolls the picture at each moment of a
/// loop [loopSeconds] long, as the native `HandheldSway` on Android, iOS and
/// macOS computes it; the picker tile sways with it.
///
/// Each of its three channels, sideways, up and down and the roll, is value
/// noise read along a closed circle: a slow drift and a faster, weaker wobble.
/// The circle's length is how many cells of noise the sway passes in one
/// loop, so it drifts as fast whatever the loop's length and comes back to
/// where it began at the loop's end: an effect over the whole video loops
/// without a jump. Each channel is centred on its average over the loop, so
/// the picture sways around where it stands, and [bound] holds the furthest
/// it goes, which the renderers zoom in by just enough to keep the frame's
/// edges out of view.
///
/// [speed] scales how fast it drifts, and [roll] how far it rolls, both as
/// shares of the default.
class HandheldSway {
  /// The sway of a loop [loopSeconds] long; one of zero or less lasts
  /// [defaultLoopSeconds].
  HandheldSway({required double loopSeconds, this.speed = 1, this.roll = 1})
    : loopSeconds = loopSeconds > 0 ? loopSeconds : defaultLoopSeconds {
    final samples = [
      for (var i = 0; i < boundSamples; i++) _raw(i / boundSamples),
    ];
    final mean = [
      for (var c = 0; c < 3; c++)
        samples.fold(0.0, (sum, sample) => sum + sample[c]) / boundSamples,
    ];
    _mean = mean;
    var bounds = const [0.0, 0.0, 0.0];
    for (final sample in samples) {
      bounds = [
        for (var c = 0; c < 3; c++)
          math.max(bounds[c], (sample[c] - mean[c]).abs()),
      ];
    }
    final scales = _scales;
    bound = (
      x: boundMargin * bounds[0] * scales[0],
      y: boundMargin * bounds[1] * scales[1],
      roll: boundMargin * bounds[2] * scales[2],
    );
  }

  /// How far the picture moves at full intensity: sideways and up or down,
  /// as shares of the frame's shorter side, and the roll, in radians (1.5°).
  static const reachX = 0.025;
  static const reachY = 0.02;
  static const double rollRadians = 1.5 * math.pi / 180;

  /// Cells of noise the drift and the wobble pass each second at the
  /// default speed, and the wobble's share of each channel.
  static const driftCellsPerSecond = 0.6;
  static const wobbleCellsPerSecond = 1.8;
  static const wobbleShare = 0.3;

  /// Where each channel's drift and wobble read the noise, picked so that the
  /// three move about as much for videos of one and a half to six seconds.
  static const offsets = [
    [61.4, 189.3, 2.1, 79.6],
    [142.4, 121.5, 166.6, 130.0],
    [174.5, 193.6, 172.4, 120.5],
  ];

  /// How many moments of the loop the average and [bound] are taken over, and
  /// how much [bound] is widened to cover the peaks between them.
  static const boundSamples = 256;
  static const boundMargin = 1.01;

  /// The loop of a sway whose window is unknown: the longest video.
  static const defaultLoopSeconds = 6.3;

  /// How long one loop of the sway lasts, in seconds.
  final double loopSeconds;

  /// How fast it drifts, and how far it rolls, as shares of the default.
  final double speed;
  final double roll;

  /// The furthest the picture moves sideways and up or down, as shares of
  /// the frame's shorter side, and rolls, in radians, over the loop at full
  /// intensity.
  late final ({double x, double y, double roll}) bound;

  late final List<double> _mean;

  List<double> get _scales => [reachX, reachY, rollRadians * roll];

  /// Where the picture stands [seconds] into the loop at full intensity:
  /// moved to the right and up, as shares of the frame's shorter side, and
  /// rolled anticlockwise, in radians.
  ({double x, double y, double roll}) at(double seconds) {
    final raw = _raw(seconds / loopSeconds);
    final scales = _scales;
    return (
      x: (raw[0] - _mean[0]) * scales[0],
      y: (raw[1] - _mean[1]) * scales[1],
      roll: (raw[2] - _mean[2]) * scales[2],
    );
  }

  /// The three channels [share] of the way through the loop, from -1 to 1.
  List<double> _raw(double share) {
    final angle = 2 * math.pi * (share - share.floorToDouble());
    double loop(double cellsPerSecond, double x, double y) {
      final radius = cellsPerSecond * speed * loopSeconds / (2 * math.pi);
      return 2 *
              _valueNoise(
                x + radius * math.cos(angle),
                y + radius * math.sin(angle),
              ) -
          1;
    }

    return [
      for (final offset in offsets)
        (loop(driftCellsPerSecond, offset[0], offset[1]) +
                wobbleShare *
                    loop(wobbleCellsPerSecond, offset[2], offset[3])) /
            (1 + wobbleShare),
    ];
  }
}

/// Value noise over a lattice of [_hash] values, eased with the quintic fade,
/// so the sway changes speed without a jolt as it passes a cell.
double _valueNoise(double x, double y) {
  final ix = x.floorToDouble();
  final iy = y.floorToDouble();
  final fx = _fade(x - ix);
  final fy = _fade(y - iy);
  final a = _hash(ix, iy);
  final b = _hash(ix + 1, iy);
  final c = _hash(ix, iy + 1);
  final d = _hash(ix + 1, iy + 1);
  final bottom = a + (b - a) * fx;
  final top = c + (d - c) * fx;
  return bottom + (top - bottom) * fy;
}

double _fade(double t) => t * t * t * (t * (6 * t - 15) + 10);

double _fract(double x) => x - x.floorToDouble();

/// Dave Hoskins' "hash without sine", 0 to 1.
double _hash(double x, double y) {
  var a = _fract(x * 0.1031);
  var b = _fract(y * 0.1031);
  var c = _fract(x * 0.1031);
  final d = a * (b + 33.33) + b * (c + 33.33) + c * (a + 33.33);
  a += d;
  b += d;
  c += d;
  return _fract((a + b) * c);
}
