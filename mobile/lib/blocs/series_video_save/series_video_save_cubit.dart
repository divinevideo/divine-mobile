// ABOUTME: Cubit behind the sheet that saves a series to the gallery as one
// ABOUTME: video: downloads the episodes, joins them, saves the result.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_save_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

part 'series_video_save_state.dart';

/// Reads the text the watermark names the creator with.
typedef ReadWatermarkText = Future<String> Function();

/// Saves the episodes of one series to the gallery as one video.
///
/// [cancel] stops the save until the finished video is handed to the gallery;
/// from then on it cannot be recalled.
class SeriesVideoSaveCubit extends Cubit<SeriesVideoSaveState>
    with CloseGuardedEmit<SeriesVideoSaveState> {
  /// Creates a [SeriesVideoSaveCubit] for [episodes], in the order they play.
  ///
  /// The video carries the watermark with the text [readWatermarkText] reads,
  /// or none when that is null.
  SeriesVideoSaveCubit({
    required SeriesVideoSaveService service,
    required List<VideoEvent> episodes,
    ReadWatermarkText? readWatermarkText,
  }) : _service = service,
       _episodes = List.unmodifiable(episodes),
       _readWatermarkText = readWatermarkText,
       super(const SeriesVideoSaveState());

  final SeriesVideoSaveService _service;
  final List<VideoEvent> _episodes;
  final ReadWatermarkText? _readWatermarkText;

  /// Names this save's render, so cancelling it stops no other one.
  late final String _taskId = 'series_video_${identityHashCode(this)}';

  static const _logName = 'SeriesVideoSaveCubit';

  /// Runs the save, or runs it again after it failed.
  ///
  /// A video that was already joined is not joined again: only saving it is
  /// left.
  Future<void> start() async {
    final joined = state.filePath;
    emitIfOpen(
      joined == null
          ? const SeriesVideoSaveState()
          : state.copyWith(status: SeriesVideoSaveStatus.saving),
    );
    try {
      final filePath = joined ?? await _join();
      if (_isStopped) return;
      emitIfOpen(
        state.copyWith(
          status: SeriesVideoSaveStatus.saving,
          filePath: filePath,
        ),
      );
      final result = await _service.saveToGallery(filePath);
      if (result is GallerySaveFailure) {
        Log.warning(
          'Could not save the joined series: ${result.reason}',
          name: _logName,
          category: LogCategory.video,
        );
      }
      _emitStatus(switch (result) {
        GallerySaveSuccess() => SeriesVideoSaveStatus.saved,
        GallerySavePermissionDenied() => SeriesVideoSaveStatus.permissionDenied,
        GallerySaveFailure() => SeriesVideoSaveStatus.failed,
      });
    } on SeriesVideoCancelledException {
      _emitStatus(SeriesVideoSaveStatus.cancelled);
    } on SeriesEpisodeUnavailableException catch (error, stackTrace) {
      _fail(error, stackTrace, SeriesVideoSaveStatus.downloadFailed);
    } on Object catch (error, stackTrace) {
      _fail(error, stackTrace, SeriesVideoSaveStatus.failed);
    }
  }

  Future<String> _join() async {
    final watermarkText = await _readWatermarkText?.call();
    return _service.join(
      episodes: _episodes,
      taskId: _taskId,
      watermarkText: watermarkText,
      isCancelled: () => _isStopped,
      onDownloaded: (count) {
        if (_isStopped) return;
        emitIfOpen(
          state.copyWith(
            downloadedCount: count,
            status: count == _episodes.length
                ? SeriesVideoSaveStatus.joining
                : null,
          ),
        );
      },
      onJoined: (progress) {
        if (_isStopped || progress <= state.joinProgress) return;
        emitIfOpen(state.copyWith(joinProgress: progress));
      },
    );
  }

  /// Stops the save, unless the video is already on its way to the gallery.
  void cancel() {
    if (!_isPreparing) return;
    _emitStatus(SeriesVideoSaveStatus.cancelled);
    _stopRender();
  }

  @override
  Future<void> close() {
    // A sheet removed without a pop, as by a sign-out redirect, closes the
    // cubit while the episodes may still be joining.
    if (_isPreparing) _stopRender();
    return super.close();
  }

  bool get _isPreparing =>
      state.status == SeriesVideoSaveStatus.downloading ||
      state.status == SeriesVideoSaveStatus.joining;

  bool get _isStopped =>
      isClosed || state.status == SeriesVideoSaveStatus.cancelled;

  void _stopRender() => runDetached(
    _service.cancel(_taskId),
    'stop joining the episodes of a series',
    logName: _logName,
    category: LogCategory.video,
  );

  void _fail(
    Object error,
    StackTrace stackTrace,
    SeriesVideoSaveStatus status,
  ) {
    // Cancelled while it failed: nobody is waiting for this video any more.
    if (_isStopped) return;
    addError(error, stackTrace);
    _emitStatus(status);
  }

  void _emitStatus(SeriesVideoSaveStatus status) =>
      emitIfOpen(state.copyWith(status: status));
}
