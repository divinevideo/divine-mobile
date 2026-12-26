// ABOUTME: Uses recommendation order for unseen videos in a fullscreen source.
// ABOUTME: Keeps the original source responsible for membership and pagination.

import 'dart:async';

import 'package:feed_repository/feed_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/video_identity.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// Loads videos in recommendation order, seeded by the given video id when it
/// is not null. Only their order is used; an empty list clears the ranking.
typedef PlaybackRankingLoader = Future<List<VideoEvent>> Function(
  String? seedVideoId,
);

/// Reorders available source videos while preserving reached and prepared clips.
class RankedPlaybackFeedRepository implements FeedRepository {
  /// Ranks [sourceRepository]'s videos for [source] around [initialVideoId].
  ///
  /// [feedback] reseeds or refreshes the ranking only for videos the viewer
  /// has reached. Any [privacyChanges] event revokes ranking for good.
  RankedPlaybackFeedRepository({
    required ViewSource source,
    required FeedRepository sourceRepository,
    required String initialVideoId,
    required PlaybackRankingLoader loadRanking,
    String? initialStableId,
    Stream<ClassicFeedFeedback>? feedback,
    Stream<void>? privacyChanges,
  }) : _source = source,
       _sourceRepository = sourceRepository,
       _initialVideoId = initialVideoId,
       _initialStableId = initialStableId,
       _loadRanking = loadRanking,
       _seedVideoId = initialVideoId {
    _feedback = feedback?.listen(_recordFeedback);
    _privacy = privacyChanges?.listen((_) => revokeRanking());
  }

  final ViewSource _source;
  final FeedRepository _sourceRepository;
  final String _initialVideoId;
  final String? _initialStableId;
  final PlaybackRankingLoader _loadRanking;
  final _videos = BehaviorSubject<List<VideoEvent>>.seeded(const []);
  final _reachedIds = <String>{};
  final _sourceEnded = Completer<void>();
  StreamSubscription<List<VideoEvent>>? _sourceSubscription;
  StreamSubscription<ClassicFeedFeedback>? _feedback;
  StreamSubscription<void>? _privacy;
  List<VideoEvent> _sourceVideos = const [];
  List<VideoEvent>? _filterInput;
  bool _filterResultWasEmpty = false;
  List<VideoEvent>? _playableVideos;
  List<String> _ranking = const [];
  String? _seedVideoId;
  int? _furthestIndex;
  bool _rankingInFlight = false;
  bool _rankingRefreshPending = false;
  bool _disposed = false;
  bool _revoked = false;

  @override
  Stream<List<VideoEvent>> watchView(ViewSource source) {
    if (!_disposed) {
      _sourceSubscription ??= _sourceRepository
          .watchView(_source)
          .listen(
            _acceptSource,
            onError: _videos.addError,
            onDone: _onSourceDone,
          );
    }
    return _videos.stream;
  }

  @override
  Stream<bool> watchHasMore(ViewSource source) => _sourceRepository
      .watchHasMore(_source)
      .takeUntil(_sourceEnded.future.asStream());

  void _onSourceDone() {
    _sourceEnded.complete();
    _closeIfTerminallyEmpty();
  }

  void _closeIfTerminallyEmpty() {
    final finalListWasFiltered = identical(_filterInput, _videos.value);
    if (_sourceEnded.isCompleted &&
        !_videos.isClosed &&
        (_sourceVideos.isEmpty ||
            (finalListWasFiltered && _filterResultWasEmpty))) {
      unawaited(_videos.close());
    }
  }

  void _acceptSource(List<VideoEvent> videos) {
    _sourceVideos = videos;
    if (_furthestIndex == null) {
      _videos.add(videos);
      final anchor = indexOfVideoIdentity(
        videos,
        videoId: _initialVideoId,
        stableId: _initialStableId,
      );
      if (anchor < 0) return;
      _furthestIndex = anchor;
      _seedVideoId = videos[anchor].id;
      _reachedIds.add(videos[anchor].id);
      _refreshRankingDetached();
      return;
    }
    _reorder();
  }

  void _reorder() {
    final furthest = _furthestIndex;
    if (_disposed || _videos.isClosed || furthest == null) return;
    final previous = _videos.value;
    final candidates = {
      for (final video in _sourceVideos) video.feedDedupKey: video,
    };
    final reached = previous
        .take(furthest + 1)
        .map((video) => candidates.remove(video.feedDedupKey))
        .nonNulls
        .toList();
    final next = _nextPlayableVideo(previous, furthest);
    final prepared = next == null ? null : candidates.remove(next.feedDedupKey);
    final ranked = _ranking.map(candidates.remove).nonNulls.toList();
    _furthestIndex = reached.length - 1;
    _videos.add(
      List.unmodifiable([
        ...reached,
        ?prepared,
        ...ranked,
        ...candidates.values,
      ]),
    );
  }

  VideoEvent? _nextPlayableVideo(List<VideoEvent> previous, int furthest) {
    final playable = _playableVideos;
    if (playable != null && furthest >= 0) {
      final boundary = previous[furthest].feedDedupKey;
      final index = playable.indexWhere(
        (video) => video.feedDedupKey == boundary,
      );
      if (index >= 0) return playable.elementAtOrNull(index + 1);
    }
    return previous.elementAtOrNull(furthest + 1);
  }

