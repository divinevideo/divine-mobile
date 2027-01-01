// ABOUTME: Turns a creator's published series into a draft that holds every
// ABOUTME: episode as a clip, so the editor opens it as one video.

import 'dart:io';

import 'package:models/models.dart' as models;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/aspect_ratio_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/series_video_edit.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/video_editor/clip_media_duration.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_file_fetcher.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

/// Makes and discards the drafts a published series is edited in.
class SeriesVideoEditService {
  /// Creates a [SeriesVideoEditService] that keeps its drafts in [drafts].
  ///
  /// [c2paSigningService] records an episode as the source of its copy when
  /// the copy had to be rendered, which strips the manifest it carries.
  const SeriesVideoEditService({
    required VideoFileFetcher videoFiles,
    required DraftStorageService drafts,
    required C2paSigningService c2paSigningService,
  }) : _videoFiles = videoFiles,
       _drafts = drafts,
       _c2paSigningService = c2paSigningService;

  final VideoFileFetcher _videoFiles;
  final DraftStorageService _drafts;
  final C2paSigningService _c2paSigningService;

  static const _logName = 'SeriesVideoEditService';

  /// How wide for its height every episode has to be for a square video.
  static const _squareMinAspectRatio = 0.9;

  /// How far an episode's shape may be off the video's and still count as the
  /// same: encoders round a size to even pixels.
  static const _sameShapeTolerance = 0.02;

