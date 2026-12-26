// ABOUTME: Cubit reading the public lists that hold a video, for the info
// ABOUTME: sheet's In lists section and the full lists page.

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
  const VideoListsState({
    this.lists = const [],
    this.covers = const {},
    this.isComplete = true,
    this.isLoading = true,
  });

  /// The public lists that hold the video, the most recently updated first.
  final List<CuratedList> lists;

  /// Each row's cover video, keyed by [curatedListCoverKey], so the row can
  /// check community warnings.
  final Map<String, VideoEvent> covers;

  /// Whether [lists] are all of them; see [ListsHoldingVideo.isComplete].
  final bool isComplete;

  /// Whether the lists are still being read.
  final bool isLoading;

  @override
  List<Object?> get props => [lists, covers, isComplete, isLoading];
}

/// Reads the public lists that hold [video], through
/// [CuratedListRepository.fetchPublicListsHolding], as it is created.
///
/// The lists arrive first as they are, then with their covers
/// resolved for the first [thumbnailCount] of them, or for all when it
/// is null. A read the repository cannot answer gives no lists, so the sheet
/// section stays hidden rather than showing an error.
class VideoListsCubit extends Cubit<VideoListsState>
    with CloseGuardedEmit<VideoListsState> {
  VideoListsCubit({
    required CuratedListRepository repository,
    required CuratedListVideo video,
    int? thumbnailCount,
  }) : _repository = repository,
       _video = video,
       _thumbnailCount = thumbnailCount,
       super(const VideoListsState()) {
    unawaited(_load());
  }

  final CuratedListRepository _repository;
  final CuratedListVideo _video;
  final int? _thumbnailCount;

  Future<void> _load() async {
    try {
      final result = await _repository.fetchPublicListsHolding(_video);
      final lists = result.lists;
      final loaded = VideoListsState(
        lists: lists,
        isComplete: result.isComplete,
        isLoading: false,
      );
      if (!emitIfOpen(loaded) || lists.isEmpty) return;

      final count = _thumbnailCount ?? lists.length;
      final shown = lists.take(count).toList();
      final resultWithCovers = await _repository.resolveListCovers(shown);
      emitIfOpen(
        VideoListsState(
          lists: [...resultWithCovers.lists, ...lists.skip(shown.length)],
          covers: resultWithCovers.covers,
          isComplete: result.isComplete,
          isLoading: false,
        ),
      );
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
      emitIfOpen(
        VideoListsState(
          lists: state.lists,
          isComplete: state.isComplete,
          isLoading: false,
        ),
      );
    }
  }
}
