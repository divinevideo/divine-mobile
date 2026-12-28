// ABOUTME: Trash in the editor's start view that deletes the text or sticker
// ABOUTME: dropped on it, and turns red while one is held over it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_glass.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_layer_remove_pull.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';

/// The trash a dragged text or sticker is dropped on.
///
/// It takes in what the finger holds near it, see [VideoEditorLayerRemovePull].
class VideoEditorRemoveArea extends StatelessWidget {
  const VideoEditorRemoveArea({super.key});

  static const _size = 56.0;
  static const _iconSize = 26.0;
  static const _activeScale = 1.25;

  /// The side of the square around the button that takes a layer in, so the
  /// finger need not hit the button itself.
  static const double targetSize = 88;

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    final isActive = context.select(
      (VideoEditorMainBloc bloc) => bloc.state.isLayerOverRemoveArea,
    );
    final duration = VideoEditorLayerRemovePull.duration.autoReduceMotion(
      context,
    );

    return Center(
      child: Semantics(
        liveRegion: true,
        label: isActive
            ? context.l10n.videoEditorReleaseToDeleteLayer
            : context.l10n.videoEditorDeleteLayerDropZone,
        child: SizedBox.square(
          key: scope.removeAreaKey,
          dimension: targetSize,
          child: Center(
            child: AnimatedScale(
              scale: isActive ? _activeScale : 1,
              duration: duration,
              curve: Curves.easeOutBack,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: isActive ? 1 : 0),
                duration: duration,
                builder: (context, active, _) => VideoEditorGlass(
                  color: Color.lerp(
                    VideoEditorGlass.defaultColor,
                    VineTheme.error,
                    active,
                  )!,
                  child: const SizedBox.square(
                    dimension: _size,
                    child: Center(
                      child: DivineIcon(
                        icon: .trash,
                        size: _iconSize,
                        color: VineTheme.whiteText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
