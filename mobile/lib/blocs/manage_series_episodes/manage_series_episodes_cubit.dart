// ABOUTME: Arranges the episodes of a creator's series: moves and removals
// ABOUTME: stay on screen until they are saved together (#11408).

import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:curated_list_repository/curated_list_repository.dart'
    show CuratedListVideo, CuratedListVideoAddressResolver;
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:unified_logger/unified_logger.dart';

part 'manage_series_episodes_state.dart';

/// Arranges the series [seriesId] of the signed-in account.
class ManageSeriesEpisodesCubit extends Cubit<ManageSeriesEpisodesState>
    with CloseGuardedEmit<ManageSeriesEpisodesState> {
  /// [seriesId] is the series' author-scoped id, `<pubkey>:<d-tag>`. With
  /// [resolveVideoAddresses], taking an episode out also finds it where the
  /// series holds it by the event id of an older version (#7135).
  ManageSeriesEpisodesCubit({
    required CuratedListService service,
    required String seriesId,
    CuratedListVideoAddressResolver? resolveVideoAddresses,
  }) : this._(
         service,
         seriesId,
         resolveVideoAddresses,
         _episodesOf(service.getListById(seriesId)),
       );

  ManageSeriesEpisodesCubit._(
    this._service,
    this.seriesId,
    this._resolveVideoAddresses,
    List<String> episodes,
  ) : super(ManageSeriesEpisodesState(saved: episodes, episodes: episodes));

  final CuratedListService _service;
  final CuratedListVideoAddressResolver? _resolveVideoAddresses;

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
    const same = ListEquality<String>();
    // The same list keeps the videos already read for it.
    if (same.equals(current, state.saved)) return;
    // A save that failed can be in memory without being stored, so it stays
    // to be saved again.
    if (state.status == ManageSeriesEpisodesStatus.failure &&
        same.equals(current, state.episodes)) {
      return;
    }
    emit(
      state.copyWith(
        status: ManageSeriesEpisodesStatus.editing,
        saved: current,
        episodes: List.unmodifiable(
          mergeSeriesEpisodes(
            current: current.toSet(),
            before: state.saved,
            after: state.episodes,
          ),
        ),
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
      final removed = state.saved.toSet().difference(state.episodes.toSet());
      saved = await _service.arrangeSeries(
        seriesId,
        before: state.saved,
        after: state.episodes,
        resolveRemovedAliases: removed.isEmpty
            ? null
            : (series) => _removedAliases(series, removed, videos),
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

  Future<Set<String>> _removedAliases(
    CuratedList series,
    Set<String> removed,
    Iterable<VideoEvent> videos,
  ) async {
    // Remove names of the video actually shown in the row. Two different
    // kinds can share an author and d-tag without being the same video.
    final byEpisode = ListVideoOrder.videosByEpisode(videos);
    final targets = {
      for (final episode in removed)
        if (byEpisode[episode] case final video?)
          ListVideoOrder.addressOf(video)!.toAString()
        else
          episode,
    };
    final addressByEventId = {
      ...await _lookUpOlderVersions(series),
      for (final video in videos)
        video.id: ?ListVideoOrder.addressOf(video)?.toAString(),
    };
    return {
      for (final item in series.videoEventIds)
        if (targets.contains(addressByEventId[item])) item,
    };
  }

  /// The address of each item the series holds by event id, which can be an
  /// older version of an episode.
  ///
  /// Best effort: without an answer, an episode goes by the names already
  /// known.
  Future<Map<String, String>> _lookUpOlderVersions(CuratedList series) async {
    final resolve = _resolveVideoAddresses;
    final eventIds = CuratedListVideo.eventIdItemsOf([series]);
    if (resolve == null || eventIds.isEmpty) return const {};
    try {
      return await resolve(eventIds);
    } on Object catch (error) {
      Log.warning(
        'Could not look up the videos of ${eventIds.length} series items: '
        '$error',
        name: 'ManageSeriesEpisodesCubit',
        category: LogCategory.ui,
      );
      return const {};
    }
  }

  void _edit(List<String> episodes) => emit(
    state.copyWith(
      status: ManageSeriesEpisodesStatus.editing,
      episodes: List.unmodifiable(episodes),
    ),
  );
}
