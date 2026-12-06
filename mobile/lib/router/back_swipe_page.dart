// ABOUTME: The app's default page, with a back swipe that starts anywhere on
// ABOUTME: the page instead of only on its leading edge, for video players.

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransition;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show MaterialRouteTransitionMixin;
import 'package:openvine/router/go_router_page_name.dart';
import 'package:openvine/ui/adaptive_layout.dart';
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

/// A page whose back swipe, on iOS and macOS, starts anywhere on the page as
/// [BackSwipeDetector] describes.
///
/// On iOS and macOS it builds the theme's transition itself, the Cupertino
/// page transition inside a [StatusBarColumnFrame], so that the detector is
/// its only back swipe recognizer: the theme's builder adds Cupertino's own
/// edge swipe, which a drag the detector turns down would fall through to.
/// Keep it in step with the page transitions the app's theme sets up in
/// `divine_material_app.dart`. On other platforms the page comes and goes as
/// go_router's default page does.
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
    with MaterialRouteTransitionMixin<void>, BackSwipeRoute<void> {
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
  ) {
    if (!platformHasBackSwipe) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }

    // The theme's Cupertino builder also installs an edge recognizer. Use
    // its animation directly so a rejected drag cannot fall back to it.
    return StatusBarColumnFrame(
      child: BackSwipeDetector(
        enabledCallback: () => canStartBackSwipe,
        onStartPopGesture: _startPopGesture,
        child: CupertinoPageTransition(
          primaryRouteAnimation: animation,
          secondaryRouteAnimation: secondaryAnimation,
          linearTransition: popGestureInProgress,
          child: child,
        ),
      ),
    );
  }

  // The Cupertino transition follows the finger while the navigator's user
  // gesture lasts, which the gesture keeps until the route settles.
  BackSwipeGesture _startPopGesture() => BackSwipeGesture(
    navigator: navigator!,
    controller: controller!,
    isCurrent: () => isUncovered,
    isActive: () => isActive,
    openDuration: transitionDuration,
    closeDuration: reverseTransitionDuration,
  );
}
