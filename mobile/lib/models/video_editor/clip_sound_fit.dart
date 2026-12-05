// ABOUTME: Fits a multi-clip composition to a sound that ends sooner by
// ABOUTME: trimming every clip at its end, and keeps that length locked.

import 'dart:math' as math;

import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/constants/video_editor_timeline_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';

/// How far the exported video may be from a sound's end and still count as
/// fitted to it.
///
/// A sound's window survives history and drafts in whole milliseconds, while
/// a fit lands within a few microseconds of it.
const soundFitTolerance = Duration(milliseconds: 1);

/// What a sound's action bar offers for fitting the clips to it.
enum SoundFitOffer {
  /// Nothing: the sound cannot set the video's length, or ends after it.
  none,

  /// Trim the clips so the video ends with the sound, and lock it there.
  fit,

  /// The video is locked to this sound; the action releases the lock.
  locked,
}

/// Bisection steps when solving for the shared trim factor. Each step halves
/// the interval, so this is far below a microsecond on any composition the
/// editor allows.
const _solverSteps = 48;

/// How long [clips] play once exported: their playback minus every overlap
/// transition, the loop-restart blend included.
///
/// This is where the video starts over, so it is the length a sound has to
/// match for the two to loop together.
///
/// The solvers below call this dozens of times per drag update, so clamped
/// transitions are not logged here.
Duration soundFitOutputDuration(List<DivineVideoClip> clips) =>
    TransitionTimelineMap.fromClips(clips, logClamps: false).outputDuration;

/// Whether a fit may change how long [clip] plays.
///
/// A placeholder holds the slot of a clip that floats over it on the canvas,
/// so its length stays that clip's.
bool _isAdjustable(DivineVideoClip clip) =>
    !clip.isPlaceholder && !clip.isStopMotion && clip.video != null;

/// Whether [clips] can be fitted to a sound: two clips or more, at least one
/// of them adjustable, and no stop-motion stills, whose length is set by
/// their holds.
///
/// One clip is left out on purpose: locked to the sound, its trim handles
/// could no longer change anything.
bool canFitClipsToSound(List<DivineVideoClip> clips) =>
    clips.length >= 2 &&
    !clips.any((clip) => clip.isStopMotion) &&
    clips.any(_isAdjustable);

/// Whether the video's length may follow [sound]: music, not a voice-over,
/// and not the sound a clip's audio was extracted into while it still moves
/// with that clip, which a trim would drag along.
bool isSoundFitTarget(AudioEvent sound) =>
    !sound.isVoiceOver && sound.anchorClipId == null;

/// Where [sound] stops playing on the timeline: the end of its window, or
/// where the file runs out first. `null` when neither is known.
///
/// A sound is added with its window clamped to the sound's whole length, not
/// to what is left after the start the user picked, so the file can run out
/// before the window ends.
Duration? soundFitEndOf(AudioEvent sound) {
  final windowEnd = sound.endTime;
  final window = windowEnd != null && windowEnd > sound.startTime
      ? windowEnd
      : null;
  final seconds = sound.duration;
  Duration? fileEnd;
  if (seconds != null && seconds > 0) {
    final remaining =
        Duration(microseconds: (seconds * 1e6).round()) - sound.startOffset;
    if (remaining > Duration.zero) {
      fileEnd = sound.startTime + sound.timelineSpanOf(remaining);
    }
  }
  if (window == null) return fileEnd;
  if (fileEnd == null) return window;
  return window < fileEnd ? window : fileEnd;
}

/// Whether [clips] export within [soundFitTolerance] of [soundEnd].
bool clipsFitSoundEnd(List<DivineVideoClip> clips, Duration soundEnd) =>
    (soundFitOutputDuration(clips) - soundEnd).abs() <= soundFitTolerance;

