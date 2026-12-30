// ABOUTME: Defers the OS push-notification permission modal until after first playback.
// ABOUTME: Prevents interrupting Day-0 initial video load while avoiding permanent starvation.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';

/// Waits until it is a good moment to display the OS push-notification
/// permission prompt, aborting promptly when [cancel] completes.
typedef PushPermissionPromptWaiter = Future<void> Function({
  required Future<void> cancel,
});

/// Default grace period after the first video frame renders before showing the
/// OS push-notification permission dialog if the viewer has not yet finished or
/// swiped away from the first video.
const defaultPostFirstFramePushPromptGrace = Duration(seconds: 5);

/// Fallback timeout so users who enter on a non-video surface (for example
/// Settings, DMs, or Camera) still get prompted instead of waiting forever.
const defaultPushPromptFallbackTimeout = Duration(seconds: 30);

/// Observes fullscreen-feed playback milestones and unblocks the initial OS
/// push-notification permission prompt only after the user has experienced
/// video playback (or after [fallbackTimeout] on non-video surfaces).
class FirstPlaybackPushPromptGate {
  FirstPlaybackPushPromptGate({
    required Stream<FeedFirstFrameMetric> firstFrames,
    required Stream<FeedPlaybackSessionMetric> sessions,
    this.postFirstFrameGrace = defaultPostFirstFramePushPromptGrace,
    this.fallbackTimeout = defaultPushPromptFallbackTimeout,
    DateTime Function()? now,
  }) : _now = now ?? clock.now {
    _firstFrameSubscription = firstFrames.listen(_onFirstFrame);
    _sessionSubscription = sessions.listen(_onSession);
  }

  final Duration postFirstFrameGrace;
  final Duration fallbackTimeout;
  final DateTime Function() _now;

  late final StreamSubscription<FeedFirstFrameMetric> _firstFrameSubscription;
  late final StreamSubscription<FeedPlaybackSessionMetric> _sessionSubscription;

  bool _disposed = false;
  bool _playbackExperienced = false;
  DateTime? _firstFrameAt;
  final _waiters = <_PushPromptWaiterEntry>{};

  void _onFirstFrame(FeedFirstFrameMetric _) {
    if (_disposed || _playbackExperienced) return;
    _firstFrameAt ??= _now();
    for (final waiter in _waiters.toList()) {
      waiter.scheduleGrace(postFirstFrameGrace);
    }
  }

  void _onSession(FeedPlaybackSessionMetric sample) {
    if (_disposed) return;
    if (sample.outcome != FeedPlaybackSessionOutcome.played) return;
    _playbackExperienced = true;
    for (final waiter in _waiters.toList()) {
      waiter.complete();
    }
  }

  /// Waits until the user has completed/swiped a played video, watched for
  /// [postFirstFrameGrace] after the first rendered frame, reached
  /// [fallbackTimeout], or been cancelled via [cancel].
  Future<void> waitForPrompt({required Future<void> cancel}) async {
    if (_disposed || _playbackExperienced) return;

    final firstFrameAt = _firstFrameAt;
    Duration? remainingGrace;
    if (firstFrameAt != null) {
      final elapsed = _now().difference(firstFrameAt);
      if (elapsed >= postFirstFrameGrace) return;
      remainingGrace = postFirstFrameGrace - elapsed;
    }

    final entry = _PushPromptWaiterEntry();
    _waiters.add(entry);

    if (remainingGrace != null) {
      entry.scheduleGrace(remainingGrace);
    } else {
      entry.scheduleFallback(fallbackTimeout);
    }

    unawaited(cancel.whenComplete(entry.complete));

    try {
      await entry.completer.future;
    } finally {
      _waiters.remove(entry);
      entry.dispose();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final waiter in _waiters.toList()) {
      waiter.complete();
    }
    _waiters.clear();
    unawaited(_firstFrameSubscription.cancel());
    unawaited(_sessionSubscription.cancel());
  }
}

final class _PushPromptWaiterEntry {
  final completer = Completer<void>();
  Timer? _graceTimer;
  Timer? _fallbackTimer;

  void scheduleGrace(Duration delay) {
    if (completer.isCompleted || _graceTimer != null) return;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    if (delay <= Duration.zero) {
      complete();
      return;
    }
    _graceTimer = Timer(delay, complete);
  }

  void scheduleFallback(Duration delay) {
    if (completer.isCompleted || _fallbackTimer != null) return;
    if (delay <= Duration.zero) {
      complete();
      return;
    }
    _fallbackTimer = Timer(delay, complete);
  }

  void complete() {
    if (!completer.isCompleted) {
      completer.complete();
    }
  }

  void dispose() {
    _graceTimer?.cancel();
    _graceTimer = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
  }
}
