// ABOUTME: Cubit reading the public lists that hold a video, for the info
// ABOUTME: sheet's In lists section, through CuratedListRepository.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:unified_logger/unified_logger.dart';

/// State for [VideoListsCubit].
class VideoListsState extends Equatable {
  const VideoListsState({this.lists = const []});

  /// The public lists that hold the video, the most recently updated first.
  final List<CuratedList> lists;

  @override
  List<Object?> get props => [lists];
}

/// Reads the public lists that hold [video], through
/// [CuratedListRepository.fetchPublicListsHolding], as it is created.
///
/// The lists arrive first as they are, then with the thumbnail of their first
/// video resolved. A read the repository cannot answer gives no lists, so the
/// section stays hidden rather than showing an error.
class VideoListsCubit extends Cubit<VideoListsState>
    with CloseGuardedEmit<VideoListsState> {
  VideoListsCubit({
    required CuratedListRepository repository,
    required CuratedListVideo video,
  }) : _repository = repository,
       _video = video,
       super(const VideoListsState()) {
    unawaited(_load());
  }

  final CuratedListRepository _repository;
  final CuratedListVideo _video;

  Future<void> _load() async {
    try {
      final lists = await _repository.fetchPublicListsHolding(_video);
      if (lists.isEmpty || !emitIfOpen(VideoListsState(lists: lists))) return;
      final withThumbnails = await _repository.resolveListThumbnails(
        lists,
        maxThumbnails: 1,
      );
      emitIfOpen(VideoListsState(lists: withThumbnails));
    } on Object catch (error, stackTrace) {
      Log.error(
        'Reading the lists that hold a video failed',
        name: 'VideoListsCubit',
        category: LogCategory.ui,
        error: error,
        stackTrace: stackTrace,
      );
      // The repository answers no lists for every failure it expects, so a
      // throw is a defect.
      addError(Reportable(error, context: 'load'), stackTrace);
    }
  }
}
