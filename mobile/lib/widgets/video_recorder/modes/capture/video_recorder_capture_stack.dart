import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_recorder/clip_delete_snackbar.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_capture_actions.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_capture_top_bar.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_filter_strip.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_shutter_flash.dart';
import 'package:openvine/widgets/video_recorder/modes/capture/video_recorder_sound_chip.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_camera_preview.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_audio_progress_bar.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_camera_settings.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_countdown_overlay.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_filter_name.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_navigation.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_record_button.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_shutter_hint.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_zoom_indicator.dart';

/// Bottom inset that lifts the zoom ruler clear of the record button:
/// the 96px button plus its 24px bottom padding plus a 12px gap.
const double _zoomIndicatorBottomInset = 24.0 + 96.0 + 12.0;

/// How far the zoom ruler and the shutter hint rise while the filters are
/// on: the delete button's 48px moves up there, out of the filter row, and
/// a 12px gap.
const double _deleteButtonAboveFiltersLift = 48.0 + 12.0;

/// Bottom inset of the record button, and of the filter row beside it.
const double _recordButtonBottomInset = 24.0;

/// Inset of the record button's inner square, where the picked filter
/// shows for a moment.
const double _recordButtonInnerInset =
    (96.0 - VideoRecorderFilterButtonPreview.size) / 2;

/// Room the capture rail leaves above and below itself: the top bar's 12px
/// padding and 48px buttons plus an 8px gap. Without it the unfolded rail
/// runs under the top bar's next button on short screens (iPhone SE, mini
/// phones) and that button takes the taps meant for the flash. Equal at the
/// bottom so the rail stays centered where it fits; beside the record button
/// the right side only holds an invisible spacer.
const double _railVerticalInset = 12.0 + 48.0 + 8.0;

/// Capture-mode stack with viewfinder, controls, and top bar.
///
/// Capture itself fills the top bar's center slot with the sound chip, and
/// while a take runs against a sound, overlays the sound's waveform as its
/// progress bar instead of the generic one. The editor-hosted recorder adds
/// clips to a composition whose audio the editor owns, so it offers neither.
class VideoRecorderCaptureStack extends ConsumerWidget {
  const VideoRecorderCaptureStack({
    required this.fromEditor,
    this.topBarCenter,
    super.key,
  });

  /// Whether the recorder was opened from the video editor.
  final bool fromEditor;

  /// Optional widget rendered in the top bar between the close and next
  /// buttons, in place of the sound chip. Stop-motion uses this slot for its
  /// shot budget.
  final Widget? topBarCenter;

