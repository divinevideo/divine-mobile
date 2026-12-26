// ABOUTME: Riverpod provider for tracking app foreground/background state
// ABOUTME: Ensures video visibility callbacks only trigger when app is actually in foreground

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';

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

/// Whether [state] allows keeping the DM typing read open.
///
/// Closes on `hidden`, `paused`, and `detached` (including desktop window
/// hide, where Flutter stops frames before notifying observers). Stays open
/// through `inactive` (notification shade, Control Center, system alert, or
/// desktop focus loss) unless the app was already hidden/paused.
bool _dmTypingLifecycleAllowsRead(
  AppLifecycleState? state, {
  required bool current,
}) => switch (state) {
  null || AppLifecycleState.resumed => true,
  AppLifecycleState.inactive => current,
  AppLifecycleState.hidden ||
  AppLifecycleState.paused ||
  AppLifecycleState.detached => false,
};

/// Synchronously tracks whether the app lifecycle permits DM typing reads.
///
/// Emits `false` synchronously on `hidden`, `paused`, and `detached` from the
/// binding's lifecycle notification without waiting for a widget frame, and
/// keeps `true` through `inactive` overlays so the notification shade or
/// Control Center does not drop a visible "Typing…" indicator.
final dmTypingAppActiveStreamProvider = Provider<Stream<bool>>((ref) {
  final subject = BehaviorSubject<bool>.seeded(
    _dmTypingLifecycleAllowsRead(_currentLifecycleState(), current: true),
    sync: true,
  );
  _DmTypingLifecycleObserver? observer;
  try {
    final binding = WidgetsBinding.instance;
    observer = _DmTypingLifecycleObserver((state) {
      final next = _dmTypingLifecycleAllowsRead(state, current: subject.value);
      if (next != subject.value && !subject.isClosed) {
        subject.add(next);
      }
    });
    binding.addObserver(observer);
  } on Object {
    // Pure unit tests run without a WidgetsBinding; stay active.
  }
  ref.onDispose(() {
    if (observer != null) {
      try {
        WidgetsBinding.instance.removeObserver(observer);
      } on Object {
        // Ignore teardown without an active binding.
      }
    }
    unawaited(subject.close());
  });
  return subject.stream;
});

final class _DmTypingLifecycleObserver with WidgetsBindingObserver {
  _DmTypingLifecycleObserver(this._onState);

  final void Function(AppLifecycleState state) _onState;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _onState(state);
}
