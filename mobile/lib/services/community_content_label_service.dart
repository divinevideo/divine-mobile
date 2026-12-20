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
    // Each widget owns its queued request. A different widget still needs a
    // lookup if the first unmounts. Once admitted, prefetch shares live reads.
    return _mountedPreviews.withResource(() async {
      if (isMounted()) await prefetch(video);
    });
  }

  /// Checks a URL-only list preview on the list hydrator's own queue.
  Future<void> prefetchListThumbnail(VideoEvent video) {
    final active = _inFlight[video.id];
    if (active != null) return active;
    if (_repository == null ||
        _listThumbnails.isClosed ||
        remainingValidity(video) != null) {
      return Future<void>.value();
    }
    // Register only after admission so playback can start a lookup for a
    // video already waiting in the gallery queue.
    return _listThumbnails.run(video.id, () => prefetch(video));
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

/// A bounded source of preview requests. The network deadline starts after
/// admission, and queued reads share their result for the same video.
class _LabelLookupQueue {
  final _slots = Pool(CommunityContentWarningConstants.previewLookupSlots);
  final _pending = <String, Future<void>>{};

  bool get isClosed => _slots.isClosed;

  Future<void> run(String id, Future<void> Function() read) =>
      _pending.putIfAbsent(
        id,
        () => _slots.withResource(read).whenComplete(() {
          final _ = _pending.remove(id);
        }),
      );

  void close() => unawaited(_slots.close());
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
