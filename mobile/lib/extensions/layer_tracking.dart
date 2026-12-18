// ABOUTME: Turns the path of a tracked object into a layer's keyframes, or the
// ABOUTME: path an effect's centre follows, so either follows the object it
// ABOUTME: was pinned to (#9848, #11691).

import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/layer_track_target.dart';
import 'package:openvine/models/video_editor/track_frame_mapping.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show Layer, LayerKeyframe, LayerPlacement;
import 'package:pro_video_editor/pro_video_editor.dart'
    show ObjectTrackSample, VideoObjectTrack;

/// Where a layer following a tracked object is at one moment.
@visibleForTesting
typedef TrackedPose = ({
  Duration time,
  Offset offset,
  double scale,
  double rotation,
  double opacity,
});

/// The keyframes that pin [layer] to the object [track] followed through
/// [target], or `null` when the track covers less than two frames of the
/// stretch the layer follows it for.
///
/// The layer keeps where it sits against the object at the marked moment:
/// a label above someone's head stays above it, and grows and shrinks with
/// them as they come closer or walk away. Its turn and its opacity stay what
/// [placementAt] gives at each moment, so a keyframed fade or spin plays on,
/// and its size is that size times how much the object grew. [placementAt]
/// is where the layer shows at an editor time without the track: its
/// keyframes, or its own placement when it has none.
///
/// The path is cut down to as few keyframes as keep the layer within
/// [tolerance] canvas pixels of it (see [simplifyTrackedPoses]); they ease
/// linearly, since between two of them a straight line is what the track
/// found. Keyframes
/// the layer had inside the tracked stretch give way to the track's; those
/// outside it stay, and the layer moves between them and the track as
/// between any two keyframes. Before and after the stretch the layer holds
/// the track's first and last place, as a layer holds still before its first
/// keyframe and after its last.
List<LayerKeyframe>? trackedLayerKeyframes({
  required Layer layer,
  required VideoObjectTrack track,
  required LayerTrackTarget target,
  required TrackFrameMapping mapping,
  required LayerPlacement Function(Duration editorTime) placementAt,
  double tolerance = VideoEditorConstants.trackingKeyframeTolerance,
  double referenceSize = VideoEditorConstants.trackingKeyframeReferenceSize,
}) {
  final marked = track.anchor ?? _closestTo(track.samples, track.anchorTime);
  if (marked == null) return null;
  final anchorPlacement = placementAt(target.editorTimeAt(marked.time));
  final objectAtAnchor = mapping.layerOffsetOf(marked.center);
  final fromObject = anchorPlacement.offset - objectAtAnchor;

  final poses = <TrackedPose>[];
  for (final sample in track.samples) {
    final time = target.editorTimeAt(sample.time);
    if (time < target.start || time > target.end) continue;
    if (poses.isNotEmpty && time <= poses.last.time) continue;
    final own = placementAt(time);
    poses.add((
      time: time,
      offset: mapping.layerOffsetOf(sample.center) + fromObject * sample.scale,
      scale: own.scale * sample.scale,
      rotation: own.rotation,
      opacity: own.opacity,
    ));
  }
  if (poses.length < 2) return null;

  final kept = simplifyTrackedPoses(
    poses,
    tolerance: tolerance,
    referenceSize: referenceSize,
  );
  final origin = layer.keyframeOrigin;
  final from = poses.first.time - VideoEditorConstants.keyframeTolerance;
  final to = poses.last.time + VideoEditorConstants.keyframeTolerance;
  return [
    for (final keyframe in layer.keyframes)
      if (origin + keyframe.time < from || origin + keyframe.time > to)
        keyframe,
    for (final pose in kept)
      LayerKeyframe(
        time: pose.time - origin,
        offset: pose.offset,
        scale: pose.scale,
        rotation: pose.rotation,
        opacity: pose.opacity,
      ),
  ]..sort((a, b) => a.time.compareTo(b.time));
}