/// [clips] trimmed so the exported video ends where a sound ending at
/// [target] does.
///
/// Every adjustable clip keeps the same share of what it plays now, so each
/// cut stays in the video and long shots give up more than short ones. A
/// clip is trimmed at its end only, which keeps its first frame and the
/// masks and motion counted from it. No clip drops below
/// [TimelineConstants.minTrimDuration] of footage; once one would, the others
/// make up the rest. Transitions are clamped as usual, so the solver works on
/// the exported length rather than on the sum of the clips.
///
/// Returns [clips] itself when they already fit, and `null` when a fit is
/// impossible: [canFitClipsToSound] is false, the video is already shorter
/// than [target], or the clips cannot get short enough.
List<DivineVideoClip>? fitClipsToDuration(
  List<DivineVideoClip> clips,
  Duration target,
) {
  if (!canFitClipsToSound(clips)) return null;
  final current = soundFitOutputDuration(clips);
  if ((current - target).abs() <= soundFitTolerance) return clips;
  if (current < target) return null;

  final sizes = [
    for (final clip in clips)
      _ClipSize(
        base: clip.trimmedDuration.inMicroseconds,
        adjustable: _isAdjustable(clip),
      ),
  ];
  List<int> lengthsAt(double factor) => [
    for (final size in sizes) size.scaled(factor, cap: size.base),
  ];
  Duration outputAt(double factor) =>
      soundFitOutputDuration(_withLengths(clips, lengthsAt(factor)));

  if (outputAt(0) - target > soundFitTolerance) return null;
  final factor = _solveFactor(
    low: 0,
    high: 1,
    output: outputAt,
    target: target,
  );
  return _withLengths(clips, lengthsAt(factor));
}

/// The outcome of a trim on a composition locked to a sound: how much
/// footage the dragged clip may keep, and the clips with every other one
/// resized to make up the difference.
typedef LockedTrim = ({Duration length, List<DivineVideoClip> clips});

/// Spreads a trim of the clip [clipId] across the other clips, so the export
/// keeps ending at [target].
///
/// [base] is the composition as it was when the drag started, fitted to
/// [target]; [current] is the composition now, whose other clips are resized
/// and returned. [length] is the footage the drag asks the clip to keep,
/// already within the clip's own bounds, and [isStart] says which of its
/// handles moves.
///
/// The clips beyond the moving handle make up the difference first: those
/// after an end handle, those before a start handle. That keeps the handle
/// under the finger, since only the clips on its other side move it. They
/// shrink or grow by the same share of what they played at the start of the
/// drag, at their ends, the way [fitClipsToDuration] trims them. Once they
/// can give or take no more, the clips on the handle's own side do the same
/// for the rest. No clip shrinks below [TimelineConstants.minTrimDuration] or
/// grows past the footage trimmed off its end; when the others together
/// cannot make up the difference, the dragged clip keeps less or more than
/// [length]: the handle stops.
///
/// Measuring against [base] rather than [current] makes the result depend
/// only on where the handle is, not on the path it took to get there.
///
/// Returns `null` when [base] and [current] do not hold the same clips in
/// the same order, or [clipId] is not among them.
LockedTrim? lockedTrim({
  required List<DivineVideoClip> base,
  required List<DivineVideoClip> current,
  required String clipId,
  required bool isStart,
  required Duration length,
  required Duration target,
}) {
  if (base.length != current.length) return null;
  for (var i = 0; i < base.length; i++) {
    if (base[i].id != current[i].id) return null;
  }
  final dragged = base.indexWhere((clip) => clip.id == clipId);
  if (dragged == -1) return null;

  final sizes = [
    for (var i = 0; i < base.length; i++)
      _ClipSize(
        base: base[i].trimmedDuration.inMicroseconds,
        adjustable: i != dragged && _isAdjustable(base[i]),
      ),
  ];
  final caps = [
    for (var i = 0; i < base.length; i++)
      sizes[i].base + base[i].trimEnd.inMicroseconds,
  ];
  bool isBeyondHandle(int i) => isStart ? i < dragged : i > dragged;
  final anyBeyondHandle = [
    for (var i = 0; i < sizes.length; i++)
      if (sizes[i].adjustable && isBeyondHandle(i)) i,
  ].isNotEmpty;
  // With nothing to adjust beyond the handle, as past the last clip's end,
  // every other clip takes part from the start.
  bool isFirst(int i) => !anyBeyondHandle || isBeyondHandle(i);
  double maxFactorOf({required bool first}) {
    var factor = 1.0;
    for (var i = 0; i < sizes.length; i++) {
      final size = sizes[i];
      if (size.adjustable && isFirst(i) == first && size.base > 0) {
        factor = math.max(factor, caps[i] / size.base);
      }
    }
    return factor;
  }

  final maxFirst = maxFactorOf(first: true);
  final maxRest = maxFactorOf(first: false);

  Duration outputAt(int draggedLength, double first, double rest) {
    final clips = [
      for (var i = 0; i < base.length; i++)
        if (i == dragged)
          _withLength(base[i], draggedLength, atStart: isStart)
        else
          _withLength(
            base[i],
            sizes[i].scaled(isFirst(i) ? first : rest, cap: caps[i]),
          ),
    ];
    return soundFitOutputDuration(clips);
  }

  final baseLength = sizes[dragged].base;
  var draggedLength = length.inMicroseconds;
  if (outputAt(draggedLength, 0, 0) > target) {
    // Too long even with every other clip as short as it goes.
    draggedLength = _bisectLength(
      from: baseLength,
      towards: draggedLength,
      fits: (value) => outputAt(value, 0, 0) <= target,
    );
  } else if (outputAt(draggedLength, maxFirst, maxRest) < target) {
    // Too short even with every other clip grown back to its full footage.
    draggedLength = _bisectLength(
      from: baseLength,
      towards: draggedLength,
      fits: (value) => outputAt(value, maxFirst, maxRest) >= target,
    );
  }

  var first = maxFirst;
  var rest = 1.0;
  if (outputAt(draggedLength, 0, 1) > target) {
    first = 0;
    rest = _solveFactor(
      low: 0,
      high: 1,
      output: (factor) => outputAt(draggedLength, 0, factor),
      target: target,
    );
  } else if (outputAt(draggedLength, maxFirst, 1) < target) {
    rest = _solveFactor(
      low: 1,
      high: maxRest,
      output: (factor) => outputAt(draggedLength, maxFirst, factor),
      target: target,
    );
  } else {
    first = _solveFactor(
      low: 0,
      high: maxFirst,
      output: (factor) => outputAt(draggedLength, factor, 1),
      target: target,
    );
  }
  return (
    length: Duration(microseconds: draggedLength),
    clips: [
      for (var i = 0; i < current.length; i++)
        if (i == dragged)
          current[i]
        else
          _withLength(
            current[i],
            sizes[i].scaled(isFirst(i) ? first : rest, cap: caps[i]),
          ),
    ],
  );
}

