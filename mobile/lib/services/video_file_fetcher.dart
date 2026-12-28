// ABOUTME: Gets a published video as a file on disk: the copy the feed already
// ABOUTME: cached, or a fresh download.

import 'dart:io';

import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';

/// File extensions recognised as playable video files when validating a
/// previously cached download. Anything else (e.g. a `.bin` file from an
/// interrupted download) is evicted and re-fetched.
const _videoExtensions = <String>{'.mp4', '.mov', '.webm', '.mkv', '.m4v'};

String _redownloadCacheKey(String videoId) =>
    '$videoId-redownload-${DateTime.now().microsecondsSinceEpoch}';

/// Gets published videos as files the video editor can read.
class VideoFileFetcher {
  /// Creates a [VideoFileFetcher] that reads and fills [mediaCache].
  const VideoFileFetcher({required MediaCacheManager mediaCache})
    : _mediaCache = mediaCache;

  final MediaCacheManager _mediaCache;

  static const _logName = 'VideoFileFetcher';

  /// The file of [video], downloaded when it is not cached yet.
  ///
  /// Returns null when the video has no URL or its download fails.
  Future<File?> fetch(VideoEvent video) async {
    Log.info(
      'fetch started: videoId=${video.id} videoUrl=${video.videoUrl}',
      name: _logName,
      category: LogCategory.video,
    );
    var cacheKey = video.id;

    // Check cache first — only use it when the file has a recognised video
    // extension.  Stale entries from older app versions (or interrupted
    // downloads) can leave a `.bin` file on disk that ProVideoEditor cannot
    // read.  Evicting the bad entry lets the next cacheFile() call perform a
    // clean network download.
    final cachedFile = _mediaCache.getCachedFileSync(video.id);
    if (cachedFile != null && cachedFile.existsSync()) {
      final ext = p.extension(cachedFile.path).toLowerCase();
      if (_videoExtensions.contains(ext)) {
        Log.debug(
          'Using cached video file',
          name: _logName,
          category: LogCategory.video,
        );
        return cachedFile;
      }

      Log.warning(
        'Cached file has invalid extension "$ext", evicting and re-downloading',
        name: _logName,
        category: LogCategory.video,
      );
      try {
        await _mediaCache.removeCachedFile(video.id);
      } catch (e) {
        Log.warning(
          'Failed to evict invalid cached video file: $e',
          name: _logName,
          category: LogCategory.video,
        );
        cacheKey = _redownloadCacheKey(video.id);
      }
    }

    // Resolve the playable URL and download
    final videoUrl = await video.getPlayableUrl();
    if (videoUrl == null || videoUrl.isEmpty) {
      Log.warning(
        'No video URL available',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }
    Log.info(
      'fetch resolved playable URL: $videoUrl',
      name: _logName,
      category: LogCategory.video,
    );

    final file = await _mediaCache.cacheFile(videoUrl, key: cacheKey);

    Log.info(
      'fetch cacheFile returned: '
      '${file == null ? "null" : "${file.path} (exists=${file.existsSync()}, "
                "size=${file.existsSync() ? file.lengthSync() : -1})"}',
      name: _logName,
      category: LogCategory.video,
    );

    return file;
  }
}
