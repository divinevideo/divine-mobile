import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Draws one side of a [DivineIconSwap] at [progress], which runs from 0
/// when the swap starts to 1 when it ends.
///
/// Called for the [incoming] icon and for the outgoing one while a swap runs.
/// At rest the current icon is drawn as it is, without this builder, so the
/// opacity and transform it adds exist only during the swap.
typedef DivineIconSwapTransitionBuilder =
    Widget Function(Widget child, double progress, {required bool incoming});

/// Animates an icon change instead of snapping to the new icon.
///
/// Each time [swapKey] changes, the icon that was showing makes way for
/// [child] through [transitionBuilder]: by default the old icon shrinks and
/// fades while the new one pops in. A change of [child] under the same
/// [swapKey], such as a dimmed tint, updates it in place without animating.
/// The first build shows [child] without animating. Honours
/// [MediaQueryData.disableAnimations].
///
/// ```dart
/// DivineIconSwap(
///   swapKey: icon,
///   child: DivineIcon(icon: icon, color: VineTheme.whiteText),
/// )
/// ```
class DivineIconSwap extends StatefulWidget {
  /// Creates an animated icon swap.
  const DivineIconSwap({
    required this.swapKey,
    required this.child,
    this.transitionBuilder = popTransition,
    super.key,
  });

  /// Identifies the icon showing; a new value swaps to [child].
  final Object? swapKey;

  /// The icon to show.
  final Widget child;

  /// How the outgoing and incoming icons are drawn while they swap.
  final DivineIconSwapTransitionBuilder transitionBuilder;

  /// How long a swap takes.
  static const Duration duration = Duration(milliseconds: 280);

  /// The default swap: the old icon shrinks and fades out while the new one
  /// grows in past its size and settles.
  static Widget popTransition(
    Widget child,
    double progress, {
    required bool incoming,
  }) {
    final fade = (progress * 2).clamp(0.0, 1.0);
    final scale = incoming
        ? 0.6 + 0.4 * Curves.easeOutBack.transform(progress)
        : 1 - 0.4 * Curves.easeIn.transform(progress);
    return Opacity(
      opacity: incoming ? fade : 1 - fade,
      child: Transform.scale(scale: scale, child: child),
    );
  }

  /// A swap between two icons that are each other turned by [turns], such as
  /// a caret pointing down and one pointing up: the new icon turns into place
  /// from where the old one pointed, so it reads as one icon turning. A
  /// negative [turns] turns it counter-clockwise.
  ///
  /// The old icon is not drawn while the new one turns, since at the same
  /// angle it would lie exactly under it. At rest the new icon is drawn
  /// upright, with no transform.
  static DivineIconSwapTransitionBuilder turnTransition({
    required double turns,
  }) {
    return (child, progress, {required incoming}) {
      if (!incoming) return const SizedBox.shrink();
      if (progress >= 1) return child;
      final remaining = 1 - Curves.easeOutCubic.transform(progress);
      return Transform.rotate(
        angle: -turns * remaining * 2 * math.pi,
        child: child,
      );
    };
  }

  @override
  State<DivineIconSwap> createState() => _DivineIconSwapState();
}

class _DivineIconSwapState extends State<DivineIconSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
        vsync: this,
        duration: DivineIconSwap.duration,
        value: 1,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _outgoing != null) {
          setState(() => _outgoing = null);
        }
      });

  /// The icon on its way out, while a swap runs.
  Widget? _outgoing;

  /// Keeps the current icon's state when the swap wraps it in, or unwraps it
  /// from, the transition.
  final GlobalKey _currentKey = GlobalKey();

  @override
  void didUpdateWidget(DivineIconSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.swapKey == oldWidget.swapKey) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _outgoing = null;
      _controller.value = 1;
      return;
    }
    _outgoing = oldWidget.child;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = KeyedSubtree(key: _currentKey, child: widget.child);
    final outgoing = _outgoing;
    // At rest the icon goes without the transition: even an Opacity of 1
    // keeps a compositing layer. The Stack stays, so it is laid out the same.
    if (outgoing == null) return _stack([current]);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final progress = _controller.value;
        return _stack([
          KeyedSubtree(
            key: const ValueKey('outgoing'),
            child: widget.transitionBuilder(
              outgoing,
              progress,
              incoming: false,
            ),
          ),
          KeyedSubtree(
            key: const ValueKey('incoming'),
            child: widget.transitionBuilder(
              current,
              progress,
              incoming: true,
            ),
          ),
        ]);
      },
    );
  }

  static Widget _stack(List<Widget> children) => Stack(
    alignment: Alignment.center,
    clipBehavior: Clip.none,
    children: children,
  );
}
