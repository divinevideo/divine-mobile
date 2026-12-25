// ABOUTME(WIP): Repository for managing curated video list subscriptions.
// ABOUTME(WIP): Provides BehaviorSubject stream for reactive BLoC subscription,
// ABOUTME(WIP): read-only query methods, and in-memory state populated by the
// ABOUTME(WIP): Page layer. Persistence and relay sync come in later phases.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cache_sync/cache_sync.dart';
import 'package:curated_list_repository/src/curated_list_converter.dart';
import 'package:curated_list_repository/src/curated_list_search_result.dart';
import 'package:curated_list_repository/src/curated_list_thumbnail_resolver.dart';
import 'package:curated_list_repository/src/curated_list_video.dart';
import 'package:curated_list_repository/src/discovered_series.dart';
import 'package:curated_list_repository/src/lists_holding_video.dart';
import 'package:curated_list_repository/src/series_episode_covers.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show legacyVideoCoordinateFor;
import 'package:rxdart/rxdart.dart';

/// Filter callback for search surfaces owned by a list author.
///
/// Returns `true` when content from [pubkey] should be hidden.
typedef BlockedCuratedListFilter = bool Function(String pubkey);

/// Returns `true` when a video must not appear in a list-card preview.
///
/// The app supplies its current content policy for parsed REST and relay
/// videos. Keeping the predicate here avoids app or UI dependencies.
typedef CuratedListVideoFilter = bool Function(VideoEvent video);

/// NIP-51 kind for curated video lists.
const _curatedListKind = 30005;

/// Well-known d-tag for the user's default "My List".
const defaultListId = 'my_vine_list';

/// Newest NIP-51 list events asked of each relay per read, for search and
/// discovery alike.
///
/// Every new account publishes an empty default list, and on production those
/// placeholders are all but a percent or two of the newest events, so a
/// 50-event window held nothing but placeholders whatever the query. The
/// placeholders drop out of every read because they carry no videos.
const kPublicListsRelayWindow = 500;

/// How long a relay read of public lists waits before giving up.
///
/// Shared by search and discovery, so a user-typed search is not cut off by
/// the client's default query budget while startup work holds the relay pool.
const kPublicCuratedListsRelayReadTimeout = Duration(seconds: 12);

/// How long a list search or discovery waits for FunnelCake's list index
/// before the relays stand in.
///
/// Shorter than the API client's own budget, which also spans its retries, so
/// a stalled backend falls back within seconds.
const kCuratedListSearchIndexTimeout = Duration(seconds: 5);

/// Most video lists one search asks FunnelCake's list index for.
const kCuratedListSearchIndexLimit = 50;

/// Most list events each relay is asked for per name of the video, when
/// reading the lists that hold a video.
const kListsHoldingVideoLimit = 50;

/// Most series one page of series discovery asks for.
const kSeriesDiscoveryPageSize = 20;

/// How long a series read from relays is served from the cache.
///
/// Short, so the episode count moves while a creator publishes episodes one
/// after another, yet a feed of one series' episodes still reads it once.
const kSeriesListCacheTtl = Duration(seconds: 60);

/// Thrown by [CuratedListRepository.discoverLists] when FunnelCake's list
/// index did not answer and no relay answered either, or, asked for lists
/// made in Divine, when the relays that answered held none of them, by
/// [CuratedListRepository.fetchPublicSeriesBy] when no relay answered, and by
/// [CuratedListRepository.discoverSeries] when the list index is not
/// configured, so an empty answer would claim there are no lists when none
/// could be read.
class PublicCuratedListReadUnavailableException implements Exception {
  /// Creates a failure for a read that nothing could answer.
  const PublicCuratedListReadUnavailableException();
}

/// An immutable subscription snapshot and its resolution readiness.
///
/// Readiness travels with the exact rows, so an asynchronous listener cannot
/// mistake an earlier partial emission for a later complete snapshot.
class CuratedListSubscriptionSnapshot {
  /// Copies [lists] into an unmodifiable snapshot.
  CuratedListSubscriptionSnapshot({
    required List<CuratedList> lists,
    required this.isComplete,
  }) : lists = List.unmodifiable(lists);

  /// The subscribed lists captured when this snapshot was published.
  final List<CuratedList> lists;

  /// Whether missing identities and unique legacy aliases may be finalized.
  final bool isComplete;
}

/// {@template curated_list_repository}
/// Repository for managing curated video list subscriptions.
///
/// Exposes a [subscribedListsStream] (BehaviorSubject) so that BLoCs can
/// reactively observe list changes, and provides read-only query methods
/// for lookups on subscribed lists.
///
/// The repository maintains in-memory state populated via [setSubscribedLists],
/// which is called by the Page layer to bridge from the current Riverpod
/// `CuratedListService`. When persistence and relay sync are added later,
/// [setSubscribedLists] will be replaced by internal loading.
/// {@endtemplate}
class CuratedListRepository {
  /// {@macro curated_list_repository}
  ///
  /// [videosReader] reads the episodes [readSeriesEpisodeCovers] shows covers
  /// of; without it no episode has one. [videoPolicy] identifies the policy
  /// [videoFilter] and [videosReader] apply now, so covers read under an
  /// earlier one are read again. [checkThumbnail] checks community warnings
  /// before emitting a plain image URL. It returns true for an allowed
  /// thumbnail, false for a warning, and null if the lookup was inconclusive.
  /// A warned video, or an approval that lapses before its URL is emitted,
  /// gives its slot to the next one; an inconclusive one keeps the slot
  /// empty. With it set, [resolveListCovers], [searchAllLists] and
  /// [discoverLists] return no [CuratedList.thumbnailUrls]: their previews
  /// come as videos, for widgets that check warnings while mounted.
  /// [thumbnailStillAllowed] rechecks an allowed image after other reads. It
  /// is called for each URL about to be emitted, so the caller may record it.
  CuratedListRepository({
    required NostrClient nostrClient,
    required FunnelcakeApiClient funnelcakeApiClient,
    BlockedCuratedListFilter? blockFilter,
    CuratedListVideoFilter? videoFilter,
    CuratedListVideosReader? videosReader,
    Object? Function()? videoPolicy,
    Future<bool?> Function(VideoEvent video)? checkThumbnail,
    bool Function(VideoEvent video)? thumbnailStillAllowed,
  }) : _checkThumbnail = checkThumbnail,
       _thumbnailStillAllowed = thumbnailStillAllowed,
       _nostrClient = nostrClient,
       _funnelcakeApiClient = funnelcakeApiClient,
       _blockFilter = blockFilter,
       _videoFilter = videoFilter,
       _videosReader = videosReader,
       _videoPolicy = videoPolicy;

