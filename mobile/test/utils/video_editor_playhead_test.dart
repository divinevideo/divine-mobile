// ABOUTME: Tests for the video editor playhead position helpers
// ABOUTME: Covers interpolation, the 30 fps step grid and loop wrapping

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/video_editor_playhead.dart';

void main() {
  group('interpolatePlayheadPosition', () {
    const maxDuration = Duration(seconds: 10);

    test('advances from the anchor by the elapsed wall-clock at 1x', () {
      expect(
        interpolatePlayheadPosition(
          anchor: const Duration(seconds: 2),
          elapsed: const Duration(milliseconds: 100),
          speed: 1,
          maxDuration: maxDuration,
        ),
        const Duration(milliseconds: 2100),
      );
    });

    test('scales the elapsed by the playback speed', () {
      expect(
        interpolatePlayheadPosition(
          anchor: const Duration(seconds: 1),
          elapsed: const Duration(milliseconds: 200),
          speed: 2,
          maxDuration: maxDuration,
        ),
        const Duration(milliseconds: 1400),
      );
    });

    test('clamps to the max duration past the end', () {
      expect(
        interpolatePlayheadPosition(
          anchor: const Duration(seconds: 9, milliseconds: 950),
          elapsed: const Duration(milliseconds: 200),
          speed: 1,
          maxDuration: maxDuration,
        ),
        maxDuration,
      );
    });

    test('never returns a negative position', () {
      expect(
        interpolatePlayheadPosition(
          anchor: Duration.zero,
          elapsed: const Duration(milliseconds: 100),
          speed: -1,
          maxDuration: maxDuration,
        ),
        Duration.zero,
      );
    });

    test('wraps around the max duration when asked to', () {
      // A four-frame loop: 60ms past its end is 60ms into the next pass.
      expect(
        interpolatePlayheadPosition(
          anchor: const Duration(milliseconds: 100),
          elapsed: const Duration(milliseconds: 90),
          speed: 1,
          maxDuration: const Duration(milliseconds: 130),
          wrap: true,
        ),
        const Duration(milliseconds: 60),
      );
    });

    test('wraps a whole number of passes', () {
      expect(
        interpolatePlayheadPosition(
          anchor: Duration.zero,
          elapsed: const Duration(milliseconds: 260),
          speed: 1,
          maxDuration: const Duration(milliseconds: 130),
          wrap: true,
        ),
        Duration.zero,
      );
    });

    test('is back at the start of the loop at its end', () {
      expect(
        interpolatePlayheadPosition(
          anchor: const Duration(milliseconds: 110),
          elapsed: const Duration(milliseconds: 20),
          speed: 1,
          maxDuration: const Duration(milliseconds: 130),
          wrap: true,
        ),
        Duration.zero,
      );
    });

    test('still clamps when wrapping around nothing', () {
      expect(
        interpolatePlayheadPosition(
          anchor: Duration.zero,
          elapsed: const Duration(milliseconds: 100),
          speed: 1,
          maxDuration: Duration.zero,
          wrap: true,
        ),
        Duration.zero,
      );
    });
  });

  group('playheadFrameStart', () {
    test('rounds a position down to the start of its frame', () {
      // Frame 31 at 30 fps starts at 1.0333… s, rounded up to the
      // microsecond.
      expect(
        playheadFrameStart(const Duration(milliseconds: 1050)),
        const Duration(microseconds: 1033334),
      );
    });

    test('keeps a position at the start of its frame', () {
      expect(
        playheadFrameStart(const Duration(microseconds: 1033334)),
        const Duration(microseconds: 1033334),
      );
      expect(
        playheadFrameStart(const Duration(seconds: 1)),
        const Duration(seconds: 1),
      );
    });

    test('puts a position a microsecond before a frame in the one before', () {
      expect(
        playheadFrameStart(const Duration(microseconds: 1033333)),
        const Duration(seconds: 1),
      );
    });

    test('never returns a negative position', () {
      expect(
        playheadFrameStart(const Duration(milliseconds: -20)),
        Duration.zero,
      );
    });
  });

  group('playheadStepDelay', () {
    const end = Duration(seconds: 6);

    test('waits until the next frame starts at 1x', () {
      expect(
        playheadStepDelay(
          position: const Duration(milliseconds: 1010),
          end: end,
          speed: 1,
        ),
        const Duration(microseconds: 23334),
      );
    });

    test('waits a whole frame from the start of one', () {
      expect(
        playheadStepDelay(
          position: const Duration(seconds: 1),
          end: end,
          speed: 1,
        ),
        const Duration(microseconds: 33334),
      );
    });

    test('scales the wait by the playback speed', () {
      expect(
        playheadStepDelay(
          position: const Duration(seconds: 1),
          end: end,
          speed: 2,
        ),
        const Duration(microseconds: 16667),
      );
    });

    test('stops at the end when it comes before the next frame', () {
      expect(
        playheadStepDelay(
          position: const Duration(milliseconds: 110),
          end: const Duration(milliseconds: 130),
          speed: 1,
        ),
        const Duration(milliseconds: 20),
      );
    });

    test('is zero once the position has reached the end', () {
      expect(
        playheadStepDelay(position: end, end: end, speed: 1),
        Duration.zero,
      );
    });
  });

  group('isShortLoop', () {
    test('counts a composition under the threshold as short', () {
      expect(isShortLoop(const Duration(milliseconds: 130)), isTrue);
      expect(isShortLoop(const Duration(milliseconds: 499)), isTrue);
    });

    test('counts a composition at or over the threshold as long', () {
      expect(isShortLoop(const Duration(milliseconds: 500)), isFalse);
      expect(isShortLoop(const Duration(seconds: 6)), isFalse);
    });
  });

  group('stopMotionLoopPosition', () {
    const total = Duration(milliseconds: 300);

    test('advances from the anchor by the elapsed wall-clock', () {
      expect(
        stopMotionLoopPosition(
          anchor: const Duration(milliseconds: 100),
          elapsed: const Duration(milliseconds: 50),
          total: total,
        ),
        const Duration(milliseconds: 150),
      );
    });

    test('wraps around the total so playback loops', () {
      // 250 + 100 = 350, 350 % 300 = 50.
      expect(
        stopMotionLoopPosition(
          anchor: const Duration(milliseconds: 250),
          elapsed: const Duration(milliseconds: 100),
          total: total,
        ),
        const Duration(milliseconds: 50),
      );
    });

    test('returns zero exactly at a full loop boundary', () {
      expect(
        stopMotionLoopPosition(
          anchor: Duration.zero,
          elapsed: total,
          total: total,
        ),
        Duration.zero,
      );
    });

    test('returns zero when total is non-positive', () {
      expect(
        stopMotionLoopPosition(
          anchor: const Duration(milliseconds: 100),
          elapsed: const Duration(milliseconds: 50),
          total: Duration.zero,
        ),
        Duration.zero,
      );
    });
  });
}
