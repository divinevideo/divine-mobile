// ABOUTME: Playhead position math for the video editor timeline
// ABOUTME: Interpolates between coarse player reports and loops stop-motion

import 'package:openvine/constants/video_editor_constants.dart';

/// Interpolates a composite playback position forward from [anchor] by the
/// wall-clock [elapsed] since the anchor was captured, scaled by playback
/// [speed], and clamped to `[Duration.zero, maxDuration]`.
///
/// The playhead clock reads it between the native player's coarse (~5 Hz)
/// position reports and steps the layers and the timeline to the start of
/// the frame it falls in ([playheadFrameStart]), so enter/leave animations
/// move with the picture instead of jumping five times a second.
///
/// With [wrap] the position wraps around [maxDuration] instead of stopping
/// there, the way a looping player does: at [maxDuration] it is back at the
/// start. Parking at the end is harmless on a loop of several seconds, where
/// the next report lands within a fraction of a percent of it, but on a loop
/// of a few frames it is most of the loop.
Duration interpolatePlayheadPosition({
  required Duration anchor,
  required Duration elapsed,
  required double speed,
  required Duration maxDuration,
  bool wrap = false,
}) {
  final raw = anchor + elapsed * speed;
  if (raw < Duration.zero) return Duration.zero;
  if (wrap && maxDuration > Duration.zero && raw >= maxDuration) {
    return Duration(
      microseconds: raw.inMicroseconds % maxDuration.inMicroseconds,
    );
  }
  if (raw > maxDuration) return maxDuration;
  return raw;
}

/// Advances the frames-only stop-motion playhead forward from [anchor] by the
/// wall-clock [elapsed], wrapping around [total] so playback loops seamlessly.
///
/// A frames-only stop-motion clip has no native player to report position, so
/// this drives the editor timeline directly. Returns [Duration.zero] when
/// [total] is non-positive.
Duration stopMotionLoopPosition({
  required Duration anchor,
  required Duration elapsed,
  required Duration total,
}) {
  if (total <= Duration.zero) return Duration.zero;
  final raw = (anchor + elapsed).inMicroseconds;
  return Duration(microseconds: raw % total.inMicroseconds);
}

/// The start of the frame [position] falls in, on the editor's frame grid
/// ([VideoEditorConstants.editorFps]).
///
/// Playback moves the playhead once per frame of this grid: the picture only
/// changes that often, and the export renders its layers at these same times.
Duration playheadFrameStart(Duration position) {
  if (position <= Duration.zero) return Duration.zero;
  return _frameStart(_frameIndex(position));
}

/// How long playback at [speed] takes from [position] to the start of the
/// next frame on the editor's grid, or to [end] when that comes first.
///
/// [speed] must be positive. Zero once [position] has reached [end].
Duration playheadStepDelay({
  required Duration position,
  required Duration end,
  required double speed,
}) {
  final from = position < Duration.zero ? Duration.zero : position;
  final nextFrame = _frameStart(_frameIndex(from) + 1);
  final boundary = nextFrame < end ? nextFrame : end;
  final distance = boundary - from;
  if (distance <= Duration.zero) return Duration.zero;
  return distance * (1 / speed);
}

/// The index of the frame a non-negative [position] falls in.
int _frameIndex(Duration position) =>
    position.inMicroseconds *
    VideoEditorConstants.editorFps ~/
    Duration.microsecondsPerSecond;

/// The start of frame [index], rounded up to a whole microsecond so that a
/// position at a frame's start falls in that frame and not the one before.
Duration _frameStart(int index) => Duration(
  microseconds:
      (index * Duration.microsecondsPerSecond +
          VideoEditorConstants.editorFps -
          1) ~/
      VideoEditorConstants.editorFps,
);

/// Whether a composition of [duration] is too short a loop for the native
/// player's position reports to describe, so the playhead wraps at the loop
/// end between reports and the timeline jumps to every position it is given
/// rather than gliding.
///
/// The one predicate behind both decisions, so the canvas and the timeline
/// can never disagree about which loops are short. The canvas derives it from
/// the native player's composite duration and carries the result to the
/// timeline.
bool isShortLoop(Duration duration) =>
    duration < VideoEditorConstants.shortLoopThreshold;
