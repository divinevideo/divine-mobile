import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/app_foreground_provider.dart';

/// Whether window focus gates playback on this platform. Only the macOS app
/// does; other platforms retain their existing foreground playback policy.
/// The web build is excluded: there defaultTargetPlatform is the browser's
/// OS, and every window blur arrives as inactive, so a Mac browser alone
/// would pause on each click into the address bar or another window.
bool playbackFollowsWindowFocus() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

/// Window focus affects playback on macOS without suspending feed readiness.
/// Other platforms retain their existing foreground playback policy, except
/// that an iOS build running on a Mac also receives the native focus and
/// sleep signal through [DivineVideoPlayerController.hostForegroundChanges].
final playbackWindowFocusedProvider =
    NotifierProvider<PlaybackWindowFocused, bool>(PlaybackWindowFocused.new);

/// Whether [state] allows focused playback on platforms where window focus
/// gates playback.
bool playbackWindowFocusedForLifecycleState(AppLifecycleState? state) {
  if (!playbackFollowsWindowFocus()) return true;
  return state != AppLifecycleState.inactive &&
      state != AppLifecycleState.hidden &&
      state != AppLifecycleState.paused &&
      state != AppLifecycleState.detached;
}

/// Whether [state] represents a foreground window eligible for playback.
bool playbackEligibleForLifecycleState(AppLifecycleState? state) =>
    appLifecycleStateIsForeground(state, defaultTargetPlatform) &&
    playbackWindowFocusedForLifecycleState(state);

class PlaybackWindowFocused extends Notifier<bool> {
  /// Starts from the state the app is already in: focus can leave during
  /// bootstrap, before the lifecycle handler listens, and a rebuilt account
  /// container starts here too. Transitions alone would read as focused.
  @override
  bool build() {
    if (!playbackFollowsWindowFocus()) return true;
    AppLifecycleState? state;
    try {
      state = SchedulerBinding.instance.lifecycleState;
    } on Object {
      state = null;
    }
    return playbackWindowFocusedForLifecycleState(state);
  }

  void setFocused(bool focused) => state = focused;
}

/// Shared gate for pooled playback and legacy active-video selection.
final playbackEligibleProvider = Provider<bool>((ref) {
  final foreground = ref.watch(appForegroundProvider);
  final focused = ref.watch(playbackWindowFocusedProvider);
  return foreground && focused;
});

/// Whether this host makes viewers press Play: the macOS build, and an iOS
/// build running on a Mac.
final explicitPlaybackRequiredProvider = FutureProvider<bool>((ref) {
  return DivineVideoPlayerController.requiresExplicitPlaybackOnHost();
});

/// Moves on whenever playback stops being eligible, so a Play tap can tell
/// that it went stale before it reached the player.
final playbackRequestEpochProvider =
    NotifierProvider<PlaybackRequestEpoch, int>(PlaybackRequestEpoch.new);

/// Counts the moments playback stopped being eligible: the app leaving the
/// foreground, the window losing focus, and the Mac host sleeping.
class PlaybackRequestEpoch extends Notifier<int> {
  @override
  int build() {
    ref.listen<bool>(appForegroundProvider, (_, foreground) {
      if (!foreground) state++;
    });
    ref.listen<bool>(playbackWindowFocusedProvider, (_, focused) {
      if (!focused) state++;
    });
    final subscription = DivineVideoPlayerController.hostForegroundChanges
        .listen((foreground) {
          if (!foreground) state++;
        });
    ref.onDispose(() => unawaited(subscription.cancel()));
    return 0;
  }
}
