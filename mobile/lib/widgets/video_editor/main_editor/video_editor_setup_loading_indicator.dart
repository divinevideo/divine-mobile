// ABOUTME: Placeholder shown while the video editor sets up its player
// ABOUTME: Clips the loading picture to the contain-fitted target rect

import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/widgets/video_clip/capture_look_filtered.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_thumbnail.dart';

/// Fills the canvas with the [VideoEditorThumbnail] picture while the editor's
/// video player is still being set up.
class VideoEditorSetupLoadingIndicator extends StatelessWidget {
  /// Creates a [VideoEditorSetupLoadingIndicator].
  const VideoEditorSetupLoadingIndicator({
    required this.renderSize,
    required this.bodySize,
    required this.targetAspectRatio,
    this.look,
    super.key,
  });

  /// Size of the editor's render space.
  final Size renderSize;

  /// Size of the editor body, used to scale the corner radius.
  final Size bodySize;

  /// Aspect ratio the clip is being edited to.
  final model.AspectRatio targetAspectRatio;

  /// The look the first clip was recorded with, if the editor is about to put
  /// it over the video as its filters. The picture is the raw camera picture.
  final CaptureLook? look;

  @override
  Widget build(BuildContext context) {
    // Contain mode: the visible area is targetAspectRatio fitted in renderSize
    final containSize = Size(
      renderSize.height * targetAspectRatio.value,
      renderSize.height,
    );
    final containRadius = Radius.circular(
      VideoEditorConstants.canvasRadius * containSize.width / bodySize.width,
    );

    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.all(containRadius),
        child: SizedBox.fromSize(
          size: containSize,
          child: CaptureLookFiltered(
            look: look,
            child: VideoEditorThumbnail(contentSize: containSize),
          ),
        ),
      ),
    );
  }
}
