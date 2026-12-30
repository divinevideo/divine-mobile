// ABOUTME: Merges paged video streams from badge-holder author chunks.

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:videos_repository/src/video_visibility_policy.dart';

/// Fetches holder videos across any number of authors without dropping groups
/// after Funnelcake's 200-author request limit.
class BadgeVideoPager {
  /// Creates a pager for a snapshot of [authors].
  ///
  /// [beforePage] is awaited before each page, so [isVisible] and [isSeen]
  /// read settled state. [isSeen] is asked only about videos [isVisible]
  /// accepts; one it matches is left out and sets [seenVideosHidden].
  /// [prepareSeen] loads history for each batch before it enters the buffer.
  /// [maxHiddenPerPage] bounds how many videos may be left out while filling
  /// one page; reaching it with nothing to show ends the pager.
  BadgeVideoPager({
    required FunnelcakeApiClient client,
    required List<String> authors,
    required List<VideoEvent> Function(List<VideoStats>) transform,
    Set<FeedHiddenReason>? hiddenReasons,
    bool Function(VideoEvent)? isVisible,
    bool Function(VideoEvent)? isSeen,
    Future<void> Function()? beforePage,
    Future<void> Function(Iterable<String>)? prepareSeen,
    int? maxHiddenPerPage,
    int? before,
  }) : _client = client,
       _transform = transform,
       _hiddenReasons = hiddenReasons ?? const {},
       _isVisible = isVisible,
       _isSeen = isSeen,
       _beforePage = beforePage,
       _prepareSeen = prepareSeen,
       _maxHiddenPerPage = maxHiddenPerPage,
       _before =
           before ?? DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 + 1,
       _chunks = [
         for (var i = 0; i < authors.length; i += 200)
           _AuthorChunk(authors.skip(i).take(200).toList(growable: false)),
       ];

  final FunnelcakeApiClient _client;
  final List<VideoEvent> Function(List<VideoStats>) _transform;
  final Set<FeedHiddenReason> _hiddenReasons;

  /// Re-checked when a buffered video is served. [_transform] filters at
  /// fetch time, and a chunk buffers up to 100 videos, so an author blocked
  /// after the fetch would otherwise come back on a later page.
  final bool Function(VideoEvent)? _isVisible;
  final bool Function(VideoEvent)? _isSeen;
  final Future<void> Function()? _beforePage;
  final Future<void> Function(Iterable<String>)? _prepareSeen;
  final int? _maxHiddenPerPage;
  final int _before;
  final List<_AuthorChunk> _chunks;
  final Set<String> _seen = {};
  Future<void> _tail = Future<void>.value();
  bool _seenVideosHidden = false;

  /// Whether a page has left out a video the viewer has already seen.
  ///
  /// An empty first page with this set means every video the pager read was
  /// seen or hidden, not that these authors posted nothing.
  bool get seenVideosHidden => _seenVideosHidden;

  /// Rules that excluded candidates during pager reads.
  Set<FeedHiddenReason> get hiddenReasons => Set.unmodifiable(_hiddenReasons);

  /// Whether a chunk still has buffered or unread videos.
  bool get hasMore =>
      _chunks.any((chunk) => chunk.buffer.isNotEmpty || !chunk.exhausted);

  /// Returns the next [limit] public, visible videos.
  ///
  /// Videos merge in recency order.
  ///
  /// Calls are served one at a time. Following can ask for a page while a
  /// refresh is still loading the first one, and two walks over the same
  /// chunk would read one offset twice and skip the next one.
  Future<List<VideoEvent>> loadMore({int limit = 25}) {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    final page = _tail.then((_) async {
      await _beforePage?.call();
      return _loadPage(limit);
    });
    _tail = page.then<void>((_) {}, onError: (Object _) {});
    return page;
  }

  Future<List<VideoEvent>> _loadPage(int limit) async {
    final result = <VideoEvent>[];
    var hidden = 0;
    while (result.length < limit) {
      // Walk 200-author chunks serially to bound concurrent server requests.
      // Total request cost still grows with the number of author chunks.
      try {
        for (final chunk in _chunks) {
          await _ensureCandidate(chunk);
        }
      } on Object {
        // Videos already taken from a buffer cannot be returned later, so a
        // failed refill ends the page early; the next call retries it.
        if (result.isEmpty) rethrow;
        break;
      }
      _AuthorChunk? newestChunk;
      for (final chunk in _chunks) {
        if (chunk.buffer.isEmpty) continue;
        final candidate = chunk.buffer.first;
        final current = newestChunk?.buffer.first;
        // The server orders each chunk by the event's own created_at, not the
        // published_at that createdAt prefers; merging on any other clock
        // lets an edited video hold back the rest of its chunk.
        if (current == null ||
            candidate.nostrCreatedAt > current.nostrCreatedAt ||
            (candidate.nostrCreatedAt == current.nostrCreatedAt &&
                candidate.id.compareTo(current.id) > 0)) {
          newestChunk = chunk;
        }
      }
      if (newestChunk == null) break;
      final video = newestChunk.buffer.removeAt(0);
      final visible = _isVisible?.call(video) ?? true;
      final seen = visible && (_isSeen?.call(video) ?? false);
      if (!visible || seen) {
        if (seen) _seenVideosHidden = true;
        hidden++;
        final maxHidden = _maxHiddenPerPage;
        if (maxHidden != null && hidden >= maxHidden) {
          // Nothing visible this far back ends the pager rather than leaving
          // an empty page that claims more.
          if (result.isEmpty) {
            for (final chunk in _chunks) {
              chunk
                ..buffer.clear()
                ..exhausted = true;
            }
          }
          break;
        }
        continue;
      }
      if (_seen.add(video.feedDedupKey)) result.add(video);
    }
    return result;
  }

  Future<void> _ensureCandidate(_AuthorChunk chunk) async {
    while (chunk.buffer.isEmpty && !chunk.exhausted) {
      final response = await _client.getVideosByAuthors(
        authors: chunk.authors,
        limit: 100,
        offset: chunk.offset,
        before: _before,
      );
      await _prepareSeen?.call(response.videos.map((video) => video.id));
      chunk.offset += response.serverItemCount;
      chunk.buffer.addAll(_transform(response.videos));
      if (response.hasMore != true || response.serverItemCount == 0) {
        chunk.exhausted = true;
      }
    }
  }
}

class _AuthorChunk {
  _AuthorChunk(this.authors);

  final List<String> authors;
  final List<VideoEvent> buffer = [];
  int offset = 0;
  bool exhausted = false;
}
