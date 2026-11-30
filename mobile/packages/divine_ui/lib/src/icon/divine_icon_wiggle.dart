import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How a [DivineIconWiggle] moves.
enum DivineIconWiggleStyle {
  /// Rocks back and forth around the centre, like a ringing alarm clock.
  rotate,

  /// Shakes left and right, then holds still.
  sideways,
}

/// Wiggles an icon when the setting it shows changes, then lets it settle.
///
/// Each time [trigger] changes while [enabled] is true, the icon moves in
/// [style] and comes to rest where it started. The first build does not
/// wiggle. Honours [MediaQueryData.disableAnimations].
///
/// ```dart
/// DivineIconWiggle(
///   trigger: timerDuration,
///   child: DivineIcon(icon: timerDuration.icon),
/// )
/// ```
class DivineIconWiggle extends StatefulWidget {
  /// Creates an icon that wiggles when [trigger] changes.
  const DivineIconWiggle({
    required this.trigger,
    required this.child,
    this.style = DivineIconWiggleStyle.rotate,
    this.enabled = true,
    super.key,
  });

  /// The setting the icon shows; a new value wiggles it.
  final Object? trigger;

  /// How the icon moves.
  final DivineIconWiggleStyle style;

  /// Whether a change of [trigger] wiggles the icon; false lets a change land
  /// quietly, such as a setting being turned off.
  final bool enabled;

  /// The icon to wiggle.
  final Widget child;

  /// How long a wiggle takes.
  static const Duration duration = Duration(milliseconds: 520);

  @override
  State<DivineIconWiggle> createState() => _DivineIconWiggleState();
}

class _DivineIconWiggleState extends State<DivineIconWiggle>
    with SingleTickerProviderStateMixin {
  /// Furthest the icon rocks, in radians.
  static const double _maxAngle = 14 * math.pi / 180;

  /// Furthest the icon shakes, as a share of its width.
  static const double _maxShift = 0.07;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DivineIconWiggle.duration,
    value: 1,
  );

  @override
  void didUpdateWidget(DivineIconWiggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger == oldWidget.trigger || !widget.enabled) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        // A sine that fades out, so the icon swings a few times and settles
        // exactly where it started.
        final swing = (1 - t) * math.sin(t * math.pi * _halfSwings);
        return switch (widget.style) {
          DivineIconWiggleStyle.rotate => Transform.rotate(
            angle: swing * _maxAngle,
            child: child,
          ),
          DivineIconWiggleStyle.sideways => FractionalTranslation(
            translation: Offset(swing * _maxShift, 0),
            child: child,
          ),
        };
      },
    );
  }

  int get _halfSwings => switch (widget.style) {
    DivineIconWiggleStyle.rotate => 4,
    DivineIconWiggleStyle.sideways => 5,
  };
}
