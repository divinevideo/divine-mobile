// ABOUTME: State for picking the series a new post goes out in: the creator's
// ABOUTME: own series, and the pick made on the sheet before it is confirmed.

import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:openvine/models/video_series_selection.dart';

/// Whether the creator's series can be offered.
enum VideoSeriesPickerStatus {
  /// The account's lists are followed, and
  /// [VideoSeriesPickerState.series] lists the creator's series among them:
  /// none while they load, or if they failed to load.
  ready,

  /// No account or list service, so no series can be offered.
  unavailable,
}

/// Which page of the series sheet is showing.
enum VideoSeriesPickerPage {
  /// The creator's series, to pick one of them.
  series,

  /// The form that names a new series.
  newSeries,
}

/// The creator's series, and the pick the sheet holds until it is confirmed.
class VideoSeriesPickerState extends Equatable {
  const VideoSeriesPickerState({
    required this.status,
    this.series = const [],
    this.pick,
    this.page = VideoSeriesPickerPage.series,
    this.isScheduled = false,
  });

  final VideoSeriesPickerStatus status;

  /// The creator's own public series, the most recently changed first.
  final List<CuratedList> series;

  /// What the sheet has picked; null picks no series.
  final VideoSeriesSelection? pick;

  /// The page the sheet shows.
  final VideoSeriesPickerPage page;

  /// Whether the post the sheet is open for has a post time. Which episode it
  /// becomes is only known once it goes live, so the sheet names no number.
  final bool isScheduled;

  /// The listed series at [coordinate] (`30005:<pubkey>:<d-tag>`), or null.
  CuratedList? seriesAt(String coordinate) =>
      series.firstWhereOrNull((list) => coordinateOf(list) == coordinate);

  /// The name and episode number a post into [selection] would get, or null
  /// for no series. The name is null for a series whose name is not known.
  /// For a series not listed, the episode is 1 and the name is the one it was
  /// chosen by.
  ({String? name, int episode})? postAs(VideoSeriesSelection? selection) =>
      switch (selection) {
        null => null,
        NewVideoSeries(:final name) => (name: name, episode: 1),
        ExistingVideoSeries(:final coordinate, :final name) => switch (seriesAt(
          coordinate,
        )) {
          final list? => (name: list.name, episode: nextEpisodeIn(list)),
          null => (name: name, episode: 1),
        },
      };

  /// The address of [list], which is a series by its own author.
  static String coordinateOf(CuratedList list) =>
      '30005:${list.pubkey}:${list.id}';

  /// The episode number the next video posted into [list] becomes.
  static int nextEpisodeIn(CuratedList list) => list.seriesEpisodes.length + 1;

  VideoSeriesPickerState copyWith({
    VideoSeriesPickerStatus? status,
    List<CuratedList>? series,
    VideoSeriesSelection? pick,
    bool clearPick = false,
    VideoSeriesPickerPage? page,
    bool? isScheduled,
  }) => VideoSeriesPickerState(
    status: status ?? this.status,
    series: series ?? this.series,
    pick: clearPick ? null : (pick ?? this.pick),
    page: page ?? this.page,
    isScheduled: isScheduled ?? this.isScheduled,
  );

  @override
  List<Object?> get props => [status, series, pick, page, isScheduled];
}
