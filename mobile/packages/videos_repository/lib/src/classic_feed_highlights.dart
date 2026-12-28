// ABOUTME: Offers a few editorial originals during Home's Classics warmup.
// ABOUTME: A missed opportunity leaves the existing playback queue intact.

part of 'classic_feed_session.dart';

/// Optional, session-local selection from a single curated list.
///
/// The warmup reader returns null outside the opening experience. The loader
/// supplies editorial picks that passed the viewer's normal Home filters.
class ClassicFeedHighlights {
  /// Creates a fresh selection for one account's Home session.
  ClassicFeedHighlights({
    required List<String>? Function() warmupViews,
    required Future<List<VideoEvent>> Function() load,
  }) : _warmupViews = warmupViews,
       _load = load;

  final List<String>? Function() _warmupViews;
  final Future<List<VideoEvent>> Function() _load;
  static const _positions = {13, 20, 27};
  final _placed = <String>{};
  final _authors = <String>{};
  final _usedPositions = <int>{};
  List<VideoEvent> _pool = const [];
  bool _requested = false;
  VideoEvent? _upcoming;

  // At most one pick can be waiting between the prepared neighbour and the
  // next opportunity. A filtered Classic must not pull it into an earlier slot.
  void _checkUpcoming(List<VideoEvent> videos) {
    final pick = _upcoming;
    if (pick == null) return;
    final index = videos.indexWhere((v) => v.feedDedupKey == pick.feedDedupKey);
    if (index >= 0) {
      final watched = _warmupViews();
      if (watched != null &&
          !watched.contains(pick.feedDedupKey) &&
          _positions.contains(index + 1) &&
          videos[index].id == pick.id &&
          videos.take(index).where((v) => v.isVerifiedArchive).length >= 12) {
        return;
      }
      videos.removeAt(index);
    }
    _upcoming = null;
  }

  bool _contains(VideoEvent video) => _placed.contains(video.feedDedupKey);

  Future<void> _prefetch() async {
    try {
      _pool = await _load().timeout(const Duration(seconds: 5));
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not load editorial originals, keeping Classics',
        name: 'ClassicFeedHighlights',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  VideoEvent? _pick({
    required int insertAt,
    required List<VideoEvent> queue,
    required Map<String, ClassicFeedInteraction> interactions,
    required List<VideoEvent> Function(List<VideoEvent>) filter,
  }) {
    final position = insertAt + 1;
    if (position < 7 || position > 27) return null;
    final watched = _warmupViews();
    if (watched == null) return null;
    // Off the startup path. Completion never mutates a live queue.
    if (!_requested) {
      _requested = true;
      unawaited(_prefetch());
    }
    if (!_positions.contains(position) ||
        !_usedPositions.add(position) ||
        _pool.isEmpty ||
        insertAt > queue.length ||
        queue.take(insertAt).where((v) => v.isVerifiedArchive).length < 12) {
      return null;
    }

    final used = {..._placed};
    final authors = {..._authors};
    for (final video in _pool) {
      if (watched.contains(video.feedDedupKey)) {
        used.add(video.feedDedupKey);
        authors.add(video.pubkey);
      }
    }
    if (used.length >= _positions.length) return null;
    final seen = {...used, for (final video in queue) video.feedDedupKey};
    VideoEvent? best;
    var bestScore = 0;
    for (final video in filter(_pool)) {
      if (seen.contains(video.feedDedupKey) ||
          authors.contains(video.pubkey) ||
          video.videoUrl == null ||
          video.isVerifiedArchive ||
          video.isArchiveVerificationUnknown ||
          video.isOriginalVine ||
          video.isFromVineYears ||
          video.isRepost ||
          video.isFlaggedContent ||
          video.warnLabels.isNotEmpty ||
          video.contentWarningLabels.isNotEmpty ||
          video.rawTags.containsKey('ai_source')) {
        continue;
      }
      final score = _score(video, queue.take(insertAt - 1), interactions);
      // Break ties in editorial order. Leave the slot alone if every
      // remaining match has negative feedback.
      if (score > bestScore || (best == null && score == 0)) {
        best = video;
        bestScore = score;
      }
    }
    if (best != null) {
      _upcoming = best;
      _placed.add(best.feedDedupKey);
      _authors.add(best.pubkey);
    }
    return best;
  }

  static Iterable<String> _topics(VideoEvent video) => video.categories
      .followedBy(video.hashtags)
      .map((topic) => topic.trim().toLowerCase())
      .where((topic) => topic.isNotEmpty)
      .take(12);

  static int _score(
    VideoEvent candidate,
    Iterable<VideoEvent> reached,
    Map<String, ClassicFeedInteraction> interactions,
  ) {
    final topics = _topics(candidate).toSet();
    var score = 0;
    for (final video in reached) {
      final signal = interactions[video.id]?.signal;
      if (signal == null) continue;
      final sameSound =
          video.audioEventId != null &&
          video.audioEventId == candidate.audioEventId;
      if (!sameSound && !_topics(video).any(topics.contains)) continue;
      score += switch (signal) {
        ClassicFeedSignal.positive => 3,
        ClassicFeedSignal.replay => 2,
        ClassicFeedSignal.completed => 1,
        ClassicFeedSignal.skip => -1,
        ClassicFeedSignal.less => -3,
      };
    }
    return score;
  }
}
