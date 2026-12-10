// ABOUTME: Verifies fixed replay admission floors and an event-independent deadline.
// ABOUTME: Covers overlapping batches, applied counts and timer cancellation.
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/moderation_label_replay_window.dart';

void main() {
  final first = '11' * 32;
  final second = '22' * 32;

  group('ModerationLabelReplayWindow', () {
    test('resume progress never exceeds the event receipt time', () {
      final now = DateTime.utc(2026, 12, 8);
      final receivedAt = now.millisecondsSinceEpoch ~/ 1000;
      withClock(Clock.fixed(now), () {
        final replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () {},
        );
        expect(replay.observedWatermark(receivedAt + 600), receivedAt);
        expect(replay.observedWatermark(receivedAt - 60), receivedAt - 60);
        replay.dispose();
      });
    });
    test('a replay expires after two minutes without another event', () {
      fakeAsync((async) {
        var expirations = 0;
        late ModerationLabelReplayWindow replay;
        replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () {
            expect(replay.isActive, isFalse);
            expirations++;
          },
        );
        replay.start({first: 1000});
        expect(replay.isActive, isTrue);
        expect(async.nonPeriodicTimerCount, 1);
        async.elapse(const Duration(seconds: 119));
        expect(expirations, 0);
        async.elapse(const Duration(seconds: 1));
        expect(expirations, 1);
        expect(replay.isActive, isFalse);
        expect(replay.floor(first, 2000), 1700);
        async.elapse(const Duration(minutes: 5));
        expect(expirations, 1);
        replay.dispose();
      });
    });

    test('overlapping batches keep the original deadline and lowest floor', () {
      fakeAsync((async) {
        var expirations = 0;
        final replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () => expirations++,
        );
        replay.start({first: 1000});
        async.elapse(const Duration(minutes: 1));
        replay.start({first: 2000, second: 800});
        expect(replay.floor(first, 2500), 700);
        expect(replay.floor(second, 1500), 500);
        replay.start({first: 900});
        expect(replay.floor(first, 2500), 600);
        expect(async.nonPeriodicTimerCount, 1);
        async.elapse(const Duration(minutes: 1));
        expect(expirations, 1);
        expect(replay.isActive, isFalse);
        replay.dispose();
      });
    });

    test('moving watermarks cannot raise fixed floors during a replay', () {
      fakeAsync((async) {
        final replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () {},
        );
        expect(replay.movingFloor(100), 0);
        expect(replay.movingFloor(1000), 700);
        expect(replay.floor(first, 2000), 1700);
        final watermarks = {first: 1000};
        replay.start(watermarks);
        watermarks[first] = 3000;
        expect(replay.floor(first, 2000), 700);
        expect(replay.floor(first, 800), 500);
        expect(replay.floor(second, 1200), 900);
        replay.finish();
        expect(replay.floor(first, 2000), 1700);
        replay.dispose();
      });
    });

    test('only a known fully applied batch ends replay', () {
      fakeAsync((async) {
        var expirations = 0;
        final replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () => expirations++,
        );
        replay.start({first: 1000});
        replay.endIfApplied(applied: 10);
        expect(replay.isActive, isTrue);
        replay.endIfApplied(applied: 9, expected: 10);
        expect(replay.isActive, isTrue);
        replay.endIfApplied(applied: 10, expected: 10);
        expect(replay.isActive, isFalse);
        expect(async.nonPeriodicTimerCount, 0);
        async.elapse(const Duration(minutes: 3));
        expect(expirations, 0);
        replay.start({first: 1200});
        replay.endIfApplied(applied: 11, expected: 10);
        expect(replay.isActive, isFalse);
        replay.dispose();
      });
    });

    test('finish cancels expiry and permits a fresh replay window', () {
      fakeAsync((async) {
        var expirations = 0;
        final replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () => expirations++,
        );
        replay.start({first: 1000});
        async.elapse(const Duration(minutes: 1));
        replay.finish();
        expect(replay.isActive, isFalse);
        expect(async.nonPeriodicTimerCount, 0);
        async.elapse(const Duration(minutes: 3));
        expect(expirations, 0);
        replay.start({first: 2000});
        expect(replay.floor(first, 2500), 1700);
        async.elapse(const Duration(seconds: 119));
        expect(expirations, 0);
        async.elapse(const Duration(seconds: 1));
        expect(expirations, 1);
        replay.dispose();
      });
    });

    test('dispose cancels expiry and prevents future starts', () {
      fakeAsync((async) {
        var expirations = 0;
        final replay = ModerationLabelReplayWindow(
          tolerance: const Duration(minutes: 5),
          maxDuration: const Duration(minutes: 2),
          onExpired: () => expirations++,
        );
        replay.start({first: 1000});
        expect(replay.isActive, isTrue);
        replay.dispose();
        expect(replay.isActive, isFalse);
        expect(async.nonPeriodicTimerCount, 0);
        replay.start({first: 1200});
        expect(replay.isActive, isFalse);
        expect(replay.floor(first, 2000), 1700);
        async.elapse(const Duration(minutes: 5));
        expect(expirations, 0);
      });
    });

    test('clock-based expiry uses the current clock and fires only once', () {
      // Construct outside the clock scope to detect captured real clocks.
      var expirations = 0;
      final replay = ModerationLabelReplayWindow(
        tolerance: const Duration(minutes: 5),
        maxDuration: const Duration(minutes: 2),
        onExpired: () => expirations++,
      );
      fakeAsync((async) {
        var now = DateTime.utc(2030);
        withClock(Clock(() => now), () {
          replay.start({first: 1000});
          now = now.add(const Duration(seconds: 119));
          replay.expireIfNeeded();
          expect(replay.isActive, isTrue);
          expect(expirations, 0);
          now = now.add(const Duration(seconds: 1));
          replay.expireIfNeeded();
          expect(replay.isActive, isFalse);
          expect(expirations, 1);
          expect(async.nonPeriodicTimerCount, 0);
          replay.expireIfNeeded();
          async.elapse(const Duration(minutes: 3));
          expect(expirations, 1);
        });
        replay.dispose();
      });
    });
  });
}
