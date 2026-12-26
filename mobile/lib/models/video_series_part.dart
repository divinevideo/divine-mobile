import 'package:equatable/equatable.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';

/// The id of the draft that publishes part [index] of the series draft
/// [seriesId].
String seriesPartDraftId(String seriesId, int index) =>
    '${seriesId}_part${index + 1}';

/// Whether [id] belongs to an internal upload cut from [seriesId].
bool isSeriesPartDraftId(String id, String? seriesId) {
  if (seriesId == null) return false;
  final prefix = '${seriesId}_part';
  return id.startsWith(prefix) &&
      int.tryParse(id.substring(prefix.length)) != null;
}

/// Where one part of a 60s recording sits in the rendered video.
///
/// A 60s recording is posted as a series: one video per part, each at most
/// [VideoEditorConstants.maxDuration] long, see [videoSeriesPartWindows].
class VideoSeriesPartWindow extends Equatable {
  /// Creates the window from [start] to [end] of the rendered video.
  const VideoSeriesPartWindow({required this.start, required this.end});

  /// Where the part starts in the rendered video.
  final Duration start;

  /// Where the part ends in the rendered video.
  final Duration end;

  /// How long the part plays.
  Duration get duration => end - start;

  /// The frame the part shows as its cover until the user picks one.
  Duration get defaultCoverTimestamp {
    final timestamp = start + VideoEditorConstants.defaultThumbnailExtractTime;
    return timestamp < end ? timestamp : start;
  }

  /// [timestamp] moved inside this part, as a cover must be.
  Duration clamp(Duration timestamp) {
    if (timestamp < start) return start;
    if (timestamp >= end) return end - const Duration(milliseconds: 1);
    return timestamp;
  }

  @override
  List<Object?> get props => [start, end];
}

/// Cuts a rendered video of [total] length into the parts it is posted as.
///
/// [cuts] are where the user cut the video, as positions in it. Without
/// them the video is cut every [VideoEditorConstants.seriesPartDuration].
/// Either way no part runs longer than [VideoEditorConstants.maxDuration] or
/// shorter than [VideoEditorConstants.seriesMinPartDuration]:
///
/// - a cut outside the video, or too close to the start, the end or the cut
///   before it, is dropped;
/// - a stretch longer than one post is cut every
///   [VideoEditorConstants.seriesPartDuration] after its start, its last
///   part taking the rest;
/// - a last sliver of such a stretch that would be too short shares the time
///   of the part before it, half each.
List<VideoSeriesPartWindow> videoSeriesPartWindows(
  Duration total, {
  List<Duration> cuts = const [],
}) {
  if (total <= Duration.zero) return const [];
  final boundaries = [
    Duration.zero,
    ..._keptCuts(total, cuts),
    total,
  ];
  return [
    for (var i = 0; i + 1 < boundaries.length; i++)
      ..._stretchWindows(boundaries[i], boundaries[i + 1]),
  ];
}

/// The parts of a video of [total] length still to post once the parts before
/// [publishedUntil] are out: [videoSeriesPartWindows] of the rest of the
/// video, cut where [cuts] cut it after [publishedUntil].
///
/// The parts already out stay as they were posted, wherever the cuts moved
/// since.
List<VideoSeriesPartWindow> videoSeriesPartWindowsAfter(
  Duration total, {
  required Duration publishedUntil,
  List<Duration> cuts = const [],
}) => [
  for (final window in videoSeriesPartWindows(
    total - publishedUntil,
    cuts: [
      for (final cut in cuts)
        if (cut > publishedUntil) cut - publishedUntil,
    ],
  ))
    VideoSeriesPartWindow(
      start: window.start + publishedUntil,
      end: window.end + publishedUntil,
    ),
];

/// [windows] moved to end at [renderEnd], or null when not every part can stay
/// between [VideoEditorConstants.seriesMinPartDuration] and
/// [VideoEditorConstants.maxDuration] long.
///
/// Every cut stays where it is unless a part beside it would leave that range.
/// Parts that only fall below the minimum because a complete render ends early
/// share its length instead: dropping one would drop the text written for it.
List<VideoSeriesPartWindow>? _windowsEndingAt(
  Duration renderEnd,
  List<VideoSeriesPartWindow> windows,
) {
  const max = VideoEditorConstants.maxDuration;
  if (windows.isEmpty) return null;
  var start = windows.first.start;
  // An encoder can pad the last frame. Parts that are all as long as a post
  // may drop it, as covering it would take an episode of its own.
  final longest = start + max * windows.length;
  final isPadded =
      renderEnd > longest &&
      renderEnd - longest <= VideoEditorConstants.keyframeTolerance;
  final end = isPadded ? longest : renderEnd;
  final length = end - start;
  if (length <= Duration.zero || length > max * windows.length) return null;
  var min = VideoEditorConstants.seriesMinPartDuration;
  if (length < min * windows.length) {
    if (_missesFootage(windows.last, end)) return null;
    min = length ~/ windows.length;
  }
  final moved = <VideoSeriesPartWindow>[];
  for (final (index, window) in windows.indexed) {
    final after = windows.length - 1 - index;
    final earliest = _later(start + min, end - max * after);
    final latest = _earlier(start + max, end - min * after);
    final partEnd = _earlier(_later(window.end, earliest), latest);
    moved.add(VideoSeriesPartWindow(start: start, end: partEnd));
    start = partEnd;
  }
  return moved;
}

