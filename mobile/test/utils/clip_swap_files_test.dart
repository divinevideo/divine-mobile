// ABOUTME: Tests finding, signing sources of and dropping the files the editor
// ABOUTME: can swap in as a clip's video, in clips and serialized drafts.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_boomerang.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/clip_stabilization.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
import 'package:openvine/utils/clip_swap_files.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

const _docs = '/documents';
const _take = C2paEditSource(path: '$_docs/take.mp4');

DivineVideoClip _clip(String id, {String? file}) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('$_docs/${file ?? id}.mp4'),
  duration: const Duration(seconds: 2),
  recordedAt: DateTime.utc(2026, 12),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
);

void main() {
  group('editStepsOf', () {
    DivineVideoClip stills(
      List<StopMotionClipFrame> frames, {
      bool importedSource = false,
    }) => DivineVideoClip(
      id: 'stills',
      stopMotionFrames: frames,
      duration: const Duration(seconds: 1),
      recordedAt: DateTime.utc(2026, 12),
      targetAspectRatio: .vertical,
      originalAspectRatio: 9 / 16,
      importedSource: importedSource,
    );

    const photo = StopMotionClipFrame(
      path: '$_docs/photo.jpg',
      duration: Duration(milliseconds: 100),
    );
    const sampled = StopMotionClipFrame(
      path: '$_docs/sampled.jpg',
      duration: Duration(milliseconds: 100),
      derivedFrom: [_take],
    );

    test('signs a still made from footage as an edit of it', () {
      expect(editStepsOf(stills(const [photo, sampled])), [
        (path: sampled.path, sources: const [_take]),
      ]);
    });

    test('signs a still turned in a clip someone else sent', () {
      // A received draft loses every still's sources, so any it names were
      // recorded on this device.
      expect(editStepsOf(stills(const [sampled], importedSource: true)), [
        (path: sampled.path, sources: const [_take]),
      ]);
    });

    test('leaves a still named among its own sources alone', () {
      final own = StopMotionClipFrame(
        path: photo.path,
        duration: photo.duration,
        derivedFrom: [
          C2paEditSource(path: photo.path, kind: C2paSourceKind.image),
        ],
      );

      expect(editStepsOf(stills([own])), isEmpty);
    });
  });

  group('swapFiles', () {
    test('names nothing for a clip the editor has not changed', () {
      expect(_clip('take').swapFiles, isEmpty);
    });

    test('names both directions of a reversed clip with its sources', () {
      final clip = _clip('reversed').copyWith(
        reversed: true,
        forwardVideoPath: '$_docs/take.mp4',
        reversedVideoPath: '$_docs/reversed.mp4',
        derivedFrom: const [_take],
      );

      expect(
        clip.swapFiles,
        equals(const [
          ClipSwapFile('$_docs/take.mp4', [_take]),
          ClipSwapFile('$_docs/reversed.mp4', [_take]),
        ]),
      );
    });

    test('names the footage before a stabilization and a boomerang', () {
      final clip = _clip('edited').copyWith(
        stabilization: const ClipStabilization(
          rawSourcePath: '$_docs/raw.mp4',
          windowStart: Duration.zero,
          sourceDuration: Duration(seconds: 2),
          sourceDerivedFrom: [_take],
        ),
        boomerang: const ClipBoomerang(
          sourcePath: '$_docs/before-bounce.mp4',
          sourceDuration: Duration(seconds: 2),
        ),
      );

      expect(
        clip.swapFiles,
        equals(const [
          ClipSwapFile('$_docs/raw.mp4', [_take]),
          ClipSwapFile('$_docs/before-bounce.mp4', null),
        ]),
      );
    });

    test('names the footage a green screen was applied to', () {
      final clip = _clip('keyed').copyWith(
        chromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
        chromaKeySourcePath: '$_docs/unkeyed.mp4',
        derivedFrom: const [_take],
      );

      expect(
        clip.swapFiles,
        equals(const [
          ClipSwapFile('$_docs/unkeyed.mp4', [_take]),
        ]),
      );
    });
  });

  group('trackClipsInHistory', () {
    test('reads every timeline the history holds, once per clip', () {
      final history = {
        'history': [
          {
            'meta': {
              VideoEditorConstants.clipsStateHistoryKey: [
                _clip('a').toJson(),
                _clip('b').toJson(),
              ],
            },
          },
          {
            'meta': {
              VideoEditorConstants.clipsStateHistoryKey: [
                _clip('a').toJson(),
                {'id': 'broken', 'duration': 'soon'},
                'not a clip',
              ],
            },
          },
        ],
      };

      expect(
        trackClipsInHistory(history, _docs).map((clip) => clip.id),
        equals(['a', 'b']),
      );
    });
  });

  group('trackClipsInHistory with one file in two steps', () {
    test('names a later clip on the same file that shows more', () {
      final dual = _clip('a').copyWith(
        secondaryCamera: SecondaryCameraTake(clip: _clip('a-second')),
      );
      final history = {
        'history': [
          for (final clip in [_clip('a'), dual])
            {
              'meta': {
                VideoEditorConstants.clipsStateHistoryKey: [clip.toJson()],
              },
            },
        ],
      };

      expect(
        trackClipsInHistory(
          history,
          _docs,
        ).map((clip) => clip.secondaryCamera?.clip.id),
        equals([null, 'a-second']),
      );
    });
  });

  group('bakedSwapFilesInHistory', () {
    test('names the keyed file a laid-over clip takes back', () {
      const key = ClipChromaKey(key: ChromaKey.greenScreen());
      final overlay = _clip('overlay').copyWith(derivedFrom: const [_take]);
      final history = {
        'history': [
          {
            'layers': [
              DetachedClipLayerData(
                clip: overlay,
                layerId: 'layer-1',
                chromaKey: key,
                bakedChromaKey: const DetachedClipBakedChromaKey(
                  videoPath: '$_docs/overlay_keyed.mp4',
                  sourcePath: '$_docs/overlay.mp4',
                  chromaKey: key,
                ),
              ).toMeta(),
              DetachedClipLayerData(
                clip: _clip('plain'),
                layerId: 'layer-2',
              ).toMeta(),
            ],
          },
        ],
      };

      final found = bakedSwapFilesInHistory(history, _docs);

      expect(found.map((entry) => entry.clip.id), equals(['overlay']));
      expect(
        found.single.file,
        equals(
          ClipSwapFile(
            '$_docs/overlay_keyed.mp4',
            overlay.sourcesWithChromaKey(key),
          ),
        ),
      );
    });
  });

  group('swapFileNamesIn and withoutSwapFiles', () {
    final json = <String, dynamic>{
      'clips': [
        {
          'id': 'clip',
          'forwardVideoPath': 'take.mp4',
          'reversedVideoPath': 'reversed.mp4',
          'chromaKeySourcePath': 'unkeyed.mp4',
          'stabilization': {'rawSourcePath': 'raw.mp4'},
          'boomerang': {'boomerangSourcePath': 'before-bounce.mp4'},
          'retainedSourcePaths': ['raw.mp4', 'kept.mp4'],
        },
      ],
      'layers': [
        {
          detachedClipLayerBakedChromaKeyKey: {
            'video': 'keyed.mp4',
            'source': 'overlay.mp4',
          },
        },
      ],
    };

    test('finds every swap file at any depth', () {
      expect(
        swapFileNamesIn(json),
        equals({
          'take.mp4',
          'reversed.mp4',
          'unkeyed.mp4',
          'raw.mp4',
          'before-bounce.mp4',
          'keyed.mp4',
        }),
      );
    });

    test('returns the json itself when every file is kept', () {
      expect(identical(withoutSwapFiles(json, (_) => true), json), isTrue);
    });

    test('drops the field, or whole record, of each refused file', () {
      const refused = {'reversed.mp4', 'raw.mp4', 'keyed.mp4'};

      final kept =
          withoutSwapFiles(json, (name) => !refused.contains(name))!
              as Map<String, dynamic>;

      final clip = (kept['clips'] as List).single as Map<String, dynamic>;
      expect(
        clip.keys,
        unorderedEquals([
          'id',
          'forwardVideoPath',
          'chromaKeySourcePath',
          'boomerang',
          'retainedSourcePaths',
        ]),
      );
      expect(clip['retainedSourcePaths'], equals(['kept.mp4']));
      final layer = (kept['layers'] as List).single as Map<String, dynamic>;
      expect(layer, isEmpty);
      expect(
        swapFileNamesIn(kept),
        equals({'take.mp4', 'unkeyed.mp4', 'before-bounce.mp4'}),
      );
    });
  });
}