  void _deleteLastClip(BuildContext context, WidgetRef ref) {
    unawaited(ref.read(clipManagerProvider.notifier).scheduleDeleteLastClip());
    showClipDeleteSnackbar(context, ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasClips = ref.watch(clipManagerProvider.select((p) => p.hasClips));
    final hasSound = ref.watch(
      videoEditorProvider.select((s) => s.selectedSound != null),
    );
    final (
      isShutterActive,
      recorderMode,
      stopMotionFrameCount,
      stopMotionShutterTick,
      isSlowMotionOn,
      offersFilters,
    ) = context.select(
      (VideoRecorderBloc b) => (
        b.state.isShutterActive,
        b.state.recorderMode,
        b.state.stopMotionFrameCount,
        b.state.stopMotionShutterTick,
        b.state.slowMotionFrameRate != null,
        b.state.offersFilters,
      ),
    );
    // Stop-motion has no clips during capture; undo removes the last still.
    final canUndo = recorderMode.capturesStills
        ? stopMotionFrameCount > 0
        : hasClips;
    // Fades out (opacity 0) while recording, while stop-motion captures on an
    // interval, or in the editor-hosted recorder.
    // Opacity alone does not stop hit testing, so the button is also gated
    // with IgnorePointer below — otherwise an invisible tap would silently
    // delete the last still/clip.
    final undoButtonVisible = canUndo && !isShutterActive && !fromEditor;
    // A slowed take cannot stay in sync with a sound.
    final offersSound =
        recorderMode.supportsSound && !fromEditor && !isSlowMotionOn;
    // What floats over the record button rises over the delete button too
    // while the filters move it up.
    final overRecordButtonInset =
        _zoomIndicatorBottomInset +
        (offersFilters ? _deleteButtonAboveFiltersLift : 0);
    final deleteButton = AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: undoButtonVisible ? 1 : 0,
      child: IgnorePointer(
        ignoring: !undoButtonVisible,
        child: DivineIconButton(
          icon: .trash,
          semanticLabel: context.l10n.videoRecorderDeleteLastClipLabel,
          semanticIdentifier: SemanticIds.cameraDeleteClipButton,
          type: .ghostOverMedia,
          size: .small,
          onPressed: recorderMode.capturesStills
              ? () => context.read<VideoRecorderBloc>().add(
                  const VideoRecorderStopMotionFrameUndone(),
                )
              : () => _deleteLastClip(context, ref),
        ),
      ),
    );

    // Keeps the record button in the middle when the delete button is
    // elsewhere.
    const deleteButtonPlaceholder = Opacity(
      opacity: 0,
      child: IgnorePointer(
        child: DivineIconButton(
          icon: .trash,
          type: .ghostOverMedia,
          size: .small,
          onPressed: null,
        ),
      ),
    );

    return SafeArea(
      bottom: false,
      child: Stack(
        fit: .expand,
        children: [
          // Camera preview (includes ghost frame). While the filters are on,
          // a swipe across it switches the filter.
          const ClipRRect(
            clipBehavior: .hardEdge,
            borderRadius: .vertical(bottom: .circular(32)),
            child: VideoRecorderCameraPreview(
              enableFilterSwipe: true,
              shutterInset: _recordButtonBottomInset + RecordButton.size / 2,
            ),
          ),

          // Shutter blink over the preview so each stop-motion capture is
          // visibly confirmed (the haptic alone is easy to miss).
          if (recorderMode == .stopMotion)
            Positioned.fill(
              child: ClipRRect(
                clipBehavior: .hardEdge,
                borderRadius: const .vertical(bottom: .circular(32)),
                child: VideoRecorderShutterFlash(
                  shutterTick: stopMotionShutterTick,
                ),
              ),
            ),

          // The controls step aside while the camera settings page is open,
          // so they do not show through it when it fades to the camera.
          Positioned.fill(
            child: HiddenWhileCameraSettingsOpen(
              child: Stack(
                fit: .expand,
                children: [
                  // The filters, through the record button, edge to edge.
                  // Under the rail and the record button, which keep their
                  // taps where they meet.
                  const Align(
                    alignment: .bottomCenter,
                    child: Padding(
                      padding: .only(bottom: _recordButtonBottomInset),
                      child: VideoRecorderFilterStrip(),
                    ),
                  ),

                  // Action buttons. They scroll when the viewfinder is too
                  // short for all of them.
                  const Padding(
                    padding: .symmetric(vertical: _railVerticalInset),
                    child: Align(
                      alignment: .centerRight,
                      child: VideoRecorderCaptureActions(),
                    ),
                  ),

                  // Zoom ruler — floats above the record button and only appears
                  // while the user is pinch-zooming.
                  Align(
                    alignment: .bottomCenter,
                    child: Padding(
                      padding: .fromLTRB(20, 0, 20, overRecordButtonInset),
                      child: const VideoRecorderZoomIndicator(),
                    ),
                  ),

                  // First-time shutter hint — floats above the record button
                  // until the user's first capture, hiding while zooming.
                  Align(
                    alignment: .bottomCenter,
                    child: Padding(
                      padding: .fromLTRB(20, 0, 20, overRecordButtonInset),
                      child: VideoRecorderShutterHint(fromEditor: fromEditor),
                    ),
                  ),

                  /// Record button
                  Align(
                    alignment: .bottomCenter,
                    child: Padding(
                      padding: const .fromLTRB(
                        20,
                        0,
                        20,
                        _recordButtonBottomInset,
                      ),
                      child: Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          if (offersFilters)
                            deleteButtonPlaceholder
                          else
                            deleteButton,
                          const RecordButton(),
                          deleteButtonPlaceholder,
                        ],
                      ),
                    ),
                  ),

                  // The options rail is physically on the right in every
                  // locale. Keep delete opposite it even in a short RTL view.
                  if (offersFilters)
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 20,
                          bottom: _zoomIndicatorBottomInset,
                        ),
                        child: deleteButton,
                      ),
                    ),

                  // The picked filter, in the record button for a moment
                  // after it changes.
                  const Align(
                    alignment: .bottomCenter,
                    child: Padding(
                      padding: .only(
                        bottom:
                            _recordButtonBottomInset + _recordButtonInnerInset,
                      ),
                      child: VideoRecorderFilterButtonPreview(),
                    ),
                  ),

                  // The sound's waveform, overlaid as the progress bar while a take
                  // runs against it.
                  if (offersSound) const VideoRecorderAudioProgressBar(),

                  // Top bar with close-button and confirm-button
                  Align(
                    alignment: .topCenter,
                    child: VideoRecorderCaptureTopBar(
                      fromEditor: fromEditor,
                      center:
                          topBarCenter ??
                          (offersSound ? const VideoRecorderSoundChip() : null),
                      showRecordingProgress: !(offersSound && hasSound),
                    ),
                  ),

                  // The filter's name, for a moment after it changes.
                  const VideoRecorderFilterName(),

                  // Countdown overlay
                  const VideoRecorderCountdownOverlay(),
                ],
              ),
            ),
          ),

          // Stop-motion: collects the captured stills into one clip, then opens
          // the editor.
          _StopMotionAssembleListener(fromEditor: fromEditor),
        ],
      ),
    );
  }
}

/// Drives the stop-motion assemble step: navigation to the editor on success,
/// and a snackbar on failure.
///
/// Renders nothing. The assemble collects the captured stills into a clip
/// synchronously and queues the library write, so the `assembling` status never
/// survives a frame — a progress overlay could only ever flash.
class _StopMotionAssembleListener extends ConsumerWidget {
  const _StopMotionAssembleListener({required this.fromEditor});

  final bool fromEditor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
      listenWhen: (previous, current) =>
          previous.stopMotionStatus != current.stopMotionStatus,
      listener: (context, state) {
        switch (state.stopMotionStatus) {
          case StopMotionStatus.ready:
            if (fromEditor) {
              context.pop(true);
            } else {
              unawaited(openVideoEditorFromRecorder(context, ref));
            }
          case StopMotionStatus.failure:
            ScaffoldMessenger.of(context).showSnackBar(
              DivineSnackbarContainer.snackBar(
                context.l10n.videoRecorderStopMotionAssembleFailed,
                error: true,
              ),
            );
          case StopMotionStatus.idle:
          case StopMotionStatus.assembling:
            break;
        }
      },
      child: const SizedBox.shrink(),
    );
  }
}
