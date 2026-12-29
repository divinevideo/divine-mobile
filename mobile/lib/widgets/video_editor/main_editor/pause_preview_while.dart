import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';

/// Holds the editor's preview still while [action] runs, and plays on
/// afterwards if it was playing.
///
/// For a sheet or screen that plays a sound of its own, which the preview
/// underneath would otherwise play over.
Future<T> pausePreviewWhile<T>(
  VideoEditorMainBloc mainBloc,
  Future<T> Function() action,
) async {
  final wasPlaying = mainBloc.state.isPlaying;
  // Asked for either way: the player reports a play that was just tapped only
  // a moment later.
  mainBloc.add(const VideoEditorExternalPauseRequested(isPaused: true));
  try {
    return await action();
  } finally {
    // The editor can be left while [action] runs, which closes the bloc.
    if (wasPlaying) {
      mainBloc.addIfOpen(
        const VideoEditorExternalPauseRequested(isPaused: false),
      );
    }
  }
}
