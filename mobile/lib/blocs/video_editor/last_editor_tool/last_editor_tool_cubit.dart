// ABOUTME: Cubit of the tool last picked from the video editor's Add sheet.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/repositories/editor_view_repository.dart';

/// Holds the tool last picked from the Add sheet, which the dock over the
/// timeline offers directly.
class LastEditorToolCubit extends Cubit<VideoEditorTool> {
  /// Creates the cubit over [repository].
  LastEditorToolCubit({required EditorViewRepository repository})
    : _repository = repository,
      super(repository.lastTool);

  final EditorViewRepository _repository;

  /// Offers [tool] from now on. A failed write only forgets it for the next
  /// editor.
  Future<void> toolPicked(VideoEditorTool tool) async {
    emit(tool);
    try {
      await _repository.saveLastTool(tool);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
