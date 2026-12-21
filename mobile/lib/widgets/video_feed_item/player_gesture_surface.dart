// ABOUTME: The full-bleed gesture surface over a feed video: tap to play/pause,
// ABOUTME: double-tap to like, press-and-hold to peek at the unobstructed frame.
// ABOUTME: Extracted so its semantics can be tested without a video player pool.

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';

/// How long a finger must stay down on a feed video before it counts as a
/// hold, which hides the chrome and pauses the video.
///
/// Flutter's default long-press timeout is 500 ms, which kept the video
/// playing under a resting thumb for half a second. 200 ms is past almost
/// every tap and still reads as immediate.
const Duration kFeedHoldToPeekDelay = Duration(milliseconds: 200);

/// The tap/double-tap/long-press surface painted under a feed item's chrome.
///
/// Pulled out of `feed_videos.dart` for one reason: in place, its tap action is
/// gated on a controller that has rendered a first frame, `FeedVideos` takes no
/// controller (it comes from an internal pool), and so no widget test could
/// make the surface interactive. The labelling below shipped broken precisely
/// because nothing could assert it. Here [interactiveReady] is a parameter, so
/// a test can pump the real thing in its real state.
class PlayerGestureSurface extends ConsumerWidget {
  /// Creates a [PlayerGestureSurface].
  const PlayerGestureSurface({
    required this.interactiveReady,
    required this.isOwnVideo,
    required this.onTap,
    required this.onDoubleTapDown,
    required this.onLongPressStart,
    this.onRestoreChrome,
    this.requiresExplicitPlayback = false,
    super.key,
  });

  /// Whether the player can accept play/pause and like gestures yet.
  final bool interactiveReady;

  /// Whether losing focus invalidates a Play gesture on this host.
  final bool requiresExplicitPlayback;

  /// Suppresses the double-tap-to-like hint on the viewer's own video.
  final bool isOwnVideo;

  /// Play or pause the video.
  final VoidCallback onTap;

  /// Publish a like, anchored at the tap position.
  final void Function(TapDownDetails details) onDoubleTapDown;

  /// Enter immersive mode — hide chrome and pause while the press is held.
  final VoidCallback onLongPressStart;

  /// Restores pinned-hidden chrome on a tap while the player is not yet
  /// interactive. [onTap] does that once the player is ready, but a pinch can
  /// pin the chrome over a still-loading frame, where a tap would otherwise do
  /// nothing. Null when nothing is pinned, so the surface still publishes no
  /// tap action before the player is ready.
  final VoidCallback? onRestoreChrome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gestureSettings = MediaQuery.maybeGestureSettingsOf(context);
    final tap = interactiveReady ? onTap : onRestoreChrome;
    final gatePlay = interactiveReady && requiresExplicitPlayback;
    int? playbackEpoch() => ref.read(playbackEligibleProvider)
        ? ref.read(playbackRequestEpochProvider)
        : null;

    // Keep the label directly above the gesture node. On an explicit-Play
    // host the pointer tap lives on the raw detector, outside semantics.
    // Screen readers issue a fresh tap with no pointer to track.
    return Semantics(
      button: true,
      label: context.l10n.videoPlayerPlayVideo,
      hint: isOwnVideo ? null : context.l10n.videoPlayerTapHint,
      onTap: gatePlay
          ? () {
              if (playbackEpoch() != null) onTap();
            }
          : null,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        // Once interactive, [onTap] restores a pinned chrome itself. Before
        // then the restore path stands in, and is null when nothing is pinned.
        onTap: gatePlay ? null : tap,
        onDoubleTapDown: interactiveReady ? onDoubleTapDown : null,
        // Raw rather than a `GestureDetector`, whose long press is fixed at
        // the 500 ms default; see [kFeedHoldToPeekDelay].
        child: RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          // Press and hold to peek at the unobstructed frame. Deliberately
          // not gated on [interactiveReady] the way tap and double-tap are:
          // those mutate the player or publish a like, while this hides
          // chrome — just as valid over a still-loading frame — and pauses
          // only a player that is already playing.
          //
          // Excluded from semantics because a long-press recognizer
          // publishes `SemanticsAction.longPress`, and firing that action
          // delivers no pointer events, so the release path in the parent
          // would never run and a screen-reader user would be left with
          // every control hidden and pointer-blocked until the item was
          // disposed.
          excludeFromSemantics: true,
          gestures: <Type, GestureRecognizerFactory>{
            if (gatePlay)
              _PlayerTapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    _PlayerTapGestureRecognizer
                  >(
                    _PlayerTapGestureRecognizer.new,
                    (recognizer) {
                      recognizer
                        ..gestureSettings = gestureSettings
                        ..readEpoch = playbackEpoch
                        ..onTap = onTap;
                    },
                  ),
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(
                  () => LongPressGestureRecognizer(
                    duration: kFeedHoldToPeekDelay,
                    debugOwner: this,
                  ),
                  (recognizer) {
                    recognizer
                      ..gestureSettings = gestureSettings
                      ..onLongPressStart = (_) => onLongPressStart();
                  },
                ),
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// The double-tap recognizer can delay a single tap beyond a focus loss and
/// return. Even onTapDown can arrive too late, so capture the primary pointer
/// as it enters the arena. A second finger must not refresh its authority.
class _PlayerTapGestureRecognizer extends TapGestureRecognizer {
  late ValueGetter<int?> readEpoch;
  int? _downEpoch;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (state == GestureRecognizerState.ready) {
      _downEpoch = readEpoch();
    }
    super.addAllowedPointer(event);
  }

  @override
  void handleTapUp({
    required PointerDownEvent down,
    required PointerUpEvent up,
  }) {
    if (_downEpoch == null || readEpoch() != _downEpoch) return;
    super.handleTapUp(down: down, up: up);
  }
}
