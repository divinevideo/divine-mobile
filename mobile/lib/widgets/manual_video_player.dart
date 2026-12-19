// ABOUTME: Explicit Play controls for Mac-hosted standalone video surfaces.
// ABOUTME: Uses the native host policy so iOS apps on Mac follow the same rule.

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_feed_item/center_playback_control.dart';
import 'package:unified_logger/unified_logger.dart';

/// Native surface with a Play control while a Mac-hosted player waits for
/// the viewer: before it first plays, and whenever it is paused or done.
class ManualVideoPlayer extends StatelessWidget {
  const ManualVideoPlayer({
    required this.controller,
    this.placeholder,
    this.crossFadePlaceholder = false,
    this.onPlayRequested,
    super.key,
  });

  /// The player to show, or `null` while it loads.
  final DivineVideoPlayerController? controller;

  /// Shown until the player renders its first frame.
  final Widget? placeholder;

  /// Whether the placeholder fades into the first frame.
  final bool crossFadePlaceholder;

  /// Called when the viewer taps Play, before the play is sent; a play the
  /// app lost eligibility for in between is dropped after it.
  final VoidCallback? onPlayRequested;

  @override
  Widget build(BuildContext context) {
    final surface = DivineVideoPlayer(
      controller: controller,
      placeholder: placeholder,
      crossFadePlaceholder: crossFadePlaceholder,
    );
    final player = controller;
    if (player == null) return surface;
    return ManualPlaybackGate(
      controller: player,
      onPlayRequested: onPlayRequested,
      child: surface,
    );
  }
}

/// Adds a localized, foreground-only Play action without owning the player.
class ManualPlaybackGate extends ConsumerWidget {
  const ManualPlaybackGate({
    required this.controller,
    required this.child,
    this.onPlayRequested,
    super.key,
  });

  /// The player the Play control starts.
  final DivineVideoPlayerController controller;

  /// The surface the control sits over.
  final Widget child;

  /// See [ManualVideoPlayer.onPlayRequested].
  final VoidCallback? onPlayRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!controller.requiresExplicitPlayback) return child;
    final foreground = ref.watch(playbackEligibleProvider);
    return StreamBuilder<DivineVideoPlayerState>(
      stream: controller.stateStream,
      initialData: controller.state,
      builder: (context, snapshot) {
        final status = (snapshot.data ?? controller.state).status;
        final ready =
            controller.isInitialized &&
            (status.isReady || status.isPaused || status.isCompleted);
        return Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            if (foreground && ready)
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: context.l10n.videoPlayerPlayVideo,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (!ref.read(playbackEligibleProvider)) return;
                      final epoch = ref.read(playbackRequestEpochProvider);
                      onPlayRequested?.call();
                      runDetached(
                        () async {
                          if (controller.state.status.isCompleted) {
                            await controller.seekTo(Duration.zero);
                          }
                          if (!context.mounted ||
                              !ref.read(playbackEligibleProvider) ||
                              ref.read(playbackRequestEpochProvider) != epoch) {
                            return;
                          }
                          await controller.play();
                        }(),
                        'play a video explicitly',
                        logName: 'ManualVideoPlayer',
                        category: LogCategory.video,
                      );
                    },
                    child: const ExcludeSemantics(
                      child: CenterPlaybackControl(
                        state: CenterPlaybackControlState.play,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
