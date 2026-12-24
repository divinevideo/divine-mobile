// ABOUTME: Service for managing and tracking hashtags from video events
// ABOUTME: Provides hashtag statistics, trending data, and filtered video queries

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:openvine/services/video_event_service.dart';

/// Model for hashtag statistics
/// REFACTORED: Removed ChangeNotifier - now uses pure state management via Riverpod
class HashtagVideoStats {
  HashtagVideoStats({
    required this.hashtag,
    required this.videoCount,
    required this.recentVideoCount,
    required this.firstSeen,
    required this.lastSeen,
    required this.uniqueAuthors,
  });
  final String hashtag;
  final int videoCount;
  final int recentVideoCount; // Videos in last 24 hours
  final DateTime firstSeen;
  final DateTime lastSeen;
  final Set<String> uniqueAuthors;

  int get authorCount => uniqueAuthors.length;

  // Calculate trending score based on recency and engagement
  double get trendingScore {
    final recencyWeight = recentVideoCount / videoCount;
    final engagementWeight = authorCount / 100; // Normalize by 100 authors
    final hoursSinceLastSeen = clock.now().difference(lastSeen).inHours;
    final freshnessWeight = hoursSinceLastSeen < 24
        ? 1.0
        : 1.0 / (hoursSinceLastSeen / 24);

    return (recencyWeight * 0.5 +
            engagementWeight * 0.3 +
            freshnessWeight * 0.2) *
        100;
  }
}

/// Service for managing hashtag data and statistics
/// REFACTORED: Removed ChangeNotifier - now uses pure state management via Riverpod
class HashtagService {
  HashtagService(this._videoService, {bool isForeground = true})
    : _foreground = isForeground {
    _updateHashtagStats();
    _videoService.addListener(_scheduleRefresh);
  }

  final VideoEventService _videoService;

  /// The screens showing each hashtag. Several can show the same one.
  final Map<String, Set<Object>> _viewers = {};
  final Map<String, HashtagVideoStats> _hashtagStats = {};
  List<_HashtagVideoSnapshot>? _snapshot;
  DateTime? _nextAgeChange;
  Timer? _refreshTimer;
  (int, int, int)? _lastSourceCounts;
  bool _dirty = true;
  bool _foreground;
  bool _disposed = false;

  void dispose() {
    _disposed = true;
    _refreshTimer?.cancel();
    _videoService.removeListener(_scheduleRefresh);
  }

  /// Suspends background aggregation; returning refreshes from current videos.
  void setForeground({required bool foreground}) {
    if (_disposed || _foreground == foreground) return;
    _foreground = foreground;
    _refreshTimer?.cancel();
    _refreshTimer = null;
    if (foreground) {
      _dirty = true;
      _updateHashtagStats();
    }
  }

  /// Refreshes statistics if the videos or their recency have changed.
  void refreshHashtagStats() {
    _dirty = true;
    _updateHashtagStats();
  }

