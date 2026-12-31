// ABOUTME: Unit tests for FirstPlaybackPushPromptGate deferral timing and cancellation.
// ABOUTME: Verifies Day-0 push prompts wait for video playback without leaking timers.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:openvine/services/push_permission_prompt_gate.dart';
import 'package:unified_logger/unified_logger.dart';

FeedFirstFrameMetric _firstFrame() => const FeedFirstFrameMetric(
  videoId: 'video-1',
  index: 0,
  duration: Duration(milliseconds: 250),
  loadedFromCache: false,
);

FeedPlaybackSessionMetric _session(
  FeedPlaybackSessionOutcome outcome, {
  FeedPlaybackSessionEnd end = FeedPlaybackSessionEnd.swipe,
}) => FeedPlaybackSessionMetric(
  index: 0,
  outcome: outcome,
  end: end,
  active: const Duration(seconds: 3),
  loadedFromCache: false,
  watched: outcome == FeedPlaybackSessionOutcome.played
      ? const Duration(seconds: 3)
      : null,
);

void main() {
  group(FirstPlaybackPushPromptGate, () {
    test('does not complete before playback and completes immediately on a '
        'played session', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
        );

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        async.flushMicrotasks();
        expect(completed, isFalse);

        // Non-played sessions (failed/abandoned) must not trigger the prompt.
        sessions.add(_session(FeedPlaybackSessionOutcome.failed));
        sessions.add(_session(FeedPlaybackSessionOutcome.abandoned));
        async.flushMicrotasks();
        expect(completed, isFalse);

        // Once a played video session ends (e.g. user swipes), unblock immediately.
        sessions.add(_session(FeedPlaybackSessionOutcome.played));
        async.flushMicrotasks();
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
      });
    });

    test('waits postFirstFrameGrace after first frame when user stays on video '
        '1 without swiping', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
        );

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        async.elapse(const Duration(seconds: 2));
        expect(completed, isFalse);

        firstFrames.add(_firstFrame());
        async.elapse(const Duration(seconds: 4));
        expect(completed, isFalse);

        async.elapse(const Duration(seconds: 1));
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
      });
    });

    test('completes immediately if a played session finishes during the '
        'post-first-frame grace window', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
        );

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );

        firstFrames.add(_firstFrame());
        async.elapse(const Duration(seconds: 2));
        expect(completed, isFalse);

        sessions.add(_session(FeedPlaybackSessionOutcome.played));
        async.flushMicrotasks();
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
      });
    });

    test('honors elapsed grace when first frame rendered before waitForPrompt '
        'was called', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
        );

        firstFrames.add(_firstFrame());
        async.elapse(const Duration(seconds: 3));

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        async.elapse(const Duration(seconds: 1));
        expect(completed, isFalse);

        async.elapse(const Duration(seconds: 1));
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
      });
    });

    test('falls back after fallbackTimeout when no video renders', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
        );

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        async.elapse(const Duration(seconds: 29));
        expect(completed, isFalse);

        async.elapse(const Duration(seconds: 1));
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
      });
    });

    test('aborts promptly and cleans up all timers on cancel', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
        );

        final cancel = Completer<void>();
        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: cancel.future)
              .then((_) => completed = true),
        );
        async.flushMicrotasks();
        expect(completed, isFalse);
        expect(async.pendingTimers, isNotEmpty);

        cancel.complete();
        async.flushMicrotasks();
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
      });
    });

    test('holds release when a played hidden session fires while leaving '
        'foreground until the app resumes', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final resumes = StreamController<void>.broadcast(sync: true);
        var inForeground = true;
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
          isInForeground: () => inForeground,
          foregroundResumes: resumes.stream,
        );

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        firstFrames.add(_firstFrame());
        async.elapse(const Duration(seconds: 2));
        expect(completed, isFalse);

        // User backgrounds the app or pulls down the notification shade.
        inForeground = false;
        sessions.add(
          _session(
            FeedPlaybackSessionOutcome.played,
            end: FeedPlaybackSessionEnd.hidden,
          ),
        );
        async.flushMicrotasks();
        expect(completed, isFalse);
        expect(async.pendingTimers, isEmpty);

        // Returning to foreground unblocks the deferred prompt.
        inForeground = true;
        resumes.add(null);
        async.flushMicrotasks();
        expect(completed, isTrue);
        expect(async.pendingTimers, isEmpty);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
        unawaited(resumes.close());
      });
    });

    test('holds release when grace or fallback timers expire while '
        'backgrounded until the app resumes or is cancelled', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final resumes = StreamController<void>.broadcast(sync: true);
        var inForeground = true;
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
          isInForeground: () => inForeground,
          foregroundResumes: resumes.stream,
        );

        // 1. Grace timer expires while backgrounded -> waits for resume.
        var graceCompleted = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => graceCompleted = true),
        );
        firstFrames.add(_firstFrame());
        inForeground = false;
        async.elapse(const Duration(seconds: 6));
        expect(graceCompleted, isFalse);
        expect(async.pendingTimers, isEmpty);

        inForeground = true;
        resumes.add(null);
        async.flushMicrotasks();
        expect(graceCompleted, isTrue);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
        unawaited(resumes.close());
      });

      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final resumes = StreamController<void>.broadcast(sync: true);
        const inForeground = false;
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
          isInForeground: () => inForeground,
          foregroundResumes: resumes.stream,
        );

        // 2. Fallback timer expires while backgrounded -> cancel still aborts.
        final cancel = Completer<void>();
        var fallbackCompleted = false;
        unawaited(
          gate
              .waitForPrompt(cancel: cancel.future)
              .then((_) => fallbackCompleted = true),
        );
        async.elapse(const Duration(seconds: 35));
        expect(fallbackCompleted, isFalse);
        expect(async.pendingTimers, isEmpty);

        cancel.complete();
        async.flushMicrotasks();
        expect(fallbackCompleted, isTrue);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
        unawaited(resumes.close());
      });
    });

    test('keeps waiting when the app resumes before the prompt is due', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final resumes = StreamController<void>.broadcast(sync: true);
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
          isInForeground: () => true,
          foregroundResumes: resumes.stream,
        );

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        resumes.add(null);
        async.flushMicrotasks();
        expect(completed, isFalse);

        sessions.add(_session(FeedPlaybackSessionOutcome.played));
        async.flushMicrotasks();
        expect(completed, isTrue);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
        unawaited(resumes.close());
      });
    });

    test('holds a wait that starts in the background after playback until the '
        'app resumes', () {
      fakeAsync((async) {
        final firstFrames = StreamController<FeedFirstFrameMetric>.broadcast(
          sync: true,
        );
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final resumes = StreamController<void>.broadcast(sync: true);
        var inForeground = false;
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: firstFrames.stream,
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
          isInForeground: () => inForeground,
          foregroundResumes: resumes.stream,
        );
        sessions.add(_session(FeedPlaybackSessionOutcome.played));

        var completed = false;
        unawaited(
          gate
              .waitForPrompt(cancel: Completer<void>().future)
              .then((_) => completed = true),
        );
        async.flushMicrotasks();
        expect(completed, isFalse);

        inForeground = true;
        resumes.add(null);
        async.flushMicrotasks();
        expect(completed, isTrue);

        gate.dispose();
        unawaited(firstFrames.close());
        unawaited(sessions.close());
        unawaited(resumes.close());
      });
    });

    test('logs once that a due prompt waits for the foreground', () async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);

      fakeAsync((async) {
        final sessions = StreamController<FeedPlaybackSessionMetric>.broadcast(
          sync: true,
        );
        final gate = FirstPlaybackPushPromptGate(
          firstFrames: const Stream.empty(),
          sessions: sessions.stream,
          now: async.getClock(DateTime(2026, 12, 30)).now,
          isInForeground: () => false,
        );
        unawaited(gate.waitForPrompt(cancel: Completer<void>().future));

        sessions.add(_session(FeedPlaybackSessionOutcome.played));
        sessions.add(_session(FeedPlaybackSessionOutcome.played));
        async.flushMicrotasks();

        expect(
          LogCaptureService().getRecentLogs().where(
            (entry) => entry.name == 'PushPermissionPromptGate',
          ),
          hasLength(1),
        );

        gate.dispose();
        unawaited(sessions.close());
      });
    });
  });
}
