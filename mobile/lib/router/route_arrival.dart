// ABOUTME: Redirects only once the calling route has finished arriving and is
// ABOUTME: current, so a return to the tab shell never meets the leaving shell.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Calls `context.go(location)` once the enclosing route has arrived.
///
/// A page that replaces the bottom-nav shell slides in over the leaving shell,
/// and go_router gives the shell a single GlobalKey. A `go()` back into the
/// shell during that slide builds the returning shell while the leaving one is
/// still mounted, which leaves the screen blank (#9602).
///
/// A push during the slide can leave this route mounted but covered. Wait for
/// it to become current again, and discard the redirect if removed.
class RouteArrivalRedirect extends StatefulWidget {
  const RouteArrivalRedirect({
    required this.location,
    required this.child,
    this.enabled = true,
    super.key,
  });

  final String location;
  final Widget child;
  final bool enabled;

  @override
  State<RouteArrivalRedirect> createState() => _RouteArrivalRedirectState();
}

class _RouteArrivalRedirectState extends State<RouteArrivalRedirect> {
  ModalRoute<dynamic>? _route;
  var _redirected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Also subscribes to changes in isCurrent, including a covering page's pop.
    final route = ModalRoute.of(context);
    if (route == _route) return;
    _route?.animation?.removeStatusListener(_onStatus);
    _route = route;
    _route?.animation?.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    // A push in this frame may not have reached the Navigator yet.
    if (status == AnimationStatus.completed) {
      WidgetsBinding.instance.addPostFrameCallback(_redirectIfReady);
    }
  }

  void _redirectIfReady(Duration _) {
    if (!mounted || _redirected || !widget.enabled) return;
    if (_route?.isCurrent == false || _route?.animation?.isCompleted == false) {
      return;
    }
    _redirected = true;
    context.go(widget.location);
  }

  @override
  void dispose() {
    _route?.animation?.removeStatusListener(_onStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.enabled && !_redirected) {
      WidgetsBinding.instance.addPostFrameCallback(_redirectIfReady);
    }
    return widget.child;
  }
}
