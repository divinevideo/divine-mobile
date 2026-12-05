// ABOUTME: A tap target for the series shelf that a keyboard can reach: Tab
// ABOUTME: focuses it, Enter or Space activates it, and a ring shows the focus.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// Makes [child] tappable and reachable by keyboard, drawing a ring with
/// [borderRadius] around it while it holds keyboard focus.
///
/// With a null [onTap] it takes neither taps nor focus.
class SeriesTapTarget extends StatefulWidget {
  /// Creates a [SeriesTapTarget].
  const SeriesTapTarget({
    required this.onTap,
    required this.borderRadius,
    required this.child,
    super.key,
  });

  /// Width of the focus ring.
  static const double focusRingWidth = 2;

  /// Called on a tap, or on Enter or Space while focused.
  final VoidCallback? onTap;

  /// Corner radius of the focus ring.
  final BorderRadius borderRadius;

  /// What is tapped.
  final Widget child;

  @override
  State<SeriesTapTarget> createState() => _SeriesTapTargetState();
}

class _SeriesTapTargetState extends State<SeriesTapTarget> {
  bool _showFocus = false;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return FocusableActionDetector(
      enabled: onTap != null,
      mouseCursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      // Only keyboard focus shows the ring, not a tap.
      onShowFocusHighlight: (show) => setState(() => _showFocus = show),
      actions: onTap == null
          ? null
          : <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  onTap();
                  return null;
                },
              ),
            },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: _showFocus
              ? BoxDecoration(
                  borderRadius: widget.borderRadius,
                  border: Border.all(
                    color: context.vineColors.accentBrand,
                    width: SeriesTapTarget.focusRingWidth,
                  ),
                )
              : const BoxDecoration(),
          child: widget.child,
        ),
      ),
    );
  }
}
