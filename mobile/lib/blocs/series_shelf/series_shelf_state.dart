part of 'series_shelf_cubit.dart';

/// Where reading a creator's series stands.
enum SeriesShelfStatus {
  /// Not read yet.
  initial,

  /// Being read.
  loading,

  /// Read; the creator may have none.
  loaded,

  /// Could not be read.
  failure,
}

/// One series on the shelf and how far the viewer got in it.
class SeriesShelfSeries extends Equatable {
  /// Creates a [SeriesShelfSeries].
  const SeriesShelfSeries({
    required this.list,
    this.furthestWatchedEpisode,
    this.coverEpisode,
  });

  /// The series.
  final CuratedList list;

  /// The number of the furthest episode the viewer watched, counting from 1
  /// in the series' order, or null when they watched none or the episodes
  /// have not been read yet.
  final int? furthestWatchedEpisode;

  /// The episode that covers the series, once the episodes are read: the one
  /// its creator chose, else the first one.
  final VideoEvent? coverEpisode;

  /// How many episodes the series has, in its own order.
  int get episodeCount => list.seriesEpisodes.length;

  /// How far along the series the viewer is, from 0 to 1, or null when they
  /// watched no episode.
  double? get progress {
    final furthest = furthestWatchedEpisode;
    if (furthest == null || episodeCount == 0) return null;
    return (furthest / episodeCount).clamp(0, 1).toDouble();
  }

  @override
  List<Object?> get props => [
    list,
    furthestWatchedEpisode,
    coverEpisode,
  ];
}

/// The series shelf on a creator's profile.
class SeriesShelfState extends Equatable {
  /// Creates a [SeriesShelfState].
  const SeriesShelfState({
    this.status = SeriesShelfStatus.initial,
    this.series = const [],
    this.episodes,
  });

  /// Where reading the creator's series stands.
  final SeriesShelfStatus status;

  /// The creator's series, the one changed most recently first.
  final List<SeriesShelfSeries> series;

  /// Every episode of [series] that could be read, or null until they are.
  final List<VideoEvent>? episodes;

  /// Creates a copy with the given fields replaced.
  SeriesShelfState copyWith({
    SeriesShelfStatus? status,
    List<SeriesShelfSeries>? series,
    List<VideoEvent>? episodes,
  }) => SeriesShelfState(
    status: status ?? this.status,
    series: series ?? this.series,
    episodes: episodes ?? this.episodes,
  );

  @override
  List<Object?> get props => [status, series, episodes];
}
