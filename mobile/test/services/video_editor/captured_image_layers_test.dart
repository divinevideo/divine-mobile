// ABOUTME: Tests capturedImageLayers: the glass a text cut from glass brings
// ABOUTME: along in the exported video.

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/services/video_editor/captured_image_layers.dart';
import 'package:pro_image_editor/pro_image_editor.dart' as pie;
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, ImageLayer, LayerBlendMode, LayerGlass;

void main() {
  group('capturedImageLayers', () {
    group('a text cut from glass', () {
      // "one two" shows only "one" for its first half second, then both words.
      pie.ExportedLayer glass() {
        final text = pie.TextLayer(
          text: 'one two',
          blendMode: BlendMode.screen,
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 3),
          animations: const [
            pie.LayerAnimation(
              type: pie.LayerAnimationType.wordByWord,
              phase: pie.AnimationPhase.animateIn,
              duration: Duration(seconds: 1),
            ),
          ],
        );
        const oneWord = pie.ExportedTextState(revealedLength: 3);
        pie.ExportedLayer images(
          int first, {
          pie.ExportedLayerGlass? glass,
        }) => pie.ExportedLayer(
          layer: text,
          bytes: Uint8List.fromList([first]),
          logicalSize: const Size(10, 20),
          revealBytes: {
            oneWord: Uint8List.fromList([first + 1]),
          },
          glass: glass,
        );
        return images(
          1,
          glass: pie.ExportedLayerGlass(
            glass: const pie.TextLayerGlass(
              refraction: -4,
              bevel: 2,
              blur: 0.5,
              dispersion: 0.1,
            ),
            map: images(11),
          ),
        );
      }

      List<ImageLayer> export() => capturedImageLayers(
        glass(),
        bodySize: const Size(100, 200),
        mapping: ExportLayerMapping(
          bodySize: const Size(100, 200),
          frameSize: const Size(300, 600),
          targetAspectRatio: 9 / 16,
        ),
        timelineMap: TransitionTimelineMap.fromClips([
          DivineVideoClip(
            id: 'clip',
            video: EditorVideo.file('clip.mp4'),
            duration: const Duration(seconds: 4),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
          ),
        ]),
      );

      test('bends the video beneath it, in the pixels of the video', () {
        final [bend, text] = export();

        expect(
          bend.glass,
          const LayerGlass(
            refraction: -12,
            bevel: 6,
            blur: 1.5,
            dispersion: 0.1,
          ),
        );
        expect(text.glass, isNull);
        expect(bend.offset, text.offset);
        expect(bend.size, text.size);
        // Only the text itself is blended onto what the glass shows.
        expect(bend.blendMode, LayerBlendMode.normal);
        expect(text.blendMode, LayerBlendMode.screen);
      });

      test('reveals the glass with its words', () {
        final [bend, text] = export();

        List<int> images(ImageLayer layer) => [
          for (final frame in layer.frames) frame.image.byteArray!.single,
        ];
        List<Duration> durations(ImageLayer layer) => [
          for (final frame in layer.frames) frame.duration,
        ];
        expect(images(text), containsAllInOrder([2, 1]));
        expect(images(bend), [for (final image in images(text)) image + 10]);
        expect(durations(bend), durations(text));
        expect(bend.startTime, text.startTime);
        expect(bend.endTime, text.endTime);
      });
    });
  });
}
