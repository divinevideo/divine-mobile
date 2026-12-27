// ABOUTME: Passive cache of community content-warning labels per video (#4771).
// ABOUTME: Prefetches crossed-threshold labels and exposes warn labels sync.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/community_content_warning_constants.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:pool/pool.dart';
import 'package:unified_logger/unified_logger.dart';

/// Caches community-suggested content-warning labels per video and exposes
/// which of them should surface a warning for the current viewer.
///
/// Same shape as the sanctioned `OgVinerCacheService` per-key cache:
/// [prefetch] populates the cache in the background (bounded to videos the
/// UI actually asks about) and [warnLabelsFor] is a synchronous read used
/// during rendering. It is a [ChangeNotifier] because the feed must rebuild
/// (overlay + autoplay gate) when a background prefetch resolves with labels.
///
/// Community labels are advisory and unverified, so they only ever **warn**
/// (blur + "View Anyway"); they never hard-hide content. A label is dropped
/// only when the viewer has explicitly set it to [ContentFilterPreference.show].
class CommunityContentLabelService extends ChangeNotifier {
  /// Creates the service.
  ///
  /// [repository] is nullable so the app-level provider can hand over a live
  /// instance only once the signer-backed repository is ready; until then
  /// [prefetch] is a no-op.
  CommunityContentLabelService({
    required CommunityContentLabelRepository? repository,
    required ContentFilterService contentFilterService,
    DateTime Function()? now,
  }) : _repository = repository,
       _now = now ?? DateTime.now,
       _contentFilterService = contentFilterService;

  final CommunityContentLabelRepository? _repository;
  final DateTime Function() _now;
  final ContentFilterService _contentFilterService;

  final Map<String, _CommunityLabelCacheEntry> _cache = {};
  final Map<String, Future<void>> _inFlight = {};

  // Keep seats for mounted previews even when local-list hydration is busy.
  // Playback uses the relay pool directly and never enters either queue.
  final _mountedPreviews = Pool(
    CommunityContentWarningConstants.previewLookupSlots,
  );
  final _listThumbnails = _LabelLookupQueue();

  // Coalesce preview lookups requested within the same build frame into one
  // batched NIP-32 relay query instead of one query per mounted tile.
  final List<_PendingPreviewRequest> _pendingPreviews = [];
  bool _previewFlushScheduled = false;

  final List<_PendingListRequest> _pendingListThumbnails = [];
  bool _listFlushScheduled = false;

  /// Maximum cached videos; oldest-inserted evicted first so a long session
  /// can't grow the map without bound.
  static const int _cacheMax =
      CommunityContentWarningConstants.labelCacheMaxVideos;
  static const _cacheTtl = Duration(minutes: 5);

  /// Time before a cached lookup can be retried.
  /// A partial result keeps known warnings without causing a retry on every
  /// rebuild. A wholly unavailable lookup has no cache entry.
  Duration? remainingValidity(VideoEvent video) {
    final cached = _cache[video.id];
    if (cached == null) return null;
    final remaining = _cacheTtl - _now().difference(cached.cachedAt);
    return remaining > Duration.zero ? remaining : null;
  }

  /// Whether the cached result can rule out further community warnings.
  bool hasCompleteResultFor(VideoEvent video) =>
      _cache[video.id]?.isComplete == true && remainingValidity(video) != null;

  /// Pure, ref-free cache state for [video], safe for Riverpod `.select(...)`
  /// callbacks (does not consult [ContentFilterService] or age verification).
  ({bool complete, String rawLabelsKey}) cacheStateFor(VideoEvent video) {
    if (remainingValidity(video) == null) {
      return (complete: false, rawLabelsKey: '');
    }
    final cached = _cache[video.id]!;
    final key = cached.labels.isEmpty
        ? ''
        : (cached.labels.toList()..sort()).join('\x00');
    return (complete: cached.isComplete, rawLabelsKey: key);
  }

  /// Starts or shares a lookup at once, outside the preview queues. Callers
  /// can await it to learn an empty answer, which notifies no listener.
  Future<void> prefetch(VideoEvent video) {
    final repository = _repository;
    if (repository == null ||
        _mountedPreviews.isClosed ||
        remainingValidity(video) != null) {
      return Future<void>.value();
    }
    return _inFlight.putIfAbsent(
      video.id,
      () => _fetch(video, repository).whenComplete(() {
        final _ = _inFlight.remove(video.id);
      }),
    );
  }

