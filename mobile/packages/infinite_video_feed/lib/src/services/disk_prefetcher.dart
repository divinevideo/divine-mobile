import 'dart:async';
import 'dart:io';

import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart';

const _defaultProcessingRetryAfter = Duration(seconds: 15);

/// Resolves the URL to download for [video], or `null` to skip.
typedef PrefetchUrlResolver = String? Function(VideoEvent video);

/// Resolves an ordered list of cacheable URLs to attempt for [video].
///
/// The prefetcher tries each URL in sequence with a per-URL timeout,
/// moving to the next on failure. Return an empty list to skip the video.
typedef PrefetchUrlsResolver = List<String> Function(VideoEvent video);

/// Response-body bytes observed in one visible span of the feed.
typedef PrefetchSummary = ({
  int totalBytes,
  int skippedBytes,
  int unclaimedBytes,
});

/// Sequentially prefetches videos to disk via a [MediaCacheManager],
/// nearest first, with at most one active HTTP download at a time.
///
/// [run] extends an overlapping cycle or starts a new one. A generation
/// prevents late completions from clearing the replacement download.
class DiskPrefetcher {
  /// Creates a prefetcher backed by [cache]. [log] receives diagnostic
  /// messages for the active cycle. [stallTimeout] is the maximum time a
  /// download may go without receiving response-body bytes before it is
  /// cancelled and the next fallback URL is tried. Mobile networks can leave
  /// HTTP connections silently idle (no bytes, no error event); without this
  /// guard a stalled stream would block the entire prefetch cycle.
  DiskPrefetcher({
    required MediaCacheManager cache,
    required void Function(String message) log,
    this.onDownload,
    Duration stallTimeout = const Duration(seconds: 8),
    DateTime Function() now = DateTime.now,
  }) : _cache = cache,
       _log = log,
       _stallTimeout = stallTimeout,
       _now = now;

  /// Successful, non-shared network downloads only.
  final void Function(int bytes, Duration elapsed)? onDownload;
  final _pendingBytes = <String, int>{};
  int _totalBytes = 0;
  int _skippedBytes = 0;

  /// Charge bytes only to the first activation following a transfer.
  void recordActivation(String videoId, {required bool skipped}) {
    final bytes = _pendingBytes.remove(videoId) ?? 0;
    if (skipped) _skippedBytes += bytes;
  }

  /// End the measurement window without treating unseen tail items as swipes.
  PrefetchSummary takeSummary() {
    final summary = (
      totalBytes: _totalBytes,
      skippedBytes: _skippedBytes,
      unclaimedBytes: _pendingBytes.values.fold<int>(
        0,
        (sum, bytes) => sum + bytes,
      ),
    );
    _pendingBytes.clear();
    _totalBytes = 0;
    _skippedBytes = 0;
    return summary;
  }

  final MediaCacheManager _cache;
  final void Function(String) _log;
  final Duration _stallTimeout;
  final DateTime Function() _now;
  final _processingRetryAfterByVideoId = <String, DateTime>{};

  CancellableCacheOperation? _active;
  int _generation = 0;
  int? _activeIndex;
  String? _activeVideoId;
  int _activeDownloadedBytes = 0;

  /// Feed index of the currently active disk prefetch download, if any.
  int? get activeIndex => _activeIndex;

  /// Video id of the currently active disk prefetch download, if any.
  String? get activeVideoId => _activeVideoId;

  /// Number of bytes received so far for the currently active download.
  int get activeDownloadedBytes => _activeDownloadedBytes;

  /// Returns the in-flight prefetch operation for [videoId] if one is active
  /// and not cancelled, so an off-screen neighbour controller can coalesce
  /// onto it instead of opening a duplicate network stream.
  CancellableCacheOperation? activeOperationFor(String videoId) {
    final op = _active;
    if (_activeVideoId == videoId && op != null && !op.isCancelled) {
      return op;
    }
    return null;
  }

  /// Whether [dispose] has been called. Once `true`, no new downloads start.
  bool isDisposed = false;

  // Mutable cycle parameters — the running loop reads these on each
  // iteration so a skipped `run()` can extend the range or swap in a
  // freshly-appended video list without restarting the download.
  int _cycleEndIndex = -1;
  List<VideoEvent> _cycleVideos = const [];
  Set<int> _cycleExcludeIndices = const {};
  // coverage:ignore-start
  PrefetchUrlsResolver _cycleResolveUrls = (_) => const [];
  // coverage:ignore-end

