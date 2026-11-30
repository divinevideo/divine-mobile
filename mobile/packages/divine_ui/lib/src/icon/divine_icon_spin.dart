import 'package:flutter/widgets.dart';

/// Spins an icon each time an action it stands for starts, such as a camera
/// flip.
///
/// Each time [spin] turns true, the icon turns by [turns] and settles with a
/// little overshoot; a negative value turns it counter-clockwise. Pick the
/// direction its arrows point. The first build does not spin, even when
/// [spin] is already true. Honours [MediaQueryData.disableAnimations].
///
/// ```dart
/// DivineIconSpin(
///   spin: isSwitchingCamera,
///   child: const DivineIcon(icon: .arrowsClockwise),
/// )
/// ```
class DivineIconSpin extends StatefulWidget {
  /// Creates an icon that spins when [spin] turns true.
  const DivineIconSpin({
    required this.spin,
    required this.child,
    this.turns = 0.5,
    super.key,
  });

  /// Whether the action is under way; turning true spins the icon.
  final bool spin;

  /// How far each spin turns the icon, in full turns.
  final double turns;

  /// The icon to spin.
  final Widget child;

  /// How long a spin takes.
  static const Duration duration = Duration(milliseconds: 420);

  @override
  State<DivineIconSpin> createState() => _DivineIconSpinState();
}

class _DivineIconSpinState extends State<DivineIconSpin> {
  double _turns = 0;

  @override
  void didUpdateWidget(DivineIconSpin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spin && !oldWidget.spin) _turns += widget.turns;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: _turns,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : DivineIconSpin.duration,
      curve: Curves.easeOutBack,
      child: widget.child,
    );
  }
}
