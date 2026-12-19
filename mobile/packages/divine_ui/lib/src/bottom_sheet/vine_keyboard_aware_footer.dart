// ABOUTME: Bottom-anchored sheet slot that rides above the software keyboard.
// ABOUTME: Backs VineBottomSheet's bottomInput and custom sheet footers.

import 'package:material_ui/material_ui.dart';

/// Bottom-anchored slot that stays above the software keyboard.
///
/// Let the slot ride the keyboard in both scrollable and fixed sheet layouts
/// so composers and actions stay visible while typing.
///
/// The clearance keeps the slot from sitting flush against the keyboard top.
/// Real keyboards vary in reported height while typing (predictive bar
/// appearing, inset animation lag), and a flush composer puts its
/// bottom-anchored action buttons (send, dismiss) under the keyboard.
///
/// Set [includeSafeArea] to true when nothing above already applies the
/// platform bottom inset — scrollable sheets need it once the keyboard is
/// gone, fixed sheets are already wrapped in a `SafeArea` higher up.
class VineKeyboardAwareFooter extends StatelessWidget {
  /// Creates a [VineKeyboardAwareFooter].
  const VineKeyboardAwareFooter({
    required this.child,
    required this.includeSafeArea,
    super.key,
  });

  /// Gap kept between a raised keyboard and the slot so keyboard-height
  /// variance cannot swallow the slot's bottom edge.
  static const double keyboardClearance = 12;

  /// The bottom-anchored content.
  final Widget child;

  /// Whether to apply the platform bottom inset around [child].
  final bool includeSafeArea;

  /// Returns the bottom padding the closest enclosing footer applies right
  /// now, as it animates: the keyboard inset plus [keyboardClearance] while
  /// a keyboard is up, 0 once it is down. Returns null when no footer
  /// encloses [context].
  ///
  /// The footer only sees the inset its [MediaQuery] still carries, so under
  /// a Scaffold that resizes for the keyboard this stays 0. The caller
  /// rebuilds on every frame of the footer's animation. Composers with their
  /// own keyboard-replacement panel use it to share the space with the
  /// footer.
  static double? appliedKeyboardPaddingOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_KeyboardFooterPadding>()
      ?.bottomPadding;

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final targetPadding = keyboardInset > 0
        ? keyboardInset + keyboardClearance
        : keyboardInset;
    final paddedChild = TweenAnimationBuilder<double>(
      tween: Tween(begin: targetPadding, end: targetPadding),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, padding, child) => Padding(
        padding: EdgeInsets.only(bottom: padding),
        child: _KeyboardFooterPadding(
          bottomPadding: padding,
          child: child!,
        ),
      ),
    );

    if (!includeSafeArea) return paddedChild;

    return SafeArea(top: false, child: paddedChild);
  }
}

class _KeyboardFooterPadding extends InheritedWidget {
  const _KeyboardFooterPadding({
    required this.bottomPadding,
    required super.child,
  });

  final double bottomPadding;

  @override
  bool updateShouldNotify(_KeyboardFooterPadding oldWidget) =>
      bottomPadding != oldWidget.bottomPadding;
}
