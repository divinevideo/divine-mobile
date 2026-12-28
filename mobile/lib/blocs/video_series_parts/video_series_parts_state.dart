part of 'video_series_parts_cubit.dart';

/// The cover preview of one part, extracted from the rendered video.
class VideoSeriesPartCover extends Equatable {
  /// Creates a cover preview of the frame at [timestamp] in [videoPath].
  const VideoSeriesPartCover({
    required this.videoPath,
    required this.timestamp,
    this.bytes,
  });

  /// The rendered video the frame comes from.
  final String videoPath;

  /// Where the frame sits in the rendered video.
  final Duration timestamp;

  /// The encoded frame, or null while it is being extracted or when the
  /// extraction failed.
  final Uint8List? bytes;

  /// Whether this preview is for the frame at [timestamp] of [videoPath].
  /// [bytes] tells whether that frame is there.
  bool shows(String videoPath, Duration timestamp) =>
      this.videoPath == videoPath && this.timestamp == timestamp;

  @override
  List<Object?> get props => [videoPath, timestamp, bytes];
}

/// Which part of a 60s recording the metadata screen edits, and the cover
/// previews of the parts after the first.
class VideoSeriesPartsState extends Equatable {
  /// Creates the state.
  const VideoSeriesPartsState({this.activeIndex = 0, this.covers = const {}});

  /// The part the form and cover preview edit, counted from zero.
  final int activeIndex;

  /// Cover previews of the parts after the first, keyed by part index.
  final Map<int, VideoSeriesPartCover> covers;

  /// Returns a copy with the given fields replaced.
  VideoSeriesPartsState copyWith({
    int? activeIndex,
    Map<int, VideoSeriesPartCover>? covers,
  }) => VideoSeriesPartsState(
    activeIndex: activeIndex ?? this.activeIndex,
    covers: covers ?? this.covers,
  );

  @override
  List<Object?> get props => [activeIndex, covers];
}
