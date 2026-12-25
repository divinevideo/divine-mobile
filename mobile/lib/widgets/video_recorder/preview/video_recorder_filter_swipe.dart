// ABOUTME: Turns a one-finger swipe across the viewfinder into a step to the
// ABOUTME: next or previous filter, leaving pinches, taps and drags alone.

import 'package:flutter/gestures.dart' show VelocityTracker, kTouchSlop;
import 'package:flutter/widgets.dart';

/// Reads a one-finger sideways swipe across [child] as a step through the
/// filters and hands it to [onStep]: 1 for the next filter, -1 for the one
/// before.
///
/// In reading order, a swipe towards the start brings the next filter in, as
/// turning a page does: right to left, or left to right in a right-to-left
/// language.
///
/// The swipe is read from raw pointer events rather than a gesture
/// recognizer, so it takes nothing from the viewfinder's own gestures: a tap
/// still focuses and a pinch still zooms. A touch that ever had a second
/// finger is no swipe, and neither is one that did not travel at least twice
/// as far sideways as up or down.
class VideoRecorderFilterSwipe extends StatefulWidget {
  const VideoRecorderFilterSwipe({
    required this.onStep,
    required this.child,
    super.key,
  });

  /// How far a finger travels sideways, in logical pixels, to switch the
  /// filter without a flick.
  static const double minDistance = 64;

  /// How fast a shorter flick moves sideways, in logical pixels a second, to
  /// switch the filter.
  static const double minFlingVelocity = 400;

  final ValueChanged<int> onStep;
  final Widget child;

  @override
  State<VideoRecorderFilterSwipe> createState() =>
      _VideoRecorderFilterSwipeState();
}

class _VideoRecorderFilterSwipeState extends State<VideoRecorderFilterSwipe> {
  /// The pointers down on the viewfinder.
  final _pointersDown = <int>{};

  /// The finger that started the touch, where it went down, and how it has
  /// moved since; null between touches.
  int? _pointer;
  Offset? _start;
  VelocityTracker? _tracker;

  /// Whether a second finger joined the touch, which makes it no swipe.
  bool _isMultiTouch = false;

  void _onPointerDown(PointerDownEvent event) {
    if (_pointersDown.isEmpty) {
      _isMultiTouch = false;
      _pointer = event.pointer;
      _start = event.position;
      _tracker = VelocityTracker.withKind(event.kind)
        ..addPosition(event.timeStamp, event.position);
    } else {
      _isMultiTouch = true;
    }
    _pointersDown.add(event.pointer);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _tracker?.addPosition(event.timeStamp, event.position);
  }

  void _onPointerUp(PointerUpEvent event) {
    // A camera flip can remove the viewfinder between down and up.
    if (!mounted) return;
    _pointersDown.remove(event.pointer);
    if (event.pointer != _pointer) return;
    final start = _start;
    final tracker = _tracker;
    _forgetTouch();
    if (start == null || tracker == null || _isMultiTouch) return;
    tracker.addPosition(event.timeStamp, event.position);
    final step = _stepOf(
      event.position - start,
      velocity: tracker.getVelocity().pixelsPerSecond,
    );
    if (step != 0) widget.onStep(step);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _pointersDown.remove(event.pointer);
    if (event.pointer == _pointer) _forgetTouch();
  }

  void _forgetTouch() {
    _pointer = null;
    _start = null;
    _tracker = null;
  }

  /// The step a touch that travelled [delta] and lifted at [velocity] makes,
  /// or 0 for one that is no swipe.
  int _stepOf(Offset delta, {required Offset velocity}) {
    final dx = delta.dx;
    if (dx.abs() < kTouchSlop || dx.abs() < delta.dy.abs() * 2) return 0;
    final isSwipe =
        dx.abs() >= VideoRecorderFilterSwipe.minDistance ||
        (velocity.dx.abs() >= VideoRecorderFilterSwipe.minFlingVelocity &&
            velocity.dx.sign == dx.sign);
    if (!isSwipe) return 0;
    final towardsStart = Directionality.of(context) == TextDirection.rtl
        ? dx > 0
        : dx < 0;
    return towardsStart ? 1 : -1;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: widget.child,
    );
  }
}
