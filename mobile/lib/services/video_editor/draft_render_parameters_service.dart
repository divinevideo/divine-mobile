// ABOUTME: Rebuilds a draft's full render parameters outside the editor
// ABOUTME: Restores overlay layers, timed filters, tune and audio from storage

import 'dart:async';
import 'dart:math' as math;

// The models AspectRatio is the one this file means; the Flutter widget of the
// same name is unused here.
import 'package:flutter/widgets.dart' hide AspectRatio;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart' show AspectRatio, StickerData;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/aspect_ratio_extensions.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/draft_edit_meta_extensions.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/capture_look_filters.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/sticker_group.dart';
import 'package:openvine/models/video_editor/watermark_layer.dart';
import 'package:openvine/services/video_editor/captured_chroma_key_baker.dart';
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/services/video_editor/layer_capture_resolution.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/utils/editor_draw_brushes.dart';
import 'package:openvine/utils/editor_text_fonts.dart';
import 'package:openvine/utils/editor_text_layer_bounds.dart';
import 'package:openvine/utils/open_vine_image_cache.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_layer_view.dart';
import 'package:openvine/widgets/video_editor/detached_clip/detached_clip_layer_view.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_view.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_editor/secondary_camera_layers.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart'
    show maxStickerAvatars;
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:openvine/widgets/video_editor/watermark/watermark_layer_view.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:unified_logger/unified_logger.dart';

/// Thrown when a draft's authored overlays cannot be reproduced for a render.
///
/// Publishing is blocked rather than degraded. A video that silently lacks the
/// text, stickers or drawings the user placed is the exact failure #5203 was
/// filed for, and a published Nostr event cannot be quietly corrected —
/// so a failure the user can retry beats a wrong post they cannot take back.
class DraftOverlayRestoreException implements Exception {
  /// Creates an exception explaining which overlays could not be restored.
  const DraftOverlayRestoreException(this.message);

  /// Why the overlays could not be reproduced.
  final String message;

  @override
  String toString() => 'DraftOverlayRestoreException: $message';
}

/// Rebuilds the [CompleteParameters] needed to render a draft when no editor
/// session is open — posting straight from the library, most importantly.
///
/// A draft persists its editing parameters via `CompleteParameters.toMap`,
/// which drops `capturedLayers`, `filterStates`, `tuneAdjustments` and
/// `audioTracks`. Rendering from the restored map alone therefore produces a
/// video with none of the overlays the user authored: no text, stickers or
/// drawings, no timed filters or tune adjustments, and no added music.
///
/// Everything needed to rebuild them survives elsewhere in the draft —
/// `editorStateHistory` keeps the layers, filters and tune, its active entry's
/// metadata the effects, the audio timeline and the captions (see
/// [DraftEditMeta.editMeta]), and a recorder-picked sound sits on the draft
/// itself. Only the *rasterized* layer bytes are unrecoverable from
/// storage, which is what [LayerRasterizer] regenerates by briefly mounting the
/// layers offscreen.
class DraftRenderParametersService {
  /// Creates a service that rasterizes through [rasterizer].
  const DraftRenderParametersService({
    required LayerRasterizer rasterizer,
    Future<DivineVideoClip> Function(DivineVideoClip clip)?
    bakeCapturedChromaKey,
  }) : _rasterizer = rasterizer,
       _bakeCapturedChromaKey = bakeCapturedChromaKey;

  final LayerRasterizer _rasterizer;

  /// Bakes a take's recorded chroma key before a re-render, or `null` to
  /// render pending takes raw. See [bakePendingCapturedChromaKeys].
  final Future<DivineVideoClip> Function(DivineVideoClip clip)?
  _bakeCapturedChromaKey;

  static const _logName = 'DraftRenderParametersService';