  void _scheduleRefresh() {
    if (_disposed) return;
    _dirty = true;
    if (!_foreground) return;
    // Relay deliveries arrive on separate event-loop turns. A trailing frame
    // window coalesces that burst; a query still refreshes immediately.
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 16), () {
      _refreshTimer = null;
      _updateHashtagStats();
    });
  }

  bool _matchesSnapshot(List<_HashtagVideoSnapshot> next) {
    final previous = _snapshot;
    if (previous == null || previous.length != next.length) return false;
    for (var i = 0; i < next.length; i++) {
      final before = previous[i];
      final after = next[i];
      if (before.id != after.id ||
          before.author != after.author ||
          before.createdAt != after.createdAt ||
          !listEquals(before.hashtags, after.hashtags)) {
        return false;
      }
    }
    return true;
  }

  void _updateHashtagStats() {
    if (_disposed || !_foreground) return;
    _refreshTimer?.cancel();
    _refreshTimer = null;
    final now = clock.now();
    // Cache clearing intentionally emits no notification. Counts detect that
    // invalidation without copying the cached video lists on every query.
    final counts = (
      _videoService.getEventCount(SubscriptionType.discovery),
      _videoService.getEventCount(SubscriptionType.homeFeed),
      _videoService.getEventCount(SubscriptionType.hashtag),
    );
    if (counts != _lastSourceCounts) _dirty = true;
    final ageChange = _nextAgeChange;
    if (!_dirty && (ageChange == null || now.isBefore(ageChange))) return;
    final allVideos = <VideoEvent>{
      ..._videoService.discoveryVideos,
      ..._videoService.homeFeedVideos,
      if (_videoService.getEventCount(SubscriptionType.hashtag) > 0)
        ..._videoService.getVideos(SubscriptionType.hashtag),
    };
    final next = [
      for (final video in allVideos)
        (
          id: video.id,
          author: video.pubkey,
          createdAt: video.createdAt,
          hashtags: List<String>.of(video.hashtags),
        ),
    ];
    if (_matchesSnapshot(next) &&
        (ageChange == null || now.isBefore(ageChange))) {
      _dirty = false;
      _lastSourceCounts = counts;
      return;
    }

    final cutoff = now.subtract(const Duration(hours: 24));
    final accumulated = <String, _HashtagAccumulator>{};
    DateTime? nextAgeChange;
    for (final video in next) {
      final time = DateTime.fromMillisecondsSinceEpoch(video.createdAt * 1000);
      final recent = time.isAfter(cutoff);
      if (recent) {
        final boundary = time.add(const Duration(hours: 24));
        if (nextAgeChange == null || boundary.isBefore(nextAgeChange)) {
          nextAgeChange = boundary;
        }
      }
      for (final hashtag in video.hashtags) {
        if (hashtag.isEmpty) continue;
        (accumulated[hashtag] ??= _HashtagAccumulator(
          hashtag,
          time,
        )).add(video.author, time, recent: recent);
      }
    }
    _hashtagStats
      ..clear()
      ..addAll({
        for (final entry in accumulated.entries)
          entry.key: entry.value.freeze(),
      });
    _snapshot = next;
    _nextAgeChange = nextAgeChange;
    _dirty = false;
    _lastSourceCounts = counts;
  }

  /// Get all hashtags sorted by video count
  List<String> get allHashtags {
    _updateHashtagStats();
    final sorted = _hashtagStats.entries.toList()
      ..sort((a, b) => b.value.videoCount.compareTo(a.value.videoCount));
    return sorted.map((e) => e.key).toList();
  }

  /// Get trending hashtags based on trending score
  List<String> getTrendingHashtags({int limit = 25}) {
    _updateHashtagStats();
    final sorted = _hashtagStats.entries.toList()
      ..sort((a, b) => b.value.trendingScore.compareTo(a.value.trendingScore));
    return sorted.take(limit).map((e) => e.key).toList();
  }

  /// Get statistics for a specific hashtag
  HashtagVideoStats? getHashtagStats(String hashtag) {
    _updateHashtagStats();
    return _hashtagStats[hashtag];
  }

  /// Get editor's picks - curated selection of interesting hashtags
  List<String> getEditorsPicks({int limit = 25}) {
    _updateHashtagStats();
    // For now, return hashtags with good engagement (multiple authors)
    final sorted =
        _hashtagStats.entries
            .where(
              (e) => e.value.authorCount >= 3,
            ) // At least 3 different authors
            .toList()
          ..sort((a, b) => b.value.authorCount.compareTo(a.value.authorCount));
    return sorted.take(limit).map((e) => e.key).toList();
  }

  /// Get videos for specific hashtags
  List<VideoEvent> getVideosByHashtags(List<String> hashtags) =>
      _videoService.getVideoEventsByHashtags(hashtags);

  /// Keeps the relay request for [hashtag] until [viewer] is removed again.
  void addViewer(String hashtag, Object viewer) =>
      (_viewers[hashtag] ??= Set.identity()).add(viewer);

  /// Ends the relay request for [hashtag] if [viewer] was the last to show it.
  void removeViewer(String hashtag, Object viewer) {
    final viewers = _viewers[hashtag];
    if (viewers == null || !viewers.remove(viewer) || viewers.isNotEmpty) {
      return;
    }
    _viewers.remove(hashtag);
    _videoService.unsubscribeFromHashtagVideos(hashtag);
  }

  /// Subscribe to videos with specific hashtags
  ///
  /// A subscription that is already open is reused. Set [refresh] to ask the
  /// relays again instead.
  Future<void> subscribeToHashtagVideos(
    List<String> hashtags, {
    int limit = 50,
    int? until,
    bool refresh = false,
  }) => _videoService.subscribeToVideoFeed(
    subscriptionType: SubscriptionType.hashtag,
    hashtags: hashtags,
    limit: limit,
    until: until,
    replace: false, // Don't replace - support multiple hashtag subscriptions
    force: refresh,
  );

  /// Search hashtags by prefix
  List<String> searchHashtags(String query) {
    _updateHashtagStats();
    if (query.isEmpty) return [];

    final lowercase = query.toLowerCase();
    return _hashtagStats.keys
        .where((tag) => tag.toLowerCase().contains(lowercase))
        .toList()
      ..sort((a, b) {
        // Prioritize exact matches and prefix matches
        final aLower = a.toLowerCase();
        final bLower = b.toLowerCase();

        if (aLower == lowercase) return -1;
        if (bLower == lowercase) return 1;
        if (aLower.startsWith(lowercase) && !bLower.startsWith(lowercase)) {
          return -1;
        }
        if (!aLower.startsWith(lowercase) && bLower.startsWith(lowercase)) {
          return 1;
        }

        // Then sort by popularity
        return _hashtagStats[b]!.videoCount.compareTo(
          _hashtagStats[a]!.videoCount,
        );
      });
  }
}

typedef _HashtagVideoSnapshot = ({
  String id,
  String author,
  int createdAt,
  List<String> hashtags,
});

class _HashtagAccumulator {
  _HashtagAccumulator(this.hashtag, DateTime time)
    : firstSeen = time,
      lastSeen = time;

  final String hashtag;
  final authors = <String>{};
  int videoCount = 0;
  int recentVideoCount = 0;
  DateTime firstSeen;
  DateTime lastSeen;

  void add(String author, DateTime time, {required bool recent}) {
    videoCount++;
    if (recent) recentVideoCount++;
    authors.add(author);
    if (time.isBefore(firstSeen)) firstSeen = time;
    if (time.isAfter(lastSeen)) lastSeen = time;
  }

  HashtagVideoStats freeze() => HashtagVideoStats(
    hashtag: hashtag,
    videoCount: videoCount,
    recentVideoCount: recentVideoCount,
    firstSeen: firstSeen,
    lastSeen: lastSeen,
    uniqueAuthors: Set.unmodifiable(authors),
  );
}
