import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/extensions/clip_keyframes.dart';
import 'package:openvine/extensions/effect_shape_mask.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:pro_image_editor/pro_image_editor.dart' as pie;
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _clip(
  String id, {
  double aspectRatio = 9 / 16,
  Duration duration = const Duration(seconds: 2),
  List<SegmentKeyframe> keyframes = const [],
}) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/tmp/$id.mp4'),
  duration: duration,
  recordedAt: DateTime(2026),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: aspectRatio,
  keyframes: keyframes,
);

Duration _same(Duration time) => time;

const _halfSecond = Duration(milliseconds: 500);

/// Where [motion] shows the point at [center], in fractions of a frame of
/// [aspectRatio].
Offset _shownAt(Offset center, ClipMotion motion, double aspectRatio) {
  final frame = Size(aspectRatio, 1);
  final shown = MatrixUtils.transformPoint(
    clipMotionMatrix(motion, frame),
    Offset(center.dx * frame.width, center.dy),
  );
  return Offset(shown.dx / frame.width, shown.dy);
}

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

      test('keeps the points of a custom shape', () {
        final custom = keyframed.copyWith(
          shape: LayerShapeMaskShape.custom,
          points: const [Offset(0, 0.2), Offset(1, 0), Offset(0.5, 1)],
        );

        final edited = custom.toLayerMask();

        expect(edited.points, custom.points);
        expect(edited.toEffectShapeMask(), custom);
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

    group('atKeyframeTime', () {
      const moving = LayerShapeMask(
        shape: LayerShapeMaskShape.ellipse,
        keyframes: [
          LayerShapeMaskKeyframe(
            time: Duration(seconds: 2),
            center: Offset(0.8, 0.8),
            size: Size(0.4, 0.4),
            rotation: 1,
            feather: 0.2,
          ),
          LayerShapeMaskKeyframe(
            time: Duration(seconds: 1),
            center: Offset(0.2, 0.2),
            size: Size(0.2, 0.2),
          ),
        ],
      );

      test('mixes the keyframes around the time', () {
        final at = moving.atKeyframeTime(const Duration(milliseconds: 1500));

        expect(at.center.dx, closeTo(0.5, 1e-9));
        expect(at.size.width, closeTo(0.3, 1e-9));
        expect(at.rotation, closeTo(0.5, 1e-9));
        expect(at.feather, closeTo(0.1, 1e-9));
        expect(at.keyframes, isEmpty);
      });

      test('holds the first and the last keyframe outside them', () {
        expect(
          moving.atKeyframeTime(Duration.zero).center,
          const Offset(0.2, 0.2),
        );
        expect(
          moving.atKeyframeTime(const Duration(seconds: 9)).center,
          const Offset(0.8, 0.8),
        );
      });
    });

    group('undoingClipMotion', () {
      test('keeps the shape where it is on screen once the clip moves', () {
        const motion = (offset: Offset(0.1, -0.2), scale: 2.0, rotation: 0.5);
        const mask = LayerShapeMask(
          shape: LayerShapeMaskShape.rectangle,
          center: Offset(0.3, 0.6),
          size: Size(0.2, 0.1),
          rotation: 0.25,
          feather: 0.1,
        );

        final undone = mask.undoingClipMotion(motion, videoAspectRatio: 16 / 9);

        final shown = _shownAt(undone.center, motion, 16 / 9);
        expect(shown.dx, closeTo(0.3, 1e-9));
        expect(shown.dy, closeTo(0.6, 1e-9));
        expect(undone.size, const Size(0.1, 0.05));
        expect(undone.rotation, closeTo(-0.25, 1e-9));
        expect(undone.feather, closeTo(0.05, 1e-9));
      });

      test('leaves a mask on a still clip as it is', () {
        const mask = LayerShapeMask(shape: LayerShapeMaskShape.ellipse);

        expect(
          mask.undoingClipMotion(stillClipMotion, videoAspectRatio: 1),
          same(mask),
        );
      });
    });
  });

  group('previewEffectMaskPieces', () {
    const mask = LayerShapeMask(
      shape: LayerShapeMaskShape.ellipse,
      center: Offset(0.5, 0.25),
      size: Size(0.2, 0.2),
    );

    test('moves the mask into the frame of each clip it covers', () {
      final wide = _clip('wide', aspectRatio: 16 / 9);
      final tall = _clip('tall');

      final pieces = previewEffectMaskPieces(
        mask,
        start: Duration.zero,
        end: null,
        playerStart: Duration.zero,
        clips: [wide, tall],
        seams: const [],
        toPlayer: _same,
      );

      expect(pieces.map((piece) => piece.from), [
        Duration.zero,
        const Duration(seconds: 2),
      ]);
      expect(
        pieces.first.mask,
        mask.placedInVideoFrame(
          videoAspectRatio: 16 / 9,
          targetAspectRatio: 9 / 16,
        ),
      );
      expect(pieces.last.mask, mask);
    });

    test('keeps the mask as it is over a rendered transition', () {
      final pieces = previewEffectMaskPieces(
        mask,
        start: Duration.zero,
        end: const Duration(seconds: 4),
        playerStart: Duration.zero,
        clips: [
          _clip('a', aspectRatio: 16 / 9),
          _clip('b', aspectRatio: 1),
        ],
        seams: const [
          (
            start: Duration(milliseconds: 1500),
            end: Duration(milliseconds: 2500),
          ),
        ],
        toPlayer: _same,
      );

      expect(pieces.map((piece) => piece.from), const [
        Duration.zero,
        Duration(milliseconds: 1500),
        Duration(milliseconds: 2500),
      ]);
      expect(pieces[1].mask, mask);
      expect(pieces[2].mask, isNot(mask));
    });

    test('follows a moving clip back frame by frame', () {
      const keyframes = [
        SegmentKeyframe(time: Duration.zero),
        SegmentKeyframe(
          time: Duration(seconds: 2),
          offset: Offset(0.2, 0),
          scale: 2,
          rotation: math.pi / 4,
        ),
      ];
      final moving = _clip('moving', keyframes: keyframes);

      final pieces = previewEffectMaskPieces(
        mask,
        start: const Duration(milliseconds: 500),
        end: const Duration(milliseconds: 1500),
        playerStart: const Duration(milliseconds: 500),
        clips: [moving],
        seams: const [],
        toPlayer: _same,
      );

      final samples = pieces.single.mask.keyframes;
      expect(samples, hasLength(greaterThan(25)));
      for (final sample in samples) {
        final motion = moving.motionAt(
          sample.time + const Duration(milliseconds: 500),
        );
        final shown = _shownAt(sample.center, motion, 9 / 16);
        expect(shown.dx, closeTo(0.5, 1e-9));
        expect(shown.dy, closeTo(0.25, 1e-9));
        expect(sample.size.width, closeTo(0.2 / motion.scale, 1e-9));
      }
      expect(samples.last.time, const Duration(microseconds: 999999));
    });

    test('animates the mask on a moving clip on the player clock, as the '
        'export and a rendered transition do', () {
      const keyframes = [
        SegmentKeyframe(time: Duration.zero),
        SegmentKeyframe(time: Duration(seconds: 2), offset: Offset(0.2, 0)),
      ];
      final moving = _clip('moving', keyframes: keyframes);
      const animated = LayerShapeMask(
        shape: LayerShapeMaskShape.ellipse,
        size: Size(0.2, 0.2),
        keyframes: [
          LayerShapeMaskKeyframe(time: Duration.zero, center: Offset(0.2, 0.5)),
          LayerShapeMaskKeyframe(
            time: Duration(seconds: 1),
            center: Offset(0.8, 0.5),
          ),
        ],
      );
      // An overlap after half a second plays the editor timeline at half
      // pace, so the mask's last keyframe lands at 0.75 s on the player.
      Duration toPlayer(Duration time) =>
          time <= _halfSecond ? time : _halfSecond + (time - _halfSecond) ~/ 2;

      final pieces = previewEffectMaskPieces(
        animated,
        start: Duration.zero,
        end: const Duration(seconds: 1),
        playerStart: Duration.zero,
        clips: [moving],
        seams: const [],
        toPlayer: toPlayer,
      );

      final onPlayer = animated.retimedOnto(
        editorStart: Duration.zero,
        renderedStart: Duration.zero,
        toRendered: toPlayer,
      );
      final samples = pieces.single.mask.keyframes;
      final atHalf = samples.firstWhere(
        (sample) => sample.time >= _halfSecond,
      );
      final motion = moving.motionAt(atHalf.time * 2 - _halfSecond);
      final shown = _shownAt(atHalf.center, motion, 9 / 16);
      final expected = onPlayer.atKeyframeTime(atHalf.time).center;
      expect(shown.dx, closeTo(expected.dx, 1e-9));
      expect(shown.dy, closeTo(expected.dy, 1e-9));
    });
  });
}
