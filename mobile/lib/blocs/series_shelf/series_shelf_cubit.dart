// ABOUTME: Loads the series shelf on a creator's profile: every public series
// ABOUTME: they made, with its episode count, cover and how far the viewer got.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart'
    show LastSeenLookup;
import 'package:openvine/utils/list_video_order.dart';
import 'package:videos_repository/videos_repository.dart';

part 'series_shelf_state.dart';

/// Loads the public series a creator made for the shelf on their profile.
///
/// The series show as soon as they are read, each with its episode count.
/// Their episodes are read next to unlock the cover and find how far the
/// viewer got in each series.
class SeriesShelfCubit extends Cubit<SeriesShelfState>
    with CloseGuardedEmit<SeriesShelfState> {
  /// Creates a [SeriesShelfCubit] for the creator with [creatorPubkey].
  SeriesShelfCubit({
    required CuratedListRepository curatedListRepository,
    required VideosRepository videosRepository,
    required LastSeenLookup lastSeenAt,
    required String creatorPubkey,
  }) : _curatedListRepository = curatedListRepository,
       _videosRepository = videosRepository,
       _lastSeenAt = lastSeenAt,
       _creatorPubkey = creatorPubkey,
       super(const SeriesShelfState());

  final CuratedListRepository _curatedListRepository;
  final VideosRepository _videosRepository;
  final LastSeenLookup _lastSeenAt;
  final String _creatorPubkey;
  int _loadGeneration = 0;

  /// Reads the creator's series, then their episodes.
  Future<void> load() async {
    final generation = ++_loadGeneration;
    emit(state.copyWith(status: SeriesShelfStatus.loading));
    final List<CuratedList> series;
    try {
      series = await _curatedListRepository.fetchPublicSeriesBy(
        _creatorPubkey,
      );
    } on Exception catch (error, stackTrace) {
      if (isClosed || generation != _loadGeneration) return;
      // A relay read that fails is expected offline, so it is not reported.
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(status: SeriesShelfStatus.failure));
      return;
    }
    if (isClosed || generation != _loadGeneration) return;
    emit(
      SeriesShelfState(
        status: SeriesShelfStatus.loaded,
        series: [for (final list in series) SeriesShelfSeries(list: list)],
      ),
    );
    if (series.isEmpty) return;

    final List<VideoEvent> episodes;
    try {
      episodes = await _videosRepository.getVideosForList([
        for (final list in series) ...list.seriesEpisodes,
      ], includeFeedShape: false);
    } on Exception catch (error, stackTrace) {
      if (isClosed || generation != _loadGeneration) return;
      // The cards stay up with their episode counts.
      addError(error, stackTrace);
      return;
    }
    if (isClosed || generation != _loadGeneration) return;
    emit(state.copyWith(episodes: episodes));
    refreshProgress();
  }

  /// Works out again how far the viewer got in each series, from the
  /// episodes already read: call it when the viewer comes back from watching.
  void refreshProgress() {
    final episodes = state.episodes;
    if (episodes == null) return;
    emitIfOpen(
      state.copyWith(
        series: [
          for (final entry in state.series) _withProgress(entry.list, episodes),
        ],
      ),
    );
  }

  SeriesShelfSeries _withProgress(
    CuratedList list,
    List<VideoEvent> episodes,
  ) {
    int? furthestWatched;
    final cover = list.coverEpisode;
    VideoEvent? first;
    VideoEvent? chosen;
    for (final (index, address) in list.seriesEpisodes.indexed) {
      final position = ListVideoOrder.indexOfReference(address, episodes);
      if (position < 0) continue;
      final video = episodes[position];
      if (index == 0) first = video;
      if (address == cover) chosen = video;
      if (_lastSeenAt(video.id) != null) furthestWatched = index + 1;
    }
    return SeriesShelfSeries(
      list: list,
      furthestWatchedEpisode: furthestWatched,
      coverEpisode: chosen ?? first,
    );
  }
}
