// ABOUTME: Cubit behind the sheet that gets a series ready for the editor:
// ABOUTME: downloads the episodes and saves them as the clips of a draft.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_edit_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

part 'series_video_edit_state.dart';

/// Gets the episodes of one series ready to be edited as one video.
class SeriesVideoEditCubit extends Cubit<SeriesVideoEditState>
    with CloseGuardedEmit<SeriesVideoEditState> {
  /// Creates a [SeriesVideoEditCubit] for [episodes], in the order they play.
  ///
  /// The draft is named [title], and its watermark names the creator with the
  /// text [readWatermarkText] reads.
  SeriesVideoEditCubit({
    required SeriesVideoEditService service,
    required List<VideoEvent> episodes,
    required String title,
    required Future<String> Function() readWatermarkText,
  }) : _service = service,
       _episodes = List.unmodifiable(episodes),
       _title = title,
       _readWatermarkText = readWatermarkText,
       super(const SeriesVideoEditState());

  final SeriesVideoEditService _service;
  final List<VideoEvent> _episodes;
  final String _title;
  final Future<String> Function() _readWatermarkText;

  /// Names this preparation's renders, so cancelling it stops no other one.
  late final String _taskId = 'series_video_edit_${identityHashCode(this)}';

  static const _logName = 'SeriesVideoEditCubit';

  /// Prepares the draft, or prepares it again after that failed.
  Future<void> start() async {
    emitIfOpen(const SeriesVideoEditState());
    try {
      final watermarkText = await _readWatermarkText();
      final draftId = await _service.createDraft(
        episodes: _episodes,
        title: _title,
        watermarkText: watermarkText,
        taskId: _taskId,
        isCancelled: () => _isStopped,
        onDownloaded: (count) {
          if (_isStopped) return;
          emitIfOpen(
            state.copyWith(
              downloadedCount: count,
              status: count == _episodes.length
                  ? SeriesVideoEditStatus.preparing
                  : null,
            ),
          );
        },
        onPrepared: (count) {
          if (_isStopped) return;
          emitIfOpen(state.copyWith(preparedCount: count));
        },
      );
      if (_isStopped) {
        // Cancelled while the draft was being saved: nobody opens it.
        await _service.discardIfUntouched(draftId);
        return;
      }
      emitIfOpen(
        state.copyWith(status: SeriesVideoEditStatus.ready, draftId: draftId),
      );
    } on SeriesVideoCancelledException {
      emitIfOpen(state.copyWith(status: SeriesVideoEditStatus.cancelled));
    } on SeriesEpisodeUnavailableException catch (error, stackTrace) {
      _fail(error, stackTrace, SeriesVideoEditStatus.downloadFailed);
    } on Object catch (error, stackTrace) {
      _fail(error, stackTrace, SeriesVideoEditStatus.failed);
    }
  }

  /// Stops the preparation. Does nothing once the draft is there.
  void cancel() {
    if (!state.isRunning) return;
    emitIfOpen(state.copyWith(status: SeriesVideoEditStatus.cancelled));
    _stopRender();
  }

  @override
  Future<void> close() {
    // A sheet removed without a pop, as by a sign-out redirect, closes the
    // cubit while the episodes may still be prepared.
    if (state.isRunning) _stopRender();
    return super.close();
  }

  bool get _isStopped =>
      isClosed || state.status == SeriesVideoEditStatus.cancelled;

  void _stopRender() => runDetached(
    _service.cancel(_taskId),
    'stop preparing the episodes of a series',
    logName: _logName,
    category: LogCategory.video,
  );

  void _fail(
    Object error,
    StackTrace stackTrace,
    SeriesVideoEditStatus status,
  ) {
    // Cancelled while it failed: nobody is waiting for the editor any more.
    if (_isStopped) return;
    addError(error, stackTrace);
    emitIfOpen(state.copyWith(status: status));
  }
}
