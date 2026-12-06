// ABOUTME: Tests for the frames-only stop-motion playhead clock: play, pause,
// ABOUTME: seek, looping, and one step per frame of the 30 fps grid.

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/video_editor/main_editor/stop_motion_playback_clock.dart';

/// One callback the clock made, in the order it was made.
sealed class _Event extends Equatable {
  const _Event();

  @override
  bool get stringify => true;
}

class _Advancing extends _Event {
  const _Advancing(this.advancing);
  final bool advancing;

  @override
  List<Object?> get props => [advancing];
}

class _PlayTime extends _Event {
  const _PlayTime(this.position);
  final Duration position;

  @override
  List<Object?> get props => [position];
}

class _AudioSync extends _Event {
  const _AudioSync(
    this.position, {
    required this.isPlaying,
    required this.isSeek,
  });
  final Duration position;
  final bool isPlaying;
  final bool isSeek;

  @override
  List<Object?> get props => [position, isPlaying, isSeek];
}

class _AudioPause extends _Event {
  const _AudioPause();

  @override
  List<Object?> get props => const [];
}

class _Position extends _Event {
  const _Position(this.position);
  final Duration position;

  @override
  List<Object?> get props => [position];
}

class _Playing extends _Event {
  const _Playing(this.isPlaying);
  final bool isPlaying;

  @override
  List<Object?> get props => [isPlaying];
}

/// Records every callback the clock makes, in order.
class _Recorder {
  final events = <_Event>[];
  Duration total = const Duration(seconds: 2);

  Iterable<_Position> get positions => events.whereType<_Position>();
  Iterable<_PlayTime> get playTimes => events.whereType<_PlayTime>();

  StopMotionPlaybackClock build() => StopMotionPlaybackClock(
    vsync: const TestVSync(),
    totalDuration: () => total,
    onAdvancingChanged: (advancing) => events.add(_Advancing(advancing)),
    onPlayTime: (position) => events.add(_PlayTime(position)),
    onAudioSync: (position, {required isPlaying, required isSeek}) =>
        events.add(
          _AudioSync(position, isPlaying: isPlaying, isSeek: isSeek),
        ),
    onAudioPause: () => events.add(const _AudioPause()),
    onPositionChanged: (position) => events.add(_Position(position)),
    onPlayingChanged: (isPlaying) => events.add(_Playing(isPlaying)),
    // Drive the clock from the test binding's fake time so pumped frames and
    // the stopwatch agree.
    createStopwatch: clock.stopwatch,
  );
}

