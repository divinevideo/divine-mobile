// ABOUTME: Focus peaking over the viewfinder while manual focus is dragged
// ABOUTME: Runs shaders/focus_peaking.frag as an image filter, preview only

import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Paints the sharp edges of [child] red while
/// [VideoRecorderBlocState.isFocusPeakingVisible], and passes it through
/// untouched otherwise.
///
/// Preview only: the recorder writes the raw camera frames. The filter is an
/// `ImageFilter.shader`, which only Impeller can run; on any other renderer
/// the viewfinder shows the plain picture and manual focus still works.
class VideoRecorderFocusPeaking extends StatefulWidget {
  /// Creates the focus peaking filter around [child].
  const VideoRecorderFocusPeaking({required this.child, super.key});

  /// The picture to highlight.
  final Widget child;

  @override
  State<VideoRecorderFocusPeaking> createState() =>
      _VideoRecorderFocusPeakingState();
}

class _VideoRecorderFocusPeakingState extends State<VideoRecorderFocusPeaking> {
  static const _assetKey = 'shaders/focus_peaking.frag';

  /// The compiled program, shared by every viewfinder: compiling is slow,
  /// building a shader from it is not.
  static ui.FragmentProgram? _program;
  static Future<ui.FragmentProgram>? _loading;

  /// Keeps the picture's state, such as a video backdrop's playback, when
  /// the filter goes on or off around it.
  final GlobalKey _childKey = GlobalKey();

  ui.FragmentShader? _shader;

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  /// The shader for the loaded program, built once; null until the program
  /// has loaded.
  ui.FragmentShader? _ensureShader() {
    if (_shader case final shader?) return shader;
    final program = _program;
    if (program == null) {
      _load();
      return null;
    }
    return _shader = program.fragmentShader();
  }

  void _load() {
    if (_loading != null) return;
    final loading = _loading = ui.FragmentProgram.fromAsset(_assetKey);
    runDetached(
      loading.then((program) {
        _program = program;
        if (mounted) setState(() {});
      }),
      'load focus peaking shader',
      logName: 'VideoRecorderFocusPeaking',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isVisible = context.select(
      (VideoRecorderBloc b) => b.state.isFocusPeakingVisible,
    );
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    if (!isVisible || !ui.ImageFilter.isShaderFilterSupported) return child;
    final shader = _ensureShader();
    if (shader == null) return child;
    return ImageFiltered(
      imageFilter: ui.ImageFilter.shader(shader),
      child: child,
    );
  }
}
