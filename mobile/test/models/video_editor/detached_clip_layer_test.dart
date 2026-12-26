import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
import 'package:pro_image_editor/core/models/layers/layer_interaction.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorLayerImage, EditorVideo;

DivineVideoClip _clip({
  String id = 'clip-1',
  String? filePath,
  String? thumbnailPath,
}) => DivineVideoClip(
  id: id,
  video: EditorVideo.file(filePath ?? '/docs/$id.mp4'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2026),
  targetAspectRatio: model.AspectRatio.square,
  originalAspectRatio: 1,
  trimStart: const Duration(seconds: 1),
  volume: 0.5,
  thumbnailPath: thumbnailPath,
);

WidgetLayer _widgetLayer({
  Map<String, dynamic>? meta,
  Map<String, dynamic>? exportMeta,
}) => WidgetLayer(
  widget: const SizedBox.shrink(),
  meta: meta,
  exportConfigs: WidgetLayerExportConfigs(id: 'l1', meta: exportMeta),
);

void main() {
  group(DetachedClipLayerData, () {
    test(
      'finds every detached clip asset reachable through editor history',
      () {
        final first = _clip(
          id: 'first',
          filePath: '/old/container/first.mp4',
          thumbnailPath: '/old/container/first.jpg',
        );
        final second = _clip(
          id: 'second',
          filePath: '/old/container/second.mp4',
          thumbnailPath: '/old/container/second.jpg',
        );

        final history = <String, dynamic>{
          'history': [
            {
              'layers': [
                DetachedClipLayerData(clip: first, layerId: 'layer-1').toMeta(),
              ],
            },
            {
              'layers': [
                DetachedClipLayerData(
                  clip: second,
                  layerId: 'layer-2',
                ).toMeta(),
              ],
            },
          ],
        };

        expect(
          DetachedClipLayerData.ownedFilePathsInHistory(history, '/documents'),
          {
            '/documents/first.mp4',
            '/documents/first.jpg',
            '/documents/second.mp4',
            '/documents/second.jpg',
          },
        );
      },
    );

    group('clipsInHistory', () {
      test('names each detached clip once, undone ones included', () {
        final first = _clip(id: 'first', filePath: '/old/first.mp4');
        final second = _clip(id: 'second', filePath: '/old/second.mp4');
        final history = <String, dynamic>{
          'history': [
            {
              'layers': [
                DetachedClipLayerData(clip: first, layerId: 'layer-1').toMeta(),
              ],
            },
            {
              'layers': [
                DetachedClipLayerData(clip: first, layerId: 'layer-1').toMeta(),
                DetachedClipLayerData(
                  clip: second,
                  layerId: 'layer-2',
                ).toMeta(),
              ],
            },
          ],
          'position': 0,
        };

        final clips = DetachedClipLayerData.clipsInHistory(
          history,
          '/documents',
        );

        expect(
          clips.map((clip) => (clip.id, clip.video?.file?.path)),
          equals([
            ('first', '/documents/first.mp4'),
            ('second', '/documents/second.mp4'),
          ]),
        );
      });

      test('names a later clip on the same file that shows more', () {
        final take = _clip(filePath: '/old/take.mp4');
        final dual = take.copyWith(
          secondaryCamera: SecondaryCameraTake(
            clip: _clip(id: 'second', filePath: '/old/second.mp4'),
          ),
        );
        final history = <String, dynamic>{
          'history': [
            for (final clip in [take, dual])
              {
                'layers': [
                  DetachedClipLayerData(
                    clip: clip,
                    layerId: 'layer-1',
                  ).toMeta(),
                ],
              },
          ],
        };

        final clips = DetachedClipLayerData.clipsInHistory(
          history,
          '/documents',
        );

        expect(
          clips.map((clip) => clip.secondaryCamera?.clip.id),
          equals([null, 'second']),
        );
      });

      test('skips a layer whose clip cannot be read', () {
        final history = <String, dynamic>{
          'history': [
            {
              'layers': [
                {
                  ...DetachedClipLayerData(
                    clip: _clip(filePath: '/old/clip-1.mp4'),
                    layerId: 'layer-1',
                  ).toMeta(),
                  detachedClipLayerClipKey: 'not a clip',
                },
              ],
            },
          ],
        };

        expect(
          DetachedClipLayerData.clipsInHistory(history, '/documents'),
          isEmpty,
        );
      });
    });

    test(
      "protects the backdrop photo a layer's own green screen points at",
      () {
        final history = <String, dynamic>{
          'history': [
            {
              'layers': [
                DetachedClipLayerData(
                  clip: _clip(filePath: '/old/clip-1.mp4'),
                  layerId: 'layer-1',
                  chromaKey: ClipChromaKey(
                    key: ChromaKey(
                      backgroundImage: EditorLayerImage.file('/old/wall.png'),
                    ),
                  ),
                ).toMeta(),
              ],
            },
          ],
        };

        // No clip references the photo — it belongs to the layer's key — so
        // without this the draft sweep would reap it.
        expect(
          DetachedClipLayerData.ownedFilePathsInHistory(history, '/documents'),
          {'/documents/clip-1.mp4', '/documents/wall.png'},
        );
      },
    );

    group('toMeta', () {
      test('marks the map as a detached clip and carries the clip', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(meta[detachedClipLayerKindKey], detachedClipLayerKind);
        expect(meta[detachedClipLayerClipKey], isA<Map<String, dynamic>>());
      });

      test('snapshots how long the clip plays', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        // 6 s file trimmed 1 s at the head.
        expect(
          DetachedClipLayerData.playbackDurationOf(meta),
          const Duration(seconds: 5),
        );
      });
    });

    group('fromMeta', () {
      test('round-trips the clip, resolving paths against documentsPath', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        final restored = DetachedClipLayerData.fromMeta(meta, '/new-docs');

        expect(restored, isNotNull);
        expect(restored!.clip.id, 'clip-1');
        // The clip serializes basenames so an iOS container move cannot strand
        // the layer's video; the path has to come back rooted at the new one.
        expect(restored.clip.video?.file?.path, '/new-docs/clip-1.mp4');
        expect(restored.clip.trimStart, const Duration(seconds: 1));
        expect(restored.clip.volume, 0.5);
        expect(restored.chromaKey, isNull);
      });

      test('round-trips the placeholder holding the slot', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          placeholderClipId: 'placeholder_1',
        ).toMeta();

        // Putting the clip back finds its slot by this id alone.
        expect(
          DetachedClipLayerData.fromMeta(meta, '/docs')?.placeholderClipId,
          'placeholder_1',
        );
        expect(
          DetachedClipLayerData.placeholderClipIdOf(meta),
          'placeholder_1',
        );
      });

      test('reads no placeholder when the gap was closed', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(DetachedClipLayerData.placeholderClipIdOf(meta), isNull);
        expect(
          DetachedClipLayerData.fromMeta(meta, '/docs')?.placeholderClipId,
          isNull,
        );
      });

      test('returns null for a sticker meta', () {
        final restored = DetachedClipLayerData.fromMeta({
          'description': 'a sticker',
        }, '/docs');

        expect(restored, isNull);
      });

      test('returns null rather than throwing on a corrupt clip payload', () {
        final restored = DetachedClipLayerData.fromMeta({
          detachedClipLayerKindKey: detachedClipLayerKind,
          detachedClipLayerClipKey: {'id': 'clip-1'},
        }, '/docs');

        // A single unreadable layer must not abort the whole editor import.
        expect(restored, isNull);
      });

      test('returns null when the clip payload is not a map', () {
        expect(
          DetachedClipLayerData.fromMeta({
            detachedClipLayerKindKey: detachedClipLayerKind,
            detachedClipLayerClipKey: 'nonsense',
          }, '/docs'),
          isNull,
        );
      });
    });

    test('protects the baked file a lifted key can be put back with', () {
      final history = <String, dynamic>{
        'history': [
          {
            'layers': [
              DetachedClipLayerData(
                clip: _clip(filePath: '/old/clip-1.mp4'),
                layerId: 'layer-1',
                chromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
                bakedChromaKey: const DetachedClipBakedChromaKey(
                  videoPath: '/old/clip-1_keyed.mp4',
                  sourcePath: '/old/clip-1.mp4',
                  chromaKey: ClipChromaKey(key: ChromaKey.greenScreen()),
                  thumbnailPath: '/old/clip-1_keyed.jpg',
                ),
              ).toMeta(),
            ],
          },
        ],
      };

      // The layer no longer plays the baked file, but putting the clip back
      // swaps it in again, so the draft sweep must not reap it.
      expect(
        DetachedClipLayerData.ownedFilePathsInHistory(history, '/documents'),
        {
          '/documents/clip-1.mp4',
          '/documents/clip-1_keyed.mp4',
          '/documents/clip-1_keyed.jpg',
        },
      );
    });

    test('protects the backdrop of a baked key the layer took off', () {
      final history = <String, dynamic>{
        'history': [
          {
            'layers': [
              // The live key is gone, so only the record still names the
              // image the baked file was keyed over.
              DetachedClipLayerData(
                clip: _clip(filePath: '/old/clip-1.mp4'),
                layerId: 'layer-1',
                bakedChromaKey: DetachedClipBakedChromaKey(
                  videoPath: '/old/clip-1_keyed.mp4',
                  sourcePath: '/old/clip-1.mp4',
                  chromaKey: const ClipChromaKey(
                    key: ChromaKey.greenScreen(),
                  ).withImageBackground('/old/backdrop.jpg'),
                ),
              ).toMeta(),
            ],
          },
        ],
      };

      expect(
        DetachedClipLayerData.ownedFilePathsInHistory(history, '/documents'),
        contains('/documents/backdrop.jpg'),
      );
    });

    group('bakedChromaKey', () {
      final meta = DetachedClipLayerData(
        clip: _clip(),
        layerId: 'layer-1',
        chromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
        bakedChromaKey: DetachedClipBakedChromaKey(
          videoPath: '/old/clip-1_keyed.mp4',
          sourcePath: '/old/clip-1.mp4',
          chromaKey: const ClipChromaKey(
            key: ChromaKey.greenScreen(),
          ).withColorBackground(const Color(0xFF3366FF)),
          thumbnailPath: '/old/clip-1_keyed.jpg',
        ),
      ).toMeta();

      test('round-trips through the meta, re-anchoring its files', () {
        final baked = DetachedClipLayerData.fromMeta(
          meta,
          '/new-docs',
        )!.bakedChromaKey!;

        expect(baked.videoPath, '/new-docs/clip-1_keyed.mp4');
        expect(baked.sourcePath, '/new-docs/clip-1.mp4');
        expect(baked.thumbnailPath, '/new-docs/clip-1_keyed.jpg');
        expect(baked.chromaKey.key.backgroundColor, const Color(0xFF3366FF));
      });

      test('keeps whether the baked file signs as an edit', () {
        DetachedClipBakedChromaKey roundTrip({required bool signsAsEdit}) {
          final record = DetachedClipBakedChromaKey(
            videoPath: '/old/clip-1_keyed.mp4',
            sourcePath: '/old/clip-1.mp4',
            chromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
            signsAsEdit: signsAsEdit,
          );
          return DetachedClipBakedChromaKey.fromJson(
            record.toJson(),
            '/docs',
          )!;
        }

        expect(roundTrip(signsAsEdit: true).signsAsEdit, isTrue);
        expect(roundTrip(signsAsEdit: false).signsAsEdit, isFalse);
        expect(
          DetachedClipLayerData.fromMeta(
            meta,
            '/docs',
          )!.bakedChromaKey!.signsAsEdit,
          isFalse,
        );
      });

      test('reads none from a layer that never had one', () {
        final plain = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(
          DetachedClipLayerData.fromMeta(plain, '/docs')!.bakedChromaKey,
          isNull,
        );
      });

      test('drops an unreadable record rather than the whole layer', () {
        final corrupt = {
          ...meta,
          detachedClipLayerBakedChromaKeyKey: {'video': 3},
        };

        final restored = DetachedClipLayerData.fromMeta(corrupt, '/docs');

        expect(restored, isNotNull);
        expect(restored!.bakedChromaKey, isNull);
        expect(restored.chromaKey, isNotNull);
      });

      test('drops a record whose key cannot be read', () {
        final corrupt = {
          ...meta,
          detachedClipLayerBakedChromaKeyKey: {
            'video': 'clip-1_keyed.mp4',
            'source': 'clip-1.mp4',
            'chromaKey': {'backgroundImage': 3},
          },
        };

        final restored = DetachedClipLayerData.fromMeta(corrupt, '/docs');

        expect(restored, isNotNull);
        expect(restored!.bakedChromaKey, isNull);
        expect(restored.chromaKey, isNotNull);
      });

      test('goes when a crop replaces the footage it was baked from', () {
        final cropped = _clip(filePath: '/docs/clip-1_cropped.mp4');

        final updated = DetachedClipLayerData.withClip(meta, cropped);

        final restored = DetachedClipLayerData.fromMeta(updated, '/docs')!;
        expect(restored.bakedChromaKey, isNull);
        // The live key describes the layer, not the footage, and stays.
        expect(restored.chromaKey, isNotNull);
      });
    });

    group('chromaKey', () {
      final keyed = DetachedClipLayerData(
        clip: _clip(),
        layerId: 'layer-1',
        chromaKey: ClipChromaKey(
          key: ChromaKey(
            color: const Color(0xFF19A55B),
            similarity: 0.1,
            backgroundImage: EditorLayerImage.file('/old/wall.png'),
          ),
        ),
      ).toMeta();

      test('round-trips through the meta, re-anchoring the backdrop photo', () {
        final restored = DetachedClipLayerData.fromMeta(keyed, '/new-docs');

        final key = restored!.chromaKey!.key;
        expect(key.color, const Color(0xFF19A55B));
        expect(key.similarity, 0.1);
        // Stored as a basename like every other clip asset, so an iOS
        // container move cannot strand the layer's backdrop.
        expect(
          restored.chromaKey!.backgroundImagePath,
          '/new-docs/wall.png',
        );
      });

      test('hasChromaKey reads the map without resolving paths', () {
        expect(DetachedClipLayerData.hasChromaKey(keyed), isTrue);
        expect(
          DetachedClipLayerData.hasChromaKey(
            DetachedClipLayerData(clip: _clip(), layerId: 'l').toMeta(),
          ),
          isFalse,
        );
        expect(
          DetachedClipLayerData.hasChromaKey({'kind': 'sticker'}),
          isFalse,
        );
      });

      test('drops an unreadable key rather than the whole layer', () {
        final corrupt = {...keyed, detachedClipLayerChromaKeyKey: 'nope'};

        final restored = DetachedClipLayerData.fromMeta(corrupt, '/docs');

        expect(restored, isNotNull);
        expect(restored!.clip.id, 'clip-1');
        expect(restored.chromaKey, isNull);
      });

      test('withChromaKey puts a key on a layer that had none', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          sourceOffset: const Duration(seconds: 2),
        ).toMeta();

        final updated = DetachedClipLayerData.withChromaKey(
          meta,
          const ClipChromaKey(key: ChromaKey.blueScreen()),
        );

        expect(DetachedClipLayerData.hasChromaKey(updated), isTrue);
        expect(
          DetachedClipLayerData.fromMeta(
            updated,
            '/docs',
          )!.chromaKey!.key.color,
          const ChromaKey.blueScreen().color,
        );
        // The rest of the layer is untouched.
        expect(DetachedClipLayerData.layerIdOf(updated), 'layer-1');
        expect(
          DetachedClipLayerData.sourceOffsetOf(updated),
          const Duration(seconds: 2),
        );
        expect(
          updated![detachedClipLayerClipKey],
          meta[detachedClipLayerClipKey],
        );
      });

      test('withChromaKey takes the key off again', () {
        final updated = DetachedClipLayerData.withChromaKey(keyed, null);

        expect(DetachedClipLayerData.hasChromaKey(updated), isFalse);
        expect(updated, isNot(contains(detachedClipLayerChromaKeyKey)));
      });

      test('withChromaKey leaves a sticker alone', () {
        expect(
          DetachedClipLayerData.withChromaKey({'kind': 'sticker'}, null),
          isNull,
        );
      });

      test('rebase carries the key onto a copy', () {
        final copy = DetachedClipLayerData.rebase(keyed, layerId: 'copy');

        expect(DetachedClipLayerData.hasChromaKey(copy), isTrue);
      });
    });

    group('opacity', () {
      test('round-trips through the meta', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          opacity: 0.4,
        ).toMeta();

        expect(DetachedClipLayerData.opacityOf(meta), 0.4);
        expect(DetachedClipLayerData.fromMeta(meta, '/docs')!.opacity, 0.4);
      });

      test('reads a layer without the key as fully opaque', () {
        // Every layer saved before opacity existed has no key, and a solid
        // layer still writes none, so its meta stays exactly as it was.
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(meta, isNot(contains(detachedClipLayerOpacityKey)));
        expect(DetachedClipLayerData.opacityOf(meta), 1);
        expect(DetachedClipLayerData.fromMeta(meta, '/docs')!.opacity, 1);
      });

      test('keeps a stored value inside the range the export accepts', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        // `VideoLayer` asserts 0 to 1, so a damaged draft must not reach it.
        expect(
          DetachedClipLayerData.opacityOf({
            ...meta,
            detachedClipLayerOpacityKey: 1.7,
          }),
          1,
        );
        expect(
          DetachedClipLayerData.opacityOf({
            ...meta,
            detachedClipLayerOpacityKey: -0.2,
          }),
          0,
        );
        expect(
          DetachedClipLayerData.opacityOf({
            ...meta,
            detachedClipLayerOpacityKey: 'half',
          }),
          1,
        );
      });

      test('withOpacity sets the value and leaves the rest of the layer', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          sourceOffset: const Duration(seconds: 2),
        ).toMeta();

        final faded = DetachedClipLayerData.withOpacity(meta, 0.25);

        expect(DetachedClipLayerData.opacityOf(faded), 0.25);
        expect(DetachedClipLayerData.layerIdOf(faded), 'layer-1');
        expect(
          DetachedClipLayerData.sourceOffsetOf(faded),
          const Duration(seconds: 2),
        );
        expect(
          faded![detachedClipLayerClipKey],
          meta[detachedClipLayerClipKey],
        );

        // Back to solid drops the key, so the layer reads like one that was
        // never faded.
        final solid = DetachedClipLayerData.withOpacity(faded, 1);
        expect(solid, isNot(contains(detachedClipLayerOpacityKey)));
        expect(
          DetachedClipLayerData.withOpacity({'kind': 'sticker'}, 0.5),
          isNull,
        );
      });
    });

    group('volume', () {
      test("reads the detached clip's own volume", () {
        // The canvas player and the export both play the clip at this.
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(DetachedClipLayerData.volumeOf(meta), 0.5);
      });

      test('keeps a stored value inside the range the editor offers', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();
        Map<String, dynamic> withRaw(Object? volume) => {
          ...meta,
          detachedClipLayerClipKey: {
            ...meta[detachedClipLayerClipKey] as Map<String, dynamic>,
            'volume': volume,
          },
        };

        expect(DetachedClipLayerData.volumeOf(withRaw(4)), 3);
        expect(DetachedClipLayerData.volumeOf(withRaw(-1)), 0);
        expect(DetachedClipLayerData.volumeOf(withRaw('loud')), 1);
        expect(DetachedClipLayerData.volumeOf({'kind': 'sticker'}), 1);
      });

      test('withVolume sets the value and leaves the rest of the layer', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          sourceOffset: const Duration(seconds: 2),
          opacity: 0.4,
        ).toMeta();

        final muted = DetachedClipLayerData.withVolume(meta, 0);

        expect(DetachedClipLayerData.volumeOf(muted), 0);
        // What the export reads: the clip the meta carries.
        expect(DetachedClipLayerData.fromMeta(muted, '/docs')!.clip.volume, 0);
        expect(DetachedClipLayerData.opacityOf(muted), 0.4);
        expect(
          DetachedClipLayerData.sourceOffsetOf(muted),
          const Duration(seconds: 2),
        );
        // The original map is left as it was, so the history entry it came
        // from keeps its volume.
        expect(DetachedClipLayerData.volumeOf(meta), 0.5);
        expect(
          DetachedClipLayerData.withVolume({'kind': 'sticker'}, 0),
          isNull,
        );
      });
    });

    group('withClip', () {
      test("swaps the footage and keeps the layer's own settings", () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          sourceOffset: const Duration(seconds: 2),
          chromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
        ).toMeta();
        // A crop re-renders to a new file with a new shape.
        final cropped = DivineVideoClip(
          id: 'clip-1',
          video: EditorVideo.file('/docs/clip-1_cropped.mp4'),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.square,
          originalAspectRatio: 0.5,
          trimStart: const Duration(seconds: 1),
        );

        final updated = DetachedClipLayerData.withClip(meta, cropped);
        final restored = DetachedClipLayerData.fromMeta(updated, '/docs')!;

        expect(restored.clip.video?.file?.path, '/docs/clip-1_cropped.mp4');
        expect(restored.clip.originalAspectRatio, 0.5);
        // Rebuilding the meta from the clip alone reset both of these: the
        // split tail rewound to the clip's first frame and the key was gone.
        expect(restored.layerId, 'layer-1');
        expect(restored.sourceOffset, const Duration(seconds: 2));
        expect(restored.chromaKey, isNotNull);
      });

      test('re-snapshots how long the new footage plays', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();
        final shorter = DivineVideoClip(
          id: 'clip-1',
          video: EditorVideo.file('/docs/clip-1.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.square,
          originalAspectRatio: 1,
        );

        final updated = DetachedClipLayerData.withClip(meta, shorter);

        expect(
          DetachedClipLayerData.playbackDurationOf(updated),
          const Duration(seconds: 3),
        );
      });

      test('leaves a sticker alone', () {
        expect(
          DetachedClipLayerData.withClip({'kind': 'sticker'}, _clip()),
          isNull,
        );
      });
    });

    group('playbackDurationOf', () {
      test('returns null for a sticker meta', () {
        expect(
          DetachedClipLayerData.playbackDurationOf({'description': 'sticker'}),
          isNull,
        );
      });

      test('returns null for a detached meta written before the key', () {
        // An older draft's layer has no snapshot; the timeline then leaves the
        // bar unbounded rather than capping it at zero.
        expect(
          DetachedClipLayerData.playbackDurationOf({
            detachedClipLayerKindKey: detachedClipLayerKind,
          }),
          isNull,
        );
      });
    });

    group('rebase', () {
      test('re-points a copy at its own layer', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        final copy = DetachedClipLayerData.rebase(
          meta,
          layerId: 'layer-1_copy',
        );

        // Without this the copy reads the original's window off the timeline
        // while the export uses its own, and the two only agree while the copy
        // has not been moved.
        expect(DetachedClipLayerData.layerIdOf(copy), 'layer-1_copy');
        expect(copy![detachedClipLayerClipKey], meta[detachedClipLayerClipKey]);
      });

      test('keeps the existing offset when none is given', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
          sourceOffset: const Duration(seconds: 2),
        ).toMeta();

        final copy = DetachedClipLayerData.rebase(meta, layerId: 'copy');

        // A duplicate shows the same stretch of footage as its source.
        expect(
          DetachedClipLayerData.sourceOffsetOf(copy),
          const Duration(seconds: 2),
        );
      });

      test('carries a new offset for a split tail', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        final tail = DetachedClipLayerData.rebase(
          meta,
          layerId: 'tail',
          sourceOffset: const Duration(seconds: 3),
        );

        expect(
          DetachedClipLayerData.sourceOffsetOf(tail),
          const Duration(seconds: 3),
        );
      });

      test('leaves a sticker alone', () {
        expect(
          DetachedClipLayerData.rebase({'kind': 'sticker'}, layerId: 'x'),
          isNull,
        );
      });
    });

    group('remainingPlaybackOf', () {
      test('is the whole clip for a layer that starts at its head', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        // Six seconds of source less the one-second trim.
        expect(
          DetachedClipLayerData.remainingPlaybackOf(meta),
          const Duration(seconds: 5),
        );
      });

      test('is what is left after a split', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'tail',
          sourceOffset: const Duration(seconds: 4),
        ).toMeta();

        // The timeline caps the bar at this, so a tail cannot be stretched
        // back over footage that is behind its own start.
        expect(
          DetachedClipLayerData.remainingPlaybackOf(meta),
          const Duration(seconds: 1),
        );
      });

      test('never goes negative', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'tail',
          sourceOffset: const Duration(seconds: 9),
        ).toMeta();

        expect(
          DetachedClipLayerData.remainingPlaybackOf(meta),
          Duration.zero,
        );
      });
    });

    group('isDetachedClipLayer', () {
      test('is true for a layer whose export meta carries the marker', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(
          DetachedClipLayerData.isDetachedClipLayer(
            _widgetLayer(exportMeta: meta),
          ),
          isTrue,
        );
      });

      test('is true for a live layer that only set Layer.meta', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(
          DetachedClipLayerData.isDetachedClipLayer(_widgetLayer(meta: meta)),
          isTrue,
        );
      });

      test('is false for a sticker layer', () {
        expect(
          DetachedClipLayerData.isDetachedClipLayer(
            _widgetLayer(meta: {'description': 'a sticker'}),
          ),
          isFalse,
        );
      });

      test('is false for a non-widget layer', () {
        expect(
          DetachedClipLayerData.isDetachedClipLayer(TextLayer(text: 'hi')),
          isFalse,
        );
      });
    });

    group('metaOf', () {
      test('prefers the export meta a re-imported layer comes back with', () {
        final exportMeta = DetachedClipLayerData(
          clip: _clip(id: 'a'),
          layerId: 'layer-1',
        ).toMeta();

        final found = DetachedClipLayerData.metaOf(
          _widgetLayer(meta: {'description': 'stale'}, exportMeta: exportMeta),
        );

        expect(found, same(exportMeta));
      });

      test('falls back to the live layer meta', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();

        expect(
          DetachedClipLayerData.metaOf(_widgetLayer(meta: meta)),
          same(meta),
        );
      });

      test('returns null when neither slot carries the marker', () {
        expect(DetachedClipLayerData.metaOf(_widgetLayer()), isNull);
      });
    });

    group('withRotatableDetachedClips', () {
      Map<String, dynamic> historyWith(Map<String, dynamic> layer) => {
        'history': [
          {
            'layers': [layer],
          },
        ],
      };

      Map<String, dynamic> detachedLayerMap({
        Map<String, dynamic>? interaction,
        bool metaInExportConfigs = false,
      }) {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();
        return {
          'type': 'widget',
          'x': 1.0,
          'interaction': ?interaction,
          if (metaInExportConfigs)
            'exportConfigs': {'id': 'l1', 'meta': meta}
          else
            'meta': meta,
        };
      }

      Map<String, dynamic>? interactionOf(Map<String, dynamic> history) {
        final layers =
            (history['history'] as List).first as Map<String, dynamic>;
        final layer = (layers['layers'] as List).first as Map<String, dynamic>;
        return layer['interaction'] as Map<String, dynamic>?;
      }

      test('lifts the rotation lock an older draft stored', () {
        final migrated = DetachedClipLayerData.withRotatableDetachedClips(
          historyWith(
            detachedLayerMap(
              interaction: {'enableRotate': false, 'enableScale': true},
            ),
          ),
        );

        expect(interactionOf(migrated)!['enableRotate'], isTrue);
      });

      test('leaves every other permission the draft stored alone', () {
        final migrated = DetachedClipLayerData.withRotatableDetachedClips(
          historyWith(
            detachedLayerMap(
              interaction: {
                'enableRotate': false,
                'enableScale': false,
                'enableMove': false,
                'enableSelection': true,
                'enableEdit': false,
              },
            ),
          ),
        );

        final interaction = interactionOf(migrated)!;
        expect(interaction['enableScale'], isFalse);
        expect(interaction['enableMove'], isFalse);
        expect(interaction['enableSelection'], isTrue);
        expect(interaction['enableEdit'], isFalse);
      });

      test('reaches a layer whose marker sits in exportConfigs', () {
        // What a re-imported layer comes back as — the slot
        // `WidgetLayer.fromMap` hands to the widget loader.
        final migrated = DetachedClipLayerData.withRotatableDetachedClips(
          historyWith(
            detachedLayerMap(
              interaction: {'enableRotate': false},
              metaInExportConfigs: true,
            ),
          ),
        );

        expect(interactionOf(migrated)!['enableRotate'], isTrue);
      });

      test('invents no policy for a layer that stored none', () {
        // An absent interaction map already means "everything allowed";
        // writing one would restrict the other four flags by omission.
        final migrated = DetachedClipLayerData.withRotatableDetachedClips(
          historyWith(detachedLayerMap()),
        );

        expect(interactionOf(migrated), isNull);
      });

      test('leaves a layer that is not a detached clip untouched', () {
        final migrated = DetachedClipLayerData.withRotatableDetachedClips(
          historyWith({
            'type': 'widget',
            'meta': {'kind': 'divine.sticker'},
            'interaction': {'enableRotate': false},
          }),
        );

        expect(interactionOf(migrated)!['enableRotate'], isFalse);
      });

      test('migrates undo entries too, not just the active one', () {
        // Undo would otherwise step back onto a layer that cannot be turned.
        final migrated = DetachedClipLayerData.withRotatableDetachedClips({
          'history': [
            {
              'layers': [
                detachedLayerMap(interaction: {'enableRotate': false}),
              ],
            },
            {
              'layers': [
                detachedLayerMap(interaction: {'enableRotate': false}),
              ],
            },
          ],
        });

        for (final entry in migrated['history']! as List) {
          final layer = ((entry as Map)['layers'] as List).first as Map;
          expect(
            (layer['interaction']! as Map)['enableRotate'],
            isTrue,
          );
        }
      });

      test('lifts the lock where a real draft stores it, in references', () {
        // A draft holds each layer's full map once, under `references`; its
        // history entries carry only the layer id plus what changed, and
        // import rebuilds each entry from that shared map. Undo entries
        // become rotatable through the reference, not through their own copy.
        final migrated = DetachedClipLayerData.withRotatableDetachedClips({
          'position': 1,
          'references': {
            'layer-1': {
              'id': 'layer-1',
              ...detachedLayerMap(interaction: {'enableRotate': false}),
            },
          },
          'history': [
            {
              'layers': [
                {'id': 'layer-1'},
              ],
            },
            {
              'layers': [
                {'id': 'layer-1', 'x': 2.0},
              ],
            },
          ],
        });

        final reference = (migrated['references']! as Map)['layer-1']! as Map;
        expect((reference['interaction']! as Map)['enableRotate'], isTrue);
        expect(migrated['position'], 1);
        expect(migrated['history'], [
          {
            'layers': [
              {'id': 'layer-1'},
            ],
          },
          {
            'layers': [
              {'id': 'layer-1', 'x': 2.0},
            ],
          },
        ]);
      });

      test('lifts the lock from a serialized WidgetLayer on import', () {
        final meta = DetachedClipLayerData(
          clip: _clip(),
          layerId: 'layer-1',
        ).toMeta();
        final layer = WidgetLayer(
          id: 'layer-1',
          widget: const SizedBox.shrink(),
          meta: meta,
          interaction: LayerInteraction(enableRotate: false),
          exportConfigs: WidgetLayerExportConfigs(id: 'detached-1', meta: meta),
        );
        final history = <String, dynamic>{
          'version': '6.5.0',
          'position': 0,
          'references': {'layer-1': layer.toMap()},
          'history': [
            {
              'layers': [
                {'id': 'layer-1'},
              ],
            },
          ],
        };

        final imported = ImportStateHistory.fromMap(
          DetachedClipLayerData.withRotatableDetachedClips(history),
          configs: ImportEditorConfigs(
            widgetLoader: (_, {meta}) => const SizedBox.shrink(),
          ),
        );

        final restored = imported.stateHistory.single.layers.single;
        expect(restored, isA<WidgetLayer>());
        expect((restored as WidgetLayer).interaction.enableRotate, isTrue);
      });

      test('returns an already rotatable draft as it came', () {
        // Runs on every build of the editor; a draft saved under this build
        // has nothing to lift and must not be copied each time.
        final history = historyWith(
          detachedLayerMap(interaction: {'enableRotate': true}),
        );

        expect(
          DetachedClipLayerData.withRotatableDetachedClips(history),
          same(history),
        );
      });

      test("leaves the caller's history untouched", () {
        final original = historyWith(
          detachedLayerMap(interaction: {'enableRotate': false}),
        );

        DetachedClipLayerData.withRotatableDetachedClips(original);

        expect(interactionOf(original)!['enableRotate'], isFalse);
      });
    });

    group('withRestoredDetachedClipExportMeta', () {
      final placedMeta = DetachedClipLayerData(
        clip: _clip(),
        layerId: 'layer-1',
      ).toMeta();
      final keyedMeta = DetachedClipLayerData.withChromaKey(
        placedMeta,
        const ClipChromaKey(key: ChromaKey.blueScreen()),
      )!;

      Map<String, dynamic> placedReference() => WidgetLayer(
        id: 'layer-1',
        widget: const SizedBox.shrink(),
        meta: placedMeta,
        exportConfigs: WidgetLayerExportConfigs(
          id: 'layer-1',
          meta: placedMeta,
        ),
      ).toMap();

      test('restores a green screen applied after the clip was placed', () {
        // What pro_image_editor before 14.11.1 wrote: the layer placed in the
        // first entry, keyed in the second, moved in the third. The keying
        // diff carries `meta` but no `exportConfigs`.
        final history = <String, dynamic>{
          'version': '6.5.0',
          'position': 2,
          'references': {'layer-1': placedReference()},
          'history': [
            {
              'layers': [
                {'id': 'layer-1'},
              ],
            },
            {
              'layers': [
                {'id': 'layer-1', 'meta': keyedMeta},
              ],
            },
            {
              'layers': [
                {'id': 'layer-1', 'x': 12.0},
              ],
            },
          ],
        };
        final loadedMeta = <Map<String, dynamic>?>[];

        final imported = ImportStateHistory.fromMap(
          DetachedClipLayerData.withRestoredDetachedClipExportMeta(history),
          configs: ImportEditorConfigs(
            widgetLoader: (_, {meta}) {
              loadedMeta.add(meta);
              return const SizedBox.shrink();
            },
          ),
        );

        expect(loadedMeta, [placedMeta, keyedMeta, keyedMeta]);
        final restored = imported.stateHistory.last.layers.single;
        expect(
          DetachedClipLayerData.hasChromaKey(
            DetachedClipLayerData.metaOf(restored),
          ),
          isTrue,
        );
        expect(restored.offset.dx, 12);
        expect(
          ((history['history'] as List)[1] as Map)['layers'],
          [
            {'id': 'layer-1', 'meta': keyedMeta},
          ],
          reason: "the caller's history is left as it was",
        );
      });

      test('returns a history whose export meta is current as it came', () {
        // Runs on every draft load; one saved with the fixed package writes
        // the export configs into the diff and has nothing to restore.
        final history = <String, dynamic>{
          'references': {'layer-1': placedReference()},
          'history': [
            {
              'layers': [
                {'id': 'layer-1'},
              ],
            },
            {
              'layers': [
                {
                  'id': 'layer-1',
                  'meta': keyedMeta,
                  'exportConfigs': {'id': 'layer-1', 'meta': keyedMeta},
                },
              ],
            },
          ],
        };

        expect(
          DetachedClipLayerData.withRestoredDetachedClipExportMeta(history),
          same(history),
        );
      });
    });
  });
}
