// ABOUTME: Marks where the editor shows its video, so the picture flying in
// ABOUTME: from the recorder lands exactly there and hands over to it.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_tile_transition/laid_out_transform_path.dart';

/// The flight of a clip's picture from the recorder's clip button into an
/// editor, shared between the editor's route and the parts of that editor.
class RecorderEditorFlight {
  RecorderEditorFlight({
    required this.opening,
    required this.motion,
    required this.pictureOpacity,
    required this.arrival,
  });

  /// How long the landed picture takes to fade into the editor's own video.
  static const handOverDuration = Duration(milliseconds: 160);

  final RecorderEditorOpening opening;

  /// How far the picture is on its way from the button to the video.
  final Animation<double> motion;

  final Animation<double> pictureOpacity;

  /// How much of the editor around its video is there. The picture flies
  /// between that background and the dock, so they can't fade in as one.
  final Animation<double> arrival;

  final _isFlying = ValueNotifier<bool>(true);
  final _hasLanded = ValueNotifier<bool>(false);

  _RecorderEditorLandingTargetState? _target;

  /// Whether the picture shows: on its way, or fading into the video.
  ValueListenable<bool> get isFlying => _isFlying;

  /// Whether the picture has reached the editor's video, which shows from
  /// then on.
  ValueListenable<bool> get hasLanded => _hasLanded;

  /// Shows the editor's own video.
  void land() => _hasLanded.value = true;

  /// Takes the picture away, landing it if it has not.
  void end() {
    land();
    _isFlying.value = false;
  }

  /// Where the editor shows its video, or `null` until it is laid out.
  RecorderEditorLanding? get landing => _target?._landing;

  void dispose() {
    _isFlying.dispose();
    _hasLanded.dispose();
  }
}

/// Where the editor shows its video.
@immutable
class RecorderEditorLanding {
  const RecorderEditorLanding({required this.frame, required this.renderSize});

  /// The visible frame with its corners, in global coordinates.
  final RRect frame;

  /// The editor's render space, whose height bounds how large it decodes its
  /// loading picture.
  final Size renderSize;
}

/// Offers a [flight] to the editor below it.
class RecorderEditorFlightScope extends InheritedWidget {
  const RecorderEditorFlightScope({
    required this.flight,
    required super.child,
    super.key,
  });

  final RecorderEditorFlight flight;

  /// The flight that opened the editor around [context], or `null` when it
  /// was opened another way.
  static RecorderEditorFlight? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<RecorderEditorFlightScope>()
      ?.flight;

  @override
  bool updateShouldNotify(RecorderEditorFlightScope oldWidget) =>
      flight != oldWidget.flight;
}

/// Wraps the editor's canvas, laid out as [geometry] describes, and keeps it
/// hidden until the picture flying to it has landed, so the video does not
/// show behind its own picture.
class RecorderEditorLandingTarget extends StatefulWidget {
  const RecorderEditorLandingTarget({
    required this.geometry,
    required this.child,
    super.key,
  });

  final VideoEditorCanvasGeometry geometry;
  final Widget child;

  @override
  State<RecorderEditorLandingTarget> createState() =>
      _RecorderEditorLandingTargetState();
}

class _RecorderEditorLandingTargetState
    extends State<RecorderEditorLandingTarget> {
  RecorderEditorFlight? _flight;

  RecorderEditorLanding? get _landing {
    final box = context.findRenderObject();
    if (box is! RenderBox || !hasLaidOutTransformPath(box)) return null;
    final VideoEditorCanvasGeometry(:targetSize, :bodySize, :renderSize) =
        widget.geometry;
    if (bodySize.isEmpty) return null;
    // As the player and its loading picture round the frame.
    final radius =
        VideoEditorConstants.canvasRadius * targetSize.width / bodySize.width;
    return RecorderEditorLanding(
      frame: RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: box.localToGlobal(box.size.center(Offset.zero)),
          width: targetSize.width,
          height: targetSize.height,
        ),
        Radius.circular(radius),
      ),
      renderSize: renderSize,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final flight = RecorderEditorFlightScope.maybeOf(context);
    if (identical(flight, _flight)) return;
    _leave();
    _flight = flight?.._target = this;
  }

  void _leave() {
    if (identical(_flight?._target, this)) _flight?._target = null;
  }

  @override
  void dispose() {
    _leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flight = _flight;
    if (flight == null) return widget.child;
    return ValueListenableBuilder<bool>(
      valueListenable: flight.hasLanded,
      // Always wrapped, so landing never remounts the editor.
      builder: (context, hasLanded, child) =>
          Opacity(opacity: hasLanded ? 1 : 0, child: child),
      child: widget.child,
    );
  }
}

/// Fades [child], which lies over the editor's video, in once the picture
/// flying to that video has landed.
///
/// Nothing in [child] may share a blur with something outside it, which would
/// blur the fading layer instead of what is behind it.
class RecorderEditorLandedReveal extends StatelessWidget {
  const RecorderEditorLandedReveal({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = RecorderEditorFlightScope.maybeOf(context);
    if (flight == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: flight.hasLanded,
      builder: (context, hasLanded, child) => AnimatedOpacity(
        opacity: hasLanded ? 1 : 0,
        duration: RecorderEditorFlight.handOverDuration,
        child: child,
      ),
      child: child,
    );
  }
}

/// Builds a part of the editor around its video with how much of it is there:
/// `1`, or less while the editor opens out of the recorder's clip button.
class RecorderEditorArrivalBuilder extends StatelessWidget {
  const RecorderEditorArrivalBuilder({
    required this.builder,
    this.child,
    super.key,
  });

  final Widget Function(BuildContext context, double arrival, Widget? child)
  builder;

  /// Passed on to [builder], for what does not change with the arrival.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final arrival =
        RecorderEditorFlightScope.maybeOf(context)?.arrival ??
        kAlwaysCompleteAnimation;
    return AnimatedBuilder(
      animation: arrival,
      builder: (context, child) => builder(context, arrival.value, child),
      child: child,
    );
  }
}
