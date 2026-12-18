// ABOUTME: Service for rendering final videos from multiple clips
// ABOUTME: Handles aspect ratio cropping, clip concatenation, and export transformation

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/aspect_ratio_extensions.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/extensions/layer_blend_mode.dart';
import 'package:openvine/extensions/layer_keyframes.dart';
import 'package:openvine/extensions/layer_mask_export.dart';
import 'package:openvine/extensions/tune_adjustment_matrix_extensions.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/adjust_video_effect.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/observability/video_generation_trace.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/clip_mask_render.dart';
import 'package:openvine/services/video_editor/clip_normalization_models.dart';
import 'package:openvine/services/video_editor/clip_normalization_render.dart';
import 'package:openvine/services/video_editor/detached_clip_composite.dart';
import 'package:openvine/services/video_editor/detached_clip_render_pass.dart';
import 'package:openvine/services/video_editor/effect_mask_render.dart';
import 'package:openvine/services/video_editor/image_layer_sequence.dart';
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/services/video_editor/native_render_task_registry.dart';
import 'package:openvine/services/video_editor/render_audio_fetcher.dart';
import 'package:openvine/services/video_editor/render_audio_visualizer_energies.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/render_progress_tracker.dart';
import 'package:openvine/services/video_editor/sticker_frames.dart';
import 'package:openvine/services/video_editor/sticker_regions.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
import 'package:openvine/services/video_editor/video_editor_beat_resolver.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/utils/baked_flashing_effects.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:openvine/utils/sticker_emoji_font.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

export 'package:openvine/services/video_editor/video_render_failures.dart';

/// Service for rendering final video from multiple clips.
///
/// Handles video rendering with aspect ratio cropping and clip concatenation.
class VideoEditorRenderService {
  VideoEditorRenderService._();

  static const _logName = 'VideoEditorRenderService';

  static final _compositeProgressController =
      StreamController<ProgressModel>.broadcast();

  @visibleForTesting
  static double proofModeProgressBudgetForClipCount(int clipCount) {
    final normalizedClipCount = clipCount < 1 ? 1 : clipCount;
    return (normalizedClipCount * 0.01).clamp(0.05, 0.10);
  }

  /// Composite render + proof progress for whatever [taskId] resolves to.
  ///
  /// [taskId] is a callback re-read per event rather than a value captured
  /// once, because a draft id can be reassigned mid-session. A filter pinned
  /// to the id the caller first saw goes silent while the export publishes
  /// under the new one, which reads as a steady 0% through a healthy render
  /// (#8796).
  static Stream<ProgressModel> compositeProgressStreamById(
    String Function() taskId,
  ) {
    return _compositeProgressController.stream.where(
      (progress) => progress.id == taskId(),
    );
  }

  static void _emitCompositeProgress({
    required String taskId,
    required double progress,
  }) {
    _compositeProgressController.add(
      ProgressModel(id: taskId, progress: progress.clamp(0.0, 1.0)),
    );
  }

  @visibleForTesting
  static Set<String> get activeNativeTaskIdsForTesting =>
      NativeRenderTaskRegistry.activeTaskIds;

  @visibleForTesting
  static void resetActiveNativeTaskIdsForTesting() {
    NativeRenderTaskRegistry.reset();
    RenderCancellationRegistry.reset();
  }

  @visibleForTesting
  static bool isTaskCancellationRequestedForTesting(String taskId) =>
      RenderCancellationRegistry.isCancellationRequested(taskId);

  @visibleForTesting
  static void emitCompositeProgressForTesting({
    required String taskId,
    required double progress,
  }) {
    _emitCompositeProgress(taskId: taskId, progress: progress);
  }

  /// Test-only override for [renderVideoToClip].
  ///
  /// When set, [renderVideoToClip] delegates to this callback instead of
  /// running the real render pipeline. Reset to `null` in `tearDown`.
  @visibleForTesting
  static Future<(DivineVideoClip, String? proofManifestJson)> Function({
    required List<DivineVideoClip> clips,
    required Map<String, dynamic> editorStateHistory,
    CompleteParameters? parameters,
    String? taskId,
  })?
  renderVideoToClipOverride;

  /// Test-only override for [renderVideo].
  ///
  /// When set, [renderVideo] delegates to this callback instead of running the
  /// real render pipeline. Reset to `null` in `tearDown`.
  @visibleForTesting
  static Future<String?> Function({
    required List<DivineVideoClip> clips,
    required bool usePersistentStorage,
    model.AspectRatio? aspectRatio,
    CompleteParameters? parameters,
    String? taskId,
    Duration? maxOutputDuration,
  })?
  renderVideoOverride;

  /// Test-only override for [limitClipDuration].
  ///
  /// When set, [limitClipDuration] delegates to this callback instead of
  /// running the real render pipeline. Reset to `null` in `tearDown`.
  @visibleForTesting
  static Future<void> Function({
    required DivineVideoClip clip,
    required Duration duration,
    required ValueChanged<bool> onComplete,
  })?
  limitClipDurationOverride;

  @visibleForTesting
  static void Function(Object error, StackTrace stackTrace)?
  get crashReporterOverride => VideoRenderWatchdog.crashReporterOverride;

  @visibleForTesting
  static set crashReporterOverride(
    void Function(Object error, StackTrace stackTrace)? value,
  ) => VideoRenderWatchdog.crashReporterOverride = value;

  // ─────────────────────────────────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────────────────────────────────

  /// Renders multiple clips into a [DivineVideoClip] ready for publishing.
  ///
  /// This is a convenience wrapper around [renderVideo] that also extracts
  /// metadata, generates ProofMode attestation, and creates a [DivineVideoClip].
  ///
  /// Returns a record containing:
  /// - The rendered [DivineVideoClip]
  /// - The proofManifestJson (or null if ProofMode unavailable)
  ///
  /// The cover is taken from the rendered video at [coverTimestamp], or at
  /// the default moment when none is given.
  ///
  /// [recorder] receives how long each step took and what came out, for the
  /// `video_generation` trace. The test override does not report to it.
  ///
  /// A mix louder than [maxLoudness], in LUFS, is turned down to it; see
  /// [VideoRenderData.maxLoudness]. `null` keeps the mix at its level.
  ///
  /// Throws:
  ///
  /// * [VideoRenderFailedException] if the render produced no video. Its
  ///   reason says why, and a [StickersUnavailableException] names the animated
  ///   stickers that did not download.
  static Future<(DivineVideoClip, String? proofManifestJson)>
  renderVideoToClip({
    required List<DivineVideoClip> clips,
    required Map<String, dynamic> editorStateHistory,
    CompleteParameters? parameters,
    String? taskId,
    Duration? coverTimestamp,
    VideoGenerationRecorder? recorder,
    double? maxLoudness = VideoEditorConstants.maxExportLoudness,
  }) {
    final render = _renderVideoToClip(
      clips: clips,
      editorStateHistory: editorStateHistory,
      parameters: parameters,
      taskId: taskId,
      coverTimestamp: coverTimestamp,
      recorder: recorder,
      maxLoudness: maxLoudness,
    );
    final effectiveTaskId = taskId ?? (clips.isEmpty ? null : clips.first.id);

    // Bound the shared final-export operation rather than either caller: a
    // suspended native call otherwise reaches neither the editor retry overlay
    // nor the draft-publish error message (#8488).
    return VideoRenderWatchdog.run(
      render: render,
      taskId: effectiveTaskId,
      cancelTask: cancelTask,
    );
  }

