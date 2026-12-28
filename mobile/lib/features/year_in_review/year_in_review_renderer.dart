// ABOUTME: Generates a private, shareable MP4 from a year-in-review story.

import 'dart:io';
import 'dart:ui' show Image, ImageByteFormat, PictureRecorder;
import 'dart:ui' as ui show ColorFilter;

import 'package:divine_camera/divine_camera.dart' show DivineVideoQuality;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show PlatformException, rootBundle;
import 'package:http/http.dart' as http;
import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart' show soundCreditDisplayLine;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart'
    show yearInReviewHighlightLimit;
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/services/video_editor/native_render_task_registry.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/watermark_image_generator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

part 'year_in_review_renderer_artwork.dart';

/// One number card. [value] and [label] are already localized by the caller.
final class YearInReviewRenderStat {
  const YearInReviewRenderStat({required this.value, required this.label});

  final String value;
  final String label;
}

/// An eligible source video with a progressive HTTPS media URL.
final class YearInReviewRenderClip {
  const YearInReviewRenderClip({
    required this.url,
    required this.title,
    this.includeAudio = false,
    this.stats = const [],
    this.soundCredits = const [],
    this.audioSources = const {},
    this.bundledSoundId,
    this.soundEventId,
  });

  final Uri url;
  final String title;

  /// The manifest id of the app sound this clip references, if any, so its
  /// credit can be added before rendering.
  final String? bundledSoundId;

  /// A legacy sound event whose human credit may need resolving.
  final String? soundEventId;

  /// This clip with [soundCredits] replaced.
  YearInReviewRenderClip withSoundCredits(List<String> soundCredits) =>
      _copyWith(soundCredits: List.unmodifiable(soundCredits));

  /// This clip with [audioSources] replaced.
  YearInReviewRenderClip withAudioSources(Set<String> audioSources) =>
      _copyWith(audioSources: Set.unmodifiable(audioSources));

  /// This clip without its audio, and without credits for a sound no one hears.
  YearInReviewRenderClip silenced() => _copyWith(
    includeAudio: false,
    soundCredits: const [],
    audioSources: const {},
  );

  YearInReviewRenderClip _copyWith({
    bool? includeAudio,
    List<String>? soundCredits,
    Set<String>? audioSources,
  }) => YearInReviewRenderClip(
    url: url,
    title: title,
    includeAudio: includeAudio ?? this.includeAudio,
    stats: stats,
    soundCredits: soundCredits ?? this.soundCredits,
    audioSources: audioSources ?? this.audioSources,
    bundledSoundId: bundledSoundId,
    soundEventId: soundEventId,
  );

  /// Localized per-video metrics, ordered by importance.
  final List<YearInReviewRenderStat> stats;

  /// Source attribution preserved when this clip's audio is retained. Human
  /// credits appear in the video, and publishing also keeps protocol links.
  final List<String> soundCredits;

  /// Addresses of the videos this clip's audio comes from: its own, and the
  /// source video of a sound it reuses. A takedown of any of them silences it.
  final Set<String> audioSources;

  /// Keeps this source video's audio in the composition.
  final bool includeAudio;
}

/// A story and its highlights in their intended playback order.
final class YearInReviewRenderRequest {
  const YearInReviewRenderRequest({
    required this.title,
    required this.endTitle,
    required this.creatorName,
    required this.creatorIdentifier,
    required this.stats,
    required this.clips,
    this.rankingLabel,
    this.periodLabel,
    this.clipsUnavailableLabel,
    this.onOmittedClips,
    this.textDirection = TextDirection.ltr,
  });

  final String title;
  final String endTitle;
  final String creatorName;

  /// Human identifier for the cover, or empty when none can be shown.
  final String creatorIdentifier;
  final String? rankingLabel;
  final List<YearInReviewRenderStat> stats;
  final List<YearInReviewRenderClip> clips;
  final String? periodLabel;
  final String? clipsUnavailableLabel;

  /// Called with the number of unavailable highlights after a successful export.
  final void Function(int)? onOmittedClips;

  final TextDirection textDirection;

