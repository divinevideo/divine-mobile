// ABOUTME: Timing of the feed settings popover rolling out of its button:
// ABOUTME: maps the 0..1 reveal to each part's scale, width and opacity.

import 'package:flutter/animation.dart';

/// How the feed settings popover opens and closes.
///
/// The popover drops out of its button as a small capsule and unrolls away
/// from the screen's trailing edge, while its toggles pop in one after the
/// other, the one under the button first. Closing plays the same reveal
/// backwards, faster.
///
/// Every method takes the reveal, which runs from 0 (closed) to 1 (open), and
/// returns the resting value at 1.
abstract final class FeedSettingsMenuMotion {
  /// How long the popover takes to open.
  static const Duration openDuration = Duration(milliseconds: 480);

  /// How long the popover takes to close.
  static const Duration closeDuration = Duration(milliseconds: 220);

  static const _drop = Interval(0, 0.5, curve: Curves.easeOutCubic);
  static const _unroll = Interval(0.12, 0.84, curve: Curves.easeOutCubic);
  static const _fadeIn = Interval(0, 0.22);
  static const _togglesStart = 0.14;
  static const _toggleStagger = 0.09;
  static const _toggleFadeLength = 0.25;
  static const _togglePopLength = 0.58;

  static const _closedLift = 30.0;
  static const _closedScale = 0.6;
  static const _closedWidthFactor = 0.3;
  static const _closedToggleScale = 0.4;

  /// How far above its resting place the popover is drawn.
  static double lift(double reveal) =>
      _closedLift * (1 - _drop.transform(reveal));

  /// The scale of the whole popover.
  static double scale(double reveal) =>
      _lerp(_closedScale, _drop.transform(reveal));

  /// The opacity of the popover's surfaces.
  static double opacity(double reveal) => _fadeIn.transform(reveal);

  /// The share of its full width the toggles' capsule shows.
  static double widthFactor(double reveal) =>
      _lerp(_closedWidthFactor, _unroll.transform(reveal));

  /// The opacity of the toggle that comes in as number [order], from 0.
  static double toggleOpacity(double reveal, int order) =>
      _toggleInterval(order, _toggleFadeLength).transform(reveal);

  /// The scale of the toggle that comes in as number [order], from 0. Grows
  /// past its resting size and settles.
  static double toggleScale(double reveal, int order) => _lerp(
    _closedToggleScale,
    _toggleInterval(
      order,
      _togglePopLength,
      curve: Curves.easeOutBack,
    ).transform(reveal),
  );

  static Interval _toggleInterval(
    int order,
    double length, {
    Curve curve = Curves.linear,
  }) {
    final start = _togglesStart + _toggleStagger * order;
    return Interval(start, start + length, curve: curve);
  }

  static double _lerp(double closed, double progress) =>
      closed + (1 - closed) * progress;
}
