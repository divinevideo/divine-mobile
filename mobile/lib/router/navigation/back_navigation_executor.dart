// ABOUTME: Executes a BackAction against the router, shared by every caller
// ABOUTME: Split from the policy so the decision stays pure and testable

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/router/navigation/back_action.dart';
import 'package:openvine/router/providers/tab_history_provider.dart';

/// Carries out [action], returning whether the back press was handled.
///
/// Pops go through `Navigator.maybePop` (via [GoRouterDelegate.popRoute])
/// rather than `router.pop()` so the active route's [PopScope] and `onExit`
/// guards are consulted before leaving. When nothing can pop, those guards are
/// still consulted before falling through to [BackGoTo] or [BackUnhandled] so
/// a root or cold-entry screen that asked to stay open is respected too.
///
/// A `false` return means the platform should handle the press — on Android
/// that closes the app, so only [BackUnhandled] (or a pop with nothing to
/// pop and no active [PopScope] holding it) may produce it.
Future<bool> executeBackAction(
  BackAction action, {
  required GoRouter router,
  required TabHistory tabHistory,
}) async {
  switch (action) {
    case BackPop():
      return _maybePopRoute(router);
    case BackGoTo(:final location, :final consumesTabHistory):
      if (!router.canPop() && await _maybePopRoute(router)) return true;
      if (consumesTabHistory) tabHistory.navigateBack();
      router.go(location);
      return true;
    case BackUnhandled():
      if (!router.canPop() && await _maybePopRoute(router)) return true;
      return false;
  }
}

/// Asks the active navigator(s) to pop via `maybePop`, matching Flutter's
/// system-back pipeline without crashing on empty matches or unmounted shells.
Future<bool> _maybePopRoute(GoRouter router) async {
  final delegate = router.routerDelegate;
  final rootNavigator = delegate.navigatorKey.currentState;
  if (rootNavigator == null) return false;

  final configBeforePop = delegate.currentConfiguration;
  final infoBeforePop = router.routeInformationProvider.value;

  final bool handled;
  if (!allActiveShellNavigatorsMounted(configBeforePop)) {
    handled = await rootNavigator.maybePop();
  } else {
    handled = await delegate.popRoute();
  }

  // Match GoRouter.pop()'s eager routeInformationProvider sync when a route
  // actually popped and no PopScope/onExit callback replaced the navigation.
  if (handled &&
      !identical(delegate.currentConfiguration, configBeforePop) &&
      identical(router.routeInformationProvider.value, infoBeforePop)) {
    router.restore(delegate.currentConfiguration);
  }
  return handled;
}

/// Whether every visible [ShellRouteMatch] along the active match chain has a
/// mounted [NavigatorState]. `false` when there are no matches.
///
/// `GoRouterDelegate._findCurrentNavigators` force-unwraps
/// `walker.navigatorKey.currentState!`; checking first avoids a null-check
/// crash if a back press lands while a shell branch is unmounted. That includes
/// the gap after an accepted navigation to a shell, before its first frame, when
/// the outgoing screen still takes taps (#12558).
bool allActiveShellNavigatorsMounted(RouteMatchList configuration) {
  if (configuration.matches.isEmpty) return false;
  RouteMatchBase walker = configuration.matches.last;
  while (walker is ShellRouteMatch) {
    final state = walker.navigatorKey.currentState;
    if (state == null) return false;
    final modalRoute = ModalRoute.of(state.context);
    if (modalRoute == null || !modalRoute.isCurrent) break;
    if (walker.matches.isEmpty) return false;
    walker = walker.matches.last;
  }
  return true;
}
