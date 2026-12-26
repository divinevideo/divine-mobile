// ABOUTME: Moves the shape masks of an export's video effects from the frame
// ABOUTME: the canvas shows into the frame the renderer draws effects on.

import 'dart:ui' show Size;

import 'package:openvine/extensions/effect_shape_mask.dart';
import 'package:openvine/services/video_editor/clip_mask_render.dart'
    show VideoResolutionReader;
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show
        CustomVideoEffect,
        EditorVideo,
        ProVideoEditor,
        VideoEffect,
        VideoSegment;

Future<Size> _readResolution(EditorVideo video) async =>
    (await ProVideoEditor.instance.getMetadata(video)).resolution;

/// [effects] and [customEffects], timed on the exported video, with their
/// shape masks moved into the frame the renderer composites [segments] into
/// and draws effects on ([VideoEditorRenderService.layerFrameSize]), which
/// the export then crops to [targetAspectRatio]; see [effectMasksInFrame].
///
/// [frameSize] is that frame when the caller has read it already, and
/// [fallbackSize] the frame of a render without segments. Returns the effects
/// as they are when none has a mask, without reading anything.
Future<({List<VideoEffect> effects, List<CustomVideoEffect> customEffects})>
withEffectMasksInRenderFrame({
  required List<VideoEffect> effects,
  required List<CustomVideoEffect> customEffects,
  required List<VideoSegment> segments,
  required Size fallbackSize,
  required double targetAspectRatio,
  Size? frameSize,
  VideoResolutionReader readResolution = _readResolution,
}) async {
  final hasMask =
      effects.any((effect) => effect.shapeMask != null) ||
      customEffects.any((effect) => effect.shapeMask != null);
  if (!hasMask) return (effects: effects, customEffects: customEffects);
  final frame =
      frameSize ??
      (segments.isEmpty
          ? fallbackSize
          : VideoEditorRenderService.layerFrameSize([
              for (final segment in segments)
                await readResolution(segment.video),
            ]));
  return effectMasksInFrame(
    effects: effects,
    customEffects: customEffects,
    frame: frame,
    targetAspectRatio: targetAspectRatio,
  );
}
