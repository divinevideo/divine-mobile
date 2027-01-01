// ABOUTME: Bottom bar widget for video recorder screen
// ABOUTME: Contains mode selector wheel and library button

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_library_button.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_mode_selector.dart';

/// The modes the wheel offers.
///
/// Together needs an account that may send private messages: its rooms run
/// on them, so every invite would fail. 60s needs series, since it posts as
/// one, and its own flag (#8105). A video reply cannot be a series, so it is
/// not offered 60s.
List<VideoRecorderMode> _offeredModes({
  required bool together,
  required bool sixtySeconds,
}) => [
  for (final mode in VideoRecorderMode.values)
    if (switch (mode) {
      VideoRecorderMode.together => together,
      VideoRecorderMode.sixtySeconds => sixtySeconds,
      _ => true,
    })
      mode,
];

/// Bottom bar with the recorder mode selector wheel and library button.
class VideoRecorderBottomBar extends ConsumerWidget {
  /// Creates a video recorder bottom bar widget.
  const VideoRecorderBottomBar({super.key, this.allowSeries = true});

  final bool allowSeries;

  void _moveToCapture(BuildContext context, {bool keepAutosavedDraft = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      context.read<VideoRecorderBloc>().addIfOpen(
        VideoRecorderRecorderModeSet(
          VideoRecorderMode.capture,
          keepAutosavedDraft: keepAutosavedDraft,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = context.select(
      (VideoRecorderBloc b) => (
        isShutterActive: b.state.isShutterActive,
        recorderMode: b.state.recorderMode,
      ),
    );
    final dmRestricted = ref.watch(isDmRestrictedProvider);
    final holdsSixtySecondRecording = ref.watch(
      clipManagerProvider.select((s) => s.hasClips && s.postsAsSeries),
    );
    final isReply = ref.watch(videoReplyContextProvider) != null;
    // A 60s recording begun before 60s series were turned off keeps its
    // mode until it is posted or discarded, so it can still be finished.
    final sixtySecondsOn =
        allowSeries &&
        !isReply &&
        ((ref.watch(canPostIntoSeriesProvider) &&
                ref.watch(
                  isFeatureEnabledProvider(FeatureFlag.sixtySecondSeries),
                )) ||
            (holdsSixtySecondRecording &&
                state.recorderMode == VideoRecorderMode.sixtySeconds));
    if (dmRestricted && state.recorderMode == VideoRecorderMode.together) {
      // The last mode used, from before the account was restricted.
      _moveToCapture(context);
    } else if (!sixtySecondsOn &&
        state.recorderMode == VideoRecorderMode.sixtySeconds) {
      // The last mode used, from before 60s series were turned off. Its
      // autosaved recording stays, to be offered back.
      _moveToCapture(context, keepAutosavedDraft: true);
    }

    return SafeArea(
      top: false,
      // The bar fades out while recording or capturing on an interval — a mode
      // switch there would discard work the user can't get back. Opacity alone
      // still hit-tests, so the gate has to ignore pointers rather than just
      // fade.
      child: IgnorePointer(
        ignoring: state.isShutterActive,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: state.isShutterActive ? 0 : 1,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Stack(
              alignment: .center,
              children: [
                VideoRecorderModeSelectorWheel(
                  modes: _offeredModes(
                    together: !dmRestricted,
                    sixtySeconds: sixtySecondsOn,
                  ),
                  selectedMode: state.recorderMode,
                  onModeChanged: (mode) => context
                      .read<VideoRecorderBloc>()
                      .add(VideoRecorderRecorderModeSet(mode)),
                ),
                const Align(
                  alignment: .centerLeft,
                  heightFactor: 1,
                  child: VideoRecorderLibraryButton(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
