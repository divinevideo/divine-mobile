// ABOUTME: BLoC for searching videos via VideosRepository.
// ABOUTME: Delegates search to the repository layer via a progressive stream.
// ABOUTME: Supports pagination via VideoSearchLoadMore for infinite scroll.

import 'package:analytics/analytics.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:videos_repository/videos_repository.dart';

part 'video_search_event.dart';
part 'video_search_state.dart';

/// Page size for API pagination.
const _pageSize = 50;

/// Event transformer that debounces and restarts on events that pass [test].
///
/// `restartable` cancels the running search for every event it is given, even
/// one the handler goes on to ignore, so those are dropped before it.
EventTransformer<E> _debounceRestartable<E>(bool Function(E event) test) {
  return (events, mapper) {
    return restartable<E>().call(
      events.debounce(searchDebounceDuration).where(test),
      mapper,
    );
  };
}

/// BLoC for searching videos via [VideosRepository].
///
/// Delegates all search logic (local cache, REST API, NIP-50 relays)
/// to the repository layer, keeping the BLoC focused on state management.
///
/// Search is progressive — the repository stream yields accumulated
/// results as they arrive from the local cache and the API, falling back to
/// streaming relay results only when the API cannot answer. It ends when the
/// active sources are done.
///
/// After the initial search, [VideoSearchLoadMore] fetches additional
/// pages from the API for infinite scroll.
class VideoSearchBloc extends Bloc<VideoSearchEvent, VideoSearchState> {
  VideoSearchBloc({
    required VideosRepository videosRepository,
    ScreenLoadTelemetry? loadTelemetry,
  }) : _videosRepository = videosRepository,
       _loadTelemetry = loadTelemetry,
       super(const VideoSearchState()) {
    on<VideoSearchQueryChanged>(
      _onQueryChanged,
      transformer: _debounceRestartable(_shouldHandleQuery),
    );
    on<VideoSearchCleared>(_onCleared);
    on<VideoSearchSortChanged>(
      _onSortChanged,
      // Picking the current sort again must not cancel the search it started.
      transformer: (events, mapper) => restartable<VideoSearchSortChanged>()
          .call(events.where((event) => event.sort != state.sort), mapper),
    );
    on<VideoSearchLoadMore>(_onLoadMore, transformer: sequential());
    on<VideoSearchBlocklistChanged>(
      _onBlocklistChanged,
      transformer: restartable(),
    );
  }

  final VideosRepository _videosRepository;

  /// Times each search until its results show; null where unmeasured.
  final ScreenLoadTelemetry? _loadTelemetry;
  int _searchSessionId = 0;

  /// Whether [event] should reach [_onQueryChanged]. The text already loading
  /// or loaded should not; after a failure it should, so Retry works.
  bool _shouldHandleQuery(VideoSearchQueryChanged event) =>
      event.query.trim() != state.query ||
      state.status == VideoSearchStatus.initial ||
      state.status == VideoSearchStatus.failure;

  Future<void> _onQueryChanged(
    VideoSearchQueryChanged event,
    Emitter<VideoSearchState> emit,
  ) async {
    final query = event.query.trim();

    if (query.isEmpty ||
        query.length < minSearchQueryLength ||
        NostrKeyUtils.containsPrivateKey(query)) {
      _invalidateSearchSession();
      emit(const VideoSearchState());
      return;
    }

    await _search(
      query: query,
      sort: state.sort,
      emit: emit,
      sessionId: _beginSearchSession(),
      loadEntryPoint: ScreenLoadEntryPoint.query,
    );
  }

  /// Re-runs the current search after a block/unblock so results pass
  /// through the repository's block filter again. Bypasses
  /// [_shouldHandleQuery] on purpose — the query is unchanged but the result
  /// set is not.
  Future<void> _onBlocklistChanged(
    VideoSearchBlocklistChanged event,
    Emitter<VideoSearchState> emit,
  ) async {
    if (state.query.isEmpty) return;
    await _search(
      query: state.query,
      sort: state.sort,
      emit: emit,
      sessionId: _beginSearchSession(),
    );
  }

  /// Runs a search. A [loadEntryPoint] times it until its results show; a
  /// re-run the user did not ask for, after a block, passes none.
  Future<void> _search({
    required String query,
    required VideoSearchSort sort,
    required Emitter<VideoSearchState> emit,
    required int sessionId,
    String? loadEntryPoint,
  }) async {
    if (loadEntryPoint != null) {
      _loadTelemetry?.start(
        entryPoint: loadEntryPoint,
        params: {AnalyticsParam.sortMode: sort.name},
      );
    }
    emit(
      state.copyWith(
        status: VideoSearchStatus.searching,
        query: query,
        sort: sort,
        resultCount: null,
        apiOffset: 0,
        totalApiCount: null,
        hasMore: false,
        isLoadingMore: false,
      ),
    );

    try {
      var apiAnswered = true;
      await emit.forEach<List<VideoEvent>>(
        _videosRepository.searchVideos(
          query: query,
          sort: sort,
          onApiSettled: ({required answered}) => apiAnswered = answered,
        ),
        onData: (videos) {
          if (!_isActiveSession(sessionId)) {
            return state;
          }

          return state.copyWith(
            status: VideoSearchStatus.searching,
            videos: videos,
            resultCount: videos.length,
          );
        },
      );
      if (!_isActiveSession(sessionId)) return;
      // Progressive stream complete — set pagination state.
      // When the API answered, one API page was consumed during the stream;
      // when it timed out or fell back to relays, start load-more at offset 0
      // so the API's first page is not skipped.
      emit(
        state.copyWith(
          status: VideoSearchStatus.success,
          apiOffset: apiAnswered ? _pageSize : 0,
          hasMore: state.videos.isNotEmpty,
        ),
      );
    } on Exception catch (e, stackTrace) {
      if (!_isActiveSession(sessionId)) return;
      // Matrix-NO: searchVideos stream surfaces API / relay / network
      // failures (Network/IO category).
      addError(e, stackTrace);
      emit(state.copyWith(status: VideoSearchStatus.failure));
    }
  }

