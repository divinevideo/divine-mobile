part of 'watch_history_cubit.dart';

/// Loading status of the watch history.
enum WatchHistoryStatus {
  /// The first videos are loading and nothing is on screen yet.
  loading,

  /// The first videos settled; an empty history settles here too.
  loaded,

  /// The first videos could not be loaded.
  failure,
}

/// State for the [WatchHistoryCubit].
class WatchHistoryState extends Equatable {
  /// Creates a watch history state.
  const WatchHistoryState({
    this.status = WatchHistoryStatus.loading,
    this.videos = const [],
    this.videoIds = const [],
    this.nextOffset = 0,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.loadFailures = 0,
    this.clearFailures = 0,
  });

  /// Loading status of the first videos.
  final WatchHistoryStatus status;

  /// Videos loaded so far, the most recently watched first.
  final List<VideoEvent> videos;

  /// Every watched video's ID as of the last load, most recent first.
  final List<String> videoIds;

  /// How many of [videoIds] were asked for so far. Can be more than the
  /// number of [videos], because some no longer exist or are filtered out.
  final int nextOffset;

  /// Whether the history is loading again while [videos] stay on screen.
  final bool isRefreshing;

  /// Whether further videos are loading.
  final bool isLoadingMore;

  /// Increments each time a refresh or further videos fail to load.
  final int loadFailures;

  /// Increments each time clearing the history fails.
  final int clearFailures;

  /// Whether there are further videos to load.
  bool get hasMore => nextOffset < videoIds.length;

  /// Whether there is any history to clear, loadable or not.
  bool get canClear => videoIds.isNotEmpty;

  /// Returns a copy with the given fields replaced.
  WatchHistoryState copyWith({
    WatchHistoryStatus? status,
    List<VideoEvent>? videos,
    List<String>? videoIds,
    int? nextOffset,
    bool? isRefreshing,
    bool? isLoadingMore,
    int? loadFailures,
    int? clearFailures,
  }) {
    return WatchHistoryState(
      status: status ?? this.status,
      videos: videos ?? this.videos,
      videoIds: videoIds ?? this.videoIds,
      nextOffset: nextOffset ?? this.nextOffset,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadFailures: loadFailures ?? this.loadFailures,
      clearFailures: clearFailures ?? this.clearFailures,
    );
  }

  @override
  List<Object?> get props => [
    status,
    videos,
    videoIds,
    nextOffset,
    isRefreshing,
    isLoadingMore,
    loadFailures,
    clearFailures,
  ];
}
