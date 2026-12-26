// ABOUTME: The path a video effect's centre follows when it is pinned to an
// ABOUTME: object tracked in the video, as the effect stores it (#11691).

import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

/// Where an effect's centre is at one moment of its path: [time] after the
/// effect starts on the editor timeline, at [center], in shares of the
/// frame's width from its left edge and of its height from its top edge, as
/// the effect's `centerX` and `centerY` settings are.
typedef EffectCenterPoint = ({Duration time, Offset center});

/// The path an effect's centre follows an object along (#11691).
///
/// The centre moves on a straight line between two [points], as a layer
/// moves between two keyframes, and holds the first one's place before it
/// and the last one's after it: tracking reads one clip, so the centre stays
/// where the object was last seen. Times count from the effect's start on
/// the editor timeline, as the keyframes of its shape mask do.
@immutable
class EffectCenterPath {
  /// Creates a path through [points], at least one, in order of their times.
  EffectCenterPath(List<EffectCenterPoint> points)
    : assert(points.isNotEmpty, 'A path passes through at least one place'),
      points = List<EffectCenterPoint>.unmodifiable(
        <EffectCenterPoint>[...points]
          ..sort((a, b) => a.time.compareTo(b.time)),
      );

  /// The places the centre passes through, in order of their times.
  final List<EffectCenterPoint> points;

  /// How far apart the places a renderer reads lie: one per frame of a
  /// 60 fps preview, as an effect that follows the sound reads its levels.
  static const step = Duration(
    microseconds: Duration.microsecondsPerSecond ~/ 60,
  );

  /// Where the centre is [time] after the effect starts.
  Offset at(Duration time) {
    final first = points.first;
    if (time <= first.time) return first.center;
    for (var i = 1; i < points.length; i++) {
      final b = points[i];
      if (time > b.time) continue;
      final a = points[i - 1];
      final span = (b.time - a.time).inMicroseconds;
      final t = span == 0 ? 1.0 : (time - a.time).inMicroseconds / span;
      return Offset.lerp(a.center, b.center, t)!;
    }
    return points.last.center;
  }

  /// This path [shift] later, each place staying where it was on the video
  /// when the effect's start moves [shift] earlier.
  EffectCenterPath shiftedBy(Duration shift) => shift == Duration.zero
      ? this
      : EffectCenterPath([
          for (final point in points)
            (time: point.time + shift, center: point.center),
        ]);

  /// The path as an effect's params store it: each place's time in
  /// microseconds, then its centre's two shares, one after the other.
  List<num> toParam() => [
    for (final point in points) ...[
      point.time.inMicroseconds,
      point.center.dx,
      point.center.dy,
    ],
  ];

  /// Reads a path [toParam] wrote, or `null` when [value] holds none: no list,
  /// a list that does not divide into places, or one with no place at all.
  static EffectCenterPath? fromParam(Object? value) {
    if (value is! List || value.isEmpty || value.length % 3 != 0) return null;
    final points = <EffectCenterPoint>[];
    for (var i = 0; i < value.length; i += 3) {
      final time = value[i];
      final x = value[i + 1];
      final y = value[i + 2];
      if (time is! num || x is! num || y is! num) return null;
      if (!x.isFinite || !y.isFinite) return null;
      points.add((
        time: Duration(microseconds: time.round()),
        center: Offset(x.toDouble().clamp(0, 1), y.toDouble().clamp(0, 1)),
      ));
    }
    return EffectCenterPath(points);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EffectCenterPath && listEquals(other.points, points);

  @override
  int get hashCode => Object.hashAll(points);
}
