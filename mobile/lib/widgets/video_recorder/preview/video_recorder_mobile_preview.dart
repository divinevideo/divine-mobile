import 'package:divine_camera/divine_camera.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_recorder/preview/video_recorder_filter_swipe.dart';

/// Camera preview widget for mobile platforms with touch gestures.
class VideoRecorderMobilePreview extends StatelessWidget {
  const VideoRecorderMobilePreview({
    required this.enableTapToFocus,
    this.enableFilterSwipe = false,
    super.key,
  });

  final bool enableTapToFocus;

  /// Whether a sideways swipe across the preview switches the look's filter
  /// while the recorder offers filters; screen readers get the same as two
  /// actions.
  final bool enableFilterSwipe;

  @override
  Widget build(BuildContext context) {
    // Simulators have no camera hardware, so the App Store screenshot
    // pipeline (debug-only builds) substitutes a bundled frame for the
    // live viewfinder. Compile-time false outside SCREENSHOT_MODE builds.
    if (ScreenshotMode.enabled) {
      return const _ScreenshotViewfinderStandIn();
    }

    final bloc = context.read<VideoRecorderBloc>();
    final offersFilters =
        enableFilterSwipe &&
        context.select((VideoRecorderBloc b) => b.state.offersFilters);
    void stepFilter(int step) =>
        bloc.add(VideoRecorderCaptureFilterStepped(step));

    final cameraPreview = CameraPreviewWidget(
      onScaleStart: (details) => bloc.add(VideoRecorderScaleStarted(details)),
      onScaleUpdate: (details) => bloc.add(VideoRecorderScaleUpdated(details)),
      onScaleEnd: (details) => bloc.add(const VideoRecorderScaleEnded()),
      onTap: enableTapToFocus
          ? (localPosition, normalizedPosition) {
              // setFocusPoint already combines AF + AE metering.
              // No need to call setExposurePoint separately.
              bloc.add(VideoRecorderFocusPointSet(normalizedPosition));
            }
          : null,
      loadingWidget: Container(color: const Color(0xFF141414)),
    );
    final preview = offersFilters
        ? VideoRecorderFilterSwipe(onStep: stepFilter, child: cameraPreview)
        : cameraPreview;

    if (!enableTapToFocus) {
      return ExcludeSemantics(child: preview);
    }

    return Semantics(
      label: context.l10n.videoRecorderCameraPreviewLabel,
      button: true,
      onTapHint: context.l10n.videoRecorderCameraPreviewFocusHint,
      onTap: () => bloc.add(const VideoRecorderFocusPointSet(Offset(0.5, 0.5))),
      customSemanticsActions: offersFilters
          ? {
              CustomSemanticsAction(
                label: context.l10n.videoRecorderNextFilterAction,
              ): () =>
                  stepFilter(1),
              CustomSemanticsAction(
                label: context.l10n.videoRecorderPreviousFilterAction,
              ): () =>
                  stepFilter(-1),
            }
          : null,
      excludeSemantics: true,
      child: preview,
    );
  }
}

/// Full-bleed bundled frame shown in place of the live camera preview
/// during screenshot capture runs on the simulator.
class _ScreenshotViewfinderStandIn extends StatelessWidget {
  const _ScreenshotViewfinderStandIn();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: Image(
        image: AssetImage(ScreenshotMode.viewfinderFixture),
        fit: BoxFit.cover,
      ),
    );
  }
}
