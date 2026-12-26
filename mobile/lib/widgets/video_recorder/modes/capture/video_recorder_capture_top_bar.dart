import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/video_editor_utils.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_sheet.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_navigation.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_progress_bar.dart';
import 'package:unified_logger/unified_logger.dart';

/// Top bar for capture mode with close and confirm buttons, replaced by the
/// recording-progress bar while recording.
class VideoRecorderCaptureTopBar extends ConsumerWidget {
  const VideoRecorderCaptureTopBar({
    required this.fromEditor,
    this.center,
    this.showRecordingProgress = true,
    super.key,
  });

  static const _animationDuration = Duration(milliseconds: 220);

  /// Whether the recorder was opened from the video editor.
  final bool fromEditor;

  /// Optional widget rendered between the close and next buttons while not
  /// recording. Capture uses this slot for the sound chip, stop-motion for its
  /// shot budget.
  final Widget? center;

  /// Whether the thin recording-progress bar is shown while recording.
  ///
  /// Off while a take runs against a sound, because the sound's waveform
  /// already conveys recording progress, and the two would overlap.
  final bool showRecordingProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (
      isRecording,
      isIntervalCaptureRunning,
      recorderMode,
      capturesStills,
      stopMotionFrameCount,
    ) = context.select(
      (VideoRecorderBloc b) => (
        b.state.isRecording,
        b.state.isIntervalCaptureRunning,
        b.state.recorderMode,
        b.state.recorderMode.capturesStills,
        b.state.stopMotionFrameCount,
      ),
    );
    final hasClips = ref.watch(clipManagerProvider.select((p) => p.hasClips));
    // Stop-motion assembles its frames into a clip on "next" rather than
    // navigating straight to the editor. With no stills pending, "next" goes
    // straight back to a composition the user backed out of to shoot more —
    // without it the only way back to the editor was another still.
    final assemblesStills = capturesStills && stopMotionFrameCount > 0;
    // A running interval loop keeps the shot budget up and puts the buttons
    // away, as a recording does: the shutter is what ends it.
    final showClose = !isIntervalCaptureRunning;
    final showNext = (assemblesStills || hasClips) && !isIntervalCaptureRunning;

    return SafeArea(
      left: false,
      child: AnimatedSwitcher(
        duration: _animationDuration,
        child: isRecording
            ? (showRecordingProgress
                  ? const _RecordingProgressBar()
                  : const SizedBox.shrink())
            : Padding(
                padding: const EdgeInsetsGeometry.fromLTRB(12, 12, 12, 0),
                child: Row(
                  spacing: 12,
                  mainAxisAlignment: .spaceBetween,
                  children: [
                    AnimatedOpacity(
                      duration: _animationDuration,
                      opacity: showClose ? 1 : 0,
                      child: IgnorePointer(
                        ignoring: !showClose,
                        child: DivineIconButton(
                          icon: .x,
                          semanticLabel: context.l10n.videoRecorderCloseLabel,
                          semanticIdentifier: SemanticIds.cameraCloseButton,
                          size: .small,
                          type: .ghostOverMedia,
                          onPressed: () async {
                            if (fromEditor) {
                              await Navigator.of(context).maybePop(false);
                            } else {
                              closeVideoRecorder(context, ref);
                            }
                          },
                        ),
                      ),
                    ),
                    ?center,
                    Row(
                      mainAxisSize: .min,
                      children: [
                        AnimatedOpacity(
                          duration: _animationDuration,
                          opacity: showClose ? 1 : 0,
                          child: IgnorePointer(
                            ignoring: !showClose,
                            child: DivineIconButton(
                              icon: .question,
                              semanticLabel: context.l10n.cameraTipsOpenLabel,
                              semanticIdentifier: SemanticIds.cameraTipsButton,
                              size: .small,
                              type: .ghostOverMedia,
                              onPressed: () => runDetached(
                                showCameraTipsSheet(
                                  context,
                                  videosRepository: ref.read(
                                    videosRepositoryProvider,
                                  ),
                                  tipsContext:
                                      CameraTipsContext.fromRecorderMode(
                                        recorderMode,
                                      ),
                                  recorderBloc: context
                                      .read<VideoRecorderBloc>(),
                                ),
                                'open camera tips',
                                logName: 'VideoRecorderCaptureTopBar',
                                category: LogCategory.video,
                              ),
                            ),
                          ),
                        ),
                        ClipRect(
                          child: AnimatedAlign(
                            duration: _animationDuration,
                            curve: Curves.easeInOut,
                            alignment: Alignment.centerRight,
                            widthFactor: showNext ? 1 : 0,
                            heightFactor: 1,
                            child: Padding(
                              padding: const .only(left: 8),
                              child: AnimatedOpacity(
                                duration: _animationDuration,
                                opacity: showNext ? 1 : 0,
                                // Opacity alone does not stop hit testing: a hidden
                                // "next" would open the editor on an empty session.
                                child: IgnorePointer(
                                  ignoring: !showNext,
                                  child: DivineIconButton(
                                    icon: .caretRight,
                                    semanticLabel: context
                                        .l10n
                                        .videoRecorderContinueToEditorLabel,
                                    semanticIdentifier:
                                        SemanticIds.cameraNextButton,
                                    size: .small,
                                    type: .ghostOverMedia,
                                    onPressed: assemblesStills
                                        ? () => context
                                              .read<VideoRecorderBloc>()
                                              .add(
                                                VideoRecorderStopMotionAssembleRequested(
                                                  appendToComposition:
                                                      !fromEditor,
                                                ),
                                              )
                                        : () async {
                                            if (fromEditor) {
                                              await Navigator.of(
                                                context,
                                              ).maybePop(true);
                                            } else {
                                              await openVideoEditorFromRecorder(
                                                context,
                                                ref,
                                              );
                                            }
                                          },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RecordingProgressBar extends ConsumerWidget {
  const _RecordingProgressBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:totalDuration, :activeDuration, :limit, :postsAsSeries) = ref.watch(
      clipManagerProvider.select(
        (s) => (
          totalDuration: s.totalDuration,
          activeDuration: s.activeRecordingDuration,
          limit: s.durationLimit,
          postsAsSeries: s.postsAsSeries,
        ),
      ),
    );

    // A 60s recording shows the parts its post is cut into.
    if (postsAsSeries) {
      return Padding(
        padding: const .fromLTRB(18, 16, 18, 0),
        child: VideoRecorderPartsProgressBar(
          recorded: totalDuration + activeDuration,
          limit: limit,
          partLength: VideoEditorConstants.seriesPartDuration,
          label: (totalDuration + activeDuration).toMmSs(),
        ),
      );
    }

    final maxMs = limit.inMilliseconds;
    final currentMs = (totalDuration + activeDuration).inMilliseconds;
    // Under max: primary fills up, remaining (disabled bg) shrinks.
    // Over max: primary is capped at maxDuration, primaryContainer grows
    // from the right → primary appears to shrink back relatively.
    final primaryMs = currentMs.clamp(0, maxMs);
    final remainingMs = (maxMs - currentMs).clamp(0, maxMs);
    final overflowMs = (currentMs - maxMs).clamp(0, currentMs);

    return Padding(
      padding: const .fromLTRB(18, 16, 18, 0),
      child: VideoRecorderProgressBar(
        filled: primaryMs,
        remaining: remainingMs,
        overflow: overflowMs,
        label: (totalDuration + activeDuration).toMmSs(),
      ),
    );
  }
}
