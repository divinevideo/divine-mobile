// ABOUTME: Tile preview of a clip transition Divine draws with its own shader.
// ABOUTME: Feeds both clips' boundary frames to the native effect's shader.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:openvine/models/video_editor/divine_clip_transition.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// A clip's boundary frame for [TransitionShaderPreview]: the picture at
/// [path], or a gradient of [fallback] from top to bottom without one.
typedef TransitionPreviewFrame = ({String? path, List<Color> fallback});

/// Draws [transition] at [progress], from 0 to 1, over the frames [from] and
/// [to], with the shader its native renderer draws the video with.
///
/// Shows [placeholder] until the shader has loaded.
class TransitionShaderPreview extends StatefulWidget {
  const TransitionShaderPreview({
    required this.transition,
    required this.progress,
    required this.from,
    required this.to,
    required this.placeholder,
    super.key,
  });

  final DivineClipTransition transition;
  final double progress;
  final TransitionPreviewFrame from;
  final TransitionPreviewFrame to;
  final Widget placeholder;

  /// Forgets the shaders read so far, so a test sees them load.
  @visibleForTesting
  static void resetForTesting() =>
      _TransitionShaderPreviewState._programs.clear();

  @override
  State<TransitionShaderPreview> createState() =>
      _TransitionShaderPreviewState();
}

class _TransitionShaderPreviewState extends State<TransitionShaderPreview> {
  /// The ones read so far, so a tile that comes back draws at once.
  static final _programs = <DivineClipTransition, ui.FragmentProgram>{};

  ui.FragmentShader? _shader;
  late final _from = _FrameImage(_repaint);
  late final _to = _FrameImage(_repaint);

  void _repaint() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _loadShader();
  }

  @override
  void didUpdateWidget(TransitionShaderPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transition != widget.transition) _loadShader();
  }

  @override
  void dispose() {
    _shader?.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _loadShader() {
    final transition = widget.transition;
    final loaded = _programs[transition];
    if (loaded != null) {
      _useProgram(loaded);
      return;
    }
    runDetached(
      ui.FragmentProgram.fromAsset(transition.previewShader).then((program) {
        _programs[transition] = program;
        if (!mounted || widget.transition != transition) return;
        setState(() => _useProgram(program));
      }),
      'load the ${transition.name} transition tile shader',
      logName: 'TransitionShaderPreview',
      category: LogCategory.video,
    );
  }

  void _useProgram(ui.FragmentProgram program) {
    _shader?.dispose();
    _shader = program.fragmentShader();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) return widget.placeholder;
    final configuration = createLocalImageConfiguration(context);
    _from.resolve(widget.from.path, configuration);
    _to.resolve(widget.to.path, configuration);
    return CustomPaint(
      painter: _TransitionShaderPainter(
        shader: shader,
        progress: widget.progress,
        from: _from,
        to: _to,
        fallbacks: (widget.from.fallback, widget.to.fallback),
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      child: const SizedBox.expand(),
    );
  }
}

/// One frame as the texture a transition shader reads: its picture, shared
/// with the other tiles through the image cache, cropped to the tile.
class _FrameImage {
  _FrameImage(this._onChanged);

  final VoidCallback _onChanged;

  late final _listener = ImageStreamListener(
    (info, synchronousCall) {
      _show(info);
      if (!synchronousCall) _onChanged();
    },
    // A frame that cannot be read keeps its fallback, as in the other tiles.
    onError: (_, _) {},
  );

  String? _path;
  ImageStream? _stream;
  ImageInfo? _info;
  ui.Image? _texture;
  (Size, double, List<Color>)? _textureFor;

  /// Reads the picture at [path], unless it is the one shown already. The one
  /// before stays until it is there.
  void resolve(String? path, ImageConfiguration configuration) {
    if (path == _path) return;
    _path = path;
    _stream?.removeListener(_listener);
    _stream = null;
    if (path == null) {
      _show(null);
      return;
    }
    _stream = FileImage(File(path)).resolve(configuration)
      ..addListener(_listener);
  }

  void _show(ImageInfo? info) {
    _info?.dispose();
    _info = info;
    _textureFor = null;
  }

  /// The picture covering [size], or a gradient of [fallback] without one.
  ui.Image texture(Size size, double pixelRatio, List<Color> fallback) {
    final key = (size, pixelRatio, fallback);
    final current = _texture;
    if (current != null && _textureFor == key) return current;
    current?.dispose();
    _textureFor = key;
    return _texture = _draw(size, pixelRatio, fallback);
  }

  ui.Image _draw(Size size, double pixelRatio, List<Color> fallback) {
    final bounds = Offset.zero & size;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio);
    final image = _info?.image;
    if (image == null) {
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: fallback,
          ).createShader(bounds),
      );
    } else {
      paintImage(
        canvas: canvas,
        rect: bounds,
        image: image,
        fit: BoxFit.cover,
      );
    }
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(
        (size.width * pixelRatio).ceil(),
        (size.height * pixelRatio).ceil(),
      );
    } finally {
      picture.dispose();
    }
  }

  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    _texture?.dispose();
  }
}

class _TransitionShaderPainter extends CustomPainter {
  _TransitionShaderPainter({
    required this.shader,
    required this.progress,
    required this.from,
    required this.to,
    required this.fallbacks,
    required this.pixelRatio,
  });

  final ui.FragmentShader shader;
  final double progress;
  final _FrameImage from;
  final _FrameImage to;
  final (List<Color>, List<Color>) fallbacks;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    // The shader reads each texture whole, so both are the tile's size, as the
    // native renderers get both frames at one size.
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, progress.clamp(0, 1))
      ..setImageSampler(0, from.texture(size, pixelRatio, fallbacks.$1))
      ..setImageSampler(1, to.texture(size, pixelRatio, fallbacks.$2));
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  // Only built anew for a new progress, picture or shader.
  @override
  bool shouldRepaint(_TransitionShaderPainter oldDelegate) => true;
}