  static Future<(DivineVideoClip, String? proofManifestJson)>
  _renderVideoToClip({
    required List<DivineVideoClip> clips,
    required Map<String, dynamic> editorStateHistory,
    required double? maxLoudness,
    CompleteParameters? parameters,
    String? taskId,
    Duration? coverTimestamp,
    VideoGenerationRecorder? recorder,
  }) async {
    if (renderVideoToClipOverride != null) {
      return renderVideoToClipOverride!(
        clips: clips,
        editorStateHistory: editorStateHistory,
        parameters: parameters,
        taskId: taskId,
      );
    }

    if (clips.isEmpty) {
      throw const VideoRenderFailedException(
        VideoRenderFailureReason.emptyClips,
      );
    }
    // The layers were captured once the emoji font had loaded or failed to,
    // earlier in this session. Neither changes later in a session: a loaded
    // font stays loaded and a failed one is not fetched again, so this is the
    // font the capture drew its emoji in.
    final emojiFontLoaded = stickerEmojiFontLoaded;

    final effectiveTaskId = taskId ?? clips.first.id;
    final renderToken = RenderCancellationRegistry.start(effectiveTaskId);
    // Frames-only stop-motion clips need an assembly pass (stills → base mp4)
    // before the composite render. That pass gets its own slice of the
    // progress budget — without it the bar sits at 0% for the whole (slow)
    // assembly and then jumps once the (fast) composite render starts.
    final assemblyStepCount = clips
        .where((clip) => clip.video == null && clip.isStopMotion)
        .length;
    final progressTracker = RenderProgressTracker(
      taskId: effectiveTaskId,
      emit: (progress) =>
          _emitCompositeProgress(taskId: effectiveTaskId, progress: progress),
      proofBudget: proofModeProgressBudgetForClipCount(clips.length),
      // Signing recordings left unsigned, then proving the output.
      proofSteps: 2,
      hasAssemblyPhase: assemblyStepCount > 0,
    )..start();

    // Base mp4s assembled from stop-motion stills for this render only. They
    // are muxed into the composite output below, then deleted in `finally` so
    // they don't accumulate in the documents directory (each is a full extra
    // video per export).
    final intermediateStopMotionPaths = <String>[];

    try {
      await prepareAnimatedStickersForRender(parameters, renderToken);
      final renderClips = await StopMotionRenderService.materializeForRender(
        clips,
        taskId: effectiveTaskId,
        progress: progressTracker,
        assembledPaths: intermediateStopMotionPaths,
        recorder: recorder,
      );

      Log.debug(
        '🎬 renderVideoToClip: clips=${renderClips.length}, '
        'parameters=${parameters?.toLogString()}',
        name: _logName,
        category: LogCategory.video,
      );

      final outputPath = await recorder.timed(
        .render,
        () => _renderVideoOrThrow(
          clips: renderClips,
          aspectRatio: renderClips.first.targetAspectRatio,
          usePersistentStorage: true,
          parameters: parameters,
          taskId: effectiveTaskId,
          reportEveryFailure: true,
          maxLoudness: maxLoudness,
        ),
      );

      await progressTracker.markRenderComplete();

      final metaData = await recorder.timed(
        .metadata,
        () => ProVideoEditor.instance.getMetadata(EditorVideo.file(outputPath)),
      );

      // Generate ProofMode attestation
      Log.debug(
        '🔐 Generating proofmode attestation for video',
        name: _logName,
        category: LogCategory.video,
      );

      // Signed as an edit of the media its clips came from, never as a fresh
      // capture: footage without a camera proof leaves the video unsigned.
      final proofData = await recorder.timed(
        .proof,
        () => proofRenderedVideo(
          File(outputPath),
          clips: renderClips,
          parameters: parameters,
          editorStateHistory: editorStateHistory,
          onRecordingsSigned: () => progressTracker.markProofStepComplete(1),
        ),
      );
      progressTracker.markProofStepComplete(2);
      final String? proofManifestJson = proofData != null
          ? jsonEncode(proofData)
          : null;

      if (proofManifestJson != null) {
        Log.info(
          '✅ Proofmode attestation generated',
          name: _logName,
          category: LogCategory.video,
        );
      } else {
        Log.warning(
          '⚠️ No proofmode data available',
          name: _logName,
          category: LogCategory.video,
        );
      }

      // The cover must come from the rendered file, not from the first source
      // clip: the render trims, re-times, crops and filters, so an inherited
      // frame has no matching position in the output. That mismatch is visible
      // in the cover picker, which opens the preview at the clip's
      // thumbnailTimestamp and would land on a different frame than the cover
      // it just showed. Falling back to the source thumbnail keeps a render
      // whose extraction failed from losing its preview entirely.
      final cover = await recorder.timed(
        .cover,
        () => VideoThumbnailService.extractThumbnail(
          videoPath: outputPath,
          targetTimestamp:
              coverTimestamp ??
              VideoEditorConstants.defaultThumbnailExtractTime,
        ),
      );

      await recorder.recordOutputOf(outputPath, metaData);

      final clip = DivineVideoClip(
        id: 'clip-${DateTime.now().millisecondsSinceEpoch}',
        video: EditorVideo.file(outputPath),
        duration: metaData.duration,
        recordedAt: DateTime.now(),
        originalAspectRatio: renderClips.first.originalAspectRatio,
        targetAspectRatio: renderClips.first.targetAspectRatio,
        thumbnailPath: cover?.path ?? renderClips.first.thumbnailPath,
        thumbnailTimestamp: cover?.timestamp,
        // A flash transition the export shows is burned in too. Measured on
        // the rendered clips, whose stop motion is already assembled.
        hasBakedFlashingEffects:
            hasBakedFlashingEffects(
              clips: renderClips,
              layers:
                  parameters?.capturedLayers.map((item) => item.layer) ??
                  const [],
            ) ||
            showsFlashTransition(renderClips),
        stickerRegions: stickerRegionsFor(
          capturedLayers: parameters?.capturedLayers ?? const [],
          bodySize: parameters?.bodySize,
          targetAspectRatio: renderClips.first.targetAspectRatio.value,
          timelineMap: TransitionTimelineMap.fromClips(renderClips),
          emojiFontLoaded: emojiFontLoaded,
        ),
      );

      return (clip, proofManifestJson);
    } finally {
      RenderCancellationRegistry.finish(effectiveTaskId, renderToken);
      await progressTracker.dispose();
      await _cleanupTempFiles(intermediateStopMotionPaths);
    }
  }

