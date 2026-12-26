// ABOUTME: A picture in square blocks of any size, for the pixelate card of
// ABOUTME: the draw editor. A new block size repaints, it decodes nothing.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// [image] filling the widget, in square blocks of [blockSize] logical pixels
/// that start at its top left corner.
class VideoEditorPixelatedPicture extends StatefulWidget {
  const VideoEditorPixelatedPicture({
    required this.image,
    required this.blockSize,
    this.alignment = Alignment.center,
    super.key,
  });

  final ImageProvider image;

  /// The edge length of a block. Changing it repaints the decoded picture, so
  /// it can follow a slider.
  final double blockSize;

  /// Which part of a picture of another shape shows.
  final Alignment alignment;

  @override
  State<VideoEditorPixelatedPicture> createState() =>
      _VideoEditorPixelatedPictureState();
}

class _VideoEditorPixelatedPictureState
    extends State<VideoEditorPixelatedPicture> {
  late final _listener = ImageStreamListener(
    _onImage,
    // Without a picture the card stays empty behind its name.
    onError: (_, _) => _showImage(null),
  );
  ImageStream? _stream;
  ImageInfo? _picture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(VideoEditorPixelatedPicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image != oldWidget.image) _resolve();
  }

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _onImage(ImageInfo picture, bool synchronousCall) => _showImage(picture);

  void _showImage(ImageInfo? picture) {
    setState(() {
      _picture?.dispose();
      _picture = picture;
    });
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _picture?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picture = _picture;
    return CustomPaint(
      size: .infinite,
      painter: picture == null
          ? null
          : _PixelatedPicturePainter(
              picture: picture.image,
              blockSize: widget.blockSize,
              alignment: widget.alignment,
            ),
    );
  }
}

class _PixelatedPicturePainter extends CustomPainter {
  const _PixelatedPicturePainter({
    required this.picture,
    required this.blockSize,
    required this.alignment,
  });

  final ui.Image picture;
  final double blockSize;
  final Alignment alignment;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final block = math.max(1, blockSize).toDouble();
    final blocks = _paintBlocks(size, block);
    canvas.drawImageRect(
      blocks,
      Offset.zero & (size / block),
      Offset.zero & size,
      Paint(),
    );
    blocks.dispose();
  }

  /// The part of the picture that covers [size], with one pixel per block.
  ui.Image _paintBlocks(Size size, double block) {
    final scale =
        math.max(size.width / picture.width, size.height / picture.height) /
        block;
    final offset = alignment.alongOffset(
      Offset(
        size.width / block - picture.width * scale,
        size.height / block - picture.height * scale,
      ),
    );
    final shader = ui.ImageShader(
      picture,
      // The blocks cut off at the right and the bottom edge may reach past the
      // picture.
      .clamp,
      .clamp,
      (Matrix4.translationValues(
        offset.dx,
        offset.dy,
        0,
      )..scaleByDouble(scale, scale, 1, 1)).storage,
      filterQuality: .medium,
    );
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawPaint(Paint()..shader = shader);
    final recording = recorder.endRecording();
    try {
      return recording.toImageSync(
        (size.width / block).ceil(),
        (size.height / block).ceil(),
      );
    } finally {
      recording.dispose();
      shader.dispose();
    }
  }

  @override
  bool shouldRepaint(_PixelatedPicturePainter oldDelegate) =>
      picture != oldDelegate.picture ||
      blockSize != oldDelegate.blockSize ||
      alignment != oldDelegate.alignment;
}
