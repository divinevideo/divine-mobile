import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/extensions/effect_shape_mask.dart';
import 'package:pro_image_editor/pro_image_editor.dart' as pie;
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group('EffectShapeMask', () {
    const keyframed = LayerShapeMask(
      shape: LayerShapeMaskShape.heart,
      center: Offset(0.2, 0.3),
      size: Size(0.4, 0.5),
      rotation: 0.25,
      feather: 0.1,
      cornerRadius: 0.3,
      invert: true,
      keyframes: [
        LayerShapeMaskKeyframe(
          time: Duration(seconds: 1),
          center: Offset(0.25, 0.75),
          size: Size(0.5, 0.25),
          feather: 0.2,
          curve: AnimationCurve.easeOut,
        ),
      ],
    );

    group('toLayerMask', () {
      test('round-trips through the mask editor unchanged', () {
        final edited = keyframed.toLayerMask();

        expect(edited.shape, pie.LayerMaskShape.heart);
        expect(edited.invert, isTrue);
        expect(edited.keyframes.single.curve, pie.AnimationCurve.easeOut);
        expect(edited.toEffectShapeMask(), keyframed);
      });
    });

    group('shiftedBy', () {
      test('moves every keyframe by the shift', () {
        final shifted = keyframed.shiftedBy(const Duration(milliseconds: 500));

        expect(
          shifted.keyframes.single.time,
          const Duration(milliseconds: 1500),
        );
        expect(shifted.keyframes.single.center, const Offset(0.25, 0.75));
      });

      test('leaves a mask without keyframes as it is', () {
        const still = LayerShapeMask(shape: LayerShapeMaskShape.ellipse);

        expect(still.shiftedBy(const Duration(seconds: 2)), same(still));
      });
    });

    group('retimedOnto', () {
      test('counts each keyframe from the start on the other timeline', () {
        // A timeline running at half the editor's pace.
        final retimed = keyframed
            .copyWith(
              keyframes: [
                keyframed.keyframes.single.copyWith(
                  time: const Duration(seconds: 2),
                ),
              ],
            )
            .retimedOnto(
              editorStart: const Duration(seconds: 1),
              renderedStart: const Duration(milliseconds: 500),
              toRendered: (time) => time ~/ 2,
            );

        // Editor 3 s is 1.5 s there, one second after the start at 0.5 s.
        expect(retimed.keyframes.single.time, const Duration(seconds: 1));
      });
    });

    group('placedIn', () {
      test('moves the shape into the frame the kept part lies in', () {
        final placed = keyframed.placedIn(
          kept: const Rect.fromLTWH(100, 0, 200, 400),
          frame: const Size(400, 400),
        );

        expect(placed.center.dx, closeTo(0.35, 1e-9));
        expect(placed.center.dy, closeTo(0.3, 1e-9));
        expect(placed.size.width, closeTo(0.2, 1e-9));
        expect(placed.size.height, closeTo(0.5, 1e-9));
        expect(placed.feather, closeTo(0.05, 1e-9));
        expect(placed.rotation, keyframed.rotation);
        final keyframe = placed.keyframes.single;
        expect(keyframe.center.dx, closeTo(0.375, 1e-9));
        expect(keyframe.size.width, closeTo(0.25, 1e-9));
        expect(keyframe.feather, closeTo(0.1, 1e-9));
        expect(keyframe.time, const Duration(seconds: 1));
      });

      test('leaves a mask over the whole frame as it is', () {
        expect(
          keyframed.placedIn(
            kept: const Rect.fromLTWH(0, 0, 400, 300),
            frame: const Size(400, 300),
          ),
          same(keyframed),
        );
      });
    });

    group('placedInVideoFrame', () {
      test('moves the shape into a wider file the canvas crops', () {
        const centered = LayerShapeMask(
          shape: LayerShapeMaskShape.ellipse,
          center: Offset.zero,
          size: Size(1, 1),
        );

        final placed = centered.placedInVideoFrame(
          videoAspectRatio: 16 / 9,
          targetAspectRatio: 9 / 16,
        );

        // The canvas keeps the middle 9/16 / 16/9 of the file's width.
        const keptWidth = (9 / 16) / (16 / 9);
        expect(placed.center.dx, closeTo(0.5 - keptWidth / 2, 1e-9));
        expect(placed.center.dy, closeTo(0, 1e-9));
        expect(placed.size.width, closeTo(keptWidth, 1e-9));
        expect(placed.size.height, closeTo(1, 1e-9));
      });
    });

    group('effectMasksInFrame', () {
      test('places the masked effects and leaves the others', () {
        const plain = VideoEffect.glitch(intensity: 0.5);
        const masked = VideoEffect.pixelate(
          intensity: 0.5,
          shapeMask: LayerShapeMask(
            shape: LayerShapeMaskShape.rectangle,
            center: Offset.zero,
          ),
        );
        const custom = CustomVideoEffect(
          id: 'divine.echo',
          params: {'intensity': 0.5},
          startTime: Duration(seconds: 1),
          shapeMask: LayerShapeMask(
            shape: LayerShapeMaskShape.star,
            center: Offset(1, 1),
          ),
        );

        // A square frame an export cropped to 1:2 keeps the middle half.
        final (:effects, :customEffects) = effectMasksInFrame(
          effects: const [plain, masked],
          customEffects: const [custom],
          frame: const Size(400, 400),
          targetAspectRatio: 0.5,
        );

        expect(effects.first, plain);
        expect(effects.last.shapeMask!.center, const Offset(0.25, 0));
        expect(effects.last.type, VideoEffectType.pixelate);
        expect(customEffects.single.shapeMask!.center, const Offset(0.75, 1));
        expect(customEffects.single.params, custom.params);
        expect(customEffects.single.startTime, custom.startTime);
      });
    });
  });
}
