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
  WatchHistoryCubit({
    required SeenVideosService seenVideosService,
    required VideosRepository videosRepository,
  }) : _seenVideosService = seenVideosService,
       _videosRepository = videosRepository,
       super(const WatchHistoryState()) {
    _removedVideosSubscription = videosRepository.removedVideoIds.listen(
      _onVideoRemoved,
    );
  }

  /// Videos asked for per request.
  static const int pageSize = 36;

  /// Videos one load should at least add. The grid only asks for more when it
  /// scrolls, so a page with too few of them to scroll would be the last.
  static const int _minVideosPerLoad = 12;

  /// Requests one load may take to reach [_minVideosPerLoad].
  static const int _maxRequestsPerLoad = 5;

  final SeenVideosService _seenVideosService;
  final VideosRepository _videosRepository;
  late final StreamSubscription<String> _removedVideosSubscription;

  /// Reads the history again and loads its first videos.
  ///
  /// Videos already on screen stay there until the new ones arrive.
  Future<void> load() async {
    if (isClosed) return;
    final hasVideos = state.videos.isNotEmpty;
    emit(
      state.copyWith(
        status: hasVideos
            ? WatchHistoryStatus.loaded
            : WatchHistoryStatus.loading,
        isRefreshing: hasVideos,
        isLoadingMore: false,
      ),
    );
    await _seenVideosService.initialize();
    if (isClosed) return;
    final ids = _seenVideosService.getSeenVideoIdsByRecency();
    if (ids.isEmpty) {
      emitIfOpen(const WatchHistoryState(status: WatchHistoryStatus.loaded));
      return;
    }
    emitIfOpen(state.copyWith(videoIds: ids));
    try {
      final (:videos, :nextOffset) = await _read(ids, 0, const []);
      if (_isSuperseded(ids)) return;
      emitIfOpen(
        state.copyWith(
          status: WatchHistoryStatus.loaded,
          videos: videos,
          nextOffset: nextOffset,
          isRefreshing: false,
        ),
      );
    } catch (error, stackTrace) {
      if (_isSuperseded(ids)) return;
      addError(error, stackTrace);
      emitIfOpen(
        hasVideos
            ? state.copyWith(
                isRefreshing: false,
                loadFailures: state.loadFailures + 1,
              )
            : state.copyWith(status: WatchHistoryStatus.failure),
      );
    }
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
    final ids = state.videoIds;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final (:videos, :nextOffset) = await _read(
        ids,
        state.nextOffset,
        state.videos,
      );
      if (_isSuperseded(ids)) return;
      emitIfOpen(
        state.copyWith(
          videos: [...state.videos, ...videos],
          nextOffset: nextOffset,
          isLoadingMore: false,
        ),
      );
    } catch (error, stackTrace) {
      if (_isSuperseded(ids)) return;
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
      emitIfOpen(const WatchHistoryState(status: WatchHistoryStatus.loaded));
    } catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(clearFailures: state.clearFailures + 1));
    }
  }

  /// The next videos [ids] name from [offset] on, without the ones in [shown].
  Future<({List<VideoEvent> videos, int nextOffset})> _read(
    List<String> ids,
    int offset,
    List<VideoEvent> shown,
  ) async {
    // An edited video can be in the history under both its event IDs.
    final shownKeys = {for (final video in shown) video.feedDedupKey};
    final videos = <VideoEvent>[];
    var nextOffset = offset;
    for (
      var request = 0;
      request < _maxRequestsPerLoad &&
          videos.length < _minVideosPerLoad &&
          nextOffset < ids.length;
      request++
    ) {
      final page = ids.skip(nextOffset).take(pageSize).toList();
      final found = await _readPage(page);
      nextOffset += page.length;
      videos.addAll([
        for (final video in found)
          if (video.isSupportedOnCurrentPlatform &&
              shownKeys.add(video.feedDedupKey))
            video,
      ]);
    }
    return (videos: videos, nextOffset: nextOffset);
  }

  /// The videos of [page] that still exist, in its order.
  ///
  /// Asks the API alone first, so being offline throws instead of looking like
  /// videos that no longer exist. The API lists a new video only about half an
  /// hour after it was posted, so the relays are asked for what it left out.
  ///
  /// Ignores the viewer's video-shape preference: it says what feeds suggest,
  /// not what was already watched.
  Future<List<VideoEvent>> _readPage(List<String> page) async {
    final fromApi = await _videosRepository.getVideosForList(
      page,
      includeFeedShape: false,
      apiOnly: true,
    );
    if (fromApi.length == page.length) return fromApi;
    return _videosRepository.getVideosForList(page, includeFeedShape: false);
  }

  /// Whether a newer load or a clear replaced the history [ids] came from.
  bool _isSuperseded(List<String> ids) =>
      isClosed || !identical(state.videoIds, ids);

  void _onVideoRemoved(String videoId) {
    if (!state.videos.any((video) => video.id == videoId)) return;
    emitIfOpen(
      state.copyWith(
        videos: [
          for (final video in state.videos)
            if (video.id != videoId) video,
        ],
      ),
    );
  }

  @override
  Future<void> close() async {
    await _removedVideosSubscription.cancel();
    return super.close();
  }
}