/// Whether a render that ends at [end] lacks enough of the planned [part] to
/// be incomplete.
///
/// A complete render can end early: the encoder rounds the last frame down,
/// and on Android each clip normalized to a shared resolution can lose the
/// sound that outlasts its picture. Rendering again gives the same length, so
/// only a shortfall long enough to be an episode counts.
bool _missesFootage(VideoSeriesPartWindow part, Duration end) =>
    part.end - end >= VideoEditorConstants.seriesMinPartDuration;

/// The windows still to publish, with the indices used for episode details.
///
/// An episode waiting for series membership is already posted. It has no
/// editable window, even though it has not joined the series yet.
class VideoSeriesPartPlan extends Equatable {
  const VideoSeriesPartPlan({required this.windows, this.firstIndex = 0});

  /// Plans the parts on a timeline of [total] length and fits them to its
  /// render of [renderedDuration].
  ///
  /// A render rarely ends exactly where its timeline does. Planning on its
  /// length could add or drop a part, and the text the user wrote for one part
  /// would then go out with other footage, or not at all.
  factory VideoSeriesPartPlan.remaining({
    required Duration total,
    required List<Duration> cuts,
    required int published,
    required Duration? publishedUntil,
    Duration? renderedDuration,
    List<VideoSeriesPartWindow> publishedWindows = const [],
  }) {
    final end = renderedDuration ?? total;
    List<VideoSeriesPartWindow> windowsAfter(Duration start) {
      final planned = videoSeriesPartWindowsAfter(
        total,
        publishedUntil: start,
        cuts: cuts,
      );
      // With the whole timeline out, only a padded last frame can be left.
      if (planned.isEmpty &&
          end - start <= VideoEditorConstants.keyframeTolerance) {
        return const [];
      }
      return _windowsEndingAt(end, planned) ??
          videoSeriesPartWindowsAfter(end, publishedUntil: start, cuts: cuts);
    }

    if (published == 0 || publishedUntil == null) {
      return VideoSeriesPartPlan(
        firstIndex: published,
        windows: windowsAfter(Duration.zero).skip(published).toList(),
      );
    }

    // A reordered clip may interrupt the remaining footage. Cut each gap
    // independently so a custom cut cannot pull posted frames into it.
    final windows = <VideoSeriesPartWindow>[];
    var cursor = publishedUntil;
    for (final posted in publishedWindows) {
      if (posted.start >= end) break;
      if (posted.start > cursor) {
        windows.addAll(
          videoSeriesPartWindowsAfter(
            posted.start,
            publishedUntil: cursor,
            cuts: cuts,
          ),
        );
      }
      cursor = _later(cursor, posted.end);
    }
    windows.addAll(windowsAfter(cursor));
    return VideoSeriesPartPlan(firstIndex: published, windows: windows);
  }

  final List<VideoSeriesPartWindow> windows;
  final int firstIndex;

  int get count => firstIndex + windows.length;

  @override
  List<Object?> get props => [firstIndex, windows];

  /// Whether this render plan omits unposted footage from [timeline].
  /// An empty plan must still account for gaps inside the render, even if
  /// they are very short.
  bool missesFootage(VideoSeriesPartPlan timeline, Duration renderedDuration) =>
      timeline.windows.any(
        (part) =>
            (windows.isEmpty && part.start < renderedDuration) ||
            _missesFootage(part, renderedDuration),
      );

  /// Whether this render plan holds a sliver that a trim or reorder left on
  /// [timeline]. A part that is long enough there and only a little shorter in
  /// the render is none.
  bool hasSliver(VideoSeriesPartPlan timeline) {
    const min = VideoEditorConstants.seriesMinPartDuration;
    return windows.indexed.any((entry) {
      final (index, part) = entry;
      return part.duration < min &&
          (index >= timeline.windows.length ||
              timeline.windows[index].duration < min);
    });
  }