  /// Re-runs ProofMode / C2PA signing on an already-rendered clip's file,
  /// without re-encoding the video.
  ///
  /// Used when the render succeeded but the C2PA content credential could not
  /// be attached (e.g. offline) — re-attaching provenance must not pay the cost
  /// of a full re-render (#6058). Returns the refreshed proofManifestJson, or
  /// null when no proof is available.
  static Future<String?> reproofRenderedClip({
    required DivineVideoClip clip,
    required List<DivineVideoClip> clips,
    required Map<String, dynamic> editorStateHistory,
    CompleteParameters? parameters,
  }) async {
    final path = clip.video?.file?.path;
    if (path == null) return null;

    final proofData = await proofRenderedVideo(
      File(path),
      clips: clips,
      parameters: parameters,
      editorStateHistory: editorStateHistory,
    );
    return proofData != null ? jsonEncode(proofData) : null;
  }

  /// Proves [output], rendered from [clips] with [parameters], as an edit of
  /// the media that went into it: the clips, the clips detached onto the
  /// canvas, their chroma-key backdrops, and the sound tracks (#9893).
  ///
  /// It is never signed as a fresh capture. When some footage carries no
  /// camera proof, the output is left without a C2PA manifest.
  static Future<NativeProofData?> proofRenderedVideo(
    File output, {
    required List<DivineVideoClip> clips,
    CompleteParameters? parameters,
    Map<String, dynamic> editorStateHistory = const {},
    VoidCallback? onRecordingsSigned,
  }) async {
    final (:layerClips, :otherSources) = await _renderInputs(parameters);
    return NativeProofModeService.proofEdit(
      output,
      clips: clips,
      layerClips: layerClips,
      otherSources: otherSources,
      editorStateHistory: editorStateHistory,
      onRecordingsSigned: onRecordingsSigned,
    );
  }

  /// The sources [proofRenderedVideo] signs a video rendered from [clips]
  /// with [parameters] against: the same set, so a render left unsigned can
  /// remember everything that went into it, layers included.
  static Future<List<C2paEditSource>?> renderedVideoSources({
    required List<DivineVideoClip> clips,
    CompleteParameters? parameters,
  }) async {
    final (:layerClips, :otherSources) = await _renderInputs(parameters);
    return NativeProofModeService.editSources(
      clips: clips,
      layerClips: layerClips,
      otherSources: otherSources,
    );
  }

  /// The clips detached onto the canvas by [parameters], and the images and
  /// sounds that go in besides: their chroma-key backdrops and sound tracks.
  static Future<
    ({List<DivineVideoClip> layerClips, List<C2paEditSource> otherSources})
  >
  _renderInputs(CompleteParameters? parameters) async {
    final layers = parameters?.capturedLayers ?? const [];
    final detached = layers.isEmpty
        ? const <DetachedClipExportLayer>[]
        : partitionDetachedClipLayers(
            layers,
            await getDocumentsPath(),
          ).detached;
    return (
      layerClips: [for (final layer in detached) layer.clip],
      otherSources: [
        for (final layer in detached) ...?layer.chromaKey?.backdropSources,
        ...renderAudioSources(parameters?.audioTracks ?? const []),
      ],
    );
  }

  /// Renders multiple clips into a single video file with aspect ratio cropping.
  ///
  /// Returns the path to the rendered video file, or null if cancelled/failed.
  ///
  /// If [usePersistentStorage] is true, the output file will be saved to the
  /// documents directory instead of the temporary directory. Use this when
  /// the rendered video should persist across app restarts.
  ///
  /// [maxOutputDuration] caps the rendered output length. It defaults to
  /// [VideoEditorConstants.maxDuration] for the final-export path; pass `null`
  /// to render the full concatenation uncapped (e.g. when merging clips into an
  /// intermediate editor clip that the user can still trim).
  ///
  /// Every failure — a cancellation included — collapses to `null` here, so
  /// callers cannot tell them apart, and only a programming-invariant
  /// violation (an `Error` subtype) is reported to Crashlytics. The
  /// final-export path ([renderVideoToClip]) instead surfaces a
  /// [VideoRenderFailedException] naming the reason, and reports every
  /// failure.
  ///
  /// A [taskId] is cancellable through [cancelTask] for the whole call, not
  /// only once the concatenation registers its own generation: the clips are
  /// normalized first, and a cancel landing during that pass — the preview
  /// watchdog giving up on a seam (#9347) — was dropped, so the render ran on
  /// and encoded a file nobody was waiting for. [renderVideoToClip] registers
  /// the export's generation the same way.
  static Future<String?> renderVideo({
    required List<DivineVideoClip> clips,
    bool usePersistentStorage = false,
    model.AspectRatio? aspectRatio,
    CompleteParameters? parameters,
    String? taskId,
    Duration? maxOutputDuration = VideoEditorConstants.maxDuration,
  }) async {
    final renderToken = taskId == null
        ? null
        : RenderCancellationRegistry.start(taskId);
    try {
      return await _renderVideoOrThrow(
        clips: clips,
        usePersistentStorage: usePersistentStorage,
        aspectRatio: aspectRatio,
        parameters: parameters,
        taskId: taskId,
        maxOutputDuration: maxOutputDuration,
      );
    } on VideoRenderFailedException {
      return null;
    } finally {
      if (taskId != null && renderToken != null) {
        RenderCancellationRegistry.finish(taskId, renderToken);
      }
    }
  }

