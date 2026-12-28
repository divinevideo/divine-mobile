// ABOUTME: Dock at the foot of the editor, with the common tools in the start
// ABOUTME: view and those of the timeline while that is open.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_dock.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_editing_tools_bar.dart';

/// Whether the editor shows only the video and [VideoEditorMainBottomBar].
extension VideoEditorQuickView on BuildContext {
  /// Watches the start view, which gives way to the timeline while that is open.
  ///
  /// Whatever needs the timeline, such as a selected text, brings it up for as
  /// long as it is active. Beside the preview of a wide window the timeline
  /// takes nothing away from the video, so it is there from the start.
  bool get isEditorQuickView {
    final isQuickEdit = select(
      (VideoEditorMainBloc b) =>
          b.state.isQuickEdit && !b.state.isVolumeEditMode,
    );
    final isEditingClips = select(
      (ClipEditorBloc b) => b.state.isEditing || b.state.isMultiSelectMode,
    );
    final isEditingOverlay = select(
      (TimelineOverlayBloc b) =>
          b.state.selectedItemId != null ||
          b.state.isLayerMultiSelectMode ||
          b.state.draggingItemId != null ||
          b.state.trimmingItemId != null,
    );
    final hasLoopSuggestion = select(
      (LoopSuggestionCubit cubit) =>
          cubit.state.status == LoopSuggestionStatus.searching,
    );
    return isQuickEdit &&
        !isEditingClips &&
        !isEditingOverlay &&
        !hasLoopSuggestion &&
        !adaptiveLayout.isWideLandscape;
  }

  /// Returns from the timeline to the start view with every edit kept.
  ///
  /// For while none of the timeline's own controls are up: a selection or an
  /// open clip keeps the timeline there.
  void closeEditorTimeline() => read<VideoEditorMainBloc>()
    ..add(const VideoEditorFinishCancelled())
    ..add(const VideoEditorTimelineClosed());
}

/// The dock at the foot of the screen, in the start view and over the timeline.
///
/// The start view offers what adds something to the video and the way into the
/// timeline, which has its own tools ([TimelineDockTools]) and the way back.
class VideoEditorMainBottomBar extends StatelessWidget {
  const VideoEditorMainBottomBar({
    required this.isTimeline,
    required this.playheadPosition,
    super.key,
  });

  /// Whether it offers the tools of the timeline.
  ///
  /// Given rather than read, so a dock that slides away keeps its buttons.
  final bool isTimeline;

  /// Where the timeline's playhead is, on the editor axis.
  final ValueListenable<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!isTimeline) {
      return VideoEditorDock(
        tools: const _StartViewTools(),
        side: VideoEditorDockButton(
          key: const ValueKey(DivineIconName.timeline),
          label: l10n.videoEditorTimelineLabel,
          icon: .timeline,
          onTap: () => context.read<VideoEditorMainBloc>().add(
            const VideoEditorTimelineOpened(),
          ),
        ),
      );
    }
    return VideoEditorDock(
      isOnTracks: true,
      tools: TimelineDockTools(playheadPosition: playheadPosition),
      side: VideoEditorDockButton(
        key: const ValueKey(DivineIconName.videoFullscreen),
        label: l10n.videoEditorVideoLabel,
        icon: .videoFullscreen,
        onTap: context.closeEditorTimeline,
      ),
    );
  }
}

class _StartViewTools extends StatelessWidget {
  const _StartViewTools();

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: VideoEditorDockButton(
            label: l10n.videoEditorLibraryLabel,
            icon: .images,
            onTap: scope.onOpenClipsEditor,
          ),
        ),
        Expanded(
          child: VideoEditorDockButton(
            label: l10n.videoEditorTextLabel,
            icon: .textAa,
            onTap: () => scope.editor?.openTextEditor(),
          ),
        ),
        Expanded(
          child: VideoEditorDockButton(
            label: l10n.videoEditorEffectsLabel,
            icon: .shootingStar,
            onTap: scope.onOpenEffects,
          ),
        ),
        Expanded(
          child: VideoEditorDockButton(
            label: l10n.videoEditorStickers,
            icon: .sticker,
            onTap: scope.onAddStickers,
          ),
        ),
      ],
    );
  }
}