  /// Starts a warning lookup when the preview is still mounted at admission.
  ///
  /// Requests arriving within the same build turn are coalesced into a single
  /// batched relay query (up to
  /// [CommunityContentWarningConstants.batchLookupMaxVideos] videos per REQ),
  /// so an entire Explore or Profile grid unlocks in one round-trip.
  Future<void> prefetchPreview(
    VideoEvent video, {
    required bool Function() isMounted,
  }) {
    final active = _inFlight[video.id];
    if (active != null) return active;
    if (_repository == null ||
        _mountedPreviews.isClosed ||
        remainingValidity(video) != null) {
      return Future<void>.value();
    }
    final completer = Completer<void>();
    _pendingPreviews.add(
      _PendingPreviewRequest(
        video: video,
        isMounted: isMounted,
        completer: completer,
      ),
    );
    if (!_previewFlushScheduled) {
      _previewFlushScheduled = true;
      scheduleMicrotask(_flushPendingPreviews);
    }
    return completer.future;
  }

  void _flushPendingPreviews() {
    _previewFlushScheduled = false;
    if (_pendingPreviews.isEmpty) return;
    final batch = List<_PendingPreviewRequest>.of(_pendingPreviews);
    _pendingPreviews.clear();

    final repository = _repository;
    if (repository == null || _mountedPreviews.isClosed) {
      for (final request in batch) {
        if (!request.completer.isCompleted) request.completer.complete();
      }
      return;
    }

    // Group mounted requests by video id. Unmounted callers finish at once.
    final grouped = <String, List<_PendingPreviewRequest>>{};
    final videoById = <String, VideoEvent>{};
    for (final request in batch) {
      if (!request.isMounted() || remainingValidity(request.video) != null) {
        if (!request.completer.isCompleted) request.completer.complete();
        continue;
      }
      final existing = _inFlight[request.video.id];
      if (existing != null) {
        unawaited(
          existing.whenComplete(() {
            if (!request.completer.isCompleted) request.completer.complete();
          }),
        );
        continue;
      }
      videoById[request.video.id] = request.video;
      (grouped[request.video.id] ??= <_PendingPreviewRequest>[]).add(request);
    }

    if (grouped.isEmpty) return;

    final ids = grouped.keys.toList(growable: false);
    const maxBatch = CommunityContentWarningConstants.batchLookupMaxVideos;
    for (var start = 0; start < ids.length; start += maxBatch) {
      final end = start + maxBatch < ids.length ? start + maxBatch : ids.length;
      final chunkIds = ids.sublist(start, end);
      final chunkGroups = <String, List<_PendingPreviewRequest>>{
        for (final id in chunkIds) id: grouped[id]!,
      };
      final chunkVideos = <String, VideoEvent>{
        for (final id in chunkIds) id: videoById[id]!,
      };
      unawaited(
        _runPreviewChunk(chunkIds, chunkVideos, chunkGroups, repository),
      );
    }
  }

  Future<void> _runPreviewChunk(
    List<String> chunkIds,
    Map<String, VideoEvent> videoById,
    Map<String, List<_PendingPreviewRequest>> groups,
    CommunityContentLabelRepository repository,
  ) async {
    Object? caughtError;
    StackTrace? caughtStack;
    try {
      if (_mountedPreviews.isClosed) return;
      await _mountedPreviews.withResource(() async {
        if (_mountedPreviews.isClosed) return;
        final liveVideos = <VideoEvent>[];
        final piggyback = <Future<void>>[];
        for (final id in chunkIds) {
          final requests = groups[id]!;
          final video = videoById[id]!;
          if (!requests.any((request) => request.isMounted())) continue;
          if (remainingValidity(video) != null) continue;
          final active = _inFlight[id];
          if (active != null) {
            piggyback.add(active);
            continue;
          }
          liveVideos.add(video);
        }

        if (liveVideos.length == 1) {
          await prefetch(liveVideos.single);
        } else if (liveVideos.length > 1) {
          await _fetchBatch(liveVideos, repository);
        }
        if (piggyback.isNotEmpty) {
          await Future.wait(piggyback);
        }
      });
    } on Object catch (error, stackTrace) {
      caughtError = error;
      caughtStack = stackTrace;
    } finally {
      for (final requests in groups.values) {
        for (final request in requests) {
          if (!request.completer.isCompleted) {
            if (caughtError != null) {
              request.completer.completeError(caughtError, caughtStack);
            } else {
              request.completer.complete();
            }
          }
        }
      }
    }
  }

