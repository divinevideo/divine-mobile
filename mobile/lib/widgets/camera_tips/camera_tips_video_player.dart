// ABOUTME: Inline looping video player used inside the CameraTipsSheet to
// ABOUTME: preview @howtodivine 6-second tutorials without leaving the camera.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:unified_logger/unified_logger.dart';

/// Compact inline player for a single 6-second tutorial inside the tips sheet.
///
/// Plays [videoUrl] in a loop using [DivineVideoPlayerController], showing
/// [thumbnailUrl] as a placeholder until the first frame renders.
class CameraTipsVideoPlayer extends StatefulWidget {
  const CameraTipsVideoPlayer({
    required this.videoUrl,
    required this.isMuted,
    required this.onToggleMute,
    required this.onClose,
    this.thumbnailUrl,
    super.key,
  });

  final String videoUrl;
  final String? thumbnailUrl;
  final bool isMuted;
  final VoidCallback onToggleMute;
  final VoidCallback onClose;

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
    } else if (oldWidget.isMuted != widget.isMuted) {
      final controller = _controller;
      if (controller != null && _isReady) {
        runDetached(
          controller.setVolume(widget.isMuted ? 0.0 : 1.0),
          'update camera tips tutorial volume',
          logName: 'CameraTipsVideoPlayer',
          category: LogCategory.video,
        );
      }
    }
  }

  Future<void> _replaceVideo(String url) async {
    await _disposeCurrentController();
    if (!mounted || _disposed) return;
    setState(() {
      _isReady = false;
      _isPlaying = true;
      _hasError = false;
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
      await controller.setVolume(widget.isMuted ? 0.0 : 1.0);
      await controller.play();
      if (!mounted || _disposed || _controller != controller) {
        await controller.dispose();
        return;
      }
      setState(() {
        _isReady = true;
        _isPlaying = true;
      });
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

  void _togglePlayPause() {
    final controller = _controller;
    if (controller == null || !_isReady || _hasError) return;
    if (_isPlaying) {
      runDetached(
        controller.pause(),
        'pause camera tips tutorial',
        logName: 'CameraTipsVideoPlayer',
        category: LogCategory.video,
      );
      setState(() => _isPlaying = false);
    } else {
      runDetached(
        controller.play(),
        'resume camera tips tutorial',
        logName: 'CameraTipsVideoPlayer',
        category: LogCategory.video,
      );
      setState(() => _isPlaying = true);
    }
  }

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
    final thumbUrl = widget.thumbnailUrl;

    final Widget placeholder = ColoredBox(
      color: colors.surfaceContainerHigh,
      child: thumbUrl != null && thumbUrl.isNotEmpty
          ? VineCachedImage(imageUrl: thumbUrl)
          : Center(
              child: DivineIcon(
                icon: DivineIconName.videoCamera,
                color: colors.secondaryText,
                size: 32,
              ),
            ),
    );

    return ClipRRect(
      borderRadius: .circular(16),
      child: AspectRatio(
        aspectRatio: 9 / 12,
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
                      style: VineTheme.bodySmallFont(
                        color: colors.secondaryText,
                      ),
                    ),
                  ),
                ),
              )
            else if (_isReady && _controller != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _togglePlayPause,
                child: DivineVideoPlayer(
                  controller: _controller,
                  placeholder: placeholder,
                  crossFadePlaceholder: true,
                ),
              )
            else
              Stack(
                fit: .expand,
                children: [
                  placeholder,
                  const ColoredBox(
                    color: VineTheme.scrim35,
                    child: Center(child: DivineCircularProgressIndicator()),
                  ),
                ],
              ),

            if (_isReady && !_hasError && !_isPlaying)
              IgnorePointer(
                child: ColoredBox(
                  color: VineTheme.scrim35,
                  child: Center(
                    child: Container(
                      padding: const .all(12),
                      decoration: const BoxDecoration(
                        color: VineTheme.scrim50,
                        shape: BoxShape.circle,
                      ),
                      child: const DivineIcon(
                        icon: DivineIconName.playFill,
                        color: VineTheme.whiteText,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),

            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                mainAxisAlignment: .spaceBetween,
                children: [
                  if (_isReady && !_hasError)
                    DivineIconButton(
                      icon: _isPlaying ? .pauseFill : .playFill,
                      semanticLabel: _isPlaying
                          ? l10n.cameraTipsPauseVideoLabel
                          : l10n.cameraTipsPlayVideoLabel,
                      size: .small,
                      type: .ghostOverMedia,
                      onPressed: _togglePlayPause,
                    )
                  else
                    const SizedBox.shrink(),
                  Row(
                    mainAxisSize: .min,
                    spacing: 8,
                    children: [
                      DivineIconButton(
                        icon: widget.isMuted
                            ? .speakerSimpleX
                            : .speakerSimpleHigh,
                        semanticLabel: widget.isMuted
                            ? l10n.cameraTipsUnmuteVideoLabel
                            : l10n.cameraTipsMuteVideoLabel,
                        size: .small,
                        type: .ghostOverMedia,
                        onPressed: widget.onToggleMute,
                      ),
                      DivineIconButton(
                        icon: .x,
                        semanticLabel: l10n.cameraTipsClosePlayerLabel,
                        size: .small,
                        type: .ghostOverMedia,
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
