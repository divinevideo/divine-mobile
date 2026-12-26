import 'package:equatable/equatable.dart';
import 'package:models/models.dart';

/// The order series discovery returns series in.
enum SeriesDiscoveryOrder {
  /// The most recently updated series first: the newest revision of its
  /// list, which any edit to the series makes, not only a new episode.
  newest,

  /// The series whose own episodes were watched the most this week first.
  popular,
}

/// One episode a discovered series previews: its video, title and cover.
class DiscoveredSeriesEpisode extends Equatable {
  /// Creates a [DiscoveredSeriesEpisode].
  const DiscoveredSeriesEpisode({
    required this.number,
    required this.videoId,
    this.title = '',
    this.thumbnailUrl,
  });

  /// The episode's place among the episodes the list index previews,
  /// counting from 1.
  final int number;

  /// The event id of the episode's video.
  final String videoId;

  /// The episode's title, empty when it has none.
  final String title;

  /// The episode's cover, or null when it has none.
  final String? thumbnailUrl;

  @override
  List<Object?> get props => [number, videoId, title, thumbnailUrl];
}

/// One public video series found by series discovery.
///
/// A series first arrives as a summary from FunnelCake's list index: [list]
/// carries its owner, `d` tag, name and description, but none of its video
/// references. Once the series is read from its own event it is
/// [isComplete], and [list] is the whole list.
class DiscoveredSeries extends Equatable {
  /// A series as the list index summarizes it.
  const DiscoveredSeries({
    required this.list,
    required this.episodeCount,
    required this.episodes,
  }) : isComplete = false;

  const DiscoveredSeries._complete({
    required this.list,
    required this.episodeCount,
    required this.episodes,
  }) : isComplete = true;

  /// The series. Without [isComplete] it has no video references.
  final CuratedList list;

  /// How many episodes the series has.
  ///
  /// The index counts every item of the list, so a summary of a series that
  /// also holds other creators' videos counts those too.
  final int episodeCount;

  /// The series' leading episodes, in order, as the index previews them.
  final List<DiscoveredSeriesEpisode> episodes;

  /// Whether [list] is the whole list, read from its own event.
  final bool isComplete;

  /// This series completed from [completeList], its newest revision.
  DiscoveredSeries completedWith(CuratedList completeList) =>
      DiscoveredSeries._complete(
        list: completeList,
        episodeCount: completeList.seriesEpisodes.length,
        episodes: episodes,
      );

  /// Where the list's episode with [episode]'s number sits among its items,
  /// which is what the series player opens at, or null while the series is
  /// not [isComplete] or when the list has no episode with that number.
  int? listPositionOf(DiscoveredSeriesEpisode episode) {
    if (!isComplete) return null;
    final index = episode.number - 1;
    final references = list.seriesEpisodes;
    if (index < 0 || index >= references.length) return null;
    // An episode reference is one of the list's own, so it is always found.
    return list.videoEventIds.indexOf(references[index]);
  }

  @override
  List<Object?> get props => [list, episodeCount, episodes, isComplete];
}

/// One page of series discovery.
class SeriesDiscoveryPage extends Equatable {
  /// Creates a [SeriesDiscoveryPage].
  const SeriesDiscoveryPage({required this.series, this.nextCursor});

  /// The series on this page, the most recently updated first.
  final List<DiscoveredSeries> series;

  /// The cursor of the next page, or null when this page is the last.
  final String? nextCursor;

  /// Whether a page follows this one.
  bool get hasMore => nextCursor != null;

  @override
  List<Object?> get props => [series, nextCursor];
}