  /// Re-renders a persisted draft for a background publish retry.
  ///
  /// Reconstruct the same overlays and audio as a library publish, and replace
  /// the proof together with the media it describes. Failure propagates so the
  /// caller cannot fall back to uploading the unedited source footage.
  Future<DivineVideoDraft> renderDraft(DivineVideoDraft draft) async {
    final parameters = await buildForDraft(draft);
    final bake = _bakeCapturedChromaKey;
    final (clip, proofJson) = await VideoEditorRenderService.renderVideoToClip(
      clips: bake == null
          ? draft.clips
          : await bakePendingCapturedChromaKeys(draft.clips, bake),
      parameters: parameters,
      editorStateHistory: draft.editorStateHistory,
      taskId: draft.id,
      maxOutputDuration:
          draft.maxOutputDuration ?? VideoEditorConstants.maxDuration,
    );
    return draft.copyWith(
      finalRenderedClip: clip,
      proofManifestJson: proofJson,
      clearProofManifestJson: proofJson == null,
      skipUpdateLastModified: true,
    );
  }

  /// Returns render parameters for [draft] with its overlays restored, or
  /// `null` when the draft carries nothing to restore (a plain recording with
  /// no edits and no sound, which renders fine without parameters).
  ///
  /// Rasterization needs a mounted `LayerRasterizerHost`, which
  /// `DivineMaterialApp` installs above every route.
  ///
  /// Throws [DraftOverlayRestoreException] when the draft has overlays that
  /// cannot be reproduced — an unreadable state history, layers with no body
  /// size to place them against, or a rasterization that failed or came back
  /// short. The caller must not publish in that case; the video would be
  /// missing them.
  ///
  /// A draft with no overlays to begin with is not an error, and neither is a
  /// single sticker image that fails to load — that one costs its own sticker
  /// and is logged.
  ///
  /// The second camera of a dual-camera take gets its picture-in-picture
  /// layer here when the editor never placed one: the editor places it when
  /// a session opens, and a draft posted without one, or after a session
  /// that saved no edit, would otherwise publish without it. The look a clip
  /// was recorded with gets its filter and Adjust set here for the same
  /// reason.
  Future<CompleteParameters?> buildForDraft(DivineVideoDraft draft) async {
    // `selectedSound` counts: a sound picked in the recorder is stored on the
    // draft alone, so a draft that never entered the editor still has audio to
    // carry into the render. So does a dual-camera take, whose window only
    // becomes a layer here, and a recorded look, which only becomes a filter
    // and an Adjust set here.
    if (draft.editorEditingParameters.isEmpty &&
        draft.editorStateHistory.isEmpty &&
        draft.selectedSound == null &&
        !draft.clips.any(
          (clip) => clip.secondaryCamera != null || clip.captureLook != null,
        )) {
      return null;
    }

    // The effects, timeline sounds and captions come from the history's
    // active entry, as layers and filters do below: the parameters are only
    // written on Next, so a draft saved by backing out of the editor has none
    // of them there, and one backed out of again keeps an earlier edit's.
    final base =
        (draft.editorEditingParameters.isNotEmpty
                ? completeParametersFromDraftMap(draft.editorEditingParameters)
                : CompleteParameters.fromMap(const {}))
            .copyWith(meta: draft.editMeta);

    final audioTracks = buildRenderAudioTracks(
      metaTracks: draft.timelineAudioTracks,
      // Mirrors the in-editor export: a recorder-picked sound only becomes a
      // timeline track in the editor, so without this a draft that never got
      // there publishes silent from the library.
      selectedSound: draft.selectedSound,
      logName: _logName,
    );

    final stickers = <StickerData>[];
    final history = _importHistory(draft.editorStateHistory, stickers);
    final entry = _activeEntry(history);

    // The size the saved layers were laid out against. The exported history
    // carries it, and only that one is sure to belong to these layers: the
    // parameters' `bodySize` is the canvas at Done, and layers last saved
    // while a panel made the canvas smaller are smaller than that.
    // `safeParseSize` yields `Size.zero` for a history that carries no size,
    // which is no more usable than none at all.
    final historySize = history?.lastRenderedImgSize;
    final editorLayers = entry?.layers ?? const <Layer>[];
    // A draft with no editor layers may never have had an editor surface; its
    // picture-in-picture layers then get the one the editor would lay out.
    final bodySize =
        (historySize != null && !historySize.isEmpty ? historySize : null) ??
        base.bodySize ??
        (editorLayers.isEmpty ? _unopenedEditorRenderSize(draft) : null);

    // The active entry is the one rendered, and later entries inherit its
    // record, so a window the creator deleted stays deleted.
    final takeLayers = bodySize == null
        ? const <({String takeId, WidgetLayer layer})>[]
        : secondaryCameraTakeLayers(
            clips: draft.clips,
            canvasRenderSize: bodySize,
            now: DateTime.now(),
            placedTakeIds: entry == null
                ? const {}
                : placedSecondaryCameraTakeIdsOf(entry.meta),
            poster: true,
          );

    // As for the windows above, the active entry's record decides.
    final placedLooks = entry == null
        ? const <String>{}
        : placedCaptureLookClipIdsOf(entry.meta);
    final lookFilters = [
      for (final run in captureLookFilters(
        clips: draft.clips,
        placedClipIds: placedLooks,
      ))
        run.filter,
    ];
    final filterStates = [...?entry?.filters, ...lookFilters];
    final lookTunes = [
      for (final set in captureLookTuneSets(
        clips: draft.clips,
        newSetId: TuneSet.newId,
        placedClipIds: placedLooks,
      ))
        ...set.members,
    ];
    final tuneAdjustments = [...?entry?.tuneAdjustments, ...lookTunes];

    final capturedLayers = await _rasterizeLayers(
      layers: [...editorLayers, for (final take in takeLayers) take.layer],
      stickers: stickers,
      bodySize: bodySize,
      aspectRatio: draft.clips.isNotEmpty
          ? draft.clips.first.targetAspectRatio
          : AspectRatio.square,
    );

    Log.info(
      'Restored draft render parameters: ${capturedLayers.length} layer(s) '
      '(${takeLayers.length} second-camera take(s) placed), '
      '${filterStates.length} filter(s) '
      '(${lookFilters.length} from recorded looks), '
      '${tuneAdjustments.length} tune adjustment(s) '
      '(${lookTunes.length} from recorded looks), '
      '${base.videoEffectEntriesFromCompleteMeta.length} effect(s), '
      '${audioTracks.length} audio track(s)',
      name: _logName,
      category: LogCategory.video,
    );

    return base.copyWith(
      capturedLayers: capturedLayers,
      filterStates: filterStates,
      tuneAdjustments: tuneAdjustments,
      audioTracks: audioTracks,
      blur: entry?.blur ?? base.blur,
      // The render scales and centres the captured layers against this, so it
      // has to be the size they were captured at — otherwise a fallback size
      // would place them correctly in the raster and wrongly in the video.
      bodySize: bodySize,
    );
  }

