// ABOUTME: BLoC for searching hashtags via HashtagRepository (Funnelcake API).
// ABOUTME: Debounces queries and delegates to server-side hashtag search.

import 'package:analytics/analytics.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:stream_transform/stream_transform.dart';

part 'hashtag_search_event.dart';
part 'hashtag_search_state.dart';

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

/// Hashtag chips are visually short, so each page needs to add enough rows to
/// stay ahead of the Tags section's `SliverPaginationTrigger` prefetch.
const _pageSize = 50;

/// BLoC for searching hashtags via the Funnelcake API.
///
/// Delegates search to [HashtagRepository] which handles remote search
/// with local fallback. Results are sorted by popularity/trending
/// on the server.
class HashtagSearchBloc extends Bloc<HashtagSearchEvent, HashtagSearchState> {
  HashtagSearchBloc({
    required HashtagRepository hashtagRepository,
    FeedPerformanceTracker? feedTracker,
  }) : _hashtagRepository = hashtagRepository,
       _feedTracker = feedTracker,
       super(const HashtagSearchState()) {
    on<HashtagSearchQueryChanged>(
      _onQueryChanged,
      transformer: _debounceRestartable(_shouldHandleQuery),
    );
    on<HashtagSearchLoadMore>(_onLoadMore, transformer: sequential());
    on<HashtagSearchCleared>(_onCleared);
    on<HashtagSearchBlocklistChanged>(
      _onBlocklistChanged,
      transformer: restartable(),
    );
  }

  final HashtagRepository _hashtagRepository;
  final FeedPerformanceTracker? _feedTracker;

  /// Numbers each search, so an answer to one since replaced or cleared is
  /// dropped. Comparing the text is not enough: a block searches it again.
  int _searchSessionId = 0;

  /// Whether [event] should reach [_onQueryChanged]. The text already loading
  /// or loaded should not; after a failure it should, so Retry works.
  bool _shouldHandleQuery(HashtagSearchQueryChanged event) =>
      event.query.trim().toLowerCase() != state.query ||
      state.status == HashtagSearchStatus.initial ||
      state.status == HashtagSearchStatus.failure;

  Future<void> _onQueryChanged(
    HashtagSearchQueryChanged event,
    Emitter<HashtagSearchState> emit,
  ) async {
    final query = event.query.trim().toLowerCase();

    // Empty query, or one holding a private key, resets to initial state
    if (query.isEmpty ||
        query.length < minSearchQueryLength ||
        NostrKeyUtils.containsPrivateKey(query)) {
      _invalidateSearchSession();
      emit(const HashtagSearchState());
      return;
    }

    await _runSearch(query, emit);
  }

  /// Re-runs the current search after a block/unblock so results pass
  /// through the repository's block filter again. Bypasses
  /// [_shouldHandleQuery] on purpose — the query is unchanged but the result
  /// set is not.
  Future<void> _onBlocklistChanged(
    HashtagSearchBlocklistChanged event,
    Emitter<HashtagSearchState> emit,
  ) async {
    if (state.query.isEmpty) return;
    await _runSearch(state.query, emit);
  }

  Future<void> _runSearch(
    String query,
    Emitter<HashtagSearchState> emit,
  ) async {
    final sessionId = _beginSearchSession();
    emit(
      state.copyWith(
        status: HashtagSearchStatus.loading,
        query: query,
        resultCount: null,
        // Paging belongs to the previous search. Left set, it would ask for a
        // page of this one, at the wrong offset, before its first page lands.
        offset: 0,
        hasMore: false,
        isLoadingMore: false,
      ),
    );

    final feedLoad = _feedTracker?.startFeedLoad('hashtag_search');

    try {
      final results = await _hashtagRepository.searchHashtags(
        query: query,
        limit: _pageSize,
      );

      if (!_isActiveSession(sessionId)) return;

      if (feedLoad != null) {
        _feedTracker?.markFirstVideosReceived(feedLoad, results.length);
      }

      emit(
        state.copyWith(
          status: HashtagSearchStatus.success,
          results: results,
          resultCount: results.length,
          offset: results.length,
          hasMore: results.length == _pageSize,
          isLoadingMore: false,
        ),
      );

      if (feedLoad != null) {
        _feedTracker?.markFeedDisplayed(feedLoad, results.length);
      }
    } on Exception catch (e) {
      if (!_isActiveSession(sessionId)) return;
      // Defensive: repository.searchHashtags should never throw per its
      // contract, but we guard against unexpected violations to avoid
      // unhandled exceptions in the UI.
      _feedTracker?.trackFeedError(
        'hashtag_search',
        errorType: 'search_failed',
        errorMessage: e.toString(),
      );
      emit(state.copyWith(status: HashtagSearchStatus.failure));
    } finally {
      if (feedLoad != null) _feedTracker?.abandonFeedLoad(feedLoad);
    }
  }

  Future<void> _onLoadMore(
    HashtagSearchLoadMore event,
    Emitter<HashtagSearchState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore || state.query.isEmpty) return;

    final sessionId = _searchSessionId;
    emit(state.copyWith(isLoadingMore: true));

    try {
      final moreResults = await _hashtagRepository.searchHashtags(
        query: state.query,
        limit: _pageSize,
        offset: state.offset,
      );

      if (!_isActiveSession(sessionId)) return;

      final existing = state.results.toSet();
      final deduped = moreResults.where((r) => !existing.contains(r)).toList();
      final allResults = [...state.results, ...deduped];

      emit(
        state.copyWith(
          results: allResults,
          offset: allResults.length,
          hasMore: moreResults.length == _pageSize,
          isLoadingMore: false,
        ),
      );
    } on Exception catch (e, stackTrace) {
      if (!_isActiveSession(sessionId)) return;
      addError(e, stackTrace);
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  void _onCleared(
    HashtagSearchCleared event,
    Emitter<HashtagSearchState> emit,
  ) {
    _invalidateSearchSession();
    emit(const HashtagSearchState());
    // This event is outside the query's debounce, so it cancels nothing there.
    // An empty query replaces one still waiting and ends the running search.
    addIfOpen(const HashtagSearchQueryChanged(''));
  }

  int _beginSearchSession() => ++_searchSessionId;

  void _invalidateSearchSession() {
    _searchSessionId++;
  }

  bool _isActiveSession(int sessionId) => sessionId == _searchSessionId;
}
