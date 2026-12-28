// ABOUTME: Drops the keyboard when the enclosing modal sheet starts dismissing
// ABOUTME: so iOS does not strand an orphaned keyboard over the screen below.

import 'package:flutter/widgets.dart';
import 'package:openvine/utils/dismiss_keyboard.dart';
import 'package:unified_logger/unified_logger.dart';

/// Unfocuses the active text field and hides the software keyboard the moment
/// the enclosing [ModalRoute] begins its dismiss transition.
///
/// A sheet is dismissed by dragging it down, tapping the scrim, the system
/// back gesture, or a pop from its own content. Most of those vectors reverse
/// the modal route's transition animation, so [AnimationStatus.reverse] is the
/// primary dismiss signal (#5604). Two teardown paths never emit it (#5959):
///
/// * a chrome drag that rides the route controller to its 0.0 clamp goes
///   completed→forward→dismissed (both fling branches in
///   `material/bottom_sheet.dart` are guarded by `value > 0.0`, and the
///   follow-up pop's `reverse()` takes the zero-duration branch), covered by
///   also reacting to [AnimationStatus.dismissed];
/// * route removal without a pop emits no status change at all, covered by
///   the [dispose] fallback.
///
/// See [dismissKeyboard] for why unfocusing alone can leave the keyboard up.
///
/// The [dispose] fallback runs only when no route-status change already
/// dismissed the keyboard and only when there was an enclosing modal route, so
/// it is scoped to a sheet actually tearing down rather than firing on every
/// disposal of a generic subtree.
///
/// Renders [child] unchanged; it only observes the route animation. No-op when
/// there is no enclosing modal route (e.g. a non-modal host).
class UnfocusOnSheetDismiss extends StatefulWidget {
  const UnfocusOnSheetDismiss({required this.child, super.key});

  /// The sheet subtree this widget wraps and renders unchanged.
  final Widget child;

  @override
  State<UnfocusOnSheetDismiss> createState() => _UnfocusOnSheetDismissState();
}

class _UnfocusOnSheetDismissState extends State<UnfocusOnSheetDismiss> {
  Animation<double>? _animation;
  bool _dismissed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (animation != _animation) {
      _animation?.removeStatusListener(_onStatusChanged);
      _animation = animation;
      _animation?.addStatusListener(_onStatusChanged);
    }
  }

  void _onStatusChanged(AnimationStatus status) {
    // reverse: pop-driven dismissals (scrim tap, drag release, back, pop),
    // fired while the field still holds focus. dismissed: a chrome
    // drag that reaches the route controller's 0.0 clamp skips reverse
    // entirely — see the class doc.
    if (status == AnimationStatus.reverse ||
        status == AnimationStatus.dismissed) {
      _dismissKeyboard(trigger: status.name);
    }
  }

  void _dismissKeyboard({required String trigger}) {
    // A single teardown can surface more than one signal (a pop emits reverse
    // then dismissed); dismiss exactly once so we don't re-send TextInput.hide.
    if (_dismissed) return;
    _dismissed = true;
    final primaryFocus = FocusManager.instance.primaryFocus;
    // Field forensics for the stranded-keyboard reports (#5959, #6007): the
    // trigger names the dismissal path, and the focus shape distinguishes a
    // healthy teardown (a focused field node) from the split-brain state
    // (focus already fell back to a scope, so unfocus() will be silent).
    Log.info(
      'Keyboard teardown (trigger=$trigger, focus=${switch (primaryFocus) {
        null => 'none',
        FocusScopeNode() => 'scope',
        FocusNode() => 'node',
      }}): unfocus + clearClient + hide',
      name: 'UnfocusOnSheetDismiss',
      category: LogCategory.ui,
    );
    dismissKeyboard();
  }

  @override
  void dispose() {
    _animation?.removeStatusListener(_onStatusChanged);
    // Fallback for the one teardown that emits no status change at all: a
    // route removed without a pop. Gated on `!_dismissed` so a status-handled
    // close doesn't fire it again, and on an enclosing modal route having
    // existed so a generic non-sheet host that never stranded a keyboard
    // doesn't yank global focus / hide another route's keyboard on disposal.
    if (!_dismissed && _animation != null) {
      _dismissKeyboard(trigger: 'dispose');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
