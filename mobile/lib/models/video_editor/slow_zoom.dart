// ABOUTME: How far the slow zoom has zoomed and where it looks at a moment of
// ABOUTME: its window, as the native SlowZoom objects compute it, for the tile.

import 'dart:math' as math;

/// How far the slow zoom has zoomed the picture in, and where the middle of
/// what shows lies, at each moment of its window, as the native `SlowZoom` on
/// Android, iOS and macOS computes it; the picker tile zooms with it.
///
/// Over its window the picture zooms once, smoothly, towards [centerX] and
/// [centerY]: a Ken Burns move. It starts and ends without a jolt (the
/// progress is eased with a smoothstep), and it zooms by the same factor in
/// each moment, as a camera's zoom does, so it never seems to speed up as it
/// closes in. The middle of what shows drifts in a straight line from the
/// middle of the frame towards the point, which is pulled in from the edges
/// by just enough that the zoomed picture still covers the frame: since the
/// zoom grows faster than the drift early on, no edge of the frame shows at
/// any moment in between either. Zoomed out ([zoomIn] `false`) it plays the
/// same move backwards.
///
/// How far it zooms grows with its strength, the intensity times how far it
/// has faded in or out, up to [reach] at full strength.
class SlowZoom {
  /// A zoom towards [centerX] and [centerY], shares of the frame's width from
  /// its left edge and of its height from its top edge.
  const SlowZoom({this.zoomIn = true, this.centerX = 0.5, this.centerY = 0.5});

  /// How far the picture is zoomed in at the end of the move at full
  /// strength, beyond its own size: 40%, so 28% at the default intensity.
  static const reach = 0.4;

  /// The window of a zoom whose window is unknown: the longest video.
  static const defaultWindowSeconds = 6.3;

  /// Whether it zooms in over its window, or out.
  final bool zoomIn;

  /// The point it zooms towards, as shares of the frame's width from its
  /// left edge and of its height from its top edge.
  final double centerX;
  final double centerY;

  /// How far through a window [windowSeconds] long the move is [seconds]
  /// into it, from 0 to 1; a window of zero or less lasts
  /// [defaultWindowSeconds].
  static double progressOf(double seconds, double windowSeconds) {
    final window = windowSeconds > 0 ? windowSeconds : defaultWindowSeconds;
    return (seconds / window).clamp(0.0, 1.0);
  }

  /// How far the picture is zoomed in, 1 or more, and the middle of what
  /// shows, as shares of the frame's width from its left edge and of its
  /// height from its top edge, [progress] of the way through the move at
  /// [strength], from 0 to 1.
  ({double zoom, double x, double y}) at(
    double progress, {
    double strength = 1,
  }) {
    final p = progress.clamp(0.0, 1.0);
    final eased = p * p * (3 - 2 * p);
    final share = zoomIn ? eased : 1 - eased;
    final furthest = 1 + reach * strength.clamp(0.0, 1.0);
    final half = 0.5 / furthest;
    return (
      zoom: math.pow(furthest, share).toDouble(),
      x: 0.5 + share * (centerX.clamp(half, 1 - half) - 0.5),
      y: 0.5 + share * (centerY.clamp(half, 1 - half) - 0.5),
    );
  }
}
