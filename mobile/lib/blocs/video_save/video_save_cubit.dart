// ABOUTME: Cubit for the overlay Save button: reflects whether one video is
// ABOUTME: in the viewer's bookmarks and toggles it there.

import 'dart:async';

import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_content_actions/video_content_actions_bloc.dart'
    show VideoContentSaveResult;
import 'package:openvine/observability/reportable_error.dart';
import 'package:unified_logger/unified_logger.dart';

part 'video_save_state.dart';

/// Reportable call sites in [VideoSaveCubit].
abstract class VideoSaveReportableSites {
  static const String toggleSaved = 'toggleSaved';
}

/// Tracks whether [VideoEvent] is in the viewer's bookmarks for the overlay
/// Save button, and toggles it.
///
/// The status is read from what [BookmarksRepository] already holds and kept
/// current through [BookmarksRepository.watchGlobalBookmarks], so a save made
/// from a sheet shows here too. It never asks the relays itself: every video
/// in a feed builds one of these, and the toggle reconciles with the relays
/// before it acts anyway.
class VideoSaveCubit extends Cubit<VideoSaveState>
    with CloseGuardedEmit<VideoSaveState> {
  VideoSaveCubit({
    required VideoEvent video,
    BookmarksRepository? bookmarksRepository,
  }) : _video = video,
       _bookmarksRepository = bookmarksRepository,
       super(
         VideoSaveState(status: _readStatus(bookmarksRepository, video)),
       ) {
    _subscription = bookmarksRepository?.watchGlobalBookmarks().listen(
      (_) => _onBookmarksChanged(),
    );
  }

  final VideoEvent _video;
  final BookmarksRepository? _bookmarksRepository;
  StreamSubscription<List<BookmarkItem>>? _subscription;

  /// The status the repository's current list gives [video].
  ///
  /// Unknown while the list carries private items this client cannot read:
  /// the video may be saved among them.
  static VideoSaveStatus _readStatus(
    BookmarksRepository? repository,
    VideoEvent video,
  ) {
    if (repository == null || repository.hasUnreadablePrivateItems) {
      return VideoSaveStatus.unknown;
    }
    return repository.isVideoBookmarkedGlobally(
          video.id,
          addressableId: video.addressableId,
        )
        ? VideoSaveStatus.saved
        : VideoSaveStatus.notSaved;
  }

  void _onBookmarksChanged() {
    // A toggle in flight reports the reconciled status itself when it ends.
    if (state.isSaving) return;
    emitIfOpen(
      state.copyWith(status: _readStatus(_bookmarksRepository, _video)),
    );
  }

  /// Adds the video to the viewer's bookmarks, or removes it when it is
  /// there, and reports the outcome in [VideoSaveState.result].
  ///
  /// Ignored while a toggle is already running.
  Future<void> toggleSaved() async {
    if (state.isSaving) return;

    final bookmarksRepository = _bookmarksRepository;
    if (bookmarksRepository == null) {
      Log.warning(
        'Bookmark service unavailable — cannot save',
        name: 'VideoSaveCubit',
        category: LogCategory.ui,
      );
      emit(
        state.copyWith(result: VideoContentSaveResult(succeeded: false)),
      );
      return;
    }

    emit(state.copyWith(isSaving: true, clearResult: true));
    // Used only to word the message if the toggle throws before it can
    // report the direction it reconciled.
    final guessedWasSaved = state.status == VideoSaveStatus.saved;
    try {
      // The coordinate keeps the bookmark on the video across edits (#7135).
      final result = await bookmarksRepository.toggleVideoInGlobalBookmarks(
        _video.id,
        addressableId: _video.addressableId,
      );
      emitIfOpen(
        state.copyWith(
          isSaving: false,
          // Only a succeeded toggle reconciled with the relays; on failure
          // its `isBookmarked` is a guess, so keep what is shown.
          status: result.succeeded
              ? (result.isBookmarked
                    ? VideoSaveStatus.saved
                    : VideoSaveStatus.notSaved)
              : state.status,
          result: VideoContentSaveResult(
            succeeded: result.succeeded,
            removed: result.succeeded && result.wasBookmarked,
            wasBookmarkedBeforeToggle: result.wasBookmarked,
            failure: result.failure,
          ),
        ),
      );
    } catch (e, stackTrace) {
      addError(
        Reportable(e, context: VideoSaveReportableSites.toggleSaved),
        stackTrace,
      );
      Log.error(
        'Failed to toggle bookmark: $e',
        name: 'VideoSaveCubit',
        category: LogCategory.ui,
      );
      emitIfOpen(
        state.copyWith(
          isSaving: false,
          result: VideoContentSaveResult(
            succeeded: false,
            wasBookmarkedBeforeToggle: guessedWasSaved,
          ),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
