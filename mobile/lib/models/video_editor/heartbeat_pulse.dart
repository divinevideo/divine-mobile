// ABOUTME: How hard the heartbeat pumps the picture and swells its red
// ABOUTME: vignette at a moment of one beat, as the native renderers compute.

import 'dart:math' as math;

/// How one beat of the heartbeat plays out, as the native `HeartbeatPulse` on
/// Android, iOS and macOS computes it; the picker tile shows it at
/// [tileSeconds].
///
/// A beat is a lub-dub: a strong pulse, then, [dubSeconds] later, a weaker
/// one. Each pulse rises within a few hundredths of a second and dies away
/// over the next tenths. The picture pumps in with each pulse ([pumpAt]), the
/// dub [dubPump] as far as the lub, and the red vignette swells with each,
/// more slowly ([swellAt]). Both ease to nothing over the last fifth of a
/// second of the beat's [beatSeconds], so one beat ends where the next starts.
///
/// The renderers stretch or squeeze the beat to how long one hit lasts; see
/// `HitTimingSettings`.
abstract final class HeartbeatPulse {
  /// How long one beat's own animation lasts: about 86 beats a minute, a fast
  /// heart that still leaves room to tell the lub from the dub.
  static const beatSeconds = 0.7;

  /// How long after the lub the dub comes.
  static const dubSeconds = 0.24;

  /// How long each pulse takes to pump the picture in all the way, and to
  /// swell the vignette all the way.
  static const pumpRiseSeconds = 0.045;
  static const swellRiseSeconds = 0.07;

  /// How far the dub pumps the picture in, and swells the vignette, as shares
  /// of the lub.
  static const dubPump = 0.65;
  static const dubSwell = 0.8;

  /// When the beat starts easing to nothing.
  static const easeOutSeconds = 0.5;

  /// Seconds into the beat at which the picker tile shows it: the lub at its
  /// strongest.
  static const tileSeconds = 0.05;

  /// How far the picture is pumped in [seconds] into the beat, 0 to 1.
  static double pumpAt(double seconds) =>
      (_pulse(seconds, pumpRiseSeconds) +
          dubPump * _pulse(seconds - dubSeconds, pumpRiseSeconds)) *
      _easeOut(seconds);

  /// How far the vignette has swollen [seconds] into the beat, 0 to 1.
  static double swellAt(double seconds) =>
      math.min(
        1,
        _pulse(seconds, swellRiseSeconds) +
            dubSwell * _pulse(seconds - dubSeconds, swellRiseSeconds),
      ) *
      _easeOut(seconds);

  /// A pulse [seconds] after it started that peaks at 1 after [rise] and dies
  /// away exponentially: none before it starts.
  static double _pulse(double seconds, double rise) {
    if (seconds <= 0) return 0;
    final x = seconds / rise;
    return x * math.exp(1 - x);
  }

  /// 1 until [easeOutSeconds], then down to 0 along a smoothstep by the end of
  /// the beat.
  static double _easeOut(double seconds) {
    final t = ((seconds - easeOutSeconds) / (beatSeconds - easeOutSeconds))
        .clamp(0.0, 1.0);
    return 1 - t * t * (3 - 2 * t);
  }
}
