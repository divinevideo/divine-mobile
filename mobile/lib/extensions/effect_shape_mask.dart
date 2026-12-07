// ABOUTME: Moves the shape mask that limits a video effect between the mask
// ABOUTME: editor, the editor timeline, the exported video and the frames the
// ABOUTME: preview player and the export draw effects on.

import 'dart:ui' show Offset, Rect, Size;

import 'package:openvine/extensions/layer_animation_storage.dart'
    show ExportLayerMapping;
import 'package:openvine/extensions/layer_mask_export.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show AnimationCurve, LayerMask, LayerMaskKeyframe, LayerMaskShape;
import 'package:pro_video_editor/pro_video_editor.dart'
    show CustomVideoEffect, LayerShapeMask, VideoEffect;

/// The shape mask of a video effect (`EditorVideoEffect.shapeMask`).
///
/// It is measured in fractions of the frame the canvas shows, the part of the
/// video the export keeps, as a timeline clip's mask is, and its keyframes
/// count from the effect's start on the editor timeline.
extension EffectShapeMask on LayerShapeMask {
  /// This mask as the mask editor edits it.
  LayerMask toLayerMask() => LayerMask(
    // The packages share the shapes and their names.
    shape: LayerMaskShape.values.byName(shape.name),
    center: center,
    size: size,
    rotation: rotation,
    feather: feather,
    cornerRadius: cornerRadius,
    invert: invert,
    keyframes: [
      for (final keyframe in keyframes)
        LayerMaskKeyframe(
          time: keyframe.time,
          center: keyframe.center,
          size: keyframe.size,
          rotation: keyframe.rotation,
          feather: keyframe.feather,
          // The packages share the thirteen curves and their names.
          curve: AnimationCurve.values.byName(keyframe.curve.name),
        ),
    ],
  );

  /// This mask with its keyframes [shift] later, each staying where it was on
  /// the video when the effect's start moves [shift] earlier. Itself when it
  /// has no keyframes or [shift] is zero.
  LayerShapeMask shiftedBy(Duration shift) {
    if (keyframes.isEmpty || shift == Duration.zero) return this;
    return copyWith(
      keyframes: [
        for (final keyframe in keyframes)
          keyframe.copyWith(time: keyframe.time + shift),
      ],
    );
  }

  /// This mask with its keyframes counted from [renderedStart] on another
  /// timeline instead of from [editorStart] on the editor's, through
  /// [toRendered], which maps a time on the editor timeline onto it.
  ///
  /// An overlap transition plays two clips at once, so the exported video
  /// runs at half the editor's pace through it; each keyframe lands on the
  /// frame the editor shows it on.
  LayerShapeMask retimedOnto({
    required Duration editorStart,
    required Duration renderedStart,
    required Duration Function(Duration editorTime) toRendered,
  }) {
    if (keyframes.isEmpty) return this;
    return copyWith(
      keyframes: [
        for (final keyframe in keyframes)
          keyframe.copyWith(
            time: toRendered(editorStart + keyframe.time) - renderedStart,
          ),
      ],
    );
  }

  /// This mask, measured in the frame the canvas shows, measured in [frame]
  /// instead, of which that frame is the part [kept].
  ///
  /// Both are in pixels, so a shape keeps its own proportions and turn, and
  /// its softness its length.
  LayerShapeMask placedIn({required Rect kept, required Size frame}) {
    if (frame.isEmpty || kept.isEmpty || kept == Offset.zero & frame) {
      return this;
    }
    Offset place(Offset center) => Offset(
      (kept.left + center.dx * kept.width) / frame.width,
      (kept.top + center.dy * kept.height) / frame.height,
    );
    Size scale(Size size) => Size(
      size.width * kept.width / frame.width,
      size.height * kept.height / frame.height,
    );
    final softness = kept.shortestSide / frame.shortestSide;
    return copyWith(
      center: place(center),
      size: scale(size),
      feather: feather * softness,
      keyframes: [
        for (final keyframe in keyframes)
          keyframe.copyWith(
            center: place(keyframe.center),
            size: scale(keyframe.size),
            feather: keyframe.feather * softness,
          ),
      ],
    );
  }

  /// This mask, measured in the frame the canvas shows, measured in a frame
  /// of [videoAspectRatio] instead, which the canvas crops to
  /// [targetAspectRatio] around its centre.
  ///
  /// That is the frame the preview player draws its effects on: the file
  /// under the playhead, before the canvas cuts it to the composition's
  /// shape.
  LayerShapeMask placedInVideoFrame({
    required double videoAspectRatio,
    required double targetAspectRatio,
  }) {
    final frame = Size(videoAspectRatio, 1);
    return placedIn(
      kept: ExportLayerMapping.keptRect(frame, targetAspectRatio),
      frame: frame,
    );
  }
}

/// A mask from the mask editor as a video effect keeps it (see
/// [EffectShapeMask]).
extension LayerMaskAsEffectShapeMask on LayerMask {
  /// This mask as the shape mask of a video effect; its keyframes already
  /// count from the effect's start.
  LayerShapeMask toEffectShapeMask() =>
      divineShapeMaskForExport(origin: Duration.zero);
}

/// [effects] and [customEffects], timed on the exported video, with their
/// shape masks moved from the frame the canvas shows into [frame], the frame
/// the export draws effects on, of which the export keeps the middle cropped
/// to [targetAspectRatio], as it lays out a timeline clip's mask
/// (`clipMaskCoverLayers`). Effects without a mask stay as they are.
({List<VideoEffect> effects, List<CustomVideoEffect> customEffects})
effectMasksInFrame({
  required List<VideoEffect> effects,
  required List<CustomVideoEffect> customEffects,
  required Size frame,
  required double targetAspectRatio,
}) {
  final kept = ExportLayerMapping.keptRect(frame, targetAspectRatio);
  return (
    effects: [
      for (final effect in effects)
        if (effect.shapeMask case final mask?)
          effect.copyWith(
            shapeMask: mask.placedIn(kept: kept, frame: frame),
          )
        else
          effect,
    ],
    customEffects: [
      for (final effect in customEffects)
        if (effect.shapeMask case final mask?)
          CustomVideoEffect(
            id: effect.id,
            params: effect.params,
            startTime: effect.startTime,
            endTime: effect.endTime,
            shapeMask: mask.placedIn(kept: kept, frame: frame),
          )
        else
          effect,
    ],
  );
}