  /// Checks a URL-only list preview on the list hydrator's own queue.
  ///
  /// Requests arriving within the same turn are coalesced into batched relay
  /// queries so list galleries do not serialize N per-video relay reads.
  Future<void> prefetchListThumbnail(VideoEvent video) {
    final active = _inFlight[video.id];
    if (active != null) return active;
    if (_repository == null ||
        _listThumbnails.isClosed ||
        remainingValidity(video) != null) {
      return Future<void>.value();
    }
    final completer = Completer<void>();
    _pendingListThumbnails.add(
      _PendingListRequest(video: video, completer: completer),
    );
    if (!_listFlushScheduled) {
      _listFlushScheduled = true;
      scheduleMicrotask(_flushPendingListThumbnails);
    }
    return completer.future;
  }

  void _flushPendingListThumbnails() {
    _listFlushScheduled = false;
    if (_pendingListThumbnails.isEmpty) return;
    final batch = List<_PendingListRequest>.of(_pendingListThumbnails);
    _pendingListThumbnails.clear();

    final repository = _repository;
    if (repository == null || _listThumbnails.isClosed) {
      for (final request in batch) {
        if (!request.completer.isCompleted) request.completer.complete();
      }
      return;
    }

    final grouped = <String, List<_PendingListRequest>>{};
    final videoById = <String, VideoEvent>{};
    for (final request in batch) {
      if (remainingValidity(request.video) != null) {
        if (!request.completer.isCompleted) request.completer.complete();
        continue;
      }
      final existing = _inFlight[request.video.id];
      if (existing != null) {
        unawaited(
          existing.whenComplete(() {
            if (!request.completer.isCompleted) request.completer.complete();
          }),
        );
        continue;
      }
      videoById[request.video.id] = request.video;
      (grouped[request.video.id] ??= <_PendingListRequest>[]).add(request);
    }

    if (grouped.isEmpty) return;

    final ids = grouped.keys.toList(growable: false);
    const maxBatch = CommunityContentWarningConstants.batchLookupMaxVideos;
    for (var start = 0; start < ids.length; start += maxBatch) {
      final end = start + maxBatch < ids.length ? start + maxBatch : ids.length;
      final chunkIds = ids.sublist(start, end);
      final chunkVideos = <String, VideoEvent>{
        for (final id in chunkIds) id: videoById[id]!,
      };
      final chunkGroups = <String, List<_PendingListRequest>>{
        for (final id in chunkIds) id: grouped[id]!,
      };
      unawaited(
        _runListChunk(chunkIds, chunkVideos, chunkGroups, repository),
      );
    }
  }

  Future<void> _runListChunk(
    List<String> chunkIds,
    Map<String, VideoEvent> videoById,
    Map<String, List<_PendingListRequest>> groups,
    CommunityContentLabelRepository repository,
  ) async {
    Object? caughtError;
    StackTrace? caughtStack;
    try {
      if (_listThumbnails.isClosed) return;
      await _listThumbnails.withSlot(() async {
        if (_listThumbnails.isClosed) return;
        final liveVideos = <VideoEvent>[];
        final piggyback = <Future<void>>[];
        for (final id in chunkIds) {
          final video = videoById[id]!;
          if (remainingValidity(video) != null) continue;
          final active = _inFlight[id];
          if (active != null) {
            piggyback.add(active);
            continue;
          }
          liveVideos.add(video);
        }

        if (liveVideos.length == 1) {
          await prefetch(liveVideos.single);
        } else if (liveVideos.length > 1) {
          await _fetchBatch(liveVideos, repository);
        }
        if (piggyback.isNotEmpty) {
          await Future.wait(piggyback);
        }
      });
    } on Object catch (error, stackTrace) {
      caughtError = error;
      caughtStack = stackTrace;
    } finally {
      for (final requests in groups.values) {
        for (final request in requests) {
          if (!request.completer.isCompleted) {
            if (caughtError != null) {
              request.completer.completeError(caughtError, caughtStack);
            } else {
              request.completer.complete();
            }
          }
        }
      }
    }
  }

  Future<void> _fetchBatch(
    List<VideoEvent> videos,
    CommunityContentLabelRepository repository,
  ) async {
    final completer = Completer<void>();
    // Prevent an unhandled-error report if no secondary caller joins _inFlight;
    // any caller that awaits completer.future still receives the error.
    completer.future.ignore();
    final trackedIds = <String>[];
    for (final video in videos) {
      if (!_inFlight.containsKey(video.id)) {
        _inFlight[video.id] = completer.future;
        trackedIds.add(video.id);
      }
    }
    try {
      await _executeBatch(videos, repository);
      completer.complete();
    } on Object catch (error, stackTrace) {
      completer.completeError(error, stackTrace);
      rethrow;
    } finally {
      for (final id in trackedIds) {
        if (identical(_inFlight[id], completer.future)) {
          final _ = _inFlight.remove(id);
        }
      }
    }
  }