  /// Each episode has its own text and shares the canonical outbound tags.
  /// Ignore details for already published episodes and removed windows.
  bool exceedsMetadataLimit({
    required String title,
    required String description,
    required Map<int, VideoSeriesPartDetails> parts,
    required Iterable<String> tags,
  }) {
    for (var index = firstIndex; index < count; index++) {
      final part = parts[index];
      if (exceedsMetadataByteLimit(
        title: index == 0 ? title : part?.title ?? '',
        description: index == 0 ? description : part?.description ?? '',
        tags: tags,
      )) {
        return true;
      }
    }
    return false;
  }

  Iterable<(int, VideoSeriesPartWindow)> get indexed sync* {
    for (final (offset, window) in windows.indexed) {
      yield (firstIndex + offset, window);
    }
  }

  /// Open the first remaining episode on entry or if a shorter render
  /// dropped the selected episode.
  int openIndex(int selected) =>
      selected >= firstIndex && selected < count ? selected : firstIndex;
}

/// Where the parts of a video of [total] length start, after the first:
/// the cuts [videoSeriesPartWindows] makes from [cuts].
List<Duration> videoSeriesCuts(
  Duration total, {
  List<Duration> cuts = const [],
}) => [
  for (final window in videoSeriesPartWindows(total, cuts: cuts).skip(1))
    window.start,
];

/// [cuts] with cut [index] moved towards [position] in a video of [total]
/// length.
///
/// The parts beside the cut stay between
/// [VideoEditorConstants.seriesMinPartDuration] and
/// [VideoEditorConstants.maxDuration]. A part that would grow longer than
/// one post pushes the cuts beyond it along, as far as the parts at the end
/// or the start of the video still fit; the cut stops there, and where the
/// part it shortens would get too short.
///
/// [cuts] are the cuts as [videoSeriesCuts] returns them.
List<Duration> videoSeriesCutsWithMoved(
  List<Duration> cuts,
  int index,
  Duration position,
  Duration total,
) {
  const min = VideoEditorConstants.seriesMinPartDuration;
  const max = VideoEditorConstants.maxDuration;
  final previous = index > 0 ? cuts[index - 1] : Duration.zero;
  final next = index + 1 < cuts.length ? cuts[index + 1] : total;
  // Every part after the cut at most one post long, or every part before.
  final lowest = _later(previous + min, total - max * (cuts.length - index));
  final highest = _earlier(next - min, max * (index + 1));
  // Cuts are stored in whole milliseconds. Round the feasible bounds
  // inward so a fractional render length cannot add an extra episode.
  final lowestMs =
      (lowest.inMicroseconds + Duration.microsecondsPerMillisecond - 1) ~/
      Duration.microsecondsPerMillisecond;
  final highestMs = highest.inMilliseconds;
  if (highestMs < lowestMs) return cuts;

  final moved = [...cuts];
  moved[index] = Duration(
    milliseconds: position.inMilliseconds.clamp(lowestMs, highestMs),
  );
  for (var i = index + 1; i < moved.length; i++) {
    moved[i] = _earlier(moved[i], moved[i - 1] + max);
  }
  for (var i = index - 1; i >= 0; i--) {
    moved[i] = _later(moved[i], moved[i + 1] - max);
  }
  return moved;
}

/// [cuts] with a new cut at [position], or null when the part it falls in
/// cannot be cut there: one side would be shorter than
/// [VideoEditorConstants.seriesMinPartDuration].
List<Duration>? videoSeriesCutsWithAdded(
  List<Duration> cuts,
  Duration position,
  Duration total,
) {
  final cut = _wholeMilliseconds(position);
  final previous = cuts.lastWhere((c) => c < cut, orElse: () => Duration.zero);
  final next = cuts.firstWhere((c) => c > cut, orElse: () => total);
  const min = VideoEditorConstants.seriesMinPartDuration;
  if (cut - previous < min || next - cut < min) return null;
  return [...cuts, cut]..sort();
}

/// [cuts] without cut [index], or null when the joined part would run
/// longer than one post.
List<Duration>? videoSeriesCutsWithRemoved(
  List<Duration> cuts,
  int index,
  Duration total,
) {
  final previous = index > 0 ? cuts[index - 1] : Duration.zero;
  final next = index + 1 < cuts.length ? cuts[index + 1] : total;
  if (next - previous > VideoEditorConstants.maxDuration) return null;
  return [...cuts]..removeAt(index);
}