  /// Records the bloc's filter result for this repository's latest list, and
  /// ends the feed once a finished source has nothing playable.
  void recordFilterResult(List<VideoEvent> source, List<VideoEvent> playable) {
    _filterInput = source;
    _filterResultWasEmpty = playable.isEmpty;
    _closeIfTerminallyEmpty();
  }

  /// Records the queue and active clip after filtering or direct removal.
  void updatePlayableVideos(List<VideoEvent> videos, VideoEvent? activeVideo) {
    _playableVideos = videos;
    // Removing the active clip can start its successor at the same page index.
    if (activeVideo != null) activateVideo(activeVideo);
  }

  @override
  Future<void> loadMore(ViewSource source) async {
    if (_disposed || _sourceEnded.isCompleted) return;
    try {
      await _sourceRepository.loadMore(_source);
      if (!_sourceEnded.isCompleted && _furthestIndex != null) {
        await _refreshRankingReported();
      }
    } on Exception catch (error, stackTrace) {
      if (_disposed) return;
      Log.warning(
        'Playback source page unavailable for ${_source.runtimeType} '
        '(${error.runtimeType})',
        name: 'RankedPlaybackFeedRepository',
        category: LogCategory.video,
        stackTrace: stackTrace,
      );
    } finally {
      if (!_disposed && !_sourceEnded.isCompleted) _videos.add(_videos.value);
    }
  }

  void _refreshRankingDetached() => unawaited(_refreshRankingReported());

  /// Refreshes the ranking and completes once it settles, whether or not it
  /// failed; a failure goes through [runDetached] rather than to the caller.
  Future<void> _refreshRankingReported() {
    final refresh = _refreshRanking();
    runDetached(
      refresh,
      'refresh playback ranking',
      logName: 'RankedPlaybackFeedRepository',
      category: LogCategory.video,
    );
    return refresh.then<void>(
      (_) {},
      // runDetached has logged and, if reportable, reported it.
      onError: (Object _, StackTrace _) {},
    );
  }

  Future<void> _refreshRanking() async {
    if (_disposed || _revoked) return;
    if (_rankingInFlight) {
      _rankingRefreshPending = true;
      return;
    }
    _rankingInFlight = true;
    try {
      do {
        _rankingRefreshPending = false;
        await _loadLatestRanking();
      } while (_rankingRefreshPending && !_disposed && !_revoked);
    } finally {
      _rankingInFlight = false;
    }
  }

  Future<void> _loadLatestRanking() async {
    try {
      final ranked = await _loadRanking(_seedVideoId);
      if (_disposed || _revoked || _rankingRefreshPending) return;
      _ranking = ranked.map((video) => video.feedDedupKey).toList();
      _reorder();
    } on Exception catch (error, stackTrace) {
      if (_disposed) return;
      Log.warning(
        'Playback recommendations unavailable for ${_source.runtimeType} '
        '(${error.runtimeType})',
        name: 'RankedPlaybackFeedRepository',
        category: LogCategory.video,
        stackTrace: stackTrace,
      );
    }
  }

  /// Marks [video] reached: later reorders keep it and every clip above it in
  /// place, and its feedback can reseed the ranking.
  void activateVideo(VideoEvent video) {
    final furthest = _furthestIndex;
    if (furthest == null) return;
    final index = _videos.value.indexWhere(
      (candidate) => candidate.feedDedupKey == video.feedDedupKey,
    );
    if (index < 0) return;
    if (index > furthest) _furthestIndex = index;
    _reachedIds.add(video.id);
  }

  /// Resolves an index in the player's playable list to the source order
  /// deep links use.
  int sourceIndexOf(int index) {
    final displayed = _playableVideos ?? _videos.value;
    if (index < 0 || index >= displayed.length) return index;
    final sourceIndex = _sourceVideos.indexWhere(
      (video) => video.feedDedupKey == displayed[index].feedDedupKey,
    );
    return sourceIndex < 0 ? index : sourceIndex;
  }

  void _recordFeedback(ClassicFeedFeedback feedback) {
    if (_revoked || !_reachedIds.contains(feedback.videoId)) return;
    switch (feedback) {
      case ClassicFeedInteraction(signal: ClassicFeedSignal.positive):
        _seedVideoId = feedback.videoId;
        _refreshRankingDetached();
      case ClassicFeedInteraction(
        signal: ClassicFeedSignal.completed || ClassicFeedSignal.replay,
      ):
        _seedVideoId = feedback.videoId;
      case ClassicFeedInteraction(signal: ClassicFeedSignal.less) ||
          ClassicFeedInteractionRetracted():
        if (_seedVideoId == feedback.videoId) _seedVideoId = null;
        _refreshRankingDetached();
      case ClassicFeedInteraction(signal: ClassicFeedSignal.skip):
        if (_seedVideoId == feedback.videoId) _seedVideoId = null;
    }
  }

  /// Stops ranking for good: videos after the prepared clip return to source
  /// order, and rankings still in flight are ignored.
  void revokeRanking() {
    if (_disposed || _revoked) return;
    _revoked = true;
    _seedVideoId = null;
    _ranking = const [];
    _reorder();
  }

  /// Stops observing the source, closes the feed streams, and ignores rankings
  /// still in flight.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (!_sourceEnded.isCompleted) _sourceEnded.complete();
    await Future.wait([
      if (_sourceSubscription != null) _sourceSubscription!.cancel(),
      if (_feedback != null) _feedback!.cancel(),
      if (_privacy != null) _privacy!.cancel(),
      _videos.close(),
    ]);
  }
}