  /// [renderVideo], but throws [VideoRenderFailedException] instead of
  /// returning null so the caller can report why the render produced nothing.
  ///
  /// [reportEveryFailure] widens Crashlytics reporting from `Error` subtypes to
  /// every failure. Only the final export ([renderVideoToClip]) passes it —
  /// see [VideoRenderWatchdog.reportFailure].
  static Future<String> _renderVideoOrThrow({
    required List<DivineVideoClip> clips,
    bool usePersistentStorage = false,
    model.AspectRatio? aspectRatio,
    CompleteParameters? parameters,
    String? taskId,
    Duration? maxOutputDuration = VideoEditorConstants.maxDuration,
    bool reportEveryFailure = false,
    double? maxLoudness,
  }) async {
    final tempFilePaths = <String>[];
    // Tracked so a cancel or a failed final encoder attempt mid-concatenation
    // can delete the partial output. _concatenateSegments only returns the path
    // on success, so without this the file it wrote (in the documents directory
    // for a persistent export) is orphaned. #8818.
    String? finalOutputPath;

    try {
      final override = renderVideoOverride;
      if (override != null) {
        final overridden = await override(
          clips: clips,
          usePersistentStorage: usePersistentStorage,
          aspectRatio: aspectRatio,
          parameters: parameters,
          taskId: taskId,
          maxOutputDuration: maxOutputDuration,
        );
        if (overridden == null) {
          throw const VideoRenderFailedException(
            VideoRenderFailureReason.nativeRender,
          );
        }
        return overridden;
      }

      final cacheDir = await getTemporaryDirectory();
      final outputDir = usePersistentStorage
          ? await getApplicationDocumentsDirectory()
          : cacheDir;

      // Resolve the final output path up front so it can be cleaned up on a
      // cancel/failure that throws out of _concatenateSegments before it
      // returns the path. #8818.
      final resolvedOutputPath = path.join(
        outputDir.path,
        'divine_${DateTime.now().microsecondsSinceEpoch}.mp4',
      );
      finalOutputPath = resolvedOutputPath;

      Log.debug(
        '🎞️ Rendering ${clips.length} clip(s) to final video',
        name: _logName,
        category: .video,
      );

      // Wait all clips finish processing
      for (final clip in clips) {
        await clip.processingCompleter?.future;
      }

      final effectiveTaskId = taskId ?? clips.first.id;

      // Intermediate normalized clips always go to cache (they get deleted)
      final result = await ClipNormalizationRender.normalizeClipsToAspectRatio(
        clips: clips,
        aspectRatio: aspectRatio ?? clips.first.targetAspectRatio,
        cacheDir: cacheDir,
        parameters: parameters,
        taskId: effectiveTaskId,
        tempFilePaths: tempFilePaths,
      );

      // Clips the user lifted onto the canvas are composited over the finished
      // track in a second pass: the track itself needs the single-segment path
      // (transitions, per-clip speed and reverse all live there, and a
      // composition layer takes none of them), so the two cannot be one render.
      // Nothing detached means nothing changes — the base render writes
      // straight to the final path and there is no second encode.
      final detachedPass = await DetachedClipRenderPass.prepare(
        capturedLayers: parameters?.capturedLayers ?? const [],
        bodySize: parameters?.bodySize,
        cacheDir: cacheDir,
        finalOutputPath: resolvedOutputPath,
      );
      if (detachedPass.isActive) tempFilePaths.add(detachedPass.basePath);

      // Shared, so the visualizer and the mux download a sound once.
      final audioFetcher = RenderAudioFetcher();
      // Read once for both passes: an audio visualizer can sit below or above
      // a detached clip.
      final audioEnergies = await audioVisualizerEnergiesForRender(
        capturedLayers: parameters?.capturedLayers ?? const [],
        sounds: parameters?.audioTracksFromMeta ?? const [],
        clips: clips,
        detached: detachedPass.partitioned.detached,
        maxOutputDuration: maxOutputDuration,
        audioFetcher: audioFetcher,
        tempFilePaths: tempFilePaths,
        logName: _logName,
        effectsFollowSound: parameters?.effectsFollowSoundFromMeta ?? false,
      );

      await _concatenateSegments(
        clips: clips,
        segments: result.segments,
        taskId: effectiveTaskId,
        outputPath: detachedPass.basePath,
        globalTransform: result.globalTransform,
        aspectRatio: aspectRatio ?? clips.first.targetAspectRatio,
        parameters: parameters,
        maxOutputDuration: maxOutputDuration,
        imageLayerOverride: detachedPass.baseImageLayers,
        tempFilePaths: tempFilePaths,
        audioEnergies: audioEnergies,
        audioFetcher: audioFetcher,
        // With detached clips the base is not the export yet: the pass that
        // composites them over it is, and that one turns the mix down.
        maxLoudness: detachedPass.isActive ? null : maxLoudness,
      );

      final outputPath = await detachedPass.composite(
        clips: clips,
        aspectRatio: aspectRatio ?? clips.first.targetAspectRatio,
        taskId: effectiveTaskId,
        tempFilePaths: tempFilePaths,
        maxOutputDuration: maxOutputDuration,
        audioEnergies: audioEnergies,
        maxLoudness: maxLoudness,
      );

      // Fire-and-forget: temp cleanup is non-critical and handles
      // errors internally
      unawaited(_cleanupTempFiles(tempFilePaths));

      Log.info(
        '✅ Video file rendered to: $outputPath',
        name: _logName,
        category: .video,
      );

      return outputPath;
    } on VideoRenderFailedException catch (e, stack) {
      // Already classified (the test override's null return, a sound that
      // could not be fetched) — re-wrapping it below would report it a second
      // time under the wrong cause. The normalized clips written so far are
      // still ours to remove.
      await _cleanupTempFiles([...tempFilePaths, ?finalOutputPath]);
      // A device out of decoders is still a failed export we need to see, the
      // way a full disk is (#7125): only the user's message is specific to it.
      // Reported as the native failure underneath, which is how it was grouped
      // before it had a reason of its own (#10141).
      if (e.reason == VideoRenderFailureReason.tooManyDetachedClips) {
        VideoRenderWatchdog.reportFailure(
          e.cause ?? e,
          stack,
          reportEveryFailure: reportEveryFailure,
        );
      }
      rethrow;
    } on RenderCanceledException catch (e) {
      Log.info(
        '🚫 Video render cancelled by user',
        name: _logName,
        category: .video,
      );
      // Also remove the partial final output the cancelled concatenation may
      // have written; on success this path is the returned result, so it is
      // only cleaned on the failure/cancel exits. #8818.
      await _cleanupTempFiles([...tempFilePaths, ?finalOutputPath]);
      throw VideoRenderFailedException(
        VideoRenderFailureReason.canceled,
        cause: e,
      );
    } catch (e, stack) {
      Log.error('❌ Video render failed: $e', name: _logName, category: .video);
      await _cleanupTempFiles([...tempFilePaths, ?finalOutputPath]);
      VideoRenderWatchdog.reportFailure(
        e,
        stack,
        reportEveryFailure: reportEveryFailure,
      );
      throw VideoRenderFailedException.native(e);
    }
  }