  final NostrClient _nostrClient;
  final FunnelcakeApiClient _funnelcakeApiClient;
  final BlockedCuratedListFilter? _blockFilter;
  final CuratedListVideoFilter? _videoFilter;
  final CuratedListVideosReader? _videosReader;
  final Object? Function()? _videoPolicy;
  final Future<bool?> Function(VideoEvent video)? _checkThumbnail;
  final bool Function(VideoEvent video)? _thumbnailStillAllowed;
  late final _thumbnailResolver = CuratedListThumbnailResolver(
    nostrClient: _nostrClient,
    funnelcakeApiClient: _funnelcakeApiClient,
    hidesPreview: _shouldHidePreview,
    checkThumbnail: _checkThumbnail,
    thumbnailStillAllowed: _thumbnailStillAllowed,
  );
  late final _episodeCoverReader = SeriesEpisodeCoverReader(
    readVideos: _videosReader,
    hidesPreview: _shouldHidePreview,
    currentPolicy: _videoPolicy,
  );
  final Map<String, CuratedList> _subscribedLists = {};
  final Map<String, CuratedList> _ownLists = {};
  bool _hasCompleteSubscriptionSnapshot = false;

  /// Whether the bridge has supplied a complete subscription snapshot.
  ///
  /// Seeded or partial snapshots can expose cached exact identities, but must
  /// not authorize migration or removal of an unresolved saved selection.
  bool get hasCompleteSubscriptionSnapshot => _hasCompleteSubscriptionSnapshot;

  // BehaviorSubject replays last value to late subscribers, fixing race
  // condition where BLoC subscribes AFTER initial emission.
  var _subscriptionSnapshot = CuratedListSubscriptionSnapshot(
    lists: const [],
    isComplete: false,
  );
  late final _subscriptionSnapshotsSubject =
      BehaviorSubject<CuratedListSubscriptionSnapshot>.seeded(
        _subscriptionSnapshot,
      );

  /// The exact latest snapshot, for rejecting superseded queued emissions.
  CuratedListSubscriptionSnapshot get subscriptionSnapshot =>
      _subscriptionSnapshot;

  /// Replays subscribed rows paired with their captured completeness.
  Stream<CuratedListSubscriptionSnapshot> get subscriptionSnapshots =>
      _subscriptionSnapshotsSubject.stream;

  /// A stream of subscribed curated lists.
  ///
  /// Replays the last emitted value to new subscribers (BehaviorSubject).
  Stream<List<CuratedList>> get subscribedListsStream =>
      subscriptionSnapshots.map((snapshot) => snapshot.lists);

  // ---------------------------------------------------------------------------
  // Mutation
  // ---------------------------------------------------------------------------

  /// Replaces the current subscribed lists with [lists].
  ///
  /// This is a **transitional bridge** that lets the Page layer push data
  /// from the legacy Riverpod `CuratedListService` into the repository so
  /// BLoCs can consume it via [subscribedListsStream].
  ///
  /// Each list is keyed by its complete [CuratedList.authorScopedId].
  ///
  /// [isComplete] must be false while subscription metadata or followed copies
  /// are unavailable. Completeness is updated before the stream emits.
  ///
  /// Emits the new list on [subscribedListsStream].
  // TODO(curated-list-migration): Remove once the repository owns its own
  // data loading (Phase 2 — persistence + relay sync). At that point,
  // internal CRUD methods and relay fetch will emit on the stream directly.
  void setSubscribedLists(
    List<CuratedList> lists, {
    bool isComplete = true,
  }) {
    _hasCompleteSubscriptionSnapshot =
        isComplete && !_subscriptionSnapshotsSubject.isClosed;
    _subscribedLists
      ..clear()
      ..addEntries(lists.map((list) => MapEntry(list.authorScopedId, list)));
    _emitSubscribedLists();
  }

  /// Replaces the lists the current user owns with [lists].
  ///
  /// The same transitional bridge as [setSubscribedLists]: the Page layer
  /// pushes `CuratedListService.myLists` so [searchLists] can match the
  /// viewer's own lists, which are not among the subscribed ones. Owned lists
  /// take part in search only; the subscribed stream and lookups are
  /// unaffected. Goes away with [setSubscribedLists] once the repository
  /// loads its own data.
  void setOwnLists(List<CuratedList> lists) {
    _ownLists
      ..clear()
      ..addEntries(lists.map((list) => MapEntry(list.authorScopedId, list)));
  }

  // ---------------------------------------------------------------------------
  // Read-only queries
  // ---------------------------------------------------------------------------

  /// Returns a subscribed list by its complete author-qualified [id].
  ///
  /// A legacy raw d-tag resolves only when exactly one subscribed identity
  /// matches. A missing qualified identity never aliases another author.
  CuratedList? getListById(String id) {
    final exact = _subscribedLists[id];
    if (exact != null || _coordinatePrefix.hasMatch(id)) return exact;

    CuratedList? match;
    for (final list in _subscribedLists.values) {
      if (list.id != id) continue;
      if (match != null) return null;
      match = list;
    }
    return match;
  }

  // Leading or repeated colons remain part of legacy raw d-tags. Only a full
  // Nostr pubkey establishes an explicitly author-qualified missing identity.
  static final _coordinatePrefix = RegExp('^[0-9a-fA-F]{64}:');

  /// Returns an unmodifiable snapshot of all subscribed lists.
  List<CuratedList> getSubscribedLists() =>
      List.unmodifiable(_subscribedLists.values.toList());

  /// Whether the user is subscribed to the list with [listId].
  bool isSubscribedToList(String listId) => getListById(listId) != null;

  /// Whether [videoEventId] is in the subscribed list with [listId].
  ///
  /// Returns `false` if the list does not exist.
  bool isVideoInList(String listId, String videoEventId) {
    final list = getListById(listId);
    return list?.videoEventIds.contains(videoEventId) ?? false;
  }

  /// Whether [ownerPubkey]'s default "My List" is subscribed.
  bool hasDefaultList({required String ownerPubkey}) =>
      getDefaultList(ownerPubkey: ownerPubkey) != null;

  /// Returns [ownerPubkey]'s default "My List", or `null` if not subscribed.
  ///
  /// This subscribed-list query does not infer ownership for authorless rows
  /// or include the viewer's unsubscribed own lists.
  CuratedList? getDefaultList({required String ownerPubkey}) {
    if (ownerPubkey.isEmpty) return null;
    return _subscribedLists['$ownerPubkey:$defaultListId'];
  }

  /// Searches the public lists known locally, the viewer's own and the
  /// subscribed ones, by [query] against name, description, and tags
  /// (case-insensitive).
  ///
  /// A list with no videos is left out, as it is from relay results: search
  /// only surfaces lists with something to watch. Returns an empty list when
  /// [query] is blank.
  List<CuratedList> searchLists(String query) {
    if (query.trim().isEmpty) return [];

    final lowerQuery = query.toLowerCase();
    final matches = <String, CuratedList>{};
    for (final list in [..._ownLists.values, ..._subscribedLists.values]) {
      if (!list.isPublic || !list.hasVideos) continue;
      if (_isBlocked(list.pubkey)) continue;
      if (!_matchesQuery(list, lowerQuery)) continue;
      matches.putIfAbsent(list.authorScopedId, () => list);
    }
    return List.unmodifiable(matches.values);
  }