  /// Cancels the in-flight HTTP download (if any) and clears the active
  /// operation. Subsequent [run] calls start fresh.
  ///
  /// Note: this only stops the current download. A cycle started by [run] is
  /// driven by a loop that keeps advancing to the next index unless the
  /// generation changes — so on its own this does not halt an in-flight
  /// cycle, it just makes the running download return early before the loop
  /// moves on. Callers that need the whole cycle to stop (e.g. pausing
  /// prefetch while a feed is backgrounded) must use [cancelCycle].
  void cancelActive() {
    _active?.cancel();
    _active = null;
    _activeIndex = null;
    _activeVideoId = null;
    _activeDownloadedBytes = 0;
  }

  /// Keeps the current transfer available for coalescing, but prevents the
  /// old loop from starting another download before the next [run].
  void finishAfterActive() {
    _cycleEndIndex = _activeIndex ?? -1;
  }

  /// Cancels the in-flight download and halts the running cycle so no further
  /// videos are fetched until the next [run].
  ///
  /// Bumps the generation, which the [run] loop checks on every iteration, so
  /// the loop exits instead of advancing to the next index after the current
  /// download is cancelled.
  void cancelCycle() {
    _generation++;
    cancelActive();
  }

  /// Starts a new prefetch cycle covering `[startIndex..endIndex]`
  /// (inclusive). Indices outside `[0, videos.length)` are silently ignored.
  ///
  /// An active download in `[startIndex - 1..endIndex]` continues unless
  /// its index is in [excludeIndices], which the cycle skips.
  ///
  /// Resolves each video's download URLs via [resolveUrls]. Skips entries
  /// that are already cached or that resolve to an empty URL list.
  Future<void> run({
    required int startIndex,
    required int endIndex,
    required List<VideoEvent> videos,
    required PrefetchUrlsResolver resolveUrls,
    Set<int> excludeIndices = const {},
  }) async {
    // If the in-flight download is at most one position before the new
    // start and still within the end — and is NOT already being streamed
    // directly by a live player controller — let it finish so the running
    // cycle continues into the overlapping range without wasting bytes.
    final activeIdx = _activeIndex;
    if (activeIdx != null &&
        activeIdx >= startIndex - 1 &&
        activeIdx <= endIndex &&
        !excludeIndices.contains(activeIdx) &&
        _active != null &&
        !_active!.isCancelled) {
      // Extend the running cycle so it covers the new (potentially larger)
      // end and picks up freshly-appended videos.
      if (endIndex > _cycleEndIndex) _cycleEndIndex = endIndex;
      _cycleVideos = videos;
      _cycleResolveUrls = resolveUrls;
      _cycleExcludeIndices = Set<int>.of(excludeIndices);
      _log(
        'Prefetch cycle still active — downloading index $activeIdx '
        'is near [$startIndex..$endIndex], extending end to '
        '$_cycleEndIndex',
      );
      return;
    }

    cancelActive();
    final generation = ++_generation;

    _cycleEndIndex = endIndex;
    _cycleVideos = videos;
    _cycleResolveUrls = resolveUrls;
    _cycleExcludeIndices = Set<int>.of(excludeIndices);

    _log('Prefetch cycle #$generation: range=[$startIndex..$endIndex]');

    for (var i = startIndex; i <= _cycleEndIndex; i++) {
      if (isDisposed) return;

      if (_generation != generation) {
        _log('Prefetch cycle #$generation aborted (stale)');
        return;
      }
      if (i < 0 || i >= _cycleVideos.length) continue;
      if (_cycleExcludeIndices.contains(i)) {
        _log('Prefetch skip index $i — already streaming in player');
        continue;
      }

      final video = _cycleVideos[i];
      if (_cache.getCachedFileSync(video.id) != null) {
        _log('Prefetch skip index $i — already cached (${video.id})');
        continue;
      }

      final retryAfter = _processingRetryAfterByVideoId[video.id];
      if (retryAfter != null) {
        if (_now().isBefore(retryAfter)) {
          _log(
            'Prefetch skip index $i — media processing (${video.id}) '
            'retryAfter=${retryAfter.toIso8601String()}',
          );
          continue;
        }
        _processingRetryAfterByVideoId.remove(video.id);
      }

      final urls = _cycleResolveUrls(video);
      if (urls.isEmpty) {
        _log('Prefetch skip index $i — no URLs');
        continue;
      }

      await _downloadWithFallbacks(i, video.id, urls, generation);
    }

    // The last download can finish after a new cycle has shortened the
    // range, bypassing the generation check at the top of the loop.
    if (_generation != generation) return;
    _log('Prefetch cycle #$generation finished');
    _active = null;
    _activeIndex = null;
    _activeVideoId = null;
    _activeDownloadedBytes = 0;
  }

