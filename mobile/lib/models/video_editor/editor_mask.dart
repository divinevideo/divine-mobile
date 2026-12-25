// ABOUTME: The shape masks the editor offers: which items take one, what a
// ABOUTME: new mask of each shape looks like, and how far it can be resized
// ABOUTME: and moved.

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/models/video_editor/editor_mask_points.dart';
import 'package:openvine/models/video_editor/sticker_card_layer.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show Layer, LayerMask, LayerMaskShape;

/// The shapes the mask editor offers, in the order it shows them.
const List<LayerMaskShape> editorMaskShapes = [
  LayerMaskShape.custom,
  LayerMaskShape.ellipse,
  LayerMaskShape.rectangle,
  LayerMaskShape.heart,
  LayerMaskShape.star,
  LayerMaskShape.triangle,
  LayerMaskShape.diamond,
  LayerMaskShape.hexagon,
  LayerMaskShape.speechBubble,
  LayerMaskShape.linear,
];

/// How soft an edge the mask editor allows, in fractions of the shorter side
/// of the masked item: up to a fade over half of it.
const double editorMaskMaxFeather = 0.5;

/// The smallest a shape can be made, in fractions of the masked item's box,
/// so it never shrinks out of reach of the fingers resizing it.
const double editorMaskMinSize = 0.05;

/// The longest a side of a shape can be made, in fractions of the matching
/// side of the masked item's box. Turned a quarter, a side lies along the
/// other side of the box, which on a tall video is almost twice as long;
/// that the shape stays on the item ([fitEditorMask]) is what bounds it.
const double editorMaskMaxSize = 3;

/// The softness a new linear mask starts with: a visible gradient, which is
/// what a linear mask is mostly for.
const double editorMaskLinearFeather = 0.15;

/// The corner roundness a new rectangle starts with.
const double editorMaskRectangleCorners = 0.3;

/// The outline that pictures a custom shape before there is one: four uneven
/// corners no other shape has.
const List<Offset> editorMaskSamplePoints = [
  Offset(0.25, 0),
  Offset(1, 0.25),
  Offset(0.75, 1),
  Offset(0, 0.8),
];

/// Whether [layer] can be shown through a shape mask.
///
/// Every overlay can, except two that the export draws natively from their own
/// description rather than from what the canvas shows: a hidden area (blur,
/// pixelate), which covers what lies beneath it, and an audio visualizer. A
/// sticker card ([isStickerCardLayer]) cannot either: it shows whole.
bool canMaskLayer(Layer? layer) =>
    layer != null &&
    !isCensorLayer(layer) &&
    !AudioVisualizerLayerData.isAudioVisualizerLayer(layer) &&
    !isStickerCardLayer(layer);

/// Moves a timeline mask from the cropped export frame into the full box of
/// a detached clip. Keeping the same normalized coordinates would stretch a
/// circle when the source and project have different aspect ratios.
///
/// Its keyframes move with it, each the same way.
LayerMask? maskForDetachedClip(
  LayerMask? mask, {
  required Size boxSize,
  required double targetAspectRatio,
}) {
  if (mask == null || boxSize.isEmpty) return mask;
  final frame = ExportLayerMapping.keptRect(boxSize, targetAspectRatio);
  LayerMask moved(LayerMask still) => still.copyWith(
    center: Offset(
      (frame.left + still.center.dx * frame.width) / boxSize.width,
      (frame.top + still.center.dy * frame.height) / boxSize.height,
    ),
    size: Size(
      still.size.width * frame.width / boxSize.width,
      still.size.height * frame.height / boxSize.height,
    ),
    feather: still.feather * frame.shortestSide / boxSize.shortestSide,
  );
  return _withEachKeyframe(mask, moved);
}

