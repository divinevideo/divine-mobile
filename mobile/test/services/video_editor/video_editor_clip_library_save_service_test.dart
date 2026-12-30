// ABOUTME: Tests for VideoEditorClipLibrarySaveService - flattening one clip
// ABOUTME: into a standalone library clip via the render pipeline.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio, ClipSourceCredit;
import 'package:models/models.dart'
    show AudioEvent, EqualizerSettings, NativeProofData;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/animated_stickers_missing_choice.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_overlay_snapshot.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/looks_missing_choice.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart';
import 'package:openvine/services/video_editor/sticker_frames.dart';
import 'package:openvine/services/video_editor/video_editor_clip_library_save_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_publish/flash_check_service.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CompleteParameters,
        ExportedLayer,
        FilterState,
        Layer,
        LayerRasterizer,
        WidgetLayer,
        WidgetLayerExportConfigs;
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/animated_sticker_fixture.dart';

DivineVideoClip _createClip({
  String id = 'a',
  Duration duration = const Duration(seconds: 3),
  Duration trimStart = Duration.zero,
  Duration trimEnd = Duration.zero,
  double? playbackSpeed,
  bool reversed = false,
  double volume = 1,
  String? thumbnailPath,
}) {
  return DivineVideoClip(
    id: id,
    video: EditorVideo.file('/path/$id.mp4'),
    duration: duration,
    recordedAt: DateTime(2025),
    targetAspectRatio: model.AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
    trimStart: trimStart,
    trimEnd: trimEnd,
    playbackSpeed: playbackSpeed,
    reversed: reversed,
    volume: volume,
    thumbnailPath: thumbnailPath,
  );
}

ExportedLayer _detachedLayer({required bool marked}) {
  final meta = DetachedClipLayerData(
    clip: _createClip(id: 'layer').copyWith(hasBakedFlashingEffects: marked),
    layerId: 'layer-1',
  ).toMeta();
  return ExportedLayer(
    layer: WidgetLayer(
      widget: const SizedBox.shrink(),
      meta: meta,
      exportConfigs: WidgetLayerExportConfigs(id: 'layer-1', meta: meta),
    ),
    bytes: Uint8List(0),
    logicalSize: const Size(10, 10),
  );
}

class _FixedDraftRenderParametersService extends DraftRenderParametersService {
  _FixedDraftRenderParametersService({
    required super.rasterizer,
    required this.parameters,
  });
  final CompleteParameters parameters;

  @override
  Future<CompleteParameters?> buildForDraft(DivineVideoDraft draft) async =>
      parameters;
}