  /// This request with [clips] replaced.
  YearInReviewRenderRequest withClips(List<YearInReviewRenderClip> clips) =>
      YearInReviewRenderRequest(
        title: title,
        endTitle: endTitle,
        creatorName: creatorName,
        creatorIdentifier: creatorIdentifier,
        stats: stats,
        clips: clips,
        rankingLabel: rankingLabel,
        periodLabel: periodLabel,
        clipsUnavailableLabel: clipsUnavailableLabel,
        onOmittedClips: onOmittedClips,
        textDirection: textDirection,
      );
}

enum YearInReviewRenderFailure { invalidRequest, unsupported, source, encode }

/// A finished recap and the sound credits of the clips it actually contains.
final class YearInReviewRender {
  const YearInReviewRender({
    required this.file,
    this.soundCredits = const [],
    this.audioSources = const {},
  });

  final File file;

  /// Deduplicated credit lines of every retained clip that kept its audio.
  /// A clip the renderer had to leave out contributes nothing.
  final List<String> soundCredits;

  /// Addresses of the videos whose audio can be heard in [file].
  final Set<String> audioSources;
}

/// A source, device, or rendering failure that can be shown in the export UI.
final class YearInReviewRenderException implements Exception {
  const YearInReviewRenderException(this.reason);

  final YearInReviewRenderFailure reason;

  @override
  String toString() => 'YearInReviewRenderException(${reason.name})';
}

const DivineVideoQuality _quality = .hd;
const _canvasSize = Size(720, 1280);
const _logName = 'YearInReviewRenderer';

