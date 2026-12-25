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

/// The shortest side a shape's box is measured by, in fractions of the masked
/// item's box. Far below [editorMaskMinSize], as a clip detached from a
/// project of another shape can carry a mask narrower than one can be made.
const double _minMeasuredSize = 0.001;

/// How many straight pieces a round corner is measured in.
const int _curveSteps = 12;

/// Whether [mask] is a custom shape without enough points to be one.
bool isUnfinishedEditorMask(LayerMask? mask) =>
    mask != null &&
    mask.shape == LayerMaskShape.custom &&
    mask.points.length < editorMaskMinPoints;

/// Whether [mask] is too small to tell its points apart, as it is where an
/// easing curve that overshoots shrinks it to nothing between two keyframes.
///
/// A custom shape drawn where its keyframes had almost shrunk that far reaches
/// well out of its box, so what counts is the outline.
bool isCollapsedEditorMask(LayerMask mask) =>
    editorMaskExtent(mask).shortestSide < _minMeasuredSize;

/// How large [mask] is as a fraction of the item, before it is turned: its box,
/// or the outline of a custom shape where that reaches further.
Size editorMaskExtent(LayerMask mask) {
  if (mask.points.isEmpty) return mask.size;
  final bounds = editorMaskPointBounds(mask.points);
  return Size(
    mask.size.width * math.max(1, bounds.width),
    mask.size.height * math.max(1, bounds.height),
  );
}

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

/// The outline of the custom [mask] on an item whose box is [boxSize], as a
/// closed row of points in pixels of that box.
///
/// Round corners are followed as they are drawn: a curve from one edge to the
/// next that only bends towards the point between them (see
/// [LayerMask.cornerRadius]).
List<Offset> editorMaskOutlineOn(LayerMask mask, Size boxSize) {
  final points = editorMaskPointsOn(mask, boxSize);
  if (mask.cornerRadius <= 0 || points.length < editorMaskMinPoints) {
    return points;
  }
  final outline = <Offset>[];
  for (var i = 0; i < points.length; i++) {
    final corner = points[i];
    final previous = points[(i - 1 + points.length) % points.length];
    final next = points[(i + 1) % points.length];
    final from = Offset.lerp(corner, previous, mask.cornerRadius / 2)!;
    final to = Offset.lerp(corner, next, mask.cornerRadius / 2)!;
    for (var step = 0; step <= _curveSteps; step++) {
      final share = step / _curveSteps;
      outline.add(
        Offset.lerp(
          Offset.lerp(from, corner, share),
          Offset.lerp(corner, to, share),
          share,
        )!,
      );
    }
  }
  return outline;
}

/// [mask] with a custom shape through [points], in pixels of the masked
/// item's box of [boxSize], as it shows [time] into its keyframes.
///
/// Without keyframes the shape's box is fitted around the points, so the
/// shape turns and grows around its own middle. With them it stays as it is:
/// it carries the shape from keyframe to keyframe, and a point only moves
/// within it, by the same share at each of them. An easing curve that
/// overshoots can shrink that box to nothing at [time]; the mask then gets a
/// keyframe there with the smallest box, as no point fits into none.
LayerMask withEditorMaskPoints(
  LayerMask mask,
  List<Offset> points, {
  required Size boxSize,
  Duration time = Duration.zero,
}) {
  if (boxSize.isEmpty) return mask;
  final shown = mask.at(time);
  if (mask.hasKeyframes && isCollapsedEditorMask(shown)) {
    return withEditorMaskPoints(
      mask.withKeyframeAt(
        time,
        geometry: shown.copyWith(size: clampEditorMaskSize(shown.size)),
        // Exactly there: changing a keyframe next to it could leave the box
        // empty at [time].
        tolerance: Duration.zero,
      ),
      points,
      boxSize: boxSize,
      time: time,
    );
  }
  final frame = _ShapeFrame(shown, boxSize);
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

/// The shortest way to move the closed outline through [points] until it
/// touches [rect]; [Offset.zero] if it already does or lies around it.
Offset editorMaskWayOnto(Rect rect, List<Offset> points) {
  Offset? shortest;
  void consider(Offset way) {
    final best = shortest;
    if (best == null || way.distanceSquared < best.distanceSquared) {
      shortest = way;
    }
  }

  final corners = [
    rect.topLeft,
    rect.topRight,
    rect.bottomRight,
    rect.bottomLeft,
  ];
  final middle = rect.center;
  // Which way the outline goes around the middle, and how often: where it
  // crosses itself, everything it goes around shows.
  var turns = 0;
  for (var i = 0; i < points.length; i++) {
    final from = points[i];
    final to = points[(i + 1) % points.length];
    if (_crosses(rect, from, to)) return Offset.zero;
    // Apart, the closest two spots of an edge and a rectangle are a corner of
    // one and some spot of the other.
    consider(
      Offset(
            from.dx.clamp(rect.left, rect.right),
            from.dy.clamp(rect.top, rect.bottom),
          ) -
          from,
    );
    for (final corner in corners) {
      consider(corner - _closestOnEdge(from, to, corner));
    }
    if ((from.dy > middle.dy) != (to.dy > middle.dy) &&
        middle.dx <
            from.dx +
                (middle.dy - from.dy) * (to.dx - from.dx) / (to.dy - from.dy)) {
      turns += to.dy > from.dy ? 1 : -1;
    }
  }
  return turns != 0 ? Offset.zero : shortest ?? Offset.zero;
}

/// Whether the edge from [from] to [to] runs through [rect] or touches it.
bool _crosses(Rect rect, Offset from, Offset to) {
  final along = to - from;
  var enters = 0.0;
  var leaves = 1.0;
  for (final (start, step, low, high) in [
    (from.dx, along.dx, rect.left, rect.right),
    (from.dy, along.dy, rect.top, rect.bottom),
  ]) {
    if (step == 0) {
      if (start < low || start > high) return false;
      continue;
    }
    final toLow = (low - start) / step;
    final toHigh = (high - start) / step;
    enters = math.max(enters, math.min(toLow, toHigh));
    leaves = math.min(leaves, math.max(toLow, toHigh));
  }
  return enters <= leaves;
}

/// The spot closest to [point] on the edge from [from] to [to].
Offset _closestOnEdge(Offset from, Offset to, Offset point) {
  final along = to - from;
  if (along == Offset.zero) return from;
  final way = point - from;
  final share = (way.dx * along.dx + way.dy * along.dy) / along.distanceSquared;
  return from + along * share.clamp(0.0, 1.0);
}

/// Moves points between the masked item's box, in pixels, and the box of the
/// shape on it, in fractions, before the shape is turned.
class _ShapeFrame {
  _ShapeFrame(LayerMask mask, Size boxSize)
    : _pivot = Offset(
        mask.center.dx * boxSize.width,
        mask.center.dy * boxSize.height,
      ),
      _size = _measured(mask, boxSize),
      _cos = math.cos(mask.rotation),
      _sin = math.sin(mask.rotation);

  /// The box of [mask] in pixels. An easing curve that overshoots can shrink a
  /// shape to nothing between two keyframes, and nothing can be measured in
  /// fractions of that.
  static Size _measured(LayerMask mask, Size boxSize) {
    final smallest = isCollapsedEditorMask(mask) ? _minMeasuredSize : 0.0;
    return Size(
      math.max(mask.size.width, smallest) * boxSize.width,
      math.max(mask.size.height, smallest) * boxSize.height,
    );
  }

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