void main() {
  group(VideoEditorClipLibrarySaveService, () {
    tearDown(() {
      VideoEditorRenderService.renderVideoOverride = null;
    });

    test('signs the library clip as an edit of its source', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/flattened.mp4';
      List<C2paEditSource>? signedFrom;
      NativeProofModeService.proofFileOverride =
          (
            videoFile, {
            required enableAdvancedCawgEmbedding,
            creatorBindingAssertion,
            cawgIdentityAssertion,
            verifiedIdentityBundle,
            clips,
            editorStateHistory,
            derivedFrom,
          }) async {
            signedFrom = derivedFrom;
            return const NativeProofData(
              videoHash: 'flattened',
              c2paManifestId: 'urn:c2pa:flattened',
            );
          };
      addTearDown(() => NativeProofModeService.proofFileOverride = null);

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(),
            renderId: 'save-1',
          );

      expect(signedFrom, const [C2paEditSource(path: '/path/a.mp4')]);
      expect(result?.proofManifestJson, contains('urn:c2pa:flattened'));
      expect(result?.derivedFrom, isNull);
    });

    test("keeps the clip's sources when it could not be signed", () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/flattened.mp4';
      NativeProofModeService.proofFileOverride = (
        videoFile, {
        required enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => const NativeProofData(videoHash: 'flattened');
      addTearDown(() => NativeProofModeService.proofFileOverride = null);

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(),
            renderId: 'save-1',
          );

      // Saved offline, a later edit is still signed against the original.
      expect(result?.derivedFrom, const [C2paEditSource(path: '/path/a.mp4')]);
    });

    test('names the unsigned file itself when its media has no name', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/flattened.mp4';
      NativeProofModeService.proofFileOverride = (
        videoFile, {
        required enableAdvancedCawgEmbedding,
        creatorBindingAssertion,
        cawgIdentityAssertion,
        verifiedIdentityBundle,
        clips,
        editorStateHistory,
        derivedFrom,
      }) async => const NativeProofData(videoHash: 'flattened');
      addTearDown(() => NativeProofModeService.proofFileOverride = null);
      final streamed = _createClip().copyWith(
        video: EditorVideo.network('https://example.com/a.mp4'),
      );
      expect(streamed.signingSources, isNull);

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: streamed,
            renderId: 'save-1',
          );

      // An empty list would read as "made from nothing" and be dropped from a
      // later edit; the unsigned file has no manifest, so it blocks signing.
      expect(result?.derivedFrom, isNull);
      expect(result?.signingSources, const [
        C2paEditSource(path: '/documents/flattened.mp4'),
      ]);
    });

    test(
      'keeps the sources of video layers baked over an unsigned clip',
      () async {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/flattened.mp4';
        List<C2paEditSource>? signedFrom;
        NativeProofModeService.proofFileOverride =
            (
              videoFile, {
              required enableAdvancedCawgEmbedding,
              creatorBindingAssertion,
              cawgIdentityAssertion,
              verifiedIdentityBundle,
              clips,
              editorStateHistory,
              derivedFrom,
            }) async {
              signedFrom = derivedFrom;
              return const NativeProofData(videoHash: 'flattened');
            };
        addTearDown(() => NativeProofModeService.proofFileOverride = null);
        final layerMeta = DetachedClipLayerData(
          clip: _createClip(id: 'layer'),
          layerId: 'layer-1',
        ).toMeta();

        final result =
            await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
              clip: _createClip(),
              renderId: 'save-1',
              overlays: EditorOverlaySnapshot(
                bodySize: const Size(100, 200),
                capturedLayers: [
                  ExportedLayer(
                    layer: WidgetLayer(
                      widget: const SizedBox.shrink(),
                      meta: layerMeta,
                      exportConfigs: WidgetLayerExportConfigs(
                        id: 'l-layer',
                        meta: layerMeta,
                      ),
                    ),
                    bytes: Uint8List(0),
                    logicalSize: const Size(10, 10),
                  ),
                ],
              ),
            );

        // A later edit of the saved clip must still name the layer's footage,
        // or it would be signed as an edit of the base clip alone.
        final layerPath = p.join(await getDocumentsPath(), 'layer.mp4');
        final expected = [
          const C2paEditSource(path: '/path/a.mp4'),
          C2paEditSource(path: layerPath),
        ];
        expect(signedFrom, expected);
        expect(result?.derivedFrom, expected);
      },
    );

    test(
      'renders the source clip and returns it as a fresh library clip',
      () async {
        List<DivineVideoClip>? forwardedClips;
        String? forwardedTaskId;
        bool? forwardedPersistent;
        VideoEditorRenderService.renderVideoOverride =
            ({
              required clips,
              required usePersistentStorage,
              aspectRatio,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              forwardedClips = clips;
              forwardedTaskId = taskId;
              forwardedPersistent = usePersistentStorage;
              return '/documents/divine_1.mp4';
            };

        final clip = _createClip(trimStart: const Duration(seconds: 2));
        final savedFrom = DateTime.now();
        final result =
            await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
              clip: clip,
              renderId: 'save-1',
            );

        expect(forwardedClips?.single.id, equals(clip.id));
        expect(
          forwardedClips?.single.trimStart,
          equals(const Duration(seconds: 2)),
          reason: 'the render must still see the trim window to bake it in',
        );
        expect(forwardedTaskId, equals('save-1'));
        expect(result, isNotNull);
        expect(result!.video?.file?.path, equals('/documents/divine_1.mp4'));
        expect(result.id, isNot(equals(clip.id)));
        expect(result.targetAspectRatio, equals(model.AspectRatio.vertical));
        expect(
          result.recordedAt.isBefore(savedFrom),
          isFalse,
          reason:
              'the library sorts newest first, so a clip saved now must not '
              'keep the source clip date (${clip.recordedAt})',
        );
        expect(
          forwardedPersistent,
          isTrue,
          reason:
              'the library resolves clips against the documents dir, so a '
              'temp-dir render would save and then dangle',
        );
      },
    );

    test('bakes the edits in rather than carrying them on the clip', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(
              duration: const Duration(seconds: 10),
              trimStart: const Duration(seconds: 2),
              trimEnd: const Duration(seconds: 3),
              playbackSpeed: 2,
              reversed: true,
              volume: 0.5,
            ),
            renderId: 'save-1',
          );

      // The render pipeline applies trim/speed/volume, and a reversed clip's
      // file is already reversed — re-flagging any of these would double-apply
      // them the next time the library clip is rendered.
      expect(result!.trimStart, equals(Duration.zero));
      expect(result.trimEnd, equals(Duration.zero));
      expect(result.playbackSpeed, isNull);
      expect(result.reversed, isFalse);
      expect(result.volume, equals(1.0));
      expect(result.minTrimStart, equals(Duration.zero));
    });

    test(
      'sizes the library clip to the trimmed section, not the source',
      () async {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/divine_1.mp4';

        // A 10s source trimmed to its middle 5s.
        final result =
            await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
              clip: _createClip(
                duration: const Duration(seconds: 10),
                trimStart: const Duration(seconds: 2),
                trimEnd: const Duration(seconds: 3),
              ),
              renderId: 'save-1',
            );

        expect(result!.duration, equals(const Duration(seconds: 5)));
      },
    );

    test('accounts for playback speed in the saved duration', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      // 8s of source at 2x plays back in 4s, which is what lands on disk.
      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(
              duration: const Duration(seconds: 8),
              playbackSpeed: 2,
            ),
            renderId: 'save-1',
          );

      expect(result!.duration, equals(const Duration(seconds: 4)));
    });

    test('renders uncapped so a long section is not truncated', () async {
      var capWasSet = true;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            capWasSet = maxOutputDuration != null;
            return '/documents/divine_1.mp4';
          };

      await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
        clip: _createClip(duration: const Duration(seconds: 10)),
        renderId: 'save-1',
      );

      // The whole point of #5322 is reusing e.g. a 10s section of a long
      // video; the ~6.3s cap belongs to the final export, not to a clip the
      // user can still trim.
      expect(
        capWasSet,
        isFalse,
        reason: 'a capped render silently truncates the saved section',
      );
    });

    test('keeps the source thumbnail when extraction yields nothing', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      // The rendered file does not exist here, so extraction returns null —
      // the library card must still get a frame rather than none.
      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(thumbnailPath: '/documents/thumb_a.jpg'),
            renderId: 'save-1',
          );

      expect(result!.thumbnailPath, equals('/documents/thumb_a.jpg'));
    });

    test('bakes the overlays over the clip into the render', () async {
      CompleteParameters? forwardedParameters;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            forwardedParameters = parameters;
            return '/documents/divine_1.mp4';
          };

      await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
        clip: _createClip(),
        renderId: 'save-1',
        overlays: EditorOverlaySnapshot(
          bodySize: const Size(100, 200),
          blur: 4,
          capturedLayers: [
            ExportedLayer(
              layer: Layer(id: 'text'),
              bytes: Uint8List.fromList([1]),
              logicalSize: const Size(10, 10),
            ),
          ],
          filterStates: [
            FilterState(
              id: 'sepia',
              name: 'sepia',
              matrices: [
                [1.0],
              ],
            ),
          ],
        ),
      );

      // Without bodySize the render silently skips every layer, so it has to
      // travel with them.
      expect(forwardedParameters, isNotNull);
      expect(forwardedParameters!.bodySize, equals(const Size(100, 200)));
      expect(forwardedParameters!.capturedLayers, hasLength(1));
      expect(forwardedParameters!.filterStates, hasLength(1));
      expect(forwardedParameters!.blur, equals(4));
    });

    test('bakes flashing effects over the clip and marks it', () async {
      CompleteParameters? forwardedParameters;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            forwardedParameters = parameters;
            return '/documents/divine_1.mp4';
          };

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(),
            renderId: 'save-1',
            overlays: const EditorOverlaySnapshot(
              effects: [
                VideoEffect.vhs(intensity: 0.5),
                VideoEffect.strobe(),
                VideoEffect.negativeFlash(),
              ],
            ),
          );

      expect(forwardedParameters, isNotNull);
      expect(forwardedParameters!.videoEffectsFromCompleteMeta, const [
        VideoEffect.vhs(intensity: 0.5),
        VideoEffect.strobe(),
        VideoEffect.negativeFlash(),
      ]);
      // The mark keeps the Flashing Lights warning on a video reusing the
      // clip when its flash check fails.
      expect(result?.hasBakedFlashingEffects, isTrue);
    });

    test('marks a clip saved under a blast such as plasma', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(),
            renderId: 'save-1',
            overlays: const EditorOverlaySnapshot(
              customEffects: [CustomVideoEffect(id: plasmaVideoEffectId)],
            ),
          );

      expect(result?.hasBakedFlashingEffects, isTrue);
    });

    test('keeps the mark of a clip that already had them baked in', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip().copyWith(hasBakedFlashingEffects: true),
            renderId: 'save-1',
          );

      expect(result?.hasBakedFlashingEffects, isTrue);
    });

    test('leaves a clip unmarked when no effect over it flashes', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(),
            renderId: 'save-1',
            overlays: const EditorOverlaySnapshot(
              effects: [VideoEffect.vhs()],
              customEffects: [CustomVideoEffect(id: discoVideoEffectId)],
            ),
          );

      expect(result, isNotNull);
      expect(result!.hasBakedFlashingEffects, isFalse);
    });

    for (final (baseMarked, layerMarked, expected) in [
      (false, true, true),
      (true, false, true),
      (false, false, false),
    ]) {
      test('library save keeps baked marks from base $baseMarked and '
          'detached video $layerMarked', () async {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/flattened.mp4';
        final saved =
            await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
              clip: _createClip().copyWith(hasBakedFlashingEffects: baseMarked),
              renderId: 'save-detached',
              overlays: EditorOverlaySnapshot(
                bodySize: const Size(100, 200),
                capturedLayers: [_detachedLayer(marked: layerMarked)],
              ),
            );
        expect(saved!.hasBakedFlashingEffects, expected);
        final draft = DivineVideoDraft.create(
          clips: [saved],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          finalRenderedClip: saved,
        );
        final failedCheck = FlashCheckService(
          readFrames: (_) => Stream.error(PlatformException(code: 'DECODE')),
        );
        final unmeasured = await failedCheck.measureDraft(draft);
        expect(
          unmeasured.requiredContentWarnings,
          expected ? {ContentLabel.flashingLights} : isEmpty,
        );
      });
    }

    test('bakes the echo trail over the clip', () async {
      CompleteParameters? forwardedParameters;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            forwardedParameters = parameters;
            return '/documents/divine_1.mp4';
          };

      await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
        clip: _createClip(),
        renderId: 'save-1',
        overlays: const EditorOverlaySnapshot(
          customEffects: [
            CustomVideoEffect(
              id: echoVideoEffectId,
              params: {EditorVideoEffect.intensityParam: 0.5},
            ),
          ],
        ),
      );

      expect(forwardedParameters, isNotNull);
      expect(forwardedParameters!.customVideoEffectsFromCompleteMeta, const [
        CustomVideoEffect(
          id: echoVideoEffectId,
          params: {EditorVideoEffect.intensityParam: 0.5},
        ),
      ]);
    });

    test('sends no parameters when there are no overlays', () async {
      var parametersWereSent = true;
      VideoEditorRenderService.renderVideoOverride =
          ({
            required clips,
            required usePersistentStorage,
            aspectRatio,
            parameters,
            taskId,
            maxOutputDuration,
          }) async {
            parametersWereSent = parameters != null;
            return '/documents/divine_1.mp4';
          };

      await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
        clip: _createClip(),
        renderId: 'save-1',
        overlays: const EditorOverlaySnapshot(bodySize: Size(100, 200)),
      );

      expect(parametersWereSent, isFalse);
    });

    test(
      'drops the transition — it belongs to a boundary this clip lost',
      () async {
        List<DivineVideoClip>? forwardedClips;
        VideoEditorRenderService.renderVideoOverride =
            ({
              required clips,
              required usePersistentStorage,
              aspectRatio,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              forwardedClips = clips;
              return '/documents/divine_1.mp4';
            };

        final clip = _createClip().copyWith(
          transition: const ClipTransition(type: ClipTransitionType.dissolve),
        );

        await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
          clip: clip,
          renderId: 'save-1',
        );

        // Rendering alone, there is no next clip to blend into.
        expect(forwardedClips?.single.transition, isNull);
      },
    );

    test('returns null when the render fails or is cancelled', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => null;

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip(),
            renderId: 'save-1',
          );

      expect(result, isNull);
    });

    test(
      'carries the imported-source attribution onto the saved clip',
      () async {
        VideoEditorRenderService.renderVideoOverride = ({
          required clips,
          required usePersistentStorage,
          aspectRatio,
          parameters,
          taskId,
          maxOutputDuration,
        }) async => '/documents/divine_1.mp4';

        final result =
            await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
              clip: _createClip().copyWith(
                sourceCredits: const [
                  model.ClipSourceCredit(
                    authorPubkey: 'source-author-pubkey',
                    eventId: 'source-event-id',
                    addressableId: '34236:source-author-pubkey:source-d-tag',
                    relayUrl: 'wss://relay.divine.video',
                  ),
                ],
              ),
              renderId: 'save-1',
            );

        expect(result!.sourceAuthorPubkey, equals('source-author-pubkey'));
        expect(result.sourceEventId, equals('source-event-id'));
        expect(
          result.sourceAddressableId,
          equals('34236:source-author-pubkey:source-d-tag'),
        );
        expect(result.sourceRelayHint, equals('wss://relay.divine.video'));
      },
    );

    test('carries every credit of a merged clip onto the saved clip', () async {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/divine_1.mp4';

      final result =
          await VideoEditorClipLibrarySaveService.flattenClipForLibrary(
            clip: _createClip().copyWith(
              sourceCredits: const [
                model.ClipSourceCredit(
                  authorPubkey: 'source-author-a',
                  eventId: 'source-event-a',
                  addressableId: '34236:source-author-a:source-a',
                  relayUrl: 'wss://relay-a.divine.video',
                ),
                model.ClipSourceCredit(
                  authorPubkey: 'source-author-b',
                  eventId: 'source-event-b',
                  addressableId: '34236:source-author-b:source-b',
                  relayUrl: 'wss://relay-b.divine.video',
                ),
              ],
            ),
            renderId: 'save-1',
          );

      // A library clip is reusable in later videos, so a credit dropped here is
      // dropped from every future publish that reuses it.
      expect(result!.sourceCredits, hasLength(2));
      expect(result.sourceCredits[1].authorPubkey, equals('source-author-b'));
      expect(
        result.sourceCredits[1].addressableId,
        equals('34236:source-author-b:source-b'),
      );
      expect(
        result.sourceCredits[1].relayUrl,
        equals('wss://relay-b.divine.video'),
      );
    });

    group('renderDraftForLibrary', () {
      late LayerRasterizer rasterizer;
      late List<DivineVideoClip> renderedClips;
      late CompleteParameters? renderedParameters;
      late Duration? renderedLength;

      setUp(() {
        rasterizer = LayerRasterizer();
        renderedClips = [];
        renderedParameters = null;
        renderedLength = null;
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async {
              renderedClips = clips;
              renderedParameters = parameters;
              renderedLength = maxOutputDuration;
              return (
                _createClip(id: 'clip-rendered').copyWith(
                  video: EditorVideo.file('/documents/rendered.mp4'),
                ),
                null,
              );
            };
      });

      tearDown(() {
        rasterizer.dispose();
        VideoEditorRenderService.renderVideoToClipOverride = null;
      });

      DivineVideoDraft draft({
        required List<DivineVideoClip> clips,
        List<EditorVideoEffect> effects = const [],
      }) => DivineVideoDraft(
        id: 'draft-1',
        clips: clips,
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'default',
        createdAt: DateTime(2026),
        lastModified: DateTime(2026),
        publishStatus: PublishStatus.draft,
        publishAttempts: 0,
        editorEditingParameters: {
          'meta': {
            VideoEditorConstants.effectsStateHistoryKey: [
              for (final effect in effects) effect.toMap(),
            ],
          },
        },
      );

      test('renders the whole draft with its flashing effects and marks it, '
          'but dissolves its flash transitions', () async {
        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: draft(
                clips: [
                  _createClip().copyWith(
                    transition: const ClipTransition(
                      type: ClipTransitionType.flash,
                    ),
                  ),
                  _createClip(id: 'b'),
                ],
                effects: const [
                  EditorVideoEffect(id: 'vhs', effect: VideoEffect.vhs()),
                  EditorVideoEffect(id: 'strobe', effect: VideoEffect.strobe()),
                ],
              ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(renderedClips.map((c) => c.id), ['a', 'b']);
        expect(
          renderedClips.first.transition?.type,
          ClipTransitionType.dissolve,
        );
        expect(renderedParameters?.videoEffectsFromCompleteMeta, const [
          VideoEffect.vhs(),
          VideoEffect.strobe(),
        ]);
        expect(result.clip.hasBakedFlashingEffects, isTrue);
      });

      test('keeps the whole minute of a 60s draft', () async {
        await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
          draft: draft(
            clips: [_createClip()],
          ).copyWith(maxOutputDuration: VideoEditorConstants.seriesMaxDuration),
          renderParameters: DraftRenderParametersService(
            rasterizer: rasterizer,
          ),
          renderId: 'convert-60s',
        );

        expect(renderedLength, VideoEditorConstants.seriesMaxDuration);
      });

      test(
        'uses the still fallback only for the derived library clip',
        () async {
          final parameters = CompleteParameters.fromMap(const {}).copyWith(
            capturedLayers: [
              ExportedLayer(
                layer: WidgetLayer(
                  widget: const SizedBox(),
                  meta: animatedTestSticker.toJson(),
                ),
                bytes: stillTestStickerBytes,
                logicalSize: const Size(2, 1),
              ),
            ],
          );
          var renders = 0;
          VideoEditorRenderService.renderVideoToClipOverride =
              ({
                required clips,
                required editorStateHistory,
                maxOutputDuration,
                parameters,
                taskId,
              }) async {
                if (renders++ == 0) {
                  throw const StickersUnavailableException([
                    animatedTestSticker,
                  ]);
                }
                renderedParameters = parameters;
                return (_createClip(id: 'clip-rendered'), null);
              };

          await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
            draft: draft(clips: [_createClip()]),
            renderParameters: _FixedDraftRenderParametersService(
              rasterizer: rasterizer,
              parameters: parameters,
            ),
            renderId: 'convert-with-sticker',
            chooseMissingStickers: (missing) async {
              expect(missing, [animatedTestSticker]);
              return AnimatedStickersMissingChoice.useStill;
            },
          );

          expect(renders, 2);
          expect(
            renderedParameters!.capturedLayers.single,
            isA<StillStickerExportedLayer>(),
          );
          expect(
            parameters.capturedLayers.single,
            isNot(isA<StillStickerExportedLayer>()),
          );
        },
      );

      test('renders without a look that did not download when asked '
          'to', () async {
        final tableHash = 'a' * 64;
        final renders = <List<CustomVideoEffect>>[];
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              maxOutputDuration,
              parameters,
              taskId,
            }) async {
              final effects = parameters!.customVideoEffectsFromCompleteMeta;
              renders.add(effects);
              if (effects.length > 1) {
                throw LooksUnavailableException({tableHash});
              }
              return (_createClip(id: 'clip-rendered'), null);
            };
        const snow = CustomVideoEffect(id: snowVideoEffectId);

        await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
          draft: draft(
            clips: [_createClip()],
            effects: [
              EditorVideoEffect.of(
                id: 'sunset',
                type: const EditorEffectType.custom('divine.remoteLook.sunset'),
                intensity: 1,
                remoteLook: RemoteLook(version: 1, tableHash: tableHash),
              ),
              const EditorVideoEffect.custom(id: 'snow', custom: snow),
            ],
          ),
          renderParameters: DraftRenderParametersService(
            rasterizer: rasterizer,
          ),
          renderId: 'convert-without-look',
          chooseMissingLooks: () async => LooksMissingChoice.leaveOut,
        );

        expect(renders, [
          hasLength(2),
          [snow],
        ]);
      });

      for (final marked in [true, false]) {
        test('draft conversion retains detached video mark $marked', () async {
          final parameters = CompleteParameters.fromMap(const {}).copyWith(
            capturedLayers: [_detachedLayer(marked: marked)],
            bodySize: const Size(100, 200),
          );
          final result =
              await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
                draft: draft(clips: [_createClip()]),
                renderParameters: _FixedDraftRenderParametersService(
                  rasterizer: rasterizer,
                  parameters: parameters,
                ),
                renderId: 'convert-detached',
              );
          expect(result.clip.hasBakedFlashingEffects, marked);
        });
      }

      test('marks a draft under a blast such as plasma', () async {
        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: draft(
                clips: [_createClip()],
                effects: const [
                  EditorVideoEffect.custom(
                    id: 'plasma',
                    custom: CustomVideoEffect(id: plasmaVideoEffectId),
                  ),
                ],
              ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(result.clip.hasBakedFlashingEffects, isTrue);
      });

      test('marks a draft whose clip already had them baked in', () async {
        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: draft(
                clips: [_createClip().copyWith(hasBakedFlashingEffects: true)],
              ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(result.clip.hasBakedFlashingEffects, isTrue);
      });

      test('leaves a draft unmarked when no effect flashes', () async {
        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: draft(
                clips: [_createClip()],
                effects: const [
                  EditorVideoEffect(id: 'vhs', effect: VideoEffect.vhs()),
                ],
              ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(result.clip.hasBakedFlashingEffects, isFalse);
      });

      test('discarding a conversion keeps the baked take thumbnail', () async {
        final directory = await Directory.systemTemp.createTemp('draft_cover');
        addTearDown(() => directory.delete(recursive: true));
        final raw = await File(p.join(directory.path, 'raw.jpg')).create();
        final keyed = await File(p.join(directory.path, 'keyed.jpg')).create();
        final video = await File(p.join(directory.path, 'rendered.mp4'))
            .create();
        const recordedKey = ClipChromaKey(
          key: ChromaKey.greenScreen(backgroundColor: Color(0xFF203040)),
        );
        final source = draft(
          clips: [
            _createClip(thumbnailPath: raw.path).copyWith(
              captureChromaKey: recordedKey,
            ),
          ],
        );
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async => (
              _createClip(thumbnailPath: clips.first.thumbnailPath).copyWith(
                video: EditorVideo.file(video.path),
              ),
              null,
            );

        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: source,
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
              bakeCapturedChromaKey: (clip) async => clip.copyWith(
                thumbnailPath: keyed.path,
              ),
            );
        expect(result.clip.thumbnailPath, keyed.path);
        await VideoEditorClipLibrarySaveService.cleanupFlattenedClip(
          result.clip,
          keepThumbnailPath: result.sourceThumbnailPath,
        );

        expect(video.existsSync(), isFalse);
        expect(raw.existsSync(), isTrue);
        expect(keyed.existsSync(), isTrue);
      });

      test(
        "returns a new library clip that keeps the draft's sources",
        () async {
          final result =
              await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
                draft: draft(
                  clips: [
                    _createClip(),
                    _createClip(id: 'b'),
                  ],
                ),
                renderParameters: DraftRenderParametersService(
                  rasterizer: rasterizer,
                ),
                renderId: 'convert-1',
              );

          expect(result.clip.id, startsWith('clip_library_'));
          expect(result.clip.video?.file?.path, '/documents/rendered.mp4');
          // Rendered unsigned, a later edit is signed against the clips the
          // draft was made from.
          expect(result.clip.derivedFrom, const [
            C2paEditSource(path: '/path/a.mp4'),
            C2paEditSource(path: '/path/b.mp4'),
          ]);
        },
      );

      test('remembers only the clips the capped render shows', () async {
        const fourSeconds = Duration(seconds: 4);
        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              // c starts at 8 s, after the render stops at 6.3 s.
              draft: draft(
                clips: [
                  _createClip().copyWith(duration: fourSeconds),
                  _createClip(id: 'b').copyWith(duration: fourSeconds),
                  _createClip(id: 'c').copyWith(duration: fourSeconds),
                ],
              ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(result.clip.derivedFrom, const [
          C2paEditSource(path: '/path/a.mp4'),
          C2paEditSource(path: '/path/b.mp4'),
        ]);
      });

      test('remembers every clip of a 60s draft', () async {
        const fourSeconds = Duration(seconds: 4);
        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft:
                  draft(
                    clips: [
                      _createClip().copyWith(duration: fourSeconds),
                      _createClip(id: 'b').copyWith(duration: fourSeconds),
                      _createClip(id: 'c').copyWith(duration: fourSeconds),
                    ],
                  ).copyWith(
                    maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                  ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(result.clip.derivedFrom, const [
          C2paEditSource(path: '/path/a.mp4'),
          C2paEditSource(path: '/path/b.mp4'),
          C2paEditSource(path: '/path/c.mp4'),
        ]);
      });

      test("keeps the render's proof on the clip", () async {
        // Offline: proved but not signed. The proof's hash is what lets the
        // clip be signed later, as a flattened clip is.
        final proof = jsonEncode(
          const NativeProofData(videoHash: 'rendered').toJson(),
        );
        VideoEditorRenderService.renderVideoToClipOverride =
            ({
              required clips,
              required editorStateHistory,
              parameters,
              taskId,
              maxOutputDuration,
            }) async => (
              _createClip(id: 'clip-rendered').copyWith(
                video: EditorVideo.file('/documents/rendered.mp4'),
              ),
              proof,
            );

        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: draft(clips: [_createClip()]),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(result.clip.proofManifestJson, proof);
      });

      test('keeps the credits of every clip in the draft', () async {
        const sender = model.ClipSourceCredit(authorPubkey: 'sender-pubkey');
        const published = model.ClipSourceCredit(
          authorPubkey: 'source-author-pubkey',
          addressableId: '34236:source-author-pubkey:source-d-tag',
        );

        final result =
            await VideoEditorClipLibrarySaveService.renderDraftForLibrary(
              draft: draft(
                clips: [
                  _createClip().copyWith(sourceCredits: const [sender]),
                  _createClip(
                    id: 'b',
                  ).copyWith(sourceCredits: const [published]),
                ],
              ),
              renderParameters: DraftRenderParametersService(
                rasterizer: rasterizer,
              ),
              renderId: 'convert-1',
            );

        expect(
          result.clip.sourceCredits,
          unorderedEquals(const [sender, published]),
        );
      });
    });

    group('withExtractedSound', () {
      const boosted = EqualizerSettings([6, 0, 0, 0, 0, 0, 0, 0, 0, 0]);

      AudioEvent extractedTrack({String? anchorClipId = 'a', double? volume}) {
        return AudioEvent(
          id: '${AudioEvent.localExtractedMarker}_1',
          pubkey: '',
          createdAt: 0,
          volume: volume ?? 0.6,
          anchorClipId: anchorClipId,
          equalizer: boosted,
        );
      }

      test('plays a muted clip at its extracted track volume and EQ', () {
        final result = VideoEditorClipLibrarySaveService.withExtractedSound(
          _createClip(volume: 0),
          [extractedTrack()],
        );

        expect(result.volume, equals(0.6));
        expect(result.equalizer, equals(boosted));
      });

      test('keeps a muted clip silent with no extracted track on it', () {
        final result = VideoEditorClipLibrarySaveService.withExtractedSound(
          _createClip(volume: 0),
          [
            // Extracted from another clip.
            extractedTrack(anchorClipId: 'b'),
            // Moved off the picture, which releases the anchor.
            extractedTrack(anchorClipId: null),
            // A video's original sound, not this clip's.
            AudioEvent(
              id: 'video_1',
              pubkey: '',
              createdAt: 0,
              anchorClipId: 'a',
            ),
          ],
        );

        expect(result.volume, equals(0));
      });

      test('keeps the volume of a clip that is not muted', () {
        final result = VideoEditorClipLibrarySaveService.withExtractedSound(
          _createClip(volume: 0.8),
          [extractedTrack(volume: 0.3)],
        );

        expect(result.volume, equals(0.8));
        expect(result.equalizer, equals(EqualizerSettings.none));
      });
    });

    group('cleanupFlattenedClip', () {
      late Directory tempDir;

      setUp(
        () => tempDir = Directory.systemTemp.createTempSync('clip_lib_save'),
      );
      tearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      DivineVideoClip flattenedWith({
        required String videoPath,
        String? thumbnailPath,
      }) {
        return DivineVideoClip(
          id: 'clip_library_1',
          video: EditorVideo.file(videoPath),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2025),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: thumbnailPath,
        );
      }

      test(
        'deletes the rendered video and freshly extracted thumbnail',
        () async {
          final video = File('${tempDir.path}/out.mp4')..writeAsBytesSync([1]);
          final thumb = File('${tempDir.path}/thumb.jpg')
            ..writeAsBytesSync([1]);

          await VideoEditorClipLibrarySaveService.cleanupFlattenedClip(
            flattenedWith(videoPath: video.path, thumbnailPath: thumb.path),
          );

          expect(video.existsSync(), isFalse);
          expect(thumb.existsSync(), isFalse);
        },
      );

      test('keeps a thumbnail it fell back to rather than created', () async {
        final video = File('${tempDir.path}/out.mp4')..writeAsBytesSync([1]);
        // Extraction failed, so the flattened clip carries the source clip's
        // thumbnail — still referenced by the live source clip.
        final sourceThumb = File('${tempDir.path}/source.jpg')
          ..writeAsBytesSync([1]);

        await VideoEditorClipLibrarySaveService.cleanupFlattenedClip(
          flattenedWith(
            videoPath: video.path,
            thumbnailPath: sourceThumb.path,
          ),
          keepThumbnailPath: sourceThumb.path,
        );

        expect(video.existsSync(), isFalse);
        expect(sourceThumb.existsSync(), isTrue);
      });

      test('tolerates already-missing files', () async {
        await expectLater(
          VideoEditorClipLibrarySaveService.cleanupFlattenedClip(
            flattenedWith(videoPath: '${tempDir.path}/never_written.mp4'),
          ),
          completes,
        );
      });
    });
  });
}
