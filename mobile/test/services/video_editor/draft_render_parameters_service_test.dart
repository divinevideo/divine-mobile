// ABOUTME: Tests DraftRenderParametersService restoring a draft's overlays
// ABOUTME: Covers layers, timed filters, tune and the graceful degrade paths

import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide AspectRatio;
import 'package:models/models.dart'
    show AspectRatio, AudioEvent, LocalizedText, StickerData, StickerPackData;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/aspect_ratio_extensions.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/sticker_group.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/secondary_camera_take.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart';
import 'package:openvine/services/video_editor/layer_capture_resolution.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/widgets/video_editor/detached_clip/detached_clip_layer_view.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_layer_actions.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_view.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_layer_actions.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_group.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorVideo, VideoEffect;

DivineVideoClip _clip({double originalAspectRatio = 9 / 16}) => DivineVideoClip(
  id: 'clip_1',
  video: EditorVideo.file('/tmp/test.mp4'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2025),
  originalAspectRatio: originalAspectRatio,
  targetAspectRatio: .vertical,
);

DivineVideoDraft _draft({
  Map<String, dynamic> editorStateHistory = const {},
  Map<String, dynamic> editorEditingParameters = const {},
  AudioEvent? selectedSound,
  DivineVideoClip? clip,
}) => DivineVideoDraft(
  id: 'draft_1',
  clips: [clip ?? _clip()],
  title: '',
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.draft,
  publishAttempts: 0,
  editorStateHistory: editorStateHistory,
  editorEditingParameters: editorEditingParameters,
  selectedSound: selectedSound,
);

/// The persisted shape of a session laid out against [bodySize].
///
/// This is what `CompleteParameters.toMap` writes into a draft — note it has
/// no `capturedLayers`, `filterStates`, `tuneAdjustments` or `audioTracks`,
/// which is the gap the service exists to close.
Map<String, dynamic> _persistedParameters({Size? bodySize}) => {
  if (bodySize != null)
    'bodySize': {'width': bodySize.width, 'height': bodySize.height},
};

/// The history a session exports, its one entry holding [meta]. A draft
/// saved by backing out of the editor stores only this: the editor writes its
/// parameters on Next.
Map<String, dynamic> _historyWithMeta(Map<String, dynamic> meta) => {
  'position': 0,
  'references': const <String, dynamic>{},
  'history': [
    {'layers': const <Object>[], 'meta': meta},
  ],
};

Map<String, dynamic> _historyWithTextLayer() => {
  'position': 0,
  'references': {
    'text-1': TextLayer(id: 'text-1', text: 'hello').toMap(),
  },
  'history': [
    {
      'layers': [
        {'id': 'text-1'},
      ],
    },
  ],
};

