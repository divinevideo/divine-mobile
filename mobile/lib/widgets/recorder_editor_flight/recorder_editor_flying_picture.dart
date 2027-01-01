// ABOUTME: The picture on its way from the recorder's clip button to the
// ABOUTME: editor's video, or back, drawn by the editor below its dock.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_clip/capture_look_filtered.dart';
import 'package:openvine/widgets/video_tile_transition/laid_out_transform_path.dart';

/// Draws the picture flying into this editor or out of it, if the recorder
/// opened it, at its place in the editor's layers. Fills its parent, but draws
/// beyond it.
class RecorderEditorFlyingPicture extends StatelessWidget {
  const RecorderEditorFlyingPicture({super.key});

  @override
  Widget build(BuildContext context) {
    final flight = RecorderEditorFlightScope.maybeOf(context);
    if (flight == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ValueListenableBuilder<bool>(
          valueListenable: flight.isFlying,
          builder: (_, isFlying, _) => isFlying
              ? FadeTransition(
                  opacity: flight.pictureOpacity,
                  child: _FlightPath(flight: flight, area: context),
                )
              : const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _FlightPath extends StatefulWidget {
  const _FlightPath({required this.flight, required this.area});

  final RecorderEditorFlight flight;

  /// The [RecorderEditorFlyingPicture] this fills. Laid out before the picture
  /// takes off, so that is in its place from the first frame.
  final BuildContext area;

  @override
  State<_FlightPath> createState() => _FlightPathState();
}

class _FlightPathState extends State<_FlightPath> {
  /// Where the picture started, kept should the button go away under it.
  Rect? _start;

  /// What flies back, or `null` on the way in.
  late final EditorCanvasPicture? _takenPicture = widget.flight.takenPicture;

  /// The one picture that flies in. It never changes on the way: the two there
  /// could be are moments apart, so changing between them would flicker.
  late ImageProvider? _picture = widget.flight.opening.picture;

  @override
  void initState() {
    super.initState();
    if (_takenPicture == null && _picture == null) unawaited(_loadPicture());
  }

  Future<void> _loadPicture() async {
    await widget.flight.opening.loadStartFrame();
    if (!mounted) return;
    setState(() => _picture = widget.flight.opening.picture);
  }

  /// Where the picture is on its way, in the coordinates of the area.
  RRect? _frame(RecorderEditorLanding? landing) {
    final origin = widget.flight.opening.origin;
    final box = widget.area.findRenderObject();
    if (origin == null || box is! RenderBox || !hasLaidOutTransformPath(box)) {
      return null;
    }
    final start = _start = origin.rect ?? _start;
    if (start == null) return null;
    return RRect.lerp(
      origin.borderRadius.toRRect(start),
      landing?.frame,
      landing == null ? 0 : widget.flight.motion.value,
    )?.shift(box.globalToLocal(Offset.zero));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.flight.motion,
    child: switch ((_takenPicture, _picture)) {
      (final picture?, _) => CustomPaint(painter: _TakenPicture(picture)),
      (null, final picture?) => CaptureLookFiltered(
        look: widget.flight.opening.firstClip?.captureLook,
        child: Image(
          image: RecorderEditorOpening.sized(picture, context),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          frameBuilder: _fadeInLate,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
      (null, null) => null,
    },
    builder: (context, picture) {
      final frame = _frame(widget.flight.landing);
      return Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // Mounted before there is a place to fly to: it holds the picture
          // the recorder had decoded, which the opening editor drops
          // otherwise.
          if (picture != null)
            Positioned.fromRect(
              rect: frame?.outerRect ?? Rect.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.all(frame?.tlRadius ?? Radius.zero),
                child: picture,
              ),
            ),
        ],
      );
    },
  );

  /// Fades in a picture that was not decoded when it took off.
  static Widget _fadeInLate(
    BuildContext context,
    Widget image,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) => wasSynchronouslyLoaded
      ? image
      : AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 120),
          child: image,
        );
}

/// Covers its box with [picture], cropping what does not fit.
class _TakenPicture extends CustomPainter {
  const _TakenPicture(this.picture);

  final EditorCanvasPicture picture;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final source = picture.source;
    canvas.drawImageRect(
      picture.image,
      Alignment.center.inscribe(
        applyBoxFit(BoxFit.cover, source.size, size).source,
        source,
      ),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_TakenPicture oldDelegate) =>
      !identical(picture, oldDelegate.picture);
}
