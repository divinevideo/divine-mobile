import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';
import 'package:infinite_video_feed/src/utils/display_aspect_ratio.dart';

/// Displays a single video item with a native video player.
///
/// When [controller] is `null` (the video has not been preloaded yet),
/// nothing is shown.
///
/// Uses [shouldPortraitExpand] to control how the video texture is inscribed
/// into the available space. Because a [Texture] widget has no intrinsic size,
/// this widget listens for video dimension updates from the controller
/// and sizes the texture explicitly so the [FittedBox] transform stays
/// finite.
class VideoItemWidget extends StatefulWidget {
  /// Creates a [VideoItemWidget].
  const VideoItemWidget({
    this.controller,
    this.shouldPortraitExpand = true,
    this.mayHaveLegacyStretch = false,
    this.letterboxAlignment = Alignment.center,
    super.key,
  });

  /// The native video player controller, or `null` if the video
  /// has not been initialized yet.
  final DivineVideoPlayerController? controller;

  /// Controls how the video is fitted into its layout bounds.
  ///
  /// When `true`, non-square videos use [BoxFit.cover] while
  /// square (1:1) videos use [BoxFit.contain].
  /// When `false`, all videos use [BoxFit.contain].
  final bool shouldPortraitExpand;

  /// Whether the video may be served from a rendition the pre-fix
  /// transcoder stretched to 16:9, so a matching decoded frame is laid out
  /// square. See [mayHaveLegacyStretchedRendition].
  final bool mayHaveLegacyStretch;

  /// Where a contained (letterboxed) video sits in its layout bounds.
  ///
  /// Only a [BoxFit.contain] fit leaves room to place the video in; a
  /// covering video stays centered, so its crop is the same on every side.
  final Alignment letterboxAlignment;

  @override
  State<VideoItemWidget> createState() => _VideoItemWidgetState();
}

class _VideoItemWidgetState extends State<VideoItemWidget> {
  StreamSubscription<DivineVideoPlayerState>? _subscription;

  /// The latest controller state that carried video dimensions.
  DivineVideoPlayerState _layout = const DivineVideoPlayerState();

  @override
  void initState() {
    super.initState();
    _subscribe(widget.controller);
  }

  @override
  void didUpdateWidget(VideoItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      unawaited(_subscription?.cancel());
      _subscribe(widget.controller);
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _subscribe(DivineVideoPlayerController? controller) {
    if (controller == null) {
      _layout = const DivineVideoPlayerState();
      return;
    }
    _layout = controller.state;
    _subscription = controller.stateStream.listen((state) {
      if (state.aspectRatio <= 0 || !_changesLayout(state)) return;
      if (!mounted) return;
      setState(() => _layout = state);
    });
  }

  bool _changesLayout(DivineVideoPlayerState state) =>
      state.aspectRatio != _layout.aspectRatio ||
      state.videoWidth != _layout.videoWidth ||
      state.videoHeight != _layout.videoHeight;

  /// Resolves the [BoxFit] based on `widget.shouldPortraitExpand` and
  /// the ratio the video is laid out at.
  BoxFit _resolveBoxFit(double aspectRatio) {
    if (!widget.shouldPortraitExpand) return BoxFit.contain;
    // Allow float32 rounding in Media3's pixel ratio for square videos.
    if ((aspectRatio - 1.0).abs() < 1e-6) return BoxFit.contain;
    return BoxFit.cover;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.controller == null) return const SizedBox.shrink();

    if (_layout.aspectRatio <= 0) {
      return DivineVideoPlayer(controller: widget.controller);
    }

    final aspectRatio = displayAspectRatio(
      _layout,
      mayHaveLegacyStretch: widget.mayHaveLegacyStretch,
    );
    // The box below is laid out square for a legacy rendition; the web and
    // Linux backends must squeeze the picture into it rather than crop or
    // letterbox it.
    final player = DivineVideoPlayer(
      controller: widget.controller,
      stretchToBox: isLegacyStretchedFrame(
        _layout,
        mayHaveLegacyStretch: widget.mayHaveLegacyStretch,
      ),
    );

    final fit = _resolveBoxFit(aspectRatio);
    return ClipRect(
      child: FittedBox(
        fit: fit,
        alignment: fit == BoxFit.contain
            ? widget.letterboxAlignment
            : Alignment.center,
        child: SizedBox(
          width: aspectRatio * 100,
          height: 100,
          child: player,
        ),
      ),
    );
  }
}
