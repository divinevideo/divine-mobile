// ABOUTME: Shows one hidden video to its owner and makes it public again.
// ABOUTME: Looks the video up by its d value when it was opened without one.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/video_event_service.dart';

part 'private_video_state.dart';

class PrivateVideoCubit extends Cubit<PrivateVideoState>
    with CloseGuardedEmit<PrivateVideoState> {
  PrivateVideoCubit({
    required PrivateVideosRepository repository,
    required VideoEventService Function() videoEventService,
    required String dTag,
    PrivateVideo? prefetched,
  }) : _repository = repository,
       _videoEventService = videoEventService,
       _dTag = dTag,
       super(
         prefetched == null
             ? const PrivateVideoState()
             : PrivateVideoState(
                 status: PrivateVideoStatus.ready,
                 entry: prefetched,
               ),
       );

  final PrivateVideosRepository _repository;
  final VideoEventService Function() _videoEventService;
  final String _dTag;

  /// Looks the video up, unless it is already there, and closes files that an
  /// interrupted change left open.
  Future<void> load() async {
    if (state.entry == null) await _find();
    await _closeFilesLeftOpen();
  }

  Future<void> _find() async {
    emit(const PrivateVideoState());
    try {
      final entry = await _repository.find(_dTag);
      emitIfOpen(
        PrivateVideoState(
          status: entry == null
              ? PrivateVideoStatus.notFound
              : PrivateVideoStatus.ready,
          entry: entry,
        ),
      );
    } on PrivateVideoException catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(
        const PrivateVideoState(status: PrivateVideoStatus.loadFailure),
      );
    }
  }

  Future<void> _closeFilesLeftOpen() async {
    final entry = state.entry;
    if (entry == null || state.status != PrivateVideoStatus.ready) return;
    if (!await _repository.hasOpenFiles(entry.video)) return;
    final PrivateVideo? current;
    try {
      // The video may have been made public on another device since the list
      // was read, and its files must stay open then.
      current = await _repository.find(_dTag);
    } on PrivateVideoException catch (error, stackTrace) {
      addError(error, stackTrace);
      return;
    }
    if (!_isReady) return;
    if (current == null) {
      emitIfOpen(
        const PrivateVideoState(status: PrivateVideoStatus.notFound),
      );
      return;
    }
    // Making the video public may have been cut off after it was posted.
    final mayBePosted = await _repository.mayBePosted(current);
    if (!_isReady) return;
    if (mayBePosted) {
      emitIfOpen(
        PrivateVideoState(
          status: PrivateVideoStatus.notFullyHidden,
          entry: entry,
        ),
      );
      return;
    }
    emitIfOpen(
      PrivateVideoState(status: PrivateVideoStatus.lockingFiles, entry: entry),
    );
    final access = await _repository.hideFiles(current.video);
    emitIfOpen(
      PrivateVideoState(
        status: access == HiddenFilesAccess.notSwitched
            ? PrivateVideoStatus.notFullyHidden
            : PrivateVideoStatus.ready,
        entry: entry,
      ),
    );
  }

  bool get _isReady => !isClosed && state.status == PrivateVideoStatus.ready;

  /// Shows the video to everyone, posting it if it never was.
  Future<void> makePublic() async {
    final entry = state.entry;
    if (entry == null || state.isBusy) return;
    emit(
      PrivateVideoState(status: PrivateVideoStatus.publishing, entry: entry),
    );
    final videoEventService = _videoEventService();
    try {
      await _repository.show(entry);
      if (entry.wasPosted) videoEventService.restoreRemovedVideo(entry.video);
      emitIfOpen(
        PrivateVideoState(status: PrivateVideoStatus.public, entry: entry),
      );
    } on PrivateVideoException catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(
        PrivateVideoState(
          status: error.failure == PrivateVideoFailure.notFullyHidden
              ? PrivateVideoStatus.notFullyHidden
              : PrivateVideoStatus.publishFailure,
          entry: entry,
        ),
      );
    }
  }

  /// Deletes a video that was never posted.
  Future<void> deleteUnposted() async {
    final entry = state.entry;
    if (entry == null || entry.wasPosted || state.isBusy) return;
    emit(PrivateVideoState(status: PrivateVideoStatus.deleting, entry: entry));
    try {
      final posted = await _repository.deleteUnposted(entry);
      emitIfOpen(
        PrivateVideoState(
          status: posted == null
              ? PrivateVideoStatus.deleted
              : PrivateVideoStatus.deleteAsPosted,
          entry: posted ?? entry,
        ),
      );
    } on PrivateVideoException catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(
        PrivateVideoState(
          status: PrivateVideoStatus.deleteFailure,
          entry: entry,
        ),
      );
    }
  }

  /// Tries again to hide the post and its files after a change that may have
  /// left them open to others.
  Future<void> lockFiles() async {
    final entry = state.entry;
    if (entry == null || state.isBusy) return;
    emit(
      PrivateVideoState(status: PrivateVideoStatus.lockingFiles, entry: entry),
    );
    try {
      // Re-hide the post first, then lock the files, so retrying after an
      // unconfirmed show failure never locks files behind a public post.
      final access = await _repository.hideAgain(entry);
      // What was listed as never posted may turn out to be a hidden post,
      // which is made public and deleted in another way.
      final current = entry.wasPosted ? entry : await _repository.find(_dTag);
      emitIfOpen(
        PrivateVideoState(
          status: access == HiddenFilesAccess.notSwitched
              ? PrivateVideoStatus.notFullyHidden
              : PrivateVideoStatus.ready,
          entry: current ?? entry,
        ),
      );
    } on PrivateVideoException catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(
        PrivateVideoState(
          status: PrivateVideoStatus.notFullyHidden,
          entry: entry,
        ),
      );
    }
  }
}
