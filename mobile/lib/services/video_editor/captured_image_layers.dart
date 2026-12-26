// ABOUTME: Places what the editor captured of one layer in the exported video:
// ABOUTME: one image, or one frame sequence when it has several frames, with
// ABOUTME: the glass of a text cut from glass beneath it.

import 'dart:ui' show Size;

import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/extensions/layer_blend_mode.dart';
import 'package:openvine/extensions/layer_keyframes.dart';
import 'package:openvine/extensions/layer_mask_export.dart';
import 'package:openvine/extensions/text_glass_export.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/services/video_editor/image_layer_sequence.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show ExportedLayer;
import 'package:pro_video_editor/pro_video_editor.dart';

/// The overlay the captured [item] renders as: one image, or one frame
/// sequence when it has several frames. A text cut from glass gets one more
/// beneath it, which bends the video through its letters.
List<ImageLayer> capturedImageLayers(
  ExportedLayer item, {
  required Size bodySize,
  required ExportLayerMapping mapping,
  required TransitionTimelineMap timelineMap,
}) {
  final layer = item.layer;
  final offset = exportedLayerTopLeft(
    anchor: layer.offset,
    bodySize: bodySize,
    logicalSize: item.logicalSize,
    mapping: mapping,
  );
  final size = Size(
    item.logicalSize.width * mapping.scale,
    item.logicalSize.height * mapping.scale,
  );
  final animations = [
    ...layer.divineAnimationsForExport(
      bodySize: bodySize,
      logicalSize: item.logicalSize,
      mapping: mapping,
    ),
    // Loops between two keyframes, timed on the output timeline.
    ...layer.divineKeyframeEffectsForExport(timelineMap: timelineMap),
  ];
  // Absolute times on the editor's timeline, read through the clock, so
  // every split frame carries the same motion.
  final keyframes = layer.divineKeyframesForExport(
    bodySize: bodySize,
    logicalSize: item.logicalSize,
    mapping: mapping,
  );
  final keyframeClock = layer.divineKeyframeClockForExport(
    timelineMap: timelineMap,
  );
  final shapeMask = item.divineShapeMaskForExport();
  List<ImageLayer> imagesOf(ExportedLayer shown, {LayerGlass? glass}) {
    final frames = shown.frames;
    final split = frames.length > 1;
    return foldImageLayers(shown, [
      for (final frame in frames)
        ImageLayer(
          image: EditorLayerImage.memory(frame.bytes),
          startTime: timelineMap.editorToOutputOrNull(frame.startTime),
          endTime: timelineMap.editorToOutputOrNull(frame.endTime),
          offset: offset,
          size: size,
          animations: animations,
          keyframes: keyframes,
          keyframeClock: keyframeClock,
          shapeMask: shapeMask,
          glass: glass,
          // The text is blended onto what the glass shows.
          blendMode: glass == null
              ? layer.exportBlendMode
              : LayerBlendMode.normal,
          // A layer without a start or end begins or ends with the video,
          // so the sequence counts its animations over the output's range.
          animationStartTime: split
              ? timelineMap.editorToOutput(layer.startTime ?? Duration.zero)
              : null,
          animationEndTime: split
              ? timelineMap.editorToOutputOrNull(layer.endTime) ??
                    timelineMap.outputDuration
              : null,
        ),
    ]);
  }

  return [
    if (item.glass case final glass?)
      ...imagesOf(
        glass.map,
        glass: glass.divineGlassForExport(mapping: mapping),
      ),
    ...imagesOf(item),
  ];
}
