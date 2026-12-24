// ABOUTME: Tests for the caption layer <-> cue mapping helpers.
// ABOUTME: Covers cue-id extraction, rebuilding cues from layers, and
// ABOUTME: transform preservation on re-edit.

import 'package:flutter/painting.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

TextLayer _captionLayer(
  String cueId, {
  Offset offset = Offset.zero,
  double scale = 1,
  double rotation = 0,
}) => TextLayer(
  text: 'hi',
  offset: offset,
  scale: scale,
  rotation: rotation,
  meta: {
    VideoEditorConstants.captionCueMetaKey: true,
    VideoEditorConstants.captionCueIdMetaKey: cueId,
  },
);

void main() {
  group('captionCueIdOf', () {
    test('returns the cue id for a caption layer', () {
      expect(captionCueIdOf(_captionLayer('cue-7')), equals('cue-7'));
    });

    test('returns null for a non-caption layer', () {
      expect(captionCueIdOf(TextLayer(text: 'plain')), isNull);
    });
  });

  group('captionCuesFromLayers', () {
    TextLayer cueLayer(
      String id, {
      required Duration start,
      Map<String, dynamic>? meta,
    }) => TextLayer(
      id: id,
      text: 'text $id',
      startTime: start,
      endTime: start + const Duration(seconds: 1),
      meta:
          meta ??
          {
            VideoEditorConstants.captionCueMetaKey: true,
            VideoEditorConstants.captionCueIdMetaKey: 'cue-$id',
          },
    );

    test('rebuilds only the caption cues, in playback order', () {
      final cues = captionCuesFromLayers([
        cueLayer('late', start: const Duration(seconds: 4)),
        TextLayer(id: 'title', text: 'My title'),
        cueLayer('early', start: const Duration(seconds: 1)),
      ]);

      expect(cues.map((cue) => cue.id), ['cue-early', 'cue-late']);
      expect(cues.first.text, 'text early');
      expect(cues.first.start, const Duration(seconds: 1));
      expect(cues.first.end, const Duration(seconds: 2));
    });

    test('keeps a caption whose cue id was lost under its layer id', () {
      final cues = captionCuesFromLayers([
        cueLayer(
          'layer-7',
          start: Duration.zero,
          meta: {VideoEditorConstants.captionCueMetaKey: true},
        ),
      ]);

      expect(cues.single.id, 'layer-7');
    });
  });

  group('preserveCaptionLayerTransform', () {
    test('carries an existing layer transform onto the rebuilt one', () {
      final existing = _captionLayer(
        'cue-1',
        offset: const Offset(30, 40),
        scale: 1.5,
        rotation: 0.25,
      );
      final rebuilt = _captionLayer('cue-1');

      final result = preserveCaptionLayerTransform(rebuilt, existing);

      expect(result.offset, equals(const Offset(30, 40)));
      expect(result.scale, equals(1.5));
      expect(result.rotation, equals(0.25));
    });

    test('returns the rebuilt layer unchanged when there is no match', () {
      final rebuilt = _captionLayer('cue-1', offset: const Offset(1, 2));

      expect(
        preserveCaptionLayerTransform(rebuilt, null).offset,
        equals(const Offset(1, 2)),
      );
    });
  });

  group('buildCaptionLayers', () {
    const first = CaptionCue(
      id: 'first',
      text: 'One',
      start: Duration.zero,
      end: Duration(seconds: 1),
    );
    const second = CaptionCue(
      id: 'second',
      text: 'Two',
      start: Duration(seconds: 1),
      end: Duration(seconds: 2),
    );
    const track = CaptionTrack(
      presetId: 'classic',
      languageTag: 'en-US',
      burnIn: true,
      cues: [first, second],
    );

    List<TextLayer> build({
      List<Layer> placed = const [],
      Map<String, String> splitOrigins = const {},
    }) => buildCaptionLayers(
      track,
      frameSize: const Size(200, 400),
      scale: 0.5,
      placed: placed,
      splitOrigins: splitOrigins,
    );

    test('makes a layer per cue at the size of the canvas', () {
      final layers = build();

      expect(layers.map(captionCueIdOf), ['first', 'second']);
      expect(layers.map((layer) => layer.scale), [0.5, 0.5]);
    });

    test('leaves a caption where it was put on the canvas', () {
      final layers = build(
        placed: [_captionLayer('second', offset: const Offset(3, 4), scale: 2)],
      );

      expect(layers.first.scale, 0.5);
      expect(layers.last.scale, 2);
      expect(layers.last.offset, const Offset(3, 4));
    });

    test('puts a split-off caption where the one it came from is', () {
      final layers = build(
        placed: [_captionLayer('first', offset: const Offset(3, 4))],
        splitOrigins: const {'second': 'first'},
      );

      expect(layers.last.offset, const Offset(3, 4));
    });
  });
}
