// ABOUTME: The editor's side of the flight to the post details: takes the
// ABOUTME: picture of the video, draws it on its way and makes room for it.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_tile_transition/laid_out_transform_path.dart';

/// Lets the video of the editor in [child] fly to the post details and back;
/// see [EditorMetadataFlight].
class EditorMetadataFlightHost extends StatefulWidget {
  const EditorMetadataFlightHost({required this.child, super.key});

  final Widget child;

  /// How long the picture takes to fade into the editor's own video once that
  /// is back.
  static const handBackDuration = Duration(milliseconds: 160);

  /// The host of the editor around [context], if any.
  static EditorMetadataFlightHostState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_HostScope>()?.host;

  @override
  State<EditorMetadataFlightHost> createState() =>
      EditorMetadataFlightHostState();
}

class EditorMetadataFlightHostState extends State<EditorMetadataFlightHost>
    with SingleTickerProviderStateMixin {
  final GlobalKey _regionKey = GlobalKey(
    debugLabel: 'editor-metadata-flight-region',
  );
  final _flight = ValueNotifier<EditorMetadataFlight?>(null);
  final _departure = ProxyAnimation(kAlwaysDismissedAnimation);

  late final _handBack = AnimationController(
    vsync: this,
    duration: EditorMetadataFlightHost.handBackDuration,
  )..addStatusListener(_onHandBackStatus);

  _EditorMetadataCanvasTargetState? _canvas;

  RRect? get _canvasFrame => _canvas?._frame;

  /// Takes the picture of what the video shows now, for the post details about
  /// to open. Returns `null` when they should open without a flight: there is
  /// no picture, or the user asked for less motion.
  EditorMetadataFlight? takeOff() {
    if (MediaQuery.disableAnimationsOf(context)) return null;
    final picture = takePicture();
    if (picture == null) return null;
    final flight = EditorMetadataFlight(
      picture: picture,
      canvasFrame: () => _canvasFrame,
    );
    show(flight);
    return flight;
  }

  /// Draws [flight], which this disposes from now on.
  @visibleForTesting
  void show(EditorMetadataFlight flight) {
    final previous = _flight.value;
    _handBack.reset();
    _departure.parent = flight.departure;
    _flight.value = flight;
    previous?.dispose();
  }

  /// The picture of what the video shows now, which the caller must dispose,
  /// or `null` if there is none.
  ///
  /// Left again before the video was back from a flight, what shows is still
  /// the picture of that one.
  EditorCanvasPicture? takePicture() =>
      _flight.value?.picture.clone() ?? _capture();

  EditorCanvasPicture? _capture() {
    final region = _regionKey.currentContext?.findRenderObject();
    final frame = _canvasFrame;
    if (region is! RenderRepaintBoundary ||
        frame == null ||
        !hasLaidOutTransformPath(region) ||
        !_isPainted(region)) {
      return null;
    }
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final topLeft = region.globalToLocal(frame.outerRect.topLeft) * pixelRatio;
    try {
      return EditorCanvasPicture(
        image: region.toImageSync(pixelRatio: pixelRatio),
        source: topLeft & (frame.outerRect.size * pixelRatio),
      );
    } on Object {
      // The picture is decoration: without one the post details open as any
      // other page.
      return null;
    }
  }

  /// Reading a boundary that has changes to paint asserts in debug builds,
  /// the only ones that can tell. Release reads its last frame.
  static bool _isPainted(RenderRepaintBoundary boundary) {
    var isPainted = true;
    assert(() {
      isPainted = !boundary.debugNeedsPaint;
      return true;
    }(), 'debugNeedsPaint is only readable in debug builds');
    return isPainted;
  }

  /// Fades the picture of [flight] into the editor's own video, which is back,
  /// once the post details are gone.
  Future<void> handBack(EditorMetadataFlight flight) async {
    await flight.closed;
    if (mounted && identical(flight, _flight.value)) {
      _handBack.forward();
    }
  }

  /// A finger on the editor must meet the editor, not a picture of it.
  void _onPointerDown(PointerDownEvent _) {
    if (_flight.value?.isClosed ?? false) _handBack.forward();
  }

  void _onHandBackStatus(AnimationStatus status) {
    if (!status.isCompleted) return;
    final flight = _flight.value;
    _departure.parent = kAlwaysDismissedAnimation;
    _flight.value = null;
    flight?.dispose();
    _handBack.reset();
  }

  @override
  void dispose() {
    _handBack.dispose();
    _flight.value?.dispose();
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _HostScope(
    host: this,
    child: Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: widget.child,
    ),
  );
}

class _HostScope extends InheritedWidget {
  const _HostScope({required this.host, required super.child});

  final EditorMetadataFlightHostState host;

  @override
  bool updateShouldNotify(_HostScope oldWidget) => host != oldWidget.host;
}

/// Holds what the picture is taken of: the video with everything on it.
class EditorMetadataFlightRegion extends StatelessWidget {
  const EditorMetadataFlightRegion({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: EditorMetadataFlightHost.maybeOf(context)?._regionKey,
    child: child,
  );
}

/// Wraps the editor's canvas, laid out as [geometry] describes, which is where
/// the picture takes off and comes back to.
class EditorMetadataCanvasTarget extends StatefulWidget {
  const EditorMetadataCanvasTarget({
    required this.geometry,
    required this.child,
    super.key,
  });