void main() {
  // How long frame 1 of the editor's 30 fps grid takes to come due from the
  // start of frame 0 (33.334 ms, as timers count whole milliseconds), and
  // frames 1 to 3 of the grid.
  const frameDue = Duration(milliseconds: 34);
  const frame1 = Duration(microseconds: 33334);
  const frame2 = Duration(microseconds: 66667);
  const frame3 = Duration(milliseconds: 100);
  const frame = Duration(milliseconds: 16);

  group(StopMotionPlaybackClock, () {
    late _Recorder recorder;
    late StopMotionPlaybackClock stopMotionClock;

    setUp(() => recorder = _Recorder());

    /// Built inside the test body, not [setUp]: only there does `clock`
    /// resolve to the binding's fake clock.
    void build() => stopMotionClock = recorder.build();

    /// A step left scheduled fails the binding's pending-timer check before
    /// any [addTearDown] runs, so every test releases it explicitly.
    tearDown(() => stopMotionClock.dispose());

    group('play', () {
      testWidgets('anchors at the requested position and reports every '
          'consumer in order', (tester) async {
        build();
        const from = Duration(milliseconds: 500);

        stopMotionClock.play(from: from);

        expect(stopMotionClock.isPlaying, isTrue);
        expect(recorder.events, const [
          _Advancing(true),
          _PlayTime(from),
          _AudioSync(from, isPlaying: true, isSeek: true),
          _Position(from),
          _Playing(true),
        ]);
        stopMotionClock.pause();
      });

      testWidgets('wraps to the start when asked to play from the end', (
        tester,
      ) async {
        build();

        stopMotionClock.play(from: recorder.total);

        expect(recorder.positions.single, const _Position(Duration.zero));
        stopMotionClock.pause();
      });

      testWidgets('ignores an empty loop', (tester) async {
        build();
        recorder.total = Duration.zero;

        stopMotionClock.play(from: Duration.zero);

        expect(stopMotionClock.isPlaying, isFalse);
        expect(recorder.events, isEmpty);
      });

      testWidgets('re-anchors a running clock', (tester) async {
        build();
        stopMotionClock.play(from: Duration.zero);
        await tester.pump(frame);

        stopMotionClock.play(from: const Duration(seconds: 1));
        await tester.pump(frameDue);

        expect(
          recorder.playTimes.last,
          const _PlayTime(Duration(microseconds: 1033334)),
        );
        stopMotionClock.pause();
      });
    });

    group('step', () {
      testWidgets('moves the layers, the sounds and the timeline once per '
          'frame of the grid', (tester) async {
        build();
        stopMotionClock.play(from: Duration.zero);
        recorder.events.clear();

        await tester.pump(frameDue);
        await tester.pump(const Duration(milliseconds: 33));
        await tester.pump(const Duration(milliseconds: 33));

        expect(recorder.playTimes, const [
          _PlayTime(frame1),
          _PlayTime(frame2),
          _PlayTime(frame3),
        ]);
        expect(recorder.positions, const [
          _Position(frame1),
          _Position(frame2),
          _Position(frame3),
        ]);
        // The sounds follow the clock itself, not the frame's start.
        expect(
          recorder.events.whereType<_AudioSync>().last,
          const _AudioSync(
            Duration(milliseconds: 100),
            isPlaying: true,
            isSeek: false,
          ),
        );
        stopMotionClock.pause();
      });

      testWidgets('asks for no frame between two steps', (tester) async {
        build();
        stopMotionClock.play(from: Duration.zero);

        expect(tester.binding.hasScheduledFrame, isFalse);
        await tester.pump(frameDue);

        expect(recorder.positions.last, const _Position(frame1));
        expect(tester.binding.hasScheduledFrame, isFalse);
        stopMotionClock.pause();
      });

      testWidgets('steps to the start at the end of the loop', (tester) async {
        build();
        recorder.total = const Duration(milliseconds: 100);
        stopMotionClock.play(from: const Duration(milliseconds: 80));
        recorder.events.clear();

        // The loop ends 20 ms later, where the next frame of the grid starts.
        await tester.pump(const Duration(milliseconds: 20));
        await tester.pump(frameDue);

        expect(recorder.playTimes, const [
          _PlayTime(Duration.zero),
          _PlayTime(frame1),
        ]);
        expect(recorder.positions, const [
          _Position(Duration.zero),
          _Position(frame1),
        ]);
        stopMotionClock.pause();
      });

      testWidgets('pauses itself when the loop empties mid-playback', (
        tester,
      ) async {
        build();
        stopMotionClock.play(from: Duration.zero);
        recorder
          ..events.clear()
          ..total = Duration.zero;

        await tester.pump(frameDue);

        expect(stopMotionClock.isPlaying, isFalse);
        expect(recorder.events, const [
          _Advancing(false),
          _AudioPause(),
          _Playing(false),
        ]);
      });
    });

    group('pause', () {
      testWidgets('stops the clock and reports every consumer in order', (
        tester,
      ) async {
        build();
        stopMotionClock.play(from: Duration.zero);
        await tester.pump(frameDue);
        recorder.events.clear();

        stopMotionClock.pause();
        await tester.pump(const Duration(milliseconds: 100));

        expect(stopMotionClock.isPlaying, isFalse);
        expect(recorder.events, const [
          _Advancing(false),
          _AudioPause(),
          _Playing(false),
        ]);
      });

      testWidgets('is safe before any play and when already paused', (
        tester,
      ) async {
        build();

        stopMotionClock
          ..pause()
          ..pause();

        expect(recorder.events.whereType<_Playing>(), hasLength(2));
      });
    });

    group('seek', () {
      testWidgets('while paused moves the playhead without starting the '
          'clock', (tester) async {
        build();
        const target = Duration(milliseconds: 700);

        stopMotionClock.seek(target);
        await tester.pump(frame);

        expect(stopMotionClock.isPlaying, isFalse);
        expect(recorder.events, const [
          _PlayTime(target),
          _AudioSync(target, isPlaying: false, isSeek: true),
          _Position(target),
        ]);
      });

      testWidgets('while playing re-anchors so playback continues from '
          'there', (tester) async {
        build();
        stopMotionClock.play(from: Duration.zero);
        await tester.pump(frameDue);
        recorder.events.clear();
        const target = Duration(seconds: 1);

        stopMotionClock.seek(target);
        await tester.pump(frameDue);

        expect(recorder.events, const [
          _PlayTime(target),
          _AudioSync(target, isPlaying: true, isSeek: true),
          _Position(target),
          _PlayTime(Duration(microseconds: 1033334)),
          _AudioSync(
            Duration(milliseconds: 1034),
            isPlaying: true,
            isSeek: false,
          ),
          _Position(Duration(microseconds: 1033334)),
        ]);
        stopMotionClock.pause();
      });

      testWidgets('clamps the target into the loop', (tester) async {
        build();

        stopMotionClock
          ..seek(const Duration(seconds: 5))
          ..seek(const Duration(seconds: -1));

        expect(recorder.positions, [
          _Position(recorder.total),
          const _Position(Duration.zero),
        ]);
      });

      testWidgets('lands on zero when the loop is empty', (tester) async {
        build();
        recorder.total = Duration.zero;

        stopMotionClock.seek(const Duration(seconds: 1));

        expect(recorder.positions.single, const _Position(Duration.zero));
      });
    });

    group('dispose', () {
      testWidgets('releases the scheduler so no further steps run', (
        tester,
      ) async {
        build();
        stopMotionClock.play(from: Duration.zero);
        await tester.pump(frameDue);
        recorder.events.clear();

        stopMotionClock.dispose();
        await tester.pump(const Duration(milliseconds: 100));

        expect(recorder.events, isEmpty);
      });
    });
  });
}
