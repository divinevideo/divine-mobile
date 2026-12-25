// ABOUTME: The points of a custom shape mask on screen: which one a touch
// ABOUTME: lands on, and how they and the lines between them are drawn.

import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';
import 'package:openvine/models/video_editor/editor_mask_points.dart';

/// How close, in screen pixels, a touch has to land to a point to grab it.
///
/// Closer than to a side handle: a shape has many points, and between them
/// there has to be room to place another or to move the whole shape.
const double maskPointTouchRadius = 24;

/// The shortest an edge can be on screen, in pixels, to offer the handle in
/// its middle that adds a point: shorter, it would crowd the points at its
/// ends.
const double maskEdgeHandleMinLength = 56;

const double _pointRadius = 7;
const double _selectedPointRadius = 10;
const double _edgeHandleRadius = 4;

/// What a touch lands on among the points of a custom shape.
///
/// [index] is the point itself or, with [isOnEdge], the point the touched
/// edge starts from.
typedef MaskPointHit = ({int index, bool isOnEdge});

/// What [touch] lands on among [points], the corners of a closed shape, all
/// in screen pixels: a point or the handle in the middle of an edge,
/// whichever is closer, or `null` for neither.
///
/// Without [includeEdges] only a point counts: a shape being drawn shows no
/// handles on its lines yet.
MaskPointHit? hitMaskPoint(
  List<Offset> points,
  Offset touch, {
  bool includeEdges = true,
}) {
  MaskPointHit? hit;
  var closest = maskPointTouchRadius;
  for (final (index, point) in points.indexed) {
    final distance = (point - touch).distance;
    if (distance <= closest) {
      closest = distance;
      hit = (index: index, isOnEdge: false);
    }
  }
  if (!includeEdges) return hit;
  for (final (index, handle) in maskEdgeHandles(points)) {
    final distance = (handle - touch).distance;
    if (distance < closest) {
      closest = distance;
      hit = (index: index, isOnEdge: true);
    }
  }
  return hit;
}

/// Where the handles that add a point sit among [points], in screen pixels,
/// each with the index of the point its edge starts from.
Iterable<(int, Offset)> maskEdgeHandles(List<Offset> points) sync* {
  for (final (index, middle) in editorMaskEdgeMiddles(points).indexed) {
    final edge = points[(index + 1) % points.length] - points[index];
    if (edge.distance >= maskEdgeHandleMinLength) yield (index, middle);
  }
}

/// The colors the points of a custom shape are drawn in.
typedef MaskPointColors = ({Color line, Color shadow, Color handle});

/// Draws the handles of a closed custom shape through [points], in screen
/// pixels: one on each point, with [selected] larger, and a smaller one on
/// each edge long enough for it.
///
/// With [isRounded] the outline cuts its corners, so the straight lines from
/// point to point are drawn as well, faintly.
void paintMaskPoints(
  Canvas canvas,
  List<Offset> points, {
  required MaskPointColors colors,
  int? selected,
  bool isRounded = false,
}) {
  if (isRounded) {
    canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = colors.line.withValues(alpha: 0.5),
    );
  }
  for (final (_, handle) in maskEdgeHandles(points)) {
    _paintDot(
      canvas,
      handle,
      radius: _edgeHandleRadius,
      fill: colors.line,
      ring: colors.shadow,
    );
  }
  for (final (index, point) in points.indexed) {
    _paintDot(
      canvas,
      point,
      radius: index == selected ? _selectedPointRadius : _pointRadius,
      fill: colors.handle,
      ring: colors.line,
    );
  }
}

void _paintDot(
  Canvas canvas,
  Offset center, {
  required double radius,
  required Color fill,
  required Color ring,
}) {
  canvas
    ..drawCircle(center, radius + 2, Paint()..color = ring)
    ..drawCircle(center, radius, Paint()..color = fill);
}

/// Draws a custom shape while its points are being placed: the points, the
/// lines between them and, once they make a shape, a faint line back to the
/// first one, which grows to say that a tap on it closes the shape.
class MaskDrawingPainter extends CustomPainter {
  /// Creates a [MaskDrawingPainter].
  const MaskDrawingPainter({required this.points, required this.colors});

  /// The points placed so far, in screen pixels.
  final List<Offset> points;

  /// The colors they are drawn in.
  final MaskPointColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final closes = points.length >= editorMaskMinPoints;
    for (final (width, color) in [(4.0, colors.shadow), (2.0, colors.line)]) {
      final paint = Paint()
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color;
      if (closes) {
        canvas.drawLine(
          points.last,
          points.first,
          Paint()
            ..strokeWidth = width
            ..color = color.withValues(alpha: color.a * 0.4),
        );
      }
      canvas.drawPoints(PointMode.polygon, points, paint);
    }
    for (final (index, point) in points.indexed) {
      _paintDot(
        canvas,
        point,
        radius: closes && index == 0 ? _selectedPointRadius : _pointRadius,
        fill: colors.handle,
        ring: colors.line,
      );
    }
  }

  @override
  bool shouldRepaint(MaskDrawingPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.colors != colors;
}
