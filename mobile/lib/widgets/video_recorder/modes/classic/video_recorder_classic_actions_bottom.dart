import 'package:divine_camera/divine_camera.dart' show DivineCameraLens;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_ghost_frame_menu.dart';

class VideoRecorderClassicActionsBottom extends StatelessWidget {
  const VideoRecorderClassicActionsBottom({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.select(
      (VideoRecorderBloc b) => (
        isRecording: b.state.isRecording,
        hasRecordingInFlight: b.state.hasRecordingInFlight,
        canSwitchCamera: b.state.canSwitchCamera,
        isFlippingCamera: b.state.isFlippingCamera,
        isFrontCamera: b.state.isFrontCamera,
        showGridLines: b.state.showGridLines,
        ghostFrameMode: b.state.ghostFrameMode,
      ),
    );

    // Faded out is not gone: without this the hidden flip button still takes
    // taps mid-take, and a flip ends the take.
    return IgnorePointer(
      ignoring: state.isRecording,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: state.isRecording ? 0 : 1,
        child: Row(
          spacing: 24,
          mainAxisAlignment: .center,
          children: [
            DivineIconButton(
              icon: .arrowsCounterClockwise,
              // Turns the way its arrows point as soon as the flip starts.
              spin: state.isFlippingCamera,
              spinTurns: -0.5,
              semanticLabel: l10n.videoRecorderSwitchCameraLabel,
              semanticIdentifier: SemanticIds.cameraSwitchCameraButton,
              semanticValue: DivineCameraLens.allCamerasFaceUser
                  ? null
                  : state.isFrontCamera
                  ? l10n.videoRecorderCameraValueFront
                  : l10n.videoRecorderCameraValueBack,
              size: .small,
              type: .ghostSecondary,
              // The recorder refuses a flip while a take starts or finishes,
              // and a single usable camera has nothing to flip to, so show it
              // disabled instead of dropping the tap.
              onPressed: state.canSwitchCamera && !state.hasRecordingInFlight
                  ? () => context.read<VideoRecorderBloc>().add(
                      const VideoRecorderCameraSwitched(),
                    )
                  : null,
            ),
            DivineIconButton(
              icon: .gridNine,
              semanticLabel: l10n.videoRecorderToggleGridLabel,
              semanticIdentifier: SemanticIds.cameraGridButton,
              semanticToggled: state.showGridLines,
              slashed: !state.showGridLines,
              size: .small,
              type: .ghostSecondary,
              onPressed: () => context.read<VideoRecorderBloc>().add(
                const VideoRecorderGridLinesToggled(),
              ),
            ),
            DivineIconButton(
              icon: .ghost,
              semanticLabel: l10n.videoRecorderRailGhostFrameLabel,
              semanticIdentifier: SemanticIds.cameraGhostFrameButton,
              semanticValue: ghostFrameModeLabel(l10n, state.ghostFrameMode),
              semanticToggled: state.ghostFrameMode.isOn,
              slashed: !state.ghostFrameMode.isOn,
              size: .small,
              type: .ghostSecondary,
              onPressed: () => showVideoRecorderGhostFrameMenu(context),
            ),
            DivineIconButton(
              icon: .gear,
              semanticLabel: l10n.videoRecorderOpenCameraSettingsLabel,
              semanticIdentifier: SemanticIds.cameraSettingsButton,
              size: .small,
              type: .ghostSecondary,
              onPressed: () => context.read<VideoRecorderBloc>().add(
                const VideoRecorderCameraSettingsOpened(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
