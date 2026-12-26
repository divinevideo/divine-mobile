// ABOUTME: Service for extracting thumbnails from video files
// ABOUTME: Generates preview frames for video posts to include in NIP-71 events

import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:openvine/config/bug_report_config.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

/// Service for extracting thumbnail images from video files
class VideoThumbnailService {
  /// Crash reporting for this static utility.
  ///
  /// [VideoThumbnailService] has no instances, so there is no constructor to inject through.
  /// Bootstrap assigns this once from `crashReportingServiceProvider`; tests
  /// assign a recording fake. This is a deliberately-confined residual of the
  /// #4743 conversion — every instantiable service takes a [CrashReporter]
  /// through its constructor instead.
  static CrashReporter crashReporter = const SilentCrashReporter();

  /// Numbers the frames this process writes, as two can be written in the
  /// same millisecond, and one must not replace or delete the other's.
  static int _framesWritten = 0;

  static const int _thumbnailQuality = 75;
  static const Size _thumbnailSize = Size.square(640);

  static ProVideoEditor get _proVideoEditor => ProVideoEditor.instance;

  /// Serial queue for strip thumbnail extraction.
  ///
  /// One clip's requested decode pass runs at a time, in request order.
  /// Cancellation is dispatched before the next pass starts, although native
  /// decoder teardown may overlap briefly after the plugin returns.
  static Future<void> _stripQueue = Future<void>.value();

  /// Resets the strip serial queue between tests.
  ///
  /// A widget test that tears down while a strip extraction is awaiting the
  /// queue strands a forever-pending future in that test's dead FakeAsync
  /// zone; the next test would inherit it and deadlock before its first
  /// frame.
  ///
  /// Call this from inside the `testWidgets` body, not from `setUp`: the
  /// replacement future must be created in the test's FakeAsync zone or its
  /// completion lands on the real event loop, which a widget test never
  /// reaches until it ends.
  @visibleForTesting
  static void resetStripQueueForTesting() {
    _stripQueue = Future<void>.value();
  }

  /// Waits for the strip queue and takes it. The returned function hands it
  /// on; calling it more than once is harmless.
  static Future<void Function()> _acquireStripQueue() async {
    final previous = _stripQueue;
    final release = Completer<void>();
    _stripQueue = release.future;
    await previous;
    return () {
      if (!release.isCompleted) release.complete();
    };
  }

