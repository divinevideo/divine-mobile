// ABOUTME: Tests for the playback step scheduler: steps run in a frame at the
// ABOUTME: time they are due, no frame is asked for between them.

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_editor/main_editor/playhead_step_scheduler.dart';

/// Hands out tickers that start muted while [muted] is set, as tickers are
/// behind a route that covers the editor.
class _MutableVSync implements TickerProvider {
  bool muted = false;
  final tickers = <Ticker>[];

  @override
  Ticker createTicker(TickerCallback onTick) {
    final ticker = Ticker(onTick)..muted = muted;
    tickers.add(ticker);
    return ticker;
  }
}

void main() {
  group(PlayheadStepScheduler, () {
    late _MutableVSync vsync;
    late PlayheadStepScheduler scheduler;
    late int steps;

    setUp(() {
      vsync = _MutableVSync();
      steps = 0;
      scheduler = PlayheadStepScheduler(vsync: vsync, onStep: () => steps++);
    });

    /// A ticker left running fails the binding's leak check before any
    /// [addTearDown] runs, so every test releases it explicitly.
    tearDown(() => scheduler.dispose());

    group('scheduleIn', () {
      testWidgets('runs the step in the first frame once it is due', (
        tester,
      ) async {
        scheduler.scheduleIn(const Duration(milliseconds: 33));

        await tester.pump(const Duration(milliseconds: 32));
        expect(steps, 0);

        await tester.pump(const Duration(milliseconds: 1));
        expect(steps, 1);
        expect(scheduler.isScheduled, isFalse);
      });

      testWidgets('asks for no frame until the step is due', (tester) async {
        scheduler.scheduleIn(const Duration(milliseconds: 33));

        expect(scheduler.isScheduled, isTrue);
        expect(tester.binding.hasScheduledFrame, isFalse);

        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.binding.hasScheduledFrame, isFalse);
        // The binding checks for pending timers before tearDown runs.
        scheduler.cancel();
      });

      testWidgets('waits until a part-millisecond delay has fully passed', (
        tester,
      ) async {
        // One frame at 30 fps: a step at 33 ms would run before the frame
        // it is for starts.
        scheduler.scheduleIn(const Duration(microseconds: 33334));

        await tester.pump(const Duration(milliseconds: 33));
        expect(steps, 0);

        await tester.pump(const Duration(milliseconds: 1));
        expect(steps, 1);
      });

      testWidgets('replaces a step that is not yet due', (tester) async {
        scheduler.scheduleIn(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 5));

        scheduler.scheduleIn(const Duration(milliseconds: 30));
        await tester.pump(const Duration(milliseconds: 10));
        expect(steps, 0);

        await tester.pump(const Duration(milliseconds: 20));
        expect(steps, 1);
      });

      testWidgets('lets the step schedule the next one', (tester) async {
        scheduler.dispose();
        scheduler = PlayheadStepScheduler(
          vsync: vsync,
          onStep: () {
            steps++;
            scheduler.scheduleIn(const Duration(milliseconds: 33));
          },
        )..scheduleIn(const Duration(milliseconds: 33));

        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 33));
        }

        expect(steps, 3);
        scheduler.cancel();
      });
    });

    group('muted tickers', () {
      testWidgets('hold the step until they run again', (tester) async {
        vsync.muted = true;
        scheduler.scheduleIn(const Duration(milliseconds: 10));

        await tester.pump(const Duration(milliseconds: 100));
        expect(steps, 0);
        expect(scheduler.isScheduled, isTrue);

        vsync.tickers.single.muted = false;
        await tester.pump();

        expect(steps, 1);
      });

      testWidgets('keep the waiting step when it is scheduled again', (
        tester,
      ) async {
        vsync.muted = true;
        scheduler.scheduleIn(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 10));

        scheduler.scheduleIn(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 100));
        vsync.tickers.single.muted = false;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(steps, 1);
      });
    });

    group('cancel', () {
      testWidgets('drops a step that is not yet due', (tester) async {
        scheduler
          ..scheduleIn(const Duration(milliseconds: 10))
          ..cancel();

        await tester.pump(const Duration(milliseconds: 100));

        expect(steps, 0);
        expect(scheduler.isScheduled, isFalse);
      });

      testWidgets('drops a step waiting for its frame', (tester) async {
        vsync.muted = true;
        scheduler.scheduleIn(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 10));

        scheduler.cancel();
        vsync.tickers.single.muted = false;
        await tester.pump();

        expect(steps, 0);
        expect(scheduler.isScheduled, isFalse);
      });
    });

    group('dispose', () {
      testWidgets('drops the scheduled step', (tester) async {
        scheduler
          ..scheduleIn(const Duration(milliseconds: 10))
          ..dispose();

        await tester.pump(const Duration(milliseconds: 100));

        expect(steps, 0);
      });
    });
  });
}
