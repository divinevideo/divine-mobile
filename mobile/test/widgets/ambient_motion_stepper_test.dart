// ABOUTME: Tests for the stepper that paces looping decorations: shared step
// ABOUTME: boundaries, elapsed time per step, and stopping.

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/ambient_motion_stepper.dart';

void main() {
  group(AmbientMotionStepper, () {
    group('start', () {
      test('steps steppers started apart on the same boundaries', () {
        fakeAsync((async) {
          final first = <DateTime>[];
          final second = <DateTime>[];
          final early = AmbientMotionStepper((now, _) => first.add(now))
            ..start();
          async.elapse(const Duration(milliseconds: 10));
          final late = AmbientMotionStepper((now, _) => second.add(now))
            ..start();

          async.elapse(const Duration(milliseconds: 500));
          early.stop();
          late.stop();

          // 500 ms at 30 steps a second.
          expect(second, hasLength(greaterThanOrEqualTo(14)));
          expect(second, everyElement(isIn(first)));
        });
      });

      test('steps on multiples of the interval', () {
        fakeAsync((async) {
          final steps = <DateTime>[];
          final stepper = AmbientMotionStepper((now, _) => steps.add(now))
            ..start();

          async.elapse(const Duration(milliseconds: 300));
          stepper.stop();

          final interval = ambientMotionStepInterval.inMicroseconds;
          expect(steps, hasLength(greaterThanOrEqualTo(8)));
          for (final step in steps) {
            // Timers count whole milliseconds, so a step may trail its
            // boundary by less than one.
            expect(
              step.microsecondsSinceEpoch % interval,
              lessThan(Duration.microsecondsPerMillisecond),
            );
          }
        });
      });

      test('never leaves more than the longest gap between steps', () {
        // Where the clock starts within a millisecond and within an interval
        // decides how far each step trails its boundary.
        for (var offset = 0; offset < 33333; offset += 997) {
          fakeAsync(
            (async) {
              final steps = <DateTime>[];
              final stepper = AmbientMotionStepper((now, _) => steps.add(now))
                ..start();
              async.elapse(const Duration(milliseconds: 300));
              stepper.stop();

              expect(steps, hasLength(greaterThanOrEqualTo(8)));
              for (var i = 1; i < steps.length; i++) {
                expect(
                  steps[i].difference(steps[i - 1]),
                  lessThanOrEqualTo(ambientMotionLongestStepGap),
                );
              }
            },
            initialTime: DateTime.fromMicrosecondsSinceEpoch(
              1796400000000000 + offset,
            ),
          );
        }
      });

      test('reports the time since the previous step', () {
        fakeAsync((async) {
          final elapsed = <Duration>[];
          final steps = <DateTime>[];
          final stepper = AmbientMotionStepper((now, sinceLast) {
            steps.add(now);
            elapsed.add(sinceLast);
          });
          final startedAt = clock.now();
          stepper.start();

          async.elapse(const Duration(milliseconds: 400));
          stepper.stop();

          expect(elapsed, isNotEmpty);
          expect(
            elapsed.reduce((a, b) => a + b),
            equals(steps.last.difference(startedAt)),
          );
        });
      });

      test('never reports negative elapsed time when the clock is set '
          'back', () {
        fakeAsync((async) {
          var offset = Duration.zero;
          final fakeClock = async.getClock(DateTime.utc(2026, 12, 4));
          final elapsed = <Duration>[];
          withClock(Clock(() => fakeClock.now().add(offset)), () {
            final stepper = AmbientMotionStepper(
              (_, sinceLast) => elapsed.add(sinceLast),
            )..start();
            async.elapse(const Duration(milliseconds: 100));
            expect(elapsed, isNotEmpty);

            offset = const Duration(seconds: -60);
            async.elapse(const Duration(milliseconds: 200));
            stepper.stop();
          });

          expect(elapsed, hasLength(greaterThan(4)));
          expect(elapsed.where((step) => step.isNegative), isEmpty);
          // Steps continue after the jump at the usual cadence.
          expect(
            elapsed.last,
            lessThanOrEqualTo(ambientMotionLongestStepGap),
          );
        });
      });

      test('keeps a single timer when started twice', () {
        fakeAsync((async) {
          var steps = 0;
          AmbientMotionStepper((_, _) => steps++)
            ..start()
            ..start();

          async.elapse(const Duration(milliseconds: 200));

          expect(async.pendingTimers, hasLength(1));
          // One stepper fires six or seven times in 200 ms; two would double.
          expect(steps, inInclusiveRange(6, 7));
        });
      });
    });

    group('stop', () {
      test('ends the steps and leaves no timer behind', () {
        fakeAsync((async) {
          var steps = 0;
          final stepper = AmbientMotionStepper((_, _) => steps++)..start();
          async.elapse(const Duration(milliseconds: 100));
          expect(steps, greaterThan(0));
          final stepsBeforeStop = steps;

          stepper.stop();
          async.elapse(const Duration(seconds: 1));

          expect(steps, equals(stepsBeforeStop));
          expect(stepper.isRunning, isFalse);
          expect(async.pendingTimers, isEmpty);
        });
      });
    });
  });
}
