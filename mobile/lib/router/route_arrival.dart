// ABOUTME: go() that waits for the calling route to finish arriving, so a
// ABOUTME: bounce back into the tab shell never meets the leaving shell (#9602).

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Calls `context.go(location)` once the route holding [context] has finished
/// its entrance transition, or on the next frame when it has none to run.
///
/// A page that replaces the bottom-nav shell slides in over the leaving shell,
/// and go_router gives the shell a single GlobalKey. A `go()` back into the
/// shell during that slide builds the returning shell while the leaving one is
/// still mounted, which leaves the screen blank (#9602). Nothing navigates if
/// the route is popped before it arrives.
void goOnceRouteHasArrived(BuildContext context, String location) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      context.go(location);
      return;
    }
    void onStatus(AnimationStatus status) {
      if (status == AnimationStatus.forward) return;
      animation.removeStatusListener(onStatus);
      if (status == AnimationStatus.completed && context.mounted) {
        context.go(location);
      }
    }

    animation.addStatusListener(onStatus);
  });
}
