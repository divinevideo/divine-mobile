// ABOUTME: Tools of the open timeline: add, split, marker and the last used one,
// ABOUTME: or the cut into parts for a 60s recording.

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/blocs/video_editor/loop_availability/loop_availability_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/repositories/editor_view_repository.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_dock.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_actions_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_tool_actions.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_loop_repair_listener.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_geometry.dart';

/// The timeline's tools beside the preview of a wide window, while nothing in
/// the timeline is selected.
///
/// It sits in the same slot as the clip and overlay bars and overlays the
/// timeline like them. Below the preview the dock of the start view stays and
/// shows these tools instead (`VideoEditorMainBottomBar`).
class TimelineEditingToolsBar extends StatelessWidget {
  const TimelineEditingToolsBar({required this.playheadPosition, super.key});

  /// Where the timeline's playhead is, on the editor axis.
  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: .only(bottom: VideoEditorDock.bottomInsetOf(context)),
      child: VideoEditorDock(
        isOnTracks: true,
        tools: TimelineDockTools(playheadPosition: playheadPosition),
        side: null,
      ),
    );
  }
}

/// What the dock offers over the timeline.
///
/// Add opens the sheet with every tool, and the one last picked there stays at
/// hand in the last place. A 60s recording is cut into its parts here instead,
/// which takes two places, and a clip of it is split from its own controls. A
/// stop-motion composition has neither a split nor markers: its stills are
/// what is edited.
class TimelineDockTools extends StatelessWidget {
  const TimelineDockTools({required this.playheadPosition, super.key});

  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final (isSeries, isStopMotion) = context.select(
      (ClipEditorBloc b) => (
        b.state.maxOutputDuration > VideoEditorConstants.maxDuration,
        isStopMotionComposition(b.state.clips),
      ),
    );
    return Row(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: VideoEditorDockButton(
            label: context.l10n.videoEditorAddTitle,
            icon: .plus,
            onTap: () => VideoEditorMainActionsSheet.show(context),
          ),
        ),
        if (isSeries)
          Expanded(
            // Its label has two words.
            flex: 2,
            child: _SeriesCutButton(playheadPosition: playheadPosition),
          )
        else if (!isStopMotion)
          Expanded(child: _SplitButton(playheadPosition: playheadPosition)),
        if (!isStopMotion)
          Expanded(child: _MarkerButton(playheadPosition: playheadPosition)),
        if (!isSeries)
          Expanded(child: _LastToolButton(isStopMotion: isStopMotion)),
      ],
    );
  }
}

/// Sets a marker at the playhead, or removes the one the playhead sits on.
class _MarkerButton extends StatelessWidget {
  const _MarkerButton({required this.playheadPosition});

  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totalDuration = context.select(
      (ClipEditorBloc b) => b.state.totalDuration,
    );
    final markers = context.select(
      (TimelineOverlayBloc b) => b.state.timelineMarkers,
    );
    return ValueListenableBuilder<Duration>(
      valueListenable: playheadPosition,
      builder: (context, position, _) {
        final isOnMarker =
            TimelineOverlayBloc.markerIndexAt(markers, position) != -1;
        return VideoEditorDockButton(
          label: l10n.videoEditorMarkerLabel,
          semanticLabel: isOnMarker
              ? l10n.videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel
              : l10n.videoEditorAddTimelineMarkerSemanticLabel,
          icon: isOnMarker ? .bookmarkFill : .bookmarkSimple,
          onTap: totalDuration <= Duration.zero
              ? null
              : () => context.read<TimelineOverlayBloc>().add(
                  isOnMarker
                      ? TimelineMarkerRemoved(position)
                      : TimelineMarkerAdded(
                          position: position,
                          totalDuration: totalDuration,
                        ),
                ),
        );
      },
    );
  }
}

/// Opens the tool last picked from the Add sheet.
class _LastToolButton extends StatelessWidget {
  const _LastToolButton({required this.isStopMotion});

