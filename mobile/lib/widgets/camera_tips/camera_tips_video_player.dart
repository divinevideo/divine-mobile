// ABOUTME: Inline looping player for @howtodivine tutorials in the tips sheet,
// ABOUTME: filling its box and opening the tutorial full screen on tap.

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_fullscreen_player.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:unified_logger/unified_logger.dart';

/// Inline player for one 6-second tutorial inside the tips sheet.
///
/// Plays [videoUrl] in a loop with sound and fills its box, cropping the
/// video to cover it: the tutorial card grows the box from the thumbnail's
/// shape into the video's. [thumbnailUrl] shows until the first frame,
/// under a shimmer once the card has opened.
///
/// A tap pauses and resumes it. The full-screen button opens the tutorial
/// full screen on the same native player, so it plays on without starting
/// over. The web has no full screen: there a controller has a single video
/// element, which only one view can show.
class CameraTipsVideoPlayer extends StatefulWidget {
  const CameraTipsVideoPlayer({
    required this.videoUrl,
    this.thumbnailUrl,
    this.showOverlays = true,
    this.fallbackAspectRatio = 9 / 16,
    this.onAspectRatioChanged,
    super.key,
  });

  final String videoUrl;
  final String? thumbnailUrl;

  /// Whether the loading shimmer and the full-screen button show, and a
  /// tap pauses. Off while the card is still opening.
  final bool showOverlays;

  /// The video's width over height until the player decodes it, such as
  /// the event's dimensions, so full screen opens in the right shape while
  /// the video still loads.
  final double fallbackAspectRatio;

  /// Called with the video's width over height once the player decodes it.
  final ValueChanged<double>? onAspectRatioChanged;

  @override
  State<CameraTipsVideoPlayer> createState() => _CameraTipsVideoPlayerState();
}

class _CameraTipsVideoPlayerState extends State<CameraTipsVideoPlayer> {
  DivineVideoPlayerController? _controller;
  StreamSubscription<DivineVideoPlayerState>? _stateSubscription;
  Future<void>? _initializing;
  bool _isReady = false;
  bool _isPlaying = true;
  bool _hasError = false;
  bool _disposed = false;

  /// Whether the video shows full screen, which leaves this box empty.
  bool _isFullscreen = false;

  /// The ratio the player decoded, or `null` until it reports one.
  double? _decodedAspectRatio;

  @override
  void initState() {
    super.initState();
    runDetached(
      _startPlayback(widget.videoUrl),
      'initialize camera tips tutorial player',
      logName: 'CameraTipsVideoPlayer',
      category: LogCategory.video,
    );
  }