/// The index of the cut in [cuts] within [tolerance] of [position], or null.
int? videoSeriesCutIndexAt(
  List<Duration> cuts,
  Duration position, {
  Duration tolerance = const Duration(milliseconds: 100),
}) {
  for (var i = 0; i < cuts.length; i++) {
    if ((cuts[i] - position).abs() <= tolerance) return i;
  }
  return null;
}

/// The cuts of [cuts] that [videoSeriesPartWindows] keeps, in order.
List<Duration> _keptCuts(Duration total, List<Duration> cuts) {
  const min = VideoEditorConstants.seriesMinPartDuration;
  final kept = <Duration>[];
  for (final cut in [...cuts]..sort()) {
    final previous = kept.isEmpty ? Duration.zero : kept.last;
    if (cut - previous < min || total - cut < min) continue;
    kept.add(cut);
  }
  return kept;
}

/// The parts of the stretch from [start] to [end] between two cuts.
List<VideoSeriesPartWindow> _stretchWindows(Duration start, Duration end) {
  const max = VideoEditorConstants.maxDuration;
  const step = VideoEditorConstants.seriesPartDuration;
  const min = VideoEditorConstants.seriesMinPartDuration;
  final windows = <VideoSeriesPartWindow>[];
  var partStart = start;
  while (end - partStart > max) {
    final rest = end - partStart;
    if (rest - step < min) {
      // The last part would be a sliver: the two share the time instead.
      final half = _wholeMilliseconds(rest ~/ 2);
      windows.add(
        VideoSeriesPartWindow(start: partStart, end: partStart + half),
      );
      partStart += half;
      break;
    }
    windows.add(
      VideoSeriesPartWindow(start: partStart, end: partStart + step),
    );
    partStart += step;
  }
  windows.add(VideoSeriesPartWindow(start: partStart, end: end));
  return windows;
}

Duration _wholeMilliseconds(Duration duration) =>
    Duration(milliseconds: duration.inMilliseconds);

Duration _later(Duration a, Duration b) => a > b ? a : b;

Duration _earlier(Duration a, Duration b) => a < b ? a : b;

/// What the user wrote and picked for one part of a series.
///
/// The first part is the post itself, so its title, description and cover
/// live on the editor state like any post's. Only later parts carry one of
/// these, and a part posts with exactly its own title and description, empty
/// ones included.
class VideoSeriesPartDetails extends Equatable {
  /// Creates the details of a part.
  const VideoSeriesPartDetails({
    this.title = '',
    this.description = '',
    this.coverTimestamp,
  });

  /// Reads details written by [toJson].
  factory VideoSeriesPartDetails.fromJson(Map<String, dynamic> json) {
    final coverMs = json['coverTimestampMs'];
    return VideoSeriesPartDetails(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      coverTimestamp: coverMs is int ? Duration(milliseconds: coverMs) : null,
    );
  }

  /// The part's own title, empty when it has none.
  final String title;

  /// The part's own description, empty when it has none.
  final String description;

  /// The picked cover, as a position in the whole rendered video. Null shows
  /// the part's [VideoSeriesPartWindow.defaultCoverTimestamp].
  final Duration? coverTimestamp;

  /// Whether the user has set nothing for this part.
  bool get isEmpty =>
      title.isEmpty && description.isEmpty && coverTimestamp == null;

  /// Returns a copy with the given fields replaced.
  VideoSeriesPartDetails copyWith({
    String? title,
    String? description,
    Duration? coverTimestamp,
  }) => VideoSeriesPartDetails(
    title: title ?? this.title,
    description: description ?? this.description,
    coverTimestamp: coverTimestamp ?? this.coverTimestamp,
  );

  /// The details as stored in a draft.
  Map<String, dynamic> toJson() => {
    if (title.isNotEmpty) 'title': title,
    if (description.isNotEmpty) 'description': description,
    if (coverTimestamp != null)
      'coverTimestampMs': coverTimestamp!.inMilliseconds,
  };

  @override
  List<Object?> get props => [title, description, coverTimestamp];
}

/// Reads the per-part details a draft stores, keyed by part index.
///
/// Entries without a valid index after the first part are dropped.
Map<int, VideoSeriesPartDetails> videoSeriesPartsFromJson(Object? json) {
  if (json is! List) return const {};
  return {
    for (final entry in json)
      if (entry is Map<String, dynamic>)
        if (entry['index'] case final int index when index > 0)
          index: VideoSeriesPartDetails.fromJson(entry),
  };
}

/// The per-part details as a draft stores them, empty parts left out.
List<Map<String, dynamic>> videoSeriesPartsToJson(
  Map<int, VideoSeriesPartDetails> parts,
) => [
  for (final MapEntry(key: index, value: details) in parts.entries)
    if (!details.isEmpty) {'index': index, ...details.toJson()},
];
