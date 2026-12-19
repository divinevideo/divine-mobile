// ABOUTME: Tests complete render source collection for composed provenance.
// ABOUTME: Includes detached video, chroma backdrops and mixed audio sources.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/services/video_editor/video_render_sources.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorLayerImage, EditorVideo;

void main() {
  group('videoRenderInputs', () {
    CompleteParameters parameters({
      List<AudioTrack> audioTracks = const [],
      List<ExportedLayer> capturedLayers = const [],
    }) => CompleteParameters(
      blur: 0,
      matrixFilterList: const [],
      matrixTuneAdjustmentsList: const [],
      startTime: null,
      endTime: null,
      cropWidth: null,
      cropHeight: null,
      rotateTurns: 0,
      cropX: null,
      cropY: null,
      flipX: false,
      flipY: false,
      image: Uint8List(0),
      isTransformed: false,
      layers: const [],
      capturedLayers: capturedLayers,
      audioTracks: audioTracks,
      originalImageSize: const Size(100, 200),
      temporaryDecodedImageSize: const Size(100, 200),
      bodySize: const Size(100, 200),
      editorSize: const Size(100, 200),
    );

    test(
      'an unedited composition contributes no extra provenance sources',
      () async {
        final result = await videoRenderInputs(null);
        expect(result.layerClips, isEmpty);
        expect(result.otherSources, isEmpty);
      },
    );
    test(
      'collects detached video, its backdrop and every audio source kind',
      () async {
        final detached = DivineVideoClip(
          id: 'layer',
          video: EditorVideo.file('/old/container/layer.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          originalAspectRatio: 9 / 16,
          targetAspectRatio: .vertical,
        );
        final meta = DetachedClipLayerData(
          clip: detached,
          layerId: 'detached',
          chromaKey: ClipChromaKey(
            key: ChromaKey(
              backgroundImage: EditorLayerImage.file('/old/container/bg.png'),
            ),
          ),
        ).toMeta();
        final sources = [
          EditorAudio.file(File('/voice.m4a')),
          EditorAudio.network('https://example.org/music.mp3'),
          EditorAudio.asset('assets/sound.mp3'),
        ];
        final result = await videoRenderInputs(
          parameters(
            capturedLayers: [
              ExportedLayer(
                layer: Layer(),
                bytes: Uint8List(0),
                logicalSize: const Size(5, 5),
              ),
              ExportedLayer(
                layer: WidgetLayer(
                  widget: const SizedBox.shrink(),
                  meta: meta,
                  exportConfigs: WidgetLayerExportConfigs(
                    id: 'detached',
                    meta: meta,
                  ),
                ),
                bytes: Uint8List(0),
                logicalSize: const Size(10, 10),
              ),
            ],
            audioTracks: [
              for (var i = 0; i < sources.length; i++)
                AudioTrack(
                  id: 'track$i',
                  title: '',
                  subtitle: '',
                  duration: const Duration(seconds: 2),
                  audio: sources[i],
                ),
            ],
          ),
        );
        final documents = await getDocumentsPath();
        expect(result.layerClips.single.id, detached.id);
        expect(
          result.layerClips.single.video!.file!.path,
          p.join(documents, 'layer.mp4'),
        );
        expect(result.otherSources, [
          C2paEditSource(
            path: p.join(documents, 'bg.png'),
            kind: C2paSourceKind.image,
          ),
          const C2paEditSource(path: '/voice.m4a', kind: C2paSourceKind.audio),
          const C2paEditSource(
            path: 'https://example.org/music.mp3',
            kind: C2paSourceKind.audio,
          ),
          const C2paEditSource(
            path: 'assets/sound.mp3',
            kind: C2paSourceKind.audio,
          ),
        ]);
      },
    );
  });
}
