part of 'series_episode_picker_cubit.dart';

/// Where adding published videos to a series currently is.
enum SeriesEpisodePickerStatus {
  /// The creator is picking videos.
  selecting,

  /// The picked videos are being added. The selection is frozen.
  adding,

  /// Every picked video was added.
  success,

  /// At least one picked video was not added; those stay picked.
  failure,
}

/// State of [SeriesEpisodePickerCubit].
class SeriesEpisodePickerState extends Equatable {
  const SeriesEpisodePickerState({
    this.status = SeriesEpisodePickerStatus.selecting,
    this.selected = const [],
    this.addedCount = 0,
    this.seriesHoldsEpisodes = false,
  });

  final SeriesEpisodePickerStatus status;

  /// The picked videos, in the order they were picked, which is the order
  /// they are added in.
  final List<VideoEvent> selected;

  /// Videos added since the screen opened, over every attempt.
  final int addedCount;

  /// Whether the series now holds at least one of the videos added since the
  /// screen opened. A move whose old series could not be cleaned up stays
  /// picked for retry and is not counted in [addedCount], yet is in this
  /// series already.
  final bool seriesHoldsEpisodes;

  /// Addresses keep selection stable when a video receives a new event id.
  Set<String> get selectedCoordinates => {
    for (final video in selected) ?video.addressableId,
  };

  SeriesEpisodePickerState copyWith({
    SeriesEpisodePickerStatus? status,
    List<VideoEvent>? selected,
    int? addedCount,
    bool? seriesHoldsEpisodes,
  }) => SeriesEpisodePickerState(
    status: status ?? this.status,
    selected: selected ?? this.selected,
    addedCount: addedCount ?? this.addedCount,
    seriesHoldsEpisodes: seriesHoldsEpisodes ?? this.seriesHoldsEpisodes,
  );

  @override
  List<Object?> get props => [
    status,
    selected,
    addedCount,
    seriesHoldsEpisodes,
  ];
}