/// The path that pins the centre of an effect starting at [effectStart] on
/// the editor timeline to the object [track] followed through [target], and
/// where the object was on the frame it was marked on; `null` when the track
/// covers less than two frames of the stretch the effect follows it for.
///
/// The centre goes onto the middle of the object, where a fisheye or a swirl
/// is wanted, in shares of the clip's upright frame: the frame the preview
/// and the export draw the effect on, which its `centerX` and `centerY`
/// settings are measured in as well. The path is cut down as a layer's is
/// (see [trackedLayerKeyframes]), to as few places as keep the centre within
/// [tolerance] canvas pixels of it, measured on the canvas [mapping] lays the
/// frame out on. Its times count from [effectStart]. As for a layer's
/// keyframes, places of the [earlier] path inside the tracked stretch give
/// way to the track's, and those outside it stay, so tracking the object
/// again in another clip or after it was lost adds to the path. Before and
/// after its places the centre holds the first and last one.
({EffectCenterPath path, Offset marked})? trackedEffectCenterPath({
  required VideoObjectTrack track,
  required LayerTrackTarget target,
  required TrackFrameMapping mapping,
  required Duration effectStart,
  EffectCenterPath? earlier,
  double tolerance = VideoEditorConstants.trackingKeyframeTolerance,
}) {
  final marked = track.anchor ?? _closestTo(track.samples, track.anchorTime);
  if (marked == null) return null;

  final poses = <TrackedPose>[];
  final centers = <Duration, Offset>{};
  for (final sample in track.samples) {
    final time = target.editorTimeAt(sample.time);
    if (time < target.start || time > target.end) continue;
    if (poses.isNotEmpty && time <= poses.last.time) continue;
    final center = Offset(
      sample.center.dx.clamp(0.0, 1.0),
      sample.center.dy.clamp(0.0, 1.0),
    );
    centers[time] = center;
    poses.add((
      time: time,
      offset: mapping.layerOffsetOf(center),
      scale: 1,
      rotation: 0,
      opacity: 1,
    ));
  }
  if (poses.length < 2) return null;

  final kept = simplifyTrackedPoses(
    poses,
    tolerance: tolerance,
    referenceSize: VideoEditorConstants.trackingKeyframeReferenceSize,
  );
  final from =
      poses.first.time - effectStart - VideoEditorConstants.keyframeTolerance;
  final to =
      poses.last.time - effectStart + VideoEditorConstants.keyframeTolerance;
  return (
    path: EffectCenterPath([
      for (final point in earlier?.points ?? const <EffectCenterPoint>[])
        if (point.time < from || point.time > to) point,
      for (final pose in kept)
        (time: pose.time - effectStart, center: centers[pose.time]!),
    ]),
    marked: Offset(
      marked.center.dx.clamp(0.0, 1.0),
      marked.center.dy.clamp(0.0, 1.0),
    ),
  );
}

/// The fewest of [poses] that a layer moving in straight lines between them
/// keeps within [tolerance] of every pose (Ramer–Douglas–Peucker, on time).
///
/// The first and last pose always stay. A pose is measured against the line
/// between the two kept poses around it: by how far apart the two places are
/// in canvas pixels, plus the scale, turn and opacity differences, each
/// weighed as [referenceSize] pixels per whole unit.
@visibleForTesting
List<TrackedPose> simplifyTrackedPoses(
  List<TrackedPose> poses, {
  required double tolerance,
  required double referenceSize,
}) {
  if (poses.length <= 2) return poses;
  final keep = List<bool>.filled(poses.length, false);
  keep[0] = true;
  keep[poses.length - 1] = true;
  final stretches = <(int, int)>[(0, poses.length - 1)];
  while (stretches.isNotEmpty) {
    final (first, last) = stretches.removeLast();
    if (last - first < 2) continue;
    final a = poses[first];
    final b = poses[last];
    final span = (b.time - a.time).inMicroseconds;
    var worst = -1;
    var worstError = tolerance;
    for (var i = first + 1; i < last; i++) {
      final p = poses[i];
      final t = span == 0 ? 0.0 : (p.time - a.time).inMicroseconds / span;
      final offset = Offset.lerp(a.offset, b.offset, t)!;
      final error =
          (p.offset - offset).distance +
          referenceSize *
              ((p.scale - _lerp(a.scale, b.scale, t)).abs() +
                  (p.rotation - _lerp(a.rotation, b.rotation, t)).abs() +
                  (p.opacity - _lerp(a.opacity, b.opacity, t)).abs());
      if (error > worstError) {
        worstError = error;
        worst = i;
      }
    }
    if (worst < 0) continue;
    keep[worst] = true;
    stretches
      ..add((first, worst))
      ..add((worst, last));
  }
  return [
    for (var i = 0; i < poses.length; i++)
      if (keep[i]) poses[i],
  ];
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

ObjectTrackSample? _closestTo(List<ObjectTrackSample> samples, Duration time) {
  ObjectTrackSample? closest;
  var distance = 0;
  for (final sample in samples) {
    final d = (sample.time - time).inMicroseconds.abs();
    if (closest == null || d < distance) {
      closest = sample;
      distance = d;
    }
  }
  return closest;
}
