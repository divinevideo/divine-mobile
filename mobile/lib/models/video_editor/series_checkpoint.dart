// ABOUTME: Repositions the end of an already posted series prefix after
// ABOUTME: timeline edits, using source frames instead of the old render clock.

import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';

// A reverse or boomerang can overwrite a logical clip with different footage.
(String, bool, bool) _source(DivineVideoClip clip) =>
    (clip.id, clip.reversed, clip.boomerang != null);

/// The length of the already posted footage still leading [edited].
///
/// A clip can straddle the checkpoint. Keep the source frame where posting
/// stopped so a trim or speed change before it cannot eat unpublished frames.
/// Removing all the posted clips leaves a real zero, distinct from a legacy
/// draft with no recorded position.
Duration? seriesCheckpointAfterEdit({
  required Duration? until,
  required List<DivineVideoClip> original,
  required List<DivineVideoClip> edited,
}) {
  if (until == null || until == Duration.zero || original.isEmpty) return until;
  if (original.length == edited.length &&
      original.indexed.every((entry) {
        final (i, before) = entry;
        final after = edited[i];
        return _source(before) == _source(after) &&
            before.trimStart == after.trimStart &&
            before.trimEnd == after.trimEnd &&
            before.duration == after.duration &&
            before.sourceStartOffset == after.sourceStartOffset &&
            before.playbackSpeed == after.playbackSpeed &&
            before.speedRamp == after.speedRamp &&
            before.transition == after.transition;
      })) {
    return until;
  }

  final posted = <(String, bool, bool), ({Duration start, Duration end})>{};
  for (final (clip, start) in _clipStarts(original)) {
    if (start >= until) break;
    final played = until - start;
    final source = clip.sourceStartOffset + clip.trimStart;
    posted[_source(clip)] = (
      start:
          source +
          (start.isNegative
              ? clip.playbackOffsetToSourceOffset(-start)
              : Duration.zero),
      end:
          source +
          (played >= clip.playbackDuration
              ? clip.trimmedDuration
              : clip.playbackOffsetToSourceOffset(played)),
    );
  }

  var end = Duration.zero;
  for (final (clip, start) in _clipStarts(edited)) {
    final span = posted[_source(clip)];
    final source = clip.sourceStartOffset + clip.trimStart;
    final firstFrame =
        source +
        (start.isNegative
            ? clip.playbackOffsetToSourceOffset(-start)
            : Duration.zero);
    if (span == null || firstFrame < span.start || firstFrame >= span.end) {
      end = start;
      break;
    }
    final covered = span.end - source;
    if (covered < clip.trimmedDuration) {
      end = start + clip.sourceOffsetToPlaybackOffset(covered);
      break;
    }
    end = start + clip.playbackDuration;
  }
  return end.isNegative ? Duration.zero : end;
}

/// Overlapping transitions introduce the incoming clip before its neighbour
/// ends. The loop overlap moves the first clip's head to the loop point.
Iterable<(DivineVideoClip, Duration)> _clipStarts(
  List<DivineVideoClip> clips,
) sync* {
  if (clips.isEmpty) return;
  final transitions = clampTransitions(clips);
  Duration overlap(DivineVideoClip clip) {
    final transition = transitions[clip.id];
    return transition != null && transitionOverlapsClips(transition.type)
        ? transition.duration
        : Duration.zero;
  }

  var start = -overlap(clips.last);
  for (final clip in clips) {
    yield (clip, start);
    start += clip.playbackDuration - overlap(clip);
  }
}
