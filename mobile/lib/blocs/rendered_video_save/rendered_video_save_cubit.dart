// ABOUTME: Cubit that saves a finished video to the device gallery and says
// ABOUTME: how that went.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:unified_logger/unified_logger.dart';

/// Where saving a finished video to the gallery stands.
enum RenderedVideoSaveStatus {
  /// Not asked for yet.
  idle,

  /// The video is on its way to the gallery.
  saving,

  /// The video is in the gallery.
  saved,

  /// The gallery refused access.
  permissionDenied,

  /// The video could not be saved.
  failed,
}

/// Saves one finished video to the gallery.
class RenderedVideoSaveCubit extends Cubit<RenderedVideoSaveStatus>
    with CloseGuardedEmit<RenderedVideoSaveStatus> {
  /// Creates a [RenderedVideoSaveCubit].
  RenderedVideoSaveCubit({required GallerySaveService gallerySaveService})
    : _gallerySaveService = gallerySaveService,
      super(RenderedVideoSaveStatus.idle);

  final GallerySaveService _gallerySaveService;

  /// Saves the video at [filePath]. Does nothing while a save is under way.
  Future<void> save(String filePath) async {
    if (state == RenderedVideoSaveStatus.saving) return;
    emitIfOpen(RenderedVideoSaveStatus.saving);
    final result = await _gallerySaveService.saveVideoToGallery(
      EditorVideo.file(filePath),
    );
    if (result is GallerySaveFailure) {
      Log.warning(
        'Could not save the finished video: ${result.reason}',
        name: 'RenderedVideoSaveCubit',
        category: LogCategory.video,
      );
    }
    emitIfOpen(switch (result) {
      GallerySaveSuccess() => RenderedVideoSaveStatus.saved,
      GallerySavePermissionDenied() => RenderedVideoSaveStatus.permissionDenied,
      GallerySaveFailure() => RenderedVideoSaveStatus.failed,
    });
  }
}
