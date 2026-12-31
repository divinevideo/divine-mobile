// ABOUTME: Page for the video editor opened from the recorder: the clip
// ABOUTME: button's picture grows into the editor's video, and back.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/router/go_router_page_name.dart';
import 'package:openvine/router/steady_simulation.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_flight_transition.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';

/// Wraps [child], the video editor, in a page that opens out of the
/// recorder's clip button and closes into it; see
/// [RecorderEditorFlightTransition].
///
/// Mirrors go_router's default page metadata from [state], as
/// `fadeUpwardsPage` does, so root-navigator observers keep resolving the
/// route's name.
RecorderEditorPage recorderEditorPage({
  required GoRouterState state,
  required RecorderEditorOpening opening,
  required Widget child,
}) => RecorderEditorPage(
  key: state.pageKey,
  name: goRouterPageName(state),
  arguments: <String, String>{
    ...state.pathParameters,
    ...state.uri.queryParameters,
  },
  restorationId: state.pageKey.value,
  opening: opening,
  child: child,
);

/// A page whose route opens and closes with a
/// [RecorderEditorFlightTransition].
class RecorderEditorPage extends Page<void> {
  const RecorderEditorPage({
    required this.opening,
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  final RecorderEditorOpening opening;

  /// The editor.
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) =>
      _RecorderEditorRoute(page: this);
}

/// Has no back swipe: the editor never pops itself, as it may have to ask
/// what to do with the work in it first.
class _RecorderEditorRoute extends PageRoute<void> {
  _RecorderEditorRoute({required RecorderEditorPage page})
    : super(settings: page);

  RecorderEditorPage get _page => settings as RecorderEditorPage;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      RecorderEditorFlightTransition.openDuration;

  @override
  Duration get reverseTransitionDuration =>
      RecorderEditorFlightTransition.closeDuration;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  @override
  Simulation? createSimulation({required bool forward}) => forward
      ? SteadySimulation(duration: transitionDuration)
      : SteadySimulation.back(
          duration: reverseTransitionDuration,
          from: controller!.value,
        );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => RecorderEditorFlightTransition(
    animation: animation,
    opening: _page.opening,
    child: child,
  );
}
