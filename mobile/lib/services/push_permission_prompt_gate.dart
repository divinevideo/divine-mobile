// ABOUTME: Defers the OS push-notification permission modal until after first playback.
// ABOUTME: Prevents interrupting Day-0 initial video load while avoiding permanent starvation.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:unified_logger/unified_logger.dart';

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
    bool Function()? isInForeground,
    Stream<void>? foregroundResumes,
  }) : _now = now ?? clock.now,
       _isInForeground = isInForeground ?? _alwaysForeground {
    _firstFrameSubscription = firstFrames.listen(_onFirstFrame);
    _sessionSubscription = sessions.listen(_onSession);
    _foregroundResumeSubscription = foregroundResumes?.listen(
      _onForegroundResumed,
    );
  }

  static bool _alwaysForeground() => true;

  final Duration postFirstFrameGrace;
  final Duration fallbackTimeout;
  final DateTime Function() _now;
  final bool Function() _isInForeground;

  late final StreamSubscription<FeedFirstFrameMetric> _firstFrameSubscription;
  late final StreamSubscription<FeedPlaybackSessionMetric> _sessionSubscription;
  late final StreamSubscription<void>? _foregroundResumeSubscription;

  bool _disposed = false;
  bool _playbackExperienced = false;
  DateTime? _firstFrameAt;
  final _waiters = <_PushPromptWaiterEntry>{};

  void _onFirstFrame(FeedFirstFrameMetric _) {
    if (_disposed || _playbackExperienced) return;
    _firstFrameAt ??= _now();
    for (final waiter in _waiters.toList()) {
      waiter.scheduleGrace(
        postFirstFrameGrace,
        onElapsed: _onWaiterReady,
      );
    }
  }

  void _onSession(FeedPlaybackSessionMetric sample) {
    if (_disposed) return;
    if (sample.outcome != FeedPlaybackSessionOutcome.played) return;
    _playbackExperienced = true;
    _waiters.toList().forEach(_onWaiterReady);
  }

  void _onWaiterReady(_PushPromptWaiterEntry waiter) {
    if (_disposed) return;
    waiter.markReady(isInForeground: _isInForeground());
  }

  void _onForegroundResumed(void _) {
    if (_disposed || !_isInForeground()) return;
    for (final waiter in _waiters.toList()) {
      if (waiter.readyWhenForeground) {
        waiter.complete();
      }
    }
  }

  /// Waits until the user has completed/swiped a played video, watched for
  /// [postFirstFrameGrace] after the first rendered frame, reached
  /// [fallbackTimeout], or been cancelled via [cancel].
  ///
  /// Never releases while the app is out of the foreground: if a trigger fires
  /// during backgrounding (including a `hidden` playback session end or a timer
  /// expiring while backgrounded), the waiter holds until the app resumes in
  /// the foreground or is cancelled.
  Future<void> waitForPrompt({required Future<void> cancel}) async {
    if (_disposed) return;

    var alreadyReady = _playbackExperienced;
    Duration? remainingGrace;
    if (!alreadyReady) {
      final firstFrameAt = _firstFrameAt;
      if (firstFrameAt != null) {
        final elapsed = _now().difference(firstFrameAt);
        if (elapsed >= postFirstFrameGrace) {
          alreadyReady = true;
        } else {
          remainingGrace = postFirstFrameGrace - elapsed;
        }
      }
    }

    if (alreadyReady && _isInForeground()) return;

    final entry = _PushPromptWaiterEntry();
    _waiters.add(entry);

    if (alreadyReady) {
      entry.markReady(isInForeground: false);
    } else if (remainingGrace != null) {
      entry.scheduleGrace(
        remainingGrace,
        onElapsed: _onWaiterReady,
      );
    } else {
      entry.scheduleFallback(
        fallbackTimeout,
        onElapsed: _onWaiterReady,
      );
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
    unawaited(_foregroundResumeSubscription?.cancel());
  }
}

final class _PushPromptWaiterEntry {
  final completer = Completer<void>();
  Timer? _graceTimer;
  Timer? _fallbackTimer;
  bool readyWhenForeground = false;

  void scheduleGrace(
    Duration delay, {
    required void Function(_PushPromptWaiterEntry) onElapsed,
  }) {
    if (completer.isCompleted || readyWhenForeground || _graceTimer != null) {
      return;
    }
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    if (delay <= Duration.zero) {
      onElapsed(this);
      return;
    }
    _graceTimer = Timer(delay, () => onElapsed(this));
  }

  void scheduleFallback(
    Duration delay, {
    required void Function(_PushPromptWaiterEntry) onElapsed,
  }) {
    if (completer.isCompleted ||
        readyWhenForeground ||
        _fallbackTimer != null) {
      return;
    }
    if (delay <= Duration.zero) {
      onElapsed(this);
      return;
    }
    _fallbackTimer = Timer(delay, () => onElapsed(this));
  }

  void markReady({required bool isInForeground}) {
    if (completer.isCompleted) return;
    _graceTimer?.cancel();
    _graceTimer = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    if (isInForeground) {
      complete();
    } else if (!readyWhenForeground) {
      readyWhenForeground = true;
      Log.info(
        'Push permission prompt is due; waiting for the app to return to the '
        'foreground',
        name: 'PushPermissionPromptGate',
        category: LogCategory.system,
      );
    }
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
