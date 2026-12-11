// ABOUTME: Cubit backing the share-to-Instagram-Stories progress sheet.
// ABOUTME: Renders a watermarked copy of a video, then hands it to Instagram.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/watermark_download_service.dart';
import 'package:unified_logger/unified_logger.dart';

part 'instagram_story_share_state.dart';

/// Shares one video to Instagram Stories.
///
/// The video leaves Divine with its watermark, as a saved video does. Closing
/// the cubit while the copy is still being rendered cancels the handoff, so
/// dismissing the sheet never opens Instagram afterwards.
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

  Future<void> start() async {
    final rendered = await _watermarkDownloadService.renderWatermarkedCopy(
      video: _video,
      watermarkText: _watermarkText,
      onProgress: (stage) {
        // Nothing is saved to the gallery here, so `saving` never arrives.
        if (stage == WatermarkDownloadStage.watermarking) {
          _emitStatus(InstagramStoryShareStatus.watermarking);
        }
      },
    );
    if (rendered is! WatermarkDownloadSuccess) {
      _emitStatus(InstagramStoryShareStatus.failure);
      return;
    }
    // The sheet was dismissed while the copy rendered: leave Instagram shut.
    if (!_emitStatus(InstagramStoryShareStatus.opening)) return;

    try {
      await _instagramStoryShareService.shareVideo(rendered.filePath);
      _emitStatus(InstagramStoryShareStatus.opened);
    } on InstagramStoryShareException catch (e, stackTrace) {
      Log.warning(
        'Could not hand the video to Instagram: ${e.failure.name}',
        name: _logName,
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      _emitStatus(InstagramStoryShareStatus.failure);
    }
  }

  bool _emitStatus(InstagramStoryShareStatus status) =>
      emitIfOpen(InstagramStoryShareState(status: status));
}
