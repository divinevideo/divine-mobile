import 'package:divine_camera/divine_camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_recorder/ghost_frame_mode.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';

/// How long the ghost takes to fade in, out, or over to another frame.
const Duration _ghostFadeDuration = Duration(milliseconds: 200);

/// A still on disk to ghost, and whether it was taken with the front camera.
typedef _GhostStill = ({String path, bool isFrontCamera});

/// Semi-transparent overlay of the frame [GhostFrameMode] picks: the last
/// recorded take's final frame, or the first frame the video starts on.
///
/// Helps the user line the next shot up against it. Uses [AnimatedSwitcher]
/// for smooth fade transitions when the ghost frame changes or disappears.
class VideoRecorderGhostFrame extends ConsumerWidget {
  /// Creates a video recorder ghost frame widget.
  const VideoRecorderGhostFrame({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (mode, capturesStills, firstStill, lastStill, isFrontCamera) = context
        .select(
          (VideoRecorderBloc b) => (
            // The setting outlives a mode switch, so a mode without the
            // control must not show a ghost the user cannot turn off there.
            b.state.supportsGhostFrame
                ? b.state.ghostFrameMode
                : GhostFrameMode.off,
            b.state.recorderMode.capturesStills,
            b.state.stopMotionFirstFrame,
            b.state.stopMotionLastFrame,
            b.state.isFrontCamera,
          ),
        );

    // Stop-motion assembles at the end, so its session has no clips: its
    // stills stand in for them. The overlay sits on top of the live preview,
    // which is mirrored for the front camera (and for every Mac camera), so
    // a still is mirrored to match.
    _GhostStill? still;
    DivineVideoClip? loopStartClip;
    switch (mode) {
      case .off:
        break;
      case .lastTake:
        still = capturesStills
            ? (lastStill != null
                  ? (path: lastStill, isFrontCamera: isFrontCamera)
                  : null)
            : ref.watch(clipManagerProvider.select(_lastTakeGhost));
      case .loopStart:
        // The video starts on its first clip, so the stills of a session
        // only start it while there is none yet.
        final firstClip = ref.watch(
          clipManagerProvider.select((s) => s.clips.firstOrNull),
        );
        if (firstClip == null) {
          still = capturesStills && firstStill != null
              ? (path: firstStill, isFrontCamera: isFrontCamera)
              : null;
        } else if (firstClip.stopMotionFrames case final frames?) {
          final frame = StopMotionFrameOps.frameAt(frames, firstClip.trimStart);
          still = frame != null
              ? (path: frame.path, isFrontCamera: firstClip.isFrontCameraLens)
              : null;
        } else if (firstClip.video != null) {
          loopStartClip = firstClip;
        }
    }

    return AnimatedSwitcher(
      duration: _ghostFadeDuration,
      child: switch ((still, loopStartClip)) {
        (final still?, _) => _GhostOverlay(
          key: ValueKey('ghost-frame-${still.path}'),
          isFrontCamera: still.isFrontCamera,
          child: ClipThumbnailImage(
            path: still.path,
            fit: .cover,
            width: .infinity,
            height: .infinity,
            cacheHeight: _ghostCacheHeight(context),
            placeholder: const SizedBox.shrink(),
          ),
        ),
        (_, final clip?) => _LoopStartClipGhost(
          // A trim or a new file moves the frame the video starts on.
          key: ValueKey(('loop-start', clip.id, clip.trimStart, clip.video)),
          clip: clip,
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }

  /// The final frame of the last clip that has one, not just of the last
  /// clip: the overlay must not disappear while a new take, which has no
  /// ghost frame yet, is recorded.
  static _GhostStill? _lastTakeGhost(ClipManagerState state) {
    for (final clip in state.clips.reversed) {
      if (clip.ghostFramePath case final path?) {
        return (path: path, isFrontCamera: clip.isFrontCameraLens);
      }
    }
    return null;
  }
}

/// Decode height for a full-screen ghost.
///
/// Captured stills are full camera resolution (~12MP); bounding the decode to
/// the screen height keeps a full-screen live overlay from decoding at full
/// resolution.
int _ghostCacheHeight(BuildContext context) =>
    (MediaQuery.sizeOf(context).height * MediaQuery.devicePixelRatioOf(context))
        .round();

/// Lays [child] faintly over the preview, mirrored like the preview was when
/// the frame was taken.
class _GhostOverlay extends StatelessWidget {
  const _GhostOverlay({
    required this.isFrontCamera,
    required this.child,
    super.key,
  });

  final bool isFrontCamera;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: 0.48,
        child: Transform.flip(
          flipX: isFrontCamera || DivineCameraLens.allCamerasFaceUser,
          child: child,
        ),
      ),
    );
  }
}

/// Ghosts the frame [clip] starts on, once it is extracted from the video.
class _LoopStartClipGhost extends StatelessWidget {
  const _LoopStartClipGhost({required this.clip, super.key});

  final DivineVideoClip clip;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoopStartFrameCubit(clip: clip),
      child: _GhostOverlay(
        isFrontCamera: clip.isFrontCameraLens,
        child: const _LoopStartFrameImage(),
      ),
    );
  }
}

/// The extracted loop-start frame, faded in when it arrives.
class _LoopStartFrameImage extends StatelessWidget {
  const _LoopStartFrameImage();

  @override
  Widget build(BuildContext context) {
    final frame = switch (context.watch<LoopStartFrameCubit>().state) {
      LoopStartFrameExtracted(:final bytes) => bytes,
      LoopStartFrameExtracting() || LoopStartFrameUnavailable() => null,
    };
    return AnimatedSwitcher(
      duration: _ghostFadeDuration,
      child: frame == null
          ? const SizedBox.shrink()
          : Image.memory(
              frame,
              key: ObjectKey(frame),
              fit: .cover,
              width: .infinity,
              height: .infinity,
              cacheHeight: _ghostCacheHeight(context),
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
    );
  }
}
