// ABOUTME: The post details' side of the flight from the editor: where the
// ABOUTME: video lands as the cover, and how the rest arrives around it.

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/video_tile_transition/laid_out_transform_path.dart';

/// Offers a [flight] to the post details below it.
class EditorMetadataFlightScope extends InheritedWidget {
  const EditorMetadataFlightScope({
    required this.flight,
    required super.child,
    super.key,
  });

  final EditorMetadataFlight flight;

  /// The flight that opened the post details around [context], or `null` when
  /// they were opened another way.
  static EditorMetadataFlight? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<EditorMetadataFlightScope>()
      ?.flight;

  @override
  bool updateShouldNotify(EditorMetadataFlightScope oldWidget) =>
      flight != oldWidget.flight;
}

/// Builds the page of the post details, which leaves out its background while
/// it is see-through: the editor shows below it and draws the flying video.
class EditorMetadataSeeThroughBuilder extends StatelessWidget {
  const EditorMetadataSeeThroughBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context, {required bool isSeeThrough})
  builder;

  @override
  Widget build(BuildContext context) {
    final flight = EditorMetadataFlightScope.maybeOf(context);
    if (flight == null) return builder(context, isSeeThrough: false);
    return ValueListenableBuilder<bool>(
      valueListenable: flight.isSeeThrough,
      builder: (context, isSeeThrough, _) =>
          builder(context, isSeeThrough: isSeeThrough),
    );
  }
}

/// Wraps the cover, which is where the editor's video lands and takes off for
/// the way back. The cover fades in over the video once it is there.
class EditorMetadataCoverTarget extends StatefulWidget {
  const EditorMetadataCoverTarget({required this.child, super.key});

  final Widget child;

  @override
  State<EditorMetadataCoverTarget> createState() =>
      _EditorMetadataCoverTargetState();
}

class _EditorMetadataCoverTargetState extends State<EditorMetadataCoverTarget> {
  EditorMetadataFlight? _flight;
  VoidCallback? _detach;

  /// Where the cover is once landed, or `null` while its middle is scrolled
  /// out of view: a video that lands there would lie over the header.
  RRect? _frame() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !hasLaidOutTransformPath(box)) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is RenderBox) {
      final shown = viewport.localToGlobal(Offset.zero) & viewport.size;
      if (!shown.contains(rect.center)) return null;
    }
    return RRect.fromRectAndRadius(
      rect,
      const Radius.circular(VideoEditorConstants.clipPreviewCornerRadius),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final flight = EditorMetadataFlightScope.maybeOf(context);
    if (identical(flight, _flight)) return;
    _detach?.call();
    _flight = flight;
    _detach = flight?.attachCover(_frame);
  }

  // Not in dispose: the editor still draws in the frame that takes the cover
  // away.
  @override
  void deactivate() {
    _detach?.call();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _detach = _flight?.attachCover(_frame);
  }

  @override
  Widget build(BuildContext context) {
    final flight = _flight;
    if (flight == null) return widget.child;
    return FadeTransition(
      opacity: flight.coverOpacity,
      child: AnimatedBuilder(
        animation: flight.motion,
        builder: (context, cover) =>
            Transform(transform: _onVideo(flight), child: cover),
        child: widget.child,
      ),
    );
  }

  /// Lays the cover, which has the shape of the video, on the video. It leaves
  /// with it on the way back rather than staying behind while it fades.
  static Matrix4 _onVideo(EditorMetadataFlight flight) {
    if (!flight.isSeeThrough.value) return Matrix4.identity();
    final video = flight.frame?.outerRect;
    final cover = flight.coverFrame?.outerRect;
    if (video == null || cover == null || cover.isEmpty) {
      return Matrix4.identity();
    }
    final offset = video.topLeft - cover.topLeft;
    return Matrix4.translationValues(offset.dx, offset.dy, 0)..scaleByDouble(
      video.width / cover.width,
      video.height / cover.height,
      1,
      1,
    );
  }
}

/// Brings in the header of the post details, where the editor's top buttons
/// were.
class EditorMetadataHeaderArrival extends StatelessWidget {
  const EditorMetadataHeaderArrival({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = EditorMetadataFlightScope.maybeOf(context);
    if (flight == null) return child;
    return FadeTransition(opacity: flight.headerArrival, child: child);
  }
}

/// Brings in the form below the cover. It hangs on the lower edge of the
/// flying video, which pulls it up.
class EditorMetadataFormArrival extends StatelessWidget {
  const EditorMetadataFormArrival({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = EditorMetadataFlightScope.maybeOf(context);
    if (flight == null) return child;
    // Beside the cover rather than below it, it has nothing to hang on.
    final isBeside = context.adaptiveLayout.isWideLandscape;
    return FadeTransition(
      opacity: flight.formArrival,
      child: AnimatedBuilder(
        animation: flight.motion,
        builder: (context, form) => Transform.translate(
          offset: Offset(0, isBeside ? 0 : _hang(flight)),
          child: form,
        ),
        child: child,
      ),
    );
  }

  static double _hang(EditorMetadataFlight flight) {
    if (!flight.isSeeThrough.value) return 0;
    final video = flight.frame;
    final cover = flight.coverFrame;
    if (video == null || cover == null) return 0;
    return math.max(0, video.bottom - cover.bottom);
  }
}

/// Slides the buttons at the bottom of the post details in, where the editor's
/// dock was.
class EditorMetadataFooterArrival extends StatelessWidget {
  const EditorMetadataFooterArrival({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = EditorMetadataFlightScope.maybeOf(context);
    if (flight == null) return child;
    return FadeTransition(
      opacity: flight.footerArrival,
      child: AnimatedBuilder(
        animation: flight.footerArrival,
        builder: (context, footer) => FractionalTranslation(
          translation: Offset(0, 1 - flight.footerArrival.value),
          child: footer,
        ),
        child: child,
      ),
    );
  }
}
