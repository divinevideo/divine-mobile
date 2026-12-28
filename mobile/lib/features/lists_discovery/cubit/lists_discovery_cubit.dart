// ABOUTME: Cubit for the Explore Lists discovery gallery. Pages public video
// ABOUTME: lists and public people lists, index first, with each one's cursor.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_discovery_state.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

export 'package:openvine/features/lists_discovery/cubit/lists_discovery_state.dart';

/// How many lists of each kind one page asks for.
const kListsDiscoveryPageSize = 30;

/// How many lists are shown when relays stand in for the index, without a
/// cursor to continue from. Keep the original discovery fallback capacity.
const kListsDiscoveryRelayFallbackLimit = 50;

/// How many thumbnails each video-list card fan needs.
const kListsDiscoveryThumbnails = 5;

/// How many pages in a row may add no card before paging waits for the
/// viewer: the viewer's own lists and blocked authors' are dropped from each
/// page, so a page can come back with nothing to show and a next page.
const kListsDiscoveryMaxEmptyPages = 5;

/// Drives the Explore Lists discovery gallery.
///
/// The two sources load and page independently: kind-30005 video lists
/// arrive over [CuratedListRepository.discoverLists], each page first as
/// summaries and then completed with their videos and thumbnails, while
/// kind-30000 people lists come page by page from
/// [PeopleListsRepository.discoverPublicLists]. Pages follow the source's
/// order, whatever it is, and a list a later page repeats is shown once.
/// The viewer's own lists are excluded — those live on the profile's Lists
/// tab instead — and so are lists by blocked authors.
///
/// Only lists made in Divine are discovered, so the gallery feels like
/// Divine's own: both sources are asked for them (`onlyMadeInDivine`), relay
/// fallback included. Lists from other Nostr apps stay findable in Search.
class ListsDiscoveryCubit extends Cubit<ListsDiscoveryState>
    with CloseGuardedEmit<ListsDiscoveryState> {
  ListsDiscoveryCubit({
    required CuratedListRepository curatedListRepository,
    required PeopleListsRepository peopleListsRepository,
    required String? viewerPubkey,
    bool videoInitializationFailed = false,
    bool Function(String authorPubkey)? blockFilter,
    bool excludeSeries = false,
    ListsDiscoveryState? seed,
  }) : _curatedListRepository = curatedListRepository,
       _excludeSeries = excludeSeries,
       _peopleListsRepository = peopleListsRepository,
       _viewerPubkey = viewerPubkey,
       _blockFilter = blockFilter,
       _videoInitializationFailed = videoInitializationFailed,
       _isSeeded = seed != null,
       super(
         (seed ?? const ListsDiscoveryState()).copyWith(
           videoInitializationFailed: videoInitializationFailed,
           videoStatus: videoInitializationFailed
               ? ListsDiscoveryColumnStatus.failure
               : seed?.videoStatus,
         ),
       );

  final CuratedListRepository _curatedListRepository;
  final PeopleListsRepository _peopleListsRepository;
  final String? _viewerPubkey;
  final bool _isSeeded;
  final bool _videoInitializationFailed;
  final bool Function(String authorPubkey)? _blockFilter;

  /// Whether video series are left out, for Explore's Series tab lists them.
  final bool _excludeSeries;

  /// The streams of the video-list pages still loading or completing, each
  /// with the latch that settles when it ends. Cancelling a stream fires no
  /// onDone, so whoever cancels one must settle its latch, or a pending
  /// [load] future would dangle forever.
  final Map<StreamSubscription<CuratedListDiscoveryPage>, Completer<void>>
  _videoPages = {};

  /// Loads the first page of both sources. Safe to call again to refresh.
  Future<void> load() {
    if (_isSeeded || isClosed) return Future.value();
    return Future.wait([
      if (!_videoInitializationFailed) _loadVideoLists(),
      _loadPeopleLists(),
    ]);
  }

  /// Loads the next page of video lists.
  ///
  /// Does nothing when no page follows or one is already loading, or when
  /// the last one failed, unless [retry] is set.
  Future<void> loadMoreVideoLists({bool retry = false}) {
    final current = state;
    final cursor = current.videoNextCursor;
    if (_isSeeded ||
        isClosed ||
        _videoInitializationFailed ||
        cursor == null ||
        !_canLoadMore(current.videoMoreStatus, retry: retry)) {
      return Future.value();
    }
    return _loadVideoPage(
      cursor: cursor,
      generation: current.videoLoadGeneration,
      settlesColumn: false,
      replaces: false,
    );
  }

  /// Loads the next page of people lists, under the same conditions as
  /// [loadMoreVideoLists].
  Future<void> loadMorePeopleLists({bool retry = false}) {
    final current = state;
    final cursor = current.peopleNextCursor;
    if (_isSeeded ||
        isClosed ||
        cursor == null ||
        !_canLoadMore(current.peopleMoreStatus, retry: retry)) {
      return Future.value();
    }
    return _loadPeoplePage(
      cursor: cursor,
      generation: current.peopleLoadGeneration,
      settlesColumn: false,
      replaces: false,
    );
  }

  static bool _canLoadMore(
    ListsDiscoveryMoreStatus status, {
    required bool retry,
  }) => switch (status) {
    ListsDiscoveryMoreStatus.idle || ListsDiscoveryMoreStatus.paused => true,
    ListsDiscoveryMoreStatus.loading => false,
    ListsDiscoveryMoreStatus.failure => retry,
  };

  bool _isCurrentVideoLoad(int generation) =>
      !isClosed && generation == state.videoLoadGeneration;

  bool _isCurrentPeopleLoad(int generation) =>
      !isClosed && generation == state.peopleLoadGeneration;

  Future<void> _loadVideoLists() async {
    final generation = state.videoLoadGeneration + 1;
    // Retire the previous load's pages before yielding, so none of them can
    // update the state once this load has started.
    emitIfOpen(
      state.copyWith(
        videoStatus: ListsDiscoveryColumnStatus.loading,
        videoLoadGeneration: generation,
        videoLists: _visibleVideoLists(state.videoLists),
        videoListsAwaitingThumbnails: const {},
        videoNextCursor: () => null,
        videoMoreStatus: ListsDiscoveryMoreStatus.idle,
      ),
    );
    await _cancelVideoPages();
    if (!_isCurrentVideoLoad(generation)) return;
    await _loadVideoPage(
      cursor: null,
      generation: generation,
      settlesColumn: true,
      replaces: true,
    );
  }

  /// Loads one page of video lists, completing when its stream ends.
  ///
  /// A page that [settlesColumn] decides [ListsDiscoveryState.videoStatus];
  /// any other one, [ListsDiscoveryState.videoMoreStatus]. A page that
  /// [replaces] takes the place of the lists shown so far, as a refresh does.
  Future<void> _loadVideoPage({
    required String? cursor,
    required int generation,
    required bool settlesColumn,
    required bool replaces,
    int emptyPagesBefore = 0,
  }) {
    if (!settlesColumn) {
      emitIfOpen(
        state.copyWith(videoMoreStatus: ListsDiscoveryMoreStatus.loading),
      );
    }

    // The lists this page added: later emissions of the page complete them,
    // or drop those whose newest revision has no public videos.
    Set<String>? added;
    // A stream that errors can still close afterwards: its onDone must not
    // undo what the error reported.
    var failed = false;
    final settled = Completer<void>();
    Future<void>? continuation;
    late final StreamSubscription<CuratedListDiscoveryPage> subscription;

    void settle() {
      _videoPages.remove(subscription);
      if (!settled.isCompleted) settled.complete();
    }

    subscription = _curatedListRepository
        .discoverLists(
          limit: kListsDiscoveryPageSize,
          relayLimit: kListsDiscoveryRelayFallbackLimit,
          cursor: cursor,
          excludeAuthor: _viewerPubkey,
          // Explicit even though it matches the repository default: the
          // value is this feature's product invariant (the fan has 5 slots).
          // ignore: avoid_redundant_argument_values
          maxThumbnails: kListsDiscoveryThumbnails,
          excludeSeries: _excludeSeries,
          onlyMadeInDivine: true,
        )
        .listen(
          (page) {
            if (!_isCurrentVideoLoad(generation)) return;
            final visible = _visibleVideoLists(page.lists);
            final ownLists = added;
            if (ownLists != null) {
              emitIfOpen(
                state.copyWith(
                  videoLists: _withPageUpdated(
                    state.videoLists,
                    pageLists: ownLists,
                    updated: visible,
                  ),
                ),
              );
              return;
            }

            final shown = replaces
                ? const <CuratedListSearchResult>[]
                : state.videoLists;
            final known = {for (final result in shown) _videoKey(result)};
            final fresh = [
              for (final result in visible)
                if (known.add(_videoKey(result))) result,
            ];
            added = {for (final result in fresh) _videoKey(result)};
            final lists = List<CuratedListSearchResult>.unmodifiable([
              ...shown,
              ...fresh,
            ]);
            final next = page.nextCursor;
            final continues =
                fresh.isEmpty &&
                next != null &&
                emptyPagesBefore + 1 < kListsDiscoveryMaxEmptyPages;
            emitIfOpen(
              state.copyWith(
                videoLists: lists,
                videoListsAwaitingThumbnails: {
                  if (!replaces) ...state.videoListsAwaitingThumbnails,
                  ...?added,
                },
                videoNextCursor: () => next,
                videoStatus: settlesColumn && !(continues && lists.isEmpty)
                    ? ListsDiscoveryColumnStatus.success
                    : null,
                videoMoreStatus: _moreStatusAfterPage(
                  continues: continues,
                  hasFresh: fresh.isNotEmpty,
                  next: next,
                ),
              ),
            );
            if (continues) {
              continuation = _loadVideoPage(
                cursor: next,
                generation: generation,
                settlesColumn: settlesColumn && lists.isEmpty,
                replaces: false,
                emptyPagesBefore: emptyPagesBefore + 1,
              );
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            failed = true;
            if (_isCurrentVideoLoad(generation)) {
              addError(error, stackTrace);
              emitIfOpen(
                _afterVideoPageEnded(added, settlesColumn, cursor, error),
              );
            }
            settle();
          },
          onDone: () {
            if (!failed && _isCurrentVideoLoad(generation)) {
              emitIfOpen(
                _afterVideoPageEnded(added, settlesColumn, cursor, null),
              );
            }
            settle();
          },
        );
    _videoPages[subscription] = settled;
    return settled.future.then((_) => continuation ?? Future<void>.value());
  }

  /// The state once a video page's stream ended, with [error] when it failed,
  /// having added [pageLists] (null when the page never arrived).
  ListsDiscoveryState _afterVideoPageEnded(
    Set<String>? pageLists,
    bool settlesColumn,
    String? cursor,
    Object? error,
  ) {
    if (pageLists != null) {
      // Cards whose thumbnails did not come stop waiting for them.
      return state.copyWith(
        videoListsAwaitingThumbnails: state.videoListsAwaitingThumbnails
            .difference(pageLists),
      );
    }
    if (settlesColumn && cursor == null) {
      // Keep useful cards from an earlier load.
      return state.copyWith(
        videoStatus: error != null && state.videoLists.isEmpty
            ? ListsDiscoveryColumnStatus.failure
            : ListsDiscoveryColumnStatus.success,
      );
    }
    return state.copyWith(
      videoStatus: settlesColumn ? ListsDiscoveryColumnStatus.success : null,
      videoMoreStatus: error != null
          ? ListsDiscoveryMoreStatus.failure
          : ListsDiscoveryMoreStatus.idle,
    );
  }

  /// [lists] with the cards of one page, [pageLists], replaced by their
  /// [updated] versions, and dropped where [updated] no longer holds them.
  static List<CuratedListSearchResult> _withPageUpdated(
    List<CuratedListSearchResult> lists, {
    required Set<String> pageLists,
    required List<CuratedListSearchResult> updated,
  }) {
    final byKey = {for (final result in updated) _videoKey(result): result};
    final merged = <CuratedListSearchResult>[];
    for (final result in lists) {
      final key = _videoKey(result);
      if (!pageLists.contains(key)) {
        merged.add(result);
      } else if (byKey[key] case final replacement?) {
        merged.add(replacement);
      }
    }
    return List.unmodifiable(merged);
  }

  static String _videoKey(CuratedListSearchResult result) =>
      result.list.authorScopedId;

  Future<void> _cancelVideoPages() async {
    final pages = Map.of(_videoPages);
    _videoPages.clear();
    for (final settled in pages.values) {
      if (!settled.isCompleted) settled.complete();
    }
    await Future.wait(pages.keys.map((page) => page.cancel()));
  }

  List<CuratedListSearchResult> _visibleVideoLists(
    List<CuratedListSearchResult> results,
  ) => List.unmodifiable(
    results.where(
      (result) =>
          !_isOwn(result.list) &&
          (result.list.pubkey == null ||
              !(_blockFilter?.call(result.list.pubkey!) ?? false)),
    ),
  );

  bool _isOwn(CuratedList list) =>
      _viewerPubkey != null && list.pubkey == _viewerPubkey;

  bool _isBlockedPeopleList(PeopleListSearchResult result) =>
      _blockFilter?.call(result.ownerPubkey) ?? false;

  Future<void> _loadPeopleLists() async {
    final generation = state.peopleLoadGeneration + 1;
    emitIfOpen(
      state.copyWith(
        peopleStatus: ListsDiscoveryColumnStatus.loading,
        peopleLoadGeneration: generation,
        peopleLists: List.unmodifiable(
          state.peopleLists.where((result) => !_isBlockedPeopleList(result)),
        ),
        peopleNextCursor: () => null,
        peopleMoreStatus: ListsDiscoveryMoreStatus.idle,
      ),
    );
    await _loadPeoplePage(
      cursor: null,
      generation: generation,
      settlesColumn: true,
      replaces: true,
    );
  }

  /// Loads one page of people lists, as [_loadVideoPage] loads video lists.
  Future<void> _loadPeoplePage({
    required String? cursor,
    required int generation,
    required bool settlesColumn,
    required bool replaces,
    int emptyPagesBefore = 0,
  }) async {
    if (!settlesColumn) {
      emitIfOpen(
        state.copyWith(peopleMoreStatus: ListsDiscoveryMoreStatus.loading),
      );
    }
    final PeopleListDiscoveryPage page;
    try {
      page = await _peopleListsRepository.discoverPublicLists(
        limit: kListsDiscoveryPageSize,
        relayLimit: kPublicListsRelayWindow,
        cursor: cursor,
        excludeAuthor: _viewerPubkey,
        onlyMadeInDivine: true,
      );
    } catch (error, stackTrace) {
      if (!_isCurrentPeopleLoad(generation)) return;
      addError(error, stackTrace);
      emitIfOpen(
        settlesColumn && cursor == null
            // Keep useful cards from an earlier load, as videos do.
            ? state.copyWith(
                peopleStatus: state.peopleLists.isEmpty
                    ? ListsDiscoveryColumnStatus.failure
                    : ListsDiscoveryColumnStatus.success,
              )
            : state.copyWith(
                peopleStatus: settlesColumn
                    ? ListsDiscoveryColumnStatus.success
                    : null,
                peopleMoreStatus: ListsDiscoveryMoreStatus.failure,
              ),
      );
      return;
    }
    if (!_isCurrentPeopleLoad(generation)) return;

    final shown = replaces
        ? const <PeopleListSearchResult>[]
        : state.peopleLists;
    final known = {for (final result in shown) result.addressableId};
    final fresh = [
      for (final result in page.lists)
        if (!_isBlockedPeopleList(result) && known.add(result.addressableId))
          result,
    ];
    final lists = List<PeopleListSearchResult>.unmodifiable([
      ...shown,
      // Relay fallback returns its whole filtered window without a cursor.
      // Preserve the gallery's previous limit for that terminal first page.
      ...((cursor == null && page.nextCursor == null)
          ? fresh.take(kListsDiscoveryRelayFallbackLimit)
          : fresh),
    ]);
    final next = page.nextCursor;
    final continues =
        fresh.isEmpty &&
        next != null &&
        emptyPagesBefore + 1 < kListsDiscoveryMaxEmptyPages;
    emitIfOpen(
      state.copyWith(
        peopleLists: lists,
        peopleNextCursor: () => next,
        peopleStatus: settlesColumn && !(continues && lists.isEmpty)
            ? ListsDiscoveryColumnStatus.success
            : null,
        peopleMoreStatus: _moreStatusAfterPage(
          continues: continues,
          hasFresh: fresh.isNotEmpty,
          next: next,
        ),
      ),
    );
    if (continues) {
      await _loadPeoplePage(
        cursor: next,
        generation: generation,
        settlesColumn: settlesColumn && lists.isEmpty,
        replaces: false,
        emptyPagesBefore: emptyPagesBefore + 1,
      );
    }
  }

  static ListsDiscoveryMoreStatus _moreStatusAfterPage({
    required bool continues,
    required bool hasFresh,
    required String? next,
  }) {
    if (continues) return ListsDiscoveryMoreStatus.loading;
    if (!hasFresh && next != null) return ListsDiscoveryMoreStatus.paused;
    return ListsDiscoveryMoreStatus.idle;
  }

  @override
  Future<void> close() async {
    // Retire the pages before releasing them, so none can start completing
    // its lists while cancellation is still awaited.
    final cancelling = _cancelVideoPages();
    final closing = super.close();
    await cancelling;
    return closing;
  }
}
