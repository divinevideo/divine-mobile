part of 'series_discovery_cubit.dart';

/// Whether Explore's Series tab has its series.
enum SeriesDiscoveryStatus {
  /// Nothing asked for yet.
  initial,

  /// The first page is on its way and nothing is shown yet.
  loading,

  /// At least the first page arrived; it may hold no series.
  success,

  /// The first page could not be read.
  failure,
}

/// State of [SeriesDiscoveryCubit].
class SeriesDiscoveryState extends Equatable {
  /// Creates a [SeriesDiscoveryState].
  const SeriesDiscoveryState({
    this.status = SeriesDiscoveryStatus.initial,
    this.pages = const [],
    this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.watchedVideoIds = const {},
  });

  /// Whether the first page arrived, failed, or is still on its way.
  final SeriesDiscoveryStatus status;

  /// The series of each page read so far, in page order.
  final List<List<DiscoveredSeries>> pages;

  /// The cursor of the page after the last one read, or null when it was
  /// the last.
  final String? nextCursor;

  /// Whether the next page is on its way.
  final bool isLoadingMore;

  /// Whether the last attempt at the next page failed, which stops the tab
  /// from asking again until the viewer does.
  final bool loadMoreFailed;

  /// The episodes on the pages read so far that the viewer has watched.
  final Set<String> watchedVideoIds;

  /// Whether a page follows the last one read.
  bool get hasMore => nextCursor != null;

  /// The series of every page read, each once, in the order they came.
  ///
  /// Pages are read by offset, so when a series moves up between two reads,
  /// the series it pushes down comes back on the next page; it keeps its
  /// first place.
  List<DiscoveredSeries> get series {
    final seen = <String>{};
    return [
      for (final page in pages)
        for (final found in page)
          if (seen.add(found.list.authorScopedId)) found,
    ];
  }

  /// The number of the first episode of [found] the viewer has not watched,
  /// or null when they watched every episode it previews.
  int? nextEpisodeNumberOf(DiscoveredSeries found) {
    for (final episode in found.episodes) {
      if (!watchedVideoIds.contains(episode.videoId)) return episode.number;
    }
    return null;
  }

  /// Returns a copy with the given fields replaced.
  SeriesDiscoveryState copyWith({
    SeriesDiscoveryStatus? status,
    List<List<DiscoveredSeries>>? pages,
    String? Function()? nextCursor,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    Set<String>? watchedVideoIds,
  }) => SeriesDiscoveryState(
    status: status ?? this.status,
    pages: pages ?? this.pages,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    watchedVideoIds: watchedVideoIds ?? this.watchedVideoIds,
  );

  @override
  List<Object?> get props => [
    status,
    pages,
    nextCursor,
    isLoadingMore,
    loadMoreFailed,
    watchedVideoIds,
  ];
}
