// ABOUTME: Covers the camera preview until the camera has a picture: with the
// ABOUTME: last one, out of focus, which the new one opens up from the shutter.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/utils/is_painted.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_camera_placeholder.dart';
import 'package:openvine/widgets/video_tile_transition/laid_out_transform_path.dart';

/// Covers [child], the preview with its guides, until the camera has a
/// picture. The camera starts while the recorder already shows, as after the
/// editor closes, and its picture would pop in otherwise.
///
/// Coming back from a page the recorder made room for, the cover is what the
/// preview showed last, out of focus, and the camera's picture opens in a
/// circle around the shutter. Without such a picture, as on the first start,
/// the cover is plain and fades.
///
/// Belongs above the key that remounts the preview with each camera: below it,
/// a new camera would throw this state away, and the last picture with it.
class VideoRecorderCameraCurtain extends StatefulWidget {
  const VideoRecorderCameraCurtain({
    required this.child,
    this.shutterOffset = Offset.zero,
    super.key,
  });

  /// Where the shutter is, from the middle of [child].
  final Offset shutterOffset;

  final Widget child;

  /// How long the camera's picture takes to open.
  @visibleForTesting
  static const openDuration = Duration(milliseconds: 420);

  /// How long a cover without a picture takes to fade.
  @visibleForTesting
  static const fadeDuration = Duration(milliseconds: 250);

  @override
  State<VideoRecorderCameraCurtain> createState() =>
      _VideoRecorderCameraCurtainState();
}

class _VideoRecorderCameraCurtainState extends State<VideoRecorderCameraCurtain>
    with SingleTickerProviderStateMixin {
  final GlobalKey _previewKey = GlobalKey(debugLabel: 'camera-curtain-preview');

  /// `0` while the cover is down, `1` once it is gone.
  late final AnimationController _lift = AnimationController(
    vsync: this,
    value: _isWaiting(context.read<VideoRecorderBloc>().state) ? 0 : 1,
  );

  ui.Image? _lastPicture;

  /// An error shows its message in place of the picture.
  static bool _isWaiting(VideoRecorderBlocState state) =>
      !state.isCameraInitialized &&
      state.initializationError == null &&
      !ScreenshotMode.enabled;

  void _onCameraChanged(VideoRecorderBlocState state) {
    if (_isWaiting(state)) {
      _lift.value = 0;
      return;
    }
    // Leaving again before the camera is back also reports a failed start.
    if (!state.isCameraInitialized && !state.recordingLockedForNavigation) {
      _dropPicture();
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _lift.value = 1;
      _dropPicture();
      return;
    }
    unawaited(_open());
  }

  Future<void> _open() async {
    final picture = _lastPicture;
    await _lift.animateTo(
      1,
      duration: picture == null
          ? VideoRecorderCameraCurtain.fadeDuration
          : VideoRecorderCameraCurtain.openDuration,
    );
    // The next start is a different moment, and may be a different place.
    if (mounted && identical(picture, _lastPicture)) _dropPicture();
  }

  /// Takes the picture while the camera still runs: it is released behind the
  /// page that is about to open.
  void _onLeaving(VideoRecorderBlocState state) {
    if (!state.isCameraInitialized) return;
    final picture = _takePicture();
    if (picture == null) return;
    _dropPicture();
    setState(() => _lastPicture = picture);
  }

  ui.Image? _takePicture() {
    final preview = _previewKey.currentContext?.findRenderObject();
    if (preview is! RenderRepaintBoundary ||
        !hasLaidOutTransformPath(preview) ||
        !isPainted(preview)) {
      return null;
    }
    try {
      return _OutOfFocus.render(
        preview.toImageSync(pixelRatio: _OutOfFocus.scale),
      );
    } on Object {
      // The picture is decoration: without one the cover is plain.
      return null;
    }
  }

  void _dropPicture() {
    final picture = _lastPicture;
    if (picture == null) return;
    setState(() => _lastPicture = null);
    picture.dispose();
  }

  @override
  void dispose() {
    _lift.dispose();
    _lastPicture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
        listenWhen: (previous, current) =>
            !previous.recordingLockedForNavigation &&
            current.recordingLockedForNavigation,
        listener: (context, state) => _onLeaving(state),
      ),
      BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
        listenWhen: (previous, current) =>
            _isWaiting(previous) != _isWaiting(current),
        listener: (context, state) => _onCameraChanged(state),
      ),
    ],
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _previewKey, child: widget.child),
        IgnorePointer(
          child: CustomPaint(
            painter: _CurtainPainter(
              picture: _lastPicture,
              lift: _lift,
              shutterOffset: widget.shutterOffset,
            ),
          ),
        ),
      ],
    ),
  );
}

/// The preview's last picture as the cover shows it.
///
/// Blurred once, and so small that nothing is lost by it, rather than in every
/// frame: the camera starts and the editor's video flies while it shows.
abstract final class _OutOfFocus {
  /// Pixels of the picture for each logical pixel of the preview.
  static const double scale = 0.25;

  /// In logical pixels.
  static const double _blurSigma = 14;

  /// Takes over [sharp].
  static ui.Image render(ui.Image sharp) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawImage(
        sharp,
        Offset.zero,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: _blurSigma * scale,
            sigmaY: _blurSigma * scale,
            tileMode: TileMode.clamp,
          ),
      )
      ..drawRect(
        Offset.zero & Size(sharp.width.toDouble(), sharp.height.toDouble()),
        Paint()..color = VineTheme.scrim30,
      );
    final recording = recorder.endRecording();
    try {
      return recording.toImageSync(sharp.width, sharp.height);
    } finally {
      recording.dispose();
      sharp.dispose();
    }
  }
}

class _CurtainPainter extends CustomPainter {
  _CurtainPainter({
    required this.picture,
    required this.lift,
    required this.shutterOffset,
  }) : super(repaint: lift);

  final ui.Image? picture;
  final Animation<double> lift;
  final Offset shutterOffset;

  /// How soft the edge of the opening is, in logical pixels.
  static const double _edge = 56;

  @override
  void paint(Canvas canvas, Size size) {
    if (lift.value >= 1 || size.isEmpty) return;
    final area = Offset.zero & size;
    final picture = this.picture;
    if (picture == null) {
      const color = VideoRecorderCameraPlaceholder.color;
      final opacity = 1 - Curves.easeOut.transform(lift.value);
      canvas.drawRect(
        area,
        Paint()..color = color.withValues(alpha: color.a * opacity),
      );
      return;
    }

    final opening = Curves.easeInOutCubic.transform(lift.value);
    if (opening > 0) canvas.saveLayer(area, Paint());
    paintImage(
      canvas: canvas,
      rect: area,
      image: picture,
      fit: BoxFit.cover,
    );
    if (opening > 0) {
      _cutOut(canvas, area, opening);
      canvas.restore();
    }
  }

  void _cutOut(Canvas canvas, Rect area, double opening) {
    final center = area.center + shutterOffset;
    final farthest = [
      area.topLeft,
      area.topRight,
      area.bottomLeft,
      area.bottomRight,
    ].map((corner) => (corner - center).distance).reduce(math.max);
    final radius = opening * (farthest + _edge);
    const cut = VineTheme.backgroundColor;
    canvas.drawRect(
      area,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = ui.Gradient.radial(
          center,
          radius,
          [cut, cut, cut.withValues(alpha: 0)],
          [0, math.max(0, 1 - _edge / radius), 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_CurtainPainter oldDelegate) =>
      !identical(picture, oldDelegate.picture) ||
      lift != oldDelegate.lift ||
      shutterOffset != oldDelegate.shutterOffset;
}
