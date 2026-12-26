// ABOUTME: GoRouter.isAwaitingShellBuild, true while an accepted navigation to a
// ABOUTME: tab shell has not been drawn yet, when GoRouter.pop would throw.

import 'package:go_router/go_router.dart';

extension GoRouterPendingShellExtension on GoRouter {
  /// Whether the current configuration ends in a shell route that has not been
  /// built yet.
  ///
  /// An accepted navigation replaces the configuration at once, but the shell's
  /// navigator exists only after the next frame. Until then the outgoing screen
  /// still takes taps, and [pop] reads the missing navigator with a null check
  /// and throws. [canPop] tolerates it, so it can return `true` here (#12558).
  bool get isAwaitingShellBuild {
    var match = routerDelegate.currentConfiguration.matches.lastOrNull;
    while (match is ShellRouteMatch) {
      if (match.navigatorKey.currentState == null) return true;
      match = match.matches.lastOrNull;
    }
    return false;
  }
}
