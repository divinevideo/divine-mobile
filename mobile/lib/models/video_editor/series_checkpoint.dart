// ABOUTME: Tracks the source frames of posted series episodes across edits.
// ABOUTME: A reorder can move already posted footage anywhere in a render.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_series_part.dart';

typedef _Source = (String, bool, bool);
typedef _Span = ({Duration start, Duration end});

// A split keeps the same occurrence. A second use of the file, a reverse
// or a boomerang can introduce different footage.
_Source _source(DivineVideoClip clip) =>
    (clip.splitSourceClipId ?? clip.id, clip.reversed, clip.boomerang != null);

/// Source intervals posted before the current edit, including footage that
/// an undo might restore. A single render position cannot represent these
/// after an unpublished clip moves ahead of a published one.
class SeriesCheckpoint {
  const SeriesCheckpoint() : _posted = const {};

  const SeriesCheckpoint._(this._posted);

  factory SeriesCheckpoint.fromJson(Object? json) {
    final posted = <_Source, List<_Span>>{};
    if (json is List) {
      for (final entry in json) {
        if (entry
            case {
              'id': final String id,
              'reversed': final bool reversed,
              'boomerang': final bool boomerang,
              'startUs': final int start,
              'endUs': final int end,
            }
            when start >= 0 && end > start) {
          (posted[(id, reversed, boomerang)] ??= []).add((
            start: Duration(microseconds: start),
            end: Duration(microseconds: end),
          ));
        }
      }
    }
    return SeriesCheckpoint._(posted);
  }

  final Map<_Source, List<_Span>> _posted;

  bool get isEmpty => _posted.isEmpty;

  List<Map<String, Object>> toJson() => [
    for (final MapEntry(key: (id, reversed, boomerang), value: spans)
        in _posted.entries)
      for (final span in spans)
        {
          'id': id,
          'reversed': reversed,
          'boomerang': boomerang,
          'startUs': span.start.inMicroseconds,
          'endUs': span.end.inMicroseconds,
        },
  ];

