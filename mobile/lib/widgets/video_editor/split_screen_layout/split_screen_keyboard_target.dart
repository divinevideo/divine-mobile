// ABOUTME: Lets a keyboard reach and press a control of the split-screen
// ABOUTME: layout that only listens to taps

import 'package:flutter/widgets.dart';

/// Makes [builder]'s control a stop for the Tab key, pressed with Enter or
/// Space. The control itself takes the taps.
class SplitScreenKeyboardTarget extends StatefulWidget {
  const SplitScreenKeyboardTarget({
    required this.onActivate,
    required this.builder,
    super.key,
  });

  /// Called when the control is pressed; `null` takes it out of the Tab order.
  final VoidCallback? onActivate;

  /// Builds the control, which marks itself while it `isFocused` by keyboard.
  final Widget Function(BuildContext context, {required bool isFocused})
  builder;

  @override
  State<SplitScreenKeyboardTarget> createState() =>
      _SplitScreenKeyboardTargetState();
}

class _SplitScreenKeyboardTargetState extends State<SplitScreenKeyboardTarget> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final onActivate = widget.onActivate;
    // Not a FocusableActionDetector: its mouse region would keep a pan that
    // starts on the control from the footage underneath.
    return Actions(
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => onActivate?.call(),
        ),
      },
      child: Focus(
        canRequestFocus: onActivate != null,
        // Taps never move the focus here, so only a keyboard gets it.
        onFocusChange: (isFocused) => setState(() => _isFocused = isFocused),
        child: Builder(
          builder: (context) => widget.builder(
            context,
            isFocused: _isFocused && onActivate != null,
          ),
        ),
      ),
    );
  }
}
