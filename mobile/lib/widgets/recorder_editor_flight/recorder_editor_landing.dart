// ABOUTME: Marks where the editor shows its video, so the picture flying in
// ABOUTME: from the recorder lands exactly there and hands over to it.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';

/// The flight of a clip's picture from the recorder's clip button into an
/// editor, and of the video's back to it, shared between the editor's route
/// and the parts of that editor.
class RecorderEditorFlight {
  RecorderEditorFlight({
    required this.opening,
    required this.motion,
    required this.pictureOpacity,
    required this.arrival,
  });

  /// How long the landed picture takes to fade into the editor's own video.
  static const handOverDuration = Duration(milliseconds: 160);

  /// How long the controls over the video take to fade out once it leaves for
  /// the button. Short: they stay in place, and it shrinks away under them.
  static const controlsLeaveDuration = Duration(milliseconds: 60);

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
  EditorCanvasPicture? _takenPicture;
  RecorderEditorLanding? _takeOff;

  /// What the editor showed as its video when it was closed, which flies back
  /// to the button, or `null` for the picture that came from there.
  EditorCanvasPicture? get takenPicture => _takenPicture;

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

  /// Sends the video back to the button, as the picture of what it shows now
  /// or, if that has not gone yet, the one that came from there. Returns
  /// whether there is one to fly.
  bool takeOffAgain() {
    if (!_isFlying.value) {
      _takenPicture = _target?._takePicture();
      if (_takenPicture == null) return false;
    }
    _takeOff = landing;
    _hasLanded.value = false;
    _isFlying.value = true;
    return true;
  }

  /// Where the editor shows its video, or `null` until it is laid out.
  ///
  /// Where it was, once it has left: discarded, it is gone from the editor
  /// before that has closed.
  RecorderEditorLanding? get landing => _takeOff ?? _target?._landing;

  void dispose() {
    _takenPicture?.dispose();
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

/// Wraps the editor's canvas, laid out as [geometry] describes, which is where
/// the picture lands and takes off from again.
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
    final frame = widget.geometry.frameIn(context.findRenderObject());
    if (frame == null) return null;
    return RecorderEditorLanding(
      frame: frame,
      renderSize: widget.geometry.renderSize,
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

  EditorCanvasPicture? _takePicture() =>
      EditorMetadataFlightHost.maybeOf(context)?.takePicture();

  void _leave() {
    if (identical(_flight?._target, this)) _flight?._target = null;
  }

  @override
  void deactivate() {
    _leave();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _flight?._target = this;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Keeps [child], the editor's video or what belongs to it, hidden while the
/// picture of that video flies, so it does not show behind its own picture.
class RecorderEditorVideoPart extends StatelessWidget {
  const RecorderEditorVideoPart({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = RecorderEditorFlightScope.maybeOf(context);
    if (flight == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: flight.hasLanded,
      // Always wrapped, so landing never remounts the editor.
      builder: (context, hasLanded, child) =>
          Opacity(opacity: hasLanded ? 1 : 0, child: child),
      child: child,
    );
  }
}

/// Fades [child], which lies over the editor's video, in once the picture
/// flying to that video has landed, and out when it leaves again.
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
        duration: hasLanded
            ? RecorderEditorFlight.handOverDuration
            : RecorderEditorFlight.controlsLeaveDuration,
        child: child,
      ),
      child: child,
    );
  }
}

/// Builds a part of the editor around its video with how much of it is there:
/// `1`, or less while the editor opens out of the recorder's clip button or
/// closes into it.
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
