// ABOUTME: Tests for the frame-by-frame playhead clock between native player
// ABOUTME: reports: anchoring, speed, clamping, wrapping, stop and re-anchor.

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_editor/main_editor/playhead_interpolator.dart';

/// Records every callback the interpolator makes, in order.
class _Recorder {
  final ticks = <Duration>[];
  final advancing = <bool>[];

  PlayheadInterpolator build() => PlayheadInterpolator(
    vsync: const TestVSync(),
    onTick: ticks.add,
    onAdvancingChanged: advancing.add,
    // Drive the clock from the test binding's fake time so pumped frames and
    // the stopwatch agree.
    createStopwatch: clock.stopwatch,
  );
}

void main() {
  const maxDuration = Duration(seconds: 10);

  // Frames 31 and 32 of the editor's 30 fps grid, rounded up to the
  // microsecond, and how long one frame takes to come due from the start of
  // the one before.
  const frame31 = Duration(microseconds: 1033334);
  const frame32 = Duration(microseconds: 1066667);
  const frameDue = Duration(milliseconds: 34);

  group(PlayheadInterpolator, () {
    late _Recorder recorder;
    late PlayheadInterpolator interpolator;

    setUp(() => recorder = _Recorder());

    /// Built inside the test body, not [setUp]: only there does `clock`
    /// resolve to the binding's fake clock.
    void build() => interpolator = recorder.build();

    /// A step left scheduled fails the binding's pending-timer check before
    /// any [addTearDown] runs, so every test releases it explicitly.
    tearDown(() => interpolator.dispose());

    group('anchor', () {
      testWidgets('steps to the start of each frame the playhead reaches', (
        tester,
      ) async {
        build();
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 1,
          maxDuration: maxDuration,
        );

        expect(interpolator.isActive, isTrue);
        expect(recorder.advancing, [true]);

        await tester.pump(frameDue - const Duration(milliseconds: 1));
        expect(recorder.ticks, isEmpty);

        await tester.pump(const Duration(milliseconds: 1));
        await tester.pump(const Duration(milliseconds: 33));

        expect(recorder.ticks, [frame31, frame32]);
        interpolator.stop();
      });

      testWidgets('asks for no frame between two steps', (tester) async {
        build();
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 1,
          maxDuration: maxDuration,
        );

        expect(tester.binding.hasScheduledFrame, isFalse);
        await tester.pump(frameDue);

        expect(recorder.ticks, [frame31]);
        expect(tester.binding.hasScheduledFrame, isFalse);
        interpolator.stop();
      });

      testWidgets('scales the elapsed by the playback speed', (tester) async {
        build();
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 2,
          maxDuration: maxDuration,
        );

        await tester.pump(const Duration(milliseconds: 17));
        await tester.pump(const Duration(milliseconds: 17));

        expect(recorder.ticks, [frame31, frame32]);
        interpolator.stop();
      });

      testWidgets('treats a non-positive speed as 1x', (tester) async {
        build();
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 0,
          maxDuration: maxDuration,
        );

        await tester.pump(frameDue);

        expect(recorder.ticks, [frame31]);
        interpolator.stop();
      });

      testWidgets('parks at the duration until the next report', (
        tester,
      ) async {
        build();
        interpolator.anchor(
          position: maxDuration - const Duration(milliseconds: 20),
          speed: 1,
          maxDuration: maxDuration,
        );

        await tester.pump(const Duration(milliseconds: 20));
        await tester.pump(const Duration(milliseconds: 100));

        expect(recorder.ticks, [maxDuration]);
        expect(tester.binding.hasScheduledFrame, isFalse);
        interpolator.stop();
      });

      testWidgets('wraps around the duration instead of parking when asked', (
        tester,
      ) async {
        // A four-frame loop, anchored 20ms before its end: the next step is
        // the start of the next pass, and the one after keeps going.
        const loop = Duration(milliseconds: 130);
        build();
        interpolator.anchor(
          position: loop - const Duration(milliseconds: 20),
          speed: 1,
          maxDuration: loop,
          wrap: true,
        );

        await tester.pump(const Duration(milliseconds: 20));
        await tester.pump(frameDue);

        expect(recorder.ticks, [
          Duration.zero,
          const Duration(microseconds: 33334),
        ]);
        interpolator.stop();
      });

      testWidgets('re-anchoring while active corrects drift without a '
          'restart', (tester) async {
        build();
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(const Duration(milliseconds: 100));

        // The next authoritative report lands behind where interpolation ran
        // to; the clock must snap to it rather than keep the drifted value.
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(frameDue);

        expect(recorder.ticks, [const Duration(milliseconds: 1100), frame31]);
        expect(recorder.advancing, [true, true]);
        interpolator.stop();
      });

      testWidgets('does not report a frame twice when a report pulls the '
          'clock back into it', (tester) async {
        build();
        interpolator.anchor(
          position: const Duration(seconds: 1),
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(frameDue);

        interpolator.anchor(
          position: const Duration(milliseconds: 1030),
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(const Duration(milliseconds: 4));
        await tester.pump(const Duration(milliseconds: 33));

        expect(recorder.ticks, [frame31, frame32]);
        interpolator.stop();
      });
    });

    group('stop', () {
      testWidgets('halts stepping and reports the playhead as idle', (
        tester,
      ) async {
        build();
        interpolator.anchor(
          position: Duration.zero,
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(frameDue);

        interpolator.stop();
        await tester.pump(const Duration(milliseconds: 100));

        expect(interpolator.isActive, isFalse);
        expect(recorder.ticks, hasLength(1));
        expect(recorder.advancing, [true, false]);
      });

      testWidgets('is safe before any anchor and when already stopped', (
        tester,
      ) async {
        build();
        interpolator
          ..stop()
          ..stop();

        expect(interpolator.isActive, isFalse);
        expect(recorder.advancing, [false, false]);
      });

      testWidgets('a later anchor resumes from the new report', (
        tester,
      ) async {
        build();
        interpolator.anchor(
          position: Duration.zero,
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(frameDue);
        interpolator.stop();
        await tester.pump(const Duration(seconds: 1));

        interpolator.anchor(
          position: const Duration(seconds: 5),
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(frameDue);

        expect(recorder.ticks.last, const Duration(microseconds: 5033334));
        interpolator.stop();
      });
    });

    group('dispose', () {
      testWidgets('releases the scheduler so no further steps run', (
        tester,
      ) async {
        build();
        interpolator.anchor(
          position: Duration.zero,
          speed: 1,
          maxDuration: maxDuration,
        );
        await tester.pump(frameDue);

        interpolator.dispose();
        await tester.pump(const Duration(milliseconds: 100));

        expect(interpolator.isActive, isFalse);
        expect(recorder.ticks, hasLength(1));
      });
    });
  });
}