/// Moves a timeline clip's [mask] from the frame an export cropped to [from]
/// keeps onto the one an export cropped to [to] keeps, when the video
/// switches between square and 9:16.
///
/// Both frames are cut from the middle of the clip's picture, whose shape is
/// [videoAspectRatio], so the shape is placed on the same part of the picture
/// and keeps its proportions. One that would hang off the new frame is kept on
/// it ([fitEditorMask]). Its keyframes move with it, each the same way.
LayerMask? maskForAspectRatioSwitch(
  LayerMask? mask, {
  required double videoAspectRatio,
  required double from,
  required double to,
}) {
  if (mask == null || from == to || videoAspectRatio <= 0) return mask;
  final picture = Size(videoAspectRatio, 1);
  final old = ExportLayerMapping.keptRect(picture, from);
  final next = ExportLayerMapping.keptRect(picture, to);
  Size resized(LayerMask still) => Size(
    still.size.width * old.width / next.width,
    still.size.height * old.height / next.height,
  );
  final shrink = _shrinkWithinSizeLimit(mask, resized);
  LayerMask moved(LayerMask still) => fitEditorMask(
    still.copyWith(
      center: Offset(
        (old.left + still.center.dx * old.width - next.left) / next.width,
        (old.top + still.center.dy * old.height - next.top) / next.height,
      ),
      size: _withinSizeLimits(still.shape, resized(still) * shrink),
      feather: math.min(
        editorMaskMaxFeather,
        still.feather * old.shortestSide / next.shortestSide,
      ),
    ),
    next.size,
  );
  return _withEachKeyframe(mask, moved);
}

/// [size] kept within what a mask of [shape] can have.
///
/// A custom shape is only made smaller, both sides by the same factor, and may
/// be thinner than the others: what was drawn would be stretched otherwise.
Size _withinSizeLimits(LayerMaskShape shape, Size size) =>
    shape == LayerMaskShape.custom
    ? size * math.min(1, editorMaskMaxSize / size.longestSide)
    : clampEditorMaskSize(size);

/// [mask] as it is at each of its keyframes, or throughout without any.
Iterable<LayerMask> _stillsOf(LayerMask mask) => mask.hasKeyframes
    ? mask.keyframes.map((keyframe) => mask.at(keyframe.time))
    : [mask.still];

/// How much smaller a custom [mask] has to be at every keyframe for its
/// [resized] sizes to be within the limit: with a factor for each, one that
/// grows would stop growing. 1 for the other shapes.
double _shrinkWithinSizeLimit(
  LayerMask mask,
  Size Function(LayerMask still) resized,
) => mask.shape != LayerMaskShape.custom
    ? 1
    : _stillsOf(mask).fold(
        1,
        (shrink, still) =>
            math.min(shrink, editorMaskMaxSize / resized(still).longestSide),
      );

/// [mask] with [change] made to its own values and, the same way, to the
/// geometry of each of its keyframes.
LayerMask _withEachKeyframe(
  LayerMask mask,
  LayerMask Function(LayerMask still) change,
) {
  final rest = change(mask.still);
  if (!mask.hasKeyframes) return rest;
  return rest.withKeyframes([
    for (final keyframe in mask.keyframes)
      keyframe.withGeometryOf(change(mask.at(keyframe.time))),
  ]);
}

/// [mask], shaped on an item whose box is [from], moved onto an item whose
/// box is [to].
///
/// Its size is measured in fractions of the box, so carried over as it is a
/// circle on a square sticker would turn into an oval on a wide text. The
/// shape keeps its proportions on screen instead and takes the same share of
/// the shorter side, and is then kept on the new item ([fitEditorMask]). A
/// custom shape that lay on the old item whole does so on the new one too, made
/// smaller by the same factor at every keyframe. Without both boxes it carries
/// over as it is. Its keyframes move with it, each the same way.
LayerMask transferEditorMask(
  LayerMask mask, {
  required Size? from,
  required Size? to,
}) {
  if (from == null || to == null || from.isEmpty || to.isEmpty) return mask;
  final scale = to.shortestSide / from.shortestSide;
  Size resized(LayerMask still) => Size(
    still.size.width * from.width * scale / to.width,
    still.size.height * from.height * scale / to.height,
  );
  bool staysWhole(LayerMask still) =>
      still.shape == LayerMaskShape.custom && _liesOnBox(still, from);

  // One factor throughout, or a shape that only slides would also grow.
  var shrink = _shrinkWithinSizeLimit(mask, resized);
  for (final still in _stillsOf(mask)) {
    if (!staysWhole(still)) continue;
    final reach = _reach(still.copyWith(size: resized(still)), to);
    shrink = math.min(shrink, 1 / math.max(reach.width, reach.height));
  }

  return _withEachKeyframe(mask, (still) {
    final smaller = still.copyWith(
      size: _withinSizeLimits(still.shape, resized(still) * shrink),
    );
    return staysWhole(still)
        ? _keptWholeOnBox(smaller, to)
        : fitEditorMask(smaller, to);
  });
}