  @override
  void didUpdateWidget(CameraTipsVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      runDetached(
        _replaceVideo(widget.videoUrl),
        'switch camera tips tutorial video',
        logName: 'CameraTipsVideoPlayer',
        category: LogCategory.video,
      );
    }
  }

  Future<void> _replaceVideo(String url) async {
    await _disposeCurrentController();
    if (!mounted || _disposed) return;
    setState(() {
      _isReady = false;
      _isPlaying = true;
      _hasError = false;
      _decodedAspectRatio = null;
    });
    await _startPlayback(url);
  }

  Future<void> _startPlayback(String url) async {
    final controller = DivineVideoPlayerController(
      useTexture: true,
      debugLabel: 'camera_tips_player',
    );
    _controller = controller;

    try {
      _initializing = controller.initialize();
      await _initializing;
      if (!mounted || _disposed || _controller != controller) {
        await controller.dispose();
        return;
      }

      _stateSubscription = controller.stateStream.listen((state) {
        if (!mounted || _disposed || _controller != controller) return;
        _updateDecodedAspectRatio(state);
        if (state.hasError && !_hasError) {
          setState(() => _hasError = true);
        } else if (state.isPlaying != _isPlaying) {
          setState(() => _isPlaying = state.isPlaying);
        }
      });

      await controller.setSource(
        VideoClip.network(url, trimToCommonTrackEnd: true),
      );
      if (!mounted || _disposed || _controller != controller) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(looping: true);
      await controller.setVolume(1);
      final isForeground = playbackEligibleForLifecycleState(
        WidgetsBinding.instance.lifecycleState,
      );
      await controller.playAutomatically(isForeground: isForeground);
      if (!mounted || _disposed || _controller != controller) {
        await controller.dispose();
        return;
      }
      setState(() {
        _isReady = true;
        _isPlaying = !controller.requiresExplicitPlayback || isForeground;
      });
      _updateDecodedAspectRatio(controller.state);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Camera tips tutorial video failed to play',
        name: 'CameraTipsVideoPlayer',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      if (_controller == controller) {
        _controller = null;
      }
      await _stateSubscription?.cancel();
      _stateSubscription = null;
      runDetached(
        controller.dispose(),
        'dispose failed camera tips tutorial player',
        logName: 'CameraTipsVideoPlayer',
        category: LogCategory.video,
      );
      if (mounted && !_disposed) {
        setState(() {
          _hasError = true;
          _isReady = false;
        });
      }
    }
  }

  /// The player reports the size after rotation and pixel aspect.
  void _updateDecodedAspectRatio(DivineVideoPlayerState state) {
    final aspectRatio = state.aspectRatio;
    if (aspectRatio > 0 && aspectRatio != _decodedAspectRatio) {
      setState(() => _decodedAspectRatio = aspectRatio);
      widget.onAspectRatioChanged?.call(aspectRatio);
    }
  }

  Future<void> _disposeCurrentController() async {
    final subscription = _stateSubscription;
    _stateSubscription = null;
    if (subscription != null) {
      await subscription.cancel();
    }
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    try {
      await _initializing;
    } on Object {
      // Initialization failure still requires disposing the controller.
    }
    await controller.dispose();
  }

  void _togglePlayback() {
    final controller = _controller;
    if (controller == null) return;
    if (!_isPlaying &&
        !playbackEligibleForLifecycleState(
          WidgetsBinding.instance.lifecycleState,
        )) {
      return;
    }
    runDetached(
      _isPlaying ? controller.pause() : controller.play(),
      _isPlaying ? 'pause camera tips tutorial' : 'resume camera tips tutorial',
      logName: 'CameraTipsVideoPlayer',
      category: LogCategory.video,
    );
    setState(() => _isPlaying = !_isPlaying);
  }

  Future<void> _openFullscreen() async {
    final controller = _controller;
    final box = context.findRenderObject();
    if (controller == null ||
        _isFullscreen ||
        box is! RenderBox ||
        !box.hasSize) {
      return;
    }
    setState(() => _isFullscreen = true);
    await CameraTipsFullscreenPlayer.open(
      context,
      controller: controller,
      originRect: box.localToGlobal(Offset.zero) & box.size,
      aspectRatio: _decodedAspectRatio ?? widget.fallbackAspectRatio,
      onLanded: _showInline,
    );
    // Also when the page left without flying back.
    _showInline();
  }

  void _showInline() {
    if (mounted && !_disposed && _isFullscreen) {
      setState(() => _isFullscreen = false);
    }
  }

  void _onOpenFullscreen() => runDetached(
    _openFullscreen(),
    'open camera tips tutorial full screen',
    logName: 'CameraTipsVideoPlayer',
    category: LogCategory.video,
  );

  @override
  void dispose() {
    _disposed = true;
    runDetached(
      _disposeCurrentController(),
      'dispose camera tips tutorial player',
      logName: 'CameraTipsVideoPlayer',
      category: LogCategory.video,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final controller = _controller;
    final isInteractive =
        widget.showOverlays && _isReady && !_hasError && controller != null;

    // Until the first frame shows, also when the player is ready before it.
    final loading = Stack(
      fit: .expand,
      children: [
        CameraTipsThumbnail(url: widget.thumbnailUrl),
        _LoadingShimmer(isVisible: widget.showOverlays),
      ],
    );

    // While full screen, the page speaks for the video.
    return ExcludeSemantics(
      excluding: _isFullscreen,
      child: Stack(
        fit: .expand,
        children: [
          if (_hasError)
            ColoredBox(
              color: colors.surfaceContainerHigh,
              child: Center(
                child: Padding(
                  padding: const .all(16),
                  child: Text(
                    l10n.cameraTipsVideoUnavailable,
                    textAlign: .center,
                    style: VineTheme.bodySmallFont(color: colors.secondaryText),
                  ),
                ),
              ),
            )
          else if (_isReady && controller != null)
            _CoverBox(
              aspectRatio: _decodedAspectRatio ?? widget.fallbackAspectRatio,
              child: DivineVideoPlayer(
                controller: controller,
                placeholder: loading,
                crossFadePlaceholder: true,
              ),
            )
          else
            loading,
          if (isInteractive) ...[
            Semantics(
              button: true,
              label: _isPlaying
                  ? l10n.cameraTipsPauseVideoLabel
                  : l10n.cameraTipsPlayVideoLabel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _togglePlayback,
              ),
            ),
            if (!_isPlaying) const CameraTipsPausedIndicator(iconSize: 28),
            // On the web each controller has one <video> element, which a
            // second view of it would take away from the card.
            if (!kIsWeb)
              Positioned(
                right: 4,
                bottom: 4,
                child: DivineIconButton(
                  icon: .cornersOut,
                  semanticLabel: l10n.cameraTipsFullscreenLabel,
                  size: .small,
                  type: .ghostOverMedia,
                  onPressed: _onOpenFullscreen,
                ),
              ),
          ],
          // The video flies from here. Its player stays mounted underneath, so
          // it shows again on landing without fading in from the thumbnail.
          if (_isFullscreen) ColoredBox(color: colors.surfaceContainerHigh),
        ],
      ),
    );
  }
}

/// A tutorial's thumbnail filling its box, or a camera icon without one.
class CameraTipsThumbnail extends StatelessWidget {
  const CameraTipsThumbnail({required this.url, super.key});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final url = this.url;
    return ColoredBox(
      color: colors.surfaceContainerHigh,
      child: url != null && url.isNotEmpty
          ? VineCachedImage(imageUrl: url)
          : Center(
              child: DivineIcon(
                icon: DivineIconName.videoCamera,
                color: colors.secondaryText,
                size: 32,
              ),
            ),
    );
  }
}

/// Lays [child] out in [aspectRatio], just large enough to cover the box,
/// and crops what overhangs, as the card animates the box's shape.
class _CoverBox extends StatelessWidget {
  const _CoverBox({required this.aspectRatio, required this.child});

  final double aspectRatio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = constraints.biggest;
        final height = math.max(box.width / aspectRatio, box.height);
        final width = height * aspectRatio;
        return ClipRect(
          child: OverflowBox(
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: child,
          ),
        );
      },
    );
  }
}

/// A skeleton shimmer over the thumbnail while the tutorial loads, fading
/// in once [isVisible].
class _LoadingShimmer extends StatelessWidget {
  const _LoadingShimmer({required this.isVisible});

  final bool isVisible;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        // Light enough to keep the thumbnail in view.
        opacity: isVisible ? 0.7 : 0,
        duration: const Duration(milliseconds: 250).autoReduceMotion(context),
        child: Skeletonizer(
          effect: vineSkeletonEffectOf(context),
          ignoreContainers: true,
          child: Skeleton.leaf(
            child: DecoratedBox(
              decoration: BoxDecoration(color: context.vineColors.skeleton),
            ),
          ),
        ),
      ),
    );
  }
}
