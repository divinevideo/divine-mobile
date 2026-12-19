// ABOUTME: Passive cache of community content-warning labels per video (#4771).
// ABOUTME: Prefetches crossed-threshold labels and exposes warn labels sync.

import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/content_filter_service.dart';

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

  /// Maximum cached videos; oldest-inserted evicted first so a long session
  /// can't grow the map without bound.
  static const _cacheMax = 500;
  static const _cacheTtl = Duration(minutes: 5);

  /// Remaining lifetime of a successful lookup, including an empty answer.
  /// Pending, unavailable or expired answers have no lifetime.
  Duration? remainingValidity(VideoEvent video) {
    final cached = _cache[video.id];
    if (cached == null) return null;
    final remaining = _cacheTtl - _now().difference(cached.cachedAt);
    return remaining > Duration.zero ? remaining : null;
  }

  /// Shares an in-flight lookup so callers can await even an empty answer
  /// without rebuilding every listener in the feed.
  Future<void> prefetch(VideoEvent video) {
    final repository = _repository;
    if (repository == null || remainingValidity(video) != null) {
      return Future<void>.value();
    }
    return _inFlight.putIfAbsent(
      video.id,
      () => _fetch(video, repository).whenComplete(() {
        final _ = _inFlight.remove(video.id);
      }),
    );
  }

  Future<void> _fetch(
    VideoEvent video,
    CommunityContentLabelRepository repository,
  ) async {
    final id = video.id;
    try {
      final labels = await repository.communityLabelsForVideo(video);
      if (_cache.length >= _cacheMax) {
        _cache.remove(_cache.keys.first);
      }
      _cache[id] = _CommunityLabelCacheEntry(labels: labels, cachedAt: _now());
      // Only notify when something visible changed. Empty is the common
      // case while scrolling; notifying then would rebuild every mounted
      // feed item for nothing.
      // The account may have replaced this service during the read.
      if (labels.isNotEmpty && hasListeners) {
        notifyListeners();
      }
    } on CommunityLabelUnavailableException {
      // Degraded (transient relay/identity failure): leave the video
      // uncached so the next prefetch retries, rather than freezing an empty
      // "no warnings" that would suppress a real warning for the session.
    }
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

class _CommunityLabelCacheEntry {
  const _CommunityLabelCacheEntry({
    required this.labels,
    required this.cachedAt,
  });

  final Set<String> labels;
  final DateTime cachedAt;
}
