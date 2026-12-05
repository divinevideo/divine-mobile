// ABOUTME: The app's default page, with a back swipe that starts anywhere on
// ABOUTME: the page instead of only on its leading edge, for video players.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show MaterialRouteTransitionMixin;
import 'package:openvine/router/go_router_page_name.dart';
import 'package:openvine/widgets/back_swipe/back_swipe_detector.dart';

/// Wraps [child] in a [BackSwipePage].
///
/// Mirrors go_router's default page metadata (`name`, `arguments`,
/// `restorationId`) from [state], as `fadeUpwardsPage` does, so root-navigator
/// observers keep resolving the route's name.
BackSwipePage backSwipePage({
  required GoRouterState state,
  required Widget child,
}) {
  return BackSwipePage(
    key: state.pageKey,
    name: goRouterPageName(state),
    arguments: <String, String>{
      ...state.pathParameters,
      ...state.uri.queryParameters,
    },
    restorationId: state.pageKey.value,
    child: child,
  );
}

/// A page that comes and goes as go_router's default page does, and whose
/// back swipe, on iOS and macOS, starts anywhere on the page as
/// [BackSwipeDetector] describes.
///
/// On the strip along the leading edge, the detector takes the drag before
/// the edge swipe of the theme's Cupertino transition can, so the page pops
/// as readily there as anywhere else.
class BackSwipePage extends Page<void> {
  /// Creates the page.
  const BackSwipePage({
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  /// The page's content.
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _BackSwipeRoute(page: this);
}

class _BackSwipeRoute extends PageRoute<void>
    with MaterialRouteTransitionMixin<void> {
  _BackSwipeRoute({required BackSwipePage page}) : super(settings: page);

  BackSwipePage get _page => settings as BackSwipePage;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => true;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => BackSwipeDetector(
    enabledCallback: () => platformHasBackSwipe && popGestureEnabled,
    onStartPopGesture: _startPopGesture,
    child: super.buildTransitions(
      context,
      animation,
      secondaryAnimation,
      child,
    ),
  );

  // The theme's transition follows the finger while the navigator's user
  // gesture lasts, which the gesture keeps until the route settles.
  BackSwipeGesture _startPopGesture() => BackSwipeGesture(
    navigator: navigator!,
    controller: controller!,
    isCurrent: () => isCurrent,
    isActive: () => isActive,
    openDuration: transitionDuration,
    closeDuration: reverseTransitionDuration,
  );
}
