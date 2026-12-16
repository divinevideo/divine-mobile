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
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_library_button.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_mode_hint.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_mode_selector.dart';

/// The modes the wheel offers.
///
/// Together needs an account that may send private messages: its rooms run
/// on them, so every invite would fail. 60s needs series, since it posts as
/// one, and its own flag (#8105).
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
class VideoRecorderBottomBar extends ConsumerStatefulWidget {
  /// Creates a video recorder bottom bar widget.
  const VideoRecorderBottomBar({super.key});

  @override
  ConsumerState<VideoRecorderBottomBar> createState() =>
      _VideoRecorderBottomBarState();
}

class _VideoRecorderBottomBarState
    extends ConsumerState<VideoRecorderBottomBar> {
  VideoRecorderMode? _pendingWheelSelection;
  int _selectionRevision = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.select(
      (VideoRecorderBloc b) => (
        isShutterActive: b.state.isShutterActive,
        recorderMode: b.state.recorderMode,
      ),
    );
    final dmRestricted = ref.watch(isDmRestrictedProvider);
    final sixtySecondsOn =
        ref.watch(isFeatureEnabledProvider(FeatureFlag.videoSeries)) &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.sixtySecondSeries));
    if ((dmRestricted && state.recorderMode == VideoRecorderMode.together) ||
        (!sixtySecondsOn &&
            state.recorderMode == VideoRecorderMode.sixtySeconds)) {
      // The last mode used, from before the account was restricted or
      // 60s series were turned off.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        context.read<VideoRecorderBloc>().addIfOpen(
          const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
        );
      });
    }

    return BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
      listenWhen: (previous, next) =>
          previous.recorderMode != next.recorderMode,
      listener: (context, state) {
        final fromWheel = state.recorderMode == _pendingWheelSelection;
        _pendingWheelSelection = null;
        if (fromWheel) setState(() => _selectionRevision++);
      },
      child: SafeArea(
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
                clipBehavior: .none,
                children: [
                  Stack(
                    alignment: .center,
                    children: [
                      VideoRecorderModeSelectorWheel(
                        modes: _offeredModes(
                          together: !dmRestricted,
                          sixtySeconds: sixtySecondsOn,
                        ),
                        selectedMode: state.recorderMode,
                        onModeChanged: (mode) {
                          _pendingWheelSelection = mode == state.recorderMode
                              ? null
                              : mode;
                          context.read<VideoRecorderBloc>().add(
                            VideoRecorderRecorderModeSet(mode),
                          );
                        },
                      ),
                      const Align(
                        alignment: .centerLeft,
                        heightFactor: 1,
                        child: VideoRecorderLibraryButton(),
                      ),
                    ],
                  ),
                  // Floats above the wheel as a tooltip instead of taking a
                  // row: the bar's height is what the viewfinder gives up.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: FractionalTranslation(
                      translation: const Offset(0, -1),
                      child: VideoRecorderModeHint(
                        selectedMode: state.recorderMode,
                        selectionRevision: _selectionRevision,
                        isHidden: state.isShutterActive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
