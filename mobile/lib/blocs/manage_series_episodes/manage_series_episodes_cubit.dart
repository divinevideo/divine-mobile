// ABOUTME: Arranges the episodes of a creator's series: moves and removals
// ABOUTME: stay on screen until they are saved together (#11408).

import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:curated_list_repository/curated_list_repository.dart'
    show CuratedListVideo;
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/curated_list_service.dart';

part 'manage_series_episodes_state.dart';

/// Arranges the series [seriesId] of the signed-in account.
class ManageSeriesEpisodesCubit extends Cubit<ManageSeriesEpisodesState>
    with CloseGuardedEmit<ManageSeriesEpisodesState> {
  /// [seriesId] is the series' author-scoped id, `<pubkey>:<d-tag>`.
  ManageSeriesEpisodesCubit({
    required CuratedListService service,
    required String seriesId,
  }) : this._(service, seriesId, _episodesOf(service.getListById(seriesId)));

  ManageSeriesEpisodesCubit._(
    this._service,
    this.seriesId,
    List<String> episodes,
  ) : super(ManageSeriesEpisodesState(saved: episodes, episodes: episodes));

  final CuratedListService _service;

  /// The author-scoped id of the series being arranged.
  final String seriesId;

  /// Each episode once, so a repeated item is one row.
  static List<String> _episodesOf(CuratedList? series) =>
      List.unmodifiable({...?series?.seriesEpisodes});

  /// Moves the episode at [from] to [to], its place once it has left [from].
  void move(int from, int to) {
    if (state.isSaving) return;
    final episodes = [...state.episodes];
    episodes.insert(to, episodes.removeAt(from));
    _edit(episodes);
  }

  /// Takes [episode] out of the arrangement.
  void remove(String episode) {
    if (state.isSaving) return;
    _edit([
      for (final kept in state.episodes)
        if (kept != episode) kept,
    ]);
  }

  /// Takes in what the series gained or lost since it was last read here,
  /// keeping the arrangement so far. New episodes go last.
  void refresh() {
    if (state.isSaving) return;
    final current = _episodesOf(_service.getListById(seriesId));
    // The same list keeps the videos already read for it.
    if (const ListEquality<String>().equals(current, state.saved)) return;
    final held = current.toSet();
    final known = state.saved.toSet();
    emit(
      state.copyWith(
        status: ManageSeriesEpisodesStatus.editing,
        saved: current,
        episodes: List.unmodifiable([
          ...state.episodes.where(held.contains),
          ...current.where((episode) => !known.contains(episode)),
        ]),
      ),
    );
  }

  /// Saves the arrangement. [videos] are the episodes' videos, which tell by
  /// what other names the series may hold a removed one.
  Future<void> save(Iterable<VideoEvent> videos) async {
    if (state.isSaving || !state.hasChanges) return;
    emit(state.copyWith(status: ManageSeriesEpisodesStatus.saving));
    var saved = false;
    try {
      saved = await _service.arrangeSeries(
        seriesId,
        before: state.saved,
        after: state.episodes,
        removedAliases: _removedAliases(videos),
      );
    } on Object catch (error, stackTrace) {
      // Expected: a signer or relay that fails. The arrangement stays.
      if (!isClosed) addError(error, stackTrace);
    }
    emitIfOpen(
      state.copyWith(
        status: saved
            ? ManageSeriesEpisodesStatus.success
            : ManageSeriesEpisodesStatus.failure,
      ),
    );
  }

  Set<String> _removedAliases(Iterable<VideoEvent> videos) {
    final series = _service.getListById(seriesId);
    if (series == null) return const {};
    final removed = state.saved.toSet().difference(state.episodes.toSet());
    return {
      for (final video in videos)
        if (video.addressableId case final address?
            when removed.contains(address))
          ...CuratedListVideo(
            eventId: video.id,
            address: address,
          ).referencesIn(series),
    };
  }

  void _edit(List<String> episodes) => emit(
    state.copyWith(
      status: ManageSeriesEpisodesStatus.editing,
      episodes: List.unmodifiable(episodes),
    ),
  );
}