  Future<void> _executeBatch(
    List<VideoEvent> videos,
    CommunityContentLabelRepository repository,
  ) async {
    final outcomes = await repository.communityLabelsForVideos(videos);
    if (_mountedPreviews.isClosed) return;

    var shouldNotify = false;
    final fetchedAt = _now();
    for (final video in videos) {
      final id = video.id;
      final outcome = outcomes[id];
      if (outcome == null) continue;
      if (!outcome.isComplete && outcome.labels.isEmpty) {
        Log.warning(
          'Community labels unavailable for video $id: '
          'CommunityLabelUnavailableException: '
          '${outcome.unavailableReason ?? 'aggregation degraded'}',
          name: 'CommunityContentLabelService',
          category: LogCategory.system,
        );
        continue;
      }

      final previous = _cache[id];
      if (previous == null && _cache.length >= _cacheMax) {
        _cache.remove(_cache.keys.first);
      }
      _cache[id] = _CommunityLabelCacheEntry(
        labels: outcome.labels,
        cachedAt: fetchedAt,
        isComplete: outcome.isComplete,
      );
      if (outcome.labels.isNotEmpty || previous?.isComplete == false) {
        shouldNotify = true;
      }
    }
    if (shouldNotify && hasListeners) {
      notifyListeners();
    }
  }

  Future<void> _fetch(
    VideoEvent video,
    CommunityContentLabelRepository repository,
  ) async {
    final id = video.id;
    Set<String> labels;
    var isComplete = true;
    try {
      labels = await repository.communityLabelsForVideo(video);
    } on CommunityLabelUnavailableException catch (error) {
      labels = error.confirmedLabels;
      if (labels.isEmpty) {
        // Nothing is cached, so previews gated on this video stay hidden.
        Log.warning(
          'Community labels unavailable for video $id: $error',
          name: 'CommunityContentLabelService',
          category: LogCategory.system,
        );
        return;
      }
      isComplete = false;
    }

    if (_mountedPreviews.isClosed) return;
    final previous = _cache[id];
    if (previous == null && _cache.length >= _cacheMax) {
      _cache.remove(_cache.keys.first);
    }
    _cache[id] = _CommunityLabelCacheEntry(
      labels: labels,
      cachedAt: _now(),
      isComplete: isComplete,
    );
    // Initial empty reads need no feed-wide rebuild. A completed retry can
    // uncover a mounted preview even if the new label set is empty.
    if ((labels.isNotEmpty || previous?.isComplete == false) && hasListeners) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_mountedPreviews.close());
    _listThumbnails.close();
    for (final request in _pendingPreviews) {
      if (!request.completer.isCompleted) request.completer.complete();
    }
    _pendingPreviews.clear();
    for (final request in _pendingListThumbnails) {
      if (!request.completer.isCompleted) request.completer.complete();
    }
    _pendingListThumbnails.clear();
    super.dispose();
  }

  /// Community labels for [video] that should surface a warning for the
  /// current viewer.
  ///
  /// Returns the cached crossed-threshold labels minus any the viewer set to
  /// [ContentFilterPreference.show]. Empty until [prefetch] completes.
  Set<String> warnLabelsFor(VideoEvent video) {
    final cached = _cache[video.id];
    if (cached == null ||
        cached.labels.isEmpty ||
        remainingValidity(video) == null) {
      return const {};
    }
    return cached.labels.where((value) {
      final label = ContentLabel.fromValue(value);
      if (label == null) return true;
      return _contentFilterService.getPreference(label) !=
          ContentFilterPreference.show;
    }).toSet();
  }
}

/// A bounded source of list thumbnail batch requests.
class _LabelLookupQueue {
  final _slots = Pool(CommunityContentWarningConstants.previewLookupSlots);

  bool get isClosed => _slots.isClosed;

  Future<void> withSlot(Future<void> Function() read) =>
      _slots.withResource(read);

  void close() => unawaited(_slots.close());
}

class _PendingPreviewRequest {
  const _PendingPreviewRequest({
    required this.video,
    required this.isMounted,
    required this.completer,
  });

  final VideoEvent video;
  final bool Function() isMounted;
  final Completer<void> completer;
}

class _PendingListRequest {
  const _PendingListRequest({
    required this.video,
    required this.completer,
  });

  final VideoEvent video;
  final Completer<void> completer;
}

class _CommunityLabelCacheEntry {
  const _CommunityLabelCacheEntry({
    required this.labels,
    required this.cachedAt,
    required this.isComplete,
  });

  final Set<String> labels;
  final DateTime cachedAt;
  final bool isComplete;
}
