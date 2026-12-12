// ABOUTME: Cubit that loads and ranks live 6-second tutorials from @howtodivine
// ABOUTME: for the active camera mode or video editor tool.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'camera_tips_state.dart';

/// Manages fetching, contextual ranking, and inline selection of `@howtodivine`
/// 6-second tutorials inside the camera and video editor.
class CameraTipsCubit extends Cubit<CameraTipsState> {
  CameraTipsCubit({
    required VideosRepository videosRepository,
    required CameraTipsContext tipsContext,
    String authorPubkey = AppConstants.howToDivinePubkey,
  }) : _videosRepository = videosRepository,
       _authorPubkey = authorPubkey,
       super(CameraTipsState(tipsContext: tipsContext));

  final VideosRepository _videosRepository;
  final String _authorPubkey;

  /// Loads `@howtodivine` tutorials from [VideosRepository], drops the ones
  /// the viewer's block, deletion and content preferences exclude, and ranks
  /// the rest for the current [CameraTipsContext].
  Future<void> load({bool forceRefresh = false}) async {
    if (isClosed) return;
    emit(state.copyWith(status: CameraTipsStatus.loading));

    try {
      final result = await _videosRepository.getAuthorFeed(
        authorPubkey: _authorPubkey,
        skipCache: forceRefresh,
      );
      if (isClosed) return;
      // The author feed comes back unfiltered. The feed-shape preference is
      // about what the home feed shows, so it does not hide help content.
      final permitted = _videosRepository.applyContentPreferences(
        result.videos,
        includeFeedShape: false,
      );
      final ranked = rankTutorialsForContext(permitted, state.tipsContext);
      emit(
        state.copyWith(
          status: CameraTipsStatus.loaded,
          recommended: ranked.recommended,
          more: ranked.more,
        ),
      );
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Failed to load @howtodivine tutorials',
        name: 'CameraTipsCubit',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      addError(error, stackTrace);
      if (isClosed) return;
      emit(state.copyWith(status: CameraTipsStatus.failure));
    } on Object catch (error, stackTrace) {
      // Not a network or API failure: a programming error worth reporting.
      // The sheet still needs a failure state, or it spins forever.
      addError(Reportable(error, context: 'CameraTipsCubit.load'), stackTrace);
      if (isClosed) return;
      emit(state.copyWith(status: CameraTipsStatus.failure));
    }
  }

  /// Selects [video] to play inline in the tips sheet, or clears the inline
  /// player when `null` is passed (or when tapping the already-selected video).
  void selectVideo(VideoEvent? video) {
    if (isClosed) return;
    if (video == null || state.selectedVideo?.id == video.id) {
      emit(state.copyWith(clearSelectedVideo: true));
      return;
    }
    emit(state.copyWith(selectedVideo: video));
  }

  /// Toggles mute state for inline tutorial playback.
  void toggleMute() {
    if (isClosed) return;
    emit(state.copyWith(isMuted: !state.isMuted));
  }
}