/// The footage one clip keeps in a fit, in microseconds.
class _ClipSize {
  const _ClipSize({required this.base, required this.adjustable});

  /// The footage the clip keeps before the fit.
  final int base;

  /// Whether the fit may change it; otherwise it keeps [base].
  final bool adjustable;

  /// [base] scaled by [factor], no shorter than the editor's minimum (or
  /// [base], when that is already shorter) and no longer than [cap].
  int scaled(double factor, {required int cap}) {
    if (!adjustable) return base;
    final floor = math.min(
      base,
      TimelineConstants.minTrimDuration.inMicroseconds,
    );
    return (base * factor).round().clamp(floor, math.max(floor, cap));
  }
}

/// The largest factor in [low]..[high] whose [output] does not pass
/// [target], given that [output] never falls as the factor grows.
double _solveFactor({
  required double low,
  required double high,
  required Duration Function(double factor) output,
  required Duration target,
}) {
  var lo = low;
  var hi = high;
  for (var step = 0; step < _solverSteps; step++) {
    final mid = (lo + hi) / 2;
    if (output(mid) <= target) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return lo;
}

/// The value between [from], which [fits], and [towards], which does not,
/// that is closest to [towards] and still [fits].
int _bisectLength({
  required int from,
  required int towards,
  required bool Function(int value) fits,
}) {
  var good = from;
  var bad = towards;
  while ((bad - good).abs() > 1) {
    final mid = good + (bad - good) ~/ 2;
    if (fits(mid)) {
      good = mid;
    } else {
      bad = mid;
    }
  }
  return good;
}

/// [clips] with each one keeping the footage in [lengths], trimmed at its end.
List<DivineVideoClip> _withLengths(
  List<DivineVideoClip> clips,
  List<int> lengths,
) => [for (var i = 0; i < clips.length; i++) _withLength(clips[i], lengths[i])];

/// [clip] keeping [length] microseconds of footage, trimmed at its end, or
/// at its start when [atStart] is set.
DivineVideoClip _withLength(
  DivineVideoClip clip,
  int length, {
  bool atStart = false,
}) {
  if (clip.trimmedDuration.inMicroseconds == length) return clip;
  final kept = Duration(microseconds: length);
  if (atStart) {
    return clip.copyWith(trimStart: clip.duration - clip.trimEnd - kept);
  }
  return clip.copyWith(trimEnd: clip.duration - clip.trimStart - kept);
}
