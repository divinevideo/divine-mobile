import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/video_editor/effect_mask_render.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group('withEffectMasksInRenderFrame', () {
    VideoSegment segment(String name) => VideoSegment(
      video: EditorVideo.file('${Directory.systemTemp.path}/$name.mp4'),
    );

    const masked = VideoEffect.pixelate(
      intensity: 0.5,
      shapeMask: LayerShapeMask(
        shape: LayerShapeMaskShape.ellipse,
        center: Offset.zero,
      ),
    );
    const plain = CustomVideoEffect(id: 'divine.swirl');

    test('leaves effects without a mask alone and reads nothing', () async {
      final result = await withEffectMasksInRenderFrame(
        effects: const [VideoEffect.glitch()],
        customEffects: const [plain],
        segments: [segment('a')],
        fallbackSize: const Size(1080, 1920),
        targetAspectRatio: 9 / 16,
        readResolution: (_) => throw StateError('read a resolution'),
      );

      expect(result.effects, const [VideoEffect.glitch()]);
      expect(result.customEffects, const [plain]);
    });

    test(
      'places a mask in the largest segment the render composites',
      () async {
        final resolutions = {
          'a': const Size(1080, 1920),
          // A square import, larger on one side: the frame the export draws on.
          'b': const Size(1920, 1920),
        };

        final result = await withEffectMasksInRenderFrame(
          effects: const [masked],
          customEffects: const [plain],
          segments: [segment('a'), segment('b')],
          fallbackSize: const Size(1080, 1920),
          targetAspectRatio: 9 / 16,
          readResolution: (video) async {
            final name = video.file!.path.split('/').last.split('.').first;
            return resolutions[name]!;
          },
        );

        // The export keeps the middle 1080 px of the 1920 px wide frame.
        expect(
          result.effects.single.shapeMask!.center.dx,
          closeTo(420 / 1920, 1e-9),
        );
        expect(result.effects.single.shapeMask!.center.dy, 0);
        expect(result.customEffects, const [plain]);
      },
    );

    test('uses the frame the caller already read', () async {
      final result = await withEffectMasksInRenderFrame(
        effects: const [masked],
        customEffects: const [],
        segments: [segment('a')],
        frameSize: const Size(1920, 1080),
        fallbackSize: const Size(1080, 1920),
        targetAspectRatio: 1,
        readResolution: (_) => throw StateError('read a resolution'),
      );

      // A square kept out of 1920 x 1080 starts 420 px in.
      expect(
        result.effects.single.shapeMask!.center.dx,
        closeTo(420 / 1920, 1e-9),
      );
    });
  });
}
