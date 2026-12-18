// ABOUTME: Picks a creator's published videos and adds them to one of their
// ABOUTME: series as its next episodes, in the order they were picked (#11408).

import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:videos_repository/videos_repository.dart'
    show isNewerVideoRevision;

part 'series_episode_picker_state.dart';

/// Adds published videos to the series [seriesId] of the signed-in account.
///
/// Each video is first republished naming the series, as one posted into it
/// is, and then all of them join the series in one revision. A video that
/// could not be republished is left out, so the series never holds an episode
/// that does not say which series it is in.
class SeriesEpisodePickerCubit extends Cubit<SeriesEpisodePickerState>
    with CloseGuardedEmit<SeriesEpisodePickerState> {
  /// [seriesId] is the series' author-scoped id, `<pubkey>:<d-tag>`.
  SeriesEpisodePickerCubit({
    required CuratedListService service,
    required VideoSeriesTagPublisher tagPublisher,
    required this.seriesId,
  }) : _service = service,
       _tagPublisher = tagPublisher,
       super(const SeriesEpisodePickerState());

  /// How many videos are republished at a time. Each one is read, signed and
  /// published, so one by one is slow and all at once floods the signer.
  static const republishBatchSize = 4;

  final CuratedListService _service;
  final VideoSeriesTagPublisher _tagPublisher;

  /// The author-scoped id of the series the videos are added to.
  final String seriesId;

  CuratedList? get _series => _service.getListById(seriesId);

  /// The author's videos that can become episodes or resume an unfinished
  /// move. Video replies belong under the video they answer.
  List<VideoEvent> candidatesAmong(Iterable<VideoEvent> videos) {
    final series = _series;
    final owner = series?.pubkey;
    if (series == null || owner == null) return const [];
    final held = series.videoEventIds.toSet();
    final selected = state.selectedCoordinates;
    final otherEpisodes = {
      for (final other in _otherSeries(owner)) ...[
        ...other.seriesEpisodes,
        ...?other.localEditDraft?.baseline.seriesEpisodes,
      ],
    };
    final offered = <String>{};
    return [
      for (final video in videos)
        if (_episodeCoordinate(video, owner) case final coordinate?
            when !video.isVideoReply &&
                (!held.contains(coordinate) ||
                    (otherEpisodes.contains(coordinate) &&
                        (selected.contains(coordinate) ||
                            video.seriesCoordinate == '30005:$seriesId'))) &&
                offered.add(coordinate))
          video,
    ];
  }

  /// The episode number a picked [video] will have, or null when it is not
  /// picked.
  int? episodeNumberOf(VideoEvent video) {
    final coordinate = video.addressableId;
    final index = state.selected.indexWhere(
      (picked) => picked.addressableId == coordinate,
    );
    final series = _series;
    if (coordinate == null || index < 0 || series == null) return null;
    final episodes = series.seriesEpisodes;
    final existing = episodes.indexOf(coordinate);
    if (existing >= 0) return existing + 1;

    final earlier = state.selected
        .take(index)
        .where((picked) => !episodes.contains(picked.addressableId))
        .length;
    return episodes.length + earlier + 1;
  }

  /// Source series by picked address. The move prompt confirms this snapshot.
  /// A series that only the video's tag still names is not one: removing an
  /// episode or deleting its series leaves that tag behind.
  Map<String, Set<String>> get movesToConfirm {
    final moves = <String, Set<String>>{};
    for (final video in state.selected) {
      final coordinate = video.addressableId;
      if (coordinate == null) continue;
      final sources = _otherSeriesOf(video);
      if (sources.isNotEmpty) moves[coordinate] = sources;
    }
    return moves;
  }

  /// Picks [video], or drops it when it was picked.
  void toggle(VideoEvent video) {
    final coordinate = video.addressableId;
    if (state.status == SeriesEpisodePickerStatus.adding ||
        coordinate == null) {
      return;
    }
    final kept = state.selected.where(
      (picked) => picked.addressableId != coordinate,
    );
    emit(
      state.copyWith(
        status: SeriesEpisodePickerStatus.selecting,
        selected: kept.length == state.selected.length
            ? [...kept, video]
            : kept.toList(),
      ),
    );
  }

  /// Keeps the newest revision the feed has shown for each picked address.
  /// The publisher uses that revision as the minimum for its signed read. A
  /// video that became a reply is dropped: it is no longer offered.
  void refreshSelectedRevisions(Iterable<VideoEvent> videos) {
    if (state.selected.isEmpty ||
        state.status == SeriesEpisodePickerStatus.adding) {
      return;
    }

    final selected = {
      for (final video in state.selected) video.addressableId: video,
    };
    var changed = false;
    for (final video in videos) {
      final coordinate = video.addressableId;
      final previous = selected[coordinate];
      if (previous != null &&
          video.eventCreatedAt != null &&
          (previous.eventCreatedAt == null ||
              isNewerVideoRevision(video, previous))) {
        if (video.isVideoReply) {
          selected.remove(coordinate);
        } else {
          selected[coordinate] = video;
        }
        changed = true;
      }
    }
    if (changed) emit(state.copyWith(selected: selected.values.toList()));
  }

  /// Adds the picked videos and removes the [confirmedMoves] from their source
  /// series. An incomplete add or move stays picked for retry. No video is
  /// changed unless the series can be read and still takes episodes.
  Future<void> addSelected({
    Map<String, Set<String>> confirmedMoves = const {},
  }) async {
    final picked = state.selected;
    final series = _series;
    final owner = series?.pubkey;
    if (state.status == SeriesEpisodePickerStatus.adding ||
        picked.isEmpty ||
        series == null ||
        owner == null) {
      return;
    }
    emit(state.copyWith(status: SeriesEpisodePickerStatus.adding));

    if (!await _destinationTakesEpisodes()) {
      emitIfOpen(state.copyWith(status: SeriesEpisodePickerStatus.failure));
      return;
    }
    final tagged = await _tagAll(
      [
        for (final video in picked)
          if (_hasConfirmedSources(video, confirmedMoves)) video,
      ],
      '30005:$owner:${series.id}',
      confirmedMoves,
    );
    final result = tagged.isEmpty
        ? const SeriesAppendFailed()
        : await _append(tagged, series);
    final destinationConfirmed =
        result is SeriesEpisodeAppended ||
        result is SeriesEpisodeAlreadyInSeries;
    final inDestination =
        destinationConfirmed || result is SeriesEpisodeAppendedLocally;
    final added = <VideoEvent>[];
    if (inDestination) {
      for (final video in tagged) {
        final sources = _otherSeriesOf(video);
        final confirmed =
            confirmedMoves[video.addressableId] ?? const <String>{};
        if (sources.isEmpty ||
            (destinationConfirmed &&
                sources.every(confirmed.contains) &&
                await _leaveOtherSeries(video, sources))) {
          added.add(video);
        }
      }
    }

    final addedIds = {for (final video in added) video.id};
    final left = [
      for (final video in picked)
        if (!addedIds.contains(video.id)) video,
    ];
    emitIfOpen(
      SeriesEpisodePickerState(
        status: left.isEmpty
            ? SeriesEpisodePickerStatus.success
            : SeriesEpisodePickerStatus.failure,
        selected: left,
        addedCount: state.addedCount + added.length,
        // The append put every tagged video in this series, whether or not
        // its old series could be cleaned up after.
        seriesHoldsEpisodes: state.seriesHoldsEpisodes || inDestination,
      ),
    );
  }

  Future<bool> _destinationTakesEpisodes() async {
    try {
      return await _service.refreshSeriesForEpisodes(seriesId);
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      return false;
    }
  }

  /// Makes each of [videos] name the series at [seriesCoordinate], and
  /// returns the ones that now do, in the same order.
  Future<List<VideoEvent>> _tagAll(
    List<VideoEvent> videos,
    String seriesCoordinate,
    Map<String, Set<String>> confirmedMoves,
  ) async {
    final tagged = <VideoEvent>[];
    final sourceReads = <String, Future<bool>>{};
    for (final batch in videos.slices(republishBatchSize)) {
      final results = await [
        for (final video in batch)
          _tag(video, seriesCoordinate, confirmedMoves, sourceReads),
      ].wait;
      for (final (index, published) in results.indexed) {
        if (published) tagged.add(batch[index]);
      }
    }
    return tagged;
  }

  Future<bool> _tag(
    VideoEvent video,
    String seriesCoordinate,
    Map<String, Set<String>> confirmedMoves,
    Map<String, Future<bool>> sourceReads,
  ) async {
    try {
      return await _tagPublisher.publish(
        video,
        seriesCoordinate,
        allowMove: (sourceIds) async {
          final cachedSources = _otherSeriesOf(video);
          final results = await [
            for (final source in sourceIds)
              if (!cachedSources.contains(source))
                sourceReads.putIfAbsent(
                  source,
                  () => _service.refreshSeriesMoveSource(source),
                ),
          ].wait;
          // A read can find the video in a series this device had not synced.
          // The next attempt asks about that one.
          return results.every((resolved) => resolved) &&
              _hasConfirmedSources(video, confirmedMoves);
        },
      );
    } on Object catch (error, stackTrace) {
      // Expected: a signer or relay that fails. The video stays picked.
      if (!isClosed) addError(error, stackTrace);
      return false;
    }
  }

  Future<SeriesAppendResult> _append(
    List<VideoEvent> videos,
    CuratedList before,
  ) async {
    try {
      final coordinates = [for (final video in videos) ?video.addressableId];
      final result = await _service.appendAllToSeries(seriesId, coordinates);
      // A move stays picked while the destination is only saved locally.
      // A retry can send that saved revision without appending it again.
      if (result is SeriesEpisodeAppendedLocally &&
          !result.series.hasPendingPermissionDraft &&
          coordinates.every(before.videoEventIds.contains) &&
          videos.any((video) => _otherSeriesOf(video).isNotEmpty) &&
          await _service.retryListSync(seriesId)) {
        final current = _series;
        if (current != null &&
            current.isPublic &&
            current.isSeries &&
            coordinates.every(current.videoEventIds.contains)) {
          return SeriesEpisodeAppended(current);
        }
      }
      return result;
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      return const SeriesAppendFailed();
    }
  }

  bool _hasConfirmedSources(
    VideoEvent video,
    Map<String, Set<String>> confirmedMoves,
  ) {
    final confirmed = confirmedMoves[video.addressableId] ?? const <String>{};
    return _otherSeriesOf(video).every(confirmed.contains);
  }

  Future<bool> _leaveOtherSeries(VideoEvent video, Set<String> sources) async {
    final coordinate = video.addressableId;
    if (coordinate == null) return false;
    var complete = true;
    for (final source in sources) {
      try {
        final removed = await _service.removeEpisodeFromSeries(
          source,
          coordinate,
        );
        complete = complete && removed;
      } on Object catch (error, stackTrace) {
        if (!isClosed) addError(error, stackTrace);
        complete = false;
      }
    }
    return complete;
  }

  Set<String> _otherSeriesOf(VideoEvent video) {
    final owner = _series?.pubkey;
    if (owner == null) return const {};
    return seriesContaining(video, _otherSeries(owner));
  }

  /// The current sources to confirm before creating a new destination.
  /// A pending local edit can still leave an episode in its public series.
  static Set<String> seriesContaining(
    VideoEvent video,
    Iterable<CuratedList> lists,
  ) {
    final coordinate = video.addressableId;
    if (coordinate == null) return const {};
    return {
      for (final list in lists)
        if (list.isSeries &&
            list.pubkey == video.pubkey &&
            (list.seriesEpisodes.contains(coordinate) ||
                (list.localEditDraft?.baseline.seriesEpisodes.contains(
                      coordinate,
                    ) ??
                    false)))
          list.authorScopedId,
    };
  }

  Iterable<CuratedList> _otherSeries(String owner) => _service.lists.where(
    (list) =>
        list.isSeries &&
        list.pubkey == owner &&
        list.authorScopedId != seriesId,
  );

  /// [video]'s address when it is a kind-34236 video by [owner], the only
  /// kind of video [CuratedList.seriesEpisodes] counts as an episode.
  static String? _episodeCoordinate(VideoEvent video, String owner) {
    final coordinate = video.addressableId;
    final prefix = '${NIP71VideoKinds.addressableShortVideo}:$owner:';
    return coordinate != null &&
            coordinate.length > prefix.length &&
            coordinate.startsWith(prefix)
        ? coordinate
        : null;
  }
}
