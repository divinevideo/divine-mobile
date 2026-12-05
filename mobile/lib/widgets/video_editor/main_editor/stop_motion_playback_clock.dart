// ABOUTME: Widget-driven playhead for a frames-only stop-motion composition,
// ABOUTME: which has no native player to report position from.

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:openvine/utils/video_editor_playhead.dart';
import 'package:openvine/widgets/video_editor/main_editor/playhead_step_scheduler.dart';

/// Follows the clock's play time into the sounds scheduled against it.
///
/// [isSeek] marks a discontinuous jump (play, scrub) so active sounds re-seek
/// even when the delta is small enough to pass for a normal tick.
typedef StopMotionAudioSync = void Function(
  Duration position, {
  required bool isPlaying,
  required bool isSeek,
});

/// Drives playback of a frames-only stop-motion clip.
///
/// Such a clip has no mp4, so no native player is ever created — this clock
/// advances the playhead instead, looping over [totalDuration], so the same
/// play/pause + scrub controls that drive video also drive stop-motion.
///
/// It steps once per frame of the editor's 30 fps grid, the frames the export
/// shows, and only then: every step redraws the whole editor, so stepping on
/// every display refresh drew up to 120 frames a second (#11766). Each step
/// moves the timed layers ([onPlayTime]), the sounds ([onAudioSync]) and the
/// timeline ([onPositionChanged]) together.
///
/// [onAdvancingChanged] and [onPlayingChanged] bracket every [play] / [pause]
/// so the owner's notifiers are written in the order its consumers expect.
class StopMotionPlaybackClock {
  /// Creates a clock stepping on frames of [vsync].
  ///
  /// [totalDuration] is read on every play / seek / tick rather than captured,
  /// because frame holds change the loop length mid-session.
  ///
  /// [createStopwatch] is the seam for driving the clock from fake time in
  /// tests (`clock.stopwatch`); production keeps the monotonic [Stopwatch].
  StopMotionPlaybackClock({
    required TickerProvider vsync,
    required this.totalDuration,
    required this.onAdvancingChanged,
    required this.onPlayTime,
    required this.onAudioSync,
    required this.onAudioPause,
    required this.onPositionChanged,
    required this.onPlayingChanged,
    Stopwatch Function() createStopwatch = Stopwatch.new,
  }) : _stopwatch = createStopwatch() {
    _steps = PlayheadStepScheduler(vsync: vsync, onStep: _onStep);
  }

  /// Wall-clock length of the stop-motion loop.
  final ValueGetter<Duration> totalDuration;

  /// Whether this clock is advancing the playhead.
  final ValueChanged<bool> onAdvancingChanged;

  /// The play time timed layers follow: where [play] or [seek] puts the
  /// clock, then the start of each frame of the grid it reaches.
  final ValueChanged<Duration> onPlayTime;

  /// The play time the audio engine follows, once a frame.
  ///
  /// The clock's own time rather than the frame's start: a sound started
  /// from the frame's start would begin up to a frame behind the clock.
  final StopMotionAudioSync onAudioSync;

  /// Pauses every scheduled sound.
  final VoidCallback onAudioPause;

  /// The playhead position for the timeline: where [play] or [seek] puts the
  /// clock, then the start of each frame of the grid it reaches.
  final ValueChanged<Duration> onPositionChanged;

  /// Playback started ([play]) or stopped ([pause]).
  final ValueChanged<bool> onPlayingChanged;

  final Stopwatch _stopwatch;
  late final PlayheadStepScheduler _steps;

  /// Position the clock resumes from; re-anchored on play / seek.
  Duration _anchor = Duration.zero;

  /// Whether the clock is running.
  bool get isPlaying => _stopwatch.isRunning;

  /// Starts (or re-anchors) playback at [from], wrapping to the start when
  /// [from] is at or past the end of the loop. Ignored while the loop is empty.
  void play({required Duration from}) {
    final total = totalDuration();
    if (total <= Duration.zero) return;

    _anchor = from >= total ? Duration.zero : from;
    _stopwatch
      ..reset()
      ..start();
    _scheduleNextStep(total);
    onAdvancingChanged(true);

    onPlayTime(_anchor);
    // Re-anchoring is a clock set, not a tick: a resume that lands mid-window
    // must re-seek even when it re-anchors only slightly ahead.
    onAudioSync(_anchor, isPlaying: true, isSeek: true);

    onPositionChanged(_anchor);
    onPlayingChanged(true);
  }

  /// Stops the clock where it is. Safe to call when already paused.
  void pause() {
    _stopwatch.stop();
    _steps.cancel();
    onAdvancingChanged(false);
    onAudioPause();
    onPlayingChanged(false);
  }

  /// Jumps the playhead to [position] (timeline scrubbing), re-anchoring the
  /// clock so playback continues from there if it was running.
  void seek(Duration position) {
    final total = totalDuration();
    final clamped = total <= Duration.zero
        ? Duration.zero
        : Duration(
            microseconds: position.inMicroseconds.clamp(
              0,
              total.inMicroseconds,
            ),
          );

    _anchor = clamped;
    if (_stopwatch.isRunning) {
      _stopwatch
        ..reset()
        ..start();
      _scheduleNextStep(total);
    }
    onPlayTime(clamped);
    onAudioSync(clamped, isPlaying: _stopwatch.isRunning, isSeek: true);
    onPositionChanged(clamped);
  }

  /// Releases the step scheduler. The instance cannot be reused afterwards.
  void dispose() => _steps.dispose();

  void _onStep() {
    final total = totalDuration();
    if (total <= Duration.zero) {
      pause();
      return;
    }

    final looped = stopMotionLoopPosition(
      anchor: _anchor,
      elapsed: _stopwatch.elapsed,
      total: total,
    );
    final frame = playheadFrameStart(looped);

    onPlayTime(frame);
    onAudioSync(looped, isPlaying: true, isSeek: false);
    onPositionChanged(frame);
    _scheduleNextStep(total);
  }

  /// Schedules the step at the next frame of the grid, or at the loop's end
  /// when that comes first.
  void _scheduleNextStep(Duration total) {
    _steps.scheduleIn(
      playheadStepDelay(
        position: stopMotionLoopPosition(
          anchor: _anchor,
          elapsed: _stopwatch.elapsed,
          total: total,
        ),
        end: total,
        speed: 1,
      ),
    );
  }
}
