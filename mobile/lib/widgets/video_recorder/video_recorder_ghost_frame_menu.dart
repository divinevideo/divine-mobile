// ABOUTME: The sheet the recorder's ghost button opens, where the user picks
// ABOUTME: which frame to lay over the preview: none, last take or loop start

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/ghost_frame_mode.dart';
import 'package:openvine/widgets/video_recorder/remote_record_pause.dart';

/// Lets the user pick which frame the ghost lays over the preview, each
/// option with a line on what it is for, and sets the one picked.
Future<void> showVideoRecorderGhostFrameMenu(BuildContext context) async {
  final l10n = context.l10n;
  final bloc = context.read<VideoRecorderBloc>();

  final selected = await showWithRemoteRecordPaused(
    bloc,
    () => VineBottomSheetSelectionMenu.show(
      context: context,
      title: Text(
        l10n.videoRecorderRailGhostFrameLabel,
        style: VineTheme.titleMediumFont(color: context.vineColors.primaryText),
      ),
      selectedValue: bloc.state.ghostFrameMode.name,
      options: [
        VineBottomSheetSelectionOptionData(
          label: ghostFrameModeLabel(l10n, .off),
          value: GhostFrameMode.off.name,
          // The ghost button's own icon when the ghost is off.
          leadingIcon: .ghost,
          leadingIconSlashed: true,
          semanticIdentifier: SemanticIds.cameraGhostFrameOff,
        ),
        VineBottomSheetSelectionOptionData(
          label: ghostFrameModeLabel(l10n, .lastTake),
          description: l10n.videoRecorderGhostFrameLastTakeDescription,
          value: GhostFrameMode.lastTake.name,
          leadingIcon: .clipEnd,
          semanticIdentifier: SemanticIds.cameraGhostFrameLastTake,
        ),
        VineBottomSheetSelectionOptionData(
          label: ghostFrameModeLabel(l10n, .loopStart),
          description: l10n.videoRecorderGhostFrameLoopStartDescription,
          value: GhostFrameMode.loopStart.name,
          leadingIcon: .repeat,
          semanticIdentifier: SemanticIds.cameraGhostFrameLoopStart,
        ),
      ],
    ),
  );

  if (selected == null) return;
  bloc.addIfOpen(
    VideoRecorderGhostFrameModeSet(GhostFrameMode.values.byName(selected)),
  );
}

/// Maps a [GhostFrameMode] to its localized name, which the menu lists and a
/// screen reader announces as the ghost control's value.
String ghostFrameModeLabel(AppLocalizations l10n, GhostFrameMode mode) {
  return switch (mode) {
    .off => l10n.videoRecorderGhostFrameOff,
    .lastTake => l10n.videoRecorderGhostFrameLastTake,
    .loopStart => l10n.videoRecorderGhostFrameLoopStart,
  };
}