void main() {
  group(DraftRenderParametersService, () {
    late LayerRasterizer rasterizer;
    late DraftRenderParametersService service;

    setUp(() {
      rasterizer = LayerRasterizer();
      service = DraftRenderParametersService(rasterizer: rasterizer);
    });

    tearDown(() {
      rasterizer.dispose();
      VideoEditorRenderService.renderVideoToClipOverride = null;
      VideoEditorRenderService.renderVideoOverride = null;
    });

    for (final limit in [null, VideoEditorConstants.seriesMaxDuration]) {
      test(
        'passes the persisted output limit $limit through background rendering',
        () async {
          Duration? received;
          VideoEditorRenderService.renderVideoOverride =
              ({
                required clips,
                required usePersistentStorage,
                aspectRatio,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                received = maxOutputDuration;
                return null; // Stop at the native encoder boundary.
              };
          await expectLater(
            service.renderDraft(_draft().copyWith(maxOutputDuration: limit)),
            throwsA(isA<Exception>()),
          );
          expect(received, limit ?? VideoEditorConstants.maxDuration);
        },
      );
    }

    for (final freshProof in [null, '{"fresh":"proof"}']) {
      test(
        're-renders saved layers and replaces the proof with $freshProof',
        () async {
          final stub = _StubLayerRasterizer();
          addTearDown(stub.dispose);
          final draft =
              _draft(
                editorEditingParameters: _persistedParameters(
                  bodySize: const Size(300, 500),
                ),
                editorStateHistory: _historyWithTextLayer(),
              ).copyWith(
                finalRenderVersion: 0,
                proofManifestJson: '{"old":"proof"}',
              );
          final output = _clip().copyWith(
            video: EditorVideo.file('/tmp/fresh.mp4'),
          );
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                parameters,
                taskId,
                maxOutputDuration,
              }) async {
                expect(parameters!.capturedLayers, hasLength(1));
                expect(
                  parameters.capturedLayers.single.bytes,
                  orderedEquals([1, 2, 3]),
                );
                expect(clips, draft.clips);
                expect(editorStateHistory, draft.editorStateHistory);
                expect(taskId, draft.id);
                return (output, freshProof);
              };

          final result = await DraftRenderParametersService(rasterizer: stub)
              .renderDraft(draft);

          expect(result.finalRenderedClip, same(output));
          expect(
            result.finalRenderVersion,
            DivineVideoDraft.currentFinalRenderVersion,
          );
          expect(result.proofManifestJson, freshProof);
          expect(result.lastModified, draft.lastModified);
        },
      );
    }

    test('renders a take still waiting on its recorded key keyed', () async {
      final pending = _clip().copyWith(
        captureChromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
      );
      List<DivineVideoClip>? rendered;
      VideoEditorRenderService.renderVideoToClipOverride =
          ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            rendered = clips;
            return (_clip(), null);
          };

      await DraftRenderParametersService(
        rasterizer: rasterizer,
        bakeCapturedChromaKey: (clip) async => clip.copyWith(
          video: EditorVideo.file('/tmp/keyed.mp4'),
          chromaKey: clip.captureChromaKey,
        ),
      ).renderDraft(_draft().copyWith(clips: [pending]));

      expect(rendered?.single.video?.file?.path, '/tmp/keyed.mp4');
      expect(rendered?.single.hasPendingCaptureChromaKey, isFalse);
    });

    test('does not render a take whose recorded key failed to bake', () async {
      final pending = _clip().copyWith(
        captureChromaKey: const ClipChromaKey(key: ChromaKey.greenScreen()),
      );
      var rendered = false;
      VideoEditorRenderService.renderVideoToClipOverride =
          ({
            required clips,
            required editorStateHistory,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            rendered = true;
            return (_clip(), null);
          };

      await expectLater(
        DraftRenderParametersService(
          rasterizer: rasterizer,
          bakeCapturedChromaKey: (_) async => throw StateError('bake failed'),
        ).renderDraft(_draft().copyWith(clips: [pending])),
        throwsStateError,
      );
      expect(rendered, isFalse);
    });

    test('returns null when the draft carries no editor state', () async {
      expect(await service.buildForDraft(_draft()), isNull);
    });

    group('a dual-camera take', () {
      final dualClip = _clip().copyWith(
        secondaryCamera: SecondaryCameraTake(
          clip: DivineVideoClip(
            id: 'clip_1_second',
            video: EditorVideo.file('/tmp/test_second.mp4'),
            duration: const Duration(seconds: 6),
            recordedAt: DateTime(2025),
            originalAspectRatio: 9 / 16,
            targetAspectRatio: .vertical,
            volume: 0,
          ),
        ),
      );

      bool isTakeLayer(Layer layer) =>
          DetachedClipLayerData.isDetachedClipLayer(layer) &&
          (layer as WidgetLayer).widget is DetachedClipPoster;

      test('gets its window when the editor never opened', () async {
        final stub = _StubLayerRasterizer();
        addTearDown(stub.dispose);

        final parameters = await DraftRenderParametersService(
          rasterizer: stub,
        ).buildForDraft(_draft(clip: dualClip));

        expect(
          stub.capturedLayers,
          [isA<WidgetLayer>().having(isTakeLayer, 'take layer', isTrue)],
          reason:
              'the editor places the window when a session opens, so a '
              'draft posted straight from the library had none',
        );
        final layout = VideoEditorCanvasGeometry.renderSizeFor(
          VideoEditorConstants.quality.resolutionForAspectRatio(
            AspectRatio.vertical,
          ),
          9 / 16,
        );
        expect(stub.editorBodySize, equals(layout));
        expect(parameters!.bodySize, equals(layout));
        expect(parameters.capturedLayers, hasLength(1));
      });

      test(
        'gets its window beside the layers of an unplaced session',
        () async {
          final stub = _StubLayerRasterizer();
          addTearDown(stub.dispose);

          await DraftRenderParametersService(rasterizer: stub).buildForDraft(
            _draft(
              clip: dualClip,
              editorEditingParameters: _persistedParameters(
                bodySize: const Size(300, 500),
              ),
              editorStateHistory: _historyWithTextLayer(),
            ),
          );

          expect(stub.capturedLayers, hasLength(2));
          expect(isTakeLayer(stub.capturedLayers!.first), isFalse);
          expect(isTakeLayer(stub.capturedLayers!.last), isTrue);
          expect(
            (stub.capturedLayers!.last as WidgetLayer).width,
            // The 9:16 part of the 300x500 surface the text was laid out on.
            equals(500 * 9 / 16 * SecondaryCameraTake.pipWidthFraction),
            reason: 'the window is sized against the surface the text was',
          );
        },
      );

      test('keeps a window the creator deleted deleted', () async {
        final stub = _StubLayerRasterizer();
        addTearDown(stub.dispose);

        final parameters = await DraftRenderParametersService(rasterizer: stub)
            .buildForDraft(
              _draft(
                clip: dualClip,
                editorStateHistory: {
                  'position': 0,
                  'references': const <String, dynamic>{},
                  'history': [
                    {
                      'layers': const <Object>[],
                      'meta': {
                        VideoEditorConstants
                            .placedSecondaryCameraTakesStateHistoryKey: [
                          'clip_1_second',
                        ],
                      },
                    },
                  ],
                },
              ),
            );

        expect(stub.capturedLayers, isNull, reason: 'nothing to rasterize');
        expect(parameters!.capturedLayers, isEmpty);
      });
    });

    group('a take recorded with a look', () {
      final lookClip = _clip().copyWith(
        captureLook: const CaptureLook(contrast: 0.1, sharpness: 0.3),
      );

      test('gets its Adjust set when the editor never opened', () async {
        final parameters = await service.buildForDraft(
          _draft(clip: lookClip),
        );

        expect(
          {
            for (final tune in parameters!.tuneAdjustments)
              tune.tuneKind: tune.value,
          },
          {CaptureLook.contrastKind: 0.1, CaptureLook.sharpnessKind: 0.3},
          reason:
              'the editor places the set when a session opens, so a draft '
              'posted straight from the library had none',
        );
        for (final tune in parameters.tuneAdjustments) {
          expect(tune.startTime, Duration.zero);
          expect(tune.endTime, const Duration(seconds: 6));
        }
      });

      test('gets its filter when the editor never opened', () async {
        final parameters = await service.buildForDraft(
          _draft(
            clip: _clip().copyWith(
              captureLook: const CaptureLook(filter: 'Clarendon'),
            ),
          ),
        );

        final filter = parameters!.filterStates.single;
        expect(filter.name, 'Clarendon');
        expect(filter.startTime, Duration.zero);
        expect(filter.endTime, const Duration(seconds: 6));
        expect(parameters.tuneAdjustments, isEmpty);
      });

      test('keeps a set the creator removed removed', () async {
        final parameters = await service.buildForDraft(
          _draft(
            clip: lookClip,
            editorStateHistory: {
              'position': 0,
              'references': const <String, dynamic>{},
              'history': [
                {
                  'layers': const <Object>[],
                  'meta': {
                    VideoEditorConstants.placedCaptureLooksStateHistoryKey: [
                      'clip_1',
                    ],
                  },
                },
              ],
            },
          ),
        );

        expect(parameters!.tuneAdjustments, isEmpty);
      });
    });

    test(
      'restores timed filters and tune the persisted parameters drop',
      () async {
        final draft = _draft(
          editorEditingParameters: _persistedParameters(),
          editorStateHistory: {
            'position': 0,
            'history': [
              {
                'filters': [
                  {
                    'matrices': [
                      List<double>.filled(20, 0.5),
                    ],
                    'startTime': 1000,
                    'endTime': 3000,
                  },
                ],
                'tune': [
                  {'id': 'brightness', 'value': 0.4, 'matrix': <double>[]},
                ],
              },
            ],
          },
        );

        final parameters = await service.buildForDraft(draft);

        expect(parameters, isNotNull);
        expect(parameters!.filterStates, hasLength(1));
        expect(
          parameters.filterStates.single.startTime,
          equals(const Duration(milliseconds: 1000)),
          reason: 'the timeline window is what the raw matrix list loses',
        );
        expect(parameters.tuneAdjustments, hasLength(1));
      },
    );

    test(
      'restores the recorder-picked sound the timeline never carries',
      () async {
        // `selectSound` writes no timeline track, so without the fallback the
        // same draft publishes with music from the editor and silent from the
        // library.
        final draft = _draft(
          editorEditingParameters: _persistedParameters(),
          selectedSound: AudioEvent(
            id: 'sound-1',
            pubkey: 'pubkey-1',
            createdAt: 1735689600,
            url: 'https://example.com/track.mp3',
            duration: 6,
          ),
        );

        final parameters = await service.buildForDraft(draft);

        expect(parameters!.audioTracks, hasLength(1));
        expect(parameters.audioTracks.single.id, equals('sound-1'));
        expect(parameters.audioTracks.single.startTime, Duration.zero);
        expect(
          parameters.audioTracks.single.endTime,
          const Duration(seconds: 6),
        );
        expect(
          parameters.audioTracks.single.audioStartTime,
          Duration.zero,
        );
      },
    );

    group('a camera song deleted in the timeline', () {
      final song = AudioEvent(
        id: 'song-1',
        pubkey: 'pubkey-1',
        createdAt: 1735689600,
        url: 'https://example.com/song.mp3',
        duration: 6,
      );
      const noTracks = {
        VideoEditorConstants.audioStateHistoryKey: <Object>[],
      };

      test('stays out of the render', () async {
        final parameters = await service.buildForDraft(
          _draft(
            selectedSound: song,
            editorStateHistory: _historyWithMeta(noTracks),
          ),
        );

        expect(parameters!.audioTracks, isEmpty);
      });

      test('plays again once the deletion is undone', () async {
        // Undone after a Next: the history is back at its start, but the
        // parameters still hold the edit of that Next.
        final parameters = await service.buildForDraft(
          _draft(
            selectedSound: song,
            editorStateHistory: const {'position': -1},
            editorEditingParameters: const {'meta': noTracks},
          ),
        );

        expect(parameters!.audioTracks.single.id, 'song-1');
      });
    });

    group('the edit metadata', () {
      const effectsKey = VideoEditorConstants.effectsStateHistoryKey;
      const strobe = EditorVideoEffect(
        id: 'strobe',
        effect: VideoEffect.strobe(),
      );
      const vhs = EditorVideoEffect(id: 'vhs', effect: VideoEffect.vhs());
      final music = AudioEvent(
        id: 'music-1',
        pubkey: 'pubkey-1',
        createdAt: 1735689600,
        url: 'https://example.com/track.mp3',
        duration: 6,
      );

      test(
        'restores the effects and sounds of a draft saved by backing out',
        () async {
          final parameters = await service.buildForDraft(
            _draft(
              editorStateHistory: _historyWithMeta({
                effectsKey: [strobe.toMap()],
                VideoEditorConstants.audioStateHistoryKey: [music.toJson()],
              }),
            ),
          );

          expect(parameters!.videoEffectEntriesFromCompleteMeta, [strobe]);
          expect(
            parameters.audioTracksFromMeta.map((track) => track.id),
            ['music-1'],
            reason: 'the render reads fades and ducking from these',
          );
          expect(parameters.audioTracks.map((track) => track.id), [
            'music-1',
          ]);
        },
      );

      test('renders an effect changed after the last Next', () async {
        final parameters = await service.buildForDraft(
          _draft(
            editorEditingParameters: {
              'meta': {
                effectsKey: [strobe.toMap()],
              },
            },
            editorStateHistory: _historyWithMeta({
              effectsKey: [vhs.toMap()],
            }),
          ),
        );

        expect(parameters!.videoEffectEntriesFromCompleteMeta, [vhs]);
      });
    });

    test('falls back to the image size even when the editor body grew', () async {
      // `bodySize` only reaches storage through the editor's Done callback, so
      // a draft saved by backing out has layers and no parameters at all.
      // Blocking those would hide Post behind an error for the most ordinary
      // way to end up with overlays.
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);

      final draft = _draft(
        editorStateHistory: {
          ..._historyWithTextLayer(),
          'lastRenderedImgSize': {'width': 390.0, 'height': 694.0},
          'editorBodySize': {'width': 694.0, 'height': 694.0},
        },
      );

      final parameters = await DraftRenderParametersService(
        rasterizer: stub,
      ).buildForDraft(draft);

      expect(stub.editorBodySize, equals(const Size(390, 694)));
      expect(
        parameters!.bodySize,
        equals(const Size(390, 694)),
        reason:
            'the render scales the captured layers against this, so it has '
            'to match the size they were captured at',
      );
    });

    test('sizes the layers by the canvas they were saved on, not the one at '
        'Done', () async {
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);

      // Captions confirmed above their panel, on a smaller canvas than Done.
      final parameters = await DraftRenderParametersService(rasterizer: stub)
          .buildForDraft(
            _draft(
              editorEditingParameters: _persistedParameters(
                bodySize: const Size(390, 694),
              ),
              editorStateHistory: {
                ..._historyWithTextLayer(),
                'lastRenderedImgSize': {'width': 195.0, 'height': 347.0},
              },
            ),
          );

      expect(stub.editorBodySize, equals(const Size(195, 347)));
      expect(parameters!.bodySize, equals(const Size(195, 347)));
    });

    // The four cases below all mean "this draft has overlays we cannot
    // reproduce". Returning parameters without them would publish a video
    // silently missing text/stickers the user still sees on the draft — the
    // #5203 failure — so the publish is blocked instead.
    test('refuses to build when no body size can be resolved', () async {
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);

      // No `lastRenderedImgSize` either — `safeParseSize` yields `Size.zero`.
      final draft = _draft(
        editorEditingParameters: _persistedParameters(),
        editorStateHistory: _historyWithTextLayer(),
      );

      await expectLater(
        DraftRenderParametersService(rasterizer: stub).buildForDraft(draft),
        throwsA(
          isA<DraftOverlayRestoreException>().having(
            (e) => e.message,
            'message',
            contains('no editor body size'),
          ),
        ),
      );
    });

    test('refuses to build when only some layers rasterize', () async {
      // `captureAllLayers` drops a layer that produced no image instead of
      // reporting it, so a short result is a silent partial bake.
      final stub = _StubLayerRasterizer(dropLayers: true);
      addTearDown(stub.dispose);

      final draft = _draft(
        editorEditingParameters: _persistedParameters(
          bodySize: const Size(300, 500),
        ),
        editorStateHistory: _historyWithTextLayer(),
      );

      await expectLater(
        DraftRenderParametersService(rasterizer: stub).buildForDraft(draft),
        throwsA(
          isA<DraftOverlayRestoreException>().having(
            (e) => e.message,
            'message',
            contains('Only 0 of 1 layer(s)'),
          ),
        ),
      );
    });

    test('refuses to build when the state history is malformed', () async {
      // A history that will not parse may well describe layers, and there is
      // no way to tell from the outside.
      final draft = _draft(
        editorEditingParameters: _persistedParameters(
          bodySize: const Size(300, 500),
        ),
        editorStateHistory: const {'position': 0, 'history': 'not-a-list'},
      );

      await expectLater(
        service.buildForDraft(draft),
        throwsA(isA<DraftOverlayRestoreException>()),
      );
    });

    test('refuses to build when rasterizing the layers fails', () async {
      final draft = _draft(
        editorEditingParameters: _persistedParameters(
          bodySize: const Size(300, 500),
        ),
        editorStateHistory: _historyWithTextLayer(),
      );

      // No host is mounted, so the real rasterizer throws a StateError.
      await expectLater(
        service.buildForDraft(draft),
        throwsA(isA<DraftOverlayRestoreException>()),
      );
    });

    test('rasterizes the restored layers into capturedLayers', () async {
      // The rasterizer is stubbed here: producing real bytes means PNG
      // encoding through the isolate-backed recorder, which a widget test
      // cannot drive. pro_image_editor's own LayerRasterizer tests cover that
      // mount-paint-capture mechanism end to end; what matters here is that
      // the service hands it the layers it recovered from storage and puts
      // the result where the render reads it.
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);

      final draft = _draft(
        editorEditingParameters: _persistedParameters(
          bodySize: const Size(300, 500),
        ),
        editorStateHistory: _historyWithTextLayer(),
      );

      final parameters = await DraftRenderParametersService(
        rasterizer: stub,
      ).buildForDraft(draft);

      expect(
        stub.capturedLayerCount,
        equals(1),
        reason:
            'a layer restored from storage has never been rasterized, so '
            'without this the render would drop it entirely',
      );
      expect(
        stub.editorBodySize,
        equals(const Size(300, 500)),
        reason: 'layer offsets are relative to the editor body size',
      );
      expect(
        stub.basePixelRatio,
        equals(
          VideoEditorConstants.quality
                  .resolutionForAspectRatio(AspectRatio.vertical)
                  .width /
              300,
        ),
        reason:
            'capturing at the render scale gives one raster pixel per '
            'output pixel',
      );
      expect(parameters!.capturedLayers, hasLength(1));
    });

    test('rebuilds a combined sticker as its group', () async {
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);
      final sticker = StickerData(
        assetPath: 'assets/stickers/heart.svg',
        description: LocalizedText.single('heart'),
        tags: const [],
        packData: StickerPackData.fallback,
      );
      final meta = StickerGroupData(
        size: const Size(120, 60),
        children: [
          StickerGroupChild(
            sticker: sticker,
            center: const Offset(30, 30),
            size: const Size(60, 60),
          ),
          StickerGroupChild(
            sticker: sticker,
            center: const Offset(90, 30),
            size: const Size(60, 60),
          ),
        ],
      ).toMeta();
      final layer = WidgetLayer(
        id: 'group-1',
        width: 120,
        widget: const SizedBox(),
        meta: meta,
        exportConfigs: WidgetLayerExportConfigs(id: 'group-1', meta: meta),
      );

      await DraftRenderParametersService(rasterizer: stub).buildForDraft(
        _draft(
          editorEditingParameters: _persistedParameters(
            bodySize: const Size(300, 500),
          ),
          editorStateHistory: {
            'position': 0,
            'history': [
              {
                'layers': [layer.toMap()],
              },
            ],
          },
        ),
      );

      // Read as a single sticker, the group's meta does not parse and the
      // draft could not be published at all.
      final restored = stub.capturedLayers!.single as WidgetLayer;
      expect(restored.widget, isA<VideoEditorStickerGroup>());
    });

    test('decodes a bundled raster sticker before the capture', () async {
      const assetPath = 'assets/divine_stickers/heart.webp';
      final imageKey = await const AssetImage(
        assetPath,
      ).obtainKey(ImageConfiguration.empty);
      final imageCache = PaintingBinding.instance.imageCache;
      imageCache.evict(imageKey);
      addTearDown(() => imageCache.evict(imageKey));

      bool? decodedAtCapture;
      final stub = _StubLayerRasterizer(
        onContentReady: () =>
            decodedAtCapture = imageCache.statusForKey(imageKey).keepAlive,
      );
      addTearDown(stub.dispose);
      final meta = StickerData.asset(
        assetPath,
        description: LocalizedText.single('Heart'),
        tags: const [],
        packData: StickerPackData.fallback,
      ).toJson();
      final layer = WidgetLayer(
        id: 'sticker-1',
        width: 120,
        widget: const SizedBox(),
        meta: meta,
        exportConfigs: WidgetLayerExportConfigs(id: 'sticker-1', meta: meta),
      );

      await DraftRenderParametersService(rasterizer: stub).buildForDraft(
        _draft(
          editorEditingParameters: _persistedParameters(
            bodySize: const Size(300, 500),
          ),
          editorStateHistory: {
            'position': 0,
            'history': [
              {
                'layers': [layer.toMap()],
              },
            ],
          },
        ),
      );

      // An undecoded image paints nothing, so the capture would bake an
      // empty sticker into the video.
      expect(decodedAtCapture, isTrue);
    });

    test('rebuilds an info sticker as its view', () async {
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);
      const data = InfoStickerData(
        kind: InfoStickerKind.battery,
        localeName: 'en',
        batteryLevel: 3,
      );
      final layer = infoStickerWidgetLayer(data, width: 120);

      await DraftRenderParametersService(rasterizer: stub).buildForDraft(
        _draft(
          editorEditingParameters: _persistedParameters(
            bodySize: const Size(300, 500),
          ),
          editorStateHistory: {
            'position': 0,
            'history': [
              {
                'layers': [layer.toMap()],
              },
            ],
          },
        ),
      );

      // Read as an image sticker, its meta does not parse and the draft could
      // not be published at all.
      final restored = stub.capturedLayers!.single as WidgetLayer;
      expect(restored.widget, isA<InfoStickerView>());
      expect((restored.widget as InfoStickerView).data, equals(data));
    });

    test(
      'renders a replies sticker with no sample people who answered',
      () async {
        final stub = _StubLayerRasterizer();
        addTearDown(stub.dispose);
        final layer = socialStickerWidgetLayer(
          SocialStickerData.interactive(
            SocialStickerKind.replies,
            prompt: 'Reply with a video',
          ),
          width: 120,
        );

        await DraftRenderParametersService(rasterizer: stub).buildForDraft(
          _draft(
            editorEditingParameters: _persistedParameters(
              bodySize: const Size(300, 500),
            ),
            editorStateHistory: {
              'position': 0,
              'history': [
                {
                  'layers': [layer.toMap()],
                },
              ],
            },
          ),
        );

        // The frames freeze whatever is drawn here; the player draws the real
        // people over it once they are in.
        final restored = stub.capturedLayers!.single as WidgetLayer;
        expect((restored.widget as SocialStickerView).responses, isNull);
      },
    );

    test('wraps text layers inside the bounds the editor canvas used', () async {
      // A landscape clip cropped to vertical: its body is wider than the video
      // the viewer sees, so a text layer has to wrap at the visible width, as
      // it did on the canvas, not at the body's.
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);

      const bodySize = Size(640, 360);
      final draft = _draft(
        clip: _clip(originalAspectRatio: 16 / 9),
        editorEditingParameters: _persistedParameters(bodySize: bodySize),
        editorStateHistory: _historyWithTextLayer(),
      );

      await DraftRenderParametersService(rasterizer: stub).buildForDraft(draft);

      final layerBounds = stub.configs?.textEditor.layerBounds;
      expect(layerBounds, isNotNull);
      expect(
        layerBounds!(bodySize),
        equals(
          Rect.fromCenter(
            center: const Offset(320, 180),
            width: 360 * 9 / 16,
            height: 360,
          ),
        ),
      );
    });

    test(
      'captures layers at a bounded resolution as the editor canvas does',
      () async {
        // A detached clip's image is thrown away by the export, and only the
        // part of a layer scaled far past the frame is ever seen; at full
        // resolution three of either cost gigabytes (#10071, #10100).
        final stub = _StubLayerRasterizer();
        addTearDown(stub.dispose);

        await DraftRenderParametersService(rasterizer: stub).buildForDraft(
          _draft(
            clip: _clip(),
            editorEditingParameters: _persistedParameters(
              bodySize: const Size(360, 640),
            ),
            editorStateHistory: _historyWithTextLayer(),
          ),
        );

        expect(
          stub.configs?.imageGeneration.layerCapturePixelRatio,
          equals(capturePixelRatioForLayer),
        );
      },
    );

    test('keeps a hidden area in its place without mounting it', () async {
      // A censor area is a backdrop filter, which captures nothing behind
      // the app; its export is built from the layer alone.
      final stub = _StubLayerRasterizer();
      addTearDown(stub.dispose);
      final censor = PaintLayer(
        id: 'censor-1',
        rawSize: const Size(40, 20),
        opacity: 1,
        item: PaintedModel(
          mode: PaintMode.blur,
          offsets: const [Offset.zero, Offset(40, 20)],
          erasedOffsets: const [],
          color: const Color(0xFFFFFFFF),
          strokeWidth: 1,
          opacity: 1,
        ),
      );

      final draft = _draft(
        editorEditingParameters: _persistedParameters(
          bodySize: const Size(300, 500),
        ),
        editorStateHistory: {
          // The history format pro_image_editor 14 writes; the legacy
          // formats before it read layers without their references.
          'version': '6.5.0',
          'position': 0,
          'references': {
            'censor-1': censor.toMap(),
            'text-1': TextLayer(id: 'text-1', text: 'hello').toMap(),
          },
          'history': [
            {
              'layers': [
                {'id': 'censor-1'},
                {'id': 'text-1'},
              ],
            },
          ],
        },
      );

      final parameters = await DraftRenderParametersService(
        rasterizer: stub,
      ).buildForDraft(draft);

      expect(stub.capturedLayerCount, equals(1));
      expect(
        parameters!.capturedLayers.map((item) => item.layer.id),
        ['censor-1', 'text-1'],
      );
    });
  });
}

