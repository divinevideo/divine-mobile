import 'package:equatable/equatable.dart';
import 'package:openvine/constants/video_editor_constants.dart';

/// Where one part of a 60s recording sits in the rendered video.
///
/// A 60s recording is posted as a series: one video per part, each at most
/// [VideoEditorConstants.maxDuration] long.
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
/// Each part is [partLength] long except the last. A last part shorter than
/// [VideoEditorConstants.seriesMinPartDuration] joins the part before it: a
/// sliver that short plays as a glitch, and the joined part still plays
/// whole in the feed.
List<VideoSeriesPartWindow> videoSeriesPartWindows(
  Duration total, {
  Duration partLength = VideoEditorConstants.maxDuration,
}) {
  if (total <= Duration.zero || partLength <= Duration.zero) return const [];
  final windows = <VideoSeriesPartWindow>[];
  var start = Duration.zero;
  while (start < total) {
    final end = start + partLength;
    final remainder = total - end;
    if (remainder <= VideoEditorConstants.seriesMinPartDuration) {
      windows.add(VideoSeriesPartWindow(start: start, end: total));
      break;
    }
    windows.add(VideoSeriesPartWindow(start: start, end: end));
    start = end;
  }
  return windows;
}

/// What the user wrote and picked for one part of a series.
///
/// The first part is the post itself, so its title, description and cover
/// live on the editor state like any post's. Only later parts carry one of
/// these, and an empty title or description falls back to the first part's.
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

  /// The part's own title, or empty to use the first part's.
  final String title;

  /// The part's own description, or empty to use the first part's.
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