  final VideoEditorCanvasGeometry geometry;
  final Widget child;

  @override
  State<EditorMetadataCanvasTarget> createState() =>
      _EditorMetadataCanvasTargetState();
}

class _EditorMetadataCanvasTargetState
    extends State<EditorMetadataCanvasTarget> {
  EditorMetadataFlightHostState? _host;

  RRect? get _frame => widget.geometry.frameIn(context.findRenderObject());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = EditorMetadataFlightHost.maybeOf(context);
    if (!identical(host, _host)) _leave();
    _host = host?.._canvas = this;
  }

  void _leave() {
    if (identical(_host?._canvas, this)) _host?._canvas = null;
  }

  @override
  void deactivate() {
    _leave();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _host?._canvas = this;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Builds a part of the editor around its video with how much of it is gone:
/// `0`, or more while the video flies to the post details or back.
class EditorMetadataDepartureBuilder extends StatelessWidget {
  const EditorMetadataDepartureBuilder({
    required this.builder,
    this.child,
    super.key,
  });

  final Widget Function(BuildContext context, double departure, Widget? child)
  builder;

  /// Passed on to [builder], for what does not change with the departure.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final departure =
        EditorMetadataFlightHost.maybeOf(context)?._departure ??
        kAlwaysDismissedAnimation;
    return AnimatedBuilder(
      animation: departure,
      builder: (context, child) => builder(context, departure.value, child),
      child: child,
    );
  }
}

/// Fades [child] into the background, which stays the same on the post
/// details, while the video flies there. Fast enough to be gone before the
/// form arrives in its place.
///
/// Drawn over [child] rather than fading it, so a blur in it keeps what it
/// blurs.
class EditorMetadataDepartureCurtain extends StatelessWidget {
  const EditorMetadataDepartureCurtain({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.surfaceContainerHigh;
    return EditorMetadataDepartureBuilder(
      builder: (context, departure, child) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: color.withValues(
            alpha: color.a * math.min(1, 2 * departure),
          ),
        ),
        child: child,
      ),
      child: child,
    );
  }
}

/// Draws the video on its way to the post details and back, at its place in
/// the editor's layers. Fills its parent, but draws beyond it.
class EditorMetadataFlyingPicture extends StatelessWidget {
  const EditorMetadataFlyingPicture({super.key});

  @override
  Widget build(BuildContext context) {
    final host = EditorMetadataFlightHost.maybeOf(context);
    if (host == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ValueListenableBuilder<EditorMetadataFlight?>(
          valueListenable: host._flight,
          builder: (context, flight, _) => flight == null
              ? const SizedBox.shrink()
              : _FlyingPicture(flight: flight, handBack: host._handBack),
        ),
      ),
    );
  }
}

class _FlyingPicture extends StatelessWidget {
  const _FlyingPicture({required this.flight, required this.handBack});

  final EditorMetadataFlight flight;
  final Animation<double> handBack;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([flight.motion, flight.departure, handBack]),
    builder: (context, _) {
      final canvasFrame = flight.canvasFrame;
      final frame = flight.frame;
      final box = context.findRenderObject();
      if (!flight.hasDeparted ||
          canvasFrame == null ||
          frame == null ||
          box is! RenderBox ||
          !hasLaidOutTransformPath(box)) {
        return const SizedBox.expand();
      }
      final toLocal = box.globalToLocal(Offset.zero);
      return SizedBox.expand(
        child: CustomPaint(
          painter: _FlightPainter(
            picture: flight.picture,
            frame: frame.shift(toLocal),
            canvasFrame: canvasFrame.shift(toLocal),
            background: context.vineColors.surfaceContainerHigh,
            departure: flight.departure.value,
            // The video below must not show before the picture is off it.
            hidesVideo: flight.motion.value > 0,
            opacity: 1 - handBack.value,
          ),
        ),
      );
    },
  );
}

class _FlightPainter extends CustomPainter {
  const _FlightPainter({
    required this.picture,
    required this.frame,
    required this.canvasFrame,
    required this.background,
    required this.departure,
    required this.hidesVideo,
    required this.opacity,
  });

  final EditorCanvasPicture picture;
  final RRect frame;
  final RRect canvasFrame;
  final Color background;
  final double departure;
  final bool hidesVideo;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (departure > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = background.withValues(alpha: background.a * departure),
      );
    }
    // Painted over rather than left out: the editor captures its layers while
    // the post details open, which needs them painted.
    if (hidesVideo) {
      canvas.drawRect(canvasFrame.outerRect, Paint()..color = background);
    }
    canvas
      ..save()
      ..clipRRect(frame)
      ..drawImageRect(
        picture.image,
        picture.source,
        frame.outerRect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = background.withValues(alpha: opacity),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FlightPainter oldDelegate) =>
      !identical(picture, oldDelegate.picture) ||
      frame != oldDelegate.frame ||
      canvasFrame != oldDelegate.canvasFrame ||
      background != oldDelegate.background ||
      departure != oldDelegate.departure ||
      hidesVideo != oldDelegate.hidesVideo ||
      opacity != oldDelegate.opacity;
}
