// ABOUTME: Joins the episodes of a series into one video file, with or without
// ABOUTME: the Divine watermark, and saves that file to the device gallery.

import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/temp_render_janitor.dart';
import 'package:openvine/services/video_editor/clip_media_duration.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_file_fetcher.dart';
import 'package:openvine/services/watermark_image_generator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

/// Turns the episodes of a series into one video in the device gallery.
class SeriesVideoSaveService {
  /// Creates a [SeriesVideoSaveService].
  ///
  /// [c2paSigningService] records the episodes as the sources of the joined
  /// video, because rendering strips the manifest each of them carries.
  const SeriesVideoSaveService({
    required VideoFileFetcher videoFiles,
    required GallerySaveService gallerySaveService,
    required C2paSigningService c2paSigningService,
  }) : _videoFiles = videoFiles,
       _gallerySaveService = gallerySaveService,
       _c2paSigningService = c2paSigningService;

  final VideoFileFetcher _videoFiles;
  final GallerySaveService _gallerySaveService;
  final C2paSigningService _c2paSigningService;

  static const _logName = 'SeriesVideoSaveService';

  /// Frame-rate ceiling of the joined video on iOS, where Photos plays an
  /// import above ~60 fps as slow motion. Android needs none.
  static int? get _maxFrameRate =>
      defaultTargetPlatform == TargetPlatform.iOS ? 60 : null;

  /// How much wider than the tallest episode another one may be and still
  /// count as the same shape: encoders round a size to even pixels.
  static const _sameShapeTolerance = 1.02;

  /// Downloads [episodes] and joins them, in the order given, into one video.
  ///
  /// Returns the path of a temporary file, which a later save sweeps. The
  /// joined video carries the Divine watermark with [watermarkText], or none
  /// when that is null. The render runs under [taskId], which [cancel] stops.
  ///
  /// [onDownloaded] reports how many episodes are on disk, and [onJoined] how
  /// far the render is, from 0 to 1.
  ///
  /// Throws:
  ///
  /// * [SeriesEpisodeUnavailableException] when an episode cannot be
  ///   downloaded.
  /// * [SeriesVideoCancelledException] when [isCancelled] answers true between
  ///   two steps, or [cancel] stopped the render.
  /// * [WatermarkGenerationException] when the watermark cannot be drawn.
  /// * The render's own exception when the episodes cannot be joined.
  Future<String> join({
    required List<VideoEvent> episodes,
    required String taskId,
    required void Function(int count) onDownloaded,
    required void Function(double progress) onJoined,
    required bool Function() isCancelled,
    String? watermarkText,
  }) async {
    void throwIfCancelled() {
      if (isCancelled()) throw const SeriesVideoCancelledException();
    }

    Log.info(
      'Joining ${episodes.length} episodes: watermark=${watermarkText != null}',
      name: _logName,
      category: LogCategory.video,
    );
    final files = await downloadSeriesEpisodes(
      episodes,
      videoFiles: _videoFiles,
      onDownloaded: onDownloaded,
      throwIfCancelled: throwIfCancelled,
    );
    throwIfCancelled();

    final segments = <VideoSegment>[];
    final resolutions = <Size>[];
    for (final file in files) {
      final video = EditorVideo.file(file.path);
      final metadata = await ProVideoEditor.instance.getMetadata(video);
      segments.add(
        // Where the sound ends before the picture, the rest of the episode
        // would be a gap before the next one starts.
        VideoSegment(video: video, endTime: commonTrackEnd(metadata)),
      );
      resolutions.add(metadata.resolution);
    }
    final frame = _frameOf(resolutions);
    final isOneShape = resolutions.every(
      (resolution) => resolution.aspectRatio == frame.aspectRatio,
    );
    final imageLayers = watermarkText == null
        ? null
        : [await _watermarkLayer(watermarkText, frame)];

    final tempDir = await getTemporaryDirectory();
    const pattern = TempRenderPatterns.seriesVideo;
    TempRenderJanitor.deleteStaleTempRenders(
      tempDir,
      patterns: const [pattern],
    );
    final outputPath = p.join(
      tempDir.path,
      '${pattern.prefix}${DateTime.now().microsecondsSinceEpoch}'
      '${pattern.extension}',
    );
    // Checked after the last await: a cancel that came before the render is
    // registered has no native task to stop.
    throwIfCancelled();

    await _render(
      outputPath,
      VideoRenderData(
        id: taskId,
        videoSegments: isOneShape ? segments : null,
        // A plain list of segments takes its frame from the episodes, so a
        // square one could set it for a whole portrait series.
        composition: isOneShape ? null : centeredInFrame(segments, frame),
        imageLayers: imageLayers,
        shouldOptimizeForNetworkUse: true,
        maxFrameRate: _maxFrameRate,
      ),
      onJoined: onJoined,
    );
    throwIfCancelled();

    // Best-effort, and does nothing unless every episode carries a manifest.
    await _c2paSigningService.signEditInPlace(
      outputPath: outputPath,
      sources: [for (final file in files) C2paEditSource(path: file.path)],
    );
    throwIfCancelled();
    return outputPath;
  }

  /// Stops the render [join] runs under [taskId]; that [join] then throws a
  /// [SeriesVideoCancelledException].
  Future<void> cancel(String taskId) =>
      VideoEditorRenderService.cancelTask(taskId);

  /// Saves the joined video at [filePath] to the device gallery.
  Future<GallerySaveResult> saveToGallery(String filePath) =>
      _gallerySaveService.saveVideoToGallery(EditorVideo.file(filePath));

  /// The frame the episodes are joined in: the tallest shape among them, so
  /// that a portrait episode fills it, in the largest size that shape has.
  static Size _frameOf(List<Size> resolutions) {
    final tallest = resolutions
        .map((size) => size.aspectRatio)
        .reduce(math.min);
    return resolutions
        .where((size) => size.aspectRatio <= tallest * _sameShapeTolerance)
        .reduce((a, b) => b.width > a.width ? b : a);
  }

  /// The watermark as an image over the whole [frame].
  Future<ImageLayer> _watermarkLayer(String watermarkText, Size frame) async =>
      ImageLayer(
        image: EditorLayerImage.memory(
          await WatermarkImageGenerator.generateWatermark(
            videoWidth: frame.width.round(),
            videoHeight: frame.height.round(),
            watermarkText: watermarkText,
          ),
        ),
      );

  Future<void> _render(
    String outputPath,
    VideoRenderData task, {
    required void Function(double progress) onJoined,
  }) async {
    final progress = ProVideoEditor.instance
        .progressStreamById(task.id)
        .listen((model) => onJoined(model.progress.clamp(0.0, 1.0)));
    try {
      await VideoEditorRenderService.renderWithEncoderFallback(
        baseTask: task,
        encode: (attempt) => VideoEditorRenderService.cancelAndRender(
          outputPath,
          attempt,
          purpose: .joinSeries,
        ),
      );
    } on RenderCanceledException {
      throw const SeriesVideoCancelledException();
    } finally {
      await progress.cancel();
    }
  }
}