  /// Episodes post in timeline order, so everything through the latest
  /// successful cut is public, along with any earlier, moved footage.
  SeriesCheckpoint withPrefix(List<DivineVideoClip> clips, Duration? until) {
    if (until == null || until <= Duration.zero) return this;
    final posted = {
      for (final entry in _posted.entries) entry.key: [...entry.value],
    };
    for (final (clip, start, end) in _clipSpans(clips)) {
      if (start >= until) break;
      final played = (until < end ? until : end) - start;
      final source = clip.sourceStartOffset + clip.trimStart;
      final spans = posted[_source(clip)] ??= [];
      final span = (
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
      if (!spans.contains(span)) spans.add(span);
    }
    return SeriesCheckpoint._(posted);
  }

  /// Carries posted footage into [merged], which renders [clips] under an ID
  /// of its own. Without this the next episode would post it again.
  ///
  /// Null when the length of [merged] does not tell where its clips ended up,
  /// so nobody can say which of its frames are posted.
  SeriesCheckpoint? withMerged(
    DivineVideoClip merged,
    List<DivineVideoClip> clips,
  ) {
    if (publishedWindows(clips).isEmpty) return this;
    final timeline = _encodedTimeline(clips, merged.duration);
    if (timeline == null) return null;
    final end = _clipSpans(timeline).last.$3;
    return SeriesCheckpoint._({
      ..._posted,
      _source(merged): [
        for (final window in publishedWindows(timeline))
          if (window.start < merged.duration)
            (
              start: window.start,
              // The encoder rounds where the last frame ends.
              end: window.end == end || window.end > merged.duration
                  ? merged.duration
                  : window.end,
            ),
      ],
    });
  }

  /// [clips] as a render of them that lasts [encoded] plays them, or null when
  /// its length fits neither way.
  ///
  /// A blend overlaps its clips. Where one fails, the native renderer cuts
  /// instead and keeps both clips whole. With several, only all or none of
  /// them can be told apart by the length.
  static List<DivineVideoClip>? _encodedTimeline(
    List<DivineVideoClip> clips,
    Duration encoded,
  ) {
    final overlaps = [
      for (final transition in clampTransitions(clips).values)
        if (transition != null && transitionOverlapsClips(transition.type))
          transition.duration,
    ];
    final planned = _clipSpans(clips).last.$3;
    if (planned - encoded >= VideoEditorConstants.seriesMinPartDuration) {
      return null;
    }
    if (overlaps.isEmpty) return clips;
    final tolerance = overlaps.reduce((a, b) => a < b ? a : b) ~/ 2;
    if (encoded - planned < tolerance) return clips;
    final hardCuts = [
      for (final clip in clips) clip.copyWith(clearTransition: true),
    ];
    final difference = encoded - _clipSpans(hardCuts).last.$3;
    return difference.abs() < tolerance ? hardCuts : null;
  }

  /// Project the posted frames onto this edit. During a transition either
  /// clip can contribute new footage, so exclude a stretch only when every
  /// visible source there has already been posted.
  List<VideoSeriesPartWindow> publishedWindows(
    List<DivineVideoClip> clips, {
    Duration? renderedDuration,
    Duration? publishedUntil,
  }) {
    if (isEmpty) return const [];
    final unpublished = <_Span>[];
    var end = Duration.zero;
    for (final (clip, start, spanEnd) in _clipSpans(clips)) {
      end = spanEnd;
      final source = clip.sourceStartOffset + clip.trimStart;
      final played = spanEnd - start;
      final sourceEnd = played == clip.playbackDuration
          ? clip.trimmedDuration
          : clip.playbackOffsetToSourceOffset(played);
      for (final gap in _gaps(
        source,
        source + sourceEnd,
        _posted[_source(clip)] ?? const [],
      )) {
        // Converting a slow-motion cut to source time and back can move
        // it by a microsecond. Keep the exact render boundary when it
        // denotes this same source position, even after reopening a draft.
        final offset = gap.start - source;
        final atPrefix =
            publishedUntil != null &&
            publishedUntil >= start &&
            publishedUntil <= spanEnd &&
            clip.playbackOffsetToSourceOffset(publishedUntil - start) == offset;
        unpublished.add((
          start: atPrefix
              ? publishedUntil
              : start + clip.sourceOffsetToPlaybackOffset(offset),
          end: start + clip.sourceOffsetToPlaybackOffset(gap.end - source),
        ));
      }
    }
    // An encoder can pad the last frame. Extend only a posted interval
    // that reaches the actual timeline end. A real short gap stays unposted.
    final paddedEnd =
        renderedDuration != null &&
            renderedDuration > end &&
            renderedDuration - end <= VideoEditorConstants.keyframeTolerance
        ? renderedDuration
        : end;
    return [
      for (final gap in _gaps(Duration.zero, end, unpublished))
        VideoSeriesPartWindow(
          start: gap.start,
          end: gap.end == end ? paddedEnd : gap.end,
        ),
    ];
  }

  /// Retain the exact cut on an unchanged render (speed conversions can
  /// round). A real zero means the edit starts with unpublished frames.
  Duration? prefixAfterEdit({
    required Duration? until,
    required List<DivineVideoClip> original,
    required List<DivineVideoClip> edited,
  }) {
    if (until == null || original.isEmpty) return until;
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

    final first = publishedWindows(edited).firstOrNull;
    return first != null && first.start == Duration.zero
        ? first.end
        : Duration.zero;
  }
}

/// Uncovered intervals from [start] up to (but excluding) [end].
Iterable<_Span> _gaps(Duration start, Duration end, List<_Span> spans) sync* {
  var cursor = start;
  for (final span in [...spans]..sort((a, b) => a.start.compareTo(b.start))) {
    if (span.start >= end) break;
    if (span.end <= cursor) continue;
    if (span.start > cursor) yield (start: cursor, end: span.start);
    cursor = span.end;
  }
  if (cursor < end) yield (start: cursor, end: end);
}

/// Overlapping transitions introduce the incoming clip before its neighbour
/// ends. The loop overlap moves the first clip's head to the loop point.
Iterable<(DivineVideoClip, Duration, Duration)> _clipSpans(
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

  final wrap = overlap(clips.last);
  var start = -wrap;
  for (final clip in clips) {
    final end = start + clip.playbackDuration;
    yield (clip, start, end);
    start = end - overlap(clip);
  }
  if (wrap > Duration.zero) {
    yield (clips.first, start, start + wrap);
  }
}
