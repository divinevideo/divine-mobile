// ABOUTME: Swipe towards the trailing edge, started anywhere on a page, that
// ABOUTME: drags its route's transition back by hand and pops it or settles.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// How far, in screen widths, a route must be dragged for letting go slowly
/// to pop it.
///
/// Less than the half a Cupertino page route asks for: a swipe that starts in
/// the middle of the screen has only half its width left to travel.
const double _closeDistance = 0.3;

/// How fast, in screen widths per second, a release flings the route out or
/// back regardless of how far it was dragged.
const double _minFlingVelocity = 1;

// Matches Cupertino's minimum width for an edge swipe.
const double _edgeWidth = 20;

/// Whether the platform's own page routes have a back swipe, which a
/// [BackSwipeDetector] extends to the whole page.
bool get platformHasBackSwipe => switch (defaultTargetPlatform) {
  TargetPlatform.iOS || TargetPlatform.macOS => true,
  _ => false,
};

/// Starts a [BackSwipeGesture] when a drag towards the trailing edge begins
/// anywhere on [child], while [enabledCallback] allows it.
///
/// Extends the back swipe a Cupertino page route has along its leading edge
/// to the whole page, as the fullscreen players of other video apps do. It
/// only starts on a drag that sets off towards the trailing edge, so one the
/// other way is left to [child]. Away from the leading edge, a horizontal drag
/// a descendant recognizes, as a horizontal list's, takes precedence; so does
/// one with a pointer the descendant passed to [excludePointer]. On the strip
/// along the leading edge the swipe takes the drag first, as iOS's own back
/// swipe does. A second finger landing before the swipe starts makes the
/// touch a pinch, which the swipe leaves alone. A mouse only swipes from the
/// strip, as with the platform's own edge swipe.
class BackSwipeDetector extends StatefulWidget {
  /// Watches every drag on [child].
  const BackSwipeDetector({
    required this.enabledCallback,
    required this.onStartPopGesture,
    required this.child,
    super.key,
  });

  /// Whether a drag starting now may pop the route.
  final ValueGetter<bool> enabledCallback;

  /// Starts dragging the route.
  final ValueGetter<BackSwipeGesture> onStartPopGesture;

  /// The route's transition and page.
  final Widget child;

  /// The leading-edge strip reserved for a back swipe, including any notch.
  static double edgeWidthOf(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final leadingPadding = switch (Directionality.of(context)) {
      TextDirection.rtl => padding.right,
      TextDirection.ltr => padding.left,
    };
    return math.max(leadingPadding, _edgeWidth);
  }

  /// Keeps the back swipe around [context] from starting with [pointer],
  /// which went down on a descendant that handles horizontal drags itself
  /// outside the gesture arena.
  ///
  /// Call it while the pointer goes down: the descendant's pointer listener
  /// is called before the detector's.
  static void excludePointer(BuildContext context, int pointer) {
    context
        .getInheritedWidgetOfExactType<_BackSwipeScope>()
        ?.excludedPointers
        .add(pointer);
  }

  @override
  State<BackSwipeDetector> createState() => _BackSwipeDetectorState();
}

class _BackSwipeDetectorState extends State<BackSwipeDetector> {
  late final _BackSwipeRecognizer _recognizer =
      _BackSwipeRecognizer(debugOwner: this)
        ..onStart = _onStart
        ..onUpdate = _onUpdate
        ..onEnd = _onEnd
        ..onCancel = _onCancel;

  /// The pointers down on the page.
  final Set<int> _pointers = {};

  /// The pointers a descendant handles itself.
  ///
  /// See [BackSwipeDetector.excludePointer].
  final Set<int> _excludedPointers = {};

  BackSwipeGesture? _gesture;

