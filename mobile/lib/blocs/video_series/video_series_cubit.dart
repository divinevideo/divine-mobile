// ABOUTME: Finds the series a video is an episode of, and its place in it.
// ABOUTME: Backs SeriesChip; an ordinary video never creates one of these.

import 'package:collection/collection.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:unified_logger/unified_logger.dart';

part 'video_series_state.dart';

/// Loads the series a video names in its `series` tag, and where the video
/// sits in it.
///
/// The video is an episode only when the series is a list marked as a series
/// that holds the video's own address, as
/// [CuratedListRepository.fetchSeriesContaining] checks. Otherwise the state
/// ends as [VideoSeriesNone].
class VideoSeriesCubit extends Cubit<VideoSeriesState>
    with CloseGuardedEmit<VideoSeriesState> {
  VideoSeriesCubit({
    required CuratedListRepository repository,
    required String seriesCoordinate,
    required String episodeCoordinate,
    bool Function()? wasSeriesDeleted,
  }) : _repository = repository,
       _seriesCoordinate = seriesCoordinate,
       _episodeCoordinate = episodeCoordinate,
       _wasSeriesDeleted = wasSeriesDeleted,
       super(const VideoSeriesLoading());

  final CuratedListRepository _repository;

  /// The `30005:<pubkey>:<d-tag>` address the video names as its series.
  final String _seriesCoordinate;

  /// The video's own `kind:pubkey:d-tag` address.
  final String _episodeCoordinate;

  /// Whether the viewer deleted the series on this device. A relay, or an
  /// earlier read of one, can still hold it.
  final bool Function()? _wasSeriesDeleted;

  CuratedList? _relaySeries;
  CuratedList? _ownedSeries;

  /// Whether [_ownedSeries] comes from an episode edit this chip saw queued,
  /// so it is shown even while no relay can be read.
  bool _ownedCarriesEpisodeEdit = false;
  int _loadGeneration = 0;

  /// Reads the series and emits where the video sits in it.
  Future<void> load({CuratedList? Function()? currentOwnedSeries}) async {
    final generation = ++_loadGeneration;
    try {
      final owned = currentOwnedSeries?.call();
      if (owned != null && _pendingEpisodeEdit(owned) != null) {
        applyLocalRevision(owned);
      }
      final series = await _repository.fetchSeriesContaining(
        seriesCoordinate: _seriesCoordinate,
        episodeCoordinate: _episodeCoordinate,
      );
      if (generation != _loadGeneration || isClosed) return;
      _relaySeries = series;
      applyLocalRevision(currentOwnedSeries?.call() ?? _ownedSeries);
    } on Object catch (error, stackTrace) {
      if (generation != _loadGeneration || isClosed) return;
      Log.error(
        'Reading the series of a video failed',
        name: 'VideoSeriesCubit',
        category: LogCategory.ui,
        error: error,
        stackTrace: stackTrace,
      );
      // The repository answers null for every failure it expects, so a
      // throw is a defect.
      addError(Reportable(error, context: 'load'), stackTrace);
      _relaySeries = null;
      _emitCurrentEpisode();
    }
  }

  /// Uses the current device's list after the owner changes it.
  void applyLocalRevision(CuratedList? list) {
    _ownedCarriesEpisodeEdit =
        list != null &&
        (_pendingEpisodeEdit(list) != null ||
            (_ownedCarriesEpisodeEdit && _continuesSync(list)));
    _ownedSeries = list;
    _emitCurrentEpisode();
  }

  void _emitCurrentEpisode() {
    if (_wasSeriesDeleted?.call() ?? false) {
      emitIfOpen(const VideoSeriesNone());
      return;
    }
    final series = _currentSeries();
    final episode = series != null && series.isSeries && series.isPublic
        ? _episodeIn(series)
        : null;
    emitIfOpen(episode ?? const VideoSeriesNone());
  }

  CuratedList? _currentSeries() {
    final owned = _ownedSeries;
    final relay = _relaySeries;
    if (owned == null) return relay;
    final edit = _pendingEpisodeEdit(owned);
    if (edit != null) {
      if (relay == null || !_isNewer(relay, edit.baseline)) return owned;
      // Use the same three-way merge as sync so a queued local edit preserves
      // the episode order and additions already read from another device.
      return CuratedListDraftReconciler.reconcile(edit, relay) ?? relay;
    }
    if (relay == null) return _ownedCarriesEpisodeEdit ? owned : null;
    // A send can finish locally before a relay serves the new revision.
    return _supersedes(owned, relay) ? owned : relay;
  }

  /// Whether [list] follows [_ownedSeries] in sending its edit. Syncing first
  /// merges the edit into the newest relay revision, which can already hold
  /// it, and then records a relay accepting the same episodes. A discarded
  /// edit does neither.
  bool _continuesSync(CuratedList list) =>
      list.localEditDraft != null ||
      list.pendingRepublish ||
      const ListEquality<String>().equals(
        list.videoEventIds,
        _ownedSeries?.videoEventIds,
      );

  CuratedListEditDraft? _pendingEpisodeEdit(CuratedList list) {
    final edit = list.localEditDraft;
    if (edit == null ||
        const ListEquality<String>().equals(
          edit.baseline.videoEventIds,
          list.videoEventIds,
        )) {
      return null;
    }
    return edit;
  }

  /// An unsent edit is dated when it was made, so what counts is the revision
  /// it was made on: a relay revision newer than that one wins.
  bool _supersedes(CuratedList owned, CuratedList relay) {
    final baseline = owned.localEditDraft?.baseline;
    return baseline == null
        ? _isNewer(owned, relay)
        : !_isNewer(relay, baseline);
  }

  bool _isNewer(CuratedList list, CuratedList other) {
    final time = list.updatedAt.millisecondsSinceEpoch ~/ 1000;
    final otherTime = other.updatedAt.millisecondsSinceEpoch ~/ 1000;
    if (time != otherTime) return time > otherTime;
    // Nostr uses the lowest event ID when both revisions share a timestamp.
    final id = list.nostrEventId;
    final otherId = other.nostrEventId;
    return id != null && otherId != null && id.compareTo(otherId) < 0;
  }

  VideoSeriesEpisode? _episodeIn(CuratedList? series) {
    final owner = series?.pubkey;
    if (series == null || owner == null) return null;
    final episodeNumber = series.episodeNumberOf(_episodeCoordinate);
    final listPosition = series.videoEventIds.indexOf(_episodeCoordinate);
    if (episodeNumber == null || listPosition < 0) return null;
    return VideoSeriesEpisode(
      series: series,
      authorPubkey: owner,
      episodeNumber: episodeNumber,
      episodeCount: series.seriesEpisodes.length,
      listPosition: listPosition,
    );
  }
}
