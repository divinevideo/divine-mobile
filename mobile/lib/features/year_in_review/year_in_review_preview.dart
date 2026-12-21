// ABOUTME: Full-duration playback of a local, private recap export.

import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

class YearInReviewPreview extends StatefulWidget {
  const YearInReviewPreview({
    required this.file,
    required this.playbackEnabled,
    super.key,
  });

  final File file;
  final bool playbackEnabled;

  @override
  State<YearInReviewPreview> createState() => _YearInReviewPreviewState();
}

class _YearInReviewPreviewState extends State<YearInReviewPreview> {
  DivineVideoPlayerController? _controller;
  late final AppLifecycleListener _lifecycle;
  late Future<void> _load;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause);
    _load = _prepare();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) _pause();
  }

  @override
  void didUpdateWidget(covariant YearInReviewPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.playbackEnabled) _pause();
  }

  Future<void> _prepare() async {
    try {
      final previous = _controller;
      _controller = null;
      await previous?.dispose();
      if (!mounted) return;
      final controller = _controller = DivineVideoPlayerController(
        useTexture: true,
        debugLabel: 'year_in_review_preview',
      );
      await controller.initialize();
      if (!mounted) return;
      await controller.setSource(VideoClip.file(widget.file.path));
    } catch (error, stackTrace) {
      // Player errors can carry the private file path, so only the type is
      // recorded. The Retry button below shows the failure.
      Log.warning(
        'Recap preview could not load',
        name: 'YearInReviewPreview',
        category: LogCategory.video,
        error: error.runtimeType,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  void _pause() {
    final controller = _controller;
    if (controller != null && controller.state.isPlaying) {
      _runRecapAction(controller.pause(), 'pause year in review');
    }
  }

  Future<void> _toggle(DivineVideoPlayerState state) async {
    final controller = _controller;
    if (controller == null) return;
    if (state.isPlaying) {
      await controller.pause();
      return;
    }
    if (state.status.isCompleted) await controller.seekTo(Duration.zero);
    if (mounted) await controller.play();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    final controller = _controller;
    if (controller != null) {
      _runRecapAction(controller.dispose(), 'dispose recap player');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _load,
    builder: (context, load) {
      if (load.hasError) {
        return DivineButton(
          label: context.l10n.commonRetry,
          onPressed: () => setState(() => _load = _prepare()),
        );
      }
      if (load.connectionState != ConnectionState.done) {
        return const Center(child: DivineCircularProgressIndicator());
      }
      final controller = _controller!;
      return StreamBuilder<DivineVideoPlayerState>(
        stream: controller.stateStream,
        initialData: controller.state,
        builder: (context, snapshot) {
          final state = snapshot.data ?? controller.state;
          return Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 275),
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: DivineVideoPlayer(controller: controller),
                ),
              ),
              const SizedBox(height: 8),
              DivineButton(
                label: state.isPlaying
                    ? context.l10n.videoEditorPauseSemanticLabel
                    : context.l10n.videoPlayerPlayVideo,
                onPressed: widget.playbackEnabled
                    ? () =>
                          _runRecapAction(_toggle(state), 'play recap preview')
                    : null,
              ),
            ],
          );
        },
      );
    },
  );
}

void _runRecapAction(Future<void> operation, String description) {
  runDetached(
    operation,
    description,
    logName: 'YearInReviewPreview',
    category: LogCategory.video,
  );
}