  /// The released gesture, until its route has settled.
  BackSwipeGesture? _settlingGesture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recognizer
      ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
      ..closingSign = switch (Directionality.of(context)) {
        TextDirection.rtl => -1,
        TextDirection.ltr => 1,
      };
  }

  @override
  void dispose() {
    _recognizer.dispose();
    // The route can go away mid-drag or while settling, taking its
    // transition, and the gesture's end with it.
    _gesture?.abandon();
    _settlingGesture?.abandon();
    _gesture = null;
    _settlingGesture = null;
    super.dispose();
  }

  void _onStart(DragStartDetails details) {
    // Since the pointer went down, a page may have opened above, or the
    // route may have been popped: ask again now that the drag starts.
    if (!widget.enabledCallback()) return;
    _gesture = widget.onStartPopGesture();
  }

  void _onUpdate(DragUpdateDetails details) {
    _gesture?.dragUpdate(_logical(details.primaryDelta! / context.size!.width));
  }

  void _onEnd(DragEndDetails details) {
    _release(
      _logical(details.velocity.pixelsPerSecond.dx / context.size!.width),
    );
  }

  void _onCancel() {
    // Also called for a pointer that never started a drag.
    _release(0);
  }

  void _release(double velocity) {
    _gesture?.dragEnd(velocity);
    if (_gesture != null) _settlingGesture = _gesture;
    _gesture = null;
  }

  void _onEdgePointerDown(PointerDownEvent event) =>
      _onPointerDown(event, onEdge: true);

  void _onPointerDown(PointerDownEvent event, {bool onEdge = false}) {
    // A mouse drag starts after a single pixel, so away from the edge a click
    // that drifts would turn into a swipe instead of reaching the page.
    if (event.kind == PointerDeviceKind.mouse && !onEdge) return;

    // The edge strip and the listener around the page both hear a pointer
    // that goes down on the strip; the strip hears it first.
    if (!_pointers.add(event.pointer)) return;
    if (_pointers.length > 1) {
      // A pinch, unless the swipe is already under way.
      if (_gesture == null) _recognizer.bowOut();
      return;
    }
    if (_excludedPointers.contains(event.pointer)) return;
    if (widget.enabledCallback()) _recognizer.addPointer(event);
  }

  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    _excludedPointers.remove(event.pointer);
  }

  double _logical(double value) => switch (Directionality.of(context)) {
    TextDirection.rtl => -value,
    TextDirection.ltr => value,
  };

  @override
  Widget build(BuildContext context) {
    return _BackSwipeScope(
      excludedPointers: _excludedPointers,
      // Around the page rather than over it: its own recognizers are offered
      // each drag first, and a horizontal one among them wins it.
      child: Listener(
        onPointerDown: _onPointerDown,
        onPointerUp: _onPointerEnd,
        onPointerCancel: _onPointerEnd,
        behavior: HitTestBehavior.translucent,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            // Over the page: the swipe is offered a drag here first.
            PositionedDirectional(
              start: 0,
              width: BackSwipeDetector.edgeWidthOf(context),
              top: 0,
              bottom: 0,
              child: Listener(
                onPointerDown: _onEdgePointerDown,
                behavior: HitTestBehavior.translucent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackSwipeScope extends InheritedWidget {
  const _BackSwipeScope({required this.excludedPointers, required super.child});

  final Set<int> excludedPointers;

  @override
  bool updateShouldNotify(_BackSwipeScope oldWidget) => false;
}

/// A horizontal drag that only starts towards the trailing edge.
class _BackSwipeRecognizer extends HorizontalDragGestureRecognizer {
  _BackSwipeRecognizer({super.debugOwner}) {
    // Left alone in the arena, it wins as soon as the pointer goes down: it
    // still waits for a drag the right way before starting.
    onlyAcceptDragOnThreshold = true;
  }

  /// 1 when the trailing edge is on the right, -1 when it is on the left.
  double closingSign = 1;

  /// Whether it has won the arena for the pointer it tracks.
  bool _won = false;

  /// Whether the drag may no longer start, until the pointer lifts.
  bool _barred = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _won = false;
    _barred = false;
    super.addAllowedPointer(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      !_barred &&
      globalDistanceMoved * closingSign >
          computeHitSlop(pointerDeviceKind, gestureSettings);

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerMoveEvent &&
        -globalDistanceMoved * closingSign >
            computeHitSlop(event.kind, gestureSettings)) {
      // Set off towards the leading edge: leave the drag to the page.
      bowOut();
    }
  }

  @override
  void acceptGesture(int pointer) {
    _won = true;
    super.acceptGesture(pointer);
  }

  /// Keeps the drag from starting until the pointer lifts, and stops
  /// competing for it unless it has already won it.
  void bowOut() {
    _barred = true;
    if (!_won) resolve(GestureDisposition.rejected);
  }
}

/// A page route that a [BackSwipeDetector] swipes back.
///
/// Holds the swipe until each route popped directly above it has finished
/// closing, or a second swipe made in the meantime would pop this route too.
/// The route's secondary animation is not enough to tell: it only follows a
/// route above that animates together with this one, not a fade page or a
/// sheet. A route popped above one of those while it was on top is reported
/// to that route, not this one, so it is not waited for.
mixin BackSwipeRoute<T> on PageRoute<T> {
  /// The routes popped above this one, until they have left the navigator.
  final List<Route<dynamic>> _poppedAbove = [];

  /// How many times a route has opened or been popped above this one.
  int _changesAbove = 0;

  /// Whether a swipe may start now.
  bool get canStartBackSwipe =>
      isUncovered && popGestureEnabled && !popGestureInProgress;

  /// Whether this is the top route, with no route above it still closing.
  bool get isUncovered {
    _poppedAbove.removeWhere(_hasLeftNavigator);
    return isCurrent && _poppedAbove.isEmpty;
  }

  /// Whether, from now on, this route stays uncovered: no route opens above
  /// it, not even one that has gone again.
  ValueGetter<bool> watchUncovered() {
    final changes = _changesAbove;
    return () => isUncovered && _changesAbove == changes;
  }

  @override
  void didChangeNext(Route<dynamic>? nextRoute) {
    super.didChangeNext(nextRoute);
    if (nextRoute != null) _changesAbove++;
  }

  @override
  void didPopNext(Route<dynamic> nextRoute) {
    super.didPopNext(nextRoute);
    _changesAbove++;
    _poppedAbove
      ..removeWhere(_hasLeftNavigator)
      ..add(nextRoute);
  }

  // A popped route is disposed, leaving its navigator, once it has finished
  // closing.
  static bool _hasLeftNavigator(Route<dynamic> route) =>
      route.navigator == null;
}

/// Drags a route's transition back by hand, from 1 (open) towards 0 (closed),
/// and when released pops the route or settles it back open.
///
/// [inProgress], if given, is `true` from the start of the drag until the
/// route has settled, so the transition can follow the finger linearly
/// throughout, rather than switching to its own curves when the finger
/// lifts. The navigator's user gesture lasts as long.
class BackSwipeGesture {
  /// Starts dragging [controller], the route's, back.
  BackSwipeGesture({
    required this.navigator,
    required this.controller,
    required this.isCurrent,
    required this.isActive,
    required this.openDuration,
    required this.closeDuration,
    this.inProgress,
  }) {
    navigator.didStartUserGesture();
    inProgress?.value = true;
  }

  /// The navigator the route is in.
  final NavigatorState navigator;

  /// The route's transition controller.
  final AnimationController controller;

  /// Whether the route is being dragged or settling from a drag.
  final ValueNotifier<bool>? inProgress;

  /// Whether the route has stayed the top one, with no route above it, since
  /// the drag started. Once `false`, it must stay `false`, even after a route
  /// that covered it has gone.
  final ValueGetter<bool> isCurrent;

  /// Whether the route is still in the navigator.
  final ValueGetter<bool> isActive;

  /// How long settling back open from fully closed takes.
  final Duration openDuration;

  /// How long closing from fully open takes.
  final Duration closeDuration;

  /// Whether the navigator's user gesture has ended.
  bool _stopped = false;

  /// The finger has moved [delta] screen widths towards closing.
  ///
  /// Once the route is popped or covered, the finger no longer moves it: a
  /// pop's own closing transition must run to the end to remove the route.
  void dragUpdate(double delta) {
    if (!isCurrent()) return;
    controller.value -= delta;
  }

  /// The finger has lifted moving at [velocity] screen widths per second
  /// towards closing.
  void dragEnd(double velocity) {
    final current = isCurrent();
    final bool open;
    if (!current) {
      // Popped or covered while dragging, even if a cover has since gone:
      // follow what happened to the route.
      open = isActive();
    } else if (velocity.abs() >= _minFlingVelocity) {
      open = velocity <= 0;
    } else {
      open = controller.value > 1 - _closeDistance;
    }
    if (open) {
      controller.animateTo(
        1,
        duration: openDuration * (1 - controller.value),
        curve: Curves.easeOutCubic,
      );
    } else {
      if (current) navigator.pop();
      // The pop may have finished at once if the route was fully dragged out.
      if (controller.isAnimating) {
        controller.animateBack(
          0,
          duration: closeDuration * controller.value,
          curve: Curves.easeOutCubic,
        );
      }
    }
    if (controller.isAnimating) {
      void settled(AnimationStatus status) {
        if (status.isAnimating) return;
        controller.removeStatusListener(settled);
        _stop();
      }

      controller.addStatusListener(settled);
    } else {
      _stop();
    }
  }

  /// The route went away mid-drag or while settling, taking its transition
  /// with it.
  void abandon() {
    if (_stopped) return;
    _stopped = true;
    // Disposal is no time to change the navigator's state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (navigator.mounted) navigator.didStopUserGesture();
    });
  }

  void _stop() {
    if (_stopped) return;
    _stopped = true;
    inProgress?.value = false;
    if (navigator.mounted) navigator.didStopUserGesture();
  }
}
