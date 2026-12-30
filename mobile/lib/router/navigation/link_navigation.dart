// ABOUTME: Tells a link or row that looked something up whether it may still
// ABOUTME: open its page, so taps during the lookup do not stack a second one
// ABOUTME: (#11417, #12824)

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Whether a link or row tapped in [context] may push its page now.
///
/// Only one that waits before it pushes, for example for a lookup, has to ask.
/// `PagePushTapGuard` drops the extra taps of one that pushes at once.
///
/// Returns `false` when [context]'s router was already asked to push a page
/// that is not drawn yet, or when [context]'s page is no longer on top.
///
/// Checking the page subscribes [context], and each navigator above it, to
/// its route's `isCurrent`, so they rebuild when their page is covered.
bool claimLinkNavigation(BuildContext context) {
  final pushing = switch (GoRouter.of(
    context,
  ).routeInformationProvider.value.state) {
    RouteInformationState(type: NavigatingType.push) => true,
    _ => false,
  };
  return !pushing && _isOnTop(context);
}

/// Whether [context]'s page, and each page holding its navigator, is on top.
bool _isOnTop(BuildContext context) {
  for (
    BuildContext? current = context;
    current != null;
    current = current.findAncestorStateOfType<NavigatorState>()?.context
  ) {
    if (ModalRoute.isCurrentOf(current) == false) return false;
  }
  return true;
}
