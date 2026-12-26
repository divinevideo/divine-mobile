// ABOUTME: Keeps the paint editor and the playhead in step with frame-by-frame
// ABOUTME: drawing: when the strokes drawn next show, the onion skin, the frame.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// What [VideoEditorDrawFrameSync] sets on the paint editor.
typedef _FrameSetup = ({
  int openCount,
  DrawFrameWindow? frame,
  int onionSkinFrames,
  Duration onionSkinReach,
});

/// Sets the paint editor up for the frame-by-frame drawing the draw bloc
/// describes, and moves the playhead to the frame drawn on.
///
/// While frame-by-frame drawing is on, the strokes drawn next show for the
/// frame length from that frame, and the drawings on screen in as many video
/// frames before it as the settings ask show faintly. Builds nothing.
class VideoEditorDrawFrameSync extends StatefulWidget {
  const VideoEditorDrawFrameSync({super.key});

  @override
  State<VideoEditorDrawFrameSync> createState() =>
      _VideoEditorDrawFrameSyncState();
}

class _VideoEditorDrawFrameSyncState extends State<VideoEditorDrawFrameSync> {
  /// What was set last, and on which paint editor.
  _FrameSetup? _applied;
  PaintEditorState? _appliedTo;

  void _apply(_FrameSetup setup) {
    if (!mounted) return;
    final paintEditor = VideoEditorScope.of(context).paintEditor;
    if (paintEditor == null) return;
    if (setup == _applied && identical(paintEditor, _appliedTo)) return;
    _applied = setup;
    _appliedTo = paintEditor;

    final frame = setup.frame;
    paintEditor.setDrawingTimeRange(
      startTime: frame?.start,
      endTime: frame?.end,
    );
    final onionSkin = frame != null && setup.onionSkinFrames > 0;
    paintEditor.setOnionSkin(
      OnionSkinConfigs(
        enabled: onionSkin,
        previousFrames: onionSkin ? setup.onionSkinFrames : 1,
        maxDistance: onionSkin ? setup.onionSkinReach : null,
        // From the start of the frame, not the playhead: the player can put
        // the playhead anywhere within the frame.
        distanceOrigin: onionSkin ? frame.start : null,
      ),
    );
  }

  /// Shows [state]'s frame: the playhead goes where the player shows the
  /// picture of that frame, and playback stops so the picture stays there.
  void _moveToFrame(BuildContext context, VideoEditorDrawState state) {
    final timeline = DrawFrameTimeline.fromClips(
      context.read<ClipEditorBloc>().state.clips,
      maxOutputDuration: context.read<ClipEditorBloc>().state.maxOutputDuration,
    );
    final playhead = timeline.playheadOf(state.frameIndex);
    final mainBloc = context.read<VideoEditorMainBloc>();
    // The draw editor can open while the video plays; a stroke would then
    // land on the counted frame while a later picture shows.
    if (mainBloc.state.isPlaying) {
      mainBloc.add(const VideoEditorExternalPauseRequested(isPaused: true));
    }
    mainBloc
      ..add(VideoEditorPositionChanged(playhead))
      ..add(VideoEditorSeekRequested(playhead));
  }

  @override
  Widget build(BuildContext context) {
    final timeline = context.select(
      (ClipEditorBloc b) => DrawFrameTimeline.fromClips(
        b.state.clips,
        maxOutputDuration: b.state.maxOutputDuration,
      ),
    );
    final setup = context.select<VideoEditorDrawBloc, _FrameSetup>((b) {
      final state = b.state;
      final onionSkinFrames = state.frameMode ? state.onionSkinFrames : 0;
      return (
        openCount: state.openCount,
        frame: state.frameMode
            ? timeline.windowOf(state.frameIndex, state.frameLength)
            : null,
        onionSkinFrames: onionSkinFrames,
        onionSkinReach: timeline.onionSkinReachOf(
          state.frameIndex,
          onionSkinFrames,
        ),
      );
    });
    // The paint editor builds alongside these controls, so it is set up
    // once both are on screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _apply(setup));
    return BlocListener<VideoEditorDrawBloc, VideoEditorDrawState>(
      listenWhen: (previous, current) =>
          current.frameMode &&
          (!previous.frameMode ||
              previous.frameIndex != current.frameIndex ||
              previous.openCount != current.openCount),
      listener: _moveToFrame,
      child: const SizedBox.shrink(),
    );
  }
}