/// A mask of [shape] for an item whose box is [boxSize].
///
/// Switching from [previous] keeps where it is, how far it is turned, how
/// soft its edge is and whether it is inverted, and its size between the
/// shapes that have one, made smaller if the new shape, turned like that,
/// would reach off the item. A shape other than a rectangle that was never
/// stretched out of its own proportions takes those of the new shape
/// instead, as long on its longer side, so a circle switched to a hexagon
/// becomes a regular one.
///
/// A new shape has its own proportions on screen, two thirds of the item's
/// shorter side along its longer side: a circle, a heart, a star, a diamond
/// and a bubble as wide as high, a triangle equilateral and a hexagon
/// regular. A new rectangle covers most of the item, with rounded corners.
///
/// A custom shape comes with [editorMaskSamplePoints], to picture it; the one
/// a user places points for starts from [editorMaskToDraw] instead.
LayerMask editorMaskForShape(
  LayerMaskShape shape, {
  required Size boxSize,
  LayerMask? previous,
}) {
  final keepsSize =
      previous != null &&
      previous.shape != LayerMaskShape.linear &&
      shape != LayerMaskShape.linear;
  final mask = LayerMask(
    shape: shape,
    center: previous?.center ?? const Offset(0.5, 0.5),
    size: keepsSize
        ? _switchedSize(previous, shape, boxSize)
        : _defaultSize(shape, boxSize),
    rotation: previous?.rotation ?? 0,
    feather:
        previous?.feather ??
        (shape == LayerMaskShape.linear ? editorMaskLinearFeather : 0),
    cornerRadius: switch (shape) {
      LayerMaskShape.custom => 0,
      _ when previous?.shape == LayerMaskShape.rectangle =>
        previous!.cornerRadius,
      _ => editorMaskRectangleCorners,
    },
    points: shape == LayerMaskShape.custom ? editorMaskSamplePoints : const [],
    invert: previous?.invert ?? false,
  );
  return fitEditorMask(mask, boxSize);
}

Size _defaultSize(LayerMaskShape shape, Size boxSize) {
  if (shape == LayerMaskShape.rectangle) return const Size(0.8, 0.8);
  if (boxSize.isEmpty) return const Size(0.6, 0.6);
  return _proportionalSize(shape, boxSize.shortestSide * 2 / 3, boxSize);
}

/// The size [previous] passes on to a mask of [shape] switched to from it.
Size _switchedSize(LayerMask previous, LayerMaskShape shape, Size boxSize) {
  if (boxSize.isEmpty) return previous.size;
  final width = previous.size.width * boxSize.width;
  final height = previous.size.height * boxSize.height;
  // The box around a custom shape is as long and wide as what was traced, not
  // something it was stretched to, so only a rectangle fills it.
  if (previous.shape == LayerMaskShape.custom) {
    return shape == LayerMaskShape.rectangle
        ? previous.size
        : _proportionalSize(shape, math.max(width, height), boxSize);
  }
  final proportions = _aspectRatio(previous.shape);
  // A rectangle has no proportions of its own: a new one fills most of the
  // item, whatever the item's shape.
  if (previous.shape == LayerMaskShape.rectangle ||
      height <= 0 ||
      ((width / height) - proportions).abs() > proportions * 1e-6) {
    return previous.size;
  }
  return _proportionalSize(shape, math.max(width, height), boxSize);
}

/// A size of [shape] in its own proportions on a box of [boxSize], [longer]
/// pixels along its longer side.
Size _proportionalSize(LayerMaskShape shape, double longer, Size boxSize) {
  final aspectRatio = _aspectRatio(shape);
  final width = aspectRatio >= 1 ? longer : longer * aspectRatio;
  return Size(
    width / boxSize.width,
    width / aspectRatio / boxSize.height,
  );
}

