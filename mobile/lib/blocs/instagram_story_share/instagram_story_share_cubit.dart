// ABOUTME: Cubit backing the share-to-Instagram-Stories progress sheet.
// ABOUTME: Renders a watermarked copy of a video, then hands it to Instagram.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/watermark_download_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

part 'instagram_story_share_state.dart';

/// Shares one video to Instagram Stories.
///
/// The video leaves Divine with its watermark, as a saved video does. [cancel]
/// stops the share while that copy is still being fetched or rendered. Once
/// the handoff to Instagram has started it cannot be recalled.
class InstagramStoryShareCubit extends Cubit<InstagramStoryShareState>
    with CloseGuardedEmit<InstagramStoryShareState> {
  InstagramStoryShareCubit({
    required WatermarkDownloadService watermarkDownloadService,
    required InstagramStoryShareService instagramStoryShareService,
    required VideoEvent video,
    required String watermarkText,
  }) : _watermarkDownloadService = watermarkDownloadService,
       _instagramStoryShareService = instagramStoryShareService,
       _video = video,
       _watermarkText = watermarkText,
       super(const InstagramStoryShareState());

  final WatermarkDownloadService _watermarkDownloadService;
  final InstagramStoryShareService _instagramStoryShareService;
  final VideoEvent _video;
  final String _watermarkText;

  static const _logName = 'InstagramStoryShareCubit';

  /// Renders the watermarked copy, then hands it to Instagram unless the
  /// share was cancelled or closed first.
  Future<void> start() async {
    final rendered = await _watermarkDownloadService.renderWatermarkedCopy(
      video: _video,
      watermarkText: _watermarkText,
      isCancelled: () =>
          isClosed || state.status == InstagramStoryShareStatus.cancelled,
      onProgress: (stage) {
        // Nothing is saved to the gallery here, so `saving` never arrives.
        // A cancelled share stays cancelled, whatever the render reports.
        if (stage == WatermarkDownloadStage.watermarking &&
            state.status == InstagramStoryShareStatus.downloading) {
          _emitStatus(InstagramStoryShareStatus.watermarking);
        }
      },
    );
    // Cancelled or closed while the copy rendered: leave Instagram shut.
    if (isClosed || state.status == InstagramStoryShareStatus.cancelled) {
      return;
    }
    if (rendered is! WatermarkDownloadSuccess) {
      Log.warning(
        'Could not prepare the video for Instagram: '
        '${rendered is WatermarkDownloadFailure ? rendered.reason : rendered.runtimeType}',
        name: _logName,
        category: LogCategory.video,
      );
      _emitStatus(InstagramStoryShareStatus.failure);
      return;
    }
    _emitStatus(InstagramStoryShareStatus.opening);

    try {
      await _instagramStoryShareService.shareVideo(rendered.filePath);
      _emitStatus(InstagramStoryShareStatus.opened);
    } on InstagramStoryShareException catch (e, stackTrace) {
      Log.warning(
        'Could not hand the video to Instagram: $e',
        name: _logName,
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      _emitStatus(InstagramStoryShareStatus.failure);
    }
  }

  /// Stops the share so Instagram is not opened once the video is ready.
  ///
  /// Only a share that is still fetching or rendering its video can be
  /// stopped. From [InstagramStoryShareStatus.opening] on the video is
  /// already on its way to Instagram, and this does nothing.
  void cancel() {
    if (!_isPreparing) return;
    _emitStatus(InstagramStoryShareStatus.cancelled);
    _stopRender();
  }

  @override
  Future<void> close() {
    // A sheet removed without a pop, as by a sign-out redirect, closes the
    // cubit while its copy may still be rendering.
    if (_isPreparing) _stopRender();
    return super.close();
  }

  bool get _isPreparing =>
      state.status == InstagramStoryShareStatus.downloading ||
      state.status == InstagramStoryShareStatus.watermarking;

  void _stopRender() => runDetached(
    _watermarkDownloadService.cancelWatermarkedCopy(_video),
    'stop rendering the Instagram Stories copy',
    logName: _logName,
    category: LogCategory.video,
  );

  void _emitStatus(InstagramStoryShareStatus status) {
    emitIfOpen(InstagramStoryShareState(status: status));
  }
}
