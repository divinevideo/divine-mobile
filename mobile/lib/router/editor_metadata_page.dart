// ABOUTME: Page for the post details opened from the video editor: the video
// ABOUTME: shrinks to the cover, and grows back when they are closed.

import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/router/go_router_page_name.dart';
import 'package:openvine/router/steady_simulation.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_arrival.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';

/// Wraps [child], the post details, in a page the editor's video flies to; see
/// [EditorMetadataFlight].
///
/// Mirrors go_router's default page metadata from [state], as
/// `fadeUpwardsPage` does, so root-navigator observers keep resolving the
/// route's name.
EditorMetadataPage editorMetadataPage({
  required GoRouterState state,
  required EditorMetadataFlight flight,
  required Widget child,
}) => EditorMetadataPage(
  key: state.pageKey,
  name: goRouterPageName(state),
  arguments: <String, String>{
    ...state.pathParameters,
    ...state.uri.queryParameters,
  },
  restorationId: state.pageKey.value,
  flight: flight,
  child: child,
);

/// A page that opens and closes with [flight].
class EditorMetadataPage extends Page<void> {
  const EditorMetadataPage({
    required this.flight,
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final EditorMetadataFlight flight;

  /// The post details.
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) =>
      _EditorMetadataRoute(page: this);
}

class _EditorMetadataRoute extends PageRoute<void> {
  _EditorMetadataRoute({required EditorMetadataPage page})
    : _flight = page.flight,
      super(settings: page);

  final EditorMetadataFlight _flight;

  ValueNotifier<bool>? _userGesture;

  /// Whether the page fades out as a whole, for want of a cover the video
  /// could take off from.
  bool _fadesOut = false;

  EditorMetadataPage get _page => settings as EditorMetadataPage;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => EditorMetadataFlight.openDuration;

  @override
  Duration get reverseTransitionDuration => EditorMetadataFlight.closeDuration;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  @override
  Simulation? createSimulation({required bool forward}) => forward
      ? SteadySimulation(duration: transitionDuration)
      : SteadySimulation.back(
          duration: reverseTransitionDuration,
          from: controller!.value,
        );

  /// As the default page does, moves only for pages that move the same way,
  /// not for the cover and the preview, which fade in over this one.
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      nextRoute is MaterialRouteTransitionMixin && !nextRoute.fullscreenDialog;

  @override
  void install() {
    super.install();
    // The controller itself: the route's animation reads as complete in its
    // first frame, which is built offstage, and the editor would show that.
    final controller = this.controller!..addStatusListener(_onStatus);
    _userGesture = navigator!.userGestureInProgressNotifier
      ..addListener(_onUserGesture);
    _flight.follow(controller);
  }

  void _onStatus(AnimationStatus status) {
    if (popGestureInProgress && status != AnimationStatus.dismissed) return;
    switch (status) {
      case AnimationStatus.forward:
        break;
      case AnimationStatus.completed:
        _whenUnlocked(_flight.cover);
      case AnimationStatus.reverse:
        _whenUnlocked(_leave);
      case AnimationStatus.dismissed:
        _whenUnlocked(_flight.close);
    }
  }

  void _leave() {
    if (_flight.isClosed) return;
    if (_flight.canFly) return _flight.follow(controller!);
    _fadesOut = true;
    _flight.standBy();
  }

  /// The platform's own transition is in charge of the swipe back.
  void _onUserGesture() {
    if (popGestureInProgress) {
      _flight.standBy();
    } else if (controller?.isCompleted ?? false) {
      _flight.follow(controller!);
    }
  }

  /// Runs [change] once widgets can take it in. The navigator starts and ends
  /// routes while it builds too, when nothing may be marked for a rebuild.
  static void _whenUnlocked(VoidCallback change) {
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) => change());
    } else {
      change();
    }
  }

  @override
  void dispose() {
    _userGesture?.removeListener(_onUserGesture);
    // Taken away without closing, as when the video is posted.
    if (!_flight.isClosed) _whenUnlocked(_flight.close);
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: EditorMetadataFlightScope(flight: _flight, child: _page.child),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: _fadesOut ? animation : kAlwaysCompleteAnimation,
    // The platform's own transition stays in charge of the swipe back and of
    // the pages that open on top. For the rest it is told nothing moves.
    child: Theme.of(context).pageTransitionsTheme.buildTransitions(
      this,
      context,
      popGestureInProgress ? animation : kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
    ),
  );
}