  /// Extract a thumbnail from a video file at a specific timestamp
  ///
  /// [videoPath] - Path to the video file
  /// [targetTimestamp] - Timestamp to extract thumbnail from (default: 210ms)
  /// [quality] - JPEG quality (1-100, default: 75)
  ///
  /// Returns a [ThumbnailFileResult] with the path and actual timestamp used
  static Future<ThumbnailFileResult?> extractThumbnail({
    required String videoPath,
    // Extract frame at 210ms by default
    Duration targetTimestamp = VideoEditorConstants.defaultThumbnailExtractTime,
    int quality = _thumbnailQuality,
  }) async {
    try {
      Log.debug(
        'Extracting thumbnail from video: $videoPath',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
      Log.debug(
        '⏱️ Timestamp: ${targetTimestamp.inMilliseconds}ms',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );

      // Verify video file exists
      final videoFile = File(videoPath);
      if (!videoFile.existsSync()) {
        Log.error(
          'Video file not found: $videoPath',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        return null;
      }

      final destPath =
          '${(await getApplicationDocumentsDirectory()).path}/'
          'thumbnail_${DateTime.now().millisecondsSinceEpoch}_'
          '${_framesWritten++}.jpg';

      try {
        Log.debug(
          'Trying pro_video_editor plugin',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );

        // The pro_video_editor returns thumbnails only as in-memory Uint8List
        // and does not write files to disk.
        // Therefore, we persist the thumbnails to disk here.
        final thumbnailResult = await extractThumbnailBytes(
          videoPath: videoPath,
          timestamp: targetTimestamp,
          quality: quality,
        );

        if (thumbnailResult == null) {
          throw Exception('Failed to extract thumbnail bytes from video');
        }
        final thumbnailFile = File(destPath);
        await thumbnailFile.writeAsBytes(thumbnailResult.bytes);

        final thumbnailSize = await thumbnailFile.length();
        Log.info(
          'Thumbnail generated with pro_video_editor:',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        Log.debug(
          '  📸 Path: $destPath',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        Log.debug(
          '  📦 Size: ${(thumbnailSize / 1024).toStringAsFixed(2)}KB',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        return ThumbnailFileResult(
          path: destPath,
          timestamp: thumbnailResult.timestamp,
        );
      } catch (e) {
        Log.error(
          'Failed to generate thumbnail: ${_ThumbnailFailure(e, videoPath)}',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        return null;
      }
    } catch (e, stackTrace) {
      Log.error(
        'Thumbnail extraction error: ${_ThumbnailFailure(e, videoPath)}',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
      Log.verbose(
        '📱 Stack trace: $stackTrace',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Extract thumbnail as bytes (for direct upload without file)
  ///
  /// Includes automatic retry logic with delays to handle "cannot open" errors
  /// that occur when the video file is still being written or locked:
  /// 1. First attempt at the specified timestamp
  /// 2. If failed: Wait 100ms, then retry at the same timestamp
  /// 3. If failed again: Wait 200ms, then attempt at 50ms (fallback position)
  /// 4. If failed again: Wait 300ms, then attempt at video duration / 2
  ///
  /// Returns a [ThumbnailResult] containing the bytes and actual timestamp used.
  static Future<ThumbnailResult?> extractThumbnailBytes({
    required String videoPath,
    Duration timestamp = VideoEditorConstants.defaultThumbnailExtractTime,
    int quality = _thumbnailQuality,
  }) async {
    // Build list of retry attempts with increasing delays and fallback timestamps
    final attempts = <_ThumbnailAttempt>[
      _ThumbnailAttempt(timestamp: timestamp, delay: .zero),
      _ThumbnailAttempt(
        timestamp: timestamp,
        delay: const Duration(milliseconds: 100),
      ),
      const _ThumbnailAttempt(
        timestamp: Duration(milliseconds: 50),
        delay: Duration(milliseconds: 200),
      ),
      const _ThumbnailAttempt(
        timestamp: null, // Will use video duration / 2
        delay: Duration(milliseconds: 300),
        logToCrashlytics: true,
      ),
    ];

    return _extractWithRetry(
      videoPath: videoPath,
      quality: quality,
      attempts: attempts,
    );
  }

  /// Extracts the frame at [position] as JPEG bytes, for an overlay that has
  /// to show that moment of the video and no other.
  ///
  /// Unlike [extractThumbnailBytes] it never falls back to the middle of the
  /// video, which would be the wrong frame to line a shot up against. It
  /// retries [position] once, for a file that is still being closed, and then
  /// tries 50 ms later, since some files have no decodable frame at their very
  /// start.
  static Future<ThumbnailResult?> extractFrameBytesAt({
    required String videoPath,
    required Duration position,
    int quality = _thumbnailQuality,
  }) {
    return _extractWithRetry(
      videoPath: videoPath,
      quality: quality,
      attempts: [
        _ThumbnailAttempt(timestamp: position, delay: .zero),
        _ThumbnailAttempt(
          timestamp: position,
          delay: const Duration(milliseconds: 100),
        ),
        _ThumbnailAttempt(
          timestamp: position + const Duration(milliseconds: 50),
          delay: const Duration(milliseconds: 200),
          logToCrashlytics: true,
        ),
      ],
    );
  }

  /// Recursively attempts thumbnail extraction with the given list of attempts.
  static Future<ThumbnailResult?> _extractWithRetry({
    required String videoPath,
    required int quality,
    required List<_ThumbnailAttempt> attempts,
  }) async {
    if (attempts.isEmpty) return null;

    final attempt = attempts.first;
    final remainingAttempts = attempts.sublist(1);
    final isLastAttempt = remainingAttempts.isEmpty;

    // Apply delay before this attempt (except for first attempt)
    if (attempt.delay > Duration.zero) {
      await Future<void>.delayed(attempt.delay);
    }

    // Resolve timestamp (null means use video duration / 2)
    Duration timestamp;
    if (attempt.timestamp != null) {
      timestamp = attempt.timestamp!;
    } else {
      try {
        final metadata = await _proVideoEditor.getMetadata(
          EditorVideo.file(videoPath),
        );
        timestamp = Duration(
          milliseconds: metadata.duration.inMilliseconds ~/ 2,
        );
      } catch (e) {
        Log.error(
          'Failed to get video metadata for middle timestamp: '
          '${_ThumbnailFailure(e, videoPath)}',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        // Skip to next attempt if we can't get metadata
        return _extractWithRetry(
          videoPath: videoPath,
          quality: quality,
          attempts: remainingAttempts,
        );
      }
    }

    if (attempt.delay > Duration.zero) {
      Log.debug(
        'Retrying thumbnail extraction at timestamp: '
        '${timestamp.inMilliseconds}ms',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
    }

    final bytes = await _extractThumbnailBytesInternal(
      videoPath: videoPath,
      timestamp: timestamp,
      quality: quality,
      logToCrashlytics: attempt.logToCrashlytics && isLastAttempt,
    );

    if (bytes != null) {
      return ThumbnailResult(bytes: bytes, timestamp: timestamp);
    }

    // Recurse to next attempt
    return _extractWithRetry(
      videoPath: videoPath,
      quality: quality,
      attempts: remainingAttempts,
    );
  }

  /// Internal method for extracting thumbnail bytes without retry logic.
  static Future<Uint8List?> _extractThumbnailBytesInternal({
    required String videoPath,
    required Duration timestamp,
    required int quality,
    bool logToCrashlytics = false,
  }) async {
    try {
      Log.debug(
        'Extracting thumbnail bytes from video: $videoPath',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );

      // Generate thumbnail file first
      final thumbnails = await _proVideoEditor.getThumbnails(
        ThumbnailConfigs(
          video: EditorVideo.file(videoPath),
          outputSize: _thumbnailSize,
          timestamps: [timestamp],
          jpegQuality: quality,
        ),
      );

      // pro_video_editor answers a frame it could not decode with an empty
      // entry (on iOS also a timestamp past the end), not with an error.
      // Treat it as no frame, or the fallbacks below never run and callers
      // write a zero-byte image.
      if (thumbnails.isEmpty || thumbnails.first.isEmpty) {
        Log.error(
          'Failed to generate thumbnail',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
        if (logToCrashlytics) {
          await crashReporter.recordError(
            Exception('Thumbnail extraction failed - no frame was decoded'),
            StackTrace.current,
            // No path: a clip added from a DM is named after its message.
            reason:
                'VideoThumbnailService: Failed to extract thumbnail at '
                'timestamp: ${timestamp.inMilliseconds}ms',
          );
        }
        return null;
      }

      final thumbnail = thumbnails.first;

      Log.info(
        'Thumbnail bytes generated: '
        '${(thumbnail.lengthInBytes / 1024).toStringAsFixed(2)}KB',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
      return thumbnail;
    } catch (e, stackTrace) {
      final failure = _ThumbnailFailure(e, videoPath);
      Log.error(
        'Thumbnail bytes extraction error: $failure',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
      if (logToCrashlytics) {
        await crashReporter.recordError(
          failure,
          stackTrace,
          reason:
              'VideoThumbnailService: Failed to extract thumbnail at '
              'timestamp: ${timestamp.inMilliseconds}ms',
        );
      }
      return null;
    }
  }

  /// Generates multiple thumbnails from a video at different timestamps.
  ///
  /// Useful for presenting several candidate frames, such as for preview
  /// selection or cover image picking.
  ///
  /// If [timestamps] is not provided, thumbnails are extracted at **500ms,
  /// 1000ms, and 1500ms** by default. Extraction intentionally does not start
  /// at 0ms because many MP4 videos have no decodable frame at the beginning.
  /// The first keyframe typically appears after ~210ms.
  static Future<List<Uint8List>> extractMultipleThumbnails({
    required String videoPath,
    List<Duration>? timestamps,
    int quality = _thumbnailQuality,
  }) async {
    final timesToExtract =
        timestamps ??
        const [
          Duration(milliseconds: 500),
          Duration(milliseconds: 1000),
          Duration(milliseconds: 1500),
        ];

    final thumbnails = await _proVideoEditor.getThumbnails(
      ThumbnailConfigs(
        video: EditorVideo.file(videoPath),
        outputSize: _thumbnailSize,
        timestamps: timesToExtract,
        jpegQuality: quality,
      ),
    );

    Log.debug(
      '📱 Generated ${thumbnails.length} thumbnails',
      name: 'VideoThumbnailService',
      category: LogCategory.video,
    );
    return thumbnails;
  }

  /// Clean up temporary thumbnail files
  static Future<void> cleanupThumbnails(List<String> thumbnailPaths) async {
    for (final path in thumbnailPaths) {
      try {
        final file = File(path);
        if (file.existsSync()) {
          await file.delete();
          Log.debug(
            '📱️ Deleted thumbnail: $path',
            name: 'VideoThumbnailService',
            category: LogCategory.video,
          );
        }
      } catch (e) {
        Log.error(
          'Failed to delete thumbnail: $e',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
      }
    }
  }

  /// Extract the last frame of a video.
  ///
  /// Strategy:
  /// 1. Resolve a positive duration once and use it with the native
  ///    `position: .last` API. Return null when duration is unavailable.
  /// 2. If that fails (e.g. "Cannot Open" on some iOS videos), fall back
  ///    to timestamp-based extraction at `duration − 50 ms`, which
  ///    avoids the seek-past-end issue while still returning a frame
  ///    near the end. Retry once at that position, then step back another
  ///    50 ms for a clip with an undecodable tail.
  ///
  /// [videoDuration] can be provided to skip an internal metadata
  /// lookup.
  static Future<String?> extractLastFrame({
    required String videoPath,
    Duration? videoDuration,
    int quality = _thumbnailQuality,
  }) async {
    try {
      // The native last-frame request uses the duration as its timestamp.
      // A missing duration would silently select the first frame instead.
      final duration = videoDuration != null && videoDuration > Duration.zero
          ? videoDuration
          : (await _proVideoEditor.getMetadata(EditorVideo.file(videoPath)))
                .duration;
      if (duration <= Duration.zero) {
        throw StateError('No positive duration for last-frame extraction');
      }

      // --- Attempt 1: native position-based extraction ---
      try {
        final bytes = await _proVideoEditor.getSingleThumbnail(
          SingleThumbnailConfigs(
            video: EditorVideo.file(videoPath),
            outputSize: _thumbnailSize,
            position: ThumbnailPosition.last,
            videoDuration: duration,
            jpegQuality: quality,
          ),
        );

        if (bytes != null && bytes.isNotEmpty) {
          return await _writeGhostFrame(bytes);
        }

        Log.warning(
          '⚠️ getSingleThumbnail(position: .last) returned null/empty',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
      } catch (e) {
        Log.warning(
          '⚠️ getSingleThumbnail(position: .last) failed: '
          '${_ThumbnailFailure(e, videoPath)}',
          name: 'VideoThumbnailService',
          category: LogCategory.video,
        );
      }

      // --- Attempt 2: timestamp-based fallback near end ---
      // Offset slightly before the end to avoid the iOS seek-past-end bug.
      const offset = Duration(milliseconds: 50);
      final fallbackTimestamp = duration > offset
          ? duration - offset
          : Duration.zero;

      Log.debug(
        '↩️ Falling back to timestamp extraction at '
        '${fallbackTimestamp.inMilliseconds} ms',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );

      // A ghost is a framing guide. The generic thumbnail retries at
      // 50 ms from the start and at the midpoint would show a different shot.
      final result = await _extractWithRetry(
        videoPath: videoPath,
        quality: quality,
        attempts: [
          _ThumbnailAttempt(timestamp: fallbackTimestamp, delay: .zero),
          _ThumbnailAttempt(
            timestamp: fallbackTimestamp,
            delay: const Duration(milliseconds: 100),
          ),
          _ThumbnailAttempt(
            timestamp: fallbackTimestamp > offset
                ? fallbackTimestamp - offset
                : Duration.zero,
            delay: const Duration(milliseconds: 200),
            logToCrashlytics: true,
          ),
        ],
      );

      if (result != null) {
        return await _writeGhostFrame(result.bytes);
      }

      Log.warning(
        '⚠️ Timestamp-based last-frame fallback also returned null',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
    } catch (e, stackTrace) {
      final failure = _ThumbnailFailure(e, videoPath);
      Log.error(
        'Last-frame extraction failed: $failure',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
      await crashReporter.recordError(
        failure,
        stackTrace,
        reason: 'VideoThumbnailService: Failed to extract last frame',
      );
    }

    return null;
  }

  /// Persist ghost-frame bytes to disk and return the path.
  static Future<String> _writeGhostFrame(Uint8List bytes) async {
    final targetDir = await _resolveGhostFrameDirectory();
    await targetDir.create(recursive: true);
    final destPath =
        '${targetDir.path}/ghost_${DateTime.now().millisecondsSinceEpoch}_'
        '${_framesWritten++}.jpg';
    await File(destPath).writeAsBytes(bytes);

    Log.debug(
      '👻 Last frame extracted: $destPath',
      name: 'VideoThumbnailService',
      category: LogCategory.video,
    );
    return destPath;
  }

  static Future<Directory> _resolveGhostFrameDirectory() async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (e) {
      Log.warning(
        '⚠️ getApplicationDocumentsDirectory failed for ghost frame: $e',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
    }

    try {
      return await getTemporaryDirectory();
    } catch (e) {
      Log.warning(
        '⚠️ getTemporaryDirectory failed for ghost frame: $e',
        name: 'VideoThumbnailService',
        category: LogCategory.video,
      );
    }

    return Directory.systemTemp;
  }

  /// Generates thumbnails for a timeline strip, emitted progressively as
  /// they are decoded.
  ///
  /// Covers the source range `[startOffset, startOffset + duration]` — the
  /// window a caller actually shows, not necessarily the whole file. A
  /// timeline clip only ever renders its trimmed window, so sizing the
  /// request off the untrimmed source duration extracts frames nothing can
  /// display: a 60 s import trimmed to 6 s asked for the 500-frame cap
  /// instead of ~80.
  ///
  /// Emitted [StripThumbnail.timestamp]s stay absolute positions in the file,
  /// so a caller that later widens its window can merge frames from two
  /// requests without rebasing them.
  ///
  /// [thumbsPerSecond] controls how many frames are extracted per second of
  /// video. Pass `ceil(maxPixelsPerSecond / thumbnailWidth)` to ensure every
  /// visual slot has a distinct frame at maximum zoom.
  ///
  /// The whole window is one native decode pass, with a single hardware
  /// decoder session so the extraction cannot starve a preview player that
  /// shares the device's decoder pool. Frames arrive in decode order — in
  /// time order within each pass — and [priorityTimestamps] only guarantees
  /// that those exact positions are among the frames requested.
  ///
  /// Pausing the subscription stops the native decoder; resuming starts a
  /// new pass over the frames still missing, so a clip is never decoded
  /// twice. Cancelling stops it for good.
  ///
  /// Thumbnails are written to temporary cache files to avoid holding
  /// large byte arrays in memory. The caller is responsible for deleting
  /// the files when they are no longer needed (see [StripThumbnail.path]).
  ///
  /// Each event carries the **accumulated** list so far, allowing the
  /// caller to simply replace its current list on each event.
  ///
  /// If native extraction fails mid-stream, the stream emits the error and
  /// closes. Frames already delivered stay valid, but the set is truncated
  /// — listeners must not treat a stream that errored as having reached full
  /// density.
  static Stream<List<StripThumbnail>> generateStripThumbnails({
    required String videoPath,
    required String clipId,
    required Duration duration,
    required Size outputSize,
    int thumbsPerSecond = 1,
    int quality = _thumbnailQuality,
    Duration startOffset = Duration.zero,
    List<Duration>? priorityTimestamps,
  }) {
    if (duration <= Duration.zero) return const Stream.empty();

    final durationMs = duration.inMilliseconds;
    // Enough frames to cover every visual slot at the requested density.
    final count = ((durationMs / 1000) * thumbsPerSecond).ceil().clamp(1, 500);

    // Center-first refinement over the window; native sorts the request by
    // time anyway, so this only fixes *which* positions are asked for.
    final densityTimestamps = _buildProgressiveStripTimestamps(
      durationMs: durationMs,
      count: count,
      startMs: startOffset.inMilliseconds,
    );

    // The exact frames the visible slots need at the current zoom, plus the
    // full-density set with duplicates removed.
    final seenMs = <int>{};
    final timestamps = <Duration>[
      for (final ts in priorityTimestamps ?? const <Duration>[])
        if (seenMs.add(ts.inMilliseconds)) ts,
      for (final ts in densityTimestamps)
        if (seenMs.add(ts.inMilliseconds)) ts,
    ];

    return _StripExtraction(
      videoPath: videoPath,
      clipId: clipId,
      timestamps: timestamps,
      outputSize: outputSize,
      quality: quality,
    ).stream;
  }

  /// Builds a center-first timestamp sequence (midpoint refinement) covering
  /// `[startMs, startMs + durationMs]`.
  ///
  /// Example progression for ~10s: 5.0s, 2.5s, 7.5s, 1.25s, 3.75s...
  /// This improves perceived loading because early frames cover the full
  /// requested window instead of only the beginning. The refinement runs in
  /// window-local time and every result is shifted by [startMs], so the
  /// returned timestamps are absolute positions in the source file.
  static List<Duration> _buildProgressiveStripTimestamps({
    required int durationMs,
    required int count,
    int startMs = 0,
  }) {
    final timestamps = <Duration>[];
    final seenMs = <int>{};
    final segments = Queue<(double, double)>()..add((0, durationMs.toDouble()));

    final minMs = durationMs > 1 ? 1 : 0;
    final maxMs = durationMs > 1 ? durationMs - 1 : durationMs;

    while (segments.isNotEmpty && timestamps.length < count) {
      final (start, end) = segments.removeFirst();
      final width = end - start;
      if (width <= 0) {
        continue;
      }

      final midMs = ((start + end) / 2).round().clamp(minMs, maxMs);

      if (seenMs.add(midMs)) {
        timestamps.add(Duration(milliseconds: startMs + midMs));
      }

      if (width > 1) {
        final mid = midMs.toDouble();
        segments
          ..add((start, mid))
          ..add((mid, end));
      }
    }

    if (timestamps.length < count) {
      for (var i = 0; i < count && timestamps.length < count; i++) {
        final fraction = (i + 0.5) / count;
        final ms = (durationMs * fraction).round().clamp(minMs, maxMs);
        timestamps.add(Duration(milliseconds: startMs + ms));
      }
    }

    return timestamps.take(count).toList(growable: false);
  }

  /// Get optimal thumbnail timestamp based on video duration
  static Duration getOptimalTimestamp(Duration videoDuration) {
    // Extract thumbnail from 10% into the video
    // This usually avoids black frames at the start
    final tenPercent = (videoDuration.inMilliseconds * 0.1).round();

    // But ensure it's at least 100ms and not more than 1 second
    return Duration(milliseconds: tenPercent.clamp(100, 1000));
  }
}

/// Configuration for a single thumbnail extraction attempt.
class _ThumbnailAttempt {
  const _ThumbnailAttempt({
    required this.timestamp,
    required this.delay,
    this.logToCrashlytics = false,
  });

  /// The timestamp to extract the thumbnail from.
  /// If null, the middle of the video (duration / 2) will be used.
  final Duration? timestamp;

  /// Delay to wait before this attempt.
  final Duration delay;

  /// Whether to log failures to Crashlytics (typically only for the last attempt).
  final bool logToCrashlytics;
}

/// Result of a thumbnail extraction containing the bytes and actual timestamp used.
class ThumbnailResult {
  const ThumbnailResult({required this.bytes, required this.timestamp});

  /// The thumbnail image bytes.
  final Uint8List bytes;

  /// The actual video timestamp where the thumbnail was extracted from.
  /// May differ from the requested timestamp due to retry logic.
  final Duration timestamp;
}

/// Result of a thumbnail file extraction containing the path and actual timestamp used.
class ThumbnailFileResult {
  const ThumbnailFileResult({required this.path, required this.timestamp});

  /// The path to the generated thumbnail file.
  final String path;

  /// The actual video timestamp where the thumbnail was extracted from.
  /// May differ from the requested timestamp due to retry logic.
  final Duration timestamp;
}

/// A single thumbnail extracted for a timeline strip, persisted to disk.
/// One clip's strip extraction: a single native decode pass over
/// [timestamps], resumable.
///
/// A plain `async*` generator cannot see its subscription being paused: it
/// would park at the next `yield` while the native decoder ran the clip to
/// the end — exactly while the editor is covered by another route or its
/// preview player is still loading, the two moments the owner pauses for.
/// A controller with pause/resume hooks stops the decoder on pause and, on
/// resume, requests only the frames still missing.
class _StripExtraction {
  _StripExtraction({
    required this.videoPath,
    required this.clipId,
    required this.timestamps,
    required this.outputSize,
    required this.quality,
  }) : _done = List<bool>.filled(timestamps.length, false),
       _fileStem = '${clipId}_${DateTime.now().millisecondsSinceEpoch}' {
    _controller = StreamController<List<StripThumbnail>>(
      onListen: _start,
      onPause: _pause,
      onResume: _resume,
      onCancel: _stop,
    );
  }

  final String videoPath;
  final String clipId;
  final List<Duration> timestamps;
  final Size outputSize;
  final int quality;

  late final StreamController<List<StripThumbnail>> _controller;

  Stream<List<StripThumbnail>> get stream => _controller.stream;

  /// Per [timestamps] index: whether its frame has been delivered.
  final List<bool> _done;
  final List<StripThumbnail> _accumulated = [];
  final String _fileStem;
  int _fileCounter = 0;

  /// The running native pass, if any.
  // Owned by the controller lifecycle and cancelled by _stop.
  // ignore: cancel_subscriptions
  StreamSubscription<void>? _native;

  /// Hands the strip queue on once the running pass is over.
  void Function()? _releaseQueue;

  /// Bumped by every start and stop, so a pass that was stopped while it was
  /// still waiting for the queue or the cache directory sees it is stale and
  /// steps aside instead of starting the decoder.
  int _generation = 0;
  bool _stoppedForPause = false;

  /// Defers stopping until the current microtask queue drains. Dart's
  /// `await for` implementation briefly pauses and resumes its source between
  /// events; waiting one microtask distinguishes that internal hand-off from
  /// sustained backpressure such as a route covering the editor.
  void _pause() {
    scheduleMicrotask(() {
      if (!_controller.isPaused || _controller.isClosed) return;
      _stoppedForPause = true;
      unawaited(_stop());
    });
  }

  void _resume() {
    if (!_stoppedForPause) return;
    _stoppedForPause = false;
    unawaited(_start());
  }

  Future<void> _stop() async {
    _generation++;
    final native = _native;
    final releaseQueue = _releaseQueue;
    _native = null;
    _releaseQueue = null;
    await native?.cancel();
    // The plugin stops forwarding events before this future completes and has
    // dispatched native cancellation. Native decoder teardown may finish
    // shortly afterwards, so the queue bounds requested passes rather than
    // claiming there can be no teardown overlap.
    releaseQueue?.call();
  }

  Future<void> _start() async {
    final generation = ++_generation;
    final remaining = [
      for (var i = 0; i < timestamps.length; i++)
        if (!_done[i]) i,
    ];
    if (remaining.isEmpty) {
      await _controller.close();
      return;
    }

    final release = await VideoThumbnailService._acquireStripQueue();
    if (generation != _generation) {
      release();
      return;
    }
    _releaseQueue = release;

    final Directory cacheDir;
    try {
      cacheDir = await getTemporaryDirectory();
    } catch (error, stackTrace) {
      if (generation != _generation) return;
      _fail(error, stackTrace);
      return;
    }
    if (generation != _generation) return;

    _native = ProVideoEditor.instance
        .getThumbnailStream(
          ThumbnailConfigs(
            video: EditorVideo.file(videoPath),
            outputSize: outputSize,
            timestamps: [for (final index in remaining) timestamps[index]],
            jpegQuality: quality,
            // The preview player shares the decoder pool with this pass.
            maxParallelDecoders: 1,
          ),
          nativeLogLevel: .warning,
        )
        // One frame at a time: the write must land before the next frame is
        // merged, or the emitted lists would name files not yet on disk.
        .asyncMap((frame) => _store(frame, remaining, cacheDir))
        .listen(
          (_) {
            if (generation != _generation) return;
            final sorted = [..._accumulated]
              ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
            _controller.add(List.unmodifiable(sorted));
          },
          onError: (Object error, StackTrace stackTrace) {
            if (generation != _generation) return;
            _fail(error, stackTrace);
          },
          onDone: () {
            _releaseQueue?.call();
            _releaseQueue = null;
            if (generation == _generation) unawaited(_controller.close());
          },
        );
  }

  /// Writes one delivered frame to the cache and records it.
  ///
  /// [frame] names its positions in the *remaining* request; [remaining]
  /// maps those back onto [timestamps]. A frame several requested positions
  /// resolve to is written once per position so every [StripThumbnail] owns
  /// its file, as the consumers' cleanup assumes.
  Future<void> _store(
    ThumbnailFrame frame,
    List<int> remaining,
    Directory cacheDir,
  ) async {
    for (final requestIndex in frame.indices) {
      final index = remaining[requestIndex];
      final file = File(
        '${cacheDir.path}/strip_${_fileStem}_${_fileCounter++}.jpg',
      );
      await file.writeAsBytes(frame.bytes);
      _done[index] = true;
      _accumulated.add(
        StripThumbnail(path: file.path, timestamp: timestamps[index]),
      );
    }
  }

  /// Surfaces a native failure as a stream error and closes: frames already
  /// delivered stay valid, but the set is truncated.
  void _fail(Object error, StackTrace stackTrace) {
    _releaseQueue?.call();
    _releaseQueue = null;
    Log.warning(
      'Failed to generate strip thumbnails for clip $clipId: $error',
      name: 'VideoThumbnailService',
      category: LogCategory.video,
    );
    if (_controller.isClosed) return;
    _controller.addError(error, stackTrace);
    unawaited(_controller.close());
  }
}

class StripThumbnail {
  const StripThumbnail({required this.path, required this.timestamp});

  /// Path to the cached thumbnail file.
  final String path;

  /// The video position this thumbnail represents.
  final Duration timestamp;
}

/// A thumbnail read that failed, as crash reports and the log see it.
///
/// The native error can quote the video's path: pro_video_editor's iOS
/// generator throws `Video file not found at path: <path>`. A clip added from
/// a DM is named after its message, so the path and the file's name are
/// taken out, and any other path the text holds is redacted.
class _ThumbnailFailure implements Exception {
  _ThumbnailFailure(Object error, String videoPath)
    : message = redactFilesAndPaths(
        error is PlatformException
            ? '${error.code}: ${error.message}'
            : '${error.runtimeType}: $error',
        [videoPath],
      );

  /// The error's type or code and its scrubbed text.
  final String message;

  @override
  String toString() => 'Thumbnail extraction failed: $message';
}