  /// Limits a clip's duration to a specified length.
  ///
  /// [onComplete] is called exactly once on every exit, within
  /// [VideoEditorConstants.clipTrimWatchdogTimeout] — it is what settles the
  /// clip's `processingCompleter`, which proofing and rendering wait on.
  static Future limitClipDuration({
    required DivineVideoClip clip,
    required Duration duration,
    required ValueChanged<bool> onComplete,
  }) async {
    final override = limitClipDurationOverride;
    if (override != null) {
      return override(clip: clip, duration: duration, onComplete: onComplete);
    }

    try {
      final inputPath = await clip.requireVideo.safeFilePath();

      // Write to a new temporary file to avoid file locking issues
      final tempDir = await getTemporaryDirectory();
      final outputPath = path.join(
        tempDir.path,
        'trimmed_${DateTime.now().microsecondsSinceEpoch}.mp4',
      );

      final taskId = DateTime.now().microsecondsSinceEpoch.toString();
      // A native render can stall without ever settling
      // (hm21/pro_video_editor#201); unbounded, that would leave every
      // waiter on the clip's processing signal waiting for good.
      await VideoRenderWatchdog.run(
        render: cancelAndRender(
          outputPath,
          VideoRenderData(
            id: taskId,
            videoSegments: [VideoSegment(video: clip.requireVideo)],
            endTime: duration,
          ),
        ),
        taskId: taskId,
        cancelTask: cancelTask,
        timeout: VideoEditorConstants.clipTrimWatchdogTimeout,
        reason: 'limitClipDuration timed out',
      );

      // Replace the original file with the trimmed version. A concurrent
      // cleanup (draft deletion, clip removal) can delete the source while
      // this render runs, so deleting it is best-effort: a missing source is
      // a recoverable outcome, not a failure — the trimmed output simply
      // takes its place.
      final inputFile = File(inputPath);
      final outputFile = File(outputPath);

      if (outputFile.existsSync()) {
        try {
          await inputFile.delete();
        } on PathNotFoundException {
          // The source can disappear between render completion and cleanup.
        }
        await outputFile.rename(inputPath);
      }

      onComplete(true);
    } on RenderCanceledException {
      Log.info(
        '🚫 Clip duration limit cancelled',
        name: 'VideoEditorRenderService',
        category: .video,
      );
      onComplete(false);
    } on VideoRenderFailedException catch (e) {
      // Only the watchdog throws this here, and it has already reported the
      // stall under its own reason.
      Log.warning(
        '⏱️ Clip duration limit gave up: $e',
        name: 'VideoEditorRenderService',
        category: .video,
      );
      onComplete(false);
    } catch (e, stack) {
      Log.error(
        '❌ Failed to limit clip duration: $e',
        name: 'VideoEditorRenderService',
        category: .video,
      );
      VideoRenderWatchdog.reportFailure(
        e,
        stack,
        reportEveryFailure: true,
        reason: 'limitClipDuration failed',
      );
      onComplete(false);
    }
  }

