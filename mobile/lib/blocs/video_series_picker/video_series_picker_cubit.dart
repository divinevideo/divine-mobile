// ABOUTME: Lists the creator's own series for the Series field of a new post,
// ABOUTME: and holds the pick made on its sheet until it is confirmed.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_state.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/curated_list_service.dart';

export 'package:openvine/blocs/video_series_picker/video_series_picker_state.dart';

/// Lists the series a creator can post into, from the account's lists (#8105).
///
/// Only the creator's own public series are offered: a video can only be an
/// episode of its author's series. The list follows [CuratedListService], so
/// a series created or changed elsewhere shows up.
class VideoSeriesPickerCubit extends Cubit<VideoSeriesPickerState>
    with CloseGuardedEmit<VideoSeriesPickerState> {
  /// Creates the cubit over [service], the lists of [ownerPubkey]. Without
  /// either, no series is offered.
  VideoSeriesPickerCubit({
    required CuratedListService? service,
    required String? ownerPubkey,
    this.publishedEpisode,
  }) : _service = service,
       _owner = ownerPubkey,
       super(
         VideoSeriesPickerState(
           status: service == null || ownerPubkey == null
               ? VideoSeriesPickerStatus.unavailable
               : VideoSeriesPickerStatus.ready,
           series: _ownedSeries(service, ownerPubkey),
         ),
       ) {
    service?.addListener(_listsChanged);
  }

  /// Address of an already published episode. Only a new post can pick
  /// "No series"; removing an existing episode belongs in the series editor.
  final String? publishedEpisode;

  final CuratedListService? _service;
  final String? _owner;

  static List<CuratedList> _ownedSeries(
    CuratedListService? service,
    String? owner,
  ) {
    if (service == null || owner == null || owner.isEmpty) return const [];
    // Lists that failed to load are not offered: a post into one of them
    // would be tagged into a series the append can never reach.
    if (!service.isCurrentSession || service.initializationError != null) {
      return const [];
    }
    return service.myLists
        .where(
          (list) => list.isSeries && list.isPublic && list.pubkey == owner,
        )
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  void _listsChanged() =>
      emitIfOpen(state.copyWith(series: _ownedSeries(_service, _owner)));

  /// Creates the destination for a published episode after any move has
  /// been confirmed. Drafts and new posts defer creation until publishing.
  Future<CuratedList?> createForPublishedEpisode(NewVideoSeries request) async {
    final service = _service;
    if (isClosed ||
        publishedEpisode == null ||
        _owner == null ||
        service == null ||
        !service.isCurrentSession) {
      return null;
    }
    final result = await service.createSeries(
      request.name,
      description: request.description,
      continuous: request.continuous,
      tags: request.tags,
    );
    if (isClosed || !service.isCurrentSession) return null;
    return result is SeriesCreated && result.series.pubkey == _owner
        ? result.series
        : null;
  }

  /// Starts the sheet on its list of series, with the pick at [current],
  /// what the post goes out in now. [isScheduled] says it has a post time.
  void sheetOpened(VideoSeriesSelection? current, {bool isScheduled = false}) =>
      emit(
        state.copyWith(
          pick: current,
          clearPick: current == null,
          page: VideoSeriesPickerPage.series,
          isScheduled: isScheduled,
        ),
      );

  /// Turns the sheet to the form that names a new series.
  void newSeriesOpened() =>
      emit(state.copyWith(page: VideoSeriesPickerPage.newSeries));

  /// Turns the sheet back to the list of series, with the pick as it was.
  void newSeriesClosed() =>
      emit(state.copyWith(page: VideoSeriesPickerPage.series));

  /// Picks [selection] on the sheet; null picks no series.
  void picked(VideoSeriesSelection? selection) =>
      emit(state.copyWith(pick: selection, clearPick: selection == null));

  @override
  Future<void> close() {
    _service?.removeListener(_listsChanged);
    return super.close();
  }
}
