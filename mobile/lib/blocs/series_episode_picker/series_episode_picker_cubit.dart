// ABOUTME: Picks a creator's published videos and adds them to one of their
// ABOUTME: series as its next episodes, in the order they were picked (#11408).

import 'package:bloc/bloc.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';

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

  /// The [videos] that can become episodes: the series author's own kind-34236
  /// videos that the series does not hold yet. A video reply belongs under
  /// the video it answers, so it is not offered.
  List<VideoEvent> candidatesAmong(Iterable<VideoEvent> videos) {
    final series = _series;
    final owner = series?.pubkey;
    if (series == null || owner == null) return const [];
    final held = series.videoEventIds.toSet();
    final offered = <String>{};
    return [
      for (final video in videos)
        if (_episodeCoordinate(video, owner) case final coordinate?
            when !video.isVideoReply &&
                !held.contains(coordinate) &&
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
    final held = _series?.seriesEpisodes.length;
    return index < 0 || held == null ? null : held + index + 1;
  }

  /// How many picked videos are an episode of another of the account's
  /// series, which adding them takes them out of.
  int get movingCount =>
      state.selected.where((video) => _otherSeriesOf(video).isNotEmpty).length;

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

  /// Adds the picked videos to the series, taking each out of any other
  /// series of the account. The ones that could not be added stay picked.
  Future<void> addSelected() async {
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

    final tagged = await _tagAll(picked, '30005:$owner:${series.id}');
    final added = tagged.isNotEmpty && await _append(tagged)
        ? tagged
        : const <VideoEvent>[];
    for (final video in added) {
      await _leaveOtherSeries(video);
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
      ),
    );
  }

  /// Makes each of [videos] name the series at [seriesCoordinate], and
  /// returns the ones that now do, in the same order.
  Future<List<VideoEvent>> _tagAll(
    List<VideoEvent> videos,
    String seriesCoordinate,
  ) async {
    final tagged = <VideoEvent>[];
    for (final batch in videos.slices(republishBatchSize)) {
      final results = await [
        for (final video in batch) _tag(video, seriesCoordinate),
      ].wait;
      for (final (index, published) in results.indexed) {
        if (published) tagged.add(batch[index]);
      }
    }
    return tagged;
  }

  Future<bool> _tag(VideoEvent video, String seriesCoordinate) async {
    try {
      return await _tagPublisher.publish(video, seriesCoordinate);
    } on Object catch (error, stackTrace) {
      // Expected: a signer or relay that fails. The video stays picked.
      if (!isClosed) addError(error, stackTrace);
      return false;
    }
  }

  /// Whether the series now holds [videos], on this device at least: a relay
  /// that refused the series is asked again by the next sync.
  Future<bool> _append(List<VideoEvent> videos) async {
    try {
      final result = await _service.appendAllToSeries(seriesId, [
        for (final video in videos) ?video.addressableId,
      ]);
      return switch (result) {
        SeriesEpisodeAppended() ||
        SeriesEpisodeAppendedLocally() ||
        SeriesEpisodeAlreadyInSeries() => true,
        SeriesAppendSeriesUnavailable() ||
        SeriesAppendInvalidEpisode() ||
        SeriesAppendUnauthenticated() ||
        SeriesAppendFailed() => false,
      };
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      return false;
    }
  }

  /// Takes [video] out of the account's other series. Failing leaves it
  /// listed there too, where its own tag no longer leads, so it does not fail
  /// the add.
  Future<void> _leaveOtherSeries(VideoEvent video) async {
    final coordinate = video.addressableId;
    if (coordinate == null) return;
    for (final other in _otherSeriesOf(video)) {
      try {
        await _service.removeVideoFromList(other.authorScopedId, coordinate);
      } on Object catch (error, stackTrace) {
        if (!isClosed) addError(error, stackTrace);
      }
    }
  }

  List<CuratedList> _otherSeriesOf(VideoEvent video) {
    final owner = _series?.pubkey;
    final coordinate = video.addressableId;
    if (owner == null || coordinate == null) return const [];
    return [
      for (final list in _service.lists)
        if (list.isSeries &&
            list.pubkey == owner &&
            list.authorScopedId != seriesId &&
            list.seriesEpisodes.contains(coordinate))
          list,
    ];
  }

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