  Future<void> _onSortChanged(
    VideoSearchSortChanged event,
    Emitter<VideoSearchState> emit,
  ) async {
    final query = state.query;

    emit(
      state.copyWith(
        sort: event.sort,
        videos: const [],
        resultCount: null,
        apiOffset: 0,
        totalApiCount: null,
        hasMore: false,
        isLoadingMore: false,
      ),
    );

    if (query.isEmpty) return;
    await _search(
      query: query,
      sort: event.sort,
      emit: emit,
      sessionId: _beginSearchSession(),
      loadEntryPoint: ScreenLoadEntryPoint.sortChange,
    );
  }

  Future<void> _onLoadMore(
    VideoSearchLoadMore event,
    Emitter<VideoSearchState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore || state.query.isEmpty) return;

    final sessionId = _searchSessionId;
    final query = state.query;
    final sort = state.sort;
    final apiOffset = state.apiOffset;
    final currentVideos = state.videos;

    emit(state.copyWith(isLoadingMore: true));

    try {
      final hiddenIds = <String>{};
      final result = await _videosRepository.searchVideosViaApi(
        query: query,
        offset: apiOffset,
        sort: sort,
        onContentFiltered: (video) => hiddenIds.add(video.id),
      );
      if (!_isActiveSession(sessionId)) return;

      // Match the first page's API precedence while keeping cached positions.
      // Hydrate a matching event id without losing local audio attribution.
      // For another revision at the same address, replace the whole event:
      // its server verdict must never move onto the cached revision's id.
      // A result the viewer's preferences hide takes its cached copy with it.
      final apiVideosById = {
        for (final video in result.videos) video.id: video,
      };
      final apiVideosByKey = {
        for (final video in result.videos) video.feedDedupKey: video,
      };
      final visibleVideos = currentVideos.where(
        (video) => !hiddenIds.contains(video.id),
      );
      final hydratedVideos = visibleVideos.map((video) {
        final apiVideo =
            apiVideosById[video.id] ?? apiVideosByKey[video.feedDedupKey];
        if (apiVideo == null) return video;
        apiVideosById.remove(apiVideo.id);
        if (apiVideo.id != video.id) return apiVideo;

        return video.copyWith(
          isVerifiedArchive: apiVideo.isVerifiedArchive,
          isArchiveVerificationUnknown: apiVideo.isArchiveVerificationUnknown,
          archiveAudioReuseEnabled: apiVideo.archiveAudioReuseEnabled,
          proofSummary: apiVideo.proofSummary,
        );
      }).toList();
      final merged = _videosRepository.deduplicateVideosPreservingOrder([
        ...hydratedVideos,
        ...apiVideosById.values,
      ]);
      final newOffset = apiOffset + _pageSize;

      emit(
        state.copyWith(
          videos: merged,
          resultCount: merged.length,
          apiOffset: newOffset,
          totalApiCount: result.totalCount,
          hasMore: result.hasMore,
          isLoadingMore: false,
        ),
      );
    } on Exception catch (e, stackTrace) {
      if (!_isActiveSession(sessionId)) return;
      // Matrix-NO: searchVideosViaApi surfaces API / network failures
      // (Network/IO category).
      addError(e, stackTrace);
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  void _onCleared(VideoSearchCleared event, Emitter<VideoSearchState> emit) {
    _invalidateSearchSession();
    emit(const VideoSearchState());
  }

  /// Completes a timed search once the results grid, its empty state or its
  /// error shows. Results stream in from several sources, so the first one
  /// to land completes it; a query cleared first is dismissed.
  @override
  void onChange(Change<VideoSearchState> change) {
    super.onChange(change);
    final telemetry = _loadTelemetry;
    if (telemetry == null || !telemetry.isTiming) return;
    final next = change.nextState;
    switch (next.status) {
      case VideoSearchStatus.searching:
        // Until this search's first results land, the grid keeps showing the
        // previous query's, which is the same list.
        if (next.videos.isEmpty ||
            identical(next.videos, change.currentState.videos)) {
          return;
        }
        telemetry.completeLoaded(itemCount: next.videos.length);
      case VideoSearchStatus.success:
        telemetry.completeLoaded(
          itemCount: next.videos.length,
          hasMore: next.hasMore,
        );
      case VideoSearchStatus.failure:
        telemetry.completeFailure();
      case VideoSearchStatus.initial:
        telemetry.dismiss();
    }
  }

  @override
  Future<void> close() {
    _loadTelemetry?.dismiss();
    return super.close();
  }

  int _beginSearchSession() => ++_searchSessionId;

  void _invalidateSearchSession() {
    _searchSessionId++;
  }

  bool _isActiveSession(int sessionId) => sessionId == _searchSessionId;
}
