// ABOUTME: Editor canvas preview of CC-overlay captions during playback.
// ABOUTME: Shows the active cue as the same pill viewers see in the feed.

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/widgets/fitted_caption_pill.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_inset.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';

/// Previews CC-overlay caption cues on the editor canvas.
///
/// Renders the active cue as the pill viewers see in the feed. Suppressed
/// when the track is burned in — then the real caption layers render on the
/// canvas and the pill would double up — and while a layer is being moved, so
/// it doesn't sit over the layer the user is transforming (matching the rest
/// of the editor UI). The active cue tracks the fine-grained play time that
/// drives the burned layers, so it stays in step with playback.
///
/// While the captions editor is open it shows the captions being edited, from
/// [VideoEditorScope.liveCaptionTrackNotifier], instead of the committed ones.
class VideoEditorCaptionPreviewOverlay extends StatelessWidget {
  /// Creates the preview overlay.
  const VideoEditorCaptionPreviewOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final hiddenForInteraction = context.select(
      (VideoEditorMainBloc b) => b.state.isLayerInteractionActive,
    );
    if (hiddenForInteraction) return const SizedBox.shrink();

    final liveTrack = VideoEditorScope.of(context).liveCaptionTrackNotifier;
    if (liveTrack == null) return const _CommittedCuePill();
    return ValueListenableBuilder<CaptionTrack?>(
      valueListenable: liveTrack,
      builder: (context, track, _) => switch (track) {
        null => const _CommittedCuePill(),
        CaptionTrack(burnIn: true) => const SizedBox.shrink(),
        CaptionTrack(:final cues) => _PositionedCuePill(
          cues: [
            for (final cue in cues)
              (start: cue.start, end: cue.end, text: cue.text),
          ],
        ),
      },
    );
  }
}

/// When a cue shows and what it says.
typedef _PillCue = ({Duration start, Duration end, String text});

/// The pill for the captions in the editor's history.
class _CommittedCuePill extends StatelessWidget {
  const _CommittedCuePill();

  @override
  Widget build(BuildContext context) {
    // Read from the overlay bloc (not the editor's state manager directly) so
    // the pill hides reactively the instant burn-in is toggled, rather than
    // waiting for the next scroll-driven rebuild.
    final burnIn = context.select(
      (TimelineOverlayBloc b) => b.state.captionsBurnIn,
    );
    if (burnIn) return const SizedBox.shrink();

    final items = context.select((TimelineOverlayBloc b) => b.state.items);
    return _PositionedCuePill(
      cues: [
        // Without a layer: a caption item with one is burned in.
        for (final item in items)
          if (item.type == TimelineOverlayType.captions && item.layer == null)
            (start: item.startTime, end: item.endTime, text: item.label),
      ],
    );
  }
}

/// The pill inside the video, where the canvas centers it.
class _PositionedCuePill extends StatelessWidget {
  const _PositionedCuePill({required this.cues});

  final List<_PillCue> cues;

  /// The width of a phone's feed, where the pill has its natural size.
  static const double _feedWidth = 390;

  /// The smallest the pill gets beside that, so it stays readable on the
  /// narrow video above the editor's panels.
  static const _minScale = 0.7;

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    return Positioned.fill(
      child: IgnorePointer(
        child: SafeArea(
          top: false,
          bottom: false,
          minimum: .only(top: VideoEditorCanvasInset.of(context)),
          child: Center(
            child: AspectRatio(
              aspectRatio:
                  scope.targetClipAspectRatio ?? scope.originalClipAspectRatio,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final video = constraints.biggest;
                  if (video.isEmpty) return const SizedBox.shrink();
                  final scale = (video.width / _feedWidth).clamp(
                    _minScale,
                    1.0,
                  );
                  return FittedBox(
                    child: SizedBox.fromSize(
                      size: video / scale,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                        child: _ActiveCuePill(
                          cues: cues,
                          playTime: scope.playTimeNotifier,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pill for the cue active at the play time.
///
/// The play time ticks every frame during playback while a cue stays on screen
/// for seconds, so this listens to it directly and rebuilds only when the
/// active cue text actually changes — not once per frame.
class _ActiveCuePill extends StatefulWidget {
  const _ActiveCuePill({required this.cues, required this.playTime});

  final List<_PillCue> cues;
  final ValueListenable<Duration> playTime;

  @override
  State<_ActiveCuePill> createState() => _ActiveCuePillState();
}

class _ActiveCuePillState extends State<_ActiveCuePill> {
  String? _text;

  @override
  void initState() {
    super.initState();
    widget.playTime.addListener(_onPlayTime);
    _text = _resolveText();
  }

  @override
  void didUpdateWidget(_ActiveCuePill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.playTime, widget.playTime)) {
      oldWidget.playTime.removeListener(_onPlayTime);
      widget.playTime.addListener(_onPlayTime);
    }
    _text = _resolveText();
  }

  @override
  void dispose() {
    widget.playTime.removeListener(_onPlayTime);
    super.dispose();
  }

  void _onPlayTime() {
    final text = _resolveText();
    if (text == _text) return;
    setState(() => _text = text);
  }

  String? _resolveText() {
    // Prefer the fine play time (smooth, no seek round-trip lag); fall back to
    // the bloc position before the fine notifier has been driven (it stays at
    // zero until the first playback/seek).
    final finePosition = widget.playTime.value;
    final position = finePosition == Duration.zero
        ? context.read<VideoEditorMainBloc>().state.currentPosition
        : finePosition;
    return _activeCueText(widget.cues, position);
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    return BlocListener<VideoEditorMainBloc, VideoEditorMainState>(
      listenWhen: (previous, current) =>
          previous.currentPosition != current.currentPosition,
      listener: (context, state) => _onPlayTime(),
      child: text == null || text.isEmpty
          ? const SizedBox.shrink()
          : FittedCaptionPill(text: text),
    );
  }

  /// The text of the cue active at [position], or `null` when none is.
  String? _activeCueText(List<_PillCue> cues, Duration position) {
    for (final cue in cues) {
      if (position >= cue.start && position <= cue.end) return cue.text;
    }
    return null;
  }
}