  /// Tries each URL in [urls] in sequence.
  /// Returns as soon as one succeeds or all URLs are exhausted.
  Future<void> _downloadWithFallbacks(
    int index,
    String videoId,
    List<String> urls,
    int generation,
  ) async {
    for (var attempt = 0; attempt < urls.length; attempt++) {
      if (_generation != generation || isDisposed) return;

      final url = urls[attempt];
      final isRetry = attempt > 0;

      // Use a unique cache key per fallback attempt so a partially or
      // incorrectly cached entry from a previous URL can never be
      // returned by `getFileStream` for a later fallback URL. The alias
      // key (videoId) keeps the synchronous manifest lookup stable for
      // consumers regardless of which attempt eventually succeeded.
      final downloadKey = isRetry ? '${videoId}__fb$attempt' : videoId;

      _log(
        'Prefetch ${isRetry ? 'fallback ' : ''}downloading index $index '
        '($videoId) url=$url key=$downloadKey',
      );

      final clock = Stopwatch()..start();
      final op = _cache.cacheFileCancellable(
        url,
        key: downloadKey,
        aliasKey: isRetry ? videoId : null,
      );
      _active = op;
      _activeIndex = index;
      _activeVideoId = videoId;
      _activeDownloadedBytes = 0;

      CancellableDownloadResult? result;
      var didStall = false;
      final idle = Completer<void>();
      Timer? idleTimer;
      void armIdleTimer() {
        idleTimer?.cancel();
        idleTimer = Timer(_stallTimeout, () {
          if (!idle.isCompleted) idle.complete();
        });
      }

      var received = 0;
      var transferTime = Duration.zero;
      final progressSubscription = op.progressBytes.listen((bytes) {
        if (bytes > received && !op.isJoined) {
          final delta = bytes - received;
          _totalBytes += delta;
          _pendingBytes[videoId] = (_pendingBytes[videoId] ?? 0) + delta;
          received = bytes;
          // Exclude the cache metadata write after the last network chunk.
          transferTime = clock.elapsed;
        }
        if (identical(_active, op)) {
          _activeDownloadedBytes = bytes;
        }
        armIdleTimer();
      });
      armIdleTimer();
      final outcome = await Future.any<Object?>([
        op.result,
        idle.future,
      ]);
      idleTimer?.cancel();
      unawaited(progressSubscription.cancel());

      if (outcome is CancellableDownloadResult) {
        result = outcome;
      } else {
        didStall = true;
        op.cancel();
        _log(
          'Prefetch idle timeout index $index ($videoId) url=$url '
          '— cancelling after ${_stallTimeout.inSeconds}s without bytes',
        );
      }

      if (op.isCancelled && !didStall) {
        // Cancelled externally (new cycle started).
        _log('Prefetch download cancelled at index $index ($videoId)');
        return;
      }

      if (result?.file != null) {
        if (received > 0) onDownload?.call(received, transferTime);
        _log('Prefetch completed index $index ($videoId)');
        return;
      }

      if (result?.statusCode == 202) {
        final retryAfter = _retryAfterFromHeaders(result!.headers);
        final nextAttemptAt = _now().add(retryAfter);
        _processingRetryAfterByVideoId[videoId] = nextAttemptAt;
        _log(
          'Prefetch deferred index $index ($videoId) url=$url '
          '— media processing, retryAfterMs=${retryAfter.inMilliseconds}',
        );
        return;
      }

      // file == null but not cancelled → download failed (e.g. 404).
      _log(
        'Prefetch failed index $index ($videoId) url=$url'
        '${attempt < urls.length - 1 ? ' — trying next URL' : ''}',
      );
    }
  }

  /// Releases the active download. Safe to call from `State.dispose`.
  void dispose() {
    isDisposed = true;
    cancelActive();
  }

  Duration _retryAfterFromHeaders(Map<String, String> headers) {
    final value = headers['retry-after'];
    if (value == null || value.trim().isEmpty) {
      return _defaultProcessingRetryAfter;
    }

    final seconds = int.tryParse(value.trim());
    if (seconds != null && seconds >= 0) {
      return Duration(seconds: seconds);
    }

    try {
      final date = HttpDate.parse(value);
      final delay = date.difference(_now());
      return delay.isNegative ? Duration.zero : delay;
    } on HttpException {
      return _defaultProcessingRetryAfter;
    }
  }
}
