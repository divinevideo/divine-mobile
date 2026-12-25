// ABOUTME: Moves the shape mask that limits a video effect between the mask
// ABOUTME: editor, the editor timeline, the exported video and the frames the
// ABOUTME: preview player and the export draw effects on.

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:collection/collection.dart' show IterableExtension;
import 'package:openvine/extensions/animation_curve_easing.dart';
import 'package:openvine/extensions/clip_keyframes.dart';
import 'package:openvine/extensions/layer_animation_storage.dart'
    show ExportLayerMapping;
import 'package:openvine/extensions/layer_mask_export.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart'
    show LoopWrapDisplay;
import 'package:pro_image_editor/pro_image_editor.dart'
    show AnimationCurve, LayerMask, LayerMaskKeyframe, LayerMaskShape;
import 'package:pro_video_editor/pro_video_editor.dart'
    show CustomVideoEffect, LayerShapeMask, LayerShapeMaskKeyframe, VideoEffect;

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
    points: points,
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

  /// This mask as it is [time] into its keyframes, without keyframes: its own
  /// values when it has none; with them, the first one's before the first
  /// keyframe, the last one's after the last, and in between a mix of the two
  /// around it along the earlier one's curve, as pro_video_editor draws it.
  LayerShapeMask atKeyframeTime(Duration time) {
    if (keyframes.isEmpty) return this;
    LayerShapeMask at(LayerShapeMaskKeyframe keyframe) => copyWith(
      center: keyframe.center,
      size: keyframe.size,
      rotation: keyframe.rotation,
      feather: keyframe.feather,
      keyframes: const [],
    );
    final sorted = keyframes.sortedBy((keyframe) => keyframe.time);
    if (time <= sorted.first.time) return at(sorted.first);
    if (time >= sorted.last.time) return at(sorted.last);
    final index = sorted.lastIndexWhere((keyframe) => keyframe.time <= time);
    final from = sorted[index];
    final to = sorted[index + 1];
    final span = (to.time - from.time).inMicroseconds;
    if (span <= 0) return at(to);
    final eased = from.curve.ease((time - from.time).inMicroseconds / span);
    double mix(double a, double b) => a + (b - a) * eased;
    return copyWith(
      center: Offset(
        mix(from.center.dx, to.center.dx),
        mix(from.center.dy, to.center.dy),
      ),
      size: Size(
        math.max(0, mix(from.size.width, to.size.width)),
        math.max(0, mix(from.size.height, to.size.height)),
      ),
      rotation: mix(from.rotation, to.rotation),
      feather: math.max(0, mix(from.feather, to.feather)),
      keyframes: const [],
    );
  }

  /// This mask, measured in the frame of a clip of [videoAspectRatio], moved
  /// back by [motion], so it stays where it is on screen once the clip's
  /// frame is moved by [motion] (see [clipMotionMatrix]).
  LayerShapeMask undoingClipMotion(
    ClipMotion motion, {
    required double videoAspectRatio,
  }) {
    if (motion == stillClipMotion) return this;
    // Measured in a frame one high, so a turn keeps the shape's proportions.
    final width = videoAspectRatio;
    final scale = math.max(motion.scale, _smallestClipScale);
    final cos = math.cos(-motion.rotation);
    final sin = math.sin(-motion.rotation);
    Offset place(Offset center) {
      final dx = (center.dx - 0.5 - motion.offset.dx) * width / scale;
      final dy = (center.dy - 0.5 - motion.offset.dy) / scale;
      return Offset(
        0.5 + (dx * cos - dy * sin) / width,
        0.5 + dx * sin + dy * cos,
      );
    }

    return copyWith(
      center: place(center),
      size: size / scale,
      rotation: rotation - motion.rotation,
      feather: feather / scale,
      keyframes: [
        for (final keyframe in keyframes)
          keyframe.copyWith(
            center: place(keyframe.center),
            size: keyframe.size / scale,
            rotation: keyframe.rotation - motion.rotation,
            feather: keyframe.feather / scale,
          ),
      ],
    );
  }
}

/// The smallest scale a clip's motion is undone at: a clip moved to nothing
/// shows nothing, whatever the mask.
const _smallestClipScale = 1e-3;

/// How far apart [previewEffectMaskPieces] takes a mask on a moving clip: a
/// frame at 30 fps, the rate Divine records at.
const _movingClipMaskStep = Duration(microseconds: 33333);

