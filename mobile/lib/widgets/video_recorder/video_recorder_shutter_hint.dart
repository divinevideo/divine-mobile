// ABOUTME: First-time non-blocking shutter hint pill for the camera recorder.
// ABOUTME: Dismissed for good in SharedPreferences once a take starts.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// SharedPreferences key recording that the first-time shutter hint has been
/// dismissed for good.
const kCameraShutterHintDismissedKey = 'camera_shutter_hint_dismissed_v1';

/// Subtle first-time hint above the shutter (e.g. "Tap or hold to film").
///
/// Renders only in Capture, Stop Motion or Classic, outside the editor's
/// camera, when the hint has not been dismissed before (persisted under
/// [kCameraShutterHintDismissedKey]), the session has no clips or stop-motion
/// frames, the camera is ready, and neither recording nor zooming is active.
/// Dismisses itself for good once a take starts or the session holds clips or
/// frames, without blocking any gesture.
class VideoRecorderShutterHint extends ConsumerStatefulWidget {
  const VideoRecorderShutterHint({this.fromEditor = false, super.key});

  /// Device-scoped UI hint flag; intentionally survives account switches.
  static const List<String> deviceScopedPrefsKeys = [
    kCameraShutterHintDismissedKey,
  ];

  final bool fromEditor;

  @override
  ConsumerState<VideoRecorderShutterHint> createState() =>
      _VideoRecorderShutterHintState();
}

class _VideoRecorderShutterHintState
    extends ConsumerState<VideoRecorderShutterHint> {
  static const _fadeDuration = Duration(milliseconds: 200);

  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _dismissed =
        ref
            .read(sharedPreferencesProvider)
            .getBool(kCameraShutterHintDismissedKey) ??
        false;
  }

  void _markDismissed() {
    if (_dismissed) return;
    setState(() => _dismissed = true);
    runDetached(
      ref
          .read(sharedPreferencesProvider)
          .setBool(kCameraShutterHintDismissedKey, true),
      'persist shutter hint dismissal',
      logName: 'VideoRecorderShutterHint',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.fromEditor || ScreenshotMode.enabled || _dismissed) {
      return const SizedBox.shrink();
    }

    final hasClips = ref.watch(clipManagerProvider.select((p) => p.hasClips));
    final (
      :isCameraInitialized,
      :isShutterActive,
      :showZoomIndicator,
      :recorderMode,
      :stopMotionFrameCount,
    ) = context.select(
      (VideoRecorderBloc b) => (
        isCameraInitialized: b.state.isCameraInitialized,
        isShutterActive: b.state.isShutterActive,
        showZoomIndicator: b.state.showZoomIndicator,
        recorderMode: b.state.recorderMode,
        stopMotionFrameCount: b.state.stopMotionFrameCount,
      ),
    );

    if (isShutterActive || hasClips || stopMotionFrameCount > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _markDismissed();
      });
    }

    final hintText = switch (recorderMode) {
      VideoRecorderMode.capture || VideoRecorderMode.sixtySeconds =>
        context.l10n.videoRecorderShutterHintCapture,
      VideoRecorderMode.stopMotion =>
        context.l10n.videoRecorderShutterHintStopMotion,
      VideoRecorderMode.classic => context.l10n.videoRecorderShutterHintClassic,
      VideoRecorderMode.together || VideoRecorderMode.upload => null,
    };

    final isVisible =
        hintText != null &&
        isCameraInitialized &&
        !isShutterActive &&
        !showZoomIndicator &&
        !hasClips &&
        stopMotionFrameCount == 0;

    return IgnorePointer(
      child: ExcludeSemantics(
        excluding: !isVisible,
        child: AnimatedOpacity(
          duration: _fadeDuration.autoReduceMotion(context),
          opacity: isVisible ? 1 : 0,
          child: hintText == null
              ? const SizedBox.shrink()
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: VineTheme.scrim50,
                    borderRadius: .circular(999),
                  ),
                  child: Padding(
                    padding: const .symmetric(horizontal: 14, vertical: 6),
                    child: Text(
                      hintText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VineTheme.labelMediumFont(
                        color: VineTheme.whiteText,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
