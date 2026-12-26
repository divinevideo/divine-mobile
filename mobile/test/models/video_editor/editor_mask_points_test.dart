import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/models/video_editor/editor_mask.dart';
import 'package:openvine/models/video_editor/editor_mask_points.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  const boxSize = Size(200, 400);
  const triangle = [Offset(20, 40), Offset(180, 80), Offset(60, 360)];

  void expectPoints(List<Offset> actual, List<Offset> expected) {
    expect(actual, hasLength(expected.length));
    for (final (index, point) in expected.indexed) {
      expect(actual[index].dx, closeTo(point.dx, 1e-6));
      expect(actual[index].dy, closeTo(point.dy, 1e-6));
    }
  }

  group('editorMaskToDraw', () {
    test('covers the whole item and keeps the edge and the inversion', () {
      const star = LayerMask(
        shape: LayerMaskShape.star,
        center: Offset(0.2, 0.3),
        rotation: 1,
        feather: 0.2,
        invert: true,
      );

      expect(
        editorMaskToDraw(star),
        const LayerMask(
          shape: LayerMaskShape.custom,
          size: Size(1, 1),
          feather: 0.2,
          invert: true,
        ),
      );
    });

    test('keeps the keyframes of the shape before it', () {
      final moving = const LayerMask(
        shape: LayerMaskShape.star,
        rotation: 1,
      ).withKeyframeAt(Duration.zero);

      final drawn = editorMaskToDraw(moving);

      expect(drawn.shape, LayerMaskShape.custom);
      expect(drawn.keyframes, moving.keyframes);
      expect(drawn.rotation, 1);
    });
  });

  group('withEditorMaskPoints', () {
    test('puts the shape through the points and its box around them', () {
      final mask = withEditorMaskPoints(
        editorMaskToDraw(null),
        triangle,
        boxSize: boxSize,
      );

      expectPoints(editorMaskPointsOn(mask, boxSize), triangle);
      expect(mask.center.dx, closeTo(0.5, 1e-9));
      expect(mask.center.dy, closeTo(0.5, 1e-9));
      expect(mask.size.width, closeTo(0.8, 1e-9));
      expect(mask.size.height, closeTo(0.8, 1e-9));
      final bounds = editorMaskPointBounds(mask.points);
      expect(bounds.topLeft.distance, closeTo(0, 1e-9));
      expect(
        (bounds.bottomRight - const Offset(1, 1)).distance,
        lessThan(1e-9),
      );
    });

    test('keeps the points in place on a turned shape', () {
      final turned = withEditorMaskPoints(
        editorMaskToDraw(null).copyWith(rotation: 0.7),
        triangle,
        boxSize: boxSize,
      );

      expect(turned.rotation, 0.7);
      expectPoints(editorMaskPointsOn(turned, boxSize), triangle);
      // Its outline runs through them, too.
      final outline = turned.outline(boxSize);
      final middle = (triangle[0] + triangle[1] + triangle[2]) / 3;
      expect(outline.contains(middle), isTrue);
      expect(outline.contains(const Offset(180, 200)), isFalse);
    });

    test('keeps the box of a line or a dot large enough to scale', () {
      final line = withEditorMaskPoints(
        editorMaskToDraw(null),
        const [Offset(20, 100), Offset(100, 100), Offset(180, 100)],
        boxSize: boxSize,
      );

      expect(line.size.height, editorMaskMinSize);
      expectPoints(editorMaskPointsOn(line, boxSize), const [
        Offset(20, 100),
        Offset(100, 100),
        Offset(180, 100),
      ]);
      expect(scaleEditorMask(line, 1.1).size.width, closeTo(0.88, 1e-9));
    });

    test('keeps the box of a long turned shape small enough to scale', () {
      // A quarter turn lays the height of the box along a very wide item.
      const wide = Size(1000, 100);
      const points = [Offset.zero, Offset(1000, 0), Offset(500, 100)];

      final mask = withEditorMaskPoints(
        editorMaskToDraw(null).copyWith(rotation: math.pi / 2),
        points,
        boxSize: wide,
      );

      expect(mask.size.height, editorMaskMaxSize);
      expectPoints(editorMaskPointsOn(mask, wide), points);
      expect(() => scaleEditorMask(mask, 0.5), returnsNormally);
    });

    test('places the points as the mask shows at the playhead, and leaves its '
        'box to the keyframes', () {
      const second = Duration(seconds: 1);
      final moving =
          const LayerMask(
            shape: LayerMaskShape.custom,
          ).withKeyframes(const [
            LayerMaskKeyframe(time: Duration.zero, size: Size(0.5, 0.4)),
            LayerMaskKeyframe(
              time: Duration(seconds: 2),
              center: Offset(0.7, 0.4),
              size: Size(0.9, 0.7),
              rotation: 1,
            ),
          ]);

      final mask = withEditorMaskPoints(
        moving,
        triangle,
        boxSize: boxSize,
        time: second,
      );

      expect(mask.keyframes, moving.keyframes);
      expect(mask.size, moving.size);
      expectPoints(editorMaskPointsOn(mask.at(second), boxSize), triangle);
    });

    test('places the points where an easing curve shrinks the mask to '
        'nothing', () {
      const time = Duration(milliseconds: 300);
      final springing =
          const LayerMask(
            shape: LayerMaskShape.custom,
          ).withKeyframes(const [
            LayerMaskKeyframe(
              time: Duration.zero,
              size: Size(0.8, 0.8),
              curve: AnimationCurve.elasticOut,
            ),
            LayerMaskKeyframe(
              time: Duration(seconds: 2),
              size: Size(0.1, 0.1),
            ),
          ]);
      expect(springing.at(time).size, Size.zero);

      final mask = withEditorMaskPoints(
        springing,
        triangle,
        boxSize: boxSize,
        time: time,
      );

      expect(mask.at(time).size.shortestSide, greaterThan(0));
      expectPoints(editorMaskPointsOn(mask.at(time), boxSize), triangle);
      expect(mask.keyframes, hasLength(3));
    });

    test('places the points where the mask is nothing right beside a '
        'keyframe', () {
      const time = Duration(milliseconds: 40);
      final springing =
          const LayerMask(
            shape: LayerMaskShape.custom,
          ).withKeyframes(const [
            LayerMaskKeyframe(
              time: Duration.zero,
              size: Size(0.8, 0.8),
              curve: AnimationCurve.elasticInOut,
            ),
            LayerMaskKeyframe(
              time: Duration(milliseconds: 70),
              size: Size(0.05, 0.05),
            ),
          ]);
      expect(springing.at(time).size, Size.zero);

      final mask = withEditorMaskPoints(
        springing,
        triangle,
        boxSize: boxSize,
        time: time,
      );

      expectPoints(editorMaskPointsOn(mask.at(time), boxSize), triangle);
    });

    test('keeps the points of a detached clip narrower than a new shape can '
        'be made', () {
      // What a 9:16 project keeps of a 16:9 clip is a narrow strip of it.
      const clip = Size(1600, 900);
      const thin = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.05, 0.98),
        points: [Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1)],
      );
      final detached = maskForDetachedClip(
        thin,
        boxSize: clip,
        targetAspectRatio: 9 / 16,
      )!;
      expect(detached.size.width, lessThan(editorMaskMinSize));

      final points = editorMaskPointsOn(detached, clip);

      expect(
        points[1].dx - points[0].dx,
        closeTo(detached.size.width * clip.width, 1e-6),
      );
    });

    test('keeps a shape in place that was drawn where its keyframes were '
        'almost nothing', () {
      const time = Duration(milliseconds: 200);
      const drawing = Size(300, 300);
      const narrow = Size(100, 300);
      const square = [
        Offset(30, 30),
        Offset(270, 30),
        Offset(270, 270),
        Offset(30, 270),
      ];
      final shrinking =
          const LayerMask(
            shape: LayerMaskShape.custom,
          ).withKeyframes(const [
            LayerMaskKeyframe(
              time: Duration.zero,
              size: Size(0.8, 0.8),
              curve: AnimationCurve.elasticOut,
            ),
            LayerMaskKeyframe(
              time: Duration(seconds: 2),
              size: Size(0.162, 0.162),
            ),
          ]);
      final drawn = withEditorMaskPoints(
        shrinking,
        square,
        boxSize: drawing,
        time: time,
      );
      final pasted = transferEditorMask(
        drawn,
        from: drawing,
        to: narrow,
      ).at(time);
      expect(pasted.size.height, lessThan(0.001));

      final points = editorMaskPointsOn(pasted, narrow);
      expectPoints(points, const [
        Offset(10, 110),
        Offset(90, 110),
        Offset(90, 190),
        Offset(10, 190),
      ]);
      expect(isCollapsedEditorMask(pasted), isFalse);

      final grown = editorMaskPointBounds(
        editorMaskPointsOn(scaleEditorMask(pasted, 1.1), narrow),
      );
      expect(grown.width, closeTo(88, 1e-6));
      expect(grown.height, closeTo(88, 1e-6));

      final shrunk = editorMaskPointBounds(
        editorMaskPointsOn(scaleEditorMask(pasted, 0.5), narrow),
      );
      expect(shrunk.width, closeTo(40, 1e-6));
      expect(shrunk.height, closeTo(40, 1e-6));
    });

    test('scales a shape by its outline where that reaches out of the '
        'smallest box', () {
      const mask = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size.square(editorMaskMinSize),
        points: [Offset(-5, -5), Offset(7, -5), Offset(7, 7)],
      );
      double sideAt(double factor) =>
          editorMaskExtent(scaleEditorMask(mask, factor)).longestSide;

      expect(sideAt(0.5), closeTo(6 * editorMaskMinSize, 1e-9));
      expect(sideAt(0.001), closeTo(editorMaskMinSize, 1e-9));
      expect(sideAt(1000), closeTo(editorMaskMaxSize, 1e-9));
    });

    test('changes nothing on an item that is not laid out', () {
      final mask = editorMaskToDraw(null);

      expect(
        withEditorMaskPoints(mask, triangle, boxSize: Size.zero),
        same(mask),
      );
    });
  });

  group('isUnfinishedEditorMask', () {
    test('is a custom shape with fewer than three points', () {
      const custom = LayerMask(
        shape: LayerMaskShape.custom,
        points: editorMaskSamplePoints,
      );

      expect(isUnfinishedEditorMask(unfinishedEditorMask), isTrue);
      expect(
        isUnfinishedEditorMask(
          custom.copyWith(points: editorMaskSamplePoints.sublist(0, 2)),
        ),
        isTrue,
      );
      expect(isUnfinishedEditorMask(custom), isFalse);
      expect(
        isUnfinishedEditorMask(const LayerMask(shape: LayerMaskShape.star)),
        isFalse,
      );
      expect(isUnfinishedEditorMask(null), isFalse);
    });
  });
}
