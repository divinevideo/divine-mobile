import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/editor_mask.dart';
import 'package:openvine/models/video_editor/editor_mask_points.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  group('maskForDetachedClip', () {
    test('keeps an off-centre turned mask in the cropped part of a tall '
        'source', () {
      const mask = LayerMask(
        shape: LayerMaskShape.rectangle,
        center: Offset(0.6, 0.4),
        rotation: 0.2,
        cornerRadius: 0.3,
        invert: true,
        feather: 0.2,
      );

      final detached = maskForDetachedClip(
        mask,
        boxSize: const Size(1, 2),
        targetAspectRatio: 1,
      )!;

      expect(detached.center, const Offset(0.6, 0.45));
      expect(detached.size, const Size(0.5, 0.25));
      expect(detached.feather, mask.feather);
      expect(detached.rotation, mask.rotation);
      expect(detached.cornerRadius, mask.cornerRadius);
      expect(detached.invert, mask.invert);
      expect(
        maskForDetachedClip(
          null,
          boxSize: const Size(1, 2),
          targetAspectRatio: 1,
        ),
        isNull,
      );
    });

    test('moves every keyframe into the box the same way', () {
      final mask = const LayerMask(shape: LayerMaskShape.ellipse).withKeyframes(
        const [
          LayerMaskKeyframe(time: Duration.zero, center: Offset(0.6, 0.4)),
          LayerMaskKeyframe(
            time: Duration(seconds: 1),
            center: Offset(0.2, 0.8),
            size: Size(1, 1),
            feather: 0.2,
          ),
        ],
      );

      final detached = maskForDetachedClip(
        mask,
        boxSize: const Size(1, 2),
        targetAspectRatio: 1,
      )!;

      expect(detached.keyframes.map((k) => k.time), [
        Duration.zero,
        const Duration(seconds: 1),
      ]);
      expect(detached.keyframes.first.center, const Offset(0.6, 0.45));
      expect(detached.keyframes.last.center, const Offset(0.2, 0.65));
      expect(detached.keyframes.last.size, const Size(1, 0.5));
      expect(detached.keyframes.last.feather, 0.2);
    });
  });

  group('maskForAspectRatioSwitch', () {
    // A 9:16 picture: its square frame is its middle, from 0.21875 to
    // 0.78125 of its height.
    const picture = 9 / 16;
    const square = 1.0;
    const vertical = 9 / 16;

    void expectOffset(Offset actual, Offset expected) {
      expect(actual.dx, closeTo(expected.dx, 1e-9));
      expect(actual.dy, closeTo(expected.dy, 1e-9));
    }

    void expectSize(Size actual, Size expected) {
      expect(actual.width, closeTo(expected.width, 1e-9));
      expect(actual.height, closeTo(expected.height, 1e-9));
    }

    test('keeps a circle round and on the same spot of the picture when the '
        'frame grows to 9:16', () {
      // Half as wide and high as the square frame.
      const mask = LayerMask(
        shape: LayerMaskShape.ellipse,
        center: Offset(0.5, 0.25),
        feather: 0.1,
      );

      final switched = maskForAspectRatioSwitch(
        mask,
        videoAspectRatio: picture,
        from: square,
        to: vertical,
      )!;

      expectOffset(switched.center, const Offset(0.5, 0.359375));
      expectSize(switched.size, const Size(0.5, 0.28125));
      // Both frames are as wide, so the edge stays as soft.
      expect(switched.feather, closeTo(0.1, 1e-9));
      expect(switched.shape, mask.shape);
    });

    test('keeps the proportions of a thin custom shape', () {
      const thin = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.5, 0.06),
        points: [Offset.zero, Offset(1, 0), Offset(0.5, 1)],
      );

      final switched = maskForAspectRatioSwitch(
        thin,
        videoAspectRatio: picture,
        from: square,
        to: vertical,
      )!;
      expectSize(switched.size, const Size(0.5, 0.03375));

      final back = maskForAspectRatioSwitch(
        switched,
        videoAspectRatio: picture,
        from: vertical,
        to: square,
      )!;
      expectSize(back.size, thin.size);
    });

    test('comes back to where it was when switched back', () {
      const mask = LayerMask(
        shape: LayerMaskShape.heart,
        center: Offset(0.4, 0.6),
        size: Size(0.3, 0.3),
        rotation: 0.3,
      );

      final back = maskForAspectRatioSwitch(
        maskForAspectRatioSwitch(
          mask,
          videoAspectRatio: picture,
          from: square,
          to: vertical,
        ),
        videoAspectRatio: picture,
        from: vertical,
        to: square,
      )!;

      expectOffset(back.center, mask.center);
      expectSize(back.size, mask.size);
      expect(back.rotation, mask.rotation);
    });

    test('moves a shape the square frame would cut off back onto it', () {
      // Round on the 9:16 frame, near its top.
      const mask = LayerMask(
        shape: LayerMaskShape.ellipse,
        center: Offset(0.5, 0.1),
        size: Size(0.4, 0.225),
      );

      final switched = maskForAspectRatioSwitch(
        mask,
        videoAspectRatio: picture,
        from: vertical,
        to: square,
      )!;

      expectSize(switched.size, const Size(0.4, 0.4));
      expectOffset(switched.center, const Offset(0.5, 0.2));
    });

    test('moves every keyframe the same way', () {
      final mask = const LayerMask(shape: LayerMaskShape.ellipse).withKeyframes(
        const [
          // Centred, and half as wide and high as the square frame.
          LayerMaskKeyframe(time: Duration.zero),
          LayerMaskKeyframe(
            time: Duration(seconds: 1),
            center: Offset(0.5, 0.25),
          ),
        ],
      );

      final switched = maskForAspectRatioSwitch(
        mask,
        videoAspectRatio: picture,
        from: square,
        to: vertical,
      )!;

      expect(switched.keyframes.map((k) => k.time), [
        Duration.zero,
        const Duration(seconds: 1),
      ]);
      expectOffset(switched.keyframes.first.center, const Offset(0.5, 0.5));
      expectOffset(
        switched.keyframes.last.center,
        const Offset(0.5, 0.359375),
      );
      expectSize(switched.keyframes.last.size, const Size(0.5, 0.28125));
    });

    test('leaves no mask, and a mask on an unchanged frame, as they are', () {
      const mask = LayerMask(shape: LayerMaskShape.star);

      expect(
        maskForAspectRatioSwitch(
          null,
          videoAspectRatio: picture,
          from: square,
          to: vertical,
        ),
        isNull,
      );
      expect(
        maskForAspectRatioSwitch(
          mask,
          videoAspectRatio: picture,
          from: square,
          to: square,
        ),
        same(mask),
      );
    });
  });

  group('canMaskLayer', () {
    test('lets text, stickers and drawings take a mask', () {
      expect(canMaskLayer(TextLayer(text: 'Hi')), isTrue);
      expect(canMaskLayer(WidgetLayer(widget: const SizedBox())), isTrue);
    });

    test('leaves out a hidden area and an audio visualizer, which the export '
        'draws from their own description', () {
      final censor = PaintLayer(
        item: PaintedModel(
          mode: PaintMode.blur,
          offsets: const [Offset.zero, Offset(40, 20)],
          erasedOffsets: const [],
          color: const Color(0xFFFFFFFF),
          strokeWidth: 1,
          opacity: 1,
        ),
        rawSize: const Size(40, 20),
        opacity: 1,
      );
      final visualizer = WidgetLayer(
        widget: const SizedBox(),
        meta: const AudioVisualizerLayerData().toMeta(),
      );

      expect(canMaskLayer(censor), isFalse);
      expect(canMaskLayer(visualizer), isFalse);
      expect(canMaskLayer(null), isFalse);
    });
  });

  group('editorMaskForShape', () {
    const box = Size(200, 400);

    test('starts a circle round on screen, two thirds of the shorter side '
        'across', () {
      final mask = editorMaskForShape(LayerMaskShape.ellipse, boxSize: box);

      expect(mask.size.width * box.width, closeTo(400 / 3, 0.001));
      expect(mask.size.height * box.height, closeTo(400 / 3, 0.001));
      expect(mask.center, const Offset(0.5, 0.5));
      expect(mask.feather, 0);
    });

    test('starts a triangle equilateral and a hexagon regular on screen, two '
        'thirds of the shorter side along their longer side', () {
      final triangle = editorMaskForShape(
        LayerMaskShape.triangle,
        boxSize: box,
      );
      final hexagon = editorMaskForShape(LayerMaskShape.hexagon, boxSize: box);

      expect(triangle.size.width * box.width, closeTo(400 / 3, 0.001));
      expect(
        triangle.size.height * box.height,
        closeTo(400 / 3 * math.sqrt(3) / 2, 0.001),
      );
      expect(
        hexagon.size.width * box.width,
        closeTo(400 / 3 * math.sqrt(3) / 2, 0.001),
      );
      expect(hexagon.size.height * box.height, closeTo(400 / 3, 0.001));
    });

    test('starts a linear mask with a soft edge', () {
      final mask = editorMaskForShape(LayerMaskShape.linear, boxSize: box);

      expect(mask.feather, editorMaskLinearFeather);
    });

    test('keeps the place, turn, edge, inversion and size of the shape it '
        'switches from', () {
      const previous = LayerMask(
        shape: LayerMaskShape.ellipse,
        center: Offset(0.45, 0.6),
        size: Size(0.3, 0.4),
        rotation: 1,
        feather: 0.1,
        invert: true,
      );

      final heart = editorMaskForShape(
        LayerMaskShape.heart,
        boxSize: box,
        previous: previous,
      );

      expect(
        heart,
        previous.copyWith(
          shape: LayerMaskShape.heart,
          cornerRadius: editorMaskRectangleCorners,
        ),
      );
    });

    test('gives a shape never stretched the proportions of the shape it '
        'switches to, as long on its longer side', () {
      final circle = editorMaskForShape(LayerMaskShape.ellipse, boxSize: box);

      final hexagon = editorMaskForShape(
        LayerMaskShape.hexagon,
        boxSize: box,
        previous: circle,
      );
      final star = editorMaskForShape(
        LayerMaskShape.star,
        boxSize: box,
        previous: hexagon,
      );

      final regular = editorMaskForShape(LayerMaskShape.hexagon, boxSize: box);
      expect(hexagon.size.width, closeTo(regular.size.width, 1e-9));
      expect(hexagon.size.height, closeTo(regular.size.height, 1e-9));
      expect(star.size.width, closeTo(circle.size.width, 1e-9));
      expect(star.size.height, closeTo(circle.size.height, 1e-9));
    });

    test('fills the box of a custom shape with a rectangle, and gives any '
        'other shape its own proportions', () {
      // 100 x 200 px.
      const custom = LayerMask(
        shape: LayerMaskShape.custom,
        points: [Offset.zero, Offset(1, 0), Offset(1, 1)],
      );

      final rectangle = editorMaskForShape(
        LayerMaskShape.rectangle,
        boxSize: const Size(200, 400),
        previous: custom,
      );
      final circle = editorMaskForShape(
        LayerMaskShape.ellipse,
        boxSize: const Size(200, 400),
        previous: custom,
      );

      expect(rectangle.size, custom.size);
      expect(rectangle.points, isEmpty);
      expect(circle.size.width * 200, closeTo(200, 1e-9));
      expect(circle.size.height * 400, closeTo(200, 1e-9));
    });

    test('gives a shape switched from a linear mask a size of its own', () {
      final rectangle = editorMaskForShape(
        LayerMaskShape.rectangle,
        boxSize: box,
        previous: const LayerMask(shape: LayerMaskShape.linear),
      );

      expect(rectangle.size, const Size(0.8, 0.8));
      expect(rectangle.cornerRadius, editorMaskRectangleCorners);
    });
  });

  group('editorMaskForShape keeps the shape on the box', () {
    test('shrinks a turned shape that would reach off the box', () {
      // A circle as wide as the box fits turned; the square it becomes, at
      // an eighth of a turn, would reach past both sides.
      const circle = LayerMask(
        shape: LayerMaskShape.ellipse,
        size: Size(1, 0.5),
        rotation: math.pi / 4,
      );

      final square = editorMaskForShape(
        LayerMaskShape.rectangle,
        boxSize: const Size(200, 400),
        previous: circle,
      );

      expect(square.size.width, closeTo(1 / math.sqrt2, 0.0001));
      expect(square.rotation, circle.rotation);
    });
  });

  group('scaleEditorMask', () {
    test('scales both sides, keeping the proportions', () {
      const mask = LayerMask(
        shape: LayerMaskShape.ellipse,
        size: Size(0.2, 0.4),
      );

      expect(scaleEditorMask(mask, 2).size, const Size(0.4, 0.8));
    });

    test('stops at the limits without stretching the shape', () {
      const mask = LayerMask(
        shape: LayerMaskShape.ellipse,
        size: Size(0.1, 0.2),
      );

      final shrunk = scaleEditorMask(mask, 0.01).size;
      final grown = scaleEditorMask(mask, 1000).size;

      expect(shrunk.width, closeTo(editorMaskMinSize, 1e-9));
      expect(shrunk.height, closeTo(editorMaskMinSize * 2, 1e-9));
      expect(grown.height, closeTo(editorMaskMaxSize, 1e-9));
      expect(grown.width, closeTo(editorMaskMaxSize / 2, 1e-9));
    });

    test('scales a shape already narrower than the limit without stretching '
        'it', () {
      // A clip detached from a project of another shape can carry one.
      const narrow = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.016, 0.98),
        points: [Offset(0.5, 0), Offset(1, 1), Offset(0, 1)],
      );

      final grown = scaleEditorMask(narrow, 2).size;

      expect(grown.width, closeTo(0.032, 1e-9));
      expect(grown.height, closeTo(1.96, 1e-9));
      expect(scaleEditorMask(narrow, 0.5).size, narrow.size);
    });

    test('grows a shape that shrank to nothing', () {
      const collapsed = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size.zero,
        points: [Offset(0.5, 0), Offset(1, 1), Offset(0, 1)],
      );

      final grown = scaleEditorMask(collapsed, 2);

      expect(grown.size.width, closeTo(editorMaskMinSize * 2, 1e-9));
      expect(grown.size.height, closeTo(editorMaskMinSize * 2, 1e-9));
      expect(grown.points, collapsed.points);
      expect(scaleEditorMask(collapsed, 0.5), collapsed);
    });
  });

  group('fitEditorMask', () {
    const boxSize = Size(200, 400);

    test('lets a custom shape hang off the box by a corner, but not leave it '
        'past the outline', () {
      // Fills the lower right half of its box, so the upper left corner of
      // that box is empty.
      const corner = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.4, 0.4),
        points: [Offset(1, 0), Offset(1, 1), Offset(0, 1)],
      );
      const square = Size(100, 100);

      final fitted = fitEditorMask(
        corner.copyWith(center: const Offset(1.1, 1.1)),
        square,
      );

      // The long edge runs through the middle of the box, at 45 degrees. It
      // comes back to the corner of the item, less the overlap.
      expect(fitted.center.dx, closeTo(0.95, 1e-9));
      expect(fitted.center.dy, closeTo(0.95, 1e-9));
      const touching = Offset(0.9, 0.9);
      expect(
        fitEditorMask(corner.copyWith(center: touching), square).center,
        touching,
      );
    });

    test('leaves a custom shape in a corner of the box', () {
      const box = Size(360, 640);
      final corner = withEditorMaskPoints(
        const LayerMask(shape: LayerMaskShape.custom),
        const [Offset(3, 637), Offset(33, 637), Offset(3, 607)],
        boxSize: box,
      );

      expect(fitEditorMask(corner, box), corner);

      // Moved on, it stops at the edge instead of jumping away from it.
      final past = corner.copyWith(
        center: corner.center - const Offset(4 / 360, 0),
      );
      final fitted = fitEditorMask(past, box);
      expect(fitted.center.dx * 360, closeTo(15, 1e-6));
      expect(fitted.center.dy, corner.center.dy);
    });

    test('keeps part of a custom shape larger than the box on it', () {
      const box = Size(100, 100);
      final large = withEditorMaskPoints(
        const LayerMask(shape: LayerMaskShape.custom),
        const [Offset(-3, 201), Offset(201, -3), Offset(201, 201)],
        boxSize: box,
      );

      // Its slanted side runs across the bottom right corner. Pulled back as
      // far as its corners stick out, it would pass that corner.
      final fitted = fitEditorMask(large, box);
      final shown = Path.combine(
        PathOperation.intersect,
        fitted.area(box),
        Path()..addRect(Offset.zero & box),
      );
      expect(shown.getBounds().shortestSide, greaterThan(1));
    });

    test('leaves a thin custom shape along the edge of the box', () {
      final strip = withEditorMaskPoints(
        unfinishedEditorMask.copyWith(size: const Size(1, 1)),
        const [Offset(20, 2), Offset(180, 2), Offset(180, 16), Offset(20, 16)],
        boxSize: boxSize,
      );

      expect(fitEditorMask(strip, boxSize), strip);
      final above = fitEditorMask(
        strip.copyWith(center: strip.center - const Offset(0, 0.1)),
        boxSize,
      );
      expect(above.area(boxSize).getBounds().top, closeTo(0, 1e-6));
    });

    test('measures the round corners of a custom shape as they are drawn', () {
      const box = Size(100, 100);
      final rounded = withEditorMaskPoints(
        unfinishedEditorMask.copyWith(size: const Size(1, 1)),
        const [Offset(95, 50), Offset(175, 10), Offset(175, 90)],
        boxSize: box,
      ).copyWith(cornerRadius: 1);
      expect(rounded.area(box).getBounds().isEmpty, isTrue);

      final fitted = fitEditorMask(rounded, box);

      expect(fitted.area(box).getBounds().width, greaterThan(1));
    });

    test('leaves a shape that crosses itself around the box where it is', () {
      const text = Size(120, 40);
      final star = withEditorMaskPoints(
        unfinishedEditorMask.copyWith(size: const Size(1, 1)),
        [
          for (var i = 0; i < 5; i++)
            const Offset(60, 20) +
                Offset.fromDirection(i * 4 * math.pi / 5, 300),
        ],
        boxSize: text,
      );

      expect(fitEditorMask(star, text).center, star.center);
    });

    test('moves a shape that fits back onto the box', () {
      // 100 x 100 px on the box: a quarter of its width, an eighth of its
      // height either side of the centre.
      const circle = LayerMask(
        shape: LayerMaskShape.ellipse,
        center: Offset(1.2, -0.3),
        size: Size(0.5, 0.25),
      );

      final fitted = fitEditorMask(circle, boxSize);

      expect(fitted.center.dx, closeTo(0.75, 0.0001));
      expect(fitted.center.dy, closeTo(0.125, 0.0001));
      expect(fitted.size, circle.size);
    });

    test('measures a turned shape by how far it reaches now', () {
      // 40 x 200 px, turned a quarter: 100 px either side across the box.
      const bar = LayerMask(
        shape: LayerMaskShape.rectangle,
        center: Offset(0, 0.5),
        size: Size(0.2, 0.5),
        rotation: math.pi / 2,
      );

      expect(fitEditorMask(bar, boxSize).center.dx, closeTo(0.5, 0.0001));
    });

    test('shrinks a shape too large for the box, keeping its proportions', () {
      // 280 x 200 px on a 200 px wide box.
      const wide = LayerMask(
        shape: LayerMaskShape.rectangle,
        size: Size(1.4, 0.5),
      );

      final fitted = fitEditorMask(wide, boxSize);

      expect(fitted.size.width, closeTo(1, 0.0001));
      expect(fitted.size.height, closeTo(0.5 / 1.4, 0.0001));
      expect(fitted.center, wide.center);
    });

    test('lets a custom shape hang off the box, but not leave it', () {
      // Only the right half of a 100 x 100 px box holds the shape.
      const half = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.5, 0.25),
        points: [Offset(0.5, 0), Offset(1, 0.5), Offset(0.5, 1)],
      );
      LayerMask at(double x) =>
          fitEditorMask(half.copyWith(center: Offset(x, 0.5)), boxSize);

      expect(at(0.9).center.dx, 0.9);
      expect(at(-0.1).center.dx, -0.1);
      // Measured by its points: 0.05 of the box stays covered on either side.
      expect(at(1.2).center.dx, closeTo(0.95, 1e-9));
      expect(at(-1).center.dx, closeTo(-0.2, 1e-9));
    });

    test('keeps the size of a custom shape larger than the box', () {
      const around = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(1.5, 1.4),
        points: [Offset(0.5, 0), Offset(1, 1), Offset(0, 1)],
      );

      expect(fitEditorMask(around, boxSize), around);
    });

    test('keeps only the centre of a linear mask on the box', () {
      const linear = LayerMask(
        shape: LayerMaskShape.linear,
        center: Offset(-0.5, 1.5),
      );

      expect(fitEditorMask(linear, boxSize).center, const Offset(0, 1));
    });
  });

  group('resizeEditorMask', () {
    const boxSize = Size(200, 400);

    test('stops a side where the shape touches the edge of the box', () {
      // 0.2 from the right edge, so it can be 0.4 of the box wide around its
      // centre.
      const circle = LayerMask(
        shape: LayerMaskShape.ellipse,
        center: Offset(0.8, 0.5),
        size: Size(0.2, 0.1),
      );

      final resized = resizeEditorMask(
        circle,
        const Size(0.9, 0.1),
        boxSize: boxSize,
      );

      expect(resized.size.width, closeTo(0.4, 0.0001));
      expect(resized.size.height, 0.1);
      expect(resized.center, circle.center);
    });

    test('resizes freely while the shape stays on the box', () {
      const circle = LayerMask(
        shape: LayerMaskShape.ellipse,
        size: Size(0.2, 0.1),
      );

      expect(
        resizeEditorMask(
          circle,
          const Size(0.6, 0.1),
          boxSize: boxSize,
        ).size,
        const Size(0.6, 0.1),
      );
    });
  });

  group('transferEditorMask', () {
    const circle = LayerMask(
      shape: LayerMaskShape.ellipse,
      center: Offset(0.3, 0.5),
      size: Size(0.4, 0.4),
    );

    test('keeps a circle round on a box of another shape', () {
      final moved = transferEditorMask(
        circle,
        from: const Size(100, 100),
        to: const Size(100, 300),
      );

      // 40 px across on the square stays 40 px across on the tall box.
      expect(moved.size.width * 100, closeTo(40, 1e-9));
      expect(moved.size.height * 300, closeTo(40, 1e-9));
      expect(moved.center, circle.center);
    });

    test('keeps the proportions of a thin custom shape', () {
      const thin = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(1, 0.2),
        points: [Offset.zero, Offset(1, 0), Offset(0.5, 1)],
      );

      final moved = transferEditorMask(
        thin,
        from: const Size(300, 40),
        to: const Size(100, 100),
      );

      // 300 x 8 px on the text, and as wide as the sticker on it.
      expect(moved.size.width, closeTo(1, 1e-9));
      expect(moved.size.width / moved.size.height, closeTo(300 / 8, 1e-6));
    });

    test('keeps a custom shape that slides off as big throughout', () {
      const strip = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.5, 1),
        points: [Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1)],
      );

      final moved = transferEditorMask(
        strip.withKeyframes(const [
          LayerMaskKeyframe(
            time: Duration.zero,
            center: Offset(0.25, 0.5),
            size: Size(0.5, 1),
          ),
          LayerMaskKeyframe(
            time: Duration(seconds: 1),
            center: Offset(0, 0.5),
            size: Size(0.5, 1),
          ),
        ]),
        from: const Size(300, 40),
        to: const Size(100, 100),
      );

      final [whole, hangingOff] = moved.keyframes;
      expect(whole.size.width, closeTo(1, 1e-9));
      expect(hangingOff.size, whole.size);
    });

    test('keeps every keyframe round on the new box too', () {
      final keyframed = circle.withKeyframes(const [
        LayerMaskKeyframe(time: Duration.zero, size: Size(0.2, 0.2)),
        LayerMaskKeyframe(time: Duration(seconds: 1), size: Size(0.6, 0.6)),
      ]);

      final moved = transferEditorMask(
        keyframed,
        from: const Size(100, 100),
        to: const Size(100, 300),
      );

      expect(moved.keyframes, hasLength(2));
      for (final (keyframe, side) in [
        (moved.keyframes.first, 20.0),
        (moved.keyframes.last, 60.0),
      ]) {
        expect(keyframe.size.width * 100, closeTo(side, 1e-9));
        expect(keyframe.size.height * 300, closeTo(side, 1e-9));
      }
    });

    test('keeps the proportions of a custom shape, and one that lay on its '
        'item on the new one', () {
      const drawn = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(1, 1),
        points: [Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1)],
      );

      final moved = transferEditorMask(
        drawn,
        from: const Size(300, 40),
        to: const Size(100, 100),
      );

      expect(moved.size.width, closeTo(1, 1e-9));
      expect(moved.size.height, closeTo(40 / 300, 1e-9));

      // Drawn around its item, it goes around the new one as well.
      final around = transferEditorMask(
        drawn.copyWith(size: const Size(1.5, 1.5)),
        from: const Size(50, 100),
        to: const Size(100, 100),
      );
      expect(around.size, const Size(1.5, 3));
    });

    test('lets a custom shape grow as much on an item it is too big for', () {
      final growing =
          const LayerMask(
            shape: LayerMaskShape.custom,
            points: [Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1)],
          ).withKeyframes(const [
            LayerMaskKeyframe(time: Duration.zero),
            LayerMaskKeyframe(time: Duration(seconds: 1), size: Size(1, 1)),
          ]);

      final moved = transferEditorMask(
        growing,
        from: const Size(300, 40),
        to: const Size(100, 100),
      );

      final sizes = [for (final keyframe in moved.keyframes) keyframe.size];
      expect(sizes.last.width, closeTo(1, 1e-9));
      expect(sizes.last.width / sizes.first.width, closeTo(2, 1e-9));
      expect(sizes.last.height / sizes.first.height, closeTo(2, 1e-9));
    });

    test('keeps a rounded custom shape whole whose corners alone reached off '
        'its item', () {
      const from = Size(200, 100);
      const to = Size(100, 100);
      const rounded = LayerMask(
        shape: LayerMaskShape.custom,
        center: Offset(0.4, 0.5),
        size: Size(1.2, 1),
        cornerRadius: 1,
        points: [Offset(0, 0.5), Offset(1, 0), Offset(1, 1)],
      );
      Rect outlineOn(LayerMask mask, Size boxSize) =>
          editorMaskPointBounds(editorMaskOutlineOn(mask, boxSize));
      expect(outlineOn(rounded, from).left, greaterThan(0));

      final moved = outlineOn(
        transferEditorMask(rounded, from: from, to: to),
        to,
      );

      expect(moved.left, greaterThanOrEqualTo(-1e-6));
      expect(moved.right, lessThanOrEqualTo(to.width + 1e-6));
      // As large as fits, not only moved in.
      expect(moved.width, closeTo(to.width, 1e-6));
    });

    test('carries the mask over as it is while a box is unknown', () {
      expect(
        transferEditorMask(circle, from: null, to: const Size(100, 300)),
        circle,
      );
    });
  });
}
