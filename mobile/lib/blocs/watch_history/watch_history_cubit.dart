// ABOUTME: Cubit for the viewer's watch history, paged most recent first.
// ABOUTME: Joins the on-device seen-video IDs with the videos they name.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:videos_repository/videos_repository.dart';

part 'watch_history_state.dart';

/// Loads, pages and clears the videos watched on this device.
class WatchHistoryCubit extends Cubit<WatchHistoryState>
    with CloseGuardedEmit<WatchHistoryState> {
  /// Creates the cubit.
  ///
  /// [isVideoBroken] tells which videos the grid hides because their media is
  /// gone, so they don't count as loaded.
  WatchHistoryCubit({
    required SeenVideosService seenVideosService,
    required VideosRepository videosRepository,
    required bool Function(String videoId) isVideoBroken,
  }) : _seenVideosService = seenVideosService,
       _videosRepository = videosRepository,
       _isVideoBroken = isVideoBroken,
       super(const WatchHistoryState()) {
    _removedVideosSubscription = videosRepository.removedVideoIds.listen(
      _onVideoRemoved,
    );
  }

  /// Videos asked for per request.
  static const int pageSize = 36;

  /// Videos one load adds unless the history ends first. The grid only asks
  /// for more when it scrolls, so this has to overfill it on a tablet too.
  static const int _minVideosPerLoad = 24;

  final SeenVideosService _seenVideosService;
  final VideosRepository _videosRepository;
  final bool Function(String videoId) _isVideoBroken;
  late final StreamSubscription<String> _removedVideosSubscription;

  /// Counts loads and clears, so a read that is no longer the newest one can
  /// tell and drops its result.
  int _generation = 0;

  /// Videos removed since the newest read started, which can still hold them.
  ///
  /// Not kept for later reads: blocking a creator removes videos too and can
  /// be undone, and the repository already leaves out what is still hidden.
  final Set<String> _removedVideoIds = {};

  /// Reads the history again and loads its first videos.
  ///
  /// Videos already on screen stay there until the new ones arrive.
  Future<void> load() async {
    if (isClosed) return;
    final generation = _startLoad(state.videos);
    await _seenVideosService.initialize();
    if (_isSuperseded(generation)) return;
    final ids = _seenVideosService.getSeenVideoIdsByRecency();
    if (ids.isEmpty) {
      emitIfOpen(const WatchHistoryState(status: WatchHistoryStatus.loaded));
      return;
    }
    await _loadFrom(ids, generation);
  }

  /// Applies a changed blocklist to the videos loaded so far.
  ///
  /// Videos [isBlocked] now refuses disappear at once. The rest are read
  /// again in the same order and to the same depth, because the player can be
  /// open on top and goes on through them.
  Future<void> applyBlocklist({
    required bool Function(VideoEvent video) isBlocked,
  }) async {
    if (isClosed) return;
    final ids = state.videoIds;
    if (ids.isEmpty) return load();
    final generation = _startLoad([
      for (final video in state.videos)
        if (!isBlocked(video)) video,
    ]);
    await _loadFrom(ids, generation, minOffset: state.nextOffset);
  }

  /// Appends the next videos.
  Future<void> loadMore() async {
    if (isClosed ||
        state.status != WatchHistoryStatus.loaded ||
        state.isRefreshing ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }
    final generation = _generation;
    _removedVideoIds.clear();
    emit(state.copyWith(isLoadingMore: true));
    try {
      final (:videos, :nextOffset) = await _read(
        state.videoIds,
        generation,
        from: state.nextOffset,
        shown: state.videos,
      );
      if (_isSuperseded(generation)) return;
      emitIfOpen(
        state.copyWith(
          videos: [...state.videos, ..._withoutRemoved(videos)],
          nextOffset: nextOffset,
          isLoadingMore: false,
        ),
      );
    } catch (error, stackTrace) {
      if (_isSuperseded(generation)) return;
      addError(error, stackTrace);
      emitIfOpen(
        state.copyWith(
          isLoadingMore: false,
          loadFailures: state.loadFailures + 1,
        ),
      );
    }
  }

  /// Deletes the whole watch history from this device.
  Future<void> clear() async {
    try {
      await _seenVideosService.clearSeenVideos();
      _generation++;
      emitIfOpen(const WatchHistoryState(status: WatchHistoryStatus.loaded));
    } catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(clearFailures: state.clearFailures + 1));
    }
  }

  /// Shows [videos] while a new load runs, or a spinner if there are none.
  int _startLoad(List<VideoEvent> videos) {
    _removedVideoIds.clear();
    emitIfOpen(
      state.copyWith(
        status: videos.isEmpty
            ? WatchHistoryStatus.loading
            : WatchHistoryStatus.loaded,
        videos: videos,
        isRefreshing: videos.isNotEmpty,
        isLoadingMore: false,
      ),
    );
    return ++_generation;
  }

  /// Replaces the videos with the first ones of [ids], reading at least up to
  /// [minOffset].
  Future<void> _loadFrom(
    List<String> ids,
    int generation, {
    int minOffset = 0,
  }) async {
    try {
      final (:videos, :nextOffset) = await _read(
        ids,
        generation,
        minOffset: minOffset,
      );
      if (_isSuperseded(generation)) return;
      emitIfOpen(
        state.copyWith(
          status: WatchHistoryStatus.loaded,
          videos: _withoutRemoved(videos),
          videoIds: ids,
          nextOffset: nextOffset,
          isRefreshing: false,
        ),
      );
    } catch (error, stackTrace) {
      if (_isSuperseded(generation)) return;
      addError(error, stackTrace);
      emitIfOpen(
        state.videos.isEmpty
            ? state.copyWith(
                status: WatchHistoryStatus.failure,
                videoIds: ids,
                nextOffset: 0,
                isRefreshing: false,
              )
            : state.copyWith(
                isRefreshing: false,
                loadFailures: state.loadFailures + 1,
              ),
      );
    }
  }

  /// The next videos [ids] name after [from], without the ones in [shown].
  ///
  /// Reads on past pages with little left on them, such as after blocking a
  /// creator, so older videos stay reachable however long that stretch is.
  Future<({List<VideoEvent> videos, int nextOffset})> _read(
    List<String> ids,
    int generation, {
    int from = 0,
    int minOffset = 0,
    List<VideoEvent> shown = const [],
  }) async {
    // An edited video can be in the history under both its event IDs.
    final shownKeys = {for (final video in shown) video.feedDedupKey};
    final videos = <VideoEvent>[];
    var nextOffset = from;
    while (nextOffset < ids.length &&
        (nextOffset < minOffset ||
            _withoutRemoved(videos).length < _minVideosPerLoad) &&
        !_isSuperseded(generation)) {
      final page = ids.skip(nextOffset).take(pageSize).toList();
      // Being offline has to throw instead of looking like videos that no
      // longer exist. The viewer's video-shape preference says what feeds
      // suggest, not what was already watched.
      final found = await _videosRepository.getVideosForList(
        page,
        includeFeedShape: false,
        requireApi: true,
      );
      nextOffset += page.length;
      videos.addAll([
        for (final video in found)
          if (video.isSupportedOnCurrentPlatform &&
              !_isVideoBroken(video.id) &&
              shownKeys.add(video.feedDedupKey))
            video,
      ]);
    }
    return (videos: videos, nextOffset: nextOffset);
  }

  bool _isSuperseded(int generation) => isClosed || generation != _generation;

  List<VideoEvent> _withoutRemoved(List<VideoEvent> videos) => [
    for (final video in videos)
      if (!_removedVideoIds.contains(video.id)) video,
  ];

  void _onVideoRemoved(String videoId) {
    _removedVideoIds.add(videoId);
    if (!state.videos.any((video) => video.id == videoId)) return;
    emitIfOpen(state.copyWith(videos: _withoutRemoved(state.videos)));
  }

  @override
  Future<void> close() async {
    await _removedVideosSubscription.cancel();
    return super.close();
  }
}