  /// The surface the editor would lay [draft] out at, for a draft that never
  /// opened it.
  ///
  /// Layers land on the video by where they sit on this surface, not by its
  /// size, so the frame stands in for the screen the editor would measure:
  /// the first clip's uncropped picture, laid out the way
  /// [VideoEditorCanvasGeometry.renderSizeFor] lays out the canvas.
  static Size? _unopenedEditorRenderSize(DivineVideoDraft draft) {
    if (draft.clips.isEmpty) return null;
    final clip = draft.clips.first;
    return VideoEditorCanvasGeometry.renderSizeFor(
      VideoEditorConstants.quality.resolutionForAspectRatio(
        clip.targetAspectRatio,
      ),
      clip.originalAspectRatio,
    );
  }

  /// Deserializes [stateHistory], recording every sticker it rehydrates into
  /// [stickers].
  ///
  /// Returns `null` for an empty history.
  ///
  /// Throws [DraftOverlayRestoreException] when a non-empty history cannot be
  /// read: it may well describe layers, and there is no way to tell from a map
  /// that failed to parse, so it counts as overlays we cannot reproduce.
  ImportStateHistory? _importHistory(
    Map<String, dynamic> stateHistory,
    List<StickerData> stickers,
  ) {
    if (stateHistory.isEmpty) return null;

    try {
      return ImportStateHistory.fromMap(
        stateHistory,
        configs: ImportEditorConfigs(
          widgetLoader: (id, {meta}) {
            if (meta == null) return const SizedBox.shrink();
            // A detached clip is composited from its own video file, so its
            // raster is thrown away — but the rasterizer drops a layer that
            // produces no image and reports the run as a partial bake, so it
            // still has to mount as something with a size. Its poster never
            // opens a decoder, unlike the canvas' live view.
            if (DetachedClipLayerData.isDetachedClipMeta(meta)) {
              return DetachedClipPoster(meta: meta);
            }
            // An audio visualizer is drawn by the export from its meta; its
            // raster is thrown away like a detached clip's, but it still
            // mounts at its size so the bake counts it.
            if (AudioVisualizerLayerData.fromMeta(meta)
                case final visualizer?) {
              return AudioVisualizerLayerView(data: visualizer);
            }
            // Info and social stickers are drawn from their meta alone; their
            // fonts are loaded before the capture, see [_prepareLayerContent].
            if (InfoStickerData.isInfoStickerMeta(meta)) {
              final info = InfoStickerData.fromMeta(meta);
              return info == null
                  ? const SizedBox.shrink()
                  : InfoStickerView(data: info);
            }
            if (SocialStickerData.isSocialStickerMeta(meta)) {
              final social = SocialStickerData.fromMeta(meta);
              return social == null
                  ? const SizedBox.shrink()
                  : SocialStickerView(data: social);
            }
            if (WatermarkLayerData.fromMeta(meta) case final watermark?) {
              return WatermarkLayerView(data: watermark);
            }
            if (StickerGroupData.isStickerGroupMeta(meta)) {
              stickers.addAll(StickerGroupData.fromMeta(meta)?.stickers ?? []);
              return videoEditorStickerWidgetLoader(id, meta: meta);
            }
            final sticker = StickerData.fromJson(meta);
            stickers.add(sticker);
            return VideoEditorSticker(
              sticker: sticker,
              enableLimitCacheSize: false,
            );
          },
        ),
      );
    } catch (error, stackTrace) {
      Log.error(
        'Failed to restore editor state history for render',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      throw DraftOverlayRestoreException(
        'The editor state history could not be read: $error',
      );
    }
  }

  /// Returns the entry the user last had active, or `null` for an editor
  /// position outside the history — `editorPosition` is `-1` for a session
  /// that was never edited.
  EditorStateHistory? _activeEntry(ImportStateHistory? history) {
    if (history == null) return null;
    final position = history.editorPosition;
    if (position < 0 || position >= history.stateHistory.length) return null;
    return history.stateHistory[position];
  }

  /// Bakes [layers] into images the render can composite over the video.
  ///
  /// Returns an empty list when there is nothing to bake. Throws
  /// [DraftOverlayRestoreException] when there are layers but they cannot be
  /// baked — a missing [bodySize] leaves their offsets unresolvable, a failed
  /// capture leaves them unrendered, and a capture that comes back short
  /// dropped some of them. All three would otherwise publish a video without
  /// overlays the user can see in the draft.
  Future<List<ExportedLayer>> _rasterizeLayers({
    required List<Layer> layers,
    required List<StickerData> stickers,
    required Size? bodySize,
    required AspectRatio aspectRatio,
  }) async {
    if (layers.isEmpty) return const [];

    if (bodySize == null || bodySize.isEmpty) {
      throw DraftOverlayRestoreException(
        'The draft has ${layers.length} layer(s) but no editor body size, so '
        'their positions cannot be resolved',
      );
    }

    // A censor layer (an area hidden behind a blur or pixelation) is a
    // backdrop filter: mounted behind the app it captures nothing, and its
    // export is built from the layer alone, see `censorImageLayer`. So it is
    // not mounted, and `withCensorLayers` puts it back in its place.
    final drawn = [
      for (final layer in layers)
        if (!isCensorLayer(layer)) layer,
    ];
    if (drawn.isEmpty) return withCensorLayers(layers, const []);

    final videoSize = VideoEditorConstants.quality.resolutionForAspectRatio(
      aspectRatio,
    );

    try {
      // `configs` is deliberately left at the package default apart from
      // `textEditor.layerBounds` and `imageGeneration.layerCapturePixelRatio`,
      // which holds a layer scaled far past the frame, and a detached clip's
      // poster, to a bounded image, as the editor's own capture on Next does
      // (#10071). Only a few values change how a
      // layer *renders* rather than how it is edited — `textEditor.initFontSize`
      // (which scales text and emoji layers), `textEditor.layerBounds`
      // (where text lines wrap), `textEditor.style.leadingDistribution`,
      // `emojiEditor.style.textStyle`, `stickerEditor.initWidth`,
      // `paintEditor.censorConfigs` and `paintEditor.customPathBuilders` —
      // and of those the editor canvas overrides `layerBounds` and the
      // builders of its own brushes, which are mirrored here, and
      // `censorConfigs`, whose layers are never mounted here. Both sides
      // reading the same values is what keeps a re-render identical to what
      // the user saw; if the canvas ever overrides another, mirror it too.
      //
      // `configs.theme` is the one exception, and it is deliberate. The canvas
      // does override it (so its subtree can resolve `context.vineColors`
      // instead of the silent dark fallback), and the rasterizer host wraps
      // captured layers in it too. It stays unmirrored because nothing this
      // app puts in a layer reads the ambient text theme: emoji layers — the
      // only layer type that does, via `platformTextStyle` — cannot be created
      // here, and every `TextLayer` carries an explicit `textStyle`, which
      // `RoundedBackgroundText` uses instead of `DefaultTextStyle`. Introducing
      // an emoji layer, or a text layer with a null `textStyle`, makes the two
      // sides diverge and this has to be mirrored after all.
      // The render scales each layer by `videoSize.width / bodySize.width`
      // (see VideoEditorRenderService.buildImageLayers), so capturing at
      // that ratio lands one raster pixel per output pixel.
      final basePixelRatio = (videoSize.width / bodySize.width).clamp(
        1.0,
        10.0,
      );
      final captured = await InterruptedRenderMonitor.track(
        taskId: 'draft_layer_capture',
        kind: 'draft_layer_capture',
        details: {
          'layers': drawn.length,
          'textLayers': drawn.whereType<TextLayer>().length,
          'paintLayers': drawn.whereType<PaintLayer>().length,
          'widgetLayers': drawn.whereType<WidgetLayer>().length,
          'detachedClips': drawn
              .where(DetachedClipLayerData.isDetachedClipLayer)
              .length,
          'maxScale': drawn
              .map((layer) => layer.scale)
              .reduce(math.max)
              .toStringAsFixed(2),
          'body': '${bodySize.width.round()}x${bodySize.height.round()}',
          'pixelRatio': basePixelRatio.toStringAsFixed(2),
        },
        operation: () => _rasterizer.capture(
          layers: drawn,
          editorBodySize: bodySize,
          configs: ProImageEditorConfigs(
            textEditor: TextEditorConfigs(
              layerBounds: (editorBodySize) => editorTextLayerBounds(
                editorBodySize,
                targetAspectRatio: aspectRatio.value,
              ),
            ),
            imageGeneration: const ImageGenerationConfigs(
              layerCapturePixelRatio: capturePixelRatioForLayer,
            ),
            paintEditor: EditorDrawBrushes.paintEditorConfigs,
          ),
          basePixelRatio: basePixelRatio,
          awaitContentReady: () => _prepareLayerContent(drawn, stickers),
        ),
      );

      // `captureAllLayers` drops a layer whose repaint boundary produced no
      // image rather than reporting it, so a short result is a silent partial
      // bake — the exact degrade this service exists to prevent.
      if (captured.length != drawn.length) {
        throw DraftOverlayRestoreException(
          'Only ${captured.length} of ${drawn.length} layer(s) could be '
          'rasterized',
        );
      }
      return withCensorLayers(layers, captured);
    } on DraftOverlayRestoreException {
      rethrow;
    } catch (error, stackTrace) {
      Log.error(
        'Failed to rasterize ${layers.length} draft layer(s) for render',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      throw DraftOverlayRestoreException(
        'Rasterizing ${layers.length} layer(s) failed: $error',
      );
    }
  }

  /// Resolves everything the mounted layers need before they are captured.
  ///
  /// Runs while the layers are mounted but before the capture frame, so all
  /// of it lands in the first build the rasterizer measures: the fonts the
  /// text layers name, images for stickers, the fonts and emoji info stickers
  /// draw with, and the fonts of social stickers, their emoji font included,
  /// and the pictures of reply and crew stickers.
  Future<void> _prepareLayerContent(
    List<Layer> layers,
    List<StickerData> stickers,
  ) => Future.wait([
    preloadEditorTextFonts(
      fontFamilies: layers
          .whereType<TextLayer>()
          .map((layer) => layer.textStyle?.fontFamily)
          .nonNulls,
    ),
    _precacheStickers(stickers),
    _precacheStickerPictures(layers),
    preloadInfoStickerContent(layers.map(InfoStickerData.of).nonNulls),
    if (layers.any(SocialStickerData.isSocialStickerLayer))
      preloadInfoStickerFonts(),
    loadStickerEmojiFontFor([
      for (final layer in layers)
        if (SocialStickerData.of(layer) case final sticker?)
          SocialStickerView.textOf(sticker),
    ]),
  ]);

  /// Loads the avatar or thumbnail of every reply sticker among [layers], and
  /// the avatars of every crew, into the cache the sticker reads them from,
  /// so the capture does not take what it shows meanwhile. One that cannot
  /// load keeps that.
  Future<void> _precacheStickerPictures(List<Layer> layers) async {
    final urls = {
      for (final sticker in layers.map(SocialStickerData.of).nonNulls) ...[
        ?sticker.replyImageUrl,
        for (final person in sticker.people.take(maxStickerAvatars))
          ?person.pictureUrl,
      ],
    };
    await Future.wait(
      urls.map((url) async {
        try {
          await _resolveImage(
            MediaCacheImageProvider(url, cacheManager: openVineImageCache),
          );
        } catch (error) {
          Log.warning(
            'Could not preload a sticker picture for render: $error',
            name: _logName,
            category: LogCategory.video,
          );
        }
      }),
    );
  }

  /// Loads every sticker's image into the cache the sticker widget reads from.
  ///
  /// Sticker layers paint nothing until their image resolves, and network
  /// stickers additionally fade in from fully transparent — capturing before
  /// either finishes yields a blank layer. Warming the cache first makes the
  /// mounted widget resolve on its first build, which also skips the fade
  /// (`AnimatedOpacity` does not animate into its initial value).
  ///
  /// An animated sticker needs only its still image here: the export swaps
  /// the capture for the frames of its loop, see `withStickerFrames`.
  ///
  /// Failures are logged and swallowed: one unreachable sticker should cost
  /// that sticker, not the whole publish.
  Future<void> _precacheStickers(List<StickerData> stickers) async {
    if (stickers.isEmpty) return;

    await Future.wait(
      stickers.map((sticker) async {
        try {
          final networkUrl = sticker.networkUrl;
          final assetPath = sticker.assetPath;
          if (networkUrl != null) {
            await _resolveImage(
              MediaCacheImageProvider(
                networkUrl,
                cacheManager: openVineImageCache,
              ),
            );
          } else if (assetPath != null && isLegacySvgStickerAsset(assetPath)) {
            // Populates flutter_svg's own cache, which SvgPicture.asset reads.
            await SvgAssetLoader(assetPath).loadBytes(null);
          } else if (assetPath != null) {
            // The widget the render mounts decodes the asset at full size,
            // under this same key.
            await _resolveImage(AssetImage(assetPath));
          }
        } catch (error) {
          Log.warning(
            'Could not preload sticker for render: $error',
            name: _logName,
            category: LogCategory.video,
          );
        }
      }),
    );
  }

  /// Resolves [provider] into the image cache and completes once it settled.
  ///
  /// This is `precacheImage` without the [BuildContext] — the service has no
  /// business holding one, and the sticker providers ignore the configuration
  /// a context would supply. Errors complete normally so a broken sticker
  /// image cannot stall the render.
  Future<void> _resolveImage(ImageProvider<Object> provider) {
    final completer = Completer<void>();
    final stream = provider.resolve(ImageConfiguration.empty);

    late final ImageStreamListener listener;
    void finish() {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete();
    }

    listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        finish();
      },
      onError: (error, stackTrace) {
        Log.warning(
          'Could not preload sticker image for render: $error',
          name: _logName,
          category: LogCategory.video,
        );
        finish();
      },
    );
    stream.addListener(listener);

    return completer.future;
  }
}
