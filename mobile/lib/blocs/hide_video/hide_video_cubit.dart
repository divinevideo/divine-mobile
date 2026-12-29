// ABOUTME: Hides one posted video from everyone but its owner.
// ABOUTME: Takes it out of this device's feeds once Divine stopped showing it.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/video_event_service.dart';

part 'hide_video_state.dart';

class HideVideoCubit extends Cubit<HideVideoState>
    with CloseGuardedEmit<HideVideoState> {
  HideVideoCubit({
    required PrivateVideosRepository repository,
    required VideoEventService Function() videoEventService,
  }) : _repository = repository,
       _videoEventService = videoEventService,
       super(const HideVideoState());

  final PrivateVideosRepository _repository;
  final VideoEventService Function() _videoEventService;

  /// Hides [video]. Repeating it after [HiddenFilesAccess.notSwitched] tries
  /// the files again.
  Future<void> hide(VideoEvent video) async {
    if (state.status == HideVideoStatus.hiding) return;
    emit(const HideVideoState(status: HideVideoStatus.hiding));
    // Read before the wait: the screen that owns the lookup may be gone after.
    final videoEventService = _videoEventService();
    try {
      final access = await _repository.hide(video);
      videoEventService.removeVideoEventCompletely(video);
      emitIfOpen(
        HideVideoState(status: HideVideoStatus.hidden, filesAccess: access),
      );
    } on PrivateVideoException catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(
        HideVideoState(
          status: HideVideoStatus.failure,
          failure: error.failure,
        ),
      );
    }
  }

  /// Retries locking [video]'s files after the post is already hidden.
  Future<void> retryHideFiles(VideoEvent video) async {
    if (state.status == HideVideoStatus.hiding) return;
    emit(const HideVideoState(status: HideVideoStatus.hiding));
    final access = await _repository.hideFiles(video);
    emitIfOpen(
      HideVideoState(status: HideVideoStatus.hidden, filesAccess: access),
    );
  }
}