/// How much wider than high [shape] is in its own proportions: an
/// equilateral triangle, a regular hexagon, and the rest as wide as high.
double _aspectRatio(LayerMaskShape shape) => switch (shape) {
  LayerMaskShape.triangle => 2 / math.sqrt(3),
  LayerMaskShape.hexagon => math.sqrt(3) / 2,
  _ => 1,
};

/// [size] kept within [editorMaskMinSize] and [editorMaskMaxSize] on both
/// sides.
Size clampEditorMaskSize(Size size) => Size(
  size.width.clamp(editorMaskMinSize, editorMaskMaxSize),
  size.height.clamp(editorMaskMinSize, editorMaskMaxSize),
);

/// [mask] scaled by [factor] around its centre, keeping its proportions: it
/// stops where a side runs into a limit. One already past a limit, as on a
/// clip detached from a project of another shape, only scales back towards it.
/// One shrunk to nothing grows from the smallest size.
LayerMask scaleEditorMask(LayerMask mask, double factor) {
  if (isCollapsedEditorMask(mask)) {
    return factor > 1
        ? scaleEditorMask(
            mask.copyWith(size: clampEditorMaskSize(mask.size)),
            factor,
          )
        : mask;
  }
  final largest = math.max(mask.size.width, mask.size.height);
  final smallest = math.min(mask.size.width, mask.size.height);
  final lowest = math.min(1.0, editorMaskMinSize / smallest);
  final highest = math.max(1.0, editorMaskMaxSize / largest);
  final clamped = factor.clamp(lowest, highest);
  return mask.copyWith(size: mask.size * clamped);
}

/// [mask] kept on an item whose box is [boxSize].
///
/// A shape whose turned outline reaches further than the item is shrunk
/// around its centre until it fits, and one hanging over an edge is moved
/// back onto the item just far enough. Moving, turning and pinching a shape
/// all run through this, so it never leaves the item it masks; pinching one
/// bigger against an edge pushes it away from that edge. A linear mask is a
/// line across the whole item, so only its centre is kept on it.
///
/// A custom shape may be drawn around the item and hang off it, so it keeps
/// its size and only stops before its outline leaves the item altogether.
LayerMask fitEditorMask(LayerMask mask, Size boxSize) {
  if (boxSize.isEmpty) return mask;
  if (mask.shape == LayerMaskShape.custom) {
    final outline = editorMaskOutlineOn(mask, boxSize);
    if (outline.isEmpty) return mask;
    final dx = outline.map((point) => point.dx);
    final dy = outline.map((point) => point.dy);
    final (left, right) = (dx.reduce(math.min), dx.reduce(math.max));
    final (top, bottom) = (dy.reduce(math.min), dy.reduce(math.max));
    // What brings all of it back onto the item, none when it lies there or is
    // too large to.
    final wholly =
        right - left <= boxSize.width && bottom - top <= boxSize.height
        ? Offset(
            left < 0 ? -left : math.min(0, boxSize.width - right),
            top < 0 ? -top : math.min(0, boxSize.height - bottom),
          )
        : null;
    // Far enough on the item to still show a bit of it, or all of a shape
    // thinner than that, which may lie along an edge.
    final insetX = math.min(
      editorMaskMinSize * boxSize.width,
      right - left,
    );
    final insetY = math.min(
      editorMaskMinSize * boxSize.height,
      bottom - top,
    );
    final partly = editorMaskWayOnto(
      Rect.fromLTRB(
        insetX,
        insetY,
        boxSize.width - insetX,
        boxSize.height - insetY,
      ),
      outline,
    );
    // The shorter one, so a shape in a corner does not jump away from the edge
    // it crosses.
    final way = wholly != null && wholly.distance < partly.distance
        ? wholly
        : partly;
    if (way == Offset.zero) return mask;
    return mask.copyWith(
      center:
          mask.center + Offset(way.dx / boxSize.width, way.dy / boxSize.height),
    );
  }
  return _keptWholeOnBox(mask, boxSize);
}