/// Stands in for the real rasterizer so the service can be exercised without
/// a widget tree, recording what it was asked to bake.
///
/// [dropLayers] reproduces `captureAllLayers` returning fewer layers than it
/// was given, which is how the package reports a layer that produced no image.
class _StubLayerRasterizer extends LayerRasterizer {
  _StubLayerRasterizer({this.dropLayers = false, this.onContentReady});

  final bool dropLayers;

  /// Called once the service reports the layers' content ready.
  final VoidCallback? onContentReady;

  int? capturedLayerCount;
  List<Layer>? capturedLayers;
  Size? editorBodySize;
  double? basePixelRatio;
  ProImageEditorConfigs? configs;

  @override
  Future<List<ExportedLayer>> capture({
    required List<Layer> layers,
    required Size editorBodySize,
    ProImageEditorConfigs configs = const ProImageEditorConfigs(),
    double? pixelRatio,
    double? basePixelRatio,
    bool applyTransforms = true,
    ImageByteFormat format = ImageByteFormat.png,
    Future<void> Function()? awaitContentReady,
  }) async {
    capturedLayerCount = layers.length;
    capturedLayers = layers;
    this.editorBodySize = editorBodySize;
    this.basePixelRatio = basePixelRatio;
    this.configs = configs;
    await awaitContentReady?.call();
    onContentReady?.call();
    if (dropLayers) return const [];
    return [
      for (final layer in layers)
        ExportedLayer(
          layer: layer,
          bytes: Uint8List.fromList(const [1, 2, 3]),
          logicalSize: const Size(10, 10),
        ),
    ];
  }
}