/// The shape mask of an effect from [start] to [end] on the editor timeline,
/// or to the end of [clips] when [end] is null, as the preview player draws
/// it, in pieces that each hold from `from` on the player's timeline until
/// the next one.
///
/// The player draws effects on the file under the playhead before the canvas
/// crops it and moves it by the clip's keyframes, while the export draws them
/// on the frame it composes the moved clips into. So each clip's piece is
/// moved into that clip's full frame (see
/// [EffectShapeMask.placedInVideoFrame]) and back by the clip's motion (see
/// [EffectShapeMask.undoingClipMotion]), taken every frame while the clip
/// moves. A rendered transition in [seams] is already cut to the video's
/// shape and moved, so its piece keeps the mask as it is.
///
/// The keyframes of every piece count from [playerStart], where the effect
/// starts on the player's timeline, through [toPlayer], which maps a time on
/// the editor timeline onto it.
List<({Duration from, LayerShapeMask mask})> previewEffectMaskPieces(
  LayerShapeMask mask, {
  required Duration start,
  required Duration? end,
  required Duration playerStart,
  required List<DivineVideoClip> clips,
  required List<({Duration start, Duration end})> seams,
  required Duration Function(Duration editorTime) toPlayer,
}) {
  if (clips.isEmpty) return const [];
  final until = end ?? LoopWrapDisplay.fromClips(clips).displayTotal(clips);
  final targetAspectRatio = clips.first.targetAspectRatio.value;
  bool isSeam(Duration time) =>
      seams.any((seam) => time >= seam.start && time < seam.end);
  final boundaries = {
    start,
    for (final time in [
      ...clipStartsOnTimeline(clips),
      for (final seam in seams) ...[seam.start, seam.end],
    ])
      if (time > start && time < until) time,
  }.toList()..sort();

  // Each stretch of one clip, or of one transition (null).
  final stretches = <({Duration from, Duration to, DivineVideoClip? clip})>[];
  for (var i = 0; i < boundaries.length; i++) {
    final from = boundaries[i];
    final to = i + 1 < boundaries.length ? boundaries[i + 1] : until;
    final clip = isSeam(from)
        ? null
        : clipFrameAtTimelinePosition(clips, from)?.clip;
    if (stretches.isNotEmpty && stretches.last.clip?.id == clip?.id) {
      final last = stretches.removeLast();
      stretches.add((from: last.from, to: to, clip: last.clip));
    } else {
      stretches.add((from: from, to: to, clip: clip));
    }
  }

  final timed = mask.retimedOnto(
    editorStart: start,
    renderedStart: playerStart,
    toRendered: toPlayer,
  );
  LayerShapeMask inClipFrame(LayerShapeMask mask, DivineVideoClip clip) =>
      mask.placedInVideoFrame(
        videoAspectRatio: clip.videoAspectRatio,
        targetAspectRatio: targetAspectRatio,
      );

  return [
    for (final stretch in stretches)
      (
        from: toPlayer(stretch.from),
        mask: switch (stretch.clip) {
          null => timed,
          final clip when clip.keyframes.length < 2 =>
            inClipFrame(
              timed,
              clip,
            ).undoingClipMotion(
              clip.motionAt(Duration.zero),
              videoAspectRatio: clip.videoAspectRatio,
            ),
          final clip => _onMovingClip(
            timed,
            clip: clip,
            clips: clips,
            from: stretch.from,
            to: stretch.to,
            playerStart: playerStart,
            toPlayer: toPlayer,
            inClipFrame: inClipFrame,
          ),
        },
      ),
  ];
}

/// [mask], its keyframes already counted from [playerStart] on the player's
/// timeline, on [clip], whose keyframes move it, from [from] to [to] on the
/// editor timeline: taken every [_movingClipMaskStep], each time in the clip's
/// full frame and moved back by the motion of the frame shown then.
///
/// The mask is taken on the player's clock, as every other piece and the
/// export animate it, so it does not jump where an overlap changes the pace.
LayerShapeMask _onMovingClip(
  LayerShapeMask mask, {
  required DivineVideoClip clip,
  required List<DivineVideoClip> clips,
  required Duration from,
  required Duration to,
  required Duration playerStart,
  required Duration Function(Duration editorTime) toPlayer,
  required LayerShapeMask Function(LayerShapeMask, DivineVideoClip) inClipFrame,
}) {
  final last = to - const Duration(microseconds: 1);
  final times = [
    for (var time = from; time < last; time += _movingClipMaskStep) time,
    last,
  ];
  final keyframes = [
    for (final time in times)
      if (clipFrameAtTimelinePosition(clips, time) case final frame?)
        if (inClipFrame(
              mask.atKeyframeTime(toPlayer(time) - playerStart),
              clip,
            ).undoingClipMotion(
              clip.motionAt(frame.sourceTime),
              videoAspectRatio: clip.videoAspectRatio,
            )
            case final moved)
          LayerShapeMaskKeyframe(
            time: toPlayer(time) - playerStart,
            center: moved.center,
            size: moved.size,
            rotation: moved.rotation,
            feather: moved.feather,
          ),
  ];
  return mask.copyWith(keyframes: keyframes);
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