/// Encodes localized stat cards followed by the creator's ranked clips.
///
/// Footage is fitted onto a 9:16 canvas without cropping. A highlight plays
/// once, up to the same seven-second bound as the ordinary short-video feed.
final class YearInReviewRenderer {
  YearInReviewRenderer({
    Future<Directory> Function()? temporaryDirectory,
    CancellableDownloader Function()? createDownloader,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _createDownloader = createDownloader ?? _newDownloader;

  static bool get isSupported =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        .android || .iOS || .macOS => true,
        _ => false,
      };

  static const titleDuration = Duration(seconds: 3);
  static const statDuration = Duration(seconds: 3);
  static const endDuration = Duration(seconds: 4);
  static const int maxClips = yearInReviewHighlightLimit;

  // The Way It Is by Zane Little Music (CC0).
  // https://opengameart.org/content/the-way-it-is
  // The 92-second excerpt outlasts the longest cards-only recap.
  static const _soundtrackAsset = 'assets/recap/the-way-it-is.mp3';
  static const _maxStats = 4;
  static const int _maxDownloadBytes = 64 * 1024 * 1024;
  static const _downloadTimeout = Duration(minutes: 1);

  final Future<Directory> Function() _temporaryDirectory;
  final CancellableDownloader Function() _createDownloader;
  _RecapRenderTask? _active;

  static CancellableDownloader _newDownloader() =>
      HttpCancellableDownloader(http.Client());

  /// Builds the MP4 and returns it, as a private cache file owned by the
  /// caller, with the sound credits of the clips it contains.
  ///
  /// Throws [YearInReviewRenderException] on a failed export and
  /// [RenderCanceledException] when [cancel] interrupts it.
  Future<YearInReviewRender> render(YearInReviewRenderRequest request) async {
    if (!isSupported) {
      throw const YearInReviewRenderException(.unsupported);
    }
    if (_active != null ||
        request.stats.length > _maxStats ||
        request.clips.length > maxClips) {
      throw const YearInReviewRenderException(.invalidRequest);
    }

    // The caller can discard its preview while export is running.
    final clips = List<YearInReviewRenderClip>.of(request.clips);
    final stats = List<YearInReviewRenderStat>.of(request.stats);
    final task = _active = _RecapRenderTask();
    Directory? working;
    File? completed;
    try {
      final root = await _temporaryDirectory();
      working = await root.createTemp('divine_year_in_review_');
      final stem = p.basename(working.path);
      final sources = await _fetchSources(task, working, clips);
      if (sources.isEmpty && stats.isEmpty) {
        throw const YearInReviewRenderException(.source);
      }
      final wordmark = await WatermarkImageGenerator.loadWordmarkImage();
      final VideoRenderData composition;
      try {
        composition = await _buildStory(
          task: task,
          working: working,
          stem: stem,
          request: request,
          stats: stats,
          sources: sources,
          omittedClips: sources.length != clips.length,
          artwork: _RecapArtwork(request, wordmark),
        );
      } finally {
        wordmark.dispose();
      }
      final output = File(p.join(working.path, 'recap.mp4'));
      await task.runNative(composition.id, () async {
        await VideoEditorRenderService.renderWithEncoderFallback(
          baseTask: composition,
          encode: (attempt) => VideoEditorRenderService.cancelAndRender(
            output.path,
            attempt,
            purpose: .yearInReview,
          ),
        );
      });
      if (!output.existsSync() || await output.length() == 0) {
        throw const YearInReviewRenderException(.encode);
      }
      task.throwIfCancelled();
      completed = await output.rename(p.join(root.path, '$stem.mp4'));
      await _deleteTemporary(working);
      working = null;
      task.throwIfCancelled();
      final omitted = clips.length - sources.length;
      if (omitted > 0) request.onOmittedClips?.call(omitted);
      return YearInReviewRender(
        file: completed,
        soundCredits: List.unmodifiable({
          for (final source in sources)
            if (source.clip.includeAudio) ...source.clip.soundCredits,
        }),
        audioSources: Set.unmodifiable({
          for (final source in sources)
            if (source.clip.includeAudio) ...source.clip.audioSources,
        }),
      );
    } on Object catch (error, stackTrace) {
      if (completed != null) await _deleteTemporary(completed);
      task.throwIfCancelled();
      if (error is YearInReviewRenderException ||
          error is RenderCanceledException) {
        rethrow;
      }
      Log.warning(
        'Recap video export failed',
        name: _logName,
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      throw const YearInReviewRenderException(.encode);
    } finally {
      if (working != null) await _deleteTemporary(working);
      _active = null;
    }
  }

  /// Cancels the active source fetch or native encode, when present.
  Future<void> cancel() async => _active?.cancel();

  Future<List<_RecapClip>> _fetchSources(
    _RecapRenderTask task,
    Directory working,
    List<YearInReviewRenderClip> clips,
  ) async {
    final downloader = _createDownloader();
    try {
      final sources = <_RecapClip>[];
      for (final (index, clip) in clips.indexed) {
        task.throwIfCancelled();
        final source = await _fetchSource(
          task: task,
          downloader: downloader,
          clip: clip,
          target: File(p.join(working.path, 'source_$index.mp4')),
        );
        task.throwIfCancelled();
        if (source != null) sources.add(source);
      }
      return sources;
    } finally {
      await downloader.close();
    }
  }

  Future<_RecapClip?> _fetchSource({
    required _RecapRenderTask task,
    required CancellableDownloader downloader,
    required YearInReviewRenderClip clip,
    required File target,
  }) async {
    if (clip.url.scheme != 'https' || clip.url.host.isEmpty) {
      return _leaveOut(clip, 'it has no HTTPS source');
    }

    final download = downloader.download(
      url: clip.url.toString(),
      targetFile: target,
    );
    task.download = download;
    String? cutOff;
    final progress = download.progressBytes.listen((bytes) {
      if (bytes > _maxDownloadBytes) {
        cutOff = 'its download passed the size limit';
        download.cancel();
      }
    });
    final CancellableDownloadResult result;
    try {
      result = await download.result.timeout(
        _downloadTimeout,
        onTimeout: () {
          cutOff = 'its download timed out';
          download.cancel();
          return download.result;
        },
      );
    } finally {
      task.download = null;
      await progress.cancel();
    }
    task.throwIfCancelled();
    final file = result.file;
    final status = result.statusCode;
    if (cutOff case final reason?) return _leaveOut(clip, reason);
    if (status != null && status != HttpStatus.ok) {
      return _leaveOut(clip, 'its download returned HTTP $status');
    }
    // The downloader also returns null when a local write or the transport
    // fails without a response. Keep those failures visible to the caller.
    if (file == null) throw const YearInReviewRenderException(.source);

    final size = await file.length();
    final video = EditorVideo.file(file);
    final metadata = size == 0 || size > _maxDownloadBytes
        ? null
        : await _readMetadata(video);
    if (metadata == null) {
      await _deleteTemporary(file);
      return _leaveOut(clip, 'its video could not be read');
    }
    final duration = metadata.duration;
    const limit = AppConstants.maxFeedPlaybackDuration;
    return (
      video: video,
      clip: clip,
      resolution: metadata.resolution,
      duration: duration <= limit ? duration : limit,
    );
  }

  Future<VideoRenderData> _buildStory({
    required _RecapRenderTask task,
    required Directory working,
    required String stem,
    required YearInReviewRenderRequest request,
    required List<YearInReviewRenderStat> stats,
    required List<_RecapClip> sources,
    required bool omittedClips,
    required _RecapArtwork artwork,
  }) async {
    task.throwIfCancelled();
    final intro = await _encodeCards(
      task,
      id: '$stem-intro',
      output: File(p.join(working.path, 'intro.mp4')),
      frames: [
        StopMotionFrame(
          image: await artwork.cover(
            request.title,
            ranking: sources.isEmpty || omittedClips
                ? null
                : request.rankingLabel,
            notice: omittedClips ? request.clipsUnavailableLabel : null,
            footer: request.periodLabel,
          ),
          duration: titleDuration,
        ),
        for (final (index, stat) in stats.indexed)
          StopMotionFrame(
            image: await artwork.stat(stat, index),
            duration: statDuration,
          ),
      ],
    );
    final outro = await _encodeCards(
      task,
      id: '$stem-outro',
      output: File(p.join(working.path, 'outro.mp4')),
      frames: [
        StopMotionFrame(
          image: await artwork.cover(request.endTitle),
          duration: endDuration,
        ),
      ],
    );
    final segments = <VideoSegment>[
      VideoSegment(video: intro.video, endTime: intro.duration, volume: 0),
    ];
    final backdrops = <VideoSegment>[];
    final overlays = <ImageLayer>[];
    var position = intro.duration;
    for (final source in sources) {
      task.throwIfCancelled();
      final segment = VideoSegment(
        video: source.video,
        endTime: source.duration,
        timelineStart: position,
        volume: source.clip.includeAudio ? 1 : 0,
      );
      segments.add(segment);
      final end = position + source.duration;
      final fitted = applyBoxFit(
        BoxFit.contain,
        source.resolution,
        _canvasSize,
      ).destination;
      if (fitted != _canvasSize) {
        backdrops.add(segment.copyWith(volume: 0));
        overlays.add(
          ImageLayer(
            image: await artwork.backdropMask(fitted),
            startTime: position,
            endTime: end,
            censor: const LayerCensor.blur(sigma: 28),
          ),
        );
      }

      overlays.addAll(
        await artwork.footer(source.clip, start: position, end: end),
      );
      position = end;
    }
    segments.add(
      VideoSegment(
        video: outro.video,
        endTime: outro.duration,
        timelineStart: position,
        volume: 0,
      ),
    );

    final soundtrack = await rootBundle.load(_soundtrackAsset);
    final music = await File(p.join(working.path, 'soundtrack.mp3'))
        .writeAsBytes(
          soundtrack.buffer.asUint8List(
            soundtrack.offsetInBytes,
            soundtrack.lengthInBytes,
          ),
        );
    task.throwIfCancelled();
    final endTime = position + outro.duration;

    return VideoRenderData(
      id: '$stem-video',
      composition: VideoComposition(
        layers: [
          if (backdrops.isNotEmpty)
            VideoLayer(
              clips: backdrops,
              transform: const SegmentTransform(size: _canvasSize),
              opacity: 0.55,
            ),
          VideoLayer(
            clips: segments,
            transform: const SegmentTransform(
              size: _canvasSize,
              fit: SegmentFit.contain,
            ),
          ),
        ],
        canvasSize: _canvasSize,
        backgroundColor: VineTheme.primaryDarkGreen,
      ),
      imageLayers: overlays,
      // Keep the canvas stable even when native rendering opens a larger source.
      transform: const ExportTransform(scaleX: 1, scaleY: 1),
      qualityConfig: VideoQualityConfig.custom(
        bitrate: _quality.bitrate,
        resolution: _canvasSize,
      ),
      constantFrameRate: VideoEditorConstants.editorFps,
      endTime: endTime,
      shouldOptimizeForNetworkUse: true,
      audioTracks: [
        VideoAudioTrack(
          path: music.path,
          startTime: Duration.zero,
          // The score ends as the first highlight starts and stays off
          // through the outro; a cards-only recap keeps it to the end.
          endTime: sources.isEmpty ? endTime : intro.duration,
          fadeInDuration: const Duration(milliseconds: 250),
          fadeOutDuration: sources.isEmpty
              ? const Duration(milliseconds: 1600)
              : const Duration(milliseconds: 750),
        ),
      ],
    );
  }

  Future<({EditorVideo video, Duration duration})> _encodeCards(
    _RecapRenderTask task, {
    required String id,
    required File output,
    required List<StopMotionFrame> frames,
  }) async {
    final data = StopMotionRenderData(
      id: id,
      frames: frames,
      frameRate: VideoEditorConstants.editorFps.toDouble(),
      resolution: _canvasSize,
      fit: StopMotionFit.cover,
    );
    final path = await task.runNative(
      id,
      () => NativeRenderTaskRegistry.track(
        id,
        () => InterruptedRenderMonitor.track(
          taskId: id,
          kind: 'year_in_review_cards',
          details: describeStopMotionRender(data),
          operation: () => ProVideoEditor.instance.renderStopMotionToFile(
            output.path,
            data,
            nativeLogLevel: NativeLogLevel.warning,
          ),
        ),
      ),
    );
    final video = EditorVideo.file(path);
    final metadata = await _readMetadata(video);
    if (metadata == null) throw const YearInReviewRenderException(.encode);
    return (video: video, duration: metadata.duration);
  }

  static _RecapClip? _leaveOut(YearInReviewRenderClip clip, String reason) {
    Log.warning(
      'Recap highlight ${clip.title} was left out: $reason',
      name: _logName,
      category: .video,
    );
    return null;
  }

  static Future<VideoMetadata?> _readMetadata(EditorVideo video) async {
    try {
      final metadata = await ProVideoEditor.instance.getMetadata(video);
      if (metadata.duration > Duration.zero && !metadata.resolution.isEmpty) {
        return metadata;
      }
    } on PlatformException catch (error) {
      if (error.code != 'METADATA_ERROR') rethrow;
      Log.warning(
        'Recap media has unreadable video metadata',
        name: _logName,
        category: .video,
      );
    }
    return null;
  }

  static Future<void> _deleteTemporary(FileSystemEntity entity) async {
    try {
      await entity.delete(recursive: true);
    } on FileSystemException catch (error) {
      Log.warning(
        'Could not clean up recap media',
        name: _logName,
        category: .video,
        error: error,
      );
    }
  }
}

typedef _RecapClip = ({
  EditorVideo video,
  YearInReviewRenderClip clip,
  Size resolution,
  Duration duration,
});

final class _RecapRenderTask {
  CancellableDownload? download;
  String? _nativeTask;
  bool _cancelled = false;

  Future<void> cancel() async {
    if (_cancelled) return;
    _cancelled = true;
    download?.cancel();
    if (_nativeTask case final id?) {
      await VideoEditorRenderService.cancelTask(id);
    }
  }

  void throwIfCancelled() {
    if (_cancelled) throw const RenderCanceledException();
  }

  Future<T> runNative<T>(String id, Future<T> Function() operation) async {
    throwIfCancelled();
    _nativeTask = id;
    try {
      final result = await operation();
      throwIfCancelled();
      return result;
    } finally {
      _nativeTask = null;
    }
  }
}