  /// Crops a video to the specified aspect ratio.
  ///
  /// Returns the path to the cropped video file, or the original path if no
  /// cropping is needed.
  static Future<String> cropToAspectRatio({
    required EditorVideo video,
    required model.AspectRatio aspectRatio,
    bool enableAudio = true,
    VideoMetadata? metadata,
  }) async {
    metadata ??= await ProVideoEditor.instance.getMetadata(video);
    final resolution = metadata.resolution;
    final cropParams = CropParameters.forAspectRatio(
      resolution: resolution,
      aspectRatio: aspectRatio,
    );

    // No cropping needed if video already matches target aspect ratio
    if (!cropParams.needsCropping(resolution)) {
      Log.debug(
        '⏭️ Video already matches target aspect ratio - no crop needed',
        name: _logName,
        category: .video,
      );
      return video.safeFilePath();
    }

    Log.debug(
      '✂️ Cropping video from ${resolution.width.round()}x${resolution.height.round()} '
      'to ${cropParams.width}x${cropParams.height}',
      name: _logName,
      category: .video,
    );

    final tempDir = await getTemporaryDirectory();
    final outputPath = path.join(
      tempDir.path,
      'cropped_${DateTime.now().microsecondsSinceEpoch}.mp4',
    );

    final task = VideoRenderData(
      videoSegments: [VideoSegment(video: video)],
      enableAudio: enableAudio,
      shouldOptimizeForNetworkUse: true,
      transform: cropParams.toExportTransform(),
    );

    await cancelAndRender(outputPath, task);

    Log.debug(
      '✅ Video cropped to: $outputPath',
      name: _logName,
      category: .video,
    );

    return outputPath;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Video Concatenation
  // ─────────────────────────────────────────────────────────────────────────

  /// Concatenates all segments; [globalTransform] applies in one pass.
  ///
  /// `trimToCommonTrackEnd` stays off because it would shift authored anchors;
  /// see `docs/VIDEO_TRACK_END_MISMATCH.md` for the export/playback distinction.
  static Future<String> _concatenateSegments({
    required List<DivineVideoClip> clips,
    required List<VideoSegment> segments,
    required String taskId,
    required String outputPath,
    required CompleteParameters? parameters,
    required model.AspectRatio aspectRatio,
    required Duration? maxOutputDuration,
    CropParameters? globalTransform,
    List<ExportedLayer>? imageLayerOverride,
    List<String>? tempFilePaths,
    Float32List? audioEnergies,
    RenderAudioFetcher? audioFetcher,
    double? maxLoudness,
  }) async {
    // Overlap transitions shorten the rendered output, so the true video
    // length is the transition-mapped output duration, capped by
    // [maxOutputDuration]. Audio windows are clamped to it below so a short
    // stop-motion export muxed with a full-length song can't produce an mp4
    // whose audio outlives its video (which freezes the last frame on iOS).
    final timelineMap = TransitionTimelineMap.fromClips(clips);
    final videoContentDuration =
        maxOutputDuration != null &&
            maxOutputDuration < timelineMap.outputDuration
        ? maxOutputDuration
        : timelineMap.outputDuration;

    // Throws VideoRenderFailedException(audioUnavailable) when a sound cannot
    // be fetched: the export must not ship without the sound the user picked.
    final customTracks = parameters?.audioTracks ?? const <AudioTrack>[];
    final audioTracks = await resolveRenderAudioTracks(
      customTracks,
      logName: _logName,
      videoDuration: videoContentDuration,
      audioEvents: parameters?.audioTracksFromMeta ?? const [],
      fetcher: audioFetcher,
      tempFilePaths: tempFilePaths,
    );

    final effectEntries =
        parameters?.videoEffectEntriesFromCompleteMeta ?? const [];
    final beats = await beatsForRender(
      effectEntries: effectEntries,
      sounds: parameters?.audioTracksFromMeta ?? const [],
      clips: clips,
      videoEnd: videoContentDuration,
    );

    final volumeSegments = segments
        .map((s) => s.copyWith(volume: s.volume))
        .toList();

    // A moving sticker brings a frame for every frame it shows.
    final capturedLayers = await withStickerFrames(
      imageLayerOverride ?? parameters?.capturedLayers ?? const [],
      timelineMap,
      audioEnergies,
    );

    Size? renderResolution;
    if (capturedLayers.isNotEmpty && volumeSegments.isNotEmpty) {
      renderResolution = layerFrameSize([
        for (final segment in volumeSegments)
          (await ProVideoEditor.instance.getMetadata(segment.video)).resolution,
      ]);
    }

    // Overlay/effect time windows are authored on the editor timeline (clips at
    // full length). Overlap transitions (every type but the dips) shorten the
    // rendered output, so every time anchor is mapped onto the output axis via
    // [timelineMap] (computed above); otherwise anything near the end — a
    // layer's leave animation especially — lands past the real video end and is
    // clipped ("animation missing at the end"). Identity when no overlap
    // transition is present.
    final videoSize =
        renderResolution ??
        VideoEditorConstants.quality.resolutionForAspectRatio(aspectRatio);
    final soundLevels = EffectSoundLevels.maybeOf(audioEnergies);
    final timedEffects = videoEffectsOnOutput(
      effectEntries,
      timelineMap,
      beats: beats,
      soundLevels: soundLevels,
    );
    // The effects that read earlier frames first, the looks after the effects
    // editor's other effects, and Adjust after all of them, as in the preview;
    // see customVideoEffectsInRenderOrder and adjustVideoEffectsOf for why.
    // A shape an effect is limited to moves into the frame the renderer draws
    // effects on.
    final (:effects, :customEffects) = await withEffectMasksInRenderFrame(
      effects: timedEffects,
      customEffects: customVideoEffectsOnOutput(
        [
          ...customVideoEffectsInRenderOrder(
            parameters?.customVideoEffectsFromCompleteMeta ?? const [],
          ),
          ...adjustVideoEffectsOf(parameters?.tuneAdjustments ?? const []),
        ],
        timelineMap,
        beats: beats,
        soundLevels: soundLevels,
      ),
      segments: volumeSegments,
      frameSize: renderResolution,
      fallbackSize: videoSize,
      targetAspectRatio: aspectRatio.value,
    );

    final task = VideoRenderData(
      id: taskId,
      videoSegments: volumeSegments,
      endTime: maxOutputDuration,
      shouldOptimizeForNetworkUse: true,
      audioTracks: audioTracks,
      maxLoudness: maxLoudness,
      imageLayers: buildImageLayers(
        capturedLayers: capturedLayers,
        bodySize: parameters?.bodySize,
        videoSize: videoSize,
        targetAspectRatio: aspectRatio.value,
        timelineMap: timelineMap,
        // A non-null override came from DetachedClipRenderPass, which already
        // removed every valid video layer. Keep its unreadable-layer raster
        // fallback instead of filtering again by the kind marker.
        excludeDetachedClips: imageLayerOverride == null,
        audioEnergies: audioEnergies,
      ),
      blur: parameters?.blur,
      colorFilters: buildColorFilters(
        tuneAdjustments: parameters?.tuneAdjustments ?? const [],
        filterStates: parameters?.filterStates ?? const [],
        timelineMap: timelineMap,
      ),
      effects: effects,
      customEffects: customEffects,
      imageBytesWithCropping: true,
      // Every frame on the editor's grid, where drawings, layers and effects
      // are timed: Android cameras record at a variable frame rate, so a
      // drawing shown for one frame could otherwise land on none or two.
      constantFrameRate: VideoEditorConstants.editorFps,
      qualityConfig: VideoQualityConfig.custom(
        bitrate: VideoEditorConstants.quality.bitrate,
        resolution: VideoEditorConstants.quality.resolutionForAspectRatio(
          aspectRatio,
        ),
      ),
      transform: globalTransform != null
          ? ExportTransform(
              x: globalTransform.x,
              y: globalTransform.y,
              width: globalTransform.width,
              height: globalTransform.height,
              flipX: parameters?.flipX ?? false,
              flipY: parameters?.flipY ?? false,
              rotateTurns: parameters?.rotateTurns ?? 0,
            )
          : null,
    );

    await renderWithEncoderFallback(
      baseTask: await withClipMaskCovers(task, clips, aspectRatio),
      encode: (attemptTask) => cancelAndRender(outputPath, attemptTask),
      fallbackAspectRatio: aspectRatio,
    );

    return outputPath;
  }

  /// Runs the export [encode] for [baseTask], recovering from device
  /// encoder-init failures (`RenderEncoderException`).
  ///
  /// The exception signals that `pro_video_editor`'s own in-process fallback
  /// chain (operating-rate cap/removal, profile downgrade, and a conditional
  /// software encoder when the device has one usable for the target MIME) could
  /// not initialise an encoder. On codec-limited devices that is usually
  /// transient contention rather than a true format incompatibility: the
  /// preview decoder the editor just released (the #5522 decoder-release gate)
  /// — or another app codec — has not been reclaimed by the OS media server
  /// yet, and the plugin runs every attempt within a few hundred ms, so it
  /// cannot outlast that window. We retry at the Dart level with a
  /// [settleDelay] (letting the codec free up). When [fallbackAspectRatio] is
  /// provided, it then retries once more at
  /// [VideoEditorConstants.encoderFallbackQuality] for devices genuinely at
  /// their 1080p encoder ceiling. Only if every attempt fails does the
  /// exception propagate to the UI's retry affordance (#6058).
  ///
  /// The happy path pays no extra latency: the first attempt runs immediately
  /// and only failures incur a settle.
  ///
  /// [ownerTaskId] names the export this render belongs to, for passes that
  /// render under an id of their own. A user cancel targets the export's id,
  /// so without it a retry fires after the settle and finishes work nobody is
  /// waiting for any more (#7833).
  ///
  /// Public because every export encode goes through it, including the
  /// detached-clip composition pass, which runs outside this class.
  static Future<void> renderWithEncoderFallback({
    required VideoRenderData baseTask,
    required Future<void> Function(VideoRenderData task) encode,
    model.AspectRatio? fallbackAspectRatio,
    String? ownerTaskId,
    Duration settleDelay = VideoEditorConstants.encoderRetrySettleDelay,
  }) async {
    const fallbackQuality = VideoEditorConstants.encoderFallbackQuality;
    final reducedTask = fallbackAspectRatio == null
        ? null
        : baseTask.copyWith(
            qualityConfig: VideoQualityConfig.custom(
              bitrate: fallbackQuality.bitrate,
              resolution: fallbackQuality.resolutionForAspectRatio(
                fallbackAspectRatio,
              ),
            ),
          );

    final attempts = <({VideoRenderData task, Duration settle, bool reduced})>[
      (task: baseTask, settle: Duration.zero, reduced: false),
      (task: baseTask, settle: settleDelay, reduced: false),
      if (reducedTask != null)
        (task: reducedTask, settle: settleDelay, reduced: true),
    ];

    final renderGeneration = RenderCancellationRegistry.startIfIdle(
      baseTask.id,
    );
    try {
      for (var i = 0; i < attempts.length; i++) {
        final attempt = attempts[i];
        if (attempt.settle > Duration.zero) {
          await Future<void>.delayed(attempt.settle);
        }
        RenderCancellationRegistry.throwIfRequested(baseTask.id, ownerTaskId);
        try {
          await encode(attempt.task);
          RenderCancellationRegistry.throwIfRequested(baseTask.id, ownerTaskId);
          return;
        } on RenderEncoderException catch (e) {
          final isLast = i == attempts.length - 1;
          Log.warning(
            '⚠️ Export encoder init failed on attempt ${i + 1}/${attempts.length}'
            '${attempt.reduced ? ' (reduced resolution)' : ''}'
            '${isLast ? '' : '; retrying'}: $e',
            name: _logName,
            category: .video,
          );
          if (isLast) rethrow;
        }
      }
    } finally {
      if (renderGeneration.started) {
        RenderCancellationRegistry.finish(baseTask.id, renderGeneration.token);
      }
    }
  }

  /// The frame `pro_video_editor` composites segments of [resolutions] into,
  /// and so the frame an [ImageLayer]'s pixels are laid out in.
  ///
  /// The first segment's size, replaced by each later one that is wider or
  /// taller; every segment is scaled to fit inside it. Taking the first
  /// segment alone put layers into the wrong frame whenever a larger clip
  /// came after a smaller one, such as a camera clip after a saved classic
  /// Vine in a square video (#9700).
  static Size layerFrameSize(List<Size> resolutions) {
    var frame = resolutions.first;
    for (final resolution in resolutions.skip(1)) {
      if (resolution.width > frame.width || resolution.height > frame.height) {
        frame = resolution;
      }
    }
    return frame;
  }

  /// Builds the [ImageLayer]s composited over the exported video from the
  /// captured overlay layers.
  ///
  /// Each layer is mapped from editor body space ([bodySize]) onto [videoSize],
  /// the frame the layers are composited on, so that the part of the body the
  /// editor shows lands on the [targetAspectRatio] crop the export keeps — see
  /// [ExportLayerMapping]. Its time window is mapped from the editor timeline
  /// onto the output axis via [timelineMap] — so an overlap transition can't
  /// push a layer (or its leave animation) past the real video end. Returns
  /// `null` when there is nothing to overlay.
  ///
  /// Detached clips are skipped: their raster is a single frame of a video, and
  /// [DetachedClipRenderPass.composite] composites the moving picture instead.
  /// A render path that does not run that pass — saving one clip to the
  /// library — therefore leaves them out rather than freezing them into the
  /// file.
  ///
  /// A text layer with word highlights (karaoke captions) or a text reveal
  /// (typewriter, word by word) becomes one frame sequence of its
  /// [ExportedLayer.frames], see [imageLayerSequence]: each lit word and each
  /// reveal step is an image of its own. The sequence carries all of the
  /// layer's animations together with the layer's own time range as
  /// `ImageLayer.animationStartTime` / `animationEndTime`, so they play as
  /// they would on the unsplit layer: a fade in carries on across the first
  /// steps of a reveal and a wiggle does not restart at every word.
  ///
  /// A censor layer (an area hidden behind a blur or pixelation) becomes a
  /// censor [ImageLayer] built from the layer itself, see [censorImageLayer];
  /// it hides whatever is composited before it, in its place in the list.
  /// An audio visualizer is drawn by the export from [audioEnergies], see
  /// [audioVisualizerImageLayer]. A layer [isLeftOutOfFrames] is left out.
  ///
  /// Public because the detached-clip pass builds the layers that go over its
  /// composition with the same geometry, and both have to agree exactly.
  static List<ImageLayer>? buildImageLayers({
    required List<ExportedLayer> capturedLayers,
    required Size? bodySize,
    required Size videoSize,
    required double targetAspectRatio,
    required TransitionTimelineMap timelineMap,
    bool excludeDetachedClips = true,
    Float32List? audioEnergies,
  }) {
    if (capturedLayers.isEmpty || bodySize == null) return null;
    final mapping = ExportLayerMapping(
      bodySize: bodySize,
      frameSize: videoSize,
      targetAspectRatio: targetAspectRatio,
    );
    return [
      for (final item in capturedLayers)
        if ((!excludeDetachedClips ||
                !DetachedClipLayerData.isDetachedClipLayer(item.layer)) &&
            !isLeftOutOfFrames(item.layer))
          ..._imageLayersFor(
            item,
            bodySize: bodySize,
            mapping: mapping,
            timelineMap: timelineMap,
            audioEnergies: audioEnergies,
          ),
    ];
  }

  /// The overlay [item] renders as: one image, or one frame sequence when it
  /// has several frames (see [buildImageLayers]).
  static List<ImageLayer> _imageLayersFor(
    ExportedLayer item, {
    required Size bodySize,
    required ExportLayerMapping mapping,
    required TransitionTimelineMap timelineMap,
    Float32List? audioEnergies,
  }) {
    final layer = item.layer;
    if (AudioVisualizerLayerData.of(layer) case final visualizer?) {
      return [
        audioVisualizerImageLayer(
          item,
          visualizer,
          bodySize: bodySize,
          mapping: mapping,
          timelineMap: timelineMap,
          energies: audioEnergies,
        ),
      ];
    }
    if (layer is PaintLayer && layer.isCensor) {
      return [
        censorImageLayer(
          layer,
          bodySize: bodySize,
          mapping: mapping,
          startTime: timelineMap.editorToOutputOrNull(layer.startTime),
          endTime: timelineMap.editorToOutputOrNull(layer.endTime),
        ),
      ];
    }
    final offset = exportedLayerTopLeft(
      anchor: item.layer.offset,
      bodySize: bodySize,
      logicalSize: item.logicalSize,
      mapping: mapping,
    );
    final size = Size(
      item.logicalSize.width * mapping.scale,
      item.logicalSize.height * mapping.scale,
    );
    final animations = [
      ...item.layer.divineAnimationsForExport(
        bodySize: bodySize,
        logicalSize: item.logicalSize,
        mapping: mapping,
      ),
      // Loops between two keyframes, timed on the output timeline.
      ...item.layer.divineKeyframeEffectsForExport(timelineMap: timelineMap),
    ];
    // Absolute times on the editor's timeline, read through the clock, so
    // every split frame carries the same motion.
    final keyframes = item.layer.divineKeyframesForExport(
      bodySize: bodySize,
      logicalSize: item.logicalSize,
      mapping: mapping,
    );
    final keyframeClock = item.layer.divineKeyframeClockForExport(
      timelineMap: timelineMap,
    );
    final shapeMask = item.divineShapeMaskForExport();
    final frames = item.frames;
    final split = frames.length > 1;
    final parts = [
      for (final frame in frames)
        ImageLayer(
          image: EditorLayerImage.memory(frame.bytes),
          startTime: timelineMap.editorToOutputOrNull(frame.startTime),
          endTime: timelineMap.editorToOutputOrNull(frame.endTime),
          offset: offset,
          size: size,
          animations: animations,
          keyframes: keyframes,
          keyframeClock: keyframeClock,
          shapeMask: shapeMask,
          blendMode: item.layer.exportBlendMode,
          // A layer without a start or end begins or ends with the video, so
          // the sequence counts its animations over the output's range.
          animationStartTime: split
              ? timelineMap.editorToOutput(
                  item.layer.startTime ?? Duration.zero,
                )
              : null,
          animationEndTime: split
              ? timelineMap.editorToOutputOrNull(item.layer.endTime) ??
                    timelineMap.outputDuration
              : null,
        ),
    ];
    return foldImageLayers(item, parts);
  }

  /// Builds the [ColorFilter]s applied to the exported video from the tune
  /// adjustments and filter states.
  ///
  /// Each filter's editor-timeline window is mapped onto the output axis via
  /// [timelineMap] — the same mapping [buildImageLayers] applies — so an
  /// overlap transition can't push a filter (or its leave animation) past the
  /// real video end. A `null` start/end stays un-anchored (spans the whole
  /// video). One [ColorFilter] is emitted per filter matrix.
  /// Highlights, shadows, vibrance and sharpening are left out: their
  /// matrix is the identity, and `adjustVideoEffectsOf` draws them.
  @visibleForTesting
  static List<ColorFilter> buildColorFilters({
    required List<TuneAdjustmentMatrix> tuneAdjustments,
    required List<FilterState> filterStates,
    required TransitionTimelineMap timelineMap,
  }) {
    return [
      for (final tune in tuneAdjustments)
        if (!adjustVideoEffectKinds.contains(tune.tuneKind))
          ColorFilter(
            matrix: tune.matrix,
            startTime: timelineMap.editorToOutputOrNull(tune.startTime),
            endTime: timelineMap.editorToOutputOrNull(tune.endTime),
          ),
      for (final filter in filterStates)
        for (final matrix in filter.matrices)
          ColorFilter(
            matrix: matrix,
            startTime: timelineMap.editorToOutputOrNull(filter.startTime),
            endTime: timelineMap.editorToOutputOrNull(filter.endTime),
          ),
    ];
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Cleanup
  // ─────────────────────────────────────────────────────────────────────────

  /// Best-effort deletes the temporary render files at [paths].
  static Future<void> _cleanupTempFiles(List<String> paths) async {
    for (final path in paths) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          await file.delete();
          Log.debug(
            '🗑️ Deleted temp file: $path',
            name: _logName,
            category: .video,
          );
        }
      } catch (e) {
        Log.warning(
          '⚠️ Failed to delete temp file: $path - $e',
          name: _logName,
          category: .video,
        );
      }
    }
  }

  /// Cancels any in-progress render for [task], then renders to [outputPath].
  static Future<void> cancelAndRender(
    String outputPath,
    VideoRenderData task,
  ) async {
    await renderNativeVideoToFile(
      outputPath,
      task,
      reuseActiveCancellation: true,
    );
  }

  static Future<void> cancelTask(String id) async {
    RenderCancellationRegistry.cancel(id);
    await _cancelNativeTaskOnly(id);
  }

  static Future<void> _cancelNativeTaskOnly(String id) async {
    // Before the platform call: the native cancel runs on the main thread,
    // and a process that never comes back from it still names it.
    final noteReturned = InterruptedRenderMonitor.noteCancelRequested(id);
    try {
      Log.info(
        '⏹️ Cancelling video render',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      await ProVideoEditor.instance.cancel(id);
      Log.info(
        '✅ Video render cancelled',
        name: 'VideoEditorNotifier',
        category: .video,
      );
    } catch (e) {
      // May fail if render already completed or was cancelled - not an error
      Log.debug(
        '⏹️ Cancel video render returned: $e',
        name: 'VideoEditorNotifier',
        category: .video,
      );
    } finally {
      noteReturned();
    }
  }

  /// Cancels any existing native render with [task]'s id and waits until it
  /// has let go of the id (at most
  /// [VideoEditorConstants.renderTaskHandoverTimeout]), tracks this render
  /// instance, then renders to [outputPath].
  ///
  /// Renders sharing an id, such as two exports of the same draft, therefore
  /// reach the plugin one at a time: the newest one renders and an older one
  /// still waiting for the id throws [RenderCanceledException], see
  /// [NativeRenderTaskRegistry.trackExclusively].
  ///
  /// All app-owned `pro_video_editor` render entry points should use this
  /// helper so teardown cancellation has a complete view of native work.
  static Future<String> renderNativeVideoToFile(
    String outputPath,
    VideoRenderData task, {
    // Surface native renderer warnings through ProVideoEditorLogForwarder for
    // #4801 diagnostics while clean renders stay quiet.
    NativeLogLevel? nativeLogLevel = NativeLogLevel.warning,
    bool reuseActiveCancellation = false,
  }) {
    final renderGeneration = reuseActiveCancellation
        ? RenderCancellationRegistry.startIfIdle(task.id)
        : (token: RenderCancellationRegistry.start(task.id), started: true);
    final render = NativeRenderTaskRegistry.trackExclusively(
      task.id,
      cancel: _cancelNativeTaskOnly,
      () => Future.sync(() {
        RenderCancellationRegistry.throwIfRequested(task.id);
        return InterruptedRenderMonitor.track(
          taskId: task.id,
          kind: 'video',
          details: describeVideoRender(task),
          operation: () => ProVideoEditor.instance.renderVideoToFile(
            outputPath,
            task,
            nativeLogLevel: nativeLogLevel,
          ),
        );
      }),
    );
    // Outside the tracked operation, which a render overtaken while it waits
    // for the id never runs: its generation has to end all the same.
    if (!renderGeneration.started) return render;
    return render.whenComplete(
      () => RenderCancellationRegistry.finish(task.id, renderGeneration.token),
    );
  }

  /// Cancels native `pro_video_editor` render tasks started by this app.
  ///
  /// Intended for genuine teardown such as `AppLifecycleState.detached`.
  /// Transient background states must not call this: exports may legitimately
  /// continue while the user briefly switches apps or locks the device.
  static Future<void> cancelActiveNativeTasks() async {
    final taskIds = List<String>.of(NativeRenderTaskRegistry.activeTaskIds);
    if (taskIds.isEmpty) return;

    Log.info(
      '⏹️ Cancelling ${taskIds.length} active video editor task(s)',
      name: _logName,
      category: .video,
    );

    await Future.wait<void>(taskIds.map(cancelTask));
  }
}
