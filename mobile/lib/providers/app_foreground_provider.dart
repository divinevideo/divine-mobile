// ABOUTME: Riverpod provider for tracking app foreground/background state
// ABOUTME: Ensures video visibility callbacks only trigger when app is actually in foreground

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_foreground_provider.g.dart';

/// Whether [state] allows foreground playback gates on [platform].
///
/// `null` means the engine has not reported a lifecycle state yet, which is the
/// normal case on a foreground launch. On mobile, `inactive` (notification
/// shade, Control Center, system alert) pauses foreground playback; on desktop,
/// focus loss leaves foreground readiness active and is gated separately by
/// `playbackWindowFocusedProvider`.
bool appLifecycleStateIsForeground(
  AppLifecycleState? state,
  TargetPlatform platform,
) => switch (state) {
  null || AppLifecycleState.resumed => true,
  AppLifecycleState.inactive =>
    platform != TargetPlatform.android && platform != TargetPlatform.iOS,
  AppLifecycleState.hidden ||
  AppLifecycleState.paused ||
  AppLifecycleState.detached => false,
};

AppLifecycleState? _currentLifecycleState() {
  try {
    return SchedulerBinding.instance.lifecycleState;
  } on Object {
    // Pure unit tests run without a Flutter binding; treat as foreground.
    return null;
  }
}

/// State notifier for tracking app foreground/background state
@Riverpod(keepAlive: true)
class AppForeground extends _$AppForeground {
  @override
  bool build() => appLifecycleStateIsForeground(
    _currentLifecycleState(),
    defaultTargetPlatform,
  );

  void setForeground(bool isForeground) {
    state = isForeground;
  }
}

/// Convenience provider to read foreground state without watching
final isAppInForegroundProvider = Provider<bool>((ref) {
  return ref.watch(appForegroundProvider);
});

/// Emits each time the app returns to the foreground.
///
/// Pulling down the notification shade or Control Center also counts as
/// leaving the foreground, so this can fire after either closes; it suits work
/// that is harmless to repeat, such as retrying a failed load.
final appForegroundResumesProvider = Provider<Stream<void>>((ref) {
  final resumes = StreamController<void>.broadcast();
  ref
    ..onDispose(resumes.close)
    ..listen<bool>(appForegroundProvider, (_, isForeground) {
      if (isForeground) resumes.add(null);
    });
  return resumes.stream;
});