  static bool _matchesQuery(CuratedList list, String lowerQuery) =>
      list.name.toLowerCase().contains(lowerQuery) ||
      (list.description?.toLowerCase().contains(lowerQuery) ?? false) ||
      list.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));

  /// Returns subscribed public lists that contain the given [tag].
  List<CuratedList> getListsByTag(String tag) {
    return _subscribedLists.values
        .where((list) => list.isPublic && list.tags.contains(tag.toLowerCase()))
        .toList();
  }

  /// Returns all unique tags across subscribed public lists, sorted
  /// alphabetically.
  List<String> getAllTags() {
    final allTags = <String>{};
    for (final list in _subscribedLists.values) {
      if (list.isPublic) {
        allTags.addAll(list.tags);
      }
    }
    return allTags.toList()..sort();
  }

  /// Returns all subscribed lists that contain [videoEventId].
  List<CuratedList> getListsContainingVideo(String videoEventId) {
    return _subscribedLists.values
        .where((list) => list.videoEventIds.contains(videoEventId))
        .toList();
  }

  /// Returns video IDs from the list with [listId], ordered according to the
  /// list's [PlayOrder].
  ///
  /// Returns an empty list if the list does not exist.
  List<String> getOrderedVideoIds(String listId) {
    final list = getListById(listId);
    if (list == null) return [];

    return switch (list.playOrder) {
      PlayOrder.chronological => List.of(list.videoEventIds),
      PlayOrder.reverse => list.videoEventIds.reversed.toList(),
      PlayOrder.manual => List.of(list.videoEventIds),
      PlayOrder.shuffle => (List.of(list.videoEventIds)..shuffle()),
    };
  }

  /// Returns a human-readable summary of which subscribed lists contain
  /// [videoEventId].
  String getVideoListSummary(String videoEventId) {
    final listsContaining = getListsContainingVideo(videoEventId);

    if (listsContaining.isEmpty) {
      return 'Not in any lists';
    }

    if (listsContaining.length == 1) {
      return 'In "${listsContaining.first.name}"';
    }

    if (listsContaining.length <= 3) {
      final names = listsContaining.map((list) => '"${list.name}"').join(', ');
      return 'In $names';
    }

    return 'In ${listsContaining.length} lists';
  }

  // ---------------------------------------------------------------------------
  // Relay search
  // ---------------------------------------------------------------------------

  /// Queries Nostr relays for curated lists matching [query] without
  /// resolving thumbnails.
  Future<List<CuratedList>> _queryListsFromRelays({
    required String query,
    int limit = kPublicListsRelayWindow,
    Set<String>? excludeAuthorScopedIds,
  }) async {
    if (query.trim().isEmpty) return [];

    final lowerQuery = query.toLowerCase();
    final excluded = excludeAuthorScopedIds ?? const {};

    final events = await _nostrClient.queryEvents(
      [
        Filter(kinds: [_curatedListKind], limit: limit),
      ],
      timeout: kPublicCuratedListsRelayReadTimeout,
    );

    return _publicListsWithVideos(
      events,
      where: (list) =>
          !excluded.contains(list.authorScopedId) &&
          _matchesQuery(list, lowerQuery),
    );
  }

  /// The public lists with videos among [events], by authors who are not
  /// blocked, that pass [where], and, with [onlyMadeInDivine], whose newest
  /// revision names Divine in its `client` tag.
  List<CuratedList> _publicListsWithVideos(
    List<Event> events, {
    bool Function(CuratedList list)? where,
    bool onlyMadeInDivine = false,
  }) {
    final results = <CuratedList>[];
    // The newest revision wins before any filter, or an older populated one
    // would surface for a list its author has since emptied or renamed.
    for (final event in CuratedListConverter.latestRevisions(events)) {
      if (_isBlocked(event.pubkey)) continue;
      if (onlyMadeInDivine && !Nip89ClientTag.namesDivine(event.tags)) {
        continue;
      }
      final list = CuratedListConverter.fromEvent(event);
      if (list == null) continue;
      if (!list.isPublic || !list.hasVideos) continue;
      if (where != null && !where(list)) continue;
      results.add(list);
    }
    return results;
  }

  bool _isBlocked(String? pubkey) {
    final blockFilter = _blockFilter;
    if (blockFilter == null || pubkey == null || pubkey.isEmpty) {
      return false;
    }
    return blockFilter(pubkey);
  }

  /// Searches public video lists for [query], FunnelCake's list index first.
  ///
  /// When the index answers, its lists are the result, in the server's order,
  /// and no relay is searched. They arrive progressively, so the UI can show
  /// them before their previews resolve:
  ///
  /// 1. The index's summaries: names and video counts, no video references
  ///    (see [CuratedListSearchResult.isComplete]).
  /// 2. The lists completed from their own events, read from relays by
  ///    coordinate. A list whose newest revision is private or empty drops
  ///    out; one the relays do not return stays a summary.
  /// 3. The complete lists with thumbnails resolved.
  ///
  /// The index leaves out lists published since its last refresh, which
  /// runs every 30 minutes.
  ///
  /// When the index is unconfigured, fails or takes longer than
  /// [kCuratedListSearchIndexTimeout], the local and relay search stands in:
  ///
  /// 1. Local matches (no thumbnails)
  /// 2. Local matches with thumbnails resolved
  /// 3. Local + relay matches merged (relay items without thumbnails)
  /// 4. Fully enriched (relay thumbnails resolved)
  ///
  /// Either way, results are deduplicated by author-qualified list coordinate
  /// (pubkey + d-tag), and lists by blocked authors are left out.
  Stream<List<CuratedListSearchResult>> searchAllLists(
    String query, {
    int maxThumbnails = 5,
  }) async* {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final summaries = await _searchListIndex(trimmed);
    if (summaries == null) {
      yield* _searchLocalAndRelays(query, maxThumbnails: maxThumbnails).map(
        (lists) => List<CuratedListSearchResult>.unmodifiable(
          lists.map(CuratedListSearchResult.new),
        ),
      );
      return;
    }

    yield* _completeIndexResults(summaries, maxThumbnails: maxThumbnails);
  }

  /// One page of public video lists to browse, FunnelCake's list index
  /// first, in the index's order (most recently updated first today), at
  /// most [limit] of them. [cursor] is the
  /// [CuratedListDiscoveryPage.nextCursor] of the page before; without it,
  /// the first page.
  ///
  /// When the index answers, its lists arrive in the three steps
  /// [searchAllLists] describes: summaries, the lists completed from their own
  /// events, then thumbnails, each emission carrying the index's cursor of the
  /// next page. The index leaves out lists published since its last refresh,
  /// which runs every 30 minutes.
  ///
  /// For the first page only, when the index is unconfigured, fails or takes
  /// longer than [kCuratedListSearchIndexTimeout], the newest
  /// [kPublicListsRelayWindow] list events on relays stand in: their public
  /// lists with videos, newest first, up to [relayLimit] (or [limit] when
  /// omitted), then the same lists with thumbnails resolved, with no next
  /// page. That read throws [PublicCuratedListReadUnavailableException] when
  /// no relay answered and nothing arrived. The relays have no cursor to
  /// continue from, so a later page comes from the index alone.
  ///
  /// Either way, empty lists and lists by blocked authors or by
  /// [excludeAuthor] are left out, and each list gets up to [maxThumbnails]
  /// thumbnails. A page can therefore hold fewer than [limit] lists, or none,
  /// and still have a next page. With [excludeSeries], so are video series,
  /// which [discoverSeries] lists instead: the index is asked to leave them
  /// out, and a series it or the relays still return is dropped.
  ///
  /// With [onlyMadeInDivine], only lists whose latest revision names Divine
  /// in its `client` tag (NIP-89) are kept: the index is asked for them, on
  /// every page, and the relays' lists are checked with
  /// [Nip89ClientTag.namesDivine], the rule the index applies. When the
  /// relays stand in and hold no list made in Divine, the read throws
  /// [PublicCuratedListReadUnavailableException] rather than answer "none":
  /// Divine's relay may just have missed the deadline. Without it, lists from
  /// every app come back.
  ///
  /// For a page after the first, throws
  /// [PublicCuratedListReadUnavailableException] when the index is not
  /// configured and a [FunnelcakeException] when the index read fails.
  Stream<CuratedListDiscoveryPage> discoverLists({
    required int limit,
    int? relayLimit,
    String? cursor,
    String? excludeAuthor,
    int maxThumbnails = 5,
    bool excludeSeries = false,
    bool onlyMadeInDivine = false,
  }) async* {
    final hasCursor = cursor != null && cursor.isNotEmpty;
    if (hasCursor && !_funnelcakeApiClient.isAvailable) {
      throw const PublicCuratedListReadUnavailableException();
    }
    final indexed = await _discoverListIndex(
      limit: limit,
      cursor: hasCursor ? cursor : null,
      excludeAuthor: excludeAuthor,
      excludeSeries: excludeSeries,
      onlyMadeInDivine: onlyMadeInDivine,
    );
    if (indexed != null) {
      final (summaries, nextCursor) = indexed;
      yield* _completeIndexResults(
        summaries,
        maxThumbnails: maxThumbnails,
        onlyMadeInDivine: onlyMadeInDivine,
      ).map(
        (lists) => CuratedListDiscoveryPage(
          lists: excludeSeries
              ? List<CuratedListSearchResult>.unmodifiable(
                  lists.where((result) => !result.list.isSeries),
                )
              : lists,
          nextCursor: nextCursor,
        ),
      );
      return;
    }

    final lists =
        (await _discoverListsFromRelays(
              onlyMadeInDivine: onlyMadeInDivine,
            ))
            .where((list) => list.pubkey != excludeAuthor)
            .where((list) => !excludeSeries || !list.isSeries)
            .take(relayLimit ?? limit)
            .toList();
    yield CuratedListDiscoveryPage(
      lists: List.unmodifiable(lists.map(CuratedListSearchResult.new)),
    );
    if (lists.isEmpty) return;
    final enriched = await _resolveGalleryThumbnails(
      lists,
      maxThumbnails: maxThumbnails,
    );
    yield CuratedListDiscoveryPage(
      lists: List.unmodifiable(enriched.map(CuratedListSearchResult.new)),
    );
  }

  /// Emits the index's [summaries], then the lists completed from relays,
  /// then the complete ones with thumbnails resolved.
  Stream<List<CuratedListSearchResult>> _completeIndexResults(
    List<CuratedListSearchResult> summaries, {
    required int maxThumbnails,
    bool onlyMadeInDivine = false,
  }) async* {
    yield List.unmodifiable(summaries);
    if (summaries.isEmpty) return;

    final completed = await _completeFromRelays(
      summaries,
      onlyMadeInDivine: onlyMadeInDivine,
    );
    yield List.unmodifiable(completed);

    final complete = [
      for (final result in completed)
        if (result.isComplete) result.list,
    ];
    if (complete.isEmpty) return;
    final enriched = {
      for (final list in await _resolveGalleryThumbnails(
        complete,
        maxThumbnails: maxThumbnails,
      ))
        list.authorScopedId: list,
    };
    yield List.unmodifiable([
      for (final result in completed)
        switch (enriched[result.list.authorScopedId]) {
          final list? => CuratedListSearchResult(list),
          _ => result,
        },
    ]);
  }

  /// One page of FunnelCake's video lists, at most [limit], as summaries
  /// without lists by [excludeAuthor], with the cursor of the next page.
  ///
  /// For the first page ([cursor] null) returns `null` when the index is
  /// unconfigured, fails, or takes longer than
  /// [kCuratedListSearchIndexTimeout], so the relays can stand in. A later
  /// page has nothing to fall back to, so its read failure is thrown instead.
  Future<(List<CuratedListSearchResult>, String?)?> _discoverListIndex({
    required int limit,
    required String? cursor,
    required String? excludeAuthor,
    required bool excludeSeries,
    required bool onlyMadeInDivine,
  }) async {
    Future<ListSearchResponse> request() => _funnelcakeApiClient.discoverLists(
      kind: PublicListKind.videos,
      limit: min(limit, FunnelcakeApiClient.maxListSearchLimit),
      cursor: cursor,
      series: excludeSeries ? PublicListSeriesFilter.exclude : null,
      client: onlyMadeInDivine ? PublicListClientFilter.divine : null,
    );
    final ListSearchResponse page;
    if (cursor != null) {
      page = await request();
    } else {
      if (!_funnelcakeApiClient.isAvailable) return null;
      try {
        page = await request().timeout(kCuratedListSearchIndexTimeout);
      } on Exception {
        return null;
      }
    }
    final summaries = _summariesFrom(
      page.cards.where(
        (card) =>
            card.pubkey != excludeAuthor &&
            !(excludeSeries && (card.isSeries ?? false)),
      ),
    );
    return (summaries, page.nextCursor);
  }

  /// One page of the public video series every creator made, from
  /// FunnelCake's list index, in [order]: the most recently updated series
  /// first by default. [cursor] is the [SeriesDiscoveryPage.nextCursor] of
  /// the page before, read in the same [order].
  ///
  /// A server from before list sorting answers
  /// [SeriesDiscoveryOrder.popular] in the default order.
  ///
  /// Emits the index's page first, each series with the leading episodes the
  /// index previews. Then, when the page holds any series, it emits the page
  /// again with every series the relays returned completed from its own
  /// event ([DiscoveredSeries.isComplete]), which gives its exact episode
  /// count and where each episode sits in the list. A series whose newest
  /// revision is private, empty or no longer a series drops out then.
  ///
  /// A card counts as a series only when the index says it is one. A server
  /// from before series discovery does not say, so its cards are all left
  /// out: the series marker is not a tag relays can filter on, so the relays
  /// cannot stand in. Series by blocked authors are left out too, and so are
  /// previewed videos by anyone but the series' creator, which are not
  /// episodes.
  ///
  /// Throws [PublicCuratedListReadUnavailableException] when the index is not
  /// configured, and a [FunnelcakeException] when the index read fails.
  Stream<SeriesDiscoveryPage> discoverSeries({
    String? cursor,
    int limit = kSeriesDiscoveryPageSize,
    SeriesDiscoveryOrder order = SeriesDiscoveryOrder.newest,
  }) async* {
    if (!_funnelcakeApiClient.isAvailable) {
      throw const PublicCuratedListReadUnavailableException();
    }
    final page = await _funnelcakeApiClient.discoverLists(
      kind: PublicListKind.videos,
      limit: limit,
      cursor: cursor,
      series: PublicListSeriesFilter.only,
      sort: switch (order) {
        // The server's default, so the request stays as it always was.
        SeriesDiscoveryOrder.newest => null,
        SeriesDiscoveryOrder.popular => PublicListSort.popular,
      },
    );
    final series = <String, DiscoveredSeries>{};
    for (final card in page.cards) {
      if (card.kind != _curatedListKind || card.isSeries != true) continue;
      if (card.itemCount <= 0 || _isBlocked(card.pubkey)) continue;
      final found = _seriesFrom(card);
      series.putIfAbsent(found.list.authorScopedId, () => found);
    }
    yield SeriesDiscoveryPage(
      series: List.unmodifiable(series.values),
      nextCursor: page.nextCursor,
    );
    if (series.isEmpty) return;

    final completed = {
      for (final result in await _completeFromRelays([
        for (final found in series.values)
          CuratedListSearchResult.summary(
            list: found.list,
            itemCount: found.episodeCount,
          ),
      ]))
        result.list.authorScopedId: result,
    };
    yield SeriesDiscoveryPage(
      series: List.unmodifiable(
        series.values
            .map((found) => _completedSeries(found, completed))
            .nonNulls,
      ),
      nextCursor: page.nextCursor,
    );
  }

  /// The covers the viewer may see of a discovered series' [episodes], and
  /// the episodes their preview policy hides.
  ///
  /// The index's own cover URLs lack the metadata that policy needs, so this
  /// reads the episodes' videos, in one batch, when it has not read them
  /// under the current policy in the last [kSeriesEpisodeCoversTtl]. An
  /// episode not by [author], the series' creator, is hidden, and one that
  /// could not be read has no cover.
  ///
  /// Rethrows what the injected video reader throws.
  Future<SeriesEpisodeCovers> readSeriesEpisodeCovers({
    required String? author,
    required List<DiscoveredSeriesEpisode> episodes,
  }) => _episodeCoverReader.read(author: author, episodes: episodes);

  /// What [readSeriesEpisodeCovers] would return without reading anything,
  /// or null when it has to read.
  SeriesEpisodeCovers? cachedSeriesEpisodeCovers({
    required String? author,
    required List<DiscoveredSeriesEpisode> episodes,
  }) => _episodeCoverReader.cached(author: author, episodes: episodes);

  /// Drops all cached series episode covers and the retained policy token.
  void clearSeriesEpisodeCovers() => _episodeCoverReader.clear();

  /// [card] as a series summary, previewing only its creator's videos.
  static DiscoveredSeries _seriesFrom(PublicListCard card) {
    final owner = card.pubkey.toLowerCase();
    final episodes = card.previews.where(
      (preview) => preview.pubkey.toLowerCase() == owner,
    );
    return DiscoveredSeries(
      list: CuratedList(
        id: card.dTag,
        name: card.title.isNotEmpty
            ? card.title
            : CuratedListConverter.untitledListName,
        pubkey: card.pubkey,
        videoEventIds: const [],
        description: CuratedList.legacyPublicDescription(card.description),
        createdAt: card.updatedAt,
        updatedAt: card.updatedAt,
      ),
      episodeCount: card.itemCount,
      episodes: List.unmodifiable([
        for (final (index, preview) in episodes.indexed)
          DiscoveredSeriesEpisode(
            number: index + 1,
            videoId: preview.id,
            title: preview.title,
            thumbnailUrl: preview.thumbnail.isEmpty ? null : preview.thumbnail,
          ),
      ]),
    );
  }

  /// [found] as the relays left it in [completed]: completed from its own
  /// event, kept as a summary when the relays returned none or only an older
  /// revision, or null when its newest revision is no longer a public series
  /// with episodes.
  static DiscoveredSeries? _completedSeries(
    DiscoveredSeries found,
    Map<String, CuratedListSearchResult> completed,
  ) {
    final result = completed[found.list.authorScopedId];
    if (result == null) return null;
    if (!result.isComplete) return found;
    final list = result.list;
    if (!list.isSeries || list.seriesEpisodes.isEmpty) return null;
    return found.completedWith(list);
  }

  /// The newest public video lists with videos on relays, newest first, only
  /// those whose newest revision names Divine when [onlyMadeInDivine].
  ///
  /// Throws [PublicCuratedListReadUnavailableException] when no relay
  /// answered and nothing arrived, and with [onlyMadeInDivine] when no list
  /// made in Divine arrived.
  Future<List<CuratedList>> _discoverListsFromRelays({
    required bool onlyMadeInDivine,
  }) async {
    final read = await _nostrClient.readEvents(
      [
        Filter(kinds: [_curatedListKind], limit: kPublicListsRelayWindow),
      ],
      useCache: false,
      timeout: kPublicCuratedListsRelayReadTimeout,
    );
    if (read.events.isEmpty && read.answeredNetworkRelayCount == 0) {
      throw const PublicCuratedListReadUnavailableException();
    }
    final lists = _publicListsWithVideos(
      read.events,
      onlyMadeInDivine: onlyMadeInDivine,
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    // Divine's relay can miss the read's deadline while others answer with
    // other apps' lists alone. No Divine list then means it was not reached,
    // not that there is none, so the gallery shows an error, not "no lists".
    if (onlyMadeInDivine && lists.isEmpty) {
      throw const PublicCuratedListReadUnavailableException();
    }
    return lists;
  }

  /// Searches FunnelCake's list index for video lists matching [query].
  ///
  /// Returns `null` when the index is unconfigured, fails, or takes longer
  /// than [kCuratedListSearchIndexTimeout]; otherwise its summaries in the
  /// server's order, without empty lists or lists by blocked authors.
  Future<List<CuratedListSearchResult>?> _searchListIndex(String query) async {
    if (!_funnelcakeApiClient.isAvailable) return null;
    final ListSearchResponse page;
    try {
      page = await _funnelcakeApiClient
          .searchLists(
            query: query,
            kind: PublicListKind.videos,
            limit: kCuratedListSearchIndexLimit,
          )
          .timeout(kCuratedListSearchIndexTimeout);
    } on Exception {
      return null;
    }
    return _summariesFrom(page.cards);
  }

  /// Summaries of the video lists among [cards], in their order, without
  /// empty lists, lists by blocked authors, or repeated coordinates.
  List<CuratedListSearchResult> _summariesFrom(Iterable<PublicListCard> cards) {
    final summaries = <String, CuratedListSearchResult>{};
    for (final card in cards) {
      if (card.kind != _curatedListKind || card.itemCount <= 0) continue;
      if (_isBlocked(card.pubkey)) continue;
      final list = CuratedList(
        id: card.dTag,
        name: card.title.isNotEmpty
            ? card.title
            : CuratedListConverter.untitledListName,
        pubkey: card.pubkey,
        videoEventIds: const [],
        description: CuratedList.legacyPublicDescription(card.description),
        createdAt: card.updatedAt,
        updatedAt: card.updatedAt,
      );
      summaries.putIfAbsent(
        list.authorScopedId,
        () => CuratedListSearchResult.summary(
          list: list,
          itemCount: card.itemCount,
        ),
      );
    }
    return summaries.values.toList();
  }

  /// Completes [summaries] from their lists' own events, read from relays by
  /// coordinate, keeping their order.
  ///
  /// A list whose newest revision is private or has no videos is dropped, and
  /// with [onlyMadeInDivine] so is one whose newest revision does not name
  /// Divine. A list the relays do not return, or only in a revision older than
  /// the summary's, stays a summary, as do all of them when the read fails.
  Future<List<CuratedListSearchResult>> _completeFromRelays(
    List<CuratedListSearchResult> summaries, {
    bool onlyMadeInDivine = false,
  }) async {
    final List<Event> events;
    try {
      events = await _nostrClient.queryEvents(
        [
          Filter(
            kinds: [_curatedListKind],
            authors: {for (final s in summaries) s.list.pubkey!}.toList(),
            d: {for (final s in summaries) s.list.id}.toList(),
          ),
        ],
        timeout: kPublicCuratedListsRelayReadTimeout,
      );
    } on Exception {
      return summaries;
    }

    final newest = <String, CuratedList>{};
    final madeElsewhere = <String>{};
    for (final event in CuratedListConverter.latestRevisions(events)) {
      final list = CuratedListConverter.fromEvent(event);
      if (list == null) continue;
      newest[list.authorScopedId] = list;
      if (onlyMadeInDivine && !Nip89ClientTag.namesDivine(event.tags)) {
        madeElsewhere.add(list.authorScopedId);
      }
    }

    final results = <CuratedListSearchResult>[];
    for (final summary in summaries) {
      final list = newest[summary.list.authorScopedId];
      if (list == null || list.updatedAt.isBefore(summary.list.updatedAt)) {
        results.add(summary);
      } else if (list.isPublic &&
          list.hasVideos &&
          !madeElsewhere.contains(list.authorScopedId)) {
        results.add(CuratedListSearchResult(list));
      }
    }
    return results;
  }

  /// Searches the lists held locally and the newest public lists on relays
  /// for [query], the fallback when the list index does not answer.
  ///
  /// See [searchAllLists] for its four emissions.
  Stream<List<CuratedList>> _searchLocalAndRelays(
    String query, {
    required int maxThumbnails,
  }) async* {
    final localResults = [
      for (final list in searchLists(query))
        list.copyWith(thumbnailUrls: const []),
    ];
    final merged = <String, CuratedList>{
      for (final list in localResults) list.authorScopedId: list,
    };

    // Yield 1: local results immediately (no thumbnails)
    yield List.unmodifiable(merged.values.toList());

    // Yield 2: local results with thumbnails resolved
    final enrichedLocal = await _resolveGalleryThumbnails(
      merged.values.toList(),
      maxThumbnails: maxThumbnails,
    );
    merged
      ..clear()
      ..addEntries(enrichedLocal.map((l) => MapEntry(l.authorScopedId, l)));
    yield List.unmodifiable(merged.values.toList());

    // Yield 3: relay results merged (no thumbnails on new items)
    final relayResults = await _queryListsFromRelays(
      query: query,
      excludeAuthorScopedIds: merged.keys.toSet(),
    );
    for (final list in relayResults) {
      merged[list.authorScopedId] = list;
    }
    yield List.unmodifiable(merged.values.toList());

    // Yield 4: relay thumbnails resolved
    final enrichedRelay = await _resolveGalleryThumbnails(
      relayResults,
      maxThumbnails: maxThumbnails,
    );
    for (final list in enrichedRelay) {
      merged[list.authorScopedId] = list;
    }
    yield List.unmodifiable(merged.values.toList());
  }

  // ---------------------------------------------------------------------------
  // Lists holding a video
  // ---------------------------------------------------------------------------

  /// The public lists with videos that hold [video], by authors who are not
  /// blocked, the most recently updated first.
  ///
  /// A list names a video by its coordinate, by the `34236:` coordinate Divine
  /// wrote for a Kind 34235 video before #10776, or by the event id of one of
  /// its versions, so the relays are asked for all of them. A relay can still
  /// serve an older revision that names the video after its author took it
  /// out, so each list found is read again by its own coordinate, and only a
  /// list whose newest revision still holds [video] is kept. When that second
  /// read fails, the revisions the first one found decide.
  ///
  /// The read asks each relay for at most [kListsHoldingVideoLimit] lists per
  /// name. When as many came back for one name, a relay may have held back
  /// more, and the result is not [ListsHoldingVideo.isComplete].
  ///
  /// A private list is never found: its items are sealed to its owner. An
  /// event id that is not 64 lowercase hex characters is not asked for, since
  /// a relay that cannot parse it closes the whole read. No lists, and not
  /// complete, when the relays cannot be read.
  Future<ListsHoldingVideo> fetchPublicListsHolding(
    CuratedListVideo video,
  ) async {
    final address = video.address;
    final addresses = [
      ?address,
      if (address != null) ?legacyVideoCoordinateFor(address),
    ];
    final eventId = _hexEventId.hasMatch(video.eventId) ? video.eventId : null;
    if (addresses.isEmpty && eventId == null) {
      return const ListsHoldingVideo(lists: [], isComplete: true);
    }

    final List<Event> found;
    try {
      found = await _nostrClient.queryEvents(
        [
          if (addresses.isNotEmpty)
            Filter(
              kinds: [_curatedListKind],
              a: addresses,
              limit: kListsHoldingVideoLimit,
            ),
          if (eventId != null)
            Filter(
              kinds: [_curatedListKind],
              e: [eventId],
              limit: kListsHoldingVideoLimit,
            ),
        ],
        timeout: kPublicCuratedListsRelayReadTimeout,
      );
    } on Exception {
      return const ListsHoldingVideo(lists: [], isComplete: false);
    }

    final isComplete =
        !_reachedLimit(found, 'a', addresses.toSet()) &&
        !_reachedLimit(found, 'e', {?eventId});
    final candidates = _publicListsWithVideos(found, where: video.isIn);
    if (candidates.isEmpty) {
      return ListsHoldingVideo(lists: const [], isComplete: isComplete);
    }

    final wanted = {for (final list in candidates) list.authorScopedId};
    final current = await _readRevisionsOf(candidates);
    final lists = _publicListsWithVideos(
      [...found, ...current],
      where: (list) => wanted.contains(list.authorScopedId) && video.isIn(list),
    )..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return ListsHoldingVideo(lists: lists, isComplete: isComplete);
  }

  /// A NIP-01 event id: 64 lowercase hex characters.
  static final _hexEventId = RegExp(r'^[0-9a-f]{64}$');

  /// Whether as many [events] name one of [values] in a [tagName] tag as the
  /// read asked for.
  ///
  /// Each relay answers with at most [kListsHoldingVideoLimit] of them, so
  /// fewer distinct events in total means no relay held any back.
  bool _reachedLimit(List<Event> events, String tagName, Set<String> values) {
    if (values.isEmpty) return false;
    final naming = {
      for (final event in events)
        if (event.tags.any(
          (tag) =>
              tag.length > 1 && tag[0] == tagName && values.contains(tag[1]),
        ))
          event.id,
    };
    return naming.length >= kListsHoldingVideoLimit;
  }

  /// The revisions of [lists] the relays hold, read by coordinate, or none
  /// when the read fails.
  ///
  /// Asking for every author and every d-tag also matches pairs that are not
  /// among [lists]; the caller keeps only the coordinates it asked about.
  Future<List<Event>> _readRevisionsOf(List<CuratedList> lists) async {
    try {
      return await _nostrClient.queryEvents(
        [
          Filter(
            kinds: [_curatedListKind],
            authors: {for (final list in lists) ?list.pubkey}.toList(),
            d: {for (final list in lists) list.id}.toList(),
          ),
        ],
        timeout: kPublicCuratedListsRelayReadTimeout,
      );
    } on Exception {
      return const [];
    }
  }

  // ---------------------------------------------------------------------------
  // Series
  // ---------------------------------------------------------------------------

  static final _seriesAddress = RegExp(
    r'^30005:([0-9a-f]{64}):(.+)$',
    dotAll: true,
  );

  /// In-flight reads share this repository's relay client and cache generation.
  final _seriesReads =
      <String, ({int generation, Future<CuratedList?> result})>{};

  /// CacheSync's series keys are shared across repository lifetimes. Keep
  /// cache coordination only while a relay read or cache change uses it.
  static final _seriesCacheStates = <String, _SeriesCacheState>{};

  static _SeriesCacheState _seriesCacheState(String key) =>
      _seriesCacheStates.putIfAbsent(key, _SeriesCacheState.new);

  static void _releaseIdleSeriesCacheState(
    String key,
    _SeriesCacheState state,
  ) {
    if (state.readers == 0 && state.pendingChange == null) {
      _seriesCacheStates.remove(key);
    }
  }

  static String _seriesCacheKey(String seriesCoordinate) =>
      'global:series-list:v1:$seriesCoordinate';

  /// The public series [authorPubkey] has published that have at least one
  /// episode, the one published or changed most recently first, and series
  /// changed at the same second in id order, however the relays sent them.
  ///
  /// Reads the author's lists from relays, keeps the newest revision of each,
  /// and leaves out private lists and lists not marked as a series. Empty
  /// when the author is blocked.
  ///
  /// Throws [PublicCuratedListReadUnavailableException] when no relay
  /// answered and nothing arrived, so an empty answer always means the author
  /// has no series.
  Future<List<CuratedList>> fetchPublicSeriesBy(String authorPubkey) async {
    final read = await _nostrClient.readEvents(
      [
        Filter(
          kinds: [_curatedListKind],
          authors: [authorPubkey],
          limit: kPublicListsRelayWindow,
        ),
      ],
      useCache: false,
      timeout: kPublicCuratedListsRelayReadTimeout,
    );
    if (read.events.isEmpty && read.answeredNetworkRelayCount == 0) {
      throw const PublicCuratedListReadUnavailableException();
    }
    return _publicListsWithVideos(
      [
        for (final event in read.events)
          if (event.pubkey == authorPubkey) event,
      ],
      where: (list) => list.isSeries && list.seriesEpisodes.isNotEmpty,
    )..sort((a, b) {
      final byDate = b.createdAt.compareTo(a.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
  }

  /// The series at [seriesCoordinate] (`30005:<pubkey>:<d-tag>`) when it is a
  /// list marked as a series and [episodeCoordinate] is one of its
  /// [CuratedList.seriesEpisodes]; otherwise null. A private list never is:
  /// its episodes are sealed to its owner.
  ///
  /// A series read from relays is cached for [kSeriesListCacheTtl]. A cached
  /// copy that does not hold [episodeCoordinate] is never the answer, since
  /// it may predate that episode: the series is read from relays again first.
  ///
  /// Also null when [seriesCoordinate] is malformed or the relays cannot be
  /// read. The cache only saves reads: when it fails, the relays answer.
  Future<CuratedList?> fetchSeriesContaining({
    required String seriesCoordinate,
    required String episodeCoordinate,
  }) async {
    final revision = await fetchSeriesRevision(
      seriesCoordinate: seriesCoordinate,
      episodeCoordinate: episodeCoordinate,
    );
    return revision != null &&
            revision.isPublic &&
            revision.isSeries &&
            revision.seriesEpisodes.contains(episodeCoordinate)
        ? revision
        : null;
  }

  /// Reads the revision at [seriesCoordinate] even if the newest list is no
  /// longer a public series or no longer contains [episodeCoordinate].
  ///
  /// A cached public series containing the episode can answer; otherwise it
  /// reads the relays. Null when [seriesCoordinate] is malformed or no
  /// revision could be read.
  Future<CuratedList?> fetchSeriesRevision({
    required String seriesCoordinate,
    required String episodeCoordinate,
  }) async {
    final address = _seriesAddress.firstMatch(seriesCoordinate);
    if (address == null) return null;
    final key = _seriesCacheKey(seriesCoordinate);

    final cached = await _readCachedSeries(key);
    if (cached != null) {
      if (cached.isPublic &&
          cached.isSeries &&
          cached.seriesEpisodes.contains(episodeCoordinate)) {
        return cached;
      }
      await _forgetCachedSeries(key);
    }

    return _readSeriesOnce(
      key,
      pubkey: address[1]!,
      dTag: address[2]!,
    );
  }

  /// Drops the cached copy of the series at [seriesCoordinate], so the next
  /// [fetchSeriesRevision] reads it from relays. Call it once this device
  /// has changed the series.
  ///
  /// A relay read already in flight still answers the lookups waiting on it,
  /// but it may predate the change, so it neither caches what it read nor
  /// answers a later lookup. A cache write already under way finishes first,
  /// and its copy is dropped too.
  ///
  /// Never throws: a cache that cannot drop the copy keeps it until its TTL
  /// expires.
  Future<void> forgetSeries(String seriesCoordinate) {
    final key = _seriesCacheKey(seriesCoordinate);
    _seriesCacheState(key).generation++;
    return _forgetCachedSeries(key);
  }

  /// Joins the current relay read of [key] in this repository or starts one.
  Future<CuratedList?> _readSeriesOnce(
    String key, {
    required String pubkey,
    required String dTag,
  }) async {
    final state = _seriesCacheState(key);
    final generation = state.generation;
    final inFlight = _seriesReads[key];
    if (inFlight != null && inFlight.generation == generation) {
      return inFlight.result;
    }

    state.readers++;
    final read = _readSeriesFromRelays(
      key,
      pubkey: pubkey,
      dTag: dTag,
      canCache: () => state.generation == generation,
    );
    _seriesReads[key] = (generation: generation, result: read);
    try {
      return await read;
    } finally {
      if (identical(_seriesReads[key]?.result, read)) {
        _seriesReads.remove(key);
      }
      state.readers--;
      _releaseIdleSeriesCacheState(key, state);
    }
  }

  /// Reads the newest revision of the list by [pubkey] with [dTag] from
  /// relays and caches it under [key] when it is a public series, unless
  /// [forgetSeries] ran during the read.
  Future<CuratedList?> _readSeriesFromRelays(
    String key, {
    required String pubkey,
    required String dTag,
    required bool Function() canCache,
  }) async {
    final List<Event> events;
    try {
      events = await _nostrClient.queryEvents(
        [
          Filter(
            kinds: [_curatedListKind],
            authors: [pubkey],
            d: [dTag],
          ),
        ],
        timeout: kPublicCuratedListsRelayReadTimeout,
      );
    } on Exception {
      return null;
    }

    final newest = CuratedListConverter.latestRevisions([
      for (final event in events)
        if (event.kind == _curatedListKind &&
            event.pubkey == pubkey &&
            CuratedListConverter.extractDTag(event) == dTag)
          event,
    ]).firstOrNull;
    final list = newest == null ? null : CuratedListConverter.fromEvent(newest);
    if (list == null || !list.isPublic || !list.isSeries) return list;

    await _changeCachedSeries(key, () async {
      if (!canCache()) return;
      try {
        await CacheSync.write(
          key: key,
          value: list,
          toJson: (list) => jsonEncode(list.toJson()),
          ttl: kSeriesListCacheTtl,
        );
      } on Object {
        // Not cached: the next read asks the relays again.
      }
    });
    return list;
  }

  /// Runs [change] to the cached copy at [key] once the changes to it that
  /// started earlier have finished. [change] must not throw.
  Future<void> _changeCachedSeries(
    String key,
    Future<void> Function() change,
  ) async {
    final state = _seriesCacheState(key);
    final earlier = state.pendingChange;
    final completed = Completer<void>();
    final tail = completed.future;
    state.pendingChange = tail;
    try {
      if (earlier != null) await earlier;
      await change();
    } finally {
      completed.complete();
      if (identical(state.pendingChange, tail)) {
        state.pendingChange = null;
      }
      _releaseIdleSeriesCacheState(key, state);
    }
  }

  Future<CuratedList?> _readCachedSeries(String key) async {
    try {
      return await CacheSync.read(
        key: key,
        fromJson: (json) =>
            CuratedList.fromJson(jsonDecode(json) as Map<String, dynamic>),
      );
    } on Object {
      return null;
    }
  }

  Future<void> _forgetCachedSeries(String key) =>
      _changeCachedSeries(key, () async {
        try {
          await CacheSync.invalidate(key);
        } on Object {
          // A copy left behind expires with its TTL; a lookup for an episode
          // it lacks reads the relays anyway.
        }
      });

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Releases resources held by this repository.
  ///
  /// Idempotent — safe to call multiple times.
  Future<void> dispose() async {
    _episodeCoverReader.clear();
    _hasCompleteSubscriptionSnapshot = false;
    _subscriptionSnapshot = CuratedListSubscriptionSnapshot(
      lists: getSubscribedLists(),
      isComplete: false,
    );
    if (!_subscriptionSnapshotsSubject.isClosed) {
      await _subscriptionSnapshotsSubject.close();
    }
  }

  // ---------------------------------------------------------------------------
  // Thumbnail resolution
  // ---------------------------------------------------------------------------

  /// Resolves up to [maxThumbnails] thumbnail URLs for each of [lists].
  ///
  /// For callers that render plain image URLs, such as the profile's My Lists
  /// gallery. With a `checkThumbnail` set, every URL has passed it.
  Future<List<CuratedList>> resolveListThumbnails(
    List<CuratedList> lists, {
    int maxThumbnails = 5,
  }) async => (await _thumbnailResolver.resolve(
    lists,
    maxThumbnails: maxThumbnails,
  )).lists;

  /// Resolves one cover per row. [curatedListCoverKey] locates the video
  /// so the row can apply community warnings while the cover is on screen.
  Future<({List<CuratedList> lists, Map<String, VideoEvent> covers})>
  resolveListCovers(
    List<CuratedList> lists,
  ) => _thumbnailResolver.resolve(
    lists,
    maxThumbnails: 1,
    includeRowCovers: true,
  );

  /// Resolves video candidates for gallery widgets that check warnings while
  /// mounted. The result stays attached to the existing page or search.
  Future<List<CuratedList>> _resolveGalleryThumbnails(
    List<CuratedList> lists, {
    required int maxThumbnails,
  }) async => (await _thumbnailResolver.resolve(
    lists,
    maxThumbnails: maxThumbnails,
    includeGalleryVideos: true,
  )).lists;

  bool _shouldHidePreview(VideoEvent video) =>
      _isBlocked(video.pubkey) || (_videoFilter?.call(video) ?? false);

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  void _emitSubscribedLists() {
    _subscriptionSnapshot = CuratedListSubscriptionSnapshot(
      lists: getSubscribedLists(),
      isComplete: _hasCompleteSubscriptionSnapshot,
    );
    if (!_subscriptionSnapshotsSubject.isClosed) {
      _subscriptionSnapshotsSubject.add(_subscriptionSnapshot);
    }
  }
}

class _SeriesCacheState {
  int generation = 0;
  int readers = 0;
  Future<void>? pendingChange;
}
