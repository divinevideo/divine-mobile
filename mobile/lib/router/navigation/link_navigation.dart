// ABOUTME: Lets a tapped link open its page at most once per frame, and only
// ABOUTME: from the page on top, so a quick second tap cannot stack a copy
// ABOUTME: (#9980, #11417)

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Routers that opened a page from a link since the last frame was drawn.
final Expando<bool> _openedThisFrame = Expando<bool>('claimLinkNavigation');

/// Whether a link tapped in [context] may push its page now.
///
/// Returns `false` when [context]'s router already opened a page from a link
/// since the last frame, or when [context]'s page is no longer on top. On
/// `true` the caller must navigate: every other link on this router is refused
/// until the next frame.
///
/// A go_router push lands at once, but its page takes taps only from the next
/// frame, and a finger already down on the link still lifts onto it (#9980).
/// Checking the page subscribes [context], and each navigator above it, to
/// its route's `isCurrent`, so they rebuild when their page is covered.
bool claimLinkNavigation(BuildContext context) {
  final router = GoRouter.of(context);
  if (_openedThisFrame[router] ?? false) return false;
  if (!_isOnTop(context)) return false;
  _openedThisFrame[router] = true;
  SchedulerBinding.instance
    ..addPostFrameCallback((_) => _openedThisFrame[router] = null)
    ..ensureVisualUpdate();
  return true;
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
