// ABOUTME: Loads Explore's Series tab: every creator's public series, page by
// ABOUTME: page, with which of their episodes the viewer has watched.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart'
    show LastSeenLookup;

part 'series_discovery_state.dart';

/// Loads the public series of every creator for Explore's Series tab.
///
/// Each page shows as soon as the list index answers, and again once its
/// series are read from their own events. Which episodes the viewer watched
/// comes from [LastSeenLookup]; call [refreshProgress] when they come back
/// from watching.
class SeriesDiscoveryCubit extends Cubit<SeriesDiscoveryState>
    with CloseGuardedEmit<SeriesDiscoveryState> {
  /// Creates a [SeriesDiscoveryCubit].
  SeriesDiscoveryCubit({
    required CuratedListRepository curatedListRepository,
    required LastSeenLookup lastSeenAt,
  }) : _curatedListRepository = curatedListRepository,
       _lastSeenAt = lastSeenAt,
       super(const SeriesDiscoveryState());

  final CuratedListRepository _curatedListRepository;
  final LastSeenLookup _lastSeenAt;

  /// Counts loads, so a page from a load that a newer one replaced, such as
  /// a pull to refresh, is dropped when it arrives.
  int _generation = 0;

  /// Reads the first page again, keeping what is shown until it arrives.
  Future<void> load() async {
    final generation = ++_generation;
    if (state.pages.isEmpty) {
      emit(
        state.copyWith(
          status: SeriesDiscoveryStatus.loading,
          isLoadingMore: false,
          loadMoreFailed: false,
        ),
      );
    }
    var arrived = false;
    try {
      await for (final page in _curatedListRepository.discoverSeries()) {
        if (isClosed || generation != _generation) return;
        final pages = arrived
            ? [page.series, ...state.pages.skip(1)]
            : [page.series];
        arrived = true;
        emit(
          state.copyWith(
            status: SeriesDiscoveryStatus.success,
            pages: pages,
            nextCursor: () => page.nextCursor,
            isLoadingMore: false,
            loadMoreFailed: false,
            watchedVideoIds: _watchedIn(pages),
          ),
        );
      }
    } on Exception catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      // An unreachable index or relay is expected offline, so it is not
      // reported to crash reporting.
      addError(error, stackTrace);
      if (!arrived && state.pages.isEmpty) {
        emit(state.copyWith(status: SeriesDiscoveryStatus.failure));
      }
    }
  }

  /// Reads the page after the last one, unless one is on its way, none
  /// follows, or the last attempt failed and [retryLoadMore] was not called.
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (state.status != SeriesDiscoveryStatus.success ||
        cursor == null ||
        state.isLoadingMore ||
        state.loadMoreFailed) {
      return;
    }
    final generation = _generation;
    final index = state.pages.length;
    emit(state.copyWith(isLoadingMore: true));
    try {
      await for (final page in _curatedListRepository.discoverSeries(
        cursor: cursor,
      )) {
        if (isClosed || generation != _generation) return;
        final pages = [...state.pages.take(index), page.series];
        emit(
          state.copyWith(
            pages: pages,
            nextCursor: () => page.nextCursor,
            isLoadingMore: false,
            watchedVideoIds: _watchedIn(pages),
          ),
        );
      }
    } on Exception catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      addError(error, stackTrace);
      emit(state.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  /// Asks for the next page again after it failed.
  Future<void> retryLoadMore() {
    emitIfOpen(state.copyWith(loadMoreFailed: false));
    return loadMore();
  }

  /// Works out again which episodes the viewer has watched: call it when
  /// they come back from watching.
  void refreshProgress() {
    emitIfOpen(state.copyWith(watchedVideoIds: _watchedIn(state.pages)));
  }

  Set<String> _watchedIn(List<List<DiscoveredSeries>> pages) => {
    for (final page in pages)
      for (final found in page)
        for (final episode in found.episodes)
          if (_lastSeenAt(episode.videoId) != null) episode.videoId,
  };
}
