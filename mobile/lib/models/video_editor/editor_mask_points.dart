// ABOUTME: The points of a custom shape mask: where they lie on the masked
// ABOUTME: item, and how the mask changes when one is placed, moved or removed.

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:openvine/models/video_editor/editor_mask.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show LayerMask, LayerMaskShape;

/// The fewest points that make a shape.
const int editorMaskMinPoints = 3;

/// The mask of a custom shape nobody has placed a point of yet: it shows
/// nothing of what it masks.
const LayerMask unfinishedEditorMask = LayerMask(shape: LayerMaskShape.custom);

/// Whether [mask] is a custom shape without enough points to be one.
bool isUnfinishedEditorMask(LayerMask? mask) =>
    mask != null &&
    mask.shape == LayerMaskShape.custom &&
    mask.points.length < editorMaskMinPoints;

/// The mask a custom shape is drawn into on an item that has [previous] so
/// far, still without its points (see [withEditorMaskPoints]).
///
/// It covers the whole item, unturned and with square corners, and keeps how
/// soft the edge is and whether it is inverted. Once the mask has keyframes it
/// keeps those too, so the new shape moves along the way the old one did.
LayerMask editorMaskToDraw(LayerMask? previous) {
  if (previous != null && previous.hasKeyframes) {
    return previous.copyWith(
      shape: LayerMaskShape.custom,
      cornerRadius: 0,
      points: const [],
    );
  }
  return LayerMask(
    shape: LayerMaskShape.custom,
    size: const Size(1, 1),
    feather: previous?.feather ?? 0,
    invert: previous?.invert ?? false,
  );
}

/// Where the points of [mask] lie on an item whose box is [boxSize], in pixels
/// of that box. Its own values place them, not its keyframes.
List<Offset> editorMaskPointsOn(LayerMask mask, Size boxSize) {
  final frame = _ShapeFrame(mask, boxSize);
  return [for (final point in mask.points) frame.toItem(point)];
}

/// [mask] with a custom shape through [points], in pixels of the masked
/// item's box of [boxSize], as it shows [time] into its keyframes.
///
/// Without keyframes the shape's box is fitted around the points, so the
/// shape turns and grows around its own middle. With them it stays as it is:
/// it carries the shape from keyframe to keyframe, and a point only moves
/// within it, by the same share at each of them.
LayerMask withEditorMaskPoints(
  LayerMask mask,
  List<Offset> points, {
  required Size boxSize,
  Duration time = Duration.zero,
}) {
  if (boxSize.isEmpty) return mask;
  final frame = _ShapeFrame(mask.at(time), boxSize);
  final fractions = [for (final point in points) frame.toShape(point)];
  if (mask.hasKeyframes || fractions.isEmpty) {
    return mask.copyWith(shape: LayerMaskShape.custom, points: fractions);
  }

  final bounds = editorMaskPointBounds(fractions);
  // Within the limits every shape has, or it could not be scaled any more. A
  // thin shape does not fill its box then, and a very long one reaches out of
  // it, which moves none of its points.
  final size = clampEditorMaskSize(
    Size(bounds.width * mask.size.width, bounds.height * mask.size.height),
  );
  final center = frame.toItem(bounds.center);
  final fitted = mask.copyWith(
    shape: LayerMaskShape.custom,
    center: Offset(center.dx / boxSize.width, center.dy / boxSize.height),
    size: size,
  );
  final fittedFrame = _ShapeFrame(fitted, boxSize);
  return fitted.copyWith(
    points: [for (final point in points) fittedFrame.toShape(point)],
  );
}

/// The smallest rectangle around [points], which must not be empty.
Rect editorMaskPointBounds(List<Offset> points) {
  var bounds = Rect.fromPoints(points.first, points.first);
  for (final point in points.skip(1)) {
    bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
  }
  return bounds;
}

/// The middle of the edge from each of [points] to the next one, the last
/// edge leading back to the first point.
List<Offset> editorMaskEdgeMiddles(List<Offset> points) => [
  for (var i = 0; i < points.length; i++)
    (points[i] + points[(i + 1) % points.length]) / 2,
];

/// Moves points between the masked item's box, in pixels, and the box of the
/// shape on it, in fractions, before the shape is turned.
class _ShapeFrame {
  _ShapeFrame(LayerMask mask, Size boxSize)
    : _pivot = Offset(
        mask.center.dx * boxSize.width,
        mask.center.dy * boxSize.height,
      ),
      // An easing curve that overshoots can shrink a shape to nothing between
      // two keyframes, and nothing can be measured in fractions of that.
      _size = Size(
        math.max(mask.size.width, editorMaskMinSize) * boxSize.width,
        math.max(mask.size.height, editorMaskMinSize) * boxSize.height,
      ),
      _cos = math.cos(mask.rotation),
      _sin = math.sin(mask.rotation);

  final Offset _pivot;
  final Size _size;
  final double _cos;
  final double _sin;

  Offset toItem(Offset point) {
    final dx = (point.dx - 0.5) * _size.width;
    final dy = (point.dy - 0.5) * _size.height;
    return _pivot + Offset(dx * _cos - dy * _sin, dx * _sin + dy * _cos);
  }

  Offset toShape(Offset point) {
    final from = point - _pivot;
    return Offset(
      (from.dx * _cos + from.dy * _sin) / _size.width + 0.5,
      (from.dy * _cos - from.dx * _sin) / _size.height + 0.5,
    );
  }
}