/// [mask] shrunk and moved until its whole outline lies on a box of [boxSize];
/// a linear one only has its centre kept there.
LayerMask _keptWholeOnBox(LayerMask mask, Size boxSize) {
  var fitted = mask;
  var reach = Rect.zero;
  if (mask.shape != LayerMaskShape.linear) {
    reach = _reach(mask, boxSize);
    final largest = math.max(reach.width, reach.height);
    if (largest > 1) {
      fitted = mask.copyWith(
        size: _withinSizeLimits(mask.shape, mask.size / largest),
      );
      reach = _reach(fitted, boxSize);
    }
  }
  return fitted.copyWith(
    center: Offset(
      mask.center.dx.clamp(-reach.left, math.max(-reach.left, 1 - reach.right)),
      mask.center.dy.clamp(-reach.top, math.max(-reach.top, 1 - reach.bottom)),
    ),
  );
}

/// [mask] kept on an item whose box is [boxSize] ([fitEditorMask]), at each of
/// its keyframes too.
LayerMask fitEditorMaskKeyframes(LayerMask mask, Size boxSize) =>
    _withEachKeyframe(mask, (still) => fitEditorMask(still, boxSize));

/// [mask] resized towards [size] on an item whose box is [boxSize], around
/// its centre and only as far as its turned outline stays on the item.
///
/// A side handle dragged past the item's edge therefore stops where the shape
/// touches it.
LayerMask resizeEditorMask(LayerMask mask, Size size, {required Size boxSize}) {
  final target = mask.copyWith(size: clampEditorMaskSize(size));
  if (mask.shape == LayerMaskShape.linear ||
      boxSize.isEmpty ||
      _liesOnBox(target, boxSize)) {
    return target;
  }
  // The shape fits at the start of the way to [size] and stops fitting
  // somewhere along it; the furthest point that still fits is searched for.
  final start = fitEditorMask(mask, boxSize);
  var fits = 0.0;
  var overflows = 1.0;
  for (var step = 0; step < 24; step++) {
    final middle = (fits + overflows) / 2;
    final resized = start.copyWith(
      size: Size.lerp(start.size, target.size, middle),
    );
    if (_liesOnBox(resized, boxSize)) {
      fits = middle;
    } else {
      overflows = middle;
    }
  }
  return start.copyWith(size: Size.lerp(start.size, target.size, fits));
}

/// Whether the turned outline of [mask] lies on a box of [boxSize].
bool _liesOnBox(LayerMask mask, Size boxSize) {
  // Room for rounding, so a shape resting on an edge counts as on the box.
  const slack = 1e-9;
  final reach = _reach(mask, boxSize).shift(mask.center);
  return reach.left >= -slack &&
      reach.right <= 1 + slack &&
      reach.top >= -slack &&
      reach.bottom <= 1 + slack;
}

/// How far the turned shape of [mask] reaches from its centre to each side of
/// the box, in fractions of [boxSize].
Rect _reach(LayerMask mask, Size boxSize) {
  if (mask.shape == LayerMaskShape.custom && mask.points.isNotEmpty) {
    // Its points need not fill its box, nor stay in it, and round corners pull
    // the outline in from them.
    final bounds = editorMaskPointBounds(
      editorMaskOutlineOn(mask.copyWith(center: Offset.zero), boxSize),
    );
    return Rect.fromLTRB(
      bounds.left / boxSize.width,
      bounds.top / boxSize.height,
      bounds.right / boxSize.width,
      bounds.bottom / boxSize.height,
    );
  }
  final width = mask.size.width * boxSize.width / 2;
  final height = mask.size.height * boxSize.height / 2;
  final cos = math.cos(mask.rotation).abs();
  final sin = math.sin(mask.rotation).abs();
  final (x, y) = mask.shape == LayerMaskShape.ellipse
      ? (
          math.sqrt(math.pow(width * cos, 2) + math.pow(height * sin, 2)),
          math.sqrt(math.pow(width * sin, 2) + math.pow(height * cos, 2)),
        )
      // The bounds of the box the shape fills, which no other shape reaches
      // past: each fills its box, and only an ellipse is measured exactly.
      : (width * cos + height * sin, width * sin + height * cos);
  return Rect.fromCenter(
    center: Offset.zero,
    width: 2 * x / boxSize.width,
    height: 2 * y / boxSize.height,
  );
}