  final bool isStopMotion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scope = VideoEditorScope.of(context);
    final lastTool = context.watch<LastEditorToolCubit>().state;
    final tool = lastTool.isOffered(scope, isStopMotion: isStopMotion)
        ? lastTool
        : EditorViewRepository.defaultTool;
    return VideoEditorDockButton(
      label: tool.label(l10n),
      semanticLabel: tool.semanticLabel(l10n),
      icon: tool.icon,
      isDimmed: tool == .alignLoop && _isLoopKnownUnavailable(context),
      onTap: () => tool.opener(
        context,
        scope: scope,
        onAlignLoop: () => alignEditorLoop(context),
      )(),
    );
  }
}

/// Whether a tap on Align loop could only say why it cannot help.
bool _isLoopKnownUnavailable(BuildContext context) {
  final clipReason = context.select(
    (ClipEditorBloc b) => b.state.loopUnavailableReason,
  );
  final footageReason = context.select(
    (LoopAvailabilityCubit c) => c.state.unavailableReason,
  );
  return clipReason != null || footageReason != null;
}

/// Splits the clip under the playhead there. Disabled where a half would be
/// too short, and over a still, which has nothing to split.
class _SplitButton extends StatelessWidget {
  const _SplitButton({required this.playheadPosition});

  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ClipEditorBloc, ClipEditorState>(
      buildWhen: (previous, current) =>
          previous.clips != current.clips ||
          previous.isSplitting != current.isSplitting,
      builder: (context, state) => ValueListenableBuilder<Duration>(
        valueListenable: playheadPosition,
        builder: (context, position, _) {
          final split = _splitAt(state, position);
          return VideoEditorDockButton(
            label: context.l10n.videoEditorSplitLabel,
            icon: .scissors,
            onTap: split == null
                ? null
                : () => context.read<ClipEditorBloc>()
                    ..add(ClipEditorSplitPositionChanged(split.position))
                    ..add(
                      ClipEditorSplitRequested(
                        clipId: split.clipId,
                        splitPosition: split.position,
                      ),
                    ),
          );
        },
      ),
    );
  }

  /// The clip at [playhead] and the place in it, from its trimmed start, or
  /// `null` where it cannot be split.
  static ({String clipId, Duration position})? _splitAt(
    ClipEditorState state,
    Duration playhead,
  ) {
    for (final clip in state.clips) {
      final source = timelinePositionToClipSourcePosition(
        state.clips,
        clipId: clip.id,
        position: playhead,
      );
      if (source == null) continue;
      final position = source - clip.trimStart;
      return state.canSplit(clip, position)
          ? (clipId: clip.id, position: position)
          : null;
    }
    return null;
  }
}

/// Cuts the series into a new part at the playhead, or removes the cut the
/// playhead sits on. Disabled where a part would end up shorter than
/// [VideoEditorConstants.seriesMinPartDuration] or, for a removal, longer
/// than one post.
class _SeriesCutButton extends StatelessWidget {
  const _SeriesCutButton({required this.playheadPosition});

  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final (clips, maxOutputDuration, storedCuts) = context.select(
      (ClipEditorBloc b) => (
        b.state.clips,
        b.state.maxOutputDuration,
        b.state.seriesCuts,
      ),
    );
    final timelineMap = TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: maxOutputDuration,
    );
    final total = timelineMap.loopPoint;
    final cuts = videoSeriesCuts(total, cuts: storedCuts);

    return ValueListenableBuilder<Duration>(
      valueListenable: playheadPosition,
      builder: (context, position, _) {
        final outputPosition = timelineMap.editorToOutput(position);
        final cutIndex = videoSeriesCutIndexAt(cuts, outputPosition);
        final next = cutIndex == null
            ? videoSeriesCutsWithAdded(cuts, outputPosition, total)
            : videoSeriesCutsWithRemoved(cuts, cutIndex, total);
        return VideoEditorDockButton(
          label: cutIndex == null
              ? context.l10n.videoEditorSeriesAddCut
              : context.l10n.videoEditorSeriesRemoveCut,
          icon: cutIndex == null ? .scissors : .trash,
          onTap: next == null
              ? null
              : () => context.read<ClipEditorBloc>().add(
                  ClipEditorSeriesCutsEdited(next),
                ),
        );
      },
    );
  }
}