  /// Saves a draft that holds [episodes], in the order given, as its clips.
  ///
  /// Returns the id of the draft, which is named [title] and starts with a
  /// watermark naming the creator with [watermarkText]. The editor crops a
  /// clip to the shape of the video, so an episode of another shape is first
  /// rendered whole into the middle of it, under [taskId], which [cancel]
  /// stops.
  ///
  /// [onDownloaded] reports how many episodes are on disk, and [onPrepared]
  /// how many of them are ready as clips.
  ///
  /// Nothing is left behind when it throws:
  ///
  /// * [SeriesEpisodeUnavailableException] when an episode cannot be
  ///   downloaded.
  /// * [SeriesVideoCancelledException] when [isCancelled] answers true between
  ///   two steps, or [cancel] stopped a render.
  /// * Whatever reading, copying or rendering an episode, or saving the draft,
  ///   fails with.
  Future<String> createDraft({
    required List<models.VideoEvent> episodes,
    required String title,
    required String watermarkText,
    required String taskId,
    required void Function(int count) onDownloaded,
    required void Function(int count) onPrepared,
    required bool Function() isCancelled,
  }) async {
    void throwIfCancelled() {
      if (isCancelled()) throw const SeriesVideoCancelledException();
    }

    Log.info(
      'Preparing ${episodes.length} episodes for the editor',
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

    final media = <VideoMetadata>[
      for (final file in files)
        await ProVideoEditor.instance.getMetadata(EditorVideo.file(file.path)),
    ];
    final shape =
        media.every(
          (metadata) =>
              metadata.resolution.aspectRatio >= _squareMinAspectRatio,
        )
        ? models.AspectRatio.square
        : models.AspectRatio.vertical;

    final written = <String>[];
    try {
      final now = DateTime.now();
      final documentsPath = await getDocumentsPath();
      final clips = <DivineVideoClip>[];
      for (final (index, episode) in episodes.indexed) {
        throwIfCancelled();
        clips.add(
          await _clipOf(
            episode,
            source: files[index],
            metadata: media[index],
            shape: shape,
            id: 'series_episode_${now.microsecondsSinceEpoch}_$index',
            documentsPath: documentsPath,
            importedAt: now,
            taskId: taskId,
            written: written,
          ),
        );
        onPrepared(clips.length);
      }
      throwIfCancelled();

      final length = clips.fold(
        Duration.zero,
        (total, clip) => total + clip.duration,
      );
      final draft = DivineVideoDraft.create(
        id: 'draft_${now.microsecondsSinceEpoch}',
        clips: clips,
        title: title,
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        // The episodes are out already: the draft never leaves the phone.
        localOnly: true,
        maxOutputDuration:
            length + VideoEditorConstants.seriesVideoEditHeadroom,
        seriesVideoEdit: SeriesVideoEdit(watermarkText: watermarkText),
      );
      await _drafts.saveDraft(draft);
      return draft.id;
    } on Object catch (error) {
      await _deleteAll(written);
      if (error is RenderCanceledException) {
        throw const SeriesVideoCancelledException();
      }
      rethrow;
    }
  }

  /// Stops the render [createDraft] runs under [taskId]; that [createDraft]
  /// then throws a [SeriesVideoCancelledException].
  Future<void> cancel(String taskId) =>
      VideoEditorRenderService.cancelTask(taskId);

  /// Deletes the draft [draftId] when the creator closed the editor without
  /// changing or making a video of it, so looking at a series leaves no draft.
  Future<void> discardIfUntouched(String draftId) async {
    final draft = await _drafts.getDraftById(draftId);
    if (draft == null ||
        draft.hasEditorStateEdits ||
        draft.finalRenderedClip != null) {
      return;
    }
    Log.info(
      'Discarding the untouched series draft $draftId',
      name: _logName,
      category: LogCategory.video,
    );
    await _drafts.deleteDraft(draftId);
  }

  /// [episode] as a clip that owns its files, each added to [written].
  Future<DivineVideoClip> _clipOf(
    models.VideoEvent episode, {
    required File source,
    required VideoMetadata metadata,
    required models.AspectRatio shape,
    required String id,
    required String documentsPath,
    required DateTime importedAt,
    required String taskId,
    required List<String> written,
  }) async {
    final aspectRatio = metadata.resolution.aspectRatio;
    final hasShape =
        (aspectRatio / shape.value - 1).abs() <= _sameShapeTolerance;
    final extension = p.extension(source.path);
    final path = p.join(
      documentsPath,
      '$id${hasShape && extension.isNotEmpty ? extension : '.mp4'}',
    );
    written.add(path);
    if (hasShape) {
      // The media cache may drop its file while the draft is still there.
      await source.copy(path);
    } else {
      await _renderCentered(source, path, shape: shape, taskId: taskId);
    }

    // Where the sound ends before the picture, the rest of the episode would
    // be a gap before the next one starts.
    final duration = commonTrackEnd(metadata) ?? metadata.duration;
    final thumbnail = await VideoThumbnailService.extractThumbnail(
      videoPath: path,
    );
    if (thumbnail != null) written.add(thumbnail.path);
    final lastFrame = await VideoThumbnailService.extractLastFrame(
      videoPath: path,
      videoDuration: duration,
    );
    if (lastFrame != null) written.add(lastFrame);

    return DivineVideoClip(
      id: id,
      video: EditorVideo.file(path),
      duration: duration,
      recordedAt: importedAt,
      thumbnailPath: thumbnail?.path,
      thumbnailTimestamp: thumbnail?.timestamp,
      originalAspectRatio: hasShape ? aspectRatio : shape.value,
      targetAspectRatio: shape,
      ghostFramePath: lastFrame,
      // Not checked for a camera proof: that is asked for when a clip goes
      // from the library into a post, and saving one there asks for it then.
      importedSource: true,
      sourceAuthorPubkey: episode.pubkey,
      sourceEventId: episode.id,
      sourceAddressableId: episode.addressableId,
      sourceRelayHint: episode.sourceRelay,
    );
  }

  Future<void> _renderCentered(
    File source,
    String outputPath, {
    required models.AspectRatio shape,
    required String taskId,
  }) async {
    await VideoEditorRenderService.renderWithEncoderFallback(
      baseTask: VideoRenderData(
        id: taskId,
        composition: centeredInFrame(
          [VideoSegment(video: EditorVideo.file(source.path))],
          VideoEditorConstants.quality.resolutionForAspectRatio(shape),
        ),
      ),
      encode: (attempt) => VideoEditorRenderService.cancelAndRender(
        outputPath,
        attempt,
        purpose: .normalizeClip,
      ),
    );
    // Best-effort, and does nothing unless the episode carries a manifest.
    await _c2paSigningService.signEditInPlace(
      outputPath: outputPath,
      sources: [C2paEditSource(path: source.path)],
    );
  }

  static Future<void> _deleteAll(List<String> paths) async {
    for (final path in paths) {
      try {
        final file = File(path);
        if (file.existsSync()) await file.delete();
      } on FileSystemException {
        // Best effort: the library's orphan sweep reclaims what is left.
      }
    }
  }
}
