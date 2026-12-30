// ABOUTME: Unit tests for FirstPlaybackPushPromptGate deferral timing and cancellation.
// ABOUTME: Verifies Day-0 push prompts wait for video playback without leaking timers.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:openvine/services/push_permission_prompt_gate.dart';

FeedFirstFrameMetric _firstFrame() => const FeedFirstFrameMetric(
  videoId: 'video-1',
  index: 0,
  duration: Duration(milliseconds: 250),
  loadedFromCache: false,
);

FeedPlaybackSessionMetric _session(FeedPlaybackSessionOutcome outcome) =>
    FeedPlaybackSessionMetric(
      index: 0,
      outcome: outcome,
      end: FeedPlaybackSessionEnd.swipe,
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
  });
}
