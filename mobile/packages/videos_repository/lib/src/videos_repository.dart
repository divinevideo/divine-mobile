// ABOUTME: Repository for video operations with Nostr.
// ABOUTME: Orchestrates NostrClient for fetching and
// ABOUTME: VideoLocalStorage for caching.
// ABOUTME: Paginates feeds and streams progressively resolved curated lists.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/src/author_feed_result.dart';
import 'package:videos_repository/src/badge_video_pager.dart';
import 'package:videos_repository/src/home_feed_result.dart';
import 'package:videos_repository/src/in_memory_feed_cache.dart';
import 'package:videos_repository/src/latest_video_revision.dart';
import 'package:videos_repository/src/popular_videos_page.dart';
import 'package:videos_repository/src/profile_video_merge.dart';
import 'package:videos_repository/src/proof_verdict_unavailable_exception.dart';
import 'package:videos_repository/src/recommendation_session_seed.dart';
import 'package:videos_repository/src/relay_read_unavailable_exception.dart';
import 'package:videos_repository/src/seen_video_lookup.dart';
import 'package:videos_repository/src/video_api_read_unavailable_exception.dart';
import 'package:videos_repository/src/video_event_filter.dart';
import 'package:videos_repository/src/video_local_storage.dart';
import 'package:videos_repository/src/video_merge_helpers.dart';
import 'package:videos_repository/src/video_route_lookup_result.dart';
import 'package:videos_repository/src/video_route_ref.dart';
import 'package:videos_repository/src/video_search_sort.dart';
import 'package:videos_repository/src/video_visibility_policy.dart';

export 'package:models/src/nip71_video_kinds.dart' show NIP71VideoKinds;

/// Tags from a revision hidden by an edit, expiration or playback cutoff.
/// A profile can match playback history without displaying that revision.
typedef AuthorVideoRevision = ({
  String author,
  String id,
  String key,
  String? dTag,
  int? expiration,
});

AuthorVideoRevision _authorRevision(VideoEvent video) => (
  author: video.pubkey,
  id: video.id.toLowerCase(),
  key: video.feedDedupKey,
  dTag: video.addressableDTag,
  expiration: video.expirationTimestamp,
);

/// NIP-71 video event kind for addressable short videos.
const int _videoKind = EventKind.videoVertical;

/// Default number of videos to fetch per page.
const int _defaultLimit = 25;

/// Largest recommendations page Funnelcake serves; it clamps larger requests.
const int _maxRecommendationPageLimit = 100;
const _recentRelayCursorPrefix = 'relay:';
const _recentApiCursorPrefix = 'api:';
const int _maxRecentRelayFallbackWindows = 16;
const int _maxRecentRelayBoundaryOverlap = 500;
const int _maxRecentRelayObservations = 500;

typedef _RelayRevisionRecord = ({int createdAt, String id, bool visible});
typedef _ApiIdDecision = ({int seq, VideoEvent? video});

typedef _RecentApiCursorState = ({
  int generation,
  Map<String, _RelayRevisionRecord> revisions,
  Set<String> issuedCursors,
  Map<String, Set<String>> displacedByWinnerId,
  Map<String, _ApiIdDecision> decisionsById,
  Set<String> relayHiddenIds,
  List<VideoEvent> headVideos,
  Set<String> deliveredIds,
  Map<String, String> knownKeyById,
  Map<String, String> knownDTagById,
});

class _RecentRelayFallbackWindow {
  const _RecentRelayFallbackWindow({
    required this.excludedApiKeys,
    required this.seenRevisions,
    required this.boundaryCount,
    required this.generation,
    this.rootWindowId,
    this.displacedIds = const <String>{},
    this.deliveredIds = const <String>{},
  });

  final Set<String> excludedApiKeys;
  final Map<String, _RelayRevisionRecord> seenRevisions;
  final int boundaryCount;
  final int? generation;
  final String? rootWindowId;
  final Set<String> displacedIds;
  final Set<String> deliveredIds;
}

class _FollowingFetchResult {
  const _FollowingFetchResult({
    required this.videos,
    this.pageCount = 0,
    this.nextBefore,
    this.seenVideosHidden = false,
    this.hiddenReasons = const {},
  });

  final List<VideoEvent> videos;
  final int pageCount;

  /// Whether the walk left out videos the viewer has already seen.
  final bool seenVideosHidden;
  final Set<FeedHiddenReason> hiddenReasons;

  /// Exclusive revision-time bound the next page starts before, or `null`
  /// when the source is exhausted.
  final int? nextBefore;
}

/// Author-feed REST page size used for the `hasMore` fallback heuristic when
/// the v2 envelope omits the flag. Mirrors `AppConstants.paginationBatchSize`
/// (50) in the app layer — kept here as a package-local const so the
/// Flutter-free package owns the author-feed composition (#3384 parity).
const int _authorFeedPaginationBatchSize = 50;

/// Videos one request of an author catalog read asks for: the most the
/// endpoint returns.
const int _authorCatalogPageSize = 100;

/// Pages an author catalog read requests at a time once the first one shows
/// there are more. The pages carry no total, so this is also the most
/// requests a read can spend past the end.
const int _authorCatalogParallelPages = 4;

/// The most videos an author catalog read asks for. No author had more than
/// 12,100 in December 2026; it stops a read whose pages never run out.
const int _authorCatalogMaxVideos = 20000;

/// Stored videos an author catalog read starts from.
const int _authorCatalogLocalLimit = 500;

/// How many members one relay filter of a members feed names. A larger list
/// is read as one filter per hundred members, in parallel, so every member
/// is covered: the cap bounds the filter, not the feed.
const int _membersFeedRelayFilterAuthors = 100;

/// How many members one Funnelcake by-authors read of a members feed names:
/// the most the endpoint takes. A larger list is read as one request per two
/// hundred members.
const int _membersFeedApiAuthorsPerRequest = 200;

/// The most videos one Funnelcake by-authors read returns, whatever limit it
/// is asked for.
const int _membersFeedApiPageLimit = 100;

/// Bound refills independently for every author group on each source.
/// Two extra attempts allow an inclusive retry and a wider tie page.
const int _authorRefills = 2;

/// A source had more rows when the per-load refill budget ran out.
/// [until] is the oldest raw timestamp read, before local filtering.
class AuthorPageLimitException implements Exception {
  /// Creates an incomplete page with its inclusive continuation boundary.
  const AuthorPageLimitException(this.until, {this.failure});

  /// The next read can overlap this second without skipping older posts.
  final int until;

  /// A separate source read failed. Continuing at [until] can still find
  /// older posts, but it cannot establish what was missing above that bound.
  final Exception? failure;
}

/// How many events naming one file a file-hash lookup reads. Normally one
/// post names a file. Relays answer newest first, so the window is wide
/// enough that newer posts naming a file do not push its oldest post out.
const int _fileHashLookupLimit = 500;

/// In-memory cache key prefix for a single author's feed.
const String _authorFeedCacheKeyPrefix = 'author:';

/// How long a relay search goes without a result before it ends.
///
/// Set higher than the app-wide 5s default to accommodate slower
/// user-configured personal relays.
const Duration _relaySearchTimeout = Duration(seconds: 15);

/// How long [VideosRepository.searchVideos] waits for Funnelcake before
/// falling back to NIP-50 relays.
///
/// Shorter than [FunnelcakeApiClient]'s 15-second request timeout, which also
/// spans its retries, so a stalled backend falls back to relays within seconds
/// — matching people search and list search.
const Duration _apiSearchTimeout = Duration(seconds: 5);

/// Bounds the initial wait for bulk-stats hydration inside
/// [VideosRepository.fetchVideoWithStats] and route lookups.
///
/// On route lookups, exceeding this timeout returns the playable video with a
/// live [VideoRouteFound.hydration] continuation instead of discarding the
/// in-flight request, so slow responses (such as iOS background wake socket
/// recovery) still populate live counts when they complete.
const Duration _statsFetchTimeout = Duration(seconds: 3);

/// Delay before retrying a route bulk-stats request after a transient error.
const Duration _routeStatsRetryDelay = Duration(seconds: 2);

/// Bounds Funnelcake's answer in [VideosRepository.fetchLatestVideoRevision].
///
/// The read is asked first because it is fast; a hung API must not hold a
/// video republish for the client's full request timeout before the relays
/// are asked. A timeout falls through to the relay read like a failure.
const Duration _latestRevisionFunnelcakeTimeout = Duration(seconds: 3);

/// Bounds the relay freshness check used by manual New-feed refreshes.
///
/// The REST recent feed can lag briefly behind relays due to ingestion and edge
/// caching. Leave time for the Nostr client's individual read deadline and
/// bound the whole first-page read, including any top-up requests.
const Duration _defaultRecentRelayRefreshTimeout = Duration(seconds: 6);

/// Sentinel timestamp placing undated rows strictly below every dated row
/// (JS-safe negative integer).
const int _unknownSourceOrderTime = -0x20000000000000;

/// Maximum time an unconfirmed Latest-feed head video may be retained from the
/// in-memory cache when subsequent pull-to-refresh relay checks fail or return
/// empty. The clock starts with the most recent relay observation and is never
/// renewed by fallback retention.
const Duration _maxUnconfirmedRecentRetention = Duration(minutes: 10);

/// Per-call timeout for relay queries inside the route-lookup orchestrator.
///
/// `NostrClient.queryEvents` waits for EOSE from every relay in the pool with
/// a default 5-second timeout, and any relay still mid-connect during cold
/// start blocks the whole batch. Capping each route-lookup relay call at 3s
/// stops a stuck subscription from dominating deep-link UX once Funnelcake
/// has already been tried.
const Duration _routeRelayTimeout = Duration(seconds: 3);
const String _popularCacheKey = 'popular';
const String _popularLegacyBeforeCursorPrefix = 'before:';
const String _recommendedFallbackCursorPrefix = 'recommended-fallback:';
const String _recommendedPopularCursorPrefix = 'recommended-popular:';
const String _classicsCacheKey = 'classics';
const String _classicsOffsetCursorPrefix = 'classic-offset:';
const Duration _classicsFirstPageCacheTtl = Duration(minutes: 15);

/// Highest archive offset the Classics feed may open a session on.
///
/// The imported Vine archive is much deeper than the old 10k estimate, but
/// opening too deep can still bury users in the long tail. Starting anywhere
/// in the first couple thousand most-viewed classics gives meaningful variety
/// while keeping the opening slice recognizable. (`sort=loops` orders by views
/// first and loops as the tiebreak on this path, because the request carries a
/// `platform` filter and so misses Funnelcake's rank-ordered classic
/// snapshot.) Shared with the Explore → Classics tab so both surfaces draw
/// from the same window.
const int classicsMaxRandomStartOffset = 2000;

/// Archive pages one Classics fetch may read while trying to fill its page.
///
/// Filtering — blocked authors, content preferences, transport scheme — can
/// empty an otherwise full archive page, and a feed that opens on an empty
/// page cannot paginate its way out. Reading a couple of extra pages covers
/// that without turning a single fetch into a crawl through the archive.
const int _classicsMaxPageFetches = 3;

/// Videos a Classics archive fetch must collect before it stops reading
/// further archive pages: half of the requested [limit].
///
/// Every archive page is a full Funnelcake round trip, several seconds when
/// it misses the CDN, and the archive's unverified rows take 10–45% out of
/// each page. Waiting for a full [limit] therefore made nearly every first
/// load read two or three pages one after another. Half a page already
/// fills more than a screen of the grid and the feed, and scrolling
/// paginates for the rest.
int _classicsFillTarget(int limit) => max(1, (limit + 1) ~/ 2);

/// Result of a hashtag REST feed fetch.
class HashtagFeedVideosResult {
  /// Creates a successful hashtag feed result.
  const HashtagFeedVideosResult.success(this.videos, {this.nextCursor})
    : succeeded = true;

  /// Creates a failed or skipped hashtag feed result.
  const HashtagFeedVideosResult.failure()
    : videos = const [],
      succeeded = false,
      nextCursor = null;

  /// Videos returned by the REST feed in display order.
  final List<VideoEvent> videos;

  /// Whether the REST fetch completed successfully.
  ///
  /// A successful fetch may still contain an empty [videos] list. Callers use
  /// this to distinguish a real empty feed from a transient failure, timeout,
  /// or unavailable client.
  final bool succeeded;

  /// Opaque continuation for the next ranked page, if available.
  final String? nextCursor;
}

String _encodePopularLegacyBeforeCursor(int before) =>
    '$_popularLegacyBeforeCursorPrefix$before';

int? _decodePopularLegacyBeforeCursor(String? cursor) {
  if (cursor == null || !cursor.startsWith(_popularLegacyBeforeCursorPrefix)) {
    return null;
  }

  return int.tryParse(
    cursor.substring(_popularLegacyBeforeCursorPrefix.length),
  );
}

String _encodeClassicsOffsetCursor(int offset) =>
    '$_classicsOffsetCursorPrefix$offset';

int? _decodeClassicsOffsetCursor(String? cursor) {
  if (cursor == null || !cursor.startsWith(_classicsOffsetCursorPrefix)) {
    return null;
  }

  return int.tryParse(cursor.substring(_classicsOffsetCursorPrefix.length));
}

String _encodeRecommendedFallbackCursor(
  int? until, {
  bool recommendationsExhausted = false,
  String? seedVideoId,
}) {
  final prefix = recommendationsExhausted
      ? _recommendedPopularCursorPrefix
      : _recommendedFallbackCursorPrefix;
  final timestamp = until?.toString() ?? '';
  if (seedVideoId == null || recommendationsExhausted) {
    return '$prefix$timestamp';
  }
  return '$prefix$timestamp:$seedVideoId';
}

({
  bool isFallback,
  bool recommendationsExhausted,
  int? until,
  String? seedVideoId,
})
_decodeRecommendedFallbackCursor(String? cursor) {
  final recommendationsExhausted =
      cursor?.startsWith(_recommendedPopularCursorPrefix) ?? false;
  final prefix = recommendationsExhausted
      ? _recommendedPopularCursorPrefix
      : _recommendedFallbackCursorPrefix;
  if (cursor == null || !cursor.startsWith(prefix)) {
    return (
      isFallback: false,
      recommendationsExhausted: false,
      until: null,
      seedVideoId: null,
    );
  }
  final parts = cursor.substring(prefix.length).split(':');
  return (
    isFallback: true,
    recommendationsExhausted: recommendationsExhausted,
    until: int.tryParse(parts.first),
    seedVideoId: parts.length == 2 ? parts.last : null,
  );
}

/// Cache-key suffix for the popular feed's viewer preferences.
///
/// Deliberately excludes the viewer country: it is resolved through a geo
/// lookup with a short timeout that yields null when the network is slow, so
/// including it made the key flip between two values and miss the cache
/// exactly when the network was worst.
String _popularPreferenceCacheSuffix({
  List<String> preferredLanguages = const [],
}) {
  final languages = preferredLanguages
      .map((language) => language.trim())
      .where((language) => language.isNotEmpty)
      .join(',');

  return languages.isEmpty ? '' : ':lang=$languages';
}

/// Identifies a page of recommendations; a first page has no `cursor`.
/// `cacheKey` carries the pubkey and languages, so requests with the same key
/// send Funnelcake the same request.
typedef _RecommendationPageKey = ({
  String cacheKey,
  String? cursor,
  int limit,
  String seed,
  String? seedVideoId,
  String? viewerCountry,
});

/// {@template videos_repository}
/// Repository for video operations with Nostr.
///
/// Coordinates between NostrClient (relay I/O) and local storage for
/// efficient video feed loading. Uses pagination-based loading (Futures)
/// rather than real-time subscriptions (Streams).
///
/// Optionally accepts a [VideoLocalStorage] for cache-first lookups.
/// When provided, methods like [getVideosByIds] will check the cache first
/// before querying relays.
///
/// Optionally accepts a [FunnelcakeApiClient] to fallback to REST API
/// for videos not found on Nostr relays (e.g., videos from Explore that
/// may not be on the app's configured relays).
///
/// Optionally accepts `onVisibleVideos`, called with the videos each
/// [applyContentPreferences] call lets through. It must not throw, or that
/// call throws too.
///
/// {@endtemplate}
class VideosRepository {
  /// {@macro videos_repository}
  VideosRepository({
    required NostrClient nostrClient,
    VideoLocalStorage? localStorage,
    VideoVisibilityPolicy visibilityPolicy = const VideoVisibilityPolicy(),
    DeletedVideoFilter? deletedFilter,
    NewerVideoRevisionLookup? newerRevisionOf,
    void Function(List<VideoEvent> videos)? onVisibleVideos,
    this.removedVideoIds = const Stream<String>.empty(),
    this.replacedVideos = const Stream<VideoEvent>.empty(),
    FunnelcakeApiClient? funnelcakeApiClient,
    InMemoryFeedCache? inMemoryFeedCache,
    SeenVideoLookup? seenVideoLookup,
    String? Function()? viewerPubkey,
    bool classicRecommendationsEnabled = false,
    bool Function()? classicRecommendationsAllowed,
    String? Function()? classicViewerPubkey,
    Object? Function()? classicContextKey,
    Random? random,
    Duration recentRelayRefreshTimeout = _defaultRecentRelayRefreshTimeout,
    DateTime Function()? now,
  }) : _nostrClient = nostrClient,
       _localStorage = localStorage,
       _visibilityPolicy = visibilityPolicy,
       _deletedFilter = deletedFilter,
       _newerRevisionOf = newerRevisionOf,
       _onVisibleVideos = onVisibleVideos,
       _funnelcakeApiClient = funnelcakeApiClient,
       _inMemoryFeedCache = inMemoryFeedCache,
       _seenVideoLookup = seenVideoLookup,
       _viewerPubkey = viewerPubkey,
       _classicRecommendationsEnabled = classicRecommendationsEnabled,
       _classicRecommendationsAllowed = classicRecommendationsAllowed,
       _classicViewerPubkey = classicViewerPubkey,
       _classicContextKey = classicContextKey,
       _random = random ?? Random(),
       _recentRelayRefreshTimeout = recentRelayRefreshTimeout,
       _now = now ?? DateTime.now;

  final NostrClient _nostrClient;
  final VideoLocalStorage? _localStorage;
  final VideoVisibilityPolicy _visibilityPolicy;
  final DeletedVideoFilter? _deletedFilter;
  final NewerVideoRevisionLookup? _newerRevisionOf;
  final void Function(List<VideoEvent> videos)? _onVisibleVideos;

  /// Emits IDs for videos removed by deletion handling.
  final Stream<String> removedVideoIds;

  /// Emits each video its owner republished from this device, so a feed
  /// holding an older revision can show the new one (#11250).
  final Stream<VideoEvent> replacedVideos;

  final FunnelcakeApiClient? _funnelcakeApiClient;
  final InMemoryFeedCache? _inMemoryFeedCache;
  final Duration _recentRelayRefreshTimeout;
  final DateTime Function() _now;
  // Last relay observation (keyed by lowercased event ID) for videos in Latest
  // that the API has yet to return.
  final _recentRelayObservations = <String, DateTime>{};
  // Known NIP-40 expiration timestamps (keyed by lowercased event ID) learned
  // from live relay reads so subsequent API projections lacking `expiration`
  // cannot resurrect an expired event.
  final _knownVideoExpirations = <String, int>{};
  // Known API moderation labels (keyed by lowercased event ID) learned from
  // visible API responses so an inclusive timestamp fallback on relays cannot
  // strip API warnings from active feeds during an API outage.
  final _knownApiModerationById =
      <String, ({int generation, int seq, VideoEvent video})>{};
  // Per-window relay fallback pagination state (API exclusions, winning
  // revisions, and boundary overlap counts), keyed by opaque cursor window ID
  // so interleaved readers cannot clobber each other's continuations.
  static int _nextRepositoryInstanceId = 0;
  final int _repositoryInstanceId = ++_nextRepositoryInstanceId;
  int _nextRecentRelayWindowId = 0;
  int _nextRecentApiWindowId = 0;
  int _nextRecentApiDecisionSeq = 0;
  final _recentRelayFallbackWindows = <String, _RecentRelayFallbackWindow>{};
  final _recentApiWindows = <String, _RecentApiCursorState>{};
  // Monotonic generation incremented on every first-page Latest fetch and on
  // cache clear so an in-flight stale refresh cannot retain pre-clear items or
  // overwrite a newer refresh/logout.
  int _latestCacheGeneration = 0;
  // Clear-only generation incremented exclusively on `clearInMemoryFeedCache`
  // so a pending continuation cannot store a successor window after logout.
  int _latestClearGeneration = 0;
  // Bound variable hashtag keys to at most 1,000 videos (20 first pages).
  final _cachedHashtagKeys = <String>{};
  // Session-scoped cache of the latest hydrated bulk stats by event ID so a
  // route lookup served from localCache (which rebuilds the VideoEvent from its
  // immutable signed Nostr Event in SQLite) does not show publish-time zeros.
  static const int _maxHydratedStatsCacheEntries = 500;
  final _hydratedStatsByVideoId =
      <String, ({BulkVideoStatsEntry stats, DateTime fetchedAt})>{};
  final SeenVideoLookup? _seenVideoLookup;

  // Read on each filter pass so sign-in and account switches take effect.
  // The app can supply its auth identity while the Nostr signer warms up.
  final String? Function()? _viewerPubkey;

  String? get _currentViewerPubkey =>
      _viewerPubkey == null ? _nostrClient.publicKey : _viewerPubkey();

  /// Randomness behind the Classics feed's per-session slice and shuffle.
  /// Injectable so tests can pin an order.
  final Random _random;

  String _recommendationSessionSeed = generateRecommendationSessionSeed();
  String _classicBrowsingSeed = generateRecommendationSessionSeed();
  String? _classicBrowsingViewer;
  Object? _classicBrowsingContext;
  bool _classicBrowsingViewerInitialized = false;
  final bool _classicRecommendationsEnabled;

  /// Per-read account gate for private Classics recommendations, evaluated on
  /// every read so a status change never requires rebuilding the repository.
  /// False when a read starts sends it to the archive path; turning false
  /// mid-read supersedes the read.
  final bool Function()? _classicRecommendationsAllowed;
  final String? Function()? _classicViewerPubkey;
  final Object? Function()? _classicContextKey;

  /// Whether [video] is already known deleted by the app-wide deletion
  /// contract supplied to this repository.
  bool isVideoKnownDeleted(VideoEvent video) =>
      _deletedFilter?.call(video) ?? false;

  /// Whether a block or mute hides [video], as
  /// [VideoVisibilityPolicy.isBlocked] answers.
  bool isBlocked(VideoEvent video) => _visibilityPolicy.isBlocked(video);

  /// Explains a visibility decision without exposing a hidden video's data.
  FeedHiddenReason hiddenReasonFor(
    VideoEvent video,
    VideoVisibilityRule rule,
  ) => _visibilityPolicy.hiddenReasonFor(video, rule);

  /// Whether a block, a mute or the viewer's source settings hide [video], as
  /// [VideoVisibilityPolicy.isBlockedOrSourceHidden] answers.
  bool isBlockedOrSourceHidden(VideoEvent video) =>
      _visibilityPolicy.isBlockedOrSourceHidden(video);

  /// Refreshes the authoritative takedown decision for [video].
  Future<AudioReusePolicy> refreshAudioReusePolicy(VideoEvent video) {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }
    final dTag = video.addressableDTag;
    if (dTag == null || dTag.isEmpty) {
      throw const FunnelcakeException('Video is not addressable');
    }
    return client.refreshAudioReusePolicy(
      // This method already requires an addressable d-tag. REST/cache models
      // can omit eventKind, so use the current addressable short-video kind
      // rather than letting shareKind fall back to non-addressable kind 22.
      kind: video.eventKind ?? EventKind.videoVertical,
      pubkey: video.pubkey,
      dTag: dTag,
    );
  }

  /// Refreshes the reuse decisions for the videos [addressableIds] name,
  /// keyed by those ids, in one request per hundred.
  ///
  /// An id that names no addressable short video is left out unasked.
  ///
  /// Throws [FunnelcakeNotConfiguredException] without an available
  /// Funnelcake client, and [FunnelcakeException] when it cannot decide.
  Future<Map<String, AudioReusePolicy>> refreshAudioReusePolicies(
    Iterable<String> addressableIds,
  ) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }
    final addresses = <String, AId>{
      for (final id in addressableIds)
        if (AId.fromString(id) case final address?
            when (address.kind == EventKind.videoVertical ||
                    address.kind == EventKind.videoHorizontal) &&
                _hex64.hasMatch(address.pubkey) &&
                address.dTag.isNotEmpty)
          id: address,
    };
    if (addresses.isEmpty) return const {};
    final policies = await client.refreshAudioReusePolicies([
      for (final address in addresses.values)
        (kind: address.kind, pubkey: address.pubkey, dTag: address.dTag),
    ]);
    return Map.fromIterables(addresses.keys, policies);
  }

  /// 64 hex characters: the shape of a pubkey and of an event id.
  static final _hex64 = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Clears the in-memory feed cache.
  ///
  /// When [key] is provided, only that feed mode's cache is removed
  /// (e.g. `"latest"`, `"popular"`, `"classics"`). When omitted, all
  /// cached feeds are cleared.
  void clearInMemoryFeedCache({String? key}) {
    if (key != null) {
      _inMemoryFeedCache?.remove(key);
      _cachedHashtagKeys.remove(key);
      if (key == 'latest') {
        _recentRelayObservations.clear();
        _knownVideoExpirations.clear();
        _knownApiModerationById.clear();
        _recentRelayFallbackWindows.clear();
        _recentApiWindows.clear();
        _latestCacheGeneration++;
        _latestClearGeneration++;
      }
    } else {
      _cachedHashtagKeys.clear();
      _inMemoryFeedCache?.clear();
      _hydratedStatsByVideoId.clear();
      _recentRelayObservations.clear();
      _knownVideoExpirations.clear();
      _knownApiModerationById.clear();
      _recentRelayFallbackWindows.clear();
      _recentApiWindows.clear();
      _latestCacheGeneration++;
      _latestClearGeneration++;
    }
  }

  /// A snapshot pager for videos by all currently accepted badge holders.
  /// [hideSeen] leaves out videos the viewer has already seen, as Following
  /// does, without changing the underlying snapshot cursor.
  BadgeVideoPager createBadgeVideoPager(
    Iterable<String> authors, {
    bool hideSeen = false,
  }) {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }
    final unique = authors.toSet().toList()..sort();
    final hiddenReasons = <FeedHiddenReason>{};
    return BadgeVideoPager(
      client: client,
      authors: unique,
      prepareSeen: hideSeen ? _seenVideoLookup?.ensurePage : null,
      // Eight of the pager's 100-video reads, like Following's direct path.
      maxHiddenPerPage: hideSeen ? maxSeenOnlyFeedPages * 100 : null,
      transform: (stats) => _transformVideoStats(
        stats,
        sortByCreatedAt: false,
        hiddenReasons: hiddenReasons,
      ),
      hiddenReasons: hiddenReasons,
      isVisible: (video) {
        if (isVideoKnownDeleted(video)) {
          hiddenReasons.add(FeedHiddenReason.unavailable);
          return false;
        }
        if (isBlocked(video)) {
          hiddenReasons.add(
            hiddenReasonFor(video, VideoVisibilityRule.blocked),
          );
          return false;
        }
        return true;
      },
      isSeen: hideSeen ? _wasSeen : null,
    );
  }

  /// Fetches videos from followed users for the home feed, optionally
  /// merging in videos from subscribed curated lists.
  ///
  /// This is the "Home" feed mode - shows videos from followed users
  /// plus any videos referenced by subscribed curated lists.
  ///
  /// Strategy:
  /// 1. If [userPubkey] is provided and Funnelcake API is available, tries
  ///    the REST API first (faster, pre-computed feeds)
  /// 2. Falls back to Nostr relay query with [authors] filter
  /// 3. If [videoRefs] is non-empty, fetches list videos and merges them
  ///    with following videos, building attribution metadata
  ///
  /// Parameters:
  /// - [authors]: List of pubkeys to filter by (followed users)
  /// - [videoRefs]: Map of listId → video references from subscribed
  ///   curated lists. References can be 64-char hex event IDs or
  ///   addressable coordinates (`kind:pubkey:d-tag`). Defaults to empty.
  /// - [userPubkey]: The current user's pubkey for Funnelcake API lookups.
  ///   Required for API-first path; when null, goes directly to Nostr.
  /// - [limit]: Minimum number of visible videos to collect before stopping
  ///   (default 25). A page can carry more: rows fetched past [limit] are
  ///   kept, because the returned cursor already resumes after them.
  /// - [cursor]: A previous result's [HomeFeedResult.paginationCursor], or
  ///   `null` for the newest page.
  /// - [hideSeen]: Leaves out videos the viewer has already seen (default).
  ///   Pass `false` when the viewer asked to see them again; pages of one
  ///   feed must all use the same value.
  ///
  /// Both sources order this feed by revision time — the event's own
  /// `created_at` — and the cursor is a point on that clock. Never derive one
  /// from [VideoEvent.createdAt]: that is the publication time, and an edit
  /// republishes an old video at the top of the feed, so its publication
  /// sits weeks below rows the next page has not reached yet.
  ///
  /// Returns a [HomeFeedResult] in revision order (newest first, videos the
  /// viewer has seen left out unless [hideSeen] is `false`) with the next
  /// [HomeFeedResult.paginationCursor] and [HomeFeedResult.hasMore], plus
  /// attribution metadata mapping videos to their source curated lists.
  /// [HomeFeedResult.seenVideosHidden] says whether seen videos were left out.
  /// Returns empty result if both [authors] is empty and [userPubkey] is
  /// null. When [userPubkey] is provided, the Funnelcake API is attempted even
  /// with an empty [authors] list (fast-path startup).
  ///
  /// Throws a [FormatException] when [cursor] was not produced by this
  /// method.
  Future<HomeFeedResult> getHomeFeedVideos({
    required List<String> authors,
    Map<String, List<String>> videoRefs = const {},
    String? userPubkey,
    int limit = _defaultLimit,
    String? cursor,
    bool hideSeen = true,
  }) async {
    if (authors.isEmpty && userPubkey == null) {
      return const HomeFeedResult(videos: [], hasMore: false);
    }

    // 1. Fetch following videos (Funnelcake API → Nostr relay waterfall)
    final following = await _fetchFollowingVideos(
      authors: authors,
      userPubkey: userPubkey,
      limit: limit,
      before: cursor == null ? null : int.parse(cursor),
      hideSeen: hideSeen,
    );
    final nextBefore = following.nextBefore;
    final paginationCursor = nextBefore?.toString();
    List<VideoEvent> shown(List<VideoEvent> videos) =>
        hideSeen ? _withoutSeenVideos(videos) : videos;

    // 2. If no list refs, return the following-only result.
    if (videoRefs.isEmpty) {
      final visible = shown(following.videos);
      final result = HomeFeedResult(
        videos: visible,
        paginationCursor: paginationCursor,
        hasMore: nextBefore != null,
        followingPageCount: following.pageCount,
        hiddenReasons: visible.isEmpty ? following.hiddenReasons : const {},
        seenVideosHidden:
            following.seenVideosHidden ||
            visible.length < following.videos.length,
      );
      return result;
    }

    // 3. Merge list videos with following videos
    final merged = await _mergeListVideos(
      followingVideos: following.videos,
      videoRefs: videoRefs,
    );
    if (hideSeen) await _prepareSeenVideos(merged.videos);
    final visible = shown(merged.videos);
    final result = HomeFeedResult(
      videos: visible,
      videoListSources: merged.videoListSources,
      listOnlyVideoIds: merged.listOnlyVideoIds,
      paginationCursor: paginationCursor,
      hasMore: nextBefore != null,
      followingPageCount: following.pageCount,
      hiddenReasons: visible.isEmpty ? following.hiddenReasons : const {},
      seenVideosHidden:
          following.seenVideosHidden || visible.length < merged.videos.length,
    );
    return result;
  }

  /// Fetches videos from followed users via Funnelcake API or Nostr relays.
  ///
  /// [before] is an exclusive revision-time bound. Both sources page on the
  /// event's own `created_at`, so a bound from one stays valid on the other
  /// when Funnelcake fails mid-scroll.
  Future<_FollowingFetchResult> _fetchFollowingVideos({
    required List<String> authors,
    required bool hideSeen,
    String? userPubkey,
    int limit = _defaultLimit,
    int? before,
  }) async {
    final effectiveUserPubkey =
        userPubkey ??
        (_nostrClient.publicKey.isNotEmpty ? _nostrClient.publicKey : null);

    // Try Funnelcake API first (if user pubkey provided)
    if (effectiveUserPubkey != null &&
        _funnelcakeApiClient != null &&
        _funnelcakeApiClient.isAvailable) {
      try {
        return await _fetchVisibleHomeVideosFromStatsApi(
          userPubkey: effectiveUserPubkey,
          limit: limit,
          before: before,
          hideSeen: hideSeen,
        );
      } on FunnelcakeException {
        // Fall through to Nostr
      }
    }

    return _fetchVisibleHomeVideosFromRelays(
      authors: authors,
      limit: limit,
      before: before,
      hideSeen: hideSeen,
    );
  }

  Future<_FollowingFetchResult> _fetchVisibleHomeVideosFromStatsApi({
    required String userPubkey,
    required int limit,
    required bool hideSeen,
    int? before,
  }) async {
    var cursor = before;
    final visible = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    var pageCount = 0;
    var pagesWithoutVisible = 0;
    var seenVideosHidden = false;
    final hiddenReasons = <FeedHiddenReason>{};
    int? nextBefore;

    // Intentionally walk until we have enough visible videos or the upstream
    // feed is exhausted. A hard page cap caused premature EOF on reply-dense
    // feeds by hiding visible videos behind reply-only raw pages. Only a run
    // of pages the viewer has entirely seen, or the content filters emptied,
    // is budgeted, see below.
    while (visible.length < limit) {
      nextBefore = null;
      pageCount++;
      final response = await _funnelcakeApiClient!.getHomeFeed(
        pubkey: userPubkey,
        limit: limit,
        before: cursor,
      );

      if (hideSeen) {
        await _seenVideoLookup?.ensurePage(response.videos.map((v) => v.id));
      }
      // Keep Funnelcake's order: the Following feed is revision-ordered and
      // pages on a revision-time `next_cursor`, so re-sorting the page on
      // publication time would order rows against the clock the cursor walks.
      var contentFiltered = false;
      final videos = _transformVideoStats(
        response.videos,
        sortByCreatedAt: false,
        hiddenReasons: hiddenReasons,
        onContentFiltered: (_) => contentFiltered = true,
      );
      final unseenVideos = hideSeen ? _withoutSeenVideos(videos) : videos;
      if (unseenVideos.length < videos.length) seenVideosHidden = true;
      final visibleBefore = visible.length;
      _appendUniqueVideos(visible, unseenVideos, seenVideoKeys: seenVideoKeys);
      // A page the viewer has seen, or the content filters hide, adds
      // nothing. Reply-only pages are not budgeted, see above.
      if (visible.length > visibleBefore) {
        pagesWithoutVisible = 0;
      } else if (contentFiltered ||
          (unseenVideos.isEmpty && videos.isNotEmpty)) {
        pagesWithoutVisible++;
      }
      // Trust the server's flag rather than the row count: the client drops
      // malformed rows, and a short page would otherwise end the feed early.
      if (!response.hasMore) break;

      // Funnelcake's own cursor is the last row's revision time and `before`
      // is exclusive, so the fallback is the oldest row, not one second
      // before it — that second's rows would otherwise never be fetched.
      final nextCursor =
          response.nextCursor ?? _oldestRevisionTime(response.videos);
      if (nextCursor == null || nextCursor == cursor) break;
      cursor = nextCursor;
      nextBefore = nextCursor;
      if (pagesWithoutVisible >= maxSeenOnlyFeedPages) {
        // Nothing new to show this far back, seen or hidden by the filters:
        // end the feed rather than leave an empty page that claims more.
        if (visible.isEmpty) nextBefore = null;
        _logHiddenPageBudgetStop('Following');
        break;
      }
    }

    // Hydrate bulk stats once for the surviving unseen videos instead of once
    // per fetched page (which wasted round-trips on seen-only pages).
    final hydratedVisible = await _hydrateVideosWithBulkStats(visible);

    // Return the over-fetched tail too: the next page resumes after the last
    // fetched page, so trimming it here would skip it for good.
    return _FollowingFetchResult(
      videos: hydratedVisible,
      pageCount: pageCount,
      nextBefore: nextBefore,
      seenVideosHidden: seenVideosHidden,
      hiddenReasons: Set.unmodifiable(hiddenReasons),
    );
  }

  Future<_FollowingFetchResult> _fetchVisibleHomeVideosFromRelays({
    required List<String> authors,
    required int limit,
    required bool hideSeen,
    int? before,
  }) async {
    // Nostr fallback — skip when authors list is empty (fast-path startup
    // before follow list is ready).
    if (authors.isEmpty) return const _FollowingFetchResult(videos: []);

    var pageBefore = before;
    final visible = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    var pageCount = 0;
    var pagesWithoutVisible = 0;
    var seenVideosHidden = false;
    final hiddenReasons = <FeedHiddenReason>{};
    // Whether a video was hidden for want of a verdict the backend could not
    // be asked for.
    var unanswered = false;
    var timedOut = false;
    int? nextBefore;
    // One row past the page, so a full read usually still fills it after its
    // oldest second is left for the next read.
    final readLimit = limit + 1;

    while (visible.length < limit) {
      nextBefore = null;
      pageCount++;
      final filter = Filter(
        kinds: [_videoKind],
        authors: authors,
        limit: readLimit,
        // A relay `until` is inclusive; the shared bound is exclusive.
        until: pageBefore == null ? null : pageBefore - 1,
      );

      // A read that runs out of time still returns what arrived, so only a
      // read that finished can say the feed has nothing older.
      final read = await _nostrClient.queryEventsDetailed([filter]);
      timedOut = timedOut || read.timedOut;
      if (read.events.isEmpty) {
        // Ask for the same window again on the next page.
        if (read.timedOut) nextBefore = pageBefore;
        break;
      }

      final page = read.events.length < readLimit
          ? null
          : _completeRelayRows(read.events, readLimit);
      final events = page?.events ?? read.events;

      if (hideSeen) {
        await _seenVideoLookup?.ensurePage(events.map((event) => event.id));
      }
      // Order on the clock this walk pages on, as Funnelcake does. The
      // content preferences run once the proof verdicts are attached.
      final videos = _transformAndFilter(
        events,
        sortByCreatedAt: false,
        applyContentPreferences: false,
      )..sort((a, b) => b.nostrCreatedAt.compareTo(a.nostrCreatedAt));
      // Leave seen videos out here, as the Funnelcake walk does, so a read
      // the viewer has entirely seen moves on to older rows instead of
      // returning an empty page.
      final unseenVideos = hideSeen ? _withoutSeenVideos(videos) : videos;
      if (unseenVideos.length < videos.length) seenVideosHidden = true;
      final visibleBefore = visible.length;
      var contentFiltered = false;
      _appendUniqueVideos(
        visible,
        await _withVerdictsFiltered(
          unseenVideos,
          hiddenReasons: hiddenReasons,
          onContentFiltered: (_) => contentFiltered = true,
          onUnanswered: (_) => contentFiltered = unanswered = true,
        ),
        seenVideoKeys: seenVideoKeys,
      );
      if (visible.length > visibleBefore) {
        pagesWithoutVisible = 0;
      } else if (contentFiltered ||
          (unseenVideos.isEmpty && videos.isNotEmpty)) {
        pagesWithoutVisible++;
      }
      if (page == null) {
        if (read.timedOut) {
          nextBefore = events.map((event) => event.createdAt).reduce(min);
        }
        break;
      }

      // NostrClient drops rows above `until`, so the bound always moves down
      // there; this backstops a source that answers above it.
      if (pageBefore != null && page.before >= pageBefore) break;
      pageBefore = page.before;
      nextBefore = page.before;
      if (pagesWithoutVisible >= maxSeenOnlyFeedPages) {
        // Same budget as the Funnelcake walk: nothing to show this far back
        // ends the feed rather than leaving an empty page that claims more.
        // A page the backend could not be asked about is no such evidence.
        if (visible.isEmpty && !unanswered) nextBefore = null;
        _logHiddenPageBudgetStop('Following relay fallback');
        break;
      }
    }

    return _FollowingFetchResult(
      videos: visible,
      pageCount: pageCount,
      nextBefore: nextBefore,
      seenVideosHidden: seenVideosHidden,
      // Filters explain an empty feed only when nothing else could.
      hiddenReasons: timedOut || unanswered
          ? const {}
          : Set.unmodifiable(hiddenReasons),
    );
  }

  /// Fetches the current public playback total without a feed-cache lookup.
  ///
  /// Bulk statistics use no-store responses and separate computed loops from
  /// archival loops. Preserve larger view-based totals so an existing public
  /// count does not shrink when a video starts reporting playthroughs.
  Future<int?> fetchLoopCount(VideoEvent video) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) return null;
    final response = await client.getBulkVideoStats([video.id]);
    return _loopCountFromBulkStats(video, response.stats[video.id]);
  }

  static int? _loopCountFromBulkStats(
    VideoEvent video,
    BulkVideoStatsEntry? stats,
  ) {
    if (stats == null || (stats.loops == null && stats.views == null)) {
      return null;
    }
    final live = max(stats.loops ?? 0, stats.views ?? 0);
    return max(0, stats.embeddedLoops ?? video.originalLoops ?? 0) +
        max(0, live);
  }

  /// Logs that the [walk] stopped after [maxSeenOnlyFeedPages] pages in a row
  /// showed nothing.
  static void _logHiddenPageBudgetStop(String walk) => Log.info(
    '$walk feed stopped after $maxSeenOnlyFeedPages pages with nothing to '
    'show',
    name: 'VideosRepository',
    category: LogCategory.video,
  );

  /// [videos] with their bulk statistics, minus the ones the viewer's settings
  /// hide now that the backend's answer about their proof is attached.
  ///
  /// [videos] have passed the viewer's settings already, and a later verdict
  /// can still hide one. A relay copy, which carries no verdict, goes through
  /// [_withVerdictsFiltered] instead.
  Future<List<VideoEvent>> _hydrateVideosWithBulkStats(
    List<VideoEvent> videos, {
    bool replaceInteractionCounts = false,
  }) async {
    final hydrated = await _attachBulkStats(
      videos,
      replaceInteractionCounts: replaceInteractionCounts,
    );
    if (identical(hydrated, videos)) return videos;

    return [
      for (final video in hydrated)
        if (_visibilityPolicy
                .decideBySettings(video, includeFeedShape: false)
                .hiddenBy ==
            null)
          video,
    ];
  }

  /// [video] as the viewer's settings show it, or null when they hide it.
  VideoEvent? _shownBySettings(
    VideoEvent video, {
    required bool includeFeedShape,
  }) => _visibilityPolicy
      .decideBySettings(video, includeFeedShape: includeFeedShape)
      .visible;

  /// The viewer's settings' answer for [video], and whether they would show
  /// it once its proof were verified, for a video they hide by its source.
  ({VideoEvent? visible, VideoVisibilityRule? hiddenBy, bool shownIfVerified})
  _judgedBySettings(
    VideoEvent video, {
    required bool includeFeedShape,
  }) {
    final (:visible, :hiddenBy) = _visibilityPolicy.decideBySettings(
      video,
      includeFeedShape: includeFeedShape,
    );
    return (
      visible: visible,
      hiddenBy: hiddenBy,
      shownIfVerified:
          hiddenBy == VideoVisibilityRule.source &&
          _shownIfVerified(video, includeFeedShape: includeFeedShape),
    );
  }

  /// [videos], parsed with `applyContentPreferences: false`, with the
  /// backend's answer about their proof attached and then judged by the
  /// viewer's settings.
  ///
  /// A relay copy carries no verdict, so judging it first would hide every
  /// video the "verified only" setting accepts. Without an answer, because
  /// the backend has none or did not reply within [statsTimeout], the
  /// settings still judge the video as it is. A video they hide for another
  /// reason is not asked about.
  /// [onContentFiltered] receives each video they hide, except one hidden
  /// only for want of a verdict the backend could not be asked for, which
  /// [onUnanswered] receives instead: that is not the backend's answer.
  Future<List<VideoEvent>> _withVerdictsFiltered(
    List<VideoEvent> videos, {
    bool includeFeedShape = true,
    Set<FeedHiddenReason>? hiddenReasons,
    bool replaceInteractionCounts = false,
    Duration? statsTimeout,
    void Function(VideoEvent video)? onContentFiltered,
    void Function(VideoEvent video)? onUnanswered,
  }) async {
    // No verdict shows a video the settings hide for another reason.
    final candidates = <VideoEvent>[];
    for (final video in videos) {
      final judged = _judgedBySettings(
        video,
        includeFeedShape: includeFeedShape,
      );
      if (judged.visible != null || judged.shownIfVerified) {
        candidates.add(video);
      } else {
        hiddenReasons?.add(hiddenReasonFor(video, judged.hiddenBy!));
        onContentFiltered?.call(video);
      }
    }
    final attached = _attachBulkStatsAnswering(
      candidates,
      replaceInteractionCounts: replaceInteractionCounts,
      includeMissingVerdicts: true,
    );
    final hydrated = statsTimeout == null
        ? await attached
        : await attached.timeout(
            statsTimeout,
            onTimeout: () => (
              videos: candidates,
              unanswered: {for (final v in candidates) v.id},
            ),
          );
    final visible = <VideoEvent>[];
    for (final video in hydrated.videos) {
      final judged = _judgedBySettings(
        video,
        includeFeedShape: includeFeedShape,
      );
      if (judged.visible case final shown?) {
        visible.add(shown);
      } else if (hydrated.unanswered.contains(video.id) &&
          judged.shownIfVerified) {
        onUnanswered?.call(video);
      } else {
        hiddenReasons?.add(hiddenReasonFor(video, judged.hiddenBy!));
        onContentFiltered?.call(video);
      }
    }
    return visible;
  }

  /// [videos], parsed with `applyContentPreferences: false`, judged by the
  /// viewer's settings, asking the backend only about the ones they hide for
  /// want of a proof verdict.
  ///
  /// For a caller that needs no counts: with "verified only" off it asks
  /// nothing. A video it could not ask about stays hidden, and
  /// [onUnanswered] receives it.
  Future<List<VideoEvent>> _withMissingVerdictsFiltered(
    List<VideoEvent> videos, {
    bool includeFeedShape = true,
    Set<FeedHiddenReason>? hiddenReasons,
    Duration? statsTimeout,
    void Function(VideoEvent video)? onUnanswered,
  }) async {
    final shownById = <String, VideoEvent?>{};
    final waiting = <VideoEvent>[];
    for (final video in videos) {
      final judged = _judgedBySettings(
        video,
        includeFeedShape: includeFeedShape,
      );
      shownById[video.id] = judged.visible;
      if (judged.shownIfVerified) {
        waiting.add(video);
      } else if (judged.hiddenBy case final rule?) {
        hiddenReasons?.add(hiddenReasonFor(video, rule));
      }
    }
    if (waiting.isNotEmpty) {
      final attached = _attachBulkStatsAnswering(
        waiting,
        includeMissingVerdicts: true,
      );
      final answered = statsTimeout == null
          ? await attached
          : await attached.timeout(
              statsTimeout,
              onTimeout: () => (
                videos: waiting,
                unanswered: {for (final v in waiting) v.id},
              ),
            );
      for (final video in answered.videos) {
        if (answered.unanswered.contains(video.id)) {
          onUnanswered?.call(video);
          continue;
        }
        final decision = _visibilityPolicy.decideBySettings(
          video,
          includeFeedShape: includeFeedShape,
        );
        shownById[video.id] = decision.visible;
        if (decision.hiddenBy case final rule?) {
          hiddenReasons?.add(hiddenReasonFor(video, rule));
        }
      }
    }
    return [
      for (final video in videos) ?shownById[video.id],
    ];
  }

  /// Whether the viewer's settings would show [video], which has no proof
  /// verdict, if its proof were verified.
  bool _shownIfVerified(VideoEvent video, {required bool includeFeedShape}) =>
      video.proofSummary == null &&
      _shownBySettings(
            video.copyWith(proofSummary: _assumedVerifiedProof),
            includeFeedShape: includeFeedShape,
          ) !=
          null;

  /// A verdict that accepts the proof, for [_shownIfVerified] alone.
  static const _assumedVerifiedProof = ProofVerificationSummary(
    status: 'verified',
    version: 0,
  );

  /// [videos] with their bulk statistics, for callers that filter afterwards;
  /// the same list when there are none.
  ///
  /// [includeMissingVerdicts] also asks about every video without a proof
  /// verdict, whose counts may all be known already.
  Future<List<VideoEvent>> _attachBulkStats(
    List<VideoEvent> videos, {
    bool replaceInteractionCounts = false,
    bool includeMissingVerdicts = false,
  }) async => (await _attachBulkStatsAnswering(
    videos,
    replaceInteractionCounts: replaceInteractionCounts,
    includeMissingVerdicts: includeMissingVerdicts,
  )).videos;

  /// [_attachBulkStats], with the ids of the videos the backend could not be
  /// asked about: it is unavailable, or their request failed. An absent
  /// verdict for any other video is the backend's answer.
  Future<({List<VideoEvent> videos, Set<String> unanswered})>
  _attachBulkStatsAnswering(
    List<VideoEvent> videos, {
    bool replaceInteractionCounts = false,
    bool includeMissingVerdicts = false,
  }) async {
    final ids = videos
        .where(
          (video) =>
              video.id.isNotEmpty &&
              (replaceInteractionCounts ||
                  // Only a classic Vine has an archived loop count to fetch;
                  // a video made on Divine has none to be missing (#9554).
                  // Relay-sourced zeroes are frequently stale placeholders,
                  // so a zero archive counts as missing too.
                  (video.isOriginalVine &&
                      (video.originalLoops == null ||
                          video.originalLoops == 0)) ||
                  (includeMissingVerdicts && video.proofSummary == null) ||
                  video.rawTags['views'] == null ||
                  video.nostrLikeCount == null ||
                  video.nostrCommentCount == null ||
                  video.nostrRepostCount == null),
        )
        .map((video) => video.id)
        .toList();
    if (ids.isEmpty) return (videos: videos, unanswered: const <String>{});
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      return (videos: videos, unanswered: ids.toSet());
    }

    // A failed chunk must leave the other chunks' counts available.
    const batchSize = 100;
    final chunks = [
      for (var start = 0; start < ids.length; start += batchSize)
        ids.sublist(start, min(start + batchSize, ids.length)),
    ];
    final responses = await Future.wait([
      for (final chunk in chunks) _fetchFeedBulkStatsChunk(client, chunk),
    ]);
    final unanswered = {
      for (final (index, stats) in responses.indexed)
        if (stats == null) ...chunks[index],
    };
    final statsById = {for (final stats in responses) ...?stats};

    if (statsById.isEmpty) return (videos: videos, unanswered: unanswered);

    final fetchedAt = _now().toUtc();
    _recordHydratedBulkStats(statsById, fetchedAt);
    final hydrated = videos.map((video) {
      final stats = statsById[video.id];
      if (stats == null) return video;

      final updated = _applyBulkStatsToVideo(
        video,
        stats,
        fetchedAt: fetchedAt,
        replaceInteractionCounts: replaceInteractionCounts,
      );
      _inMemoryFeedCache?.updateVideo(
        video.id,
        (existing) => _applyBulkStatsToVideo(
          existing,
          stats,
          fetchedAt: fetchedAt,
          replaceInteractionCounts: true,
        ),
      );
      return updated;
    }).toList();
    return (videos: hydrated, unanswered: unanswered);
  }

  VideoEvent _applyBulkStatsToVideo(
    VideoEvent video,
    BulkVideoStatsEntry stats, {
    required DateTime fetchedAt,
    required bool replaceInteractionCounts,
  }) {
    final loopCount = _loopCountFromBulkStats(video, stats);
    final mergedViews = mergeNullableEngagementMax(
      int.tryParse(video.rawTags['views'] ?? ''),
      stats.views,
    );
    return video.copyWith(
      // Only the archival embedded_loops may seed originalLoops; the
      // live computed stats.loops would clobber the Vine-era count and
      // double-count against the views tag in totalLoops.
      originalLoops: stats.embeddedLoops ?? video.originalLoops,
      liveLoops: mergeNullableEngagementMax(video.liveLoops, stats.loops),
      originalLikes: video.originalLikes,
      originalComments: video.originalComments,
      originalReposts: video.originalReposts,
      // Bulk stats are live Nostr engagement counts. Keep archival import
      // tags in original* and fill only the live fields so display seeds
      // can add the two sources without double-counting.
      nostrLikeCount: replaceInteractionCounts
          ? stats.reactions
          : video.nostrLikeCount ?? stats.reactions,
      nostrCommentCount: replaceInteractionCounts
          ? stats.comments
          : video.nostrCommentCount ?? stats.comments,
      nostrRepostCount: replaceInteractionCounts
          ? stats.reposts
          : video.nostrRepostCount ?? stats.reposts,
      rawTags:
          mergedViews != null &&
              mergedViews.toString() != video.rawTags['views']
          ? {...video.rawTags, 'views': mergedViews.toString()}
          : video.rawTags,
      loopCountSnapshot: loopCount == null
          ? null
          : (count: loopCount, fetchedAt: fetchedAt),
      // The only backend answer a relay-delivered video gets; an older
      // check must not replace a row's newer one.
      proofSummary: laterProofSummary(video.proofSummary, stats.proofSummary),
    );
  }

  void _recordHydratedBulkStats(
    Map<String, BulkVideoStatsEntry> statsById,
    DateTime fetchedAt,
  ) {
    for (final entry in statsById.entries) {
      final id = entry.key;
      if (id.isEmpty) continue;
      final incoming = entry.value;
      final existing = _hydratedStatsByVideoId.remove(id);
      final mergedStats = existing == null
          ? incoming
          : BulkVideoStatsEntry(
              eventId: incoming.eventId,
              reactions: incoming.reactions,
              comments: incoming.comments,
              reposts: incoming.reposts,
              loops: mergeNullableEngagementMax(
                existing.stats.loops,
                incoming.loops,
              ),
              views: mergeNullableEngagementMax(
                existing.stats.views,
                incoming.views,
              ),
              uniqueViewers:
                  incoming.uniqueViewers ?? existing.stats.uniqueViewers,
              embeddedLoops:
                  incoming.embeddedLoops ?? existing.stats.embeddedLoops,
              proofSummary: laterProofSummary(
                existing.stats.proofSummary,
                incoming.proofSummary,
              ),
            );
      _hydratedStatsByVideoId[id] = (
        stats: mergedStats,
        fetchedAt: fetchedAt,
      );
      while (_hydratedStatsByVideoId.length > _maxHydratedStatsCacheEntries) {
        _hydratedStatsByVideoId.remove(_hydratedStatsByVideoId.keys.first);
      }
    }
  }

  VideoEvent _applyCachedHydratedStats(VideoEvent video) {
    final cached = _hydratedStatsByVideoId[video.id];
    if (cached == null) return video;
    return _applyBulkStatsToVideo(
      video,
      cached.stats,
      fetchedAt: cached.fetchedAt,
      replaceInteractionCounts: true,
    );
  }

  static bool _isTransientBulkStatsError(Object error) {
    if (error is TimeoutException || error is FunnelcakeTimeoutException) {
      return true;
    }
    if (error is FunnelcakeApiException) {
      final statusCode = error.statusCode;
      return statusCode == 429 || statusCode >= 500;
    }
    // The client reports a dropped connection as a plain FunnelcakeException.
    return error is FunnelcakeException &&
        error is! FunnelcakeNotConfiguredException;
  }

  /// The stats the backend has for [eventIds], or null when it could not be
  /// asked.
  Future<Map<String, BulkVideoStatsEntry>?> _fetchFeedBulkStatsChunk(
    FunnelcakeApiClient client,
    List<String> eventIds,
  ) async {
    try {
      final response = await client.getBulkVideoStats(eventIds);
      return response.stats;
    } on Object catch (e, stackTrace) {
      // An account switch disposes the client under a load still in flight
      // (#10291); that failure is expected, not a fault worth an error.
      if (client.isDisposed) {
        Log.debug(
          'Failed to hydrate home feed videos with bulk stats: $e',
          name: 'VideosRepository',
          category: LogCategory.video,
        );
        return null;
      }
      Log.error(
        'Failed to hydrate home feed videos with bulk stats',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Merges list videos with following videos and builds attribution.
  ///
  /// Deduplicates videos that appear in both following and lists.
  /// Builds [HomeFeedResult.videoListSources] mapping each list video
  /// to its source lists, and [HomeFeedResult.listOnlyVideoIds] for
  /// videos present only because of list subscriptions.
  ///
  // TODO(curated-list-migration): Optimize by fetching following and list
  // videos in parallel — currently list video fetches wait for following
  // to complete even though they don't depend on each other. Refactor
  // getHomeFeedVideos to launch both concurrently (Phase 3).
  Future<HomeFeedResult> _mergeListVideos({
    required List<VideoEvent> followingVideos,
    required Map<String, List<String>> videoRefs,
  }) async {
    // Build set of following video identities for dedup.
    final followingVideoKeys = <String>{
      for (final v in followingVideos) v.feedDedupKey,
    };
    final followingVideoIdsByKey = <String, String>{
      for (final v in followingVideos) v.feedDedupKey: v.id,
    };

    // Flatten all refs and separate by type
    final eventIds = <String>[];
    final addressableIds = <String>[];

    for (final refs in videoRefs.values) {
      for (final ref in refs) {
        if (ref.contains(':')) {
          addressableIds.add(ref);
        } else {
          eventIds.add(ref);
        }
      }
    }

    // Deduplicate refs
    final uniqueEventIds = eventIds.toSet().toList();
    final uniqueAddressableIds = addressableIds.toSet().toList();

    // Fetch list videos in parallel
    final results = await Future.wait([
      if (uniqueEventIds.isNotEmpty) getVideosByIds(uniqueEventIds),
      if (uniqueAddressableIds.isNotEmpty)
        getVideosByAddressableIds(uniqueAddressableIds),
    ]);

    // Build ref → video lookup
    final refToVideo = <String, VideoEvent>{};
    var resultIndex = 0;

    if (uniqueEventIds.isNotEmpty) {
      for (final video in results[resultIndex]) {
        refToVideo[video.id] = video;
      }
      resultIndex++;
    }
    if (uniqueAddressableIds.isNotEmpty) {
      _indexListCoordinates(refToVideo, results[resultIndex]);
    }

    // Build attribution metadata
    final videoListSources = <String, Set<String>>{};
    final listOnlyVideoIds = <String>{};
    final listOnlyVideos = <VideoEvent>[];
    final seenListVideoKeys = <String>{};

    for (final entry in videoRefs.entries) {
      final listId = entry.key;
      for (final ref in entry.value) {
        final video = refToVideo[ref];
        if (video == null) continue;
        final displayedVideoId = followingVideoIdsByKey[video.feedDedupKey];

        // Track which lists reference this video
        videoListSources
            .putIfAbsent(displayedVideoId ?? video.id, () => <String>{})
            .add(listId);

        // If not from following, it's list-only
        if (!followingVideoKeys.contains(video.feedDedupKey)) {
          listOnlyVideoIds.add(video.id);

          // Add to merge list (dedup across lists)
          if (seenListVideoKeys.add(video.feedDedupKey)) {
            listOnlyVideos.add(video);
          }
        }
      }
    }

    // Merge following + list-only videos, sorted by createdAt descending
    final merged = [...followingVideos, ...listOnlyVideos]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return HomeFeedResult(
      videos: merged,
      videoListSources: videoListSources,
      listOnlyVideoIds: listOnlyVideoIds,
    );
  }

  /// The videos a curated list names, in [videoRefs]' order: the last value
  /// of [watchVideosForList]. See that method for [onContentFiltered].
  Future<List<VideoEvent>> getVideosForList(
    List<String> videoRefs, {
    bool includeFeedShape = true,
    bool apiOnly = false,
    bool requireApi = false,
    void Function(String videoId)? onContentFiltered,
  }) => watchVideosForList(
    videoRefs,
    includeFeedShape: includeFeedShape,
    apiOnly: apiOnly,
    requireApi: requireApi,
    onContentFiltered: onContentFiltered,
  ).last;

  /// Fetches hydrated videos from a public NIP-51 curated list via Funnelcake's
  /// `GET /api/v2/lists/{pubkey}/{d_tag}/items?include=details` endpoint.
  ///
  /// Follows opaque pagination cursors up to [maxPages] pages and applies
  /// standard block, deletion, expiry, transport, and content preference
  /// filtering while preserving list order.
  ///
  /// Returns an empty list when Funnelcake is not configured or [maxPages] is
  /// less than 1. Propagates [FunnelcakeException] on API request failures.
  Future<List<VideoEvent>> getCuratedListVideos({
    required String pubkey,
    required String dTag,
    PublicListKind kind = PublicListKind.videos,
    int maxPages = 4,
  }) async {
    final api = _funnelcakeApiClient;
    if (api == null || !api.isAvailable || maxPages < 1) {
      return const [];
    }

    final collected = <VideoStats>[];
    final seenCursors = <String>{};
    String? cursor;

    for (var page = 0; page < maxPages; page++) {
      final response = await api.getListItemDetails(
        pubkey: pubkey,
        dTag: dTag,
        kind: kind,
        cursor: cursor,
      );
      collected.addAll(response.videos);
      final next = response.nextCursor;
      if (!response.hasMore ||
          next == null ||
          next.isEmpty ||
          !seenCursors.add(next)) {
        break;
      }
      cursor = next;
    }

    final videos = _transformVideoStats(collected, sortByCreatedAt: false);
    final seenKeys = <String>{};
    return [
      for (final video in videos)
        if (seenKeys.add(video.feedDedupKey)) video,
    ];
  }

  /// The videos a curated list names, in [videoRefs]' order, each time more
  /// of them resolve.
  ///
  /// Public event ids and coordinates are read in bulk from Funnelcake.
  /// Missing references and unavailable batches use the existing relay and
  /// legacy-coordinate fallback paths.
  ///
  /// Funnelcake's videos are emitted as soon as they arrive, when there are
  /// any and something is left to read. The last value is every video that
  /// resolved, and it is always emitted, empty when none did. A reference
  /// that resolves to no video, or to one this viewer's filters hide, is left
  /// out. [includeFeedShape] works as for [getVideosByIds].
  ///
  /// With [prioritizeFirstPage], a long public list starts a separate read
  /// for its first eight references and emits that page before awaiting the
  /// rest. Both reads start together, so a failed first page does not add
  /// another timeout before relay fallback. Whole-list callers keep one read
  /// unless they explicitly opt in.
  ///
  /// [relayOnly] reads every reference from the relays alone, with no
  /// Funnelcake read, fallback or counts, for a list whose contents must not
  /// reach Funnelcake in one request, such as the viewer's own private list.
  /// Nothing then says which Vines Funnelcake verified, so a Vine's own tag
  /// and date decide ([VideoEvent.withArchiveClaim]).
  ///
  /// [onContentFiltered] receives the IDs of requested event-ID references
  /// that resolved but were withheld by the viewer's content, warning, or
  /// feed-shape preference. Unanswered references do not invoke it.
  ///
  /// [onApiVideoWithheld] receives Funnelcake's copy of each video withheld
  /// by the content or feed-shape preference, whichever kind of reference
  /// named it. For a caller that already shows a relay copy, which lacks the
  /// moderation labels. With it, an answer that withheld videos is emitted
  /// before the relays are read, even an empty one, so they can go at once.
  ///
  /// [apiOnly] reads ids and coordinates from Funnelcake alone and leaves out
  /// every reference it does not return. Only Funnelcake's copies carry its
  /// moderation labels, so a caller that must exclude moderated videos cannot
  /// accept a relay copy. API-only reads emit once, after all batches finish.
  /// Throws [VideoApiReadUnavailableException] if that API is unavailable or
  /// its read fails; a successful answer may still omit missing videos.
  ///
  /// [requireApi] throws the same way when Funnelcake cannot be read, but
  /// still asks the relays for the references its answer leaves out. For a
  /// caller that must tell being offline from videos that no longer exist, and
  /// also needs the newest videos, which Funnelcake's bulk read lists late.
  Stream<List<VideoEvent>> watchVideosForList(
    List<String> videoRefs, {
    bool includeFeedShape = true,
    bool relayOnly = false,
    bool prioritizeFirstPage = false,
    bool apiOnly = false,
    bool requireApi = false,
    void Function(String videoId)? onContentFiltered,
    void Function(VideoEvent video)? onApiVideoWithheld,
  }) async* {
    assert(!(relayOnly && apiOnly), 'relayOnly and apiOnly exclude each other');
    assert(
      !(relayOnly && requireApi),
      'relayOnly and requireApi exclude each other',
    );
    final mustReadApi = apiOnly || requireApi;
    final refToVideo = <String, VideoEvent>{};
    List<VideoEvent> inListOrder() {
      final byVideoKey = <String, VideoEvent>{};
      for (final ref in videoRefs) {
        final video = refToVideo[_canonicalListReference(ref)];
        if (video == null) continue;
        final existing = byVideoKey[video.feedDedupKey];
        if (existing == null || isNewerVideoRevision(video, existing)) {
          byVideoKey[video.feedDedupKey] = video;
        }
      }
      return byVideoKey.values.toList();
    }

    final refs = {
      for (final ref in videoRefs) _canonicalListReference(ref),
    }.toList();
    final answered = <String>{};
    var withheldAny = false;
    void reportWithheld(VideoEvent video) {
      withheldAny = true;
      onApiVideoWithheld?.call(video);
    }

    if (!relayOnly &&
        (mustReadApi || (_funnelcakeApiClient?.isAvailable ?? false))) {
      // Split only when at least a second screenful remains.
      const firstPageSize = 8;
      final split =
          !apiOnly && prioritizeFirstPage && refs.length >= 2 * firstPageSize;
      final pages = split
          ? [refs.sublist(0, firstPageSize), refs.sublist(firstPageSize)]
          : [refs];
      final reads = [
        for (final page in pages)
          _listVideosFromApi(
            page,
            includeFeedShape: includeFeedShape,
            requireApi: mustReadApi,
            onContentFiltered: onContentFiltered,
            onVideoWithheld: onApiVideoWithheld == null ? null : reportWithheld,
          ),
      ];
      // A consumer may stop after the first emission. Observe each pending
      // read even then; awaiting it below still propagates programming errors.
      for (final read in reads) {
        read.ignore();
      }
      for (var index = 0; index < reads.length; index++) {
        final fromApi = await reads[index];
        refToVideo.addAll(fromApi.videos);
        answered.addAll(fromApi.answeredRefs);
        if (split && index == 0 && refToVideo.isNotEmpty) {
          yield inListOrder();
        }
      }
    }
    if (apiOnly) {
      yield inListOrder();
      return;
    }
    final unanswered = [
      for (final ref in refs)
        if (!ref.contains(':') && !answered.contains(ref)) ref,
    ];
    final missingAddresses = [
      for (final ref in refs)
        if (ref.contains(':') && !answered.contains(ref)) ref,
    ];
    if (unanswered.isEmpty && missingAddresses.isEmpty) {
      yield inListOrder();
      return;
    }
    if (refToVideo.isNotEmpty || withheldAny) yield inListOrder();

    final results = await Future.wait([
      if (unanswered.isEmpty)
        Future.value(const <VideoEvent>[])
      else
        _getVideosByIds(
          unanswered,
          includeFeedShape: includeFeedShape,
          permissive: true,
          hydrateBulkStats: !relayOnly,
          acceptArchiveClaims: relayOnly,
          onContentFiltered: onContentFiltered,
        ),
      if (missingAddresses.isEmpty)
        Future.value(const <VideoEvent>[])
      else if (relayOnly)
        _getVideosFromRelaysByAddressableIds(
          missingAddresses,
          includeFeedShape: includeFeedShape,
          acceptArchiveClaims: true,
        ).then((read) => read.videos)
      else
        getVideosByAddressableIds(
          missingAddresses,
          includeFeedShape: includeFeedShape,
        ),
    ]);
    for (final video in results.first) {
      refToVideo[video.id.toLowerCase()] = video;
    }
    final resolvedAddresses = <String, VideoEvent>{};
    _indexListCoordinates(resolvedAddresses, results.last);
    for (final ref in missingAddresses) {
      if (resolvedAddresses[ref] case final video?) refToVideo[ref] = video;
    }
    yield inListOrder();
  }

  /// Canonicalizes only the hex identity in a list reference. A d-tag is
  /// case-sensitive and can contain colons; legacy non-hex references remain
  /// unchanged for their existing fallback path.
  static String _canonicalListReference(String ref) {
    if (_hex64.hasMatch(ref)) return ref.toLowerCase();
    final address = AId.fromString(ref);
    if (address == null || !_hex64.hasMatch(address.pubkey)) return ref;
    return AId(
      kind: address.kind,
      pubkey: address.pubkey.toLowerCase(),
      dTag: address.dTag,
    ).toAString();
  }

  /// Reads only valid hex IDs and video coordinates through the bulk API.
  /// A failed ordinary batch answers none of its references for fallback;
  /// with [requireApi] it throws instead.
  /// Answered references include policy-filtered videos so a relay cannot
  /// restore one the viewer hid. Missing media alone remains unanswered;
  /// labeled rows stay answered so fallback cannot discard known warnings.
  /// IDs and coordinates are separate batches:
  /// an old event ID need not be the current revision at its coordinate.
  Future<({Map<String, VideoEvent> videos, Set<String> answeredRefs})>
  _listVideosFromApi(
    List<String> refs, {
    required bool includeFeedShape,
    required bool requireApi,
    void Function(String videoId)? onContentFiltered,
    void Function(VideoEvent video)? onVideoWithheld,
  }) async {
    final api = _funnelcakeApiClient;
    final ids = refs.where(_hex64.hasMatch).toList();
    const perRequest = FunnelcakeApiClient.maxVideosPerBulkRequest;
    final addresses = _videoAddresses(refs)
        .where(
          (a) =>
              _hex64.hasMatch(a.pubkey) &&
              a.dTag.isNotEmpty &&
              utf8.encode(a.dTag).length <=
                  FunnelcakeApiClient.maxVideoCoordinateDTagBytes,
        )
        .toSet()
        .toList();
    if (ids.isEmpty && addresses.isEmpty) {
      return (
        videos: const <String, VideoEvent>{},
        answeredRefs: const <String>{},
      );
    }
    if (api == null || !api.isAvailable) {
      if (requireApi) throw const VideoApiReadUnavailableException();
      return (
        videos: const <String, VideoEvent>{},
        answeredRefs: const <String>{},
      );
    }
    final idReads = Future.wait([
      for (var start = 0; start < ids.length; start += perRequest)
        _readListBatch(
          'event-id',
          () => api.getVideosByIds(
            ids.sublist(start, min(start + perRequest, ids.length)),
          ),
          requireApi: requireApi,
        ),
    ]);
    final coordinateReads = Future.wait([
      for (var start = 0; start < addresses.length; start += perRequest)
        _readListBatch(
          'coordinate',
          () => api.getVideosByCoordinates(
            addresses.sublist(
              start,
              min(start + perRequest, addresses.length),
            ),
          ),
          requireApi: requireApi,
        ),
    ]);
    final List<List<VideoStats>> idBatches;
    final List<List<VideoStats>> coordinateBatches;
    if (requireApi) {
      // Preserve the retryable exception across the parallel reads.
      final batches = await Future.wait([idReads, coordinateReads]);
      idBatches = batches[0];
      coordinateBatches = batches[1];
    } else {
      (idBatches, coordinateBatches) = await (idReads, coordinateReads).wait;
    }
    final rows = <String, VideoStats>{
      for (final batch in idBatches)
        for (final video in batch) video.id.toLowerCase(): video,
      for (final batch in coordinateBatches)
        for (final video in batch)
          '${video.kind}:${video.pubkey.toLowerCase()}:${video.dTag}': video,
    };
    final missingMedia = Set<VideoStats>.identity();
    final requestedIds = onContentFiltered == null ? null : ids.toSet();
    void reportRequestedId(VideoEvent video) {
      if (requestedIds?.contains(video.id) ?? false) {
        onContentFiltered?.call(video.id);
      }
    }

    void reportContentFiltered(VideoEvent video) {
      onVideoWithheld?.call(video);
      reportRequestedId(video);
    }

    final visible = _transformVideoStats(
      rows.values.toList(),
      sortByCreatedAt: false,
      includeFeedShape: includeFeedShape,
      onContentFiltered: reportContentFiltered,
      onUnplayable: (stats, video) {
        // The policy stops at the missing media. Ask about the rules after it
        // before allowing missing-media fallback.
        if (_isExpiredAt(video, _now())) return;
        final shown = _visibilityPolicy
            .decideBySettings(video, includeFeedShape: includeFeedShape)
            .visible;
        if (shown == null) {
          reportContentFiltered(video);
          return;
        }
        final warnings = shown.warnLabels;
        // Missing media holds this one back, not the viewer's settings.
        if (warnings.isNotEmpty) reportRequestedId(video);
        // A different relay revision cannot inherit these labels safely.
        if (warnings.isEmpty &&
            video.moderationLabels.isEmpty &&
            video.contentWarningLabels.isEmpty) {
          missingMedia.add(stats);
        }
      },
    );
    final byId = {for (final video in visible) video.id: video};
    final answeredRefs = {
      for (final entry in rows.entries)
        if (byId.containsKey(entry.value.id) ||
            !missingMedia.contains(entry.value))
          entry.key,
    };
    return (
      videos: {
        for (final entry in rows.entries) entry.key: ?byId[entry.value.id],
      },
      answeredRefs: answeredRefs,
    );
  }

  /// Reads one typed batch. With [requireApi] a failure throws for retry;
  /// ordinary reads leave missing rows for fallback. Programming errors still
  /// propagate.
  Future<List<VideoStats>> _readListBatch(
    String referenceKind,
    Future<List<VideoStats>> Function() read, {
    required bool requireApi,
  }) async {
    try {
      return await read();
    } on Exception catch (error, stackTrace) {
      Log.warning(
        requireApi
            ? 'Required API list $referenceKind read failed; '
                  'the caller must retry'
            : 'List videos $referenceKind API batch failed; '
                  'reading relays instead',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      if (requireApi) throw const VideoApiReadUnavailableException();
      return const [];
    }
  }

  /// Keeps the coordinate a list saved before #10776 as well as the video's
  /// own coordinate. A real 34236 video takes precedence over a legacy alias.
  static void _indexListCoordinates(
    Map<String, VideoEvent> refToVideo,
    Iterable<VideoEvent> videos,
  ) {
    for (final video in videos) {
      final coordinate = video.addressableId;
      if (coordinate == null) continue;
      refToVideo[coordinate] = video;
      final legacy = legacyVideoCoordinateFor(coordinate);
      if (legacy != null) refToVideo.putIfAbsent(legacy, () => video);
    }
  }

  /// Fetches videos published by a specific author.
  ///
  /// This is for profile pages - shows all videos from a single user
  /// sorted by creation time (newest first).
  ///
  /// Parameters:
  /// - [authorPubkey]: The pubkey of the user whose videos to fetch
  /// - [limit]: Maximum number of videos to return (default 5)
  /// - [until]: Only return videos created before this Unix timestamp
  ///   (for pagination - pass `previousVideo.createdAt`)
  ///
  /// Returns a list of [VideoEvent] sorted by creation time (newest first).
  /// Returns an empty list if no videos are found or on error.
  Future<List<VideoEvent>> getProfileVideos({
    required String authorPubkey,
    int limit = _defaultLimit,
    int? until,
  }) async {
    final filter = Filter(
      kinds: [_videoKind],
      authors: [authorPubkey],
      limit: limit,
      until: until,
    );

    final events = await _nostrClient.queryEvents([filter]);

    return _transformAndFilter(events);
  }

  /// Fetches the latest originally published videos (newest first).
  ///
  /// This is the "New" feed mode - shows all public videos sorted by
  /// their original publication time. Editing an older video does not move it
  /// back to the front of the feed.
  ///
  /// Watched videos remain visible in their chronological position. New is a
  /// timeline of recent posts, so viewing a post must not hide it on refresh
  /// or when returning to a cached page. Pages shortened by content filtering
  /// or deduplication are topped up from the following pages.
  ///
  /// Strategy:
  /// 1. If Funnelcake API is available, tries the REST API first (faster)
  /// 2. Falls back to Nostr relay query
  ///
  /// Parameters:
  /// - [limit]: Maximum number of videos to return (default 5)
  /// - [until]: Only return videos published before this Unix timestamp
  ///   (for pagination - pass `previousVideo.createdAt`)
  /// - [skipCache]: Full manual refresh (pull-to-refresh) — bypasses the
  ///   in-memory first-page cache and merges newer relay events into a
  ///   successful API first page.
  /// - [revalidate]: Bypasses the in-memory first-page cache read only,
  ///   without the relay merge. Use for session-start revalidation where a
  ///   fresh first page is wanted but the pull-to-refresh relay round-trip
  ///   is not.
  ///
  /// Returns a [HomeFeedResult] whose videos are sorted by publication time
  /// (newest first), with [HomeFeedResult.hasMore] reporting whether more
  /// sits behind this page — the source's own flag where it states one,
  /// otherwise whether the page filled.
  ///
  /// Callers must page on [HomeFeedResult.hasMore] rather than comparing the
  /// video count to [limit]: the home feed and the Explore tab request
  /// different page sizes but share the cached first page, so a page can
  /// legitimately be shorter than the limit that asked for it and still have
  /// more behind it.
  ///
  /// Returns an empty result if no videos are found. Cursor-page failures
  /// propagate so callers can retry without losing their position. Throws
  /// [ProofVerdictUnavailableException] when the relay fallback's first page
  /// shows nothing only because the backend could not be asked about the
  /// proof of its videos, so a refresh keeps the list it has.
  Future<HomeFeedResult> getNewVideos({
    int limit = _defaultLimit,
    int? until,
    String? cursor,
    bool skipCache = false,
    bool revalidate = false,
  }) async {
    // Replay the cached first page even if all of it was watched; an empty
    // one is fetched again rather than replayed.
    if (!skipCache && !revalidate && until == null && cursor == null) {
      final cached = _inMemoryFeedCache?.get('latest');
      if (cached != null && cached.videos.isNotEmpty) {
        final windowId = _relayWindowIdFromCursor(cached.paginationCursor);
        final windowRevisions = windowId == null
            ? null
            : _recentRelayFallbackWindows[windowId]?.seenRevisions;
        final currentVideos = windowRevisions == null
            ? cached.videos
            : _filterSupersededByRelayRevisions(cached.videos, windowRevisions);
        final visible = _filterCurrentLatestVideos(
          _applyKnownExpirations(currentVideos),
        );
        if (visible.isNotEmpty) return cached.withVideos(visible);
      }
    }

    final isFirstPage = until == null && cursor == null;
    final clearGeneration = _latestClearGeneration;
    // Capture the previously cached first page before network I/O so a
    // transient relay timeout/empty response on pull-to-refresh does not drop
    // newly uploaded videos that are newer than the API snapshot page.
    final previouslyCachedVideos = isFirstPage
        ? _inMemoryFeedCache?.get('latest')?.videos ?? const <VideoEvent>[]
        : const <VideoEvent>[];

    // A relay continuation uses raw revision time, not publication time.
    // Keep the source pinned until refresh, even if the API has recovered.
    final isRelayCursor = cursor?.startsWith(_recentRelayCursorPrefix) ?? false;
    final relayCursor = isRelayCursor ? _parseRecentRelayCursor(cursor!) : null;
    final relayUntil = isRelayCursor ? relayCursor!.until : until;
    final parsedApiCursor = !isRelayCursor && cursor != null
        ? _parseRecentApiCursor(cursor)
        : null;
    if (parsedApiCursor?.isInvalidWrappedToken ?? false) {
      return const HomeFeedResult(videos: [], hasMore: false);
    }
    final priorApiCursorState = parsedApiCursor?.state;
    // Every first page starts a fresh generation. Continuations remain bound to
    // their originating window's generation; unknown, evicted, or unbound
    // timestamp-only (`until`) calls stay unbound (`null`) so they cannot
    // mutate another window's shared session cache.
    final originGeneration = isFirstPage
        ? ++_latestCacheGeneration
        : isRelayCursor
        ? relayCursor?.window?.generation
        : cursor != null
        ? priorApiCursorState?.generation
        : null;

    // 1. Try Funnelcake API first
    final hiddenReasons = <FeedHiddenReason>{};
    final collectedApiKeys = <String>{};
    if (!isRelayCursor &&
        _funnelcakeApiClient != null &&
        _funnelcakeApiClient.isAvailable) {
      try {
        final apiRequestSeq = ++_nextRecentApiDecisionSeq;
        final priorApiRevisions =
            priorApiCursorState?.revisions ??
            const <String, _RelayRevisionRecord>{};
        final page = await _fetchVisibleRecentVideosFromStatsApi(
          hiddenReasons: hiddenReasons,
          limit: limit,
          until: until,
          cursor: parsedApiCursor?.serverCursor,
          collectedApiKeys: collectedApiKeys,
          priorRevisions: priorApiRevisions,
        );
        final (
          :videos,
          :confirmedObservationTimes,
          :relayObservedAtByKey,
          :videosWithoutRetained,
          :seenRelayRevisions,
          :relayKeyById,
          :relayDTagById,
        ) = skipCache && isFirstPage
            ? await _mergeRecentApiVideosWithRelayRefresh(
                page.videos,
                limit: limit,
                trimToLimit:
                    page.serverHasMore == null && page.nextCursor == null,
                previouslyCachedVideos: previouslyCachedVideos,
                excludedVideoKeys: page.seenApiKeys,
                pageSeenApiRevisions: page.seenApiRevisions,
                newestRawApiPublication: page.newestRawApiPublication,
                canRetainCachedHead: () =>
                    originGeneration == _latestCacheGeneration,
                clearGeneration: clearGeneration,
              )
            : (
                videos: page.videos,
                confirmedObservationTimes: const <String, DateTime>{},
                relayObservedAtByKey: const <String, DateTime>{},
                videosWithoutRetained: null,
                seenRelayRevisions: const <String, _RelayRevisionRecord>{},
                relayKeyById: const <String, String>{},
                relayDTagById: const <String, String>{},
              );
        // Hydrate views/loops — list endpoint omits them for some rows.
        final hydrated = await _attachBulkStats(videos);
        final isCurrentGeneration =
            originGeneration != null &&
            originGeneration == _latestCacheGeneration;
        final List<VideoEvent> candidateVideos;
        final Map<String, DateTime> effectiveConfirmedTimes;
        if (!isCurrentGeneration && videosWithoutRetained != null) {
          final hydratedById = {
            for (final video in hydrated) video.id.toLowerCase(): video,
          };
          candidateVideos = [
            for (final video in videosWithoutRetained)
              hydratedById[video.id.toLowerCase()] ?? video,
          ];
          effectiveConfirmedTimes = relayObservedAtByKey;
        } else {
          candidateVideos = hydrated;
          effectiveConfirmedTimes = confirmedObservationTimes;
        }
        // Recheck known expirations, blocks, NIP-40 expiry, retention age, and
        // any concurrently completed newer revisions in this API window after
        // hydration so overlapping requests cannot return stale revisions or
        // lose transitive displacement history.
        final liveApiState = !isFirstPage && parsedApiCursor?.windowId != null
            ? _recentApiWindows[parsedApiCursor!.windowId!]
            : null;
        final effectiveApiRevisions = _mergeRevisionMaps(
          priorApiRevisions,
          liveApiState?.revisions ?? const <String, _RelayRevisionRecord>{},
        );
        final effectiveDisplacedByWinnerId = <String, Set<String>>{
          if (priorApiCursorState != null)
            for (final entry in priorApiCursorState.displacedByWinnerId.entries)
              entry.key: Set<String>.of(entry.value),
        };
        if (liveApiState != null) {
          for (final entry in liveApiState.displacedByWinnerId.entries) {
            (effectiveDisplacedByWinnerId[entry.key] ??= <String>{}).addAll(
              entry.value,
            );
          }
        }
        final allKnownDisplacedApiIds = <String>{
          for (final ids in effectiveDisplacedByWinnerId.values) ...ids,
        };
        // Reconcile overlapping API reads for the same event ID against any
        // newer-started decision recorded in this window before visibility
        // filtering and caching so a slow response cannot strip warnings or
        // resurrect a row already refused by a newer read.
        final liveDecisionsById =
            liveApiState?.decisionsById ?? const <String, _ApiIdDecision>{};
        final allKnownKeyById = <String, String>{
          for (final entry in priorApiRevisions.entries)
            if (entry.value.id.isNotEmpty && entry.key.contains(':'))
              entry.value.id: entry.key,
          ...?priorApiCursorState?.knownKeyById,
          ...?liveApiState?.knownKeyById,
          ...page.seenKeyById,
          ...relayKeyById,
        };
        final allKnownDTagById = <String, String>{
          ...?priorApiCursorState?.knownDTagById,
          ...?liveApiState?.knownDTagById,
          ...page.seenDTagById,
          ...relayDTagById,
        };
        final staleRefusedApiIds = <String>{};
        final promotedStaleRefusedRevisions = <String, _RelayRevisionRecord>{};
        final promotedStaleRefusedCoords = <String>{};
        final reconciledCandidates = <VideoEvent>[];
        for (final video in candidateVideos) {
          final lowerId = video.id.toLowerCase();
          final newerDecision = liveDecisionsById[lowerId];
          if (newerDecision != null && newerDecision.seq > apiRequestSeq) {
            if (newerDecision.video == null) {
              staleRefusedApiIds.add(lowerId);
              final coord = allKnownKeyById[lowerId] ?? video.feedDedupKey;
              if (coord.contains(':')) {
                final hiddenRev = (
                  createdAt:
                      _sourceRevisionTime(video) ?? _unknownSourceOrderTime,
                  id: lowerId,
                  visible: false,
                );
                promotedStaleRefusedRevisions[coord] = hiddenRev;
                promotedStaleRefusedRevisions[lowerId] = hiddenRev;
                promotedStaleRefusedCoords.add(coord);
              }
            } else {
              final newerVideo = newerDecision.video!;
              reconciledCandidates.add(
                !newerVideo.hasAddressableDTag && video.hasAddressableDTag
                    ? _applyModerationMetadataFrom(video, newerVideo)
                    : _applyKnownCoordinateFrom(
                        newerVideo,
                        allKnownDTagById[lowerId],
                      ),
              );
            }
          } else {
            reconciledCandidates.add(
              _applyKnownCoordinateFrom(video, allKnownDTagById[lowerId]),
            );
          }
        }
        for (final entry in page.seenApiRevisions.entries) {
          if (!entry.value.visible && !entry.key.contains(':')) {
            final lowerId = entry.key;
            final newerDecision = liveDecisionsById[lowerId];
            if (newerDecision != null &&
                newerDecision.seq > apiRequestSeq &&
                newerDecision.video != null) {
              continue;
            }
            final coord = allKnownKeyById[lowerId];
            if (coord != null && coord.contains(':')) {
              promotedStaleRefusedRevisions[coord] = entry.value;
              promotedStaleRefusedCoords.add(coord);
            }
          }
        }
        final reconciledIds = <String>{
          for (final video in reconciledCandidates) video.id.toLowerCase(),
        };
        final allRelayHiddenIds = <String>{
          ...?priorApiCursorState?.relayHiddenIds,
          ...?liveApiState?.relayHiddenIds,
          for (final entry in seenRelayRevisions.entries)
            if (!entry.value.visible && entry.value.id.isNotEmpty)
              entry.value.id,
        };
        final recoveredApiIds = <String>{};
        for (final entry in liveDecisionsById.entries) {
          final decision = entry.value;
          if (decision.seq > apiRequestSeq &&
              decision.video != null &&
              page.refusedApiKeys.contains(entry.key) &&
              !reconciledIds.contains(entry.key)) {
            final recoveredVideo = _applyKnownCoordinateFrom(
              decision.video!,
              allKnownDTagById[entry.key],
            );
            final pageWinner =
                page.seenApiRevisions[recoveredVideo.feedDedupKey];
            if (pageWinner != null &&
                pageWinner.id != entry.key &&
                _isNewerRevisionRecord(pageWinner, (
                  createdAt:
                      _sourceRevisionTime(recoveredVideo) ??
                      _unknownSourceOrderTime,
                  id: entry.key,
                  visible: true,
                ))) {
              continue;
            }
            reconciledCandidates.add(recoveredVideo);
            reconciledIds.add(entry.key);
            recoveredApiIds.add(entry.key);
          }
        }
        if (recoveredApiIds.isNotEmpty) {
          reconciledCandidates.sort(_compareLatestPublicationDesc);
        }
        final allSeenVisibleApiIds = {
          ...page.visibleApiIds,
          ...recoveredApiIds,
        };
        // Compute visibility refusals strictly BEFORE revision supersession so
        // a late page carrying an older revision never adds the coordinate to
        // `removedKeys` and deletes the cached winning edit.
        final filteredCandidates = _filterCurrentLatestVideos(
          _applyKnownExpirations(reconciledCandidates),
          seenApiIds: allSeenVisibleApiIds,
          confirmedObservationTimes: effectiveConfirmedTimes,
        );
        // Resolve same-coordinate competition within the reconciled response
        // (for example, a slow response carrying a newer playable edit while
        // also recovering a concurrently warned older revision) so recovery
        // can never duplicate a coordinate or undo a newer edit.
        final dedupedByCoord = <String, VideoEvent>{};
        final supersededInResponseByWinnerId = <String, Set<String>>{};
        final supersededInResponseIds = <String>{};
        for (final video in filteredCandidates) {
          final key = video.feedDedupKey;
          final existing = dedupedByCoord[key];
          if (existing == null) {
            dedupedByCoord[key] = video;
          } else {
            final (winner, loser) = _isNewerVideoRevision(video, existing)
                ? (video, existing)
                : (existing, video);
            dedupedByCoord[key] = winner;
            final loserId = loser.id.toLowerCase();
            (supersededInResponseByWinnerId[winner.id.toLowerCase()] ??=
                    <String>{})
                .add(loserId);
            supersededInResponseIds.add(loserId);
          }
        }
        final visibleCandidates = dedupedByCoord.values.toList();
        final visibleCandidateIds = {
          for (final video in visibleCandidates) video.id.toLowerCase(),
        };
        final rawRefusedApiKeys = <String>{
          ...page.refusedApiKeys,
          ...promotedStaleRefusedCoords,
        };
        final hydrationRefusedRevisions = <String, _RelayRevisionRecord>{};
        for (final video in reconciledCandidates) {
          final lowerId = video.id.toLowerCase();
          if (allSeenVisibleApiIds.contains(lowerId) &&
              !visibleCandidateIds.contains(lowerId) &&
              !supersededInResponseIds.contains(lowerId)) {
            rawRefusedApiKeys
              ..add(lowerId)
              ..add(video.feedDedupKey);
            final hidden = (
              createdAt: _sourceRevisionTime(video) ?? _unknownSourceOrderTime,
              id: lowerId,
              visible: false,
            );
            hydrationRefusedRevisions[video.feedDedupKey] = hidden;
            hydrationRefusedRevisions[lowerId] = hidden;
          }
        }
        // Strip refusals from an older-started overlapping request when a
        // newer-started read in this window already recorded a currently
        // visible copy of that same event ID so a slow refusal cannot evict a
        // newer warned row. Also strip coordinate-level removals for an older
        // refused edit when this window already holds a strictly newer visible
        // API revision on that coordinate.
        final finalRefusedApiKeys = Set<String>.of(rawRefusedApiKeys);
        for (final entry in liveDecisionsById.entries) {
          final decision = entry.value;
          if (decision.seq > apiRequestSeq &&
              decision.video != null &&
              visibleCandidateIds.contains(entry.key) &&
              rawRefusedApiKeys.contains(entry.key)) {
            finalRefusedApiKeys
              ..remove(entry.key)
              ..remove(decision.video!.feedDedupKey);
            final knownCoord = allKnownKeyById[entry.key];
            if (knownCoord != null) {
              finalRefusedApiKeys.remove(knownCoord);
            }
          }
        }
        for (final entry in [
          ...page.seenApiRevisions.entries,
          ...hydrationRefusedRevisions.entries,
          ...promotedStaleRefusedRevisions.entries,
        ]) {
          if (!entry.value.visible && entry.key != entry.value.id) {
            final prior = effectiveApiRevisions[entry.key];
            if (prior != null &&
                prior.visible &&
                prior.id != entry.value.id &&
                _isNewerRevisionRecord(prior, entry.value)) {
              finalRefusedApiKeys.remove(entry.key);
            }
          }
        }
        // Apply request ordering to same-ID API refusals before revision
        // filtering so a newer-started visible read overrides an older-started
        // API refusal regardless of completion order, while preserving
        // independent relay exclusions.
        final revisionsForResult = Map<String, _RelayRevisionRecord>.of(
          effectiveApiRevisions,
        );
        for (final video in visibleCandidates) {
          final lowerId = video.id.toLowerCase();
          final olderDecision = liveDecisionsById[lowerId];
          if (olderDecision != null &&
              olderDecision.seq < apiRequestSeq &&
              olderDecision.video == null &&
              !allRelayHiddenIds.contains(lowerId)) {
            for (final key in [video.feedDedupKey, lowerId]) {
              final rev = revisionsForResult[key];
              if (rev != null && rev.id == lowerId && !rev.visible) {
                revisionsForResult.remove(key);
              }
            }
          }
        }
        final resultVideos = _filterSupersededByRelayRevisions(
          visibleCandidates,
          revisionsForResult,
          displacedIds: allKnownDisplacedApiIds,
        );
        final finalResultIds = {
          for (final video in resultVideos) video.id.toLowerCase(),
        };
        final finalVisibleApiIds = allSeenVisibleApiIds.intersection(
          finalResultIds,
        );
        final isSameClearGeneration = clearGeneration == _latestClearGeneration;
        final canMutateSessionState =
            isSameClearGeneration && isCurrentGeneration;
        if (canMutateSessionState) {
          for (final video in resultVideos) {
            if (video.moderationLabels.isNotEmpty ||
                video.contentWarningLabels.isNotEmpty ||
                video.warnLabels.isNotEmpty) {
              final lowerId = video.id.toLowerCase();
              final existing = _knownApiModerationById[lowerId];
              if (existing == null ||
                  originGeneration > existing.generation ||
                  (originGeneration == existing.generation &&
                      apiRequestSeq >= existing.seq)) {
                _knownApiModerationById[lowerId] = (
                  generation: originGeneration,
                  seq: apiRequestSeq,
                  video: video,
                );
              }
            }
          }
        }
        final deliveredApiRevisions = <String, _RelayRevisionRecord>{
          for (final video in resultVideos)
            video.feedDedupKey: (
              createdAt: _sourceRevisionTime(video) ?? _unknownSourceOrderTime,
              id: video.id.toLowerCase(),
              visible: true,
            ),
        };
        final displacedApiIds = <String>{};
        final newlyDisplacedByWinnerId = <String, Set<String>>{};
        final updatedDisplacedAliases = <String, _RelayRevisionRecord>{
          for (final entry in page.displacedApiAliases.entries)
            if (!finalResultIds.contains(entry.key)) entry.key: entry.value,
        };
        final effectivePageHiddenRevisions = <String, _RelayRevisionRecord>{
          for (final entry in page.seenApiRevisions.entries)
            if (!entry.value.visible &&
                !finalResultIds.contains(entry.value.id)) ...{
              entry.key: entry.value,
              if (entry.value.id.isNotEmpty) entry.value.id: entry.value,
            },
          ...hydrationRefusedRevisions,
          ...promotedStaleRefusedRevisions,
        };
        final finalReconciliationWinners = _mergeRevisionMaps(
          _mergeRevisionMaps(
            _mergeRevisionMaps(effectiveApiRevisions, seenRelayRevisions),
            effectivePageHiddenRevisions,
          ),
          deliveredApiRevisions,
        );
        for (final entry in page.seenKeyById.entries) {
          final winner = finalReconciliationWinners[entry.value];
          if (winner != null &&
              winner.id != entry.key &&
              !finalResultIds.contains(entry.key)) {
            updatedDisplacedAliases[entry.key] = winner;
            (newlyDisplacedByWinnerId[winner.id] ??= <String>{}).add(entry.key);
            final winnerFromThisPage =
                finalResultIds.contains(winner.id) ||
                effectivePageHiddenRevisions[entry.value]?.id == winner.id;
            final previouslyDelivered =
                priorApiCursorState?.deliveredIds.contains(entry.key) ?? false;
            if (!isFirstPage && (winnerFromThisPage || previouslyDelivered)) {
              displacedApiIds.add(entry.key);
            }
          }
        }
        final baseRevisionsForDisplacement = _mergeRevisionMaps(
          effectiveApiRevisions,
          seenRelayRevisions,
        );
        for (final entry in [
          ...deliveredApiRevisions.entries,
          ...effectivePageHiddenRevisions.entries,
        ]) {
          final winnerId = entry.value.id;
          final inResponseDisplaced = supersededInResponseByWinnerId[winnerId];
          if (inResponseDisplaced != null) {
            final transitive = {
              for (final id in inResponseDisplaced) ...[
                id,
                ...?effectiveDisplacedByWinnerId[id],
              ],
            };
            if (!isFirstPage) {
              displacedApiIds.addAll(transitive);
            }
            (newlyDisplacedByWinnerId[winnerId] ??= <String>{}).addAll(
              transitive,
            );
            for (final displacedId in transitive) {
              updatedDisplacedAliases[displacedId] = entry.value;
            }
          }
          if (!isFirstPage) {
            final previouslyDisplaced = effectiveDisplacedByWinnerId[winnerId];
            if (previouslyDisplaced != null) {
              displacedApiIds.addAll(previouslyDisplaced);
            }
          }
          final prior = baseRevisionsForDisplacement[entry.key];
          if (prior != null &&
              prior.id != winnerId &&
              _isNewerRevisionRecord(entry.value, prior)) {
            final transitiveDisplaced = {
              prior.id,
              ...?effectiveDisplacedByWinnerId[prior.id],
            };
            if (!isFirstPage) {
              displacedApiIds.addAll(transitiveDisplaced);
            }
            (newlyDisplacedByWinnerId[winnerId] ??= <String>{}).addAll(
              transitiveDisplaced,
            );
            for (final displacedId in transitiveDisplaced) {
              updatedDisplacedAliases[displacedId] = entry.value;
            }
          }
        }
        final cachedVideosForDisplacement = <VideoEvent>[
          if (isFirstPage && isSameClearGeneration) ...previouslyCachedVideos,
          if (canMutateSessionState)
            ...?_inMemoryFeedCache?.get('latest')?.videos,
        ];
        for (final video in cachedVideosForDisplacement) {
          final incoming =
              deliveredApiRevisions[video.feedDedupKey] ??
              effectivePageHiddenRevisions[video.feedDedupKey];
          final cachedId = video.id.toLowerCase();
          if (incoming != null &&
              incoming.id != cachedId &&
              _isNewerRevisionRecord(incoming, (
                createdAt:
                    _sourceRevisionTime(video) ?? _unknownSourceOrderTime,
                id: cachedId,
                visible: true,
              ))) {
            final transitiveDisplaced = {
              cachedId,
              ...?effectiveDisplacedByWinnerId[cachedId],
            };
            if (!isFirstPage) {
              displacedApiIds.addAll(transitiveDisplaced);
            }
            (newlyDisplacedByWinnerId[incoming.id] ??= <String>{}).addAll(
              transitiveDisplaced,
            );
            for (final displacedId in transitiveDisplaced) {
              updatedDisplacedAliases[displacedId] = incoming;
            }
          }
        }
        final finalRemovedApiKeys = {
          ...finalRefusedApiKeys,
          ...staleRefusedApiIds,
          ...displacedApiIds,
        };
        final recordedApiDecisions = <String, _ApiIdDecision>{
          for (final key in finalRefusedApiKeys)
            key: (seq: apiRequestSeq, video: null),
          for (final video in resultVideos)
            video.id.toLowerCase(): (seq: apiRequestSeq, video: video),
        };
        var nextApiCursor = page.nextCursor;
        String? storedApiWindowId;
        _RecentApiCursorState? storedApiWindow;
        if (isSameClearGeneration && originGeneration != null) {
          final apiWindowId = isFirstPage
              ? (page.nextCursor != null
                    ? 'r${_repositoryInstanceId}a${++_nextRecentApiWindowId}'
                    : null)
              : parsedApiCursor?.windowId;
          if (apiWindowId != null) {
            final mergedApiRevisions = _mergeRevisionMaps(
              _mergeRevisionMaps(
                _mergeRevisionMaps(
                  _mergeRevisionMaps(revisionsForResult, seenRelayRevisions),
                  effectivePageHiddenRevisions,
                ),
                deliveredApiRevisions,
              ),
              updatedDisplacedAliases,
            );
            storedApiWindowId = apiWindowId;
            storedApiWindow = _storeRecentApiWindow(
              apiWindowId,
              generation: originGeneration,
              revisions: mergedApiRevisions,
              issuedCursor: page.nextCursor,
              displacedByWinnerId: newlyDisplacedByWinnerId,
              decisionsById: recordedApiDecisions,
              relayHiddenIds: allRelayHiddenIds,
              headVideos: isFirstPage ? resultVideos : null,
              deliveredIds: finalResultIds,
              knownKeyById: allKnownKeyById,
              knownDTagById: allKnownDTagById,
            );
            if (page.nextCursor != null) {
              nextApiCursor =
                  '$_recentApiCursorPrefix$apiWindowId:${page.nextCursor!}';
            }
          }
        }
        return _recentVideosResult(
          resultVideos,
          hiddenReasons: hiddenReasons,
          limit: limit,
          serverHasMore: page.serverHasMore,
          paginationCursor: nextApiCursor,
          cacheResult: isFirstPage && isCurrentGeneration,
          isContinuation: !isFirstPage,
          retireConfirmedApiIds: canMutateSessionState,
          confirmedObservationTimes: effectiveConfirmedTimes,
          seenApiIds: finalVisibleApiIds,
          refusedApiKeys: finalRemovedApiKeys,
          apiWindowId: storedApiWindowId,
          apiWindow: storedApiWindow,
          retainedObservationIds: {
            for (final video in candidateVideos)
              if (!finalVisibleApiIds.contains(video.id.toLowerCase()))
                video.id.toLowerCase(),
          },
        );
      } on FunnelcakeException {
        // An opaque Funnelcake cursor cannot be translated into a relay time
        // boundary. Replaying the relay's first page here would duplicate the
        // opening feed and falsely keep pagination alive.
        if (cursor != null) {
          rethrow;
        }
        // Fall through to Nostr, carrying any first-page API exclusions.
      }
    }

    if (cursor != null && !isRelayCursor) {
      throw const FunnelcakeNotConfiguredException();
    }

    // 2. Nostr fallback
    final fallbackExclusions =
        relayCursor?.window?.excludedApiKeys ?? collectedApiKeys;
    final initialWindow = _reconciledRelayWindow(
      relayCursor?.windowId,
      fallback: relayCursor?.window,
    );
    final page = await _fetchVisibleRecentVideosFromRelays(
      hiddenReasons: hiddenReasons,
      limit: limit,
      until: relayUntil,
      excludedApiKeys: fallbackExclusions,
      priorRevisions: initialWindow?.seenRevisions ?? const {},
      priorDeliveredIds: initialWindow?.deliveredIds ?? const {},
      initialBoundaryCount: initialWindow?.boundaryCount ?? 0,
      clearGeneration: clearGeneration,
      isContinuation: !isFirstPage,
    );
    // An empty first page whose rows went unasked would replace the list a
    // refresh still shows; failing keeps it.
    if (isFirstPage && page.stoppedUnanswered && page.videos.isEmpty) {
      throw const ProofVerdictUnavailableException();
    }
    final apiAvailableBeforeHydration =
        _funnelcakeApiClient != null && _funnelcakeApiClient.isAvailable;
    final hydrated = await _attachBulkStats(page.videos);
    final latestWindowBeforeReturn = _reconciledRelayWindow(
      relayCursor?.windowId,
      fallback: relayCursor?.window,
    );
    final priorWindowRevisions =
        latestWindowBeforeReturn?.seenRevisions ??
        const <String, _RelayRevisionRecord>{};
    final (
      revisions: initialMergedRevisions,
      displacedIds: newlyDisplacedIds,
    ) = _mergeRevisionMapsWithDisplaced(
      priorWindowRevisions,
      page.seenRevisions,
    );
    final knownApiModeration = clearGeneration == _latestClearGeneration
        ? _knownApiModerationById
        : const <String, ({int generation, int seq, VideoEvent video})>{};
    var appliedKnownApiModeration = false;
    final relayCandidates = <VideoEvent>[];
    for (final video in _applyKnownExpirations(hydrated)) {
      final apiModeration = knownApiModeration[video.id.toLowerCase()]?.video;
      if (apiModeration != null) {
        appliedKnownApiModeration = true;
        relayCandidates.add(_applyModerationMetadataFrom(video, apiModeration));
      } else {
        relayCandidates.add(video);
      }
    }
    final resultVideos = _filterSupersededByRelayRevisions(
      _filterCurrentLatestVideos(
        relayCandidates,
        includeContentPreferences:
            apiAvailableBeforeHydration ||
            page.batchCount > 1 ||
            appliedKnownApiModeration,
      ),
      initialMergedRevisions,
    );
    final resultIds = {
      for (final video in resultVideos) video.id.toLowerCase(),
    };
    final postHydrationDropped = [
      for (final video in hydrated)
        if (!resultIds.contains(video.id.toLowerCase())) video,
    ];
    final effectivePageRevisions = Map<String, _RelayRevisionRecord>.of(
      page.seenRevisions,
    );
    final mergedWindowRevisions = Map<String, _RelayRevisionRecord>.of(
      initialMergedRevisions,
    );
    for (final video in postHydrationDropped) {
      final lowerId = video.id.toLowerCase();
      final current = mergedWindowRevisions[video.feedDedupKey];
      if (current != null && current.id == lowerId && current.visible) {
        final hidden = (
          createdAt: current.createdAt,
          id: lowerId,
          visible: false,
        );
        effectivePageRevisions[video.feedDedupKey] = hidden;
        effectivePageRevisions[lowerId] = hidden;
        mergedWindowRevisions[video.feedDedupKey] = hidden;
        mergedWindowRevisions[lowerId] = hidden;
      }
    }
    final canStoreSuccessor = clearGeneration == _latestClearGeneration;
    final isStalledRetry =
        isRelayCursor && page.hasRetryAnchor && resultVideos.isEmpty;
    final isCurrentFallbackGeneration =
        originGeneration != null && originGeneration == _latestCacheGeneration;
    final canMutateFallbackSession =
        canStoreSuccessor && isCurrentFallbackGeneration;
    final allDisplacedIds = {
      ...?latestWindowBeforeReturn?.displacedIds,
      ...newlyDisplacedIds,
    };
    final relayRemovedKeys = <String>{
      ...allDisplacedIds,
      for (final entry in mergedWindowRevisions.entries)
        if (!entry.value.visible) ...[
          entry.key,
          entry.value.id,
        ] else if (entry.key != entry.value.id && !entry.key.contains(':'))
          entry.key,
      for (final video in postHydrationDropped) video.id.toLowerCase(),
    };
    if (canMutateFallbackSession && mergedWindowRevisions.isNotEmpty) {
      final cached = _inMemoryFeedCache?.get('latest');
      if (cached != null) {
        for (final video in cached.videos) {
          if (_filterSupersededByRelayRevisions([
            video,
          ], mergedWindowRevisions).isEmpty) {
            relayRemovedKeys.add(video.id.toLowerCase());
          }
        }
      }
    }
    final existingWindowId = relayCursor?.windowId;
    if (canStoreSuccessor &&
        existingWindowId != null &&
        (effectivePageRevisions.isNotEmpty || newlyDisplacedIds.isNotEmpty)) {
      // Merge newly observed winning revisions monotonically back into the
      // shared window (and its root window) BEFORE updating the cached head
      // cursor or throwing on a stalled retry, so both the updated cached
      // cursor and concurrent readers inherit every hidden/superseding winner
      // and displaced ID immediately.
      _mergeRelayFallbackWindowRevisions(
        existingWindowId,
        effectivePageRevisions,
        displacedIds: newlyDisplacedIds,
        minBoundaryCount: isStalledRetry ? page.nextBoundaryCount : null,
        fallbackRootWindowId: latestWindowBeforeReturn?.rootWindowId,
      );
    }
    if (!isFirstPage && canMutateFallbackSession) {
      _updateCachedLatestFromContinuation(
        videos: resultVideos,
        removedKeys: relayRemovedKeys,
        updateRelayCursorDeliveredIds: true,
      );
    }
    if (isStalledRetry) {
      throw RelayPaginationStalledException(removedKeys: relayRemovedKeys);
    }
    final hasNextPage =
        canStoreSuccessor && (page.nextBefore != null || page.hasRetryAnchor);
    String? nextPaginationCursor;
    if (hasNextPage) {
      final windowId = _storeRecentRelayFallbackWindow(
        _RecentRelayFallbackWindow(
          excludedApiKeys: Set<String>.of(fallbackExclusions),
          seenRevisions: mergedWindowRevisions,
          boundaryCount: page.nextBoundaryCount,
          generation: originGeneration,
          rootWindowId:
              latestWindowBeforeReturn?.rootWindowId ?? existingWindowId,
          displacedIds: allDisplacedIds,
          deliveredIds: {
            ...?latestWindowBeforeReturn?.deliveredIds,
            ...resultIds,
          },
        ),
      );
      final cursorPart = page.nextBefore == null
          ? 'head'
          : '${page.nextBefore}';
      nextPaginationCursor = '$_recentRelayCursorPrefix$cursorPart:$windowId';
    }
    return _recentVideosResult(
      resultVideos,
      hiddenReasons: hiddenReasons,
      limit: limit,
      serverHasMore: hasNextPage,
      paginationCursor: nextPaginationCursor,
      // The outage fallback can return disk-cached events. Only a live
      // refresh can renew the retention window.
      cacheResult: isFirstPage && isCurrentFallbackGeneration,
      retireConfirmedApiIds: canMutateFallbackSession,
      refusedApiKeys: relayRemovedKeys,
      retainedObservationIds: {
        for (final video in hydrated) video.id.toLowerCase(),
      },
    );
  }

  /// Fetches videos from new creators: creators whose first video on Divine
  /// is at most 30 days old, at most three videos each, newest first.
  ///
  /// Backs the Explore New tab. Only Funnelcake knows when a creator started
  /// publishing, so there is no relay fallback: callers hide the tab when the
  /// API is unavailable.
  ///
  /// Pass the previous page's [HomeFeedResult.paginationCursor] as [cursor]
  /// to continue. Page on [HomeFeedResult.hasMore], not on the video count.
  ///
  /// Throws [FunnelcakeNotConfiguredException] when the API is unavailable,
  /// and propagates other [FunnelcakeException]s so callers can retry
  /// without losing their position.
  Future<HomeFeedResult> getNewCreatorVideos({
    int limit = _defaultLimit,
    String? cursor,
  }) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final hiddenReasons = <FeedHiddenReason>{};
    final page = await _fetchVisibleRecentVideosFromStatsApi(
      hiddenReasons: hiddenReasons,
      limit: limit,
      cursor: cursor,
      newCreatorsOnly: true,
    );
    final hydrated = await _hydrateVideosWithBulkStats(page.videos);
    return _recentVideosResult(
      hydrated,
      hiddenReasons: hiddenReasons,
      limit: limit,
      // Hydration can hide rows of a page that was full.
      serverHasMore: page.serverHasMore ?? page.videos.length >= limit,
      paginationCursor: page.nextCursor,
    );
  }

  /// Wraps a latest-feed page, recording whether more sits behind it so
  /// callers paginate on the flag instead of re-deriving it from a count they
  /// may not have requested.
  ///
  /// [serverHasMore] wins when the source stated it. Otherwise a filled page
  /// is the only available signal — both fetch paths top up until [limit] is
  /// reached, so falling short means the source stopped supplying rows.
  HomeFeedResult _recentVideosResult(
    List<VideoEvent> videos, {
    required int limit,
    required Set<FeedHiddenReason> hiddenReasons,
    bool? serverHasMore,
    String? paginationCursor,
    bool cacheResult = false,
    bool isContinuation = false,
    bool retireConfirmedApiIds = false,
    Map<String, DateTime> confirmedObservationTimes =
        const <String, DateTime>{},
    Set<String> seenApiIds = const <String>{},
    Set<String> refusedApiKeys = const <String>{},
    Set<String> retainedObservationIds = const <String>{},
    String? apiWindowId,
    _RecentApiCursorState? apiWindow,
  }) {
    final result = HomeFeedResult(
      videos: videos,
      hiddenReasons: videos.isEmpty
          ? Set.unmodifiable(hiddenReasons)
          : const {},
      hasMore: serverHasMore ?? videos.length >= limit,
      paginationCursor: paginationCursor,
      removedKeys: refusedApiKeys,
    );
    if (retireConfirmedApiIds || cacheResult) {
      seenApiIds.forEach(_recentRelayObservations.remove);
    }
    if (isContinuation && retireConfirmedApiIds) {
      _updateCachedLatestFromContinuation(
        videos: videos,
        removedKeys: refusedApiKeys,
        apiWindowId: apiWindowId,
        apiWindow: apiWindow,
      );
    }
    if (cacheResult) {
      // Record fresh network relay observations only for unconfirmed rows,
      // while keeping expired timestamps and every currently cached or
      // disk-replayed row's expiry metadata intact.
      for (final entry in confirmedObservationTimes.entries) {
        if (seenApiIds.contains(entry.key)) continue;
        _recentRelayObservations
          ..remove(entry.key)
          ..[entry.key] = entry.value;
      }
      final protectedIds = {
        ...retainedObservationIds,
        for (final video in videos)
          if (!seenApiIds.contains(video.id.toLowerCase()))
            video.id.toLowerCase(),
      };
      final evictable = [
        for (final id in _recentRelayObservations.keys)
          if (!protectedIds.contains(id)) id,
      ];
      final excess =
          _recentRelayObservations.length - _maxRecentRelayObservations;
      for (var i = 0; i < excess && i < evictable.length; i++) {
        _recentRelayObservations.remove(evictable[i]);
      }
      _inMemoryFeedCache?.set('latest', result);
    }
    return result;
  }

  Future<
    ({
      List<VideoEvent> videos,
      bool? serverHasMore,
      String? nextCursor,
      Set<String> seenApiKeys,
      Set<String> visibleApiIds,
      Set<String> refusedApiKeys,
      Map<String, _RelayRevisionRecord> seenApiRevisions,
      Map<String, _RelayRevisionRecord> displacedApiAliases,
      Map<String, String> seenKeyById,
      Map<String, String> seenDTagById,
      int? newestRawApiPublication,
    })
  >
  _fetchVisibleRecentVideosFromStatsApi({
    required int limit,
    Set<FeedHiddenReason>? hiddenReasons,
    int? until,
    String? cursor,
    bool newCreatorsOnly = false,
    Set<String>? collectedApiKeys,
    Map<String, _RelayRevisionRecord> priorRevisions = const {},
  }) async {
    var pageCursor = cursor;
    var legacyBefore = until;
    final visible = <VideoEvent>[];
    final seenApiKeys = collectedApiKeys ?? <String>{};
    final refusedApiIds = <String>{};
    final knownKeyById = <String, String>{
      for (final entry in priorRevisions.entries)
        if (entry.value.id.isNotEmpty && entry.key.contains(':'))
          entry.value.id: entry.key,
    };
    final seenKeyById = <String, String>{};
    final seenDTagById = <String, String>{};
    final residualRefusedApiKeys = <String>{};
    final seenApiRevisions = <String, _RelayRevisionRecord>{};
    int? newestRawApiPublication;
    bool? serverHasMore;
    String? nextPageCursor;
    var fetchedAnyPage = false;
    var retriedEmptyTopUp = false;
    var pagesWithoutVisible = 0;
    while (visible.length < limit) {
      final RecentVideosResponse page;
      try {
        page = newCreatorsOnly
            ? await _funnelcakeApiClient!.getRecentVideosPage(
                limit: limit,
                cursor: pageCursor,
                newCreatorsOnly: true,
              )
            : pageCursor == null
            ? await _funnelcakeApiClient!.getRecentVideosPage(
                limit: limit,
                before: legacyBefore,
              )
            : await _funnelcakeApiClient!.getRecentVideosPage(
                limit: limit,
                cursor: pageCursor,
              );
      } on FunnelcakeException {
        if (newCreatorsOnly || !fetchedAnyPage) rethrow;
        // When an all-filtered first page fails its top-up, retry once before
        // letting callers fall back (carrying collectedApiKeys) instead of
        // returning an unresumable empty page.
        if (visible.isEmpty) {
          if (!retriedEmptyTopUp) {
            retriedEmptyTopUp = true;
            continue;
          }
          if (cursor != null &&
              (refusedApiIds.isNotEmpty || residualRefusedApiKeys.isNotEmpty)) {
            serverHasMore = true;
            break;
          }
          rethrow;
        }
        serverHasMore ??= true;
        break;
      }
      fetchedAnyPage = true;
      serverHasMore = page.hasMore;
      nextPageCursor = page.nextCursor;

      // Record every raw API row's event ID, canonical feed key, and newest
      // source publication timestamp before parsing/local filtering drops
      // unplayable or hidden rows, so neither fallback retention nor live
      // relay merges can resurrect a video the current API page just excluded.
      final pageSeenKeys = <String>{...page.rawVideoKeys};
      if (page.newestRawPublication != null) {
        newestRawApiPublication = max(
          newestRawApiPublication ?? page.newestRawPublication!,
          page.newestRawPublication!,
        );
      }
      final pageRawRows = <({String id, String key, int? createdAt})>[];
      final pageRejectedRows = <({String id, String key, int? createdAt})>[];
      var contentFiltered = false;
      final transformed = _transformVideoStats(
        page.videos,
        sortByCreatedAt: false,
        hiddenReasons: hiddenReasons,
        onContentFiltered: (_) => contentFiltered = true,
        onParsed: (stats, video) {
          final lowerId = video.id.toLowerCase();
          if (lowerId.isNotEmpty) {
            pageSeenKeys.add(lowerId);
            if (video.hasAddressableDTag) {
              seenDTagById[lowerId] = video.addressableDTag!;
            }
          }
          pageSeenKeys.add(video.feedDedupKey);
          pageRawRows.add((
            id: lowerId,
            key: video.feedDedupKey,
            createdAt: _sourceRevisionTime(video),
          ));
          final sourcePublication = stats.publishedAt ?? stats.eventCreatedAt;
          if (sourcePublication != null) {
            newestRawApiPublication = max(
              newestRawApiPublication ?? sourcePublication,
              sourcePublication,
            );
          }
        },
        onRejected: (stats, video) {
          pageRejectedRows.add((
            id: video.id.toLowerCase(),
            key: video.feedDedupKey,
            createdAt: _sourceRevisionTime(video),
          ));
        },
      );
      seenApiKeys.addAll(pageSeenKeys);
      final transformedKeys = <String>{
        for (final video in transformed) ...[
          video.id.toLowerCase(),
          video.feedDedupKey,
        ],
      };
      final rejectedRows = [
        ...pageRejectedRows,
        for (final rejected in page.rejectedRawVideos)
          (
            id: rejected.id,
            key: rejected.feedDedupKey,
            createdAt: rejected.createdAt,
          ),
      ];
      final representedRawKeys = <String>{};
      final batchLearnedKeyById = <String, String>{};
      for (final row in [...pageRawRows, ...rejectedRows]) {
        if (row.id.isNotEmpty) {
          representedRawKeys.add(row.id);
          if (row.key.contains(':')) {
            knownKeyById[row.id] = row.key;
            seenKeyById[row.id] = row.key;
            batchLearnedKeyById[row.id] = row.key;
          }
        }
        if (row.key.isNotEmpty) {
          representedRawKeys.add(row.key);
        }
      }
      for (final video in transformed) {
        final lowerId = video.id.toLowerCase();
        if (video.feedDedupKey.contains(':')) {
          knownKeyById[lowerId] = video.feedDedupKey;
          seenKeyById[lowerId] = video.feedDedupKey;
          batchLearnedKeyById[lowerId] = video.feedDedupKey;
        }
      }
      for (final entry in batchLearnedKeyById.entries) {
        final id = entry.key;
        final coord = entry.value;
        final bareRev = seenApiRevisions[id] ?? priorRevisions[id];
        if (bareRev != null &&
            bareRev.id == id &&
            !bareRev.visible &&
            priorRevisions[coord]?.id != id) {
          final existing = seenApiRevisions[coord];
          if (existing == null ||
              (existing.id == bareRev.id && !bareRev.visible) ||
              (existing.id != bareRev.id &&
                  _isNewerRevisionRecord(bareRev, existing))) {
            seenApiRevisions[coord] = bareRev;
          }
        }
      }
      final batchRevisions = <String, _RelayRevisionRecord>{};
      for (final row in rejectedRows) {
        if (row.id.isNotEmpty) {
          refusedApiIds.add(row.id);
        }
      }
      for (final entry in [
        for (final row in rejectedRows)
          (
            key: knownKeyById[row.id] ?? row.key,
            rev: (
              createdAt: row.createdAt ?? _unknownSourceOrderTime,
              id: row.id,
              visible: false,
            ),
          ),
        for (final video in transformed)
          if (!refusedApiIds.contains(video.id.toLowerCase()))
            (
              key: knownKeyById[video.id.toLowerCase()] ?? video.feedDedupKey,
              rev: (
                createdAt:
                    _sourceRevisionTime(video) ?? _unknownSourceOrderTime,
                id: video.id.toLowerCase(),
                visible: true,
              ),
            ),
      ]) {
        if (entry.key.isEmpty) continue;
        final current = batchRevisions[entry.key];
        if (current == null ||
            (current.id != entry.rev.id &&
                _isNewerRevisionRecord(entry.rev, current))) {
          batchRevisions[entry.key] = entry.rev;
        }
      }
      residualRefusedApiKeys.addAll(
        pageSeenKeys.difference(representedRawKeys).difference(transformedKeys),
      );
      for (final entry in batchRevisions.entries) {
        final existing = seenApiRevisions[entry.key];
        final incoming = entry.value;
        if (existing == null ||
            (existing.id == incoming.id && !incoming.visible) ||
            (existing.id != incoming.id &&
                _isNewerRevisionRecord(incoming, existing))) {
          seenApiRevisions[entry.key] = incoming;
        }
      }
      final effectiveRevisions = _mergeRevisionMaps(
        priorRevisions,
        seenApiRevisions,
      );
      if (visible.isNotEmpty) {
        visible.removeWhere((video) {
          final lowerId = video.id.toLowerCase();
          if (refusedApiIds.contains(lowerId)) return true;
          final rev =
              effectiveRevisions[knownKeyById[lowerId] ?? video.feedDedupKey];
          return rev != null && (!rev.visible || rev.id != lowerId);
        });
      }
      final videos = _filterSupersededByRelayRevisions(
        transformed,
        priorRevisions,
      );
      var addedVisible = false;
      for (final video in videos) {
        final lowerId = video.id.toLowerCase();
        final key = knownKeyById[lowerId] ?? video.feedDedupKey;
        if (refusedApiIds.contains(lowerId)) continue;
        final seenRev = effectiveRevisions[key];
        if (seenRev != null && (!seenRev.visible || seenRev.id != lowerId)) {
          continue;
        }
        final existingIdx = visible.indexWhere(
          (existing) =>
              existing.feedDedupKey == key ||
              existing.id.toLowerCase() == lowerId,
        );
        if (existingIdx == -1) {
          visible.add(video);
          addedVisible = true;
        } else {
          final existing = visible[existingIdx];
          visible[existingIdx] =
              !existing.hasAddressableDTag && video.hasAddressableDTag
              ? _applyModerationMetadataFrom(video, existing)
              : _applyModerationMetadataFrom(existing, video);
        }
      }
      // Only pages the content filters emptied are budgeted: reply-only and
      // malformed rows stay unbudgeted, as in the Following walk.
      if (addedVisible) {
        pagesWithoutVisible = 0;
      } else if (contentFiltered) {
        pagesWithoutVisible++;
      }

      // Compare the server's row count, not the surviving videos: dropping one
      // malformed row would otherwise read as the source running out and pin a
      // premature `hasMore: false` into the feed cache.
      if (page.hasMore == false || page.serverItemCount < limit) break;
      if (pagesWithoutVisible >= maxSeenOnlyFeedPages) {
        // The filters hide everything this far back, as "verified only" can:
        // end the feed rather than read its whole history for a page.
        if (visible.isEmpty) {
          serverHasMore = false;
          nextPageCursor = null;
        }
        _logHiddenPageBudgetStop('New');
        break;
      }
      if (nextPageCursor != null) {
        if (nextPageCursor == pageCursor) break;
        pageCursor = nextPageCursor;
        legacyBefore = null;
      } else if (newCreatorsOnly) {
        // Every server that understands the new-creators filter returns a
        // cursor; without one there is no safe way to ask for the next page.
        break;
      } else {
        // Older Funnelcake builds returned a bare list with no cursor. Keep
        // top-up behavior available for that response shape, but never expose
        // the lossy timestamp fallback to feed pagination: current v2 builds
        // supply the composite `(published_at, id)` cursor above.
        final nextBefore = _cursorBeforeOldestStats(
          page.videos,
          usePublicationClock: true,
        );
        if (nextBefore == null || nextBefore == legacyBefore) break;
        legacyBefore = nextBefore;
        pageCursor = null;
      }
    }

    // Order API-only Latest pages by source publication time so undated rows
    // (whose display createdAt falls back to DateTime.now()) never sort ahead
    // of dated videos.
    visible.sort(_compareLatestPublicationDesc);

    // A cursor-backed page returns every visible row, including an
    // over-fetched tail: the opaque cursor resumes after the last fetched
    // page, so trimming the tail here would place it behind the cursor and
    // skip it for good. Legacy bare-list pages have no cursor, and the
    // caller's `until` pagination re-reads whatever is trimmed here.
    final cursorBacked = serverHasMore != null || nextPageCursor != null;
    final returnedVideos = cursorBacked
        ? visible
        : visible.take(limit).toList();
    final visibleApiIds = <String>{
      for (final video in returnedVideos) video.id.toLowerCase(),
    };
    final refusedApiKeys = <String>{
      ...refusedApiIds,
      ...residualRefusedApiKeys,
      for (final entry in seenApiRevisions.entries)
        if (!entry.value.visible) ...[
          entry.key,
          if (entry.value.id.isNotEmpty) entry.value.id,
        ],
    };
    final finalEffectiveRevisions = _mergeRevisionMaps(
      priorRevisions,
      seenApiRevisions,
    );
    final displacedApiAliases = <String, _RelayRevisionRecord>{
      for (final entry in knownKeyById.entries)
        if (finalEffectiveRevisions[entry.value] case final winner?
            when winner.id != entry.key)
          entry.key: winner,
    };
    return (
      videos: returnedVideos,
      serverHasMore: !cursorBacked && visible.length > limit
          ? true
          : serverHasMore,
      nextCursor: nextPageCursor,
      seenApiKeys: seenApiKeys,
      visibleApiIds: visibleApiIds,
      refusedApiKeys: refusedApiKeys,
      seenApiRevisions: seenApiRevisions,
      displacedApiAliases: displacedApiAliases,
      seenKeyById: seenKeyById,
      seenDTagById: seenDTagById,
      newestRawApiPublication: newestRawApiPublication,
    );
  }

  Future<
    ({
      List<VideoEvent> videos,
      Map<String, DateTime> confirmedObservationTimes,
      Map<String, DateTime> relayObservedAtByKey,
      List<VideoEvent>? videosWithoutRetained,
      Map<String, _RelayRevisionRecord> seenRelayRevisions,
      Map<String, String> relayKeyById,
      Map<String, String> relayDTagById,
    })
  >
  _mergeRecentApiVideosWithRelayRefresh(
    List<VideoEvent> apiVideos, {
    required int limit,
    required bool trimToLimit,
    required List<VideoEvent> previouslyCachedVideos,
    required Set<String> excludedVideoKeys,
    required Map<String, _RelayRevisionRecord> pageSeenApiRevisions,
    required int? newestRawApiPublication,
    required bool Function() canRetainCachedHead,
    required int clearGeneration,
  }) async {
    final seenRelayRevisions =
        <String, ({int createdAt, String id, bool visible})>{};
    final relayPage = await _fetchVisibleRecentVideosFromRelays(
      limit: limit,
      seenRelayRevisions: seenRelayRevisions,
      clearGeneration: clearGeneration,
      knownVerdicts: {
        for (final video in apiVideos)
          video.id.toLowerCase(): ?video.proofSummary,
      },
    );
    final relayVideos = relayPage.videos;
    // Enrich tagless API rows with exact coordinates learned from relay events
    // before resolving competing API and relay revisions (including hidden API
    // winners on the same coordinate).
    final enrichedApiVideos = [
      for (final video in apiVideos)
        _applyKnownCoordinateFrom(
          video,
          relayPage.seenDTagById[video.id.toLowerCase()],
        ),
    ];
    final refreshRevisions = _mergeRevisionMaps(
      pageSeenApiRevisions,
      seenRelayRevisions,
    );
    // Resolve competing relay and API revisions before applying the publication
    // cutoff so a newer edit (visible or hidden) cannot leave an older API
    // revision in place, while keeping exact-ID API copies so server moderation
    // metadata is preserved.
    final effectiveApiVideos = _filterSupersededByRelayRevisions(
      enrichedApiVideos,
      refreshRevisions,
    );

    final apiPublications = apiVideos
        .map(_sourcePublicationTime)
        .whereType<int>();
    final oldestApiPublication = apiPublications.isEmpty
        ? null
        : apiPublications.reduce(min);
    final visibleApiByKey = <String, VideoEvent>{
      for (final video in apiVideos) ...{
        video.id.toLowerCase(): video,
        video.feedDedupKey: video,
      },
    };
    // Relay copies can lack the metadata that hid an API row.
    final hiddenApiKeys = excludedVideoKeys.difference(
      visibleApiByKey.keys.toSet(),
    );
    final knownApiModeration = clearGeneration == _latestClearGeneration
        ? _knownApiModerationById
        : const <String, ({int generation, int seq, VideoEvent video})>{};
    final relayRefresh = <VideoEvent>[];
    for (final video in relayVideos) {
      final lowerId = video.id.toLowerCase();
      final sourcePub = _sourcePublicationTime(video);
      final aboveCutoff =
          oldestApiPublication == null ||
          (sourcePub != null && sourcePub >= oldestApiPublication);
      if (!aboveCutoff ||
          hiddenApiKeys.contains(lowerId) ||
          hiddenApiKeys.contains(video.feedDedupKey)) {
        continue;
      }
      final apiModeration = knownApiModeration[lowerId]?.video;
      if (apiModeration != null) {
        final enriched = _applyModerationMetadataFrom(video, apiModeration);
        final processed = _visibilityPolicy.decideBySettings(enriched).visible;
        if (processed == null) {
          final hidden = (
            createdAt: _sourceRevisionTime(video) ?? _unknownSourceOrderTime,
            id: lowerId,
            visible: false,
          );
          seenRelayRevisions[video.feedDedupKey] = hidden;
          seenRelayRevisions[lowerId] = hidden;
          continue;
        }
        relayRefresh.add(processed);
      } else {
        relayRefresh.add(video);
      }
    }
    final retained =
        (!relayPage.complete || seenRelayRevisions.isEmpty) &&
            canRetainCachedHead()
        ? _retainNewerCachedHeadVideos(
            previouslyCachedVideos,
            hiddenApiKeys: hiddenApiKeys,
            visibleApiByKey: visibleApiByKey,
            seenRelayRevisions: seenRelayRevisions,
            newestRawApiPublication: newestRawApiPublication,
          )
        : const <VideoEvent>[];
    if (relayVideos.isEmpty && retained.isEmpty) {
      return (
        videos: effectiveApiVideos,
        confirmedObservationTimes: const <String, DateTime>{},
        relayObservedAtByKey: const <String, DateTime>{},
        videosWithoutRetained: null,
        seenRelayRevisions: seenRelayRevisions,
        relayKeyById: relayPage.seenKeyById,
        relayDTagById: relayPage.seenDTagById,
      );
    }

    // Place API rows first so exact-ID ties keep API moderation metadata, while
    // strictly newer revisions still win. An opaque cursor resumes after the
    // last API row, so keep that tail when `trimToLimit` is false.
    final merged = _mergeAndSortRecentCandidates(
      [...effectiveApiVideos, ...relayRefresh, ...retained],
      limit: limit,
      trimToLimit: trimToLimit,
    );
    final winningIds = {
      for (final video in merged) video.id.toLowerCase(),
    };
    final confirmedObservationTimes = <String, DateTime>{
      for (final video in relayRefresh)
        if (winningIds.contains(video.id.toLowerCase()))
          video.id.toLowerCase():
              ?relayPage.observedAtById[video.id.toLowerCase()],
    };
    return (
      videos: merged,
      confirmedObservationTimes: confirmedObservationTimes,
      relayObservedAtByKey: relayPage.observedAtById,
      videosWithoutRetained: retained.isEmpty
          ? null
          : _mergeAndSortRecentCandidates(
              [...effectiveApiVideos, ...relayRefresh],
              limit: limit,
              trimToLimit: trimToLimit,
            ),
      seenRelayRevisions: seenRelayRevisions,
      relayKeyById: relayPage.seenKeyById,
      relayDTagById: relayPage.seenDTagById,
    );
  }

  int? _sourcePublicationTime(VideoEvent video) =>
      int.tryParse(video.publishedAt ?? '') ?? video.eventCreatedAt;

  int? _sourceRevisionTime(VideoEvent video) =>
      video.eventCreatedAt ?? int.tryParse(video.publishedAt ?? '');

  int _compareLatestPublicationDesc(VideoEvent a, VideoEvent b) {
    final aPub = _sourcePublicationTime(a) ?? _unknownSourceOrderTime;
    final bPub = _sourcePublicationTime(b) ?? _unknownSourceOrderTime;
    return bPub.compareTo(aPub);
  }

  String? _eventAddressableDTag(Event event) {
    if (event.kind != _videoKind) return null;
    var dTag = '';
    for (final tag in event.tags) {
      if (tag.isNotEmpty && tag[0] == 'd') {
        dTag = tag.length >= 2 ? tag[1] : '';
      }
    }
    return dTag.isEmpty ? null : dTag;
  }

  /// Mirrors [VideoEvent.fromNostrEvent]'s d-tag resolution (last `'d'` tag
  /// wins, including clearing to `''` on a valueless `['d']` tag) so raw relay
  /// events and parsed [VideoEvent]s always share one canonical coordinate key.
  String _eventFeedDedupKey(Event event) {
    final dTag = _eventAddressableDTag(event);
    if (dTag != null) {
      return AId(
        kind: event.kind,
        pubkey: event.pubkey,
        dTag: dTag,
      ).toAString().toLowerCase();
    }
    return event.id.toLowerCase();
  }

  ({int? until, String? windowId, _RecentRelayFallbackWindow? window})
  _parseRecentRelayCursor(String cursor) {
    final payload = cursor.substring(_recentRelayCursorPrefix.length);
    final parts = payload.split(':');
    if (parts.length == 1) {
      return (until: int.parse(parts[0]), windowId: null, window: null);
    }
    if (parts.length == 2 && parts[1].isNotEmpty) {
      final until = parts[0] == 'head' ? null : int.parse(parts[0]);
      final windowId = parts[1];
      final window = _recentRelayFallbackWindows[windowId];
      if (window == null) {
        throw const FormatException('Unknown relay pagination window');
      }
      return (until: until, windowId: windowId, window: window);
    }
    throw FormatException('Invalid relay pagination cursor', cursor);
  }

  String? _relayWindowIdFromCursor(String? cursor) {
    if (cursor == null || !cursor.startsWith(_recentRelayCursorPrefix)) {
      return null;
    }
    final parts = cursor.substring(_recentRelayCursorPrefix.length).split(':');
    return parts.length == 2 ? parts[1] : null;
  }

  String _storeRecentRelayFallbackWindow(_RecentRelayFallbackWindow window) {
    final id = 'r${_repositoryInstanceId}w${++_nextRecentRelayWindowId}';
    if (_recentRelayFallbackWindows.length >= _maxRecentRelayFallbackWindows) {
      final pinnedWindowId = _relayWindowIdFromCursor(
        _inMemoryFeedCache?.get('latest')?.paginationCursor,
      );
      final pinnedRootWindowId = pinnedWindowId == null
          ? null
          : _recentRelayFallbackWindows[pinnedWindowId]?.rootWindowId;
      final evictKey = _recentRelayFallbackWindows.keys.firstWhere(
        (key) => key != pinnedWindowId && key != pinnedRootWindowId,
      );
      _recentRelayFallbackWindows.remove(evictKey);
    }
    _recentRelayFallbackWindows[id] = window;
    return id;
  }

  bool _isNewerRevisionRecord(
    _RelayRevisionRecord candidate,
    _RelayRevisionRecord existing,
  ) {
    if (candidate.createdAt != existing.createdAt) {
      return candidate.createdAt > existing.createdAt;
    }
    return candidate.id.compareTo(existing.id) < 0;
  }

  Map<String, _RelayRevisionRecord> _mergeRevisionMaps(
    Map<String, _RelayRevisionRecord> base,
    Map<String, _RelayRevisionRecord> incoming,
  ) {
    final merged = Map<String, _RelayRevisionRecord>.of(base);
    for (final entry in incoming.entries) {
      final current = merged[entry.key];
      if (current == null ||
          (current.id == entry.value.id && !entry.value.visible) ||
          _isNewerRevisionRecord(entry.value, current)) {
        merged[entry.key] = entry.value;
      }
    }
    return merged;
  }

  void _updateCachedLatestFromContinuation({
    required List<VideoEvent> videos,
    required Set<String> removedKeys,
    bool updateRelayCursorDeliveredIds = false,
    String? apiWindowId,
    _RecentApiCursorState? apiWindow,
  }) {
    final cached = _inMemoryFeedCache?.get('latest');
    if (cached == null) return;
    if (apiWindow != null &&
        apiWindowId != null &&
        apiWindow.headVideos.isNotEmpty &&
        _apiWindowIdFromCursor(cached.paginationCursor) == apiWindowId) {
      final rebuilt = <VideoEvent>[];
      final seenRebuiltKeys = <String>{};
      void addRebuilt(VideoEvent video) {
        final lowerId = video.id.toLowerCase();
        final key = video.feedDedupKey;
        if (seenRebuiltKeys.add(lowerId) &&
            (key == lowerId || seenRebuiltKeys.add(key))) {
          rebuilt.add(video);
        }
      }

      for (final headVideo in apiWindow.headVideos) {
        final headId = headVideo.id.toLowerCase();
        final coord = headVideo.feedDedupKey;
        final rev = apiWindow.revisions[coord];
        if (rev != null && !rev.visible) continue;
        if (rev != null && rev.id != headId) {
          final replacement = apiWindow.decisionsById[rev.id]?.video;
          if (replacement != null) {
            addRebuilt(replacement);
          }
          continue;
        }
        final decision = apiWindow.decisionsById[headId];
        final coordDecision = apiWindow.decisionsById[coord];
        if (decision?.video != null &&
            (coordDecision == null ||
                coordDecision.video != null ||
                coordDecision.seq <= decision!.seq)) {
          addRebuilt(decision!.video!);
        }
      }
      final filtered = _filterCurrentLatestVideos(
        _applyKnownExpirations(rebuilt),
        seenApiIds: {
          for (final video in rebuilt)
            if (!_recentRelayObservations.containsKey(video.id.toLowerCase()))
              video.id.toLowerCase(),
        },
      );
      _inMemoryFeedCache?.set('latest', cached.withVideos(filtered));
      return;
    }
    if (cached.videos.isEmpty) return;
    final visibleById = {
      for (final video in videos) video.id.toLowerCase(): video,
    };
    final visibleByCoord = {
      for (final video in videos) video.feedDedupKey: video,
    };
    final replacedIds = <String>{};
    final updated = <VideoEvent>[
      for (final video in cached.videos)
        if (removedKeys.contains(video.feedDedupKey))
          ...const <VideoEvent>[]
        else if (removedKeys.contains(video.id.toLowerCase())) ...[
          if (visibleByCoord[video.feedDedupKey] case final replacement?
              when replacement.id.toLowerCase() != video.id.toLowerCase()) ...[
            () {
              replacedIds.add(replacement.id.toLowerCase());
              return replacement;
            }(),
          ],
        ] else
          visibleById[video.id.toLowerCase()] ?? video,
    ];
    var nextCached = cached.withVideos(updated);
    if (updateRelayCursorDeliveredIds &&
        replacedIds.isNotEmpty &&
        cached.paginationCursor != null &&
        cached.paginationCursor!.startsWith(_recentRelayCursorPrefix)) {
      final parsed = _parseRecentRelayCursor(cached.paginationCursor!);
      final existing = _reconciledRelayWindow(
        parsed.windowId,
        fallback: parsed.window,
      );
      if (existing != null) {
        final cachedWindowId = _storeRecentRelayFallbackWindow(
          _RecentRelayFallbackWindow(
            excludedApiKeys: existing.excludedApiKeys,
            seenRevisions: existing.seenRevisions,
            boundaryCount: existing.boundaryCount,
            generation: existing.generation,
            rootWindowId: existing.rootWindowId ?? parsed.windowId,
            displacedIds: existing.displacedIds,
            deliveredIds: {...existing.deliveredIds, ...replacedIds},
          ),
        );
        final cursorPart = parsed.until == null ? 'head' : '${parsed.until}';
        nextCached = HomeFeedResult(
          videos: updated,
          hasMore: cached.hasMore,
          paginationCursor:
              '$_recentRelayCursorPrefix$cursorPart:$cachedWindowId',
          removedKeys: cached.removedKeys,
        );
      }
    }
    _inMemoryFeedCache?.set('latest', nextCached);
  }

  _RecentRelayFallbackWindow? _reconciledRelayWindow(
    String? windowId, {
    _RecentRelayFallbackWindow? fallback,
  }) {
    final current = windowId == null
        ? fallback
        : _recentRelayFallbackWindows[windowId] ?? fallback;
    if (current == null) return null;
    final rootId = current.rootWindowId;
    final root = rootId == null ? null : _recentRelayFallbackWindows[rootId];
    if (root == null) return current;
    return _RecentRelayFallbackWindow(
      excludedApiKeys: current.excludedApiKeys,
      seenRevisions: _mergeRevisionMaps(
        current.seenRevisions,
        root.seenRevisions,
      ),
      boundaryCount: current.boundaryCount,
      generation: current.generation,
      rootWindowId: current.rootWindowId,
      displacedIds: {...current.displacedIds, ...root.displacedIds},
      deliveredIds: current.deliveredIds,
    );
  }

  ({
    String serverCursor,
    String? windowId,
    _RecentApiCursorState? state,
    bool isInvalidWrappedToken,
  })
  _parseRecentApiCursor(String cursor) {
    if (!cursor.startsWith(_recentApiCursorPrefix)) {
      return (
        serverCursor: cursor,
        windowId: null,
        state: null,
        isInvalidWrappedToken: false,
      );
    }
    final sep = cursor.indexOf(':', _recentApiCursorPrefix.length);
    if (sep <= _recentApiCursorPrefix.length) {
      return (
        serverCursor: cursor,
        windowId: null,
        state: null,
        isInvalidWrappedToken: true,
      );
    }
    final windowId = cursor.substring(_recentApiCursorPrefix.length, sep);
    final serverCursor = cursor.substring(sep + 1);
    final candidateState = _recentApiWindows[windowId];
    final state =
        candidateState != null &&
            candidateState.issuedCursors.contains(serverCursor)
        ? candidateState
        : null;
    return (
      serverCursor: serverCursor,
      windowId: state == null ? null : windowId,
      state: state,
      isInvalidWrappedToken: state == null,
    );
  }

  String? _apiWindowIdFromCursor(String? cursor) =>
      cursor == null ? null : _parseRecentApiCursor(cursor).windowId;

  ({
    Map<String, _RelayRevisionRecord> revisions,
    Set<String> displacedIds,
  })
  _mergeRevisionMapsWithDisplaced(
    Map<String, _RelayRevisionRecord> base,
    Map<String, _RelayRevisionRecord> incoming,
  ) {
    final merged = Map<String, _RelayRevisionRecord>.of(base);
    final displacedIds = <String>{};
    for (final entry in incoming.entries) {
      final current = merged[entry.key];
      if (current == null || _isNewerRevisionRecord(entry.value, current)) {
        if (current != null && current.id != entry.value.id) {
          displacedIds.add(current.id);
        }
        merged[entry.key] = entry.value;
      }
    }
    return (revisions: merged, displacedIds: displacedIds);
  }

  void _mergeRelayFallbackWindowRevisions(
    String windowId,
    Map<String, _RelayRevisionRecord> revisions, {
    Set<String> displacedIds = const <String>{},
    int? minBoundaryCount,
    String? fallbackRootWindowId,
  }) {
    final existing = _recentRelayFallbackWindows[windowId];
    if (existing != null) {
      _recentRelayFallbackWindows[windowId] = _RecentRelayFallbackWindow(
        excludedApiKeys: existing.excludedApiKeys,
        seenRevisions: _mergeRevisionMaps(existing.seenRevisions, revisions),
        boundaryCount: minBoundaryCount == null
            ? existing.boundaryCount
            : max(existing.boundaryCount, minBoundaryCount),
        generation: existing.generation,
        rootWindowId: existing.rootWindowId,
        displacedIds: {...existing.displacedIds, ...displacedIds},
        deliveredIds: existing.deliveredIds,
      );
    }
    final rootId = existing?.rootWindowId ?? fallbackRootWindowId;
    if (rootId != null) {
      final root = _recentRelayFallbackWindows[rootId];
      if (root != null) {
        _recentRelayFallbackWindows[rootId] = _RecentRelayFallbackWindow(
          excludedApiKeys: root.excludedApiKeys,
          seenRevisions: _mergeRevisionMaps(root.seenRevisions, revisions),
          boundaryCount: root.boundaryCount,
          generation: root.generation,
          displacedIds: {...root.displacedIds, ...displacedIds},
          deliveredIds: root.deliveredIds,
        );
      }
    }
  }

  VideoEvent _applyKnownCoordinateFrom(
    VideoEvent video,
    String? originalDTag,
  ) {
    if (video.hasAddressableDTag || originalDTag == null) return video;
    return video.copyWith(addressableDTag: originalDTag);
  }

  _RecentApiCursorState _storeRecentApiWindow(
    String windowId, {
    required int generation,
    required Map<String, _RelayRevisionRecord> revisions,
    String? issuedCursor,
    Map<String, Set<String>> displacedByWinnerId =
        const <String, Set<String>>{},
    Map<String, _ApiIdDecision> decisionsById =
        const <String, _ApiIdDecision>{},
    Set<String> relayHiddenIds = const <String>{},
    List<VideoEvent>? headVideos,
    Set<String> deliveredIds = const <String>{},
    Map<String, String> knownKeyById = const <String, String>{},
    Map<String, String> knownDTagById = const <String, String>{},
  }) {
    final existing = _recentApiWindows.remove(windowId);
    if (_recentApiWindows.length >= _maxRecentRelayFallbackWindows) {
      final pinnedWindowId = _apiWindowIdFromCursor(
        _inMemoryFeedCache?.get('latest')?.paginationCursor,
      );
      final evictKey = _recentApiWindows.keys.firstWhere(
        (key) => key != pinnedWindowId,
      );
      _recentApiWindows.remove(evictKey);
    }
    final mergedDisplaced = <String, Set<String>>{
      if (existing != null)
        for (final entry in existing.displacedByWinnerId.entries)
          entry.key: Set<String>.of(entry.value),
    };
    for (final entry in displacedByWinnerId.entries) {
      (mergedDisplaced[entry.key] ??= <String>{}).addAll(entry.value);
    }
    final mergedKnownKeyById = <String, String>{
      ...?existing?.knownKeyById,
      ...knownKeyById,
    };
    final mergedKnownDTagById = <String, String>{
      ...?existing?.knownDTagById,
      ...knownDTagById,
    };
    final mergedDecisions = <String, _ApiIdDecision>{
      ...?existing?.decisionsById,
    };
    for (final entry in decisionsById.entries) {
      final current = mergedDecisions[entry.key];
      if (current == null || entry.value.seq >= current.seq) {
        mergedDecisions[entry.key] = entry.value;
      }
    }
    for (final entry in mergedDecisions.entries.toList()) {
      final video = entry.value.video;
      if (video != null && !video.hasAddressableDTag) {
        final originalDTag = mergedKnownDTagById[entry.key];
        if (originalDTag != null) {
          mergedDecisions[entry.key] = (
            seq: entry.value.seq,
            video: _applyKnownCoordinateFrom(video, originalDTag),
          );
        }
      }
    }
    final mergedRelayHiddenIds = <String>{
      ...?existing?.relayHiddenIds,
      ...relayHiddenIds,
    };
    final mergedRevisions = _mergeRevisionMaps(
      existing?.revisions ?? const <String, _RelayRevisionRecord>{},
      revisions,
    );
    for (final entry in mergedRevisions.entries.toList()) {
      final rev = entry.value;
      if (!rev.visible &&
          !mergedRelayHiddenIds.contains(rev.id) &&
          mergedDecisions[rev.id]?.video != null) {
        mergedRevisions[entry.key] = (
          createdAt: rev.createdAt,
          id: rev.id,
          visible: true,
        );
      }
    }
    final state = (
      generation: generation,
      revisions: mergedRevisions,
      issuedCursors: {
        ...?existing?.issuedCursors,
        ?issuedCursor,
      },
      displacedByWinnerId: mergedDisplaced,
      decisionsById: mergedDecisions,
      relayHiddenIds: mergedRelayHiddenIds,
      headVideos: existing?.headVideos ?? headVideos ?? const <VideoEvent>[],
      deliveredIds: {
        ...?existing?.deliveredIds,
        ...deliveredIds,
      },
      knownKeyById: mergedKnownKeyById,
      knownDTagById: mergedKnownDTagById,
    );
    _recentApiWindows[windowId] = state;
    return state;
  }

  List<VideoEvent> _filterSupersededByRelayRevisions(
    List<VideoEvent> videos,
    Map<String, _RelayRevisionRecord> revisions, {
    Set<String> displacedIds = const <String>{},
  }) {
    if (revisions.isEmpty && displacedIds.isEmpty) return videos;
    return videos.where((video) {
      final lowerId = video.id.toLowerCase();
      if (displacedIds.contains(lowerId)) return false;
      final rev = revisions[video.feedDedupKey] ?? revisions[lowerId];
      if (rev == null) return true;
      if (rev.visible && rev.id == lowerId) return true;
      return !_isSupersededByRelayRevision(video, rev);
    }).toList();
  }

  void _recordEventExpiration(Event event) {
    for (final tag in event.tags) {
      if (tag.length >= 2 && tag[0] == 'expiration') {
        final ts = int.tryParse(tag[1]);
        if (ts != null) {
          _knownVideoExpirations[event.id.toLowerCase()] = ts;
        }
      }
    }
  }

  List<VideoEvent> _applyKnownExpirations(List<VideoEvent> videos) => [
    for (final video in videos)
      if (video.expirationTimestamp == null &&
          _knownVideoExpirations[video.id.toLowerCase()] != null)
        video.copyWith(
          expirationTimestamp: _knownVideoExpirations[video.id.toLowerCase()],
          rawTags: {
            ...video.rawTags,
            'expiration': '${_knownVideoExpirations[video.id.toLowerCase()]}',
          },
        )
      else
        video,
  ];

  bool _isSupersededByRelayRevision(
    VideoEvent video,
    ({int createdAt, String id, bool visible}) rev,
  ) {
    final lowerId = video.id.toLowerCase();
    if (lowerId == rev.id) return true;
    final videoRevTime = _sourceRevisionTime(video) ?? _unknownSourceOrderTime;
    if (rev.createdAt != videoRevTime) {
      return rev.createdAt > videoRevTime;
    }
    return rev.id.compareTo(lowerId) <= 0;
  }

  VideoEvent _applyModerationMetadataFrom(
    VideoEvent target,
    VideoEvent source,
  ) {
    final mergedModeration = {
      ...target.moderationLabels,
      ...source.moderationLabels,
    }.toList();
    final mergedContentWarnings = {
      ...target.contentWarningLabels,
      ...source.contentWarningLabels,
    }.toList();
    final mergedWarnLabels = {
      ...target.warnLabels,
      ...source.warnLabels,
    }.toList();
    if (mergedModeration.length == target.moderationLabels.length &&
        mergedContentWarnings.length == target.contentWarningLabels.length &&
        mergedWarnLabels.length == target.warnLabels.length) {
      return target;
    }
    return target.copyWith(
      moderationLabels: mergedModeration,
      contentWarningLabels: mergedContentWarnings,
      warnLabels: mergedWarnLabels,
    );
  }

  bool _isNewerVideoRevision(VideoEvent candidate, VideoEvent existing) {
    final candidateTime = _sourceRevisionTime(candidate);
    final existingTime = _sourceRevisionTime(existing);
    if (candidateTime != existingTime) {
      if (candidateTime == null) return false;
      if (existingTime == null) return true;
      return candidateTime > existingTime;
    }
    return candidate.id.toLowerCase().compareTo(existing.id.toLowerCase()) < 0;
  }

  List<VideoEvent> _filterCurrentLatestVideos(
    List<VideoEvent> videos, {
    Set<String> seenApiIds = const <String>{},
    Map<String, DateTime> confirmedObservationTimes =
        const <String, DateTime>{},
    bool includeContentPreferences = true,
  }) {
    final now = _now();
    final eligible = <VideoEvent>[];
    for (final video in videos) {
      if (!video.hasVideo || _isExpiredAt(video, now)) continue;
      final lowerId = video.id.toLowerCase();
      if (!seenApiIds.contains(lowerId)) {
        final observedAt =
            confirmedObservationTimes[lowerId] ??
            _recentRelayObservations[lowerId];
        if (observedAt != null &&
            now.difference(observedAt) > _maxUnconfirmedRecentRetention) {
          continue;
        }
      }
      eligible.add(video);
    }
    return includeContentPreferences
        ? applyContentPreferences(eligible, includeUnavailable: true)
        : eligible;
  }

  List<VideoEvent> _mergeAndSortRecentCandidates(
    List<VideoEvent> candidates, {
    required int limit,
    required bool trimToLimit,
  }) {
    final winnersByKey = <String, VideoEvent>{};
    final keyById = <String, String>{};
    for (final video in candidates) {
      final key = video.feedDedupKey;
      final lowerId = video.id.toLowerCase();
      final existingKey = winnersByKey.containsKey(key)
          ? key
          : keyById[lowerId];
      final existing = existingKey == null ? null : winnersByKey[existingKey];
      if (existing == null) {
        winnersByKey[key] = video;
        keyById[lowerId] = key;
      } else if (existing.id.toLowerCase() == lowerId) {
        // Exact same event ID (even if only one copy carried d_tag): keep the
        // earlier (API) copy to preserve server moderation metadata, while
        // carrying forward a known NIP-40 expiration omitted by the API row.
        winnersByKey[existingKey!] = withMissingVideoTags(
          existing,
          expiration: video.expirationTimestamp,
        );
        continue;
      } else if (_isNewerVideoRevision(video, existing)) {
        winnersByKey.remove(existingKey);
        keyById.remove(existing.id.toLowerCase());
        winnersByKey[key] = video;
        keyById[lowerId] = key;
      }
    }
    final merged = winnersByKey.values.toList()
      ..sort(_compareLatestPublicationDesc);
    return trimToLimit ? merged.take(limit).toList() : merged;
  }

  bool _isExpiredAt(VideoEvent video, DateTime now) {
    final expiration = video.expirationTimestamp;
    return expiration != null &&
        now.millisecondsSinceEpoch ~/ 1000 >= expiration;
  }

  /// Keeps recent relay discoveries during an incomplete or empty refresh.
  List<VideoEvent> _retainNewerCachedHeadVideos(
    List<VideoEvent> previouslyCachedVideos, {
    required Set<String> hiddenApiKeys,
    required Map<String, VideoEvent> visibleApiByKey,
    required Map<String, _RelayRevisionRecord> seenRelayRevisions,
    required int? newestRawApiPublication,
  }) {
    if (previouslyCachedVideos.isEmpty) return const [];

    final now = _now();
    final retained = <VideoEvent>[];
    for (final video in previouslyCachedVideos) {
      final lowerId = video.id.toLowerCase();
      if (hiddenApiKeys.contains(lowerId) ||
          hiddenApiKeys.contains(video.feedDedupKey)) {
        continue;
      }
      final matchingApi =
          visibleApiByKey[video.feedDedupKey] ?? visibleApiByKey[lowerId];
      if (matchingApi != null) {
        if (matchingApi.id.toLowerCase() == lowerId ||
            !_isNewerVideoRevision(video, matchingApi)) {
          continue;
        }
      } else {
        final sourcePub = _sourcePublicationTime(video);
        if (newestRawApiPublication != null &&
            (sourcePub == null || sourcePub <= newestRawApiPublication)) {
          continue;
        }
      }
      final relayRev =
          seenRelayRevisions[video.feedDedupKey] ?? seenRelayRevisions[lowerId];
      if (relayRev != null && _isSupersededByRelayRevision(video, relayRev)) {
        continue;
      }
      final observedAt = _recentRelayObservations[lowerId];
      if (observedAt == null ||
          now.difference(observedAt) > _maxUnconfirmedRecentRetention) {
        continue;
      }
      if (video.hasVideo && !_isExpiredAt(video, now)) retained.add(video);
    }
    return applyContentPreferences(retained, includeUnavailable: true);
  }

  Future<
    ({
      List<VideoEvent> videos,
      int? nextBefore,
      bool hasRetryAnchor,
      int nextBoundaryCount,
      bool complete,
      bool stoppedUnanswered,
      Map<String, DateTime> observedAtById,
      Map<String, _RelayRevisionRecord> seenRevisions,
      Map<String, String> seenKeyById,
      Map<String, String> seenDTagById,
      int batchCount,
    })
  >
  _fetchVisibleRecentVideosFromRelays({
    required int limit,
    required int clearGeneration,
    Set<FeedHiddenReason>? hiddenReasons,
    int? until,
    Map<String, _RelayRevisionRecord>? seenRelayRevisions,
    Set<String> excludedApiKeys = const <String>{},
    Map<String, _RelayRevisionRecord> priorRevisions =
        const <String, _RelayRevisionRecord>{},
    Set<String> priorDeliveredIds = const <String>{},
    int initialBoundaryCount = 0,
    bool isContinuation = false,
    Map<String, ProofVerificationSummary> knownVerdicts = const {},
  }) async {
    var cursor = until;
    var alreadySeenAtBoundary = initialBoundaryCount;
    final latestEventsByKey = <String, Event>{};
    final observedIdsByKey = <String, Set<String>>{};
    final seenKeyById = <String, String>{};
    final seenDTagById = <String, String>{};
    final displayedKeys = <String>{};
    final revisionVisibleByKey = <String, bool>{};
    // Newest revisions the backend could not be asked about: neither shown
    // nor recorded hidden, so they knock out no older copy.
    final unansweredKeys = <String>{};
    final visibleByKey = <String, VideoEvent>{};
    final observedAtById = <String, DateTime>{};
    final seenRawEventIds = <String>{
      for (final rev in priorRevisions.values) rev.id,
    };
    int? nextBefore;
    var hasRetryAnchor = false;
    var nextBoundaryCount = 0;
    var complete = true;
    var stoppedUnanswered = false;
    var sawCapEvidence = false;
    var batchCount = 0;
    var pagesWithoutVisible = 0;

    final refreshTimer = seenRelayRevisions == null
        ? null
        : (Stopwatch()..start());
    while (visibleByKey.length < limit &&
        (refreshTimer == null ||
            refreshTimer.elapsed < _recentRelayRefreshTimeout)) {
      nextBefore = null;
      hasRetryAnchor = false;
      nextBoundaryCount = 0;
      final visibleBefore = visibleByKey.length;
      final requestLimit =
          limit +
          min<int>(alreadySeenAtBoundary, _maxRecentRelayBoundaryOverlap);
      final filter = Filter(
        kinds: [_videoKind],
        limit: requestLimit,
        until: cursor,
      );
      try {
        final QueryResult read;
        if (seenRelayRevisions == null) {
          read = await _nostrClient.readEvents(
            [filter],
            preserveAllPageEvents: true,
          );
        } else {
          // Spend one budget across all batches and keep earlier batches if
          // a top-up cannot finish within the remaining time. Preserve all
          // merged relay candidates so equal-timestamp tie-breaks see every
          // revision before any cutoff.
          final remaining = _recentRelayRefreshTimeout - refreshTimer!.elapsed;
          read = await _nostrClient
              .readEvents(
                [filter],
                useCache: false,
                preserveAllPageEvents: true,
              )
              .timeout(remaining);
        }
        batchCount++;
        final events = read.events;
        var hasAuthRestrictedRelay = false;
        int? cappedFloor;
        for (final relay in read.relays) {
          if (relay.authRestricted) hasAuthRestrictedRelay = true;
          if (relay.capped && !relay.boundaryComplete) {
            cappedFloor = cappedFloor == null
                ? relay.oldestCreatedAt
                : max(cappedFloor, relay.oldestCreatedAt);
          }
        }
        if (read.hasCapEvidence || cappedFloor != null) sawCapEvidence = true;
        final batchComplete =
            read.isComplete &&
            read.answeredNetworkRelayCount > 0 &&
            read.unsentNetworkRelayCount == 0 &&
            read.cappedWithoutEvents.isEmpty &&
            !hasAuthRestrictedRelay;
        complete = batchComplete;
        if (events.isEmpty) {
          if (batchComplete && cappedFloor != null) {
            if (cursor != null && cappedFloor >= cursor) {
              nextBefore = cursor;
              hasRetryAnchor = true;
              nextBoundaryCount = alreadySeenAtBoundary;
              break;
            }
            cursor = cappedFloor;
            alreadySeenAtBoundary = 0;
            nextBefore = cappedFloor;
            continue;
          }
          if ((!batchComplete &&
                  (isContinuation || read.endedBy != QueryEnd.noRelay)) ||
              read.hasCapEvidence) {
            nextBefore = cursor;
            hasRetryAnchor = true;
            nextBoundaryCount = alreadySeenAtBoundary;
          }
          break;
        }

        // `preserveAllPageEvents` skips client-side limit slicing so ties at
        // the boundary stay intact, but combining multiple relays or a sparse
        // disk cache can yield > `requestLimit` rows or rows deeper than an
        // unconfirmed capped relay's floor. Restrict displayed rows and cursor
        // advancement to the covered window while recording revision evidence
        // across all returned events so below-floor ID aliases are preserved.
        var floor = cappedFloor;
        if (events.length > requestLimit) {
          final sortedByRevision = [...events]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final limitFloor = sortedByRevision[requestLimit - 1].createdAt;
          floor = floor == null ? limitFloor : max(floor, limitFloor);
        }
        final batchEvents = floor == null
            ? events
            : [
                for (final event in events)
                  if (event.createdAt >= floor) event,
              ];

        final newlyCoveredKeys = <String>{};
        var newRawEventCount = 0;
        for (final event in batchEvents) {
          final key = _eventFeedDedupKey(event);
          if (displayedKeys.add(key)) newlyCoveredKeys.add(key);
          if (seenRawEventIds.add(event.id.toLowerCase())) {
            newRawEventCount++;
          }
        }

        final batchObservedAt = _now();
        // Resolve the newest raw revision per addressable coordinate across
        // all returned events before applying visibility filters so an older
        // visible copy (including one matched only by ID) cannot survive a
        // newer hidden edit.
        final updatedKeys = <String>{};
        final canRecordExpirations = clearGeneration == _latestClearGeneration;
        for (final event in events) {
          if (canRecordExpirations) {
            _recordEventExpiration(event);
          }
          final lowerId = event.id.toLowerCase();
          final key = _eventFeedDedupKey(event);
          final dTag = _eventAddressableDTag(event);
          if (dTag != null) {
            seenDTagById[lowerId] = dTag;
            seenKeyById[lowerId] = key;
          }
          (observedIdsByKey[key] ??= <String>{}).add(lowerId);
          final existing = latestEventsByKey[key];
          if (existing == null ||
              event.createdAt > existing.createdAt ||
              (event.createdAt == existing.createdAt &&
                  lowerId.compareTo(existing.id.toLowerCase()) < 0)) {
            latestEventsByKey[key] = event;
            updatedKeys.add(key);
          }
        }
        // Parsed without the content preferences, which are applied once the
        // backend's proof verdict is attached: a copy filtered without it
        // would be recorded hidden and knock out the API's verified row.
        final candidates = <String, VideoEvent>{};
        for (final key in {...updatedKeys, ...newlyCoveredKeys}) {
          final event = latestEventsByKey[key]!;
          final lowerId = event.id.toLowerCase();
          final priorRev = priorRevisions[key] ?? priorRevisions[lowerId];
          final supersededByPrior =
              priorRev != null &&
              (event.createdAt < priorRev.createdAt ||
                  (event.createdAt == priorRev.createdAt &&
                      (lowerId.compareTo(priorRev.id) > 0 ||
                          (lowerId == priorRev.id &&
                              (!priorRev.visible ||
                                  priorDeliveredIds.contains(lowerId))))));
          final excludedByApi =
              excludedApiKeys.contains(lowerId) ||
              excludedApiKeys.contains(key);
          final parsed = supersededByPrior || excludedByApi
              ? null
              : _tryParseAndFilter(event, applyContentPreferences: false);
          if (parsed != null) {
            final known = knownVerdicts[lowerId];
            candidates[key] = known == null || parsed.proofSummary != null
                ? parsed
                : parsed.copyWith(proofSummary: known);
            continue;
          }
          revisionVisibleByKey[key] = false;
          visibleByKey.remove(key);
          observedAtById.remove(lowerId);
        }
        final unansweredIds = <String>{};
        final permittedById = {
          for (final video in await _withMissingVerdictsFiltered(
            candidates.values.toList(),
            hiddenReasons: hiddenReasons,
            statsTimeout: refreshTimer == null
                ? _statsFetchTimeout
                : _recentRelayRefreshTimeout - refreshTimer.elapsed,
            onUnanswered: (video) => unansweredIds.add(video.id),
          ))
            video.id: video,
        };
        for (final MapEntry(:key, value: parsed) in candidates.entries) {
          // Unanswered is not hidden: what was known of it stands.
          if (unansweredIds.contains(parsed.id)) {
            unansweredKeys.add(key);
            continue;
          }
          unansweredKeys.remove(key);
          final video = permittedById[parsed.id];
          final lowerId = parsed.id.toLowerCase();
          revisionVisibleByKey[key] = video != null;
          if (displayedKeys.contains(key) && video != null) {
            visibleByKey[key] = video;
            observedAtById[lowerId] = batchObservedAt;
          } else {
            visibleByKey.remove(key);
            observedAtById.remove(lowerId);
          }
        }
        pagesWithoutVisible = visibleByKey.length > visibleBefore
            ? 0
            : pagesWithoutVisible + 1;
        // Rows the backend could not be asked about are no evidence that a
        // page shows nothing: hold the cursor so a retry asks again.
        if (unansweredIds.isNotEmpty && visibleByKey.length == visibleBefore) {
          stoppedUnanswered = true;
          complete = false;
          nextBefore = cursor;
          hasRetryAnchor = true;
          nextBoundaryCount = alreadySeenAtBoundary;
          break;
        }

        if (!batchComplete) {
          // Network coverage was incomplete (e.g. deadline, dropped socket,
          // or disk-only read). Never advance past unconfirmed gaps; preserve
          // a retry anchor at the current boundary when more rows may exist.
          if (isContinuation ||
              read.endedBy != QueryEnd.noRelay ||
              events.length >= requestLimit ||
              read.hasCapEvidence) {
            nextBefore = cursor;
            hasRetryAnchor = true;
            nextBoundaryCount = alreadySeenAtBoundary + newRawEventCount;
          }
          break;
        }
        if (events.length < requestLimit &&
            !read.hasCapEvidence &&
            cappedFloor == null) {
          break;
        }

        final boundary = batchEvents.isEmpty
            ? cappedFloor!
            : batchEvents.map((event) => event.createdAt).reduce(min);
        if (cursor != null && boundary > cursor && newRawEventCount == 0) {
          break;
        }
        final boundaryConfirmed =
            read.confirmedExhaustive ||
            (read.relays.isNotEmpty &&
                read.relays.every(
                  (relay) =>
                      relay.boundaryComplete ||
                      relay.oldestCreatedAt < boundary,
                ));
        final distinctAtBoundary = {
          for (final event in batchEvents)
            if (event.createdAt == boundary) event.id.toLowerCase(),
        }.length;
        final overlapCount = cursor == boundary
            ? alreadySeenAtBoundary + newRawEventCount
            : distinctAtBoundary;
        if (!boundaryConfirmed &&
            cursor != null &&
            boundary >= cursor &&
            newRawEventCount == 0) {
          // A saturated unconfirmed boundary returned zero new events even
          // after widening: report a retryable stall instead of silently
          // skipping unread events in `boundary`.
          nextBefore = cursor;
          hasRetryAnchor = true;
          nextBoundaryCount = alreadySeenAtBoundary;
          break;
        }
        final nextCursor = boundaryConfirmed ? boundary - 1 : boundary;
        final nextOverlap = boundaryConfirmed ? 0 : overlapCount;
        cursor = nextCursor;
        alreadySeenAtBoundary = nextOverlap;
        nextBefore = nextCursor;
        nextBoundaryCount = nextOverlap;
        // Pages the filters hid entirely: hand back the cursor rather than
        // walk relay history. The refresh path has its own time budget.
        if (refreshTimer == null &&
            pagesWithoutVisible >= maxSeenOnlyFeedPages) {
          _logHiddenPageBudgetStop('New relay fallback');
          break;
        }
        // When a relay already hit its cap and supplied visible rows, return
        // this page anchored at the capped floor instead of immediately
        // issuing another round trip in the same call.
        if (cappedFloor != null && visibleByKey.isNotEmpty) break;
      } on Object catch (e) {
        if (refreshTimer == null) rethrow;
        Log.warning(
          'Recent relay refresh enrichment failed: $e',
          name: 'VideosRepository',
          category: LogCategory.video,
        );
        complete = false;
        break;
      }
    }
    complete =
        complete &&
        (!sawCapEvidence || visibleByKey.length >= limit) &&
        (refreshTimer == null ||
            refreshTimer.elapsed < _recentRelayRefreshTimeout);

    final recordedRevisions = <String, _RelayRevisionRecord>{};
    for (final entry in latestEventsByKey.entries) {
      if (unansweredKeys.contains(entry.key)) continue;
      final isCovered = displayedKeys.contains(entry.key);
      final isVisible = revisionVisibleByKey[entry.key] ?? false;
      // Only record revisions that were either covered by this page or hidden,
      // so a visible below-floor event belonging to a later page is neither
      // suppressed on page 2 nor used to drop an API row without replacement.
      if (!isCovered && isVisible) continue;
      final lowerId = entry.value.id.toLowerCase();
      final candidateRev = (
        createdAt: entry.value.createdAt,
        id: lowerId,
        visible: isCovered && isVisible,
      );
      final priorKeyRev = priorRevisions[entry.key];
      final rev =
          priorKeyRev != null &&
              !_isNewerRevisionRecord(candidateRev, priorKeyRev)
          ? priorKeyRev
          : candidateRev;
      for (final alias in {entry.key, ...observedIdsByKey[entry.key]!}) {
        final priorAlias = priorRevisions[alias];
        recordedRevisions[alias] =
            priorAlias != null && !_isNewerRevisionRecord(rev, priorAlias)
            ? priorAlias
            : rev;
      }
    }
    seenRelayRevisions?.addAll(recordedRevisions);

    // Raw batches are ordered by revision time, including edits to old posts.
    // Sort the complete returned page by original source publication time.
    final visible = visibleByKey.values.toList()
      ..sort(_compareLatestPublicationDesc);

    // The boundary advances past every raw event consumed, including filtered
    // revisions. Never derive it from VideoEvent.createdAt (publication time),
    // or discard a visible top-up tail now sitting behind that boundary.
    return (
      videos: visible,
      nextBefore: nextBefore,
      hasRetryAnchor: hasRetryAnchor,
      nextBoundaryCount: nextBoundaryCount,
      complete: complete,
      stoppedUnanswered: stoppedUnanswered,
      observedAtById: observedAtById,
      seenRevisions: recordedRevisions,
      seenKeyById: seenKeyById,
      seenDTagById: seenDTagById,
      batchCount: batchCount,
    );
  }

  /// Reads a ranked, independent Classics session with request-only context.
  ///
  /// Legacy archive cursors stay on their original source. Any failure of the
  /// first page falls back to the archive; a failed adaptive continuation is
  /// retried with its cursor instead of mixing unrelated pagination modes.
  ///
  /// Throws:
  /// - [FunnelcakeException] when [isCurrent] reports the request superseded,
  ///   or `classicRecommendationsAllowed` turns false during the read.
  /// - [FunnelcakeException] when an adaptive continuation fails.
  Future<HomeFeedResult> getClassicRecommendations({
    required ClassicRecommendationsRequest request,
    String? userPubkey,
    bool Function()? isCurrent,
  }) => _readClassicRecommendations(
    request: request,
    userPubkey: userPubkey,
    isCurrent: isCurrent,
    skipArchiveCache: true,
  );

  /// [skipArchiveCache] decides whether an archive fallback may reuse the
  /// archive's cached first page.
  Future<HomeFeedResult> _readClassicRecommendations({
    required ClassicRecommendationsRequest request,
    required String? userPubkey,
    required bool Function()? isCurrent,
    required bool skipArchiveCache,
  }) async {
    bool isAllowed() => _classicRecommendationsAllowed?.call() ?? true;

    void checkCurrent({bool checkAllowed = false}) {
      if ((isCurrent != null && !isCurrent()) ||
          (checkAllowed && !isAllowed())) {
        throw const FunnelcakeException('Classics request superseded');
      }
    }

    checkCurrent();
    if (_decodeClassicsOffsetCursor(request.cursor) != null) {
      return _getClassicArchiveVideos(
        limit: request.limit,
        cursor: request.cursor,
      );
    }
    final api = _funnelcakeApiClient;
    if (api == null || !api.isAvailable || !isAllowed()) {
      return _getClassicArchiveVideos(
        limit: request.limit,
        skipCache: skipArchiveCache,
      );
    }
    final hiddenReasons = <FeedHiddenReason>{};
    var pageRequest = request;
    final cursors = <String>{if (request.cursor != null) request.cursor!};
    final maxPages = _seenVideoLookup == null
        ? _classicsMaxPageFetches
        : maxSeenOnlyFeedPages;
    for (var page = 0; page < maxPages; page++) {
      checkCurrent(checkAllowed: true);
      late final RecommendationsResponse response;
      try {
        response = await api.getClassicRecommendations(
          request: pageRequest,
          userPubkey: userPubkey,
        );
      } on FunnelcakeException {
        checkCurrent(checkAllowed: true);
        if (request.cursor != null) rethrow;
        return _getClassicArchiveVideos(
          limit: request.limit,
          skipCache: skipArchiveCache,
        );
      }
      await _seenVideoLookup?.ensurePage(response.videos.map((v) => v.id));
      checkCurrent(checkAllowed: true);
      final videos = _withoutSeenVideos(
        _transformVideoStats(
              response.videos,
              sortByCreatedAt: false,
              hiddenReasons: hiddenReasons,
            )
            .where(
              (video) =>
                  video.isOriginalVine &&
                  (video.isVerifiedArchive ||
                      (response.source == 'popular' &&
                          video.isArchiveVerificationUnknown)),
            )
            .toList(),
      );
      final cursor = response.nextCursor;
      final hasMore = response.hasMore && cursor != null && cursors.add(cursor);
      final result = HomeFeedResult(
        videos: videos,
        paginationCursor: hasMore ? cursor : null,
        hasMore: hasMore,
        recommendationPageCount: page + 1,
        hiddenReasons: videos.isEmpty
            ? Set.unmodifiable(hiddenReasons)
            : const {},
      );
      if (videos.isNotEmpty || !hasMore || page == maxPages - 1) return result;
      pageRequest = request.withCursor(cursor);
    }
    return const HomeFeedResult(videos: [], hasMore: false);
  }

  /// Fetches a stable Classics browsing selection.
  ///
  /// The application opts into private recommendations with
  /// `classicRecommendationsEnabled`, and `classicRecommendationsAllowed`
  /// can keep an individual account on the archive path per read.
  /// `classicViewerPubkey` must respect consent.
  /// A refresh rotates the browsing seed; cursor pages retain server order.
  /// Older/disabled servers use the bounded, shuffled archive reader below.
  ///
  /// Throws [FunnelcakeException] when the viewer, the privacy context or the
  /// `classicRecommendationsAllowed` gate changes while the page is read, or
  /// when an adaptive continuation fails.
  ///
  /// [archiveOnly] keeps a caller's archive session on the archive even when
  /// the account becomes eligible for recommendations.
  Future<HomeFeedResult> getClassicVideos({
    int limit = _defaultLimit,
    String? cursor,
    bool skipCache = false,
    bool archiveOnly = false,
  }) async {
    if (archiveOnly ||
        !_classicRecommendationsEnabled ||
        !(_classicRecommendationsAllowed?.call() ?? true)) {
      return _getClassicArchiveVideos(
        limit: limit,
        cursor: cursor,
        skipCache: skipCache,
      );
    }
    final viewer = _classicViewerPubkey?.call();
    final contextKey = _classicContextKey?.call();
    bool isCurrent() =>
        (_classicRecommendationsAllowed?.call() ?? true) &&
        viewer == _classicViewerPubkey?.call() &&
        contextKey == _classicContextKey?.call();
    final contextChanged =
        _classicBrowsingViewerInitialized &&
        (viewer != _classicBrowsingViewer ||
            contextKey != _classicBrowsingContext);
    if ((cursor == null && skipCache) || contextChanged) {
      _classicBrowsingSeed = generateRecommendationSessionSeed();
    }
    _classicBrowsingViewerInitialized = true;
    _classicBrowsingViewer = viewer;
    _classicBrowsingContext = contextKey;
    final result = await _readClassicRecommendations(
      request: ClassicRecommendationsRequest(
        seed: _classicBrowsingSeed,
        limit: limit,
        cursor: contextChanged ? null : cursor,
      ),
      userPubkey: viewer,
      isCurrent: isCurrent,
      skipArchiveCache: skipCache,
    );
    if (!isCurrent()) {
      throw const FunnelcakeException('Classics viewer changed during request');
    }
    return result;
  }

  /// Fetches classic Vine archive videos: the Classics source when adaptive
  /// recommendations are off, and their fallback when the endpoint fails.
  ///
  /// Reads the same offset-paginated archive as the standalone Explore →
  /// Classics tab — not Explore → Popular's "Classic" toggle, which is
  /// server-ordered and therefore opens on the same videos in the same order
  /// every time. Each fetch that misses the cache starts at a random offset
  /// within [classicsMaxRandomStartOffset] and shuffles the page, so two
  /// sessions do not see the same opening run. The next offset rides in
  /// [HomeFeedResult.paginationCursor], so the home feed paginates this like
  /// the For You feed. Filtering can empty an archive page, so up to
  /// [_classicsMaxPageFetches] pages are read until the fetch holds
  /// [_classicsFillTarget] videos, rather than handing back a page a feed
  /// cannot paginate out of. It stops there instead of at a full [limit],
  /// because each further page is another sequential round trip. A topped-up
  /// page can exceed [limit]; the cursor advances past every page actually
  /// read, so trimming to [limit] would drop those videos rather than defer
  /// them.
  ///
  /// The in-memory cache keeps the *first* page stable for a short window, so
  /// quick mode switches resume on the same opening run without pinning a
  /// long-lived iOS process to the same classics for days. Later pages are
  /// re-drawn and re-shuffled on re-entry. Pull-to-refresh ([skipCache] `true`)
  /// draws a fresh slice, and a cold start begins from an empty cache. An
  /// empty page is never cached, so a slice that filters down to nothing is
  /// redrawn on the next entry rather than pinned for the session.
  ///
  /// Funnelcake-only: returns an empty result when no Funnelcake relay is
  /// connected (relays do not expose the server-side `platform` filter).
  Future<HomeFeedResult> _getClassicArchiveVideos({
    int limit = _defaultLimit,
    String? cursor,
    bool skipCache = false,
  }) async {
    final isFirstPage = cursor == null;
    if (!skipCache && isFirstPage) {
      final cached = _inMemoryFeedCache?.get(_classicsCacheKey);
      if (cached != null) {
        // Classics uses drop-filtering; cached page was already filtered &
        // shuffled, so re-apply it in case the seen set grew since caching.
        await _prepareSeenVideos(cached.videos);
        final filtered = _withoutSeenVideos(cached.videos);
        if (filtered.length == cached.videos.length) return cached;
        // Once every cached classic has been seen, draw a fresh slice below
        // rather than replay them. A short filtered page is returned as is;
        // pagination deep-fetches on the next page rather than blocking here.
        if (filtered.isNotEmpty) {
          return HomeFeedResult(
            videos: filtered..shuffle(_random),
            paginationCursor: cached.paginationCursor,
            hasMore: cached.hasMore,
          );
        }
      }
    }

    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return const HomeFeedResult(videos: [], hasMore: false);
    }

    var offset = _decodeClassicsOffsetCursor(cursor) ?? _classicsOffset(limit);

    final hiddenReasons = <FeedHiddenReason>{};
    final collected = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    var exhausted = false;
    var failed = false;
    // Deep-fetch budget: when filtering removes many videos we fetch deeper
    // to avoid short pages (heavy users have seen top 500). Variable page
    // sizes are fine for continuous feeds; we fetch until we hold the fill
    // target or we've tried enough pages. _classicsMaxPageFetches covers
    // transport filtering; seen filtering gets the shared seen-only budget.
    final maxFetches = _seenVideoLookup == null
        ? _classicsMaxPageFetches
        : maxSeenOnlyFeedPages;
    final fillTarget = _classicsFillTarget(limit);

    try {
      for (
        var fetch = 0;
        fetch < maxFetches && collected.length < fillTarget && !exhausted;
        fetch++
      ) {
        final stats = await _funnelcakeApiClient.getClassicVines(
          limit: limit,
          offset: offset,
        );

        await _seenVideoLookup?.ensurePage(stats.map((v) => v.id));
        final pageVideos = _filterPopularVideosForVariant(
          _transformVideoStats(
            stats,
            sortByCreatedAt: false,
            hiddenReasons: hiddenReasons,
          ),
          PopularVideosVariant.classic,
        );

        // Apply seen filtering per-page: drop recently-seen when lookup
        // available (inventory is unlimited, so dropping is safe).
        final filteredPage = _withoutSeenVideos(
          pageVideos.where((video) => video.countsAsArchiveVine).toList(),
        );

        // If filtering would drop an entire page but we have no filtered
        // results yet, don't let one leaderboard page trap us — we continue
        // fetching (the loop does). If filtering drops everything across
        // all pages, we will fall back to the unfiltered collected below.
        _appendUniqueVideos(
          collected,
          filteredPage,
          seenVideoKeys: seenVideoKeys,
        );

        exhausted = stats.isEmpty;
        offset += limit;
      }
    } on FunnelcakeException {
      failed = true;
    }

    // If filtering left us with nothing but upstream wasn't exhausted,
    // return empty with hasMore true so the feed can paginate to fresh
    // archive slices rather than showing nothing forever. If we did collect
    // something, shuffle as before (classic is leaderboard-sorted, shuffle
    // gives per-session variety).
    if (collected.isEmpty &&
        !exhausted &&
        !failed &&
        _seenVideoLookup != null) {
      // All fetched pages were recently seen and filtered — treat as not
      // exhausted and let caller fetch next cursor (which advances past the
      // filtered window). Return empty but paginatable.
      return HomeFeedResult(
        videos: const [],
        hiddenReasons: Set.unmodifiable(hiddenReasons),
        paginationCursor: _encodeClassicsOffsetCursor(offset),
        hasMore: true,
      );
    }

    // Hydrate bulk stats once on the surviving filtered videos rather than
    // once per fetched page before seen/archive filtering.
    final hydratedCollected = await _hydrateVideosWithBulkStats(
      collected,
      replaceInteractionCounts: true,
    );
    hydratedCollected.shuffle(_random);

    final hasMore = !exhausted && !failed;
    final result = HomeFeedResult(
      videos: hydratedCollected,
      hiddenReasons: !failed && hydratedCollected.isEmpty
          ? Set.unmodifiable(hiddenReasons)
          : const {},
      paginationCursor: hasMore ? _encodeClassicsOffsetCursor(offset) : null,
      hasMore: hasMore,
    );

    if (!failed && isFirstPage && collected.isNotEmpty) {
      _inMemoryFeedCache?.set(
        _classicsCacheKey,
        result,
        ttl: _classicsFirstPageCacheTtl,
      );
    }
    return result;
  }

  /// A random archive offset for a Classics session, aligned to [limit]-sized
  /// pages so successive cursors stay on page boundaries.
  int _classicsOffset(int limit) {
    final pageCount = (classicsMaxRandomStartOffset ~/ limit) + 1;
    return _random.nextInt(pageCount) * limit;
  }

  /// Fetches new divine videos from the popular leaderboard.
  ///
  /// This powers Explore → Popular. It uses Funnelcake's leaderboard endpoint
  /// with `exclude_platform=vine` so classic Vine archive imports do not occupy
  /// the default Popular surface while current divine creators try to go viral.
  /// Fetches a cursor-backed page from the v2 popular feed.
  ///
  /// This path is Funnelcake-only because relays do not expose the
  /// server-controlled `platform` / `exclude_platform` filters used by
  /// native/classic Popular.
  ///
  /// Throws [FunnelcakeNotConfiguredException] when the API is unavailable,
  /// and propagates [FunnelcakeException] on API failures so callers can
  /// distinguish a failed request from an empty feed.
  Future<PopularVideosPage> getPopularVideosPage({
    required PopularVideosVariant variant,
    int limit = _defaultLimit,
    int? until,
    String? cursor,
    bool skipCache = false,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) async {
    final preferenceCacheSuffix = _popularPreferenceCacheSuffix(
      preferredLanguages: preferredLanguages,
    );
    final cacheKey = 'popular:v2:${variant.name}$preferenceCacheSuffix';
    if (!skipCache && until == null && cursor == null) {
      final cached = _inMemoryFeedCache?.get(cacheKey);
      if (cached != null) {
        return PopularVideosPage(
          videos: cached.videos,
          hiddenReasons: cached.hiddenReasons,
          hasMore: cached.hasMore ?? (cached.videos.length >= limit),
          nextCursor:
              cached.paginationCursor ??
              (cached.nextCursor == null
                  ? null
                  : _encodePopularLegacyBeforeCursor(cached.nextCursor!)),
        );
      }
    }

    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final legacyBeforeCursor = _decodePopularLegacyBeforeCursor(cursor);
    var pageCursor = legacyBeforeCursor == null ? cursor : null;
    var before = legacyBeforeCursor ?? (cursor == null ? until : null);
    final hiddenReasons = <FeedHiddenReason>{};
    final visible = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    String? nextPageCursor;
    var pagesWithoutVisible = 0;

    while (visible.length < limit) {
      final response = await _funnelcakeApiClient.getV2PopularVideosPage(
        variant: variant,
        limit: limit,
        cursor: pageCursor,
        before: before,
        preferredLanguages: preferredLanguages,
        viewerCountry: viewerCountry,
      );
      final stats = response.videos;
      if (stats.isEmpty) {
        final page = PopularVideosPage(
          videos: visible,
          hiddenReasons: visible.isEmpty
              ? Set.unmodifiable(hiddenReasons)
              : const {},
          hasMore: false,
        );
        if (!skipCache && until == null && cursor == null) {
          _inMemoryFeedCache?.set(
            cacheKey,
            HomeFeedResult(
              videos: page.videos,
              hiddenReasons: page.hiddenReasons,
              paginationCursor: page.nextCursor,
              hasMore: page.hasMore,
            ),
          );
        }
        return page;
      }

      final pageVideos = _filterPopularVideosForVariant(
        await _hydrateVideosWithBulkStats(
          _transformVideoStats(
            stats,
            sortByCreatedAt: false,
            hiddenReasons: hiddenReasons,
          ),
          replaceInteractionCounts: true,
        ),
        variant,
      );
      final visibleBefore = visible.length;
      _appendUniqueVideos(visible, pageVideos, seenVideoKeys: seenVideoKeys);
      pagesWithoutVisible = visible.length > visibleBefore
          ? 0
          : pagesWithoutVisible + 1;

      final fallbackBefore = _cursorBeforeOldestStats(stats);
      final fallbackCursor = fallbackBefore == null
          ? null
          : _encodePopularLegacyBeforeCursor(fallbackBefore);
      nextPageCursor = response.nextCursor ?? fallbackCursor;
      final serverHasMore = response.hasMore;
      final sourceExhausted =
          serverHasMore == false ||
          (serverHasMore == null && stats.length < limit) ||
          nextPageCursor == null ||
          (pageCursor != null && nextPageCursor == pageCursor) ||
          (pageCursor == null &&
              before != null &&
              nextPageCursor == _encodePopularLegacyBeforeCursor(before)) ||
          // Pages the filters hid entirely, the content filter in
          // particular: stop rather than walk the whole ranking.
          (visible.isEmpty && pagesWithoutVisible >= maxSeenOnlyFeedPages);
      if (pagesWithoutVisible >= maxSeenOnlyFeedPages) {
        _logHiddenPageBudgetStop('Popular');
      }
      if (sourceExhausted) {
        final page = PopularVideosPage(
          videos: visible.take(limit).toList(),
          hiddenReasons: visible.isEmpty
              ? Set.unmodifiable(hiddenReasons)
              : const {},
          hasMore: false,
        );
        if (!skipCache && until == null && cursor == null) {
          _inMemoryFeedCache?.set(
            cacheKey,
            HomeFeedResult(
              videos: page.videos,
              hiddenReasons: page.hiddenReasons,
              paginationCursor: page.nextCursor,
              hasMore: page.hasMore,
            ),
          );
        }
        return page;
      }

      // Something to show: hand it over with the cursor to resume from.
      if (pagesWithoutVisible >= maxSeenOnlyFeedPages) break;
      pageCursor = response.nextCursor;
      before = response.nextCursor == null ? fallbackBefore : null;
    }

    final page = PopularVideosPage(
      videos: visible.take(limit).toList(),
      hasMore: true,
      nextCursor: nextPageCursor,
    );
    if (!skipCache && until == null && cursor == null) {
      _inMemoryFeedCache?.set(
        cacheKey,
        HomeFeedResult(
          videos: page.videos,
          paginationCursor: page.nextCursor,
          hasMore: page.hasMore,
        ),
      );
    }
    return page;
  }

  /// Fetches popular videos sorted by engagement score.
  ///
  /// This is the "Popular" feed mode - shows videos ranked by their
  /// engagement metrics (loops, likes, comments, reposts).
  ///
  /// Strategy:
  /// 1. If Funnelcake API is available, tries the REST API first (best
  ///    engagement data from ClickHouse)
  /// 2. Tries NIP-50 `sort:hot` server-side sorting (if relay supports)
  /// 3. Falls back to client-side sorting by engagement score if NIP-50
  ///    returns empty (relay doesn't support NIP-50)
  ///
  /// Parameters:
  /// - [limit]: Maximum number of videos to return (default 5)
  /// - [until]: Only return videos created before this Unix timestamp
  ///   (for pagination, used when [period] is null)
  /// - [offset]: Pagination offset for the leaderboard path (used when
  ///   [period] is non-null)
  /// - [period]: When set, switches to the funnelcake leaderboard endpoint
  ///   (time-windowed). Returns `[]` if funnelcake is unavailable or throws —
  ///   no NIP-50 fallback because relays do not expose time-window
  ///   leaderboards.
  /// - [fetchMultiplier]: How many more videos to fetch for client-side sorting
  ///   fallback (default 4x, so limit=5 fetches 20 videos to sort)
  ///
  /// Returns a list of [VideoEvent] sorted by engagement/popularity
  /// (highest first).
  /// Returns an empty list if no videos are found or on error.
  Future<List<VideoEvent>> getPopularVideos({
    int limit = _defaultLimit,
    int? until,
    int? offset,
    LeaderboardPeriod? period,
    PopularVideosVariant? variant,
    int fetchMultiplier = 4,
    bool skipCache = false,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) async {
    final preferenceCacheSuffix = _popularPreferenceCacheSuffix(
      preferredLanguages: preferredLanguages,
    );
    final cacheKey = variant != null
        ? 'popular:v2:${variant.name}$preferenceCacheSuffix'
        : period == null
        ? _popularCacheKey
        : 'popular:${period.wireValue}';

    // Return in-memory cached result when available (initial page only).
    if (!skipCache && until == null && offset == null) {
      final cached = _inMemoryFeedCache?.get(cacheKey);
      if (cached != null) return cached.videos;
    }

    // v2 platform-filtered popular feed path. Funnelcake-only: no relay
    // fallback because relays do not expose server-controlled platform fields.
    if (variant != null) {
      try {
        final page = await getPopularVideosPage(
          variant: variant,
          limit: limit,
          until: until,
          skipCache: skipCache,
          preferredLanguages: preferredLanguages,
          viewerCountry: viewerCountry,
        );
        return page.videos;
      } on FunnelcakeException {
        return const [];
      }
    }

    // Period-windowed leaderboard path. Funnelcake-only — no NIP-50 fallback,
    // because no relay exposes server-side time-window leaderboards yet.
    if (period != null) {
      if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
        return const [];
      }
      try {
        final stats = await _funnelcakeApiClient.getLeaderboardVideos(
          period: period,
          limit: limit,
          offset: offset,
        );
        final videos = await _hydrateVideosWithBulkStats(
          _transformVideoStats(stats, sortByCreatedAt: false),
          replaceInteractionCounts: true,
        );
        if (until == null && offset == null) {
          _inMemoryFeedCache?.set(cacheKey, HomeFeedResult(videos: videos));
        }
        return videos;
      } on FunnelcakeException {
        return const [];
      }
    }

    final page = await _legacyPopularPage(
      limit: limit,
      until: until,
      fetchMultiplier: fetchMultiplier,
      // Checked above.
      skipCache: true,
    );
    return page.videos;
  }

  /// A page of the legacy popular feed: Funnelcake's watching sort, else
  /// relay sorting.
  ///
  /// The page can be empty while more videos follow, when every video the
  /// source returned was left out here, for example by someone the viewer
  /// blocked. `sourceOldest` is the oldest event `created_at` among the
  /// videos the source returned, before any were left out, the clock the
  /// source pages by, so a walk can go on past such a page. It is null only
  /// when the source returned none.
  Future<({List<VideoEvent> videos, int? sourceOldest})> _legacyPopularPage({
    required int limit,
    required int? until,
    required bool skipCache,
    Set<FeedHiddenReason>? hiddenReasons,
    int fetchMultiplier = 4,
  }) async {
    if (!skipCache && until == null) {
      final cached = _inMemoryFeedCache?.get(_popularCacheKey);
      if (cached != null) {
        // Only a first page is cached, and the walk after it starts at the
        // catalog head, so this timestamp only says the page wasn't empty.
        return (
          videos: cached.videos,
          sourceOldest: _oldest(cached.videos.map((video) => video.createdAt)),
        );
      }
    }

    ({List<VideoEvent> videos, int? sourceOldest}) page(
      List<VideoEvent> videos,
      Iterable<int> sourceTimestamps,
    ) {
      // An empty page is not kept: it may be empty only because every video
      // on it was left out here, and a kept empty page reads as the end.
      if (until == null && videos.isNotEmpty) {
        _inMemoryFeedCache?.set(
          _popularCacheKey,
          HomeFeedResult(videos: videos),
        );
      }
      return (videos: videos, sourceOldest: _oldest(sourceTimestamps));
    }

    // 1. Try Funnelcake API first (best engagement data).
    // Popular tab uses sort=watching (24h CDN view count, no age decay):
    // surfaces what people are looking at right now, including classic
    // Vines getting current attention — not all-time loop count or
    // trending engagement score.
    if (_funnelcakeApiClient != null && _funnelcakeApiClient.isAvailable) {
      try {
        final videoStats = await _funnelcakeApiClient.getWatchingVideos(
          limit: limit,
          before: until,
        );

        // Preserve API order.
        return page(
          _transformVideoStats(
            videoStats,
            sortByCreatedAt: false,
            hiddenReasons: hiddenReasons,
          ),
          // The event's created_at, which Funnelcake's `before` compares, not
          // the publish date: a classic Vine's is years older.
          videoStats.map(
            (stats) => stats.createdAt.millisecondsSinceEpoch ~/ 1000,
          ),
        );
      } on FunnelcakeException {
        // Fall through to NIP-50
      }
    }

    // 2. Try NIP-50 server-side sorting
    final nip50Filter = Filter(
      kinds: [_videoKind],
      limit: limit,
      until: until,
      search: 'sort:hot', // NIP-50 sort by engagement
    );

    final nip50Events = await _nostrClient.queryEvents(
      [nip50Filter],
      useCache: false, // Relay ordering is source of truth
    );

    if (nip50Events.isNotEmpty) {
      // NIP-50 worked - relay returned sorted results
      // Preserve relay order (don't re-sort by createdAt)
      return page(
        _transformAndFilter(nip50Events, sortByCreatedAt: false),
        nip50Events.map((event) => event.createdAt),
      );
    }

    // 3. Fallback: relay doesn't support NIP-50, use client-side sorting
    // Fetch more videos than needed so we have a good pool to sort from
    final fetchLimit = limit * fetchMultiplier;

    final fallbackFilter = Filter(
      kinds: [_videoKind],
      limit: fetchLimit,
      until: until,
    );

    final events = await _nostrClient.queryEvents([fallbackFilter]);

    final videos = _transformAndFilter(events)
      // Sort by engagement score (uses VideoEvent's built-in comparator)
      ..sort(VideoEvent.compareByEngagementScore);

    // Return only the requested limit
    return page(
      videos.take(limit).toList(),
      events.map((event) => event.createdAt),
    );
  }

  /// The earliest of [timestamps], or null when there are none.
  static int? _oldest(Iterable<int> timestamps) =>
      timestamps.isEmpty ? null : timestamps.reduce(min);

  /// Fetches videos by their event IDs.
  ///
  /// This is used for fetching videos that a user has liked (Kind 7 reactions
  /// reference videos by their event ID).
  ///
  /// Implements cache-first lookup:
  /// 1. Check local storage for cached events
  /// 2. Query relays for missing events
  /// 3. Optionally save fetched events to cache
  ///
  /// Parameters:
  /// - [eventIds]: List of event IDs to fetch
  /// - [cacheResults]: If true, saves fetched events to local storage.
  ///   Defaults to false to avoid cache bloat from pagination.
  ///   Set to true for first-page loads that should be cached. A save that
  ///   fails is logged and does not fail the fetch.
  ///
  /// Returns a list of [VideoEvent] in the same order as [eventIds].
  /// Videos that couldn't be found or failed to parse are omitted.
  ///
  /// When a Funnelcake API client is configured and available, results are
  /// merged with that client's bulk video stats endpoint so relay-sourced rows
  /// (e.g. profile Liked / Saved tabs) get loop and engagement totals like the
  /// home feed — unless [hydrateBulkStats] is false. Hydrated videos are
  /// content-filtered after the backend's proof verdict is attached, so the
  /// "verified only" preference can accept a relay copy.
  ///
  /// With [hydrateBulkStats] `false` no request is made, and the content
  /// filters judge each video without a verdict.
  ///
  /// [includeFeedShape] defaults to true for feeds. Direct opens opt out.
  Future<List<VideoEvent>> getVideosByIds(
    List<String> eventIds, {
    bool cacheResults = false,
    bool hydrateBulkStats = true,
    bool includeFeedShape = true,
  }) => _getVideosByIds(
    eventIds,
    cacheResults: cacheResults,
    hydrateBulkStats: hydrateBulkStats,
    includeFeedShape: includeFeedShape,
  );

  Future<List<VideoEvent>> _getVideosByIds(
    List<String> eventIds, {
    required bool includeFeedShape,
    bool cacheResults = false,
    bool hydrateBulkStats = true,
    bool replaceInteractionCounts = false,
    bool permissive = false,
    bool acceptArchiveClaims = false,
    Duration? statsTimeout,
    void Function(String videoId)? onContentFiltered,
  }) async {
    if (eventIds.isEmpty) return [];

    // Build a map for results
    final eventMap = <String, Event>{};

    // 1. Check cache first (if available)
    if (_localStorage != null) {
      final cachedEvents = await _localStorage.getEventsByIds(eventIds);
      for (final event in cachedEvents) {
        eventMap[event.id] = event;
      }
    }

    // 2. Find missing IDs and query relay
    final missingIds = eventIds
        .where((id) => !eventMap.containsKey(id))
        .toList();

    if (missingIds.isNotEmpty) {
      final filter = Filter(
        ids: missingIds,
        kinds: permissive
            ? NIP71VideoKinds.getAllAcceptableVideoKinds()
            : NIP71VideoKinds.getAllVideoKinds(),
      );

      final relayEvents = await _nostrClient.queryEvents([filter]);

      for (final event in relayEvents) {
        eventMap[event.id] = event;
      }

      // 3. Optionally save fetched events to cache
      if (cacheResults) await _cacheFetchedEvents(relayEvents);
    }

    void reportFiltered(VideoEvent video) => onContentFiltered?.call(video.id);

    // Transform and filter, preserving input order
    final videos = <VideoEvent>[];
    for (final id in eventIds) {
      final event = eventMap[id];
      if (event == null) continue;

      final video = _tryParseAndFilter(
        event,
        permissive: permissive,
        includeFeedShape: includeFeedShape,
        acceptArchiveClaims: acceptArchiveClaims,
        // Hydrated videos are filtered once their proof verdict is known.
        applyContentPreferences: !hydrateBulkStats,
        onContentFiltered: reportFiltered,
      );
      if (video != null) videos.add(video);
    }

    if (!hydrateBulkStats) {
      return videos;
    }
    return _withVerdictsFiltered(
      videos,
      includeFeedShape: includeFeedShape,
      replaceInteractionCounts: replaceInteractionCounts,
      statsTimeout: statsTimeout,
      onContentFiltered: reportFiltered,
    );
  }

  /// Number of addresses asked for in one relay query.
  static const int _addressableIdBatchSize = 50;

  /// Fetches videos by their addressable IDs.
  ///
  /// Addressable IDs follow the format: `kind:pubkey:d-tag`
  /// This is used for fetching videos that a user has reposted (Kind 16
  /// generic reposts reference addressable events via the 'a' tag).
  ///
  /// Strategy:
  /// 1. First tries Nostr relays via NostrClient
  /// 2. For videos not found on relays, tries Funnelcake REST API fallback
  ///    (if configured) - useful for videos from Explore that may not be
  ///    on the app's configured relays
  /// 3. Optionally saves fetched events to local storage
  ///
  /// Parameters:
  /// - [addressableIds]: List of addressable IDs in `kind:pubkey:d-tag` format
  /// - [cacheResults]: If true, saves fetched events to local storage.
  ///   Defaults to false to avoid cache bloat from pagination.
  ///   Set to true for first-page loads that should be cached. A save that
  ///   fails is logged and does not fail the fetch.
  ///
  /// [includeFeedShape] defaults to true. Profile pins opt out of feed shape
  /// filtering while retaining the other visibility policies.
  ///
  /// Returns a list of [VideoEvent] in the same order as [addressableIds].
  /// Videos that couldn't be found or failed to parse are omitted.
  ///
  /// When a Funnelcake API client is configured and available, results are
  /// merged with that client's bulk video stats endpoint (same as
  /// [getVideosByIds]) so repost tabs and other addressable lookups show
  /// accurate loop counts.
  ///
  /// [onUnanswered] receives each video left out only because the backend
  /// could not be asked for the proof verdict the content preferences need:
  /// it is not known to be hidden.
  Future<List<VideoEvent>> getVideosByAddressableIds(
    List<String> addressableIds, {
    bool cacheResults = false,
    bool includeFeedShape = true,
    void Function(VideoEvent video)? onUnanswered,
  }) async {
    final addresses = _videoAddresses(addressableIds);
    if (addresses.isEmpty) return [];

    final results = await Future.wait([
      for (final filter in _addressFilters(addresses))
        _nostrClient.queryEvents([filter]),
    ]);
    return _videosAtAddressableIds(
      addressableIds,
      results.expand((e) => e).toList(),
      cacheResults: cacheResults,
      includeFeedShape: includeFeedShape,
      onUnanswered: onUnanswered,
    );
  }

  /// The videos at [addressableIds], found the way
  /// [getVideosByAddressableIds] finds them, and whether every relay answered
  /// in full.
  ///
  /// Only while `complete` is true does a video missing from `videos` mean
  /// that the relays hold none this viewer may see; the Funnelcake fallback
  /// can fill a gap but its miss proves nothing either way. A relay that ran
  /// out of time, closed the read, dropped, could not take the request, or
  /// showed evidence it capped its answer may still hold it, and so may every
  /// relay when only the cache answered: a profile pin missing
  /// from an incomplete answer is not gone, only not found yet. Neither is
  /// one hidden only because its proof verdict could not be fetched.
  /// [cacheResults] and [includeFeedShape] work as for
  /// [getVideosByAddressableIds].
  Future<({List<VideoEvent> videos, bool complete})>
  resolveVideosByAddressableIds(
    List<String> addressableIds, {
    bool cacheResults = false,
    bool includeFeedShape = true,
  }) async {
    final addresses = _videoAddresses(addressableIds);
    if (addresses.isEmpty) return (videos: <VideoEvent>[], complete: true);

    final reads = await Future.wait([
      for (final filter in _addressFilters(addresses))
        _nostrClient.readEvents([filter]),
    ]);
    var unanswered = false;
    final videos = await _videosAtAddressableIds(
      addressableIds,
      [for (final read in reads) ...read.events],
      cacheResults: cacheResults,
      includeFeedShape: includeFeedShape,
      onUnanswered: (_) => unanswered = true,
    );
    // A finished read can still be the cache answering alone, skip a relay
    // that could not take the request, or follow a hint that a relay held
    // more than it sent. A video whose proof verdict could not be fetched
    // may be one the viewer is allowed to see.
    return (
      videos: videos,
      complete:
          !unanswered &&
          reads.every(
            (read) =>
                read.isComplete &&
                read.answeredNetworkRelayCount > 0 &&
                read.unsentNetworkRelayCount == 0 &&
                !read.hasCapEvidence,
          ),
    );
  }

  /// The visible videos among [events] at [addressableIds], in that order,
  /// with the ones no relay copy shows asked of Funnelcake.
  ///
  /// The relay copies are judged first, with their proof verdicts attached,
  /// so one the viewer's settings hide does not keep Funnelcake from
  /// answering. Its row can carry what a relay copy cannot, such as an
  /// archived Vine's mark; it is taken only for the same revision or a newer
  /// one. [onUnanswered] receives a relay copy whose verdict
  /// could not be fetched only when Funnelcake did not answer for it either.
  Future<List<VideoEvent>> _videosAtAddressableIds(
    List<String> addressableIds,
    List<Event> events, {
    required bool cacheResults,
    required bool includeFeedShape,
    void Function(VideoEvent video)? onUnanswered,
  }) async {
    // Optionally save fetched events to cache
    if (cacheResults) await _cacheFetchedEvents(events);

    final requested = addressableIds.toSet();
    final fromRelays = _latestVisibleVideosByAddress(
      events,
      includeFeedShape: includeFeedShape,
      applyContentPreferences: false,
    )..removeWhere((address, _) => !requested.contains(address));
    final unanswered = <String>{};
    final answers = <String, ProofVerificationSummary>{};
    final foundVideos = _keptByAddress(
      fromRelays,
      await _withVerdictsFiltered(
        fromRelays.values.toList(),
        includeFeedShape: includeFeedShape,
        onContentFiltered: (video) {
          if (video.proofSummary case final answer?) answers[video.id] = answer;
        },
        onUnanswered: (video) => unanswered.add(video.id),
      ),
    );

    // Find which IDs no relay copy shows
    final missingIds = addressableIds
        .where((id) => !foundVideos.containsKey(id))
        .toList();

    // Try Funnelcake API fallback for missing videos
    final fromApi = <String, VideoEvent>{};
    if (missingIds.isNotEmpty &&
        _funnelcakeApiClient != null &&
        _funnelcakeApiClient.isAvailable) {
      await _fetchMissingVideosFromFunnelcake(
        missingIds,
        fromApi,
        includeFeedShape: includeFeedShape,
      );
      // A relay revision hidden here outranks an older one Funnelcake holds.
      fromApi.removeWhere((address, video) {
        final relayCopy = fromRelays[address];
        return relayCopy != null &&
            relayCopy.id != video.id &&
            !isNewerVideoRevision(video, relayCopy);
      });
      // The answer that hid a relay copy still counts for its API row, even
      // when asking about the row again fails.
      for (final MapEntry(:key, value: video) in fromApi.entries.toList()) {
        final answer = laterProofSummary(video.proofSummary, answers[video.id]);
        if (identical(answer, video.proofSummary)) continue;
        final shown = _shownBySettings(
          video.copyWith(proofSummary: answer),
          includeFeedShape: includeFeedShape,
        );
        if (shown == null) {
          fromApi.remove(key);
        } else {
          fromApi[key] = shown;
        }
      }
      foundVideos.addAll(
        _keptByAddress(
          fromApi,
          await _hydrateVideosWithBulkStats(fromApi.values.toSet().toList()),
        ),
      );
    }
    for (final MapEntry(:key, :value) in fromRelays.entries) {
      if (unanswered.contains(value.id) && !foundVideos.containsKey(key)) {
        onUnanswered?.call(value);
      }
    }

    return [
      for (final addressableId in addressableIds) ?foundVideos[addressableId],
    ];
  }

  /// The entries of [byAddress] whose video is among [kept], each replaced by
  /// its copy there.
  static Map<String, VideoEvent> _keptByAddress(
    Map<String, VideoEvent> byAddress,
    List<VideoEvent> kept,
  ) {
    final keptById = {for (final video in kept) video.id: video};
    return {
      for (final MapEntry(:key, :value) in byAddress.entries)
        key: ?keptById[value.id],
    };
  }

  /// Saves [events] fetched from relays to local storage, best effort.
  ///
  /// The cache only speeds up a later read, so a write the device cannot make
  /// must not fail a fetch that already has its videos. On a full iOS disk
  /// SQLite cannot even create its journal and reports `unable to open
  /// database file`. An [Error] is a defect, not a storage condition, and
  /// still propagates.
  Future<void> _cacheFetchedEvents(List<Event> events) async {
    final localStorage = _localStorage;
    if (localStorage == null || events.isEmpty) return;
    try {
      await localStorage.saveEventsBatch(events);
    } on Exception catch (e) {
      // First line only: a SqliteException goes on to quote the statement
      // with every bound parameter, which is the event itself.
      Log.warning(
        'Could not cache ${events.length} fetched video event(s): '
        '${'$e'.split('\n').first}',
        name: 'VideosRepository',
        category: LogCategory.video,
      );
    }
  }

  /// [events] as the videos this viewer may see, leaving out each one that
  /// is no video or that this viewer's blocks, deletions or content filters
  /// leave out: the rules [getVideosFromRelaysByAddressableIds] applies to
  /// what the relays return, for video events another source handed over.
  /// [includeFeedShape] and [onUnanswered] work as for
  /// [getVideosByAddressableIds].
  Future<List<VideoEvent>> visibleVideosFromEvents(
    List<Event> events, {
    bool includeFeedShape = true,
    void Function(VideoEvent video)? onUnanswered,
  }) => _withMissingVerdictsFiltered(
    [
      for (final event in events)
        ?_tryParseAndFilter(
          event,
          permissive: true,
          includeFeedShape: includeFeedShape,
          applyContentPreferences: false,
        ),
    ],
    includeFeedShape: includeFeedShape,
    onUnanswered: onUnanswered,
  );

  /// The videos at [addressableIds] as the relays alone hold them, in that
  /// order, and whether every relay answered in full.
  ///
  /// For a caller that needs only what each event carries, such as its
  /// thumbnail, and would rather have it fast: the Funnelcake fallback and
  /// the bulk-stats merge of [getVideosByAddressableIds] each add a round
  /// trip after the relays answer, the fallback one per author.
  ///
  /// Only while `complete` is true does a video missing from `videos` mean
  /// the relays hold none this viewer may see, deleted or filtered out. A
  /// relay that ran out of time, closed the read or never answered may still
  /// hold one. [includeFeedShape] works as for [getVideosByAddressableIds].
  /// The backend is asked only about the proof of a video the content
  /// preferences would hide for want of a verdict. [onUnanswered] works as
  /// for [getVideosByAddressableIds]; `complete` describes the relays alone,
  /// so a video it receives is missing from `videos` without being gone.
  Future<({List<VideoEvent> videos, bool complete})>
  getVideosFromRelaysByAddressableIds(
    List<String> addressableIds, {
    bool includeFeedShape = true,
    void Function(VideoEvent video)? onUnanswered,
  }) => _getVideosFromRelaysByAddressableIds(
    addressableIds,
    includeFeedShape: includeFeedShape,
    askForMissingVerdicts: true,
    onUnanswered: onUnanswered,
  );

  /// With [askForMissingVerdicts] false, which a private list's read passes so
  /// its contents stay off the backend, the preferences judge each video as
  /// the relays hold it.
  Future<({List<VideoEvent> videos, bool complete})>
  _getVideosFromRelaysByAddressableIds(
    List<String> addressableIds, {
    required bool includeFeedShape,
    bool acceptArchiveClaims = false,
    bool askForMissingVerdicts = false,
    void Function(VideoEvent video)? onUnanswered,
  }) async {
    final addresses = _videoAddresses(addressableIds);
    if (addresses.isEmpty) return (videos: <VideoEvent>[], complete: true);

    final reads = await Future.wait([
      for (final filter in _addressFilters(addresses))
        _nostrClient.readEvents([filter]),
    ]);
    final foundVideos = _latestVisibleVideosByAddress(
      reads.expand((read) => read.events),
      includeFeedShape: includeFeedShape,
      acceptArchiveClaims: acceptArchiveClaims,
      applyContentPreferences: !askForMissingVerdicts,
    );
    final videos = [
      for (final addressableId in addressableIds) ?foundVideos[addressableId],
    ];
    return (
      videos: askForMissingVerdicts
          ? await _withMissingVerdictsFiltered(
              videos,
              includeFeedShape: includeFeedShape,
              onUnanswered: onUnanswered,
            )
          : videos,
      complete: reads.every((read) => read.isComplete),
    );
  }

  /// The revision of the video [addressableId] (`kind:pubkey:d-tag`) that
  /// Divine's REST API returns, or the newest a relay returns when the API
  /// has none as new as [notOlderThan], for a caller about to replace it. A
  /// Funnelcake answer that is not older than [notOlderThan], the revision
  /// the caller opened, or any answer when it is null, is returned without
  /// asking any relay, so a newer revision it has not indexed, or never
  /// stored, is not seen.
  ///
  /// Asks Funnelcake first, since it answers faster than the relays, and
  /// waits at most [_latestRevisionFunnelcakeTimeout] for it. Its d-tag
  /// lookup is not scoped by author, so its event counts only when it is at
  /// the exact address and validly signed. Without such an answer, when the
  /// request fails or times out, or when its revision predates
  /// [notOlderThan], it reads the relays without the local cache and takes
  /// the newest valid revision any of them returned, or Funnelcake's older
  /// one when none is newer. A slow or silent relay does not block the
  /// answer: the relay read is a fallback, not a gate that needs every relay.
  /// [LatestVideoRevisionAbsent] means no relay returned a revision and
  /// either that read completed or Funnelcake answered that it holds none,
  /// which is also how it reports a deleted video;
  /// [LatestVideoRevisionUnknown] means neither held.
  ///
  /// Throws [ArgumentError] when [addressableId] is not a Kind 34235 or
  /// 34236 address.
  Future<LatestVideoRevision> fetchLatestVideoRevision(
    String addressableId, {
    VideoRevisionFloor? notOlderThan,
  }) async {
    final address = AId.fromString(addressableId);
    if (address == null ||
        !NIP71VideoKinds.isAddressableVideoKind(address.kind)) {
      throw ArgumentError.value(
        addressableId,
        'addressableId',
        'is not a video address',
      );
    }
    final (:revision, :saysMissing) = await _latestVideoRevisionFromFunnelcake(
      address,
    );
    if (revision != null) {
      if (notOlderThan == null || !_predates(revision, notOlderThan)) {
        Log.info(
          'Newest revision of ${address.toAString()} from Funnelcake: '
          '${revision.id}',
          name: 'VideosRepository',
          category: LogCategory.video,
        );
        return LatestVideoRevisionFound(revision);
      }
      Log.info(
        'Funnelcake answered ${address.toAString()} with ${revision.id}, '
        'which predates ${notOlderThan.id}; asking the relays',
        name: 'VideosRepository',
        category: LogCategory.video,
      );
    }

    final read = await _nostrClient.readEvents([
      Filter(
        kinds: [address.kind],
        authors: [address.pubkey],
        d: [address.dTag],
      ),
    ], useCache: false);
    // A Funnelcake revision older than the floor still competes, so a live
    // video never reads as absent, which callers treat as a deletion.
    var newest = revision;
    var relayRevisions = 0;
    for (final event in read.events) {
      if (!_isSignedRevisionAt(event, address)) continue;
      relayRevisions++;
      if (newest == null ||
          event.createdAt > newest.createdAt ||
          (event.createdAt == newest.createdAt &&
              event.id.compareTo(newest.id) < 0)) {
        newest = event;
      }
    }
    if (newest != null) {
      Log.info(
        identical(newest, revision)
            ? 'Newest revision of ${address.toAString()} is still '
                  "Funnelcake's ${newest.id}: no relay returned a newer one "
                  '(relay revisions: $relayRevisions, read '
                  '${read.endedBy.name})'
            : 'Newest revision of ${address.toAString()} from the relays: '
                  '${newest.id} (read ${read.endedBy.name})',
        name: 'VideosRepository',
        category: LogCategory.video,
      );
      return LatestVideoRevisionFound(newest);
    }
    // Funnelcake's lookup hides deleted videos, so its 404 is how a deletion
    // reads. With no relay revision either, a held copy must not be built on
    // just because one relay did not finish: that would bring it back.
    final absent = read.isComplete || saysMissing;
    Log.info(
      'No revision of ${address.toAString()} was read, so it is '
      '${absent ? 'absent' : 'unknown'}: Funnelcake '
      '${saysMissing ? 'answered that it holds none' : 'gave none'}, and '
      'the relay read ended by ${read.endedBy.name}',
      name: 'VideosRepository',
      category: LogCategory.video,
    );
    return absent
        ? const LatestVideoRevisionAbsent()
        : const LatestVideoRevisionUnknown();
  }

  /// The revision of the video [addressableId] (`kind:pubkey:d-tag`) that the
  /// relay at [relayUrl] serves. No other relay is asked, and it need not be
  /// one the user has configured.
  ///
  /// Divine's relay serves a new post minutes before the REST API knows it, so
  /// this tells whether a post went out whose confirmation got lost.
  /// [LatestVideoRevisionAbsent] means the relay answered that it has none;
  /// [LatestVideoRevisionUnknown] means it did not finish an answer.
  ///
  /// Throws [ArgumentError] when [addressableId] is not a Kind 34235 or
  /// 34236 address.
  Future<LatestVideoRevision> fetchVideoRevisionFromRelay(
    String addressableId, {
    required String relayUrl,
  }) async {
    final address = AId.fromString(addressableId);
    if (address == null ||
        !NIP71VideoKinds.isAddressableVideoKind(address.kind)) {
      throw ArgumentError.value(
        addressableId,
        'addressableId',
        'is not a video address',
      );
    }
    final read = await _nostrClient.readEvents(
      [
        Filter(
          kinds: [address.kind],
          authors: [address.pubkey],
          d: [address.dTag],
        ),
      ],
      tempRelays: [relayUrl],
      relayTypes: const [RelayType.temp],
      useCache: false,
      requireAllRelaysSettled: true,
    );
    final revisions =
        read.events
            .where((event) => _isSignedRevisionAt(event, address))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (revisions.isNotEmpty) return LatestVideoRevisionFound(revisions.first);
    return read.isComplete && read.answeredNetworkRelayCount > 0
        ? const LatestVideoRevisionAbsent()
        : const LatestVideoRevisionUnknown();
  }

  /// What Funnelcake answers at [address]: its signed `revision` there, or
  /// `saysMissing` when it answered that it holds none (a 404). Neither when
  /// it is not configured, fails, does not answer within
  /// [_latestRevisionFunnelcakeTimeout], or returns an event that is not a
  /// signed revision at exactly [address].
  Future<({Event? revision, bool saysMissing})>
  _latestVideoRevisionFromFunnelcake(AId address) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      return (revision: null, saysMissing: false);
    }
    try {
      final event = await client
          .getVideoEvent(address.dTag)
          .timeout(_latestRevisionFunnelcakeTimeout);
      if (event == null) return (revision: null, saysMissing: true);
      if (_isSignedRevisionAt(event, address)) {
        return (revision: event, saysMissing: false);
      }
      // The d-tag lookup is not scoped by author, so another author's video
      // is expected; a revision at this address that fails the id or
      // signature check points at Funnelcake itself.
      final atAddress =
          event.kind == address.kind &&
          event.pubkey == address.pubkey &&
          event.dTagValue == address.dTag;
      final message =
          'Funnelcake answered ${address.toAString()} with ${event.id} by '
          '${pubkeyForLogs(event.pubkey)}, which is not a signed revision '
          'there; asking the relays';
      if (atAddress) {
        Log.warning(
          message,
          name: 'VideosRepository',
          category: LogCategory.video,
        );
      } else {
        Log.info(
          message,
          name: 'VideosRepository',
          category: LogCategory.video,
        );
      }
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Funnelcake could not answer the newest revision of '
        '${address.toAString()}; asking the relays',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
    return (revision: null, saysMissing: false);
  }

  /// Whether [event] is older than [floor] under NIP-01 ordering: an earlier
  /// `created_at`, or the same one and a higher id.
  static bool _predates(Event event, VideoRevisionFloor floor) =>
      event.createdAt < floor.createdAt ||
      (event.createdAt == floor.createdAt && event.id.compareTo(floor.id) > 0);

  /// Whether [event] is a revision at exactly [address] with a valid id and
  /// a signature by its author, as `NostrClient.readCurrentVersion` counts
  /// one. A d-tag lookup can match another author's video, and a relay
  /// admits an event whose any `d` tag matches.
  static bool _isSignedRevisionAt(Event event, AId address) =>
      event.kind == address.kind &&
      event.pubkey == address.pubkey &&
      event.dTagValue == address.dTag &&
      event.isValid &&
      (event.hasVerifiedSignature || event.isSigned);

  /// The video addresses among [addressableIds], in their order: Kind 34236
  /// and the Kind 34235 addressable normal videos other clients publish.
  static List<AId> _videoAddresses(List<String> addressableIds) => [
    for (final addressableId in addressableIds)
      if (AId.fromString(addressableId) case final parsed?
          when NIP71VideoKinds.isAddressableVideoKind(parsed.kind))
        parsed,
  ];

  /// The relay filters asking for [addresses]: one per batch, listing every
  /// author and d-tag in it, rather than a filter per address.
  ///
  /// relay.divine.video caps a REQ at ten filters, and answered 48 addresses
  /// as five ten-filter REQs in about 4 s against 0.3-0.6 s as one combined
  /// filter. The combined filter also matches an author's video under another
  /// address's d-tag; [_latestVisibleVideosByAddress] keys by the exact
  /// address, so a caller looking up what it asked for drops those. No limit:
  /// a relay may apply one limit to the whole filter, and each address has
  /// one latest revision.
  static Iterable<Filter> _addressFilters(List<AId> addresses) sync* {
    for (var i = 0; i < addresses.length; i += _addressableIdBatchSize) {
      final batch = addresses.skip(i).take(_addressableIdBatchSize);
      yield Filter(
        kinds: {for (final a in batch) a.kind}.toList(),
        authors: {for (final a in batch) a.pubkey}.toList(),
        d: {for (final a in batch) a.dTag}.toList(),
      );
    }
  }

  /// The latest revision at each address among [events], as the video this
  /// viewer may see, keyed by `kind:pubkey:d-tag`. An address whose latest
  /// revision is filtered out is absent; with [applyContentPreferences] false
  /// the caller applies the content preferences.
  Map<String, VideoEvent> _latestVisibleVideosByAddress(
    Iterable<Event> events, {
    required bool includeFeedShape,
    bool acceptArchiveClaims = false,
    bool applyContentPreferences = true,
  }) {
    // Relays can disagree about the latest revision. Choose by the signed
    // timestamp (then lowest event ID per NIP-01), before parsing/filtering so
    // an older eligible revision cannot replace a newer filtered revision.
    final latestEvents = <String, Event>{};
    for (final event in events) {
      final dTag = event.dTagValue;
      if (dTag.isEmpty) continue;
      final address = '${event.kind}:${event.pubkey}:$dTag';
      final previous = latestEvents[address];
      if (previous == null ||
          event.createdAt > previous.createdAt ||
          (event.createdAt == previous.createdAt &&
              event.id.compareTo(previous.id) < 0)) {
        latestEvents[address] = event;
      }
    }
    final foundVideos = <String, VideoEvent>{};
    for (final entry in latestEvents.entries) {
      // Permissive so a Kind 34235 address the caller asked for is answered.
      final video = _tryParseAndFilter(
        entry.value,
        permissive: true,
        includeFeedShape: includeFeedShape,
        acceptArchiveClaims: acceptArchiveClaims,
        applyContentPreferences: applyContentPreferences,
      );
      if (video != null) foundVideos[entry.key] = video;
    }
    return foundVideos;
  }

  /// Fetches missing videos from Funnelcake API and adds them to [foundVideos].
  ///
  /// Groups missing IDs by author pubkey to batch API requests.
  Future<void> _fetchMissingVideosFromFunnelcake(
    List<String> missingIds,
    Map<String, VideoEvent> foundVideos, {
    required bool includeFeedShape,
  }) async {
    final requestedIds = missingIds.toSet();
    // Answers to the 34236 key Divine stored a Kind 34235 video under
    // (#10776), applied last so a real Kind 34236 video keeps that key.
    final legacyAnswers = <String, VideoEvent>{};
    // Group missing IDs by pubkey to batch queries
    final missingByPubkey = <String, List<String>>{};
    for (final addressableId in missingIds) {
      final parsed = AId.fromString(addressableId);
      if (parsed != null) {
        missingByPubkey.putIfAbsent(parsed.pubkey, () => []).add(parsed.dTag);
      }
    }

    // Query Funnelcake API for each author's videos
    for (final entry in missingByPubkey.entries) {
      final pubkey = entry.key;
      final dTags = entry.value.toSet();

      try {
        // Fetch videos by author from Funnelcake API
        final result = await _funnelcakeApiClient!.getVideosByAuthor(
          pubkey: pubkey,
        );

        // Find videos matching our d-tags and convert to VideoEvent
        for (final videoStats in result.videos) {
          final video = videoStats.toVideoEvent();
          final videoAddressableId = video.addressableId;
          if (videoAddressableId != null &&
              dTags.contains(video.addressableDTag)) {
            // The caller named this video, so a thread-only reply answers.
            final processed = _decideForRead(
              video,
              includeReplyOnly: true,
              includeFeedShape: includeFeedShape,
            ).visible;
            if (processed == null) continue;

            foundVideos[videoAddressableId] = processed;
            final legacy = legacyVideoCoordinateFor(videoAddressableId);
            if (legacy != null && requestedIds.contains(legacy)) {
              legacyAnswers[legacy] = processed;
            }
          }
        }
      } on FunnelcakeException {
        // Silently ignore Funnelcake API failures - this is a fallback,
        // so we don't want to fail the whole operation if it doesn't work.
        // The video simply won't be included in the results.
      }
    }
    for (final MapEntry(:key, :value) in legacyAnswers.entries) {
      foundVideos.putIfAbsent(key, () => value);
    }
  }

  /// Transforms [VideoStats] from Funnelcake API into filtered [VideoEvent]s.
  ///
  /// Converts each [VideoStats] to a [VideoEvent] via [VideoStats.toVideoEvent]
  /// and asks [_decideForRead], like [_transformAndFilter].
  ///
  /// By default, sorts by creation time (newest first). Set [sortByCreatedAt]
  /// to false to preserve the API's original order (e.g., trending sort).
  /// [includeFeedShape] works as for [getVideosByIds]. [onUnplayable] observes
  /// missing media after owner/reply refusals but before expiry/content checks,
  /// so list reads can distinguish repairable media from an answered refusal.
  List<VideoEvent> _transformVideoStats(
    List<VideoStats> videoStatsList, {
    bool sortByCreatedAt = true,
    bool includeFeedShape = true,
    bool includeReplyOnly = false,
    void Function(VideoStats stats, VideoEvent video)? onParsed,
    void Function(VideoStats stats, VideoEvent video)? onUnplayable,
    Set<FeedHiddenReason>? hiddenReasons,
    void Function(VideoEvent video)? onContentFiltered,
    void Function(VideoStats stats, VideoEvent video)? onRejected,
  }) {
    final videos = <VideoEvent>[];

    for (final stats in videoStatsList) {
      final video = stats.toVideoEvent();
      onParsed?.call(stats, video);

      final (:visible, :hiddenBy) = _decideForRead(
        video,
        includeFeedShape: includeFeedShape,
        includeReplyOnly: includeReplyOnly,
      );
      if (visible != null) {
        videos.add(visible);
        continue;
      }
      if (hiddenBy != VideoVisibilityRule.threadOnlyReply) {
        hiddenReasons?.add(
          hiddenBy == null
              ? FeedHiddenReason.unavailable
              : hiddenReasonFor(video, hiddenBy),
        );
      }
      if (hiddenBy == VideoVisibilityRule.missingMedia) {
        // List reads can still repair missing media without treating a policy
        // refusal as a missing answer.
        onUnplayable?.call(stats, video);
      } else if (hiddenBy?.isViewerSetting ?? false) {
        onContentFiltered?.call(video);
      }
      onRejected?.call(stats, video);
    }

    if (sortByCreatedAt) {
      videos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return videos;
  }

  /// The policy's answer for a [video] just read from a relay or the API.
  ///
  /// A video this device found unavailable stays in what a read returns: the
  /// list showing it asks [applyContentPreferences] again, and the media can
  /// come back. A deleted video is hidden by no rule.
  VideoVisibilityDecision _decideForRead(
    VideoEvent video, {
    bool ignoreBlocks = false,
    bool includeReplyOnly = false,
    bool includeFeedShape = true,
    bool applySettings = true,
  }) => isVideoKnownDeleted(video)
      ? (visible: null, hiddenBy: null)
      : _visibilityPolicy.decide(
          video,
          ignoreBlocks: ignoreBlocks,
          includeReplyOnly: includeReplyOnly,
          includeUnavailable: true,
          includeFeedShape: includeFeedShape,
          applySettings: applySettings,
          now: _now(),
        );

  /// Attempts to parse an event into a VideoEvent this viewer may see.
  ///
  /// Returns null when the event kind is not a video kind, or when
  /// [_decideForRead] hides the video. With [applyContentPreferences] false,
  /// the viewer's settings are left unjudged, for a caller that attaches the
  /// backend's proof verdict first.
  ///
  /// [acceptArchiveClaims] is for a read that must not ask Funnelcake, which
  /// alone knows the archived Vines: see [VideoEvent.withArchiveClaim].
  VideoEvent? _tryParseAndFilter(
    Event event, {
    bool permissive = false,
    bool ignoreBlocks = false,
    bool includeFeedShape = true,
    bool includeReplyOnly = false,
    void Function(VideoEvent video)? onExpired,
    bool acceptArchiveClaims = false,
    bool applyContentPreferences = true,
    void Function(VideoEvent video)? onContentFiltered,
  }) {
    // Skip events that aren't valid video kinds
    final isSupported = permissive
        ? NIP71VideoKinds.isAcceptableVideoKind(event.kind)
        : NIP71VideoKinds.isVideoKind(event.kind);
    if (!isSupported) return null;
    // A blocked author's event is dropped before the cost of parsing it.
    if (!ignoreBlocks && _visibilityPolicy.isAuthorBlocked(event.pubkey)) {
      return null;
    }

    final parsed = VideoEvent.fromNostrEvent(event, permissive: permissive);
    final video = acceptArchiveClaims ? parsed.withArchiveClaim : parsed;
    final (:visible, :hiddenBy) = _decideForRead(
      video,
      // The author passed above, and a parsed event names no reposter.
      ignoreBlocks: true,
      includeReplyOnly: includeReplyOnly,
      includeFeedShape: includeFeedShape,
      applySettings: applyContentPreferences,
    );
    if (hiddenBy?.isViewerSetting ?? false) onContentFiltered?.call(video);
    // A parallel API read learns the deadline from here when its own copy left
    // out the signed tag.
    if (hiddenBy == VideoVisibilityRule.expired) onExpired?.call(video);
    return visible;
  }

  void _appendUniqueVideos(
    List<VideoEvent> target,
    List<VideoEvent> incoming, {
    required Set<String> seenVideoKeys,
  }) {
    for (final video in incoming) {
      if (!seenVideoKeys.add(video.feedDedupKey)) continue;
      target.add(video);
    }
  }

  /// The rows of a full relay read to keep, and the exclusive bound the next
  /// read starts from.
  ///
  /// Each relay, and the client, keeps only the newest [readLimit] rows, so a
  /// full read can stop partway through the second of its [readLimit]-th row.
  /// Rows newer than that second are complete, and the next read asks for
  /// that second again. When nothing is newer, the read is all one second and
  /// asking again would return it unchanged, so the walk keeps it and moves
  /// below it. Rows beyond [readLimit] in one second are out of reach of an
  /// `until`-and-`limit` read.
  ({List<Event> events, int before}) _completeRelayRows(
    List<Event> events,
    int readLimit,
  ) {
    final sorted = [...events]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final boundary = sorted[readLimit - 1].createdAt;
    final newer = [
      for (final event in sorted)
        if (event.createdAt > boundary) event,
    ];
    if (newer.isNotEmpty) return (events: newer, before: boundary + 1);
    return (
      events: [
        for (final event in sorted)
          if (event.createdAt == boundary) event,
      ],
      before: boundary,
    );
  }

  /// The oldest revision time (`created_at`, in seconds) in [stats], or
  /// `null` when [stats] is empty.
  int? _oldestRevisionTime(List<VideoStats> stats) {
    if (stats.isEmpty) return null;
    return stats
        .map((stat) => stat.createdAt.millisecondsSinceEpoch ~/ 1000)
        .reduce(min);
  }

  /// Returns the timestamp immediately before the oldest row's cursor clock.
  ///
  /// New Videos pages on original publication time, so its fallback walks
  /// [VideoStats.publishedAt] when the server supplied one. Popular stays on
  /// the revision clock (`createdAt`) its server route walks, so a
  /// publication-time cursor cannot skip rows between the two times.
  int? _cursorBeforeOldestStats(
    List<VideoStats> stats, {
    bool usePublicationClock = false,
  }) {
    if (stats.isEmpty) return null;
    final oldest = stats
        .map(
          (stat) => usePublicationClock
              ? stat.publishedAt ??
                    stat.createdAt.millisecondsSinceEpoch ~/ 1000
              : stat.createdAt.millisecondsSinceEpoch ~/ 1000,
        )
        .reduce((a, b) => a < b ? a : b);
    return oldest - 1;
  }

  List<VideoEvent> _filterPopularVideosForVariant(
    List<VideoEvent> videos,
    PopularVideosVariant variant,
  ) {
    return switch (variant) {
      PopularVideosVariant.native =>
        videos.where((video) => !video.isOriginalVine).toList(),
      PopularVideosVariant.classic =>
        videos.where((video) => video.isOriginalVine).toList(),
    };
  }

  /// Applies the visibility policy to an already-parsed list of
  /// [VideoEvent]s.
  ///
  /// Use this when you have videos that were not produced by this
  /// repository's own parsing paths (e.g. entries restored from a local
  /// cache). Known deleted videos and those the policy hides are removed;
  /// surviving videos have their `warnLabels` rewritten to reflect the
  /// viewer's current settings. A video whose newest known revision the policy
  /// hides is removed too: its creator replaced what it shows. One whose newest
  /// known revision carries a warning gets that warning as well, unless
  /// [includeReplacementWarnings] is false, for a caller that knows of
  /// revisions this repository does not.
  ///
  /// The defaults suit a feed. The flags leave out one rule each, as for
  /// [VideoVisibilityPolicy.decide]; every other rule still applies.
  ///
  /// This is a synchronous operation. It does not read the network or local
  /// storage.
  List<VideoEvent> applyContentPreferences(
    List<VideoEvent> videos, {
    bool includeReplacementWarnings = true,
    bool includeFeedShape = true,
    bool includeReplyOnly = false,
    bool includeUnavailable = false,
    void Function(FeedHiddenReason)? onHidden,
  }) {
    final now = _now();
    VideoEvent? visibleCopy(VideoEvent video) {
      final decision = _visibilityPolicy.decide(
        video,
        includeReplyOnly: includeReplyOnly,
        includeUnavailable: includeUnavailable,
        includeFeedShape: includeFeedShape,
        now: now,
      );
      if (decision.hiddenBy case final rule?) {
        onHidden?.call(hiddenReasonFor(video, rule));
      }
      return decision.visible;
    }

    VideoEvent? judgedWithReplacement(VideoEvent video) {
      final visible = visibleCopy(video);
      final newer = _newerRevisionOf?.call(video);
      if (visible == null || newer == null || isVideoKnownDeleted(newer)) {
        return visible;
      }
      final replacement = visibleCopy(
        mergeRepublishedVideo(video, newer).copyWith(
          isArchiveVerificationUnknown: keepsUncheckedArchive(video, newer)
              ? true
              : null,
        ),
      );
      if (replacement == null) return null;
      return includeReplacementWarnings
          ? withWarningsOf(visible, replacement)
          : visible;
    }

    final visible = <VideoEvent>[];
    for (final video in videos) {
      if (isVideoKnownDeleted(video)) {
        onHidden?.call(FeedHiddenReason.unavailable);
      } else if (judgedWithReplacement(video) case final shown?) {
        visible.add(shown);
      }
    }
    _onVisibleVideos?.call(visible);
    return visible;
  }

  /// Applies [applyContentPreferences] and the viewer's seen-video preference
  /// to videos that did not pass through the regular Home readers.
  ///
  /// New and profile feeds retain watched videos and should use
  /// [applyContentPreferences] instead.
  Future<List<VideoEvent>> applyHomeFeedPreferences(
    List<VideoEvent> videos,
  ) async {
    await _prepareSeenVideos(videos);
    return _withoutSeenVideos(applyContentPreferences(videos));
  }

  /// Transforms raw Nostr events to the VideoEvents this viewer may see.
  ///
  /// Sorts by creation time (newest first) by default, unless
  /// [sortByCreatedAt] is false (e.g., for NIP-50 results where relay order
  /// should be preserved).
  List<VideoEvent> _transformAndFilter(
    List<Event> events, {
    void Function(VideoEvent)? onExpired,
    bool sortByCreatedAt = true,
    bool applyContentPreferences = true,
  }) {
    final videos = <VideoEvent>[];

    for (final event in events) {
      final video = _tryParseAndFilter(
        event,
        onExpired: onExpired,
        applyContentPreferences: applyContentPreferences,
      );
      if (video != null) videos.add(video);
    }

    // Sort by creation time (newest first) unless preserving relay order
    if (sortByCreatedAt) {
      videos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return videos;
  }

  /// Searches local cache for videos matching [query].
  ///
  /// Text-matches cached events by title, content, and hashtags. Returns
  /// empty if [query] is blank or no local storage is configured. With
  /// "verified only" on, the backend is asked about the proof of matches that
  /// lack a verdict, for a few seconds at most; a match it could not
  /// be asked about in that time stays hidden.
  ///
  /// Parameters:
  /// - [query]: The search query string. Returns empty if blank.
  ///
  /// Returns a list of matching [VideoEvent]s (unsorted — call
  /// [deduplicateAndSortVideos] to rank).
  Future<List<VideoEvent>> searchVideosLocally({required String query}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || _localStorage == null) return [];

    // Phase 1: SQL-level content search (fast, reduces event count)
    final contentMatches = await _localStorage.searchEvents(query: trimmed);

    // Phase 2: Hashtag search (tags stored as JSON, need separate query)
    final hashtagMatches = await _localStorage.getEventsByHashtags(
      hashtags: [trimmed],
      limit: 100,
    );

    // Merge and deduplicate by event ID
    final allMatches = <String, Event>{};
    for (final event in contentMatches) {
      allMatches[event.id] = event;
    }
    for (final event in hashtagMatches) {
      allMatches[event.id] = event;
    }

    // Precise in-memory refinement on parsed fields, before any match is
    // asked about. The content preferences run once its verdict is in.
    final queryLower = trimmed.toLowerCase();
    return _withMissingVerdictsFiltered(
      _transformAndFilter(
            allMatches.values.toList(),
            applyContentPreferences: false,
          )
          .where(
            (v) =>
                (v.title?.toLowerCase().contains(queryLower) ?? false) ||
                v.content.toLowerCase().contains(queryLower) ||
                v.hashtags.any((h) => h.toLowerCase().contains(queryLower)),
          )
          .toList(),
      statsTimeout: _statsFetchTimeout,
    );
  }

  /// Counts local video matches without remote search.
  ///
  /// This still relies on local cache search, and avoids the remote API and
  /// relay phases when a tab only needs a badge count. Like
  /// [searchVideosLocally], it may wait for proof verdicts.
  Future<int> countVideosLocally({required String query}) async {
    final matches = await searchVideosLocally(query: query);
    return matches.length;
  }

  /// Searches NIP-50 relays for videos matching [query].
  ///
  /// Emits every match so far each time a relay sends one, and closes once
  /// all relays have answered or none has sent a result for 15 seconds. A
  /// relay failure is a stream error. Emits nothing if [query] is blank.
  ///
  /// Parameters:
  /// - [query]: The search query string.
  /// - [limit]: Maximum number of results per relay (default 100).
  ///
  /// The [VideoEvent]s keep the order they arrived in — call
  /// [deduplicateAndSortVideos] to rank them.
  Stream<List<VideoEvent>> searchVideosOnRelays({
    required String query,
    int limit = 100,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Stream.empty();

    final videos = <VideoEvent>[];
    return _nostrClient
        .searchVideos(trimmed, limit: limit)
        .timeout(_relaySearchTimeout, onTimeout: (sink) => sink.close())
        .mapNotNull(_tryParseAndFilter)
        .map((video) => [...videos..add(video)]);
  }

  /// Searches videos via the Funnelcake REST API.
  ///
  /// Returns empty list if the query is blank, the API client is null,
  /// or the API is unavailable. Results are converted from [VideoStats]
  /// to [VideoEvent] via [_transformVideoStats].
  ///
  /// Parameters:
  /// - [query]: The search query string. Returns empty if blank.
  /// - [limit]: Maximum number of results (default 50).
  /// - [onContentFiltered]: Receives each result the viewer's preferences
  ///   hide. A relay or cached copy can lack the metadata that hid it, so a
  ///   caller holding other copies drops them too.
  ///
  /// Returns a record of matching [VideoEvent]s in API order and the total API
  /// result count.
  Future<({List<VideoEvent> videos, int totalCount, bool hasMore})>
  searchVideosViaApi({
    required String query,
    int limit = 50,
    int offset = 0,
    VideoSearchSort sort = defaultVideoSearchSort,
    void Function(VideoEvent video)? onContentFiltered,
  }) async =>
      await _searchApi(
        query: query,
        limit: limit,
        offset: offset,
        sort: sort,
        onContentFiltered: onContentFiltered,
      ) ??
      (videos: <VideoEvent>[], totalCount: 0, hasMore: false);

  /// [searchVideosViaApi], but null when the API gave no answer.
  Future<({List<VideoEvent> videos, int totalCount, bool hasMore})?>
  _searchApi({
    required String query,
    required int limit,
    required VideoSearchSort sort,
    required void Function(VideoEvent video)? onContentFiltered,
    int offset = 0,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }

    try {
      final response = await _funnelcakeApiClient.searchVideos(
        query: trimmed,
        limit: limit,
        offset: offset,
        sort: sort.apiValue,
      );
      final videos = _transformVideoStats(
        response.videos,
        sortByCreatedAt: false,
        onContentFiltered: onContentFiltered,
      );
      return (
        videos: videos,
        totalCount: response.totalCount,
        hasMore: response.hasMore,
      );
    } on FunnelcakeException catch (e, stackTrace) {
      Log.error(
        'searchVideosViaApi failed for "$trimmed"',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Fetches the hashtag feed from the Funnelcake REST API.
  ///
  /// Fetches one ranked page, including classic videos already ranked by the
  /// endpoint. A separate classics query must not gate visible results.
  /// Results pass through the shared block, transport and content filters.
  ///
  /// Leave [cursor] null for the first page, then pass the previous result's
  /// [HashtagFeedVideosResult.nextCursor] to fetch the next one. Only a
  /// nonempty first page is cached, with its cursor, for one minute; later
  /// pages always come from the API. Cached reads reapply current visibility
  /// policy. Call [clearInMemoryFeedCache] for refresh.
  ///
  /// Returns a failed result when [hashtag] is blank, the API client is
  /// unavailable, or the fetch fails or exceeds [timeout] — the REST feed
  /// is a fast-path enrichment; callers keep their relay source/cache.
  Future<HashtagFeedVideosResult> getHashtagFeedVideos({
    required String hashtag,
    String? cursor,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final trimmed = hashtag.trim();
    if (trimmed.isEmpty) return const HashtagFeedVideosResult.failure();
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return const HashtagFeedVideosResult.failure();
    }

    final cacheKey = 'hashtag:${trimmed.toLowerCase()}';
    final cached = cursor == null ? _inMemoryFeedCache?.get(cacheKey) : null;
    if (cached != null) {
      return HashtagFeedVideosResult.success(
        applyContentPreferences(cached.videos, includeUnavailable: true),
        nextCursor: cached.paginationCursor,
      );
    }

    try {
      final page = await _funnelcakeApiClient
          .getVideosByHashtagPage(hashtag: trimmed, cursor: cursor)
          .timeout(timeout);
      final videos = _transformVideoStats(page.videos, sortByCreatedAt: false);
      if (cursor == null && videos.isNotEmpty && _inMemoryFeedCache != null) {
        _cachedHashtagKeys
          ..remove(cacheKey)
          ..add(cacheKey);
        if (_cachedHashtagKeys.length > 20) {
          final oldest = _cachedHashtagKeys.first;
          _cachedHashtagKeys.remove(oldest);
          _inMemoryFeedCache.remove(oldest);
        }
        _inMemoryFeedCache.set(
          cacheKey,
          HomeFeedResult(
            videos: List.unmodifiable(videos),
            paginationCursor: page.nextCursor,
          ),
          ttl: const Duration(minutes: 1),
        );
      }
      return HashtagFeedVideosResult.success(
        videos,
        nextCursor: page.nextCursor,
      );
    } on Exception catch (e, stackTrace) {
      Log.error(
        'getHashtagFeedVideos failed for "#$trimmed"',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return const HashtagFeedVideosResult.failure();
    }
  }

  /// Deduplicates videos by logical feed identity and sorts by popularity
  /// (loops then time).
  ///
  /// Use this to combine results from [searchVideosLocally] and
  /// [searchVideosOnRelays] into a single ranked list.
  List<VideoEvent> deduplicateAndSortVideos(List<VideoEvent> videos) =>
      deduplicateVideosPreservingOrder(videos)
        ..sort(VideoEvent.compareByLoopsThenTime);

  /// Deduplicates videos by logical feed identity while preserving the first
  /// occurrence order.
  List<VideoEvent> deduplicateVideosPreservingOrder(List<VideoEvent> videos) {
    final seenVideoKeys = <String>{};
    return videos.where((v) {
      if (seenVideoKeys.contains(v.feedDedupKey)) return false;
      seenVideoKeys.add(v.feedDedupKey);
      return true;
    }).toList();
  }

  /// Searches the local cache and REST API concurrently, falling back to
  /// NIP-50 relays only when the API cannot answer.
  ///
  /// The local cache and the API emit the full result set available so far
  /// when they complete. API results retain server order and take precedence
  /// over matching local videos, which also stay out when the viewer's
  /// preferences hide the API result; local results are ranked by popularity.
  ///
  /// When the API answers (even with an empty list), relays are not queried
  /// and the stream closes once the local cache and API settle. When the API
  /// is unconfigured, unavailable, exceeds [_apiSearchTimeout], or fails with
  /// an operational exception, relays run as a fallback until all relays
  /// answer or [_relaySearchTimeout] passes without a result, appending
  /// relay-only results as they arrive. Programming errors are forwarded with
  /// their stack trace without starting relay fallback.
  ///
  /// Blank queries emit nothing. Cancelling the subscription stops emissions
  /// immediately and releases any active relay subscription; outstanding
  /// source futures are still observed for errors.
  /// An operational local failure emits the accumulated snapshot, including an
  /// empty list when no source has results, so a previous query is cleared.
  ///
  /// When provided, [onApiSettled] is called once the API phase settles
  /// (unless cancelled) with `answered: true` if Funnelcake returned a page
  /// within [_apiSearchTimeout], or `answered: false` if the API was
  /// unconfigured, unavailable, timed out, or failed.
  Stream<List<VideoEvent>> searchVideos({
    required String query,
    int limit = 50,
    VideoSearchSort sort = defaultVideoSearchSort,
    void Function({required bool answered})? onApiSettled,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Stream.empty();

    final cancelled = Completer<void>();
    var apiAnswered = false;
    var apiThrewError = false;
    var local = <VideoEvent>[];
    var api = <VideoEvent>[];
    var relay = <VideoEvent>[];
    final hiddenApiIds = <String>{};
    late final StreamController<List<VideoEvent>> controller;

    void emitSnapshot() {
      controller.add(
        deduplicateVideosPreservingOrder([
          ...api,
          for (final video in [...local, ...relay])
            if (!hiddenApiIds.contains(video.id)) video,
        ]),
      );
    }

    Future<void> searchLocal() async {
      final videos = await searchVideosLocally(query: trimmed);
      if (cancelled.isCompleted) return;
      local = deduplicateAndSortVideos(videos);
      emitSnapshot();
    }

    Future<void> searchApi() async {
      final outcome =
          Completer<
            ({List<VideoEvent> videos, int totalCount, bool hasMore})?
          >();
      final apiFuture = _searchApi(
        query: trimmed,
        limit: limit,
        sort: sort,
        onContentFiltered: (video) {
          if (!outcome.isCompleted && !cancelled.isCompleted) {
            hiddenApiIds.add(video.id);
          }
        },
      );
      final timer = Timer(_apiSearchTimeout, () {
        if (!outcome.isCompleted) {
          outcome.completeError(
            TimeoutException(
              'Funnelcake video search timed out',
              _apiSearchTimeout,
            ),
          );
        }
      });
      unawaited(
        cancelled.future.then((_) {
          if (!outcome.isCompleted) outcome.complete(null);
        }),
      );
      unawaited(
        apiFuture.then(
          (page) {
            if (!outcome.isCompleted) outcome.complete(page);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!outcome.isCompleted) {
              outcome.completeError(error, stackTrace);
            }
          },
        ),
      );
      final ({List<VideoEvent> videos, int totalCount, bool hasMore})? page;
      try {
        page = await outcome.future;
      } finally {
        timer.cancel();
      }
      if (page == null || cancelled.isCompleted) return;
      apiAnswered = true;
      api = page.videos;
      if (api.isNotEmpty || hiddenApiIds.isNotEmpty) emitSnapshot();
    }

    Future<void> searchRelays() async {
      final results = searchVideosOnRelays(query: trimmed, limit: limit).listen(
        (videos) {
          if (cancelled.isCompleted) return;
          relay = videos;
          emitSnapshot();
        },
      );
      try {
        await Future.any([
          results.asFuture<void>(),
          cancelled.future,
        ]);
      } finally {
        unawaited(results.cancel());
      }
    }

    Future<void> collect(
      String source,
      Future<void> Function() search, {
      bool emitOnFailure = false,
      void Function()? onError,
    }) async {
      try {
        await search();
      } on Exception catch (error, stackTrace) {
        Log.error(
          'Video search source failed: $source',
          name: 'VideosRepository',
          category: LogCategory.video,
          error: error,
          stackTrace: stackTrace,
        );
        if (emitOnFailure && !cancelled.isCompleted) emitSnapshot();
      } on Object catch (error, stackTrace) {
        onError?.call();
        if (!cancelled.isCompleted) controller.addError(error, stackTrace);
      }
    }

    Future<void> searchRemote() async {
      await collect(
        'API',
        searchApi,
        onError: () => apiThrewError = true,
      );
      if (!cancelled.isCompleted) {
        onApiSettled?.call(answered: apiAnswered);
      }
      if (!apiAnswered && !apiThrewError && !cancelled.isCompleted) {
        await collect('relay', searchRelays);
      }
    }

    Future<void> searchAll() async {
      await Future.wait([
        collect('local', searchLocal, emitOnFailure: true),
        searchRemote(),
      ]);
      if (!cancelled.isCompleted) await controller.close();
    }

    controller = StreamController<List<VideoEvent>>(
      onListen: () => unawaited(searchAll()),
      onCancel: cancelled.complete,
    );
    return controller.stream;
  }

  /// Fetches confirmed collaborator videos for [taggedPubkey].
  ///
  /// Confirmed profile collabs come from Funnelcake's collaborator edge
  /// endpoint. Raw relay p-tag queries are intentionally not used here because
  /// a p-tag can represent a pending invite or generic mention, not a confirmed
  /// collaborator relationship.
  ///
  /// The page keeps the server's order, starts at [offset] and comes with the
  /// offset of the next one, which is null on the last page. The offset counts
  /// videos left out here, so a page with none to show still leads on.
  ///
  /// Returns an empty last page while Funnelcake is unavailable or when the
  /// endpoint has no confirmed collabs for the profile.
  Future<({List<VideoEvent> videos, int? nextOffset})> getCollabVideos({
    required String taggedPubkey,
    int limit = _defaultLimit,
    int offset = 0,
  }) async {
    const nothing = (videos: <VideoEvent>[], nextOffset: null);
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return nothing;
    }

    try {
      final page = await _funnelcakeApiClient.getCollabVideos(
        pubkey: taggedPubkey,
        limit: limit,
        offset: offset,
      );
      return (
        videos: _transformVideoStats(page.videos, sortByCreatedAt: false),
        nextOffset: page.nextOffset,
      );
    } on FunnelcakeNotFoundException {
      return nothing;
    }
  }

  /// Fetches videos sorted by loop count (most looped first).
  ///
  /// Returns empty list if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<List<VideoEvent>> getVideosByLoops({
    int limit = 20,
    int? before,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return [];
    }
    final stats = await _funnelcakeApiClient.getVideosByLoops(
      limit: limit,
      before: before,
    );
    return _transformVideoStats(stats, sortByCreatedAt: false);
  }

  /// Fetches classic videos (pre-Nostr) for a specific hashtag.
  ///
  /// Returns empty list if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<List<VideoEvent>> getClassicVideosByHashtag({
    required String hashtag,
    int limit = 20,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return [];
    }
    final stats = await _funnelcakeApiClient.getClassicVideosByHashtag(
      hashtag: hashtag,
      limit: limit,
    );
    return _transformVideoStats(stats, sortByCreatedAt: false);
  }

  /// Fetches classic Vine videos (pre-Nostr archive).
  ///
  /// Returns empty list if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<List<VideoEvent>> getClassicVines({
    String sort = 'popular',
    int limit = 20,
    int? offset,
    int? before,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return [];
    }
    final stats = await _funnelcakeApiClient.getClassicVines(
      sort: sort,
      limit: limit,
      offset: offset ?? 0,
      before: before,
    );
    return _transformVideoStats(stats, sortByCreatedAt: false);
  }

  /// Fetches the videos whose file has the SHA-256 [sha256], read from the
  /// relays by the `x` tag a video event names its file with.
  ///
  /// Anyone can publish an event naming any file, so the result says who
  /// claims the file, not who made it. Only events whose own file hash is
  /// [sha256] are returned, filtered like any other relay read.
  ///
  /// Throws [RelayReadUnavailableException] when the read reached no relay or
  /// ran out of time with nothing, since an empty list would then read as
  /// "no video has this file".
  Future<List<VideoEvent>> getVideosByFileHash(String sha256) async {
    final hash = sha256.toLowerCase();
    final read = await _nostrClient.queryEventsDetailed([
      Filter(
        kinds: NIP71VideoKinds.getAllVideoKinds(),
        x: [hash],
        limit: _fileHashLookupLimit,
      ),
    ]);
    if (read.events.isEmpty && (read.noRelays || read.timedOut)) {
      throw RelayReadUnavailableException(
        read.noRelays ? 'no relay took the read' : 'the read timed out',
      );
    }
    final videos = <VideoEvent>[];
    final seen = <String>{};
    for (final event in read.events) {
      // Each relay that holds the event returns it.
      if (!seen.add(event.id)) continue;
      final video = _tryParseAndFilter(
        event,
        includeFeedShape: false,
        applyContentPreferences: false,
      );
      if (video != null && video.sha256?.toLowerCase() == hash) {
        videos.add(video);
      }
    }
    return _withMissingVerdictsFiltered(videos, includeFeedShape: false);
  }

  /// The newest videos published by any of [authorPubkeys], newest first, at
  /// most [limit]: the last value of [watchVideosByAuthors].
  ///
  /// Throws as [watchVideosByAuthors] does.
  Future<List<VideoEvent>> getVideosByAuthors({
    required List<String> authorPubkeys,
    int limit = _defaultLimit,
    int? until,
  }) => watchVideosByAuthors(
    authorPubkeys: authorPubkeys,
    limit: limit,
    until: until,
  ).last;

  /// The newest videos published by any of [authorPubkeys], newest first, at
  /// most [limit], each time more of them arrive. For profile history,
  /// [publishedAfter] bounds the scan to newer publications (Unix seconds).
  /// The final merge then keeps extra relay posts. A caller paging
  /// through all publications keeps these too, since an edit's revision
  /// time may put it outside the next query's upper bound. Advance from
  /// the last publication within [limit], ignoring overflow for paging.
  /// This mode reports an incomplete refill as an error after the usable
  /// results so a caller can keep them and retry. [onDiscardedRevision]
  /// reports identities and deadlines omitted from the merged list before
  /// the corresponding snapshot, for reconciling cached publications.
  ///
  /// This is the feed behind a people list. Funnelcake and the relays are
  /// read at the same time. Funnelcake's videos are emitted as soon as they
  /// arrive: one by-authors read per [_membersFeedApiAuthorsPerRequest]
  /// members, merged newest first. Its rows carry engagement counts, so they
  /// need no hydration.
  ///
  /// The relay read then completes the feed, because Funnelcake's index
  /// misses members who post only to relays it does not index, and a new
  /// video until it catches up a minute or two later. It is one filter per
  /// [_membersFeedRelayFilterAuthors] members, read in parallel, so no member
  /// is left out for being past the filter size. A relay video Funnelcake did
  /// not return is hydrated with Funnelcake counts when the API is up; a
  /// newer revision of one it did return replaces it and keeps its counts.
  /// The merge is emitted when it adds or replaces a video.
  ///
  /// A relay read that reached no relay, ran out of time, or settled before
  /// every relay answered counts as a failure even though the relay layer
  /// reports it as an empty list. Those answers are the same value as a
  /// genuinely empty one and mean the opposite, and taking them at face value
  /// leaves a caller rendering "no videos" for a network failure, with
  /// nothing to retry because nothing threw. The partial case is the common
  /// one: the public relays answer this filter at once with nothing, while
  /// the Divine relay holding the videos is still busy. An empty answer that
  /// every relay did give is taken as the empty answer it is.
  ///
  /// When Funnelcake answered and the relay read then fails, Funnelcake's
  /// answer stands: it is a real answer, and when it is empty, members who
  /// have not posted yet are the usual reason.
  ///
  /// [until] bounds the read to videos no newer than that Unix timestamp, on
  /// both sources, so a feed can page backwards from its oldest video. The
  /// bound is inclusive, so that video can come back again; the caller drops
  /// the repeat.
  ///
  /// Extra reads through hidden or archived posts are bounded per group.
  /// A people list keeps partial results, but throws [AuthorPageLimitException]
  /// if the limit prevented it from finding any visible posts. Profiles also
  /// receive this error after usable results so they can continue later.
  ///
  /// A complete read always emits a final answer: empty
  /// when [authorPubkeys] is empty or no member has a video.
  ///
  /// Throws, before emitting anything, when the relays were the last source
  /// left (Funnelcake is not configured, or its read failed):
  ///
  /// * the relay error, unchanged — an empty result would read as "these
  ///   people have no videos" for what is a network failure.
  /// * [RelayReadUnavailableException] when the relay read answered with
  ///   nothing because it could not be completed.
  Stream<List<VideoEvent>> watchVideosByAuthors({
    required List<String> authorPubkeys,
    void Function(AuthorVideoRevision)? onDiscardedRevision,
    int limit = _defaultLimit,
    int? publishedAfter,
    int? until,
  }) async* {
    final authors = [
      for (final author in authorPubkeys)
        if (!_visibilityPolicy.isAuthorBlocked(author.toLowerCase())) author,
    ];
    if (authors.isEmpty) {
      yield const [];
      return;
    }

    // If both sources ran out of budget, resume at the newer boundary
    // so neither source skips a range of posts.
    AuthorPageLimitException? truncated;
    Exception? failure;
    void noteIncomplete(Exception error) {
      if (error is! AuthorPageLimitException) {
        failure ??= error;
      } else if (truncated == null || error.until > truncated!.until) {
        truncated = error;
      }
    }

    // Read alongside Funnelcake. Ignored so that a failure is not reported
    // as unhandled when the listener cancels before it is awaited; the await
    // below still receives it.
    Exception? relayError;
    final expired = <String, AuthorVideoRevision>{};
    final relayRead = _videosByAuthorsFromRelays(
      authors,
      onExpired: (video) =>
          expired[video.id.toLowerCase()] = _authorRevision(video),
      onIncomplete: (error) {
        noteIncomplete(error);
        relayError ??= error;
      },
      publishedAfter: publishedAfter,
      limit: limit,
      until: until,
    )..ignore();

    Exception? apiError;
    List<VideoEvent>? fromApi;
    final api = _funnelcakeApiClient;
    if (api != null && api.isAvailable) {
      try {
        fromApi = await _videosByAuthorsFromApi(
          api,
          authors,
          onIncomplete: (error) {
            noteIncomplete(error);
            apiError ??= error;
          },
          onDiscardedRevision: onDiscardedRevision,
          publishedAfter: publishedAfter,
          limit: limit,
          until: until,
        );
      } on Exception catch (error, stackTrace) {
        apiError = error;
        noteIncomplete(error);
        Log.warning(
          'Members feed API read failed; reading relays alone',
          name: 'VideosRepository',
          category: LogCategory.video,
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    // Only a completed read can establish that a people list is empty.
    // A partial page is still useful if any rows survived local filters.
    if (apiError != null && fromApi != null && fromApi.isEmpty) fromApi = null;
    if (fromApi != null && fromApi.isNotEmpty) yield fromApi;

    final List<VideoEvent> relayVideos;
    try {
      relayVideos = await relayRead;
    } on Exception catch (error, stackTrace) {
      if (fromApi == null || publishedAfter != null) {
        final boundary = truncated?.until;
        if (boundary != null && boundary > 0) {
          noteIncomplete(error);
          throw AuthorPageLimitException(boundary, failure: failure);
        }
        rethrow;
      }
      Log.warning(
        'Members feed relay read failed; keeping the API answer',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      if (fromApi.isEmpty) yield fromApi;
      return;
    }

    // Only display newer posts. Keep the full read for the identity pass
    // below: the playing ID can belong to a pre-cutoff revision of an edit.
    final merged = await _withMembersFeedRelayVideos(
      fromApi ?? const [],
      publishedAfter == null
          ? relayVideos
          : relayVideos.where((v) => v.createdAt > publishedAfter).toList(),
      expiredIds: expired.keys.toSet(),
      limit: publishedAfter != null ? null : limit,
    );
    var hasDiscarded = false;
    if (onDiscardedRevision != null) {
      hasDiscarded = expired.isNotEmpty;
      expired.values.forEach(onDiscardedRevision);
      final visible = {
        for (final video in merged ?? fromApi ?? const <VideoEvent>[])
          video.id.toLowerCase(),
      };
      for (final video in relayVideos) {
        if (!visible.contains(video.id.toLowerCase())) {
          hasDiscarded = true;
          onDiscardedRevision(_authorRevision(video));
        }
      }
    }
    // Preserve both signals when one source still has pages and another
    // failed. A successful continuation cannot repair a gap on this page.
    final boundary = truncated?.until;
    final limitReached = boundary == null
        ? null
        : AuthorPageLimitException(boundary, failure: failure);
    if (limitReached != null &&
        (merged ?? fromApi ?? const <VideoEvent>[]).isEmpty &&
        !hasDiscarded) {
      throw limitReached;
    }
    if (merged != null) {
      yield merged;
    } else if (hasDiscarded) {
      // The visible rows can be unchanged while the cache still needs
      // to retire an expired ID or learn a watched revision's address.
      yield fromApi ?? const [];
    } else if (fromApi == null || fromApi.isEmpty) {
      if (fromApi == null && relayError != null) throw relayError!;
      yield const [];
    }
    // A profile may show the usable rows immediately, but must retry a
    // partial read instead of treating it as the end of the author's posts.
    final refillError = limitReached ?? failure;
    if (publishedAfter != null && refillError != null) throw refillError;
  }

  /// [apiVideos] with the [relayVideos] they lack, newest first, at most
  /// [limit] when supplied, or `null` when the relays add or replace nothing.
  ///
  /// [relayVideos] are not content-filtered yet. A relay video Funnelcake did
  /// not return is hydrated with Funnelcake counts and its proof verdict,
  /// then filtered, and left out when the backend could not be asked about
  /// it. A newer revision of one it did return replaces it and keeps its
  /// counts, as [mergeRepublishedVideo] carries them, unless the content
  /// preferences hide the merged revision. One they hide only for want of a
  /// verdict is asked about with the rest, and the older copy stays unless the
  /// answer accepts it.
  Future<List<VideoEvent>?> _withMembersFeedRelayVideos(
    List<VideoEvent> apiVideos,
    List<VideoEvent> relayVideos, {
    required Set<String> expiredIds,
    required int? limit,
  }) async {
    // Resolve identical events before comparing revisions. An API row
    // without its d tag is keyed by ID until we learn the signed address.
    final byId = {
      for (final video in relayVideos) video.id.toLowerCase(): video,
    };
    final merged = <String, VideoEvent>{};
    var changed = false;
    for (final api in apiVideos) {
      final id = api.id.toLowerCase();
      if (expiredIds.contains(id)) {
        changed = true;
        continue;
      }
      final relay = byId.remove(id);
      final video = withMissingVideoTags(
        api,
        dTag: relay?.addressableDTag,
        expiration: relay?.expirationTimestamp,
      );
      if (!identical(video, api)) changed = true;
      final key = video.feedDedupKey;
      final existing = merged[key];
      if (existing == null || isNewerVideoRevision(video, existing)) {
        merged[key] = video;
      }
    }
    final relayOnlyKeys = <String>{};
    final editsAwaitingVerdict = <VideoEvent>[];
    for (final video in byId.values) {
      final key = video.feedDedupKey;
      final existing = merged[key];
      if (existing == null) {
        merged[key] = video;
        relayOnlyKeys.add(key);
      } else if (isNewerVideoRevision(video, existing)) {
        final edit = mergeRepublishedVideo(existing, video);
        final judged = _judgedBySettings(edit, includeFeedShape: true);
        if (judged.visible case final permitted?) {
          merged[key] = permitted;
          changed = true;
        } else if (judged.shownIfVerified) {
          editsAwaitingVerdict.add(edit);
        }
      }
    }
    if (!changed && relayOnlyKeys.isEmpty && editsAwaitingVerdict.isEmpty) {
      return null;
    }

    // A relay-only video it hides goes; an edit it hides leaves the older copy.
    void leaveOut(VideoEvent video) {
      if (relayOnlyKeys.contains(video.feedDedupKey)) {
        merged.remove(video.feedDedupKey);
      }
    }

    final hydrated = await _withVerdictsFiltered(
      [for (final key in relayOnlyKeys) merged[key]!, ...editsAwaitingVerdict],
      onContentFiltered: leaveOut,
      onUnanswered: leaveOut,
    );
    if (!changed && hydrated.isEmpty) return null;
    // Several edits of one video can be accepted; the newest stands.
    for (final video in hydrated) {
      final current = merged[video.feedDedupKey];
      if (current == null ||
          current.id == video.id ||
          isNewerVideoRevision(video, current)) {
        merged[video.feedDedupKey] = video;
      }
    }
    final ordered = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return limit == null ? ordered : ordered.take(limit).toList();
  }

  /// Every member's newest videos from Funnelcake: one by-authors read per
  /// [_membersFeedApiAuthorsPerRequest] members, merged newest first.
  ///
  /// The reads run one after another, as [BadgeVideoPager]'s do, because each
  /// is its own scan on the server. A group gets up to [_authorRefills]
  /// extra reads beyond the pages needed for [limit], each returning at most
  /// [_membersFeedApiPageLimit]. A failed read fails the whole feed: one
  /// missing a group of members would pass for the complete one.
  ///
  /// A member that is not a 64-character hex key is left out of the request,
  /// since Funnelcake rejects the whole read for it and no video can be
  /// signed by it. Hex is compared lowercased, as Funnelcake stores it.
  Future<List<VideoEvent>> _videosByAuthorsFromApi(
    FunnelcakeApiClient api,
    List<String> authorPubkeys, {
    required int? publishedAfter,
    required void Function(Exception) onIncomplete,
    required void Function(AuthorVideoRevision)? onDiscardedRevision,
    required int limit,
    int? until,
  }) async {
    final authors = {
      for (final pubkey in authorPubkeys)
        if (_hex64.hasMatch(pubkey)) pubkey.toLowerCase(),
    }.toList();
    // The feed pages by publication time. Funnelcake's default sort and
    // bound use revision time, which can jump ahead when a video is edited.
    // Funnelcake's `before` is exclusive, and `until` is inclusive.
    final before = until == null ? null : until + 1;
    final videos = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    for (
      var start = 0;
      start < authors.length;
      start += _membersFeedApiAuthorsPerRequest
    ) {
      final group = authors
          .skip(start)
          .take(_membersFeedApiAuthorsPerRequest)
          .toList();
      // The server offset counts raw rows. A short filtered page must not
      // imply the end of the author's posts to a caller paging by time.
      var read = 0;
      final groupStart = videos.length;
      String? lastBoundary;
      var unidentifiedPages = 0;
      final budget = (limit / _membersFeedApiPageLimit).ceil() + _authorRefills;
      var attempts = 0;
      int? oldest;
      // When a page ties on the inclusive time bound, only the offset
      // can reach the remaining posts from that same second.
      while (videos.length - groupStart < limit ||
          (publishedAfter != null &&
              until != null &&
              videos.length > groupStart &&
              videos.last.createdAt == until)) {
        // Malformed profile pages without a usable boundary have their
        // own consecutive-read cap below. Never reset the overall budget.
        final blind = publishedAfter != null && oldest == null;
        if (++attempts > (blind ? max(budget, 10) : budget)) {
          onIncomplete(AuthorPageLimitException(oldest ?? until ?? 0));
          break;
        }
        // After the initial budget, scan full pages instead of fetching
        // one row at a time through a run of filtered publications.
        final requested = min(
          read < limit ? limit - read : limit,
          _membersFeedApiPageLimit,
        );
        final RecentVideosResponse page;
        try {
          page = await api.getVideosByAuthors(
            authors: group,
            limit: requested,
            offset: read,
            before: before,
            sort: 'published',
          );
        } on Exception catch (error) {
          if (read == 0) rethrow;
          onIncomplete(error);
          break;
        }
        read += page.serverItemCount;
        // Learn addresses before both deduplication and the local cutoff.
        // A newer edit can be in this same page or arrive from the relay.
        for (final video in _transformVideoStats(page.videos)) {
          final unique = seenVideoKeys.add(video.feedDedupKey);
          if (unique) videos.add(video);
          if (publishedAfter != null &&
              (!unique || video.createdAt <= publishedAfter) &&
              video.hasAddressableDTag) {
            onDiscardedRevision?.call(_authorRevision(video));
          }
        }
        // The API is ordered by publication time. Check before local
        // filtering can hide the row that crosses the playback bound.
        if (page.videos.isNotEmpty) {
          final last = page.videos.last;
          oldest =
              last.publishedAt ?? last.createdAt.millisecondsSinceEpoch ~/ 1000;
          if (publishedAfter != null && oldest <= publishedAfter) break;
        }
        if (!(page.hasMore ?? (page.serverItemCount == requested))) break;
        // A server ignoring offset must not trap a filtered read in a loop.
        final boundary = page.videos.lastOrNull?.id ?? page.nextCursor;
        // Malformed rows still consume offsets. With no ID or cursor we
        // cannot detect a looping server, so bound consecutive blind reads.
        unidentifiedPages = boundary == null ? unidentifiedPages + 1 : 0;
        if (page.serverItemCount == 0 ||
            (boundary != null && boundary == lastBoundary) ||
            unidentifiedPages >= 10) {
          // The server still advertises more rows. Keep usable results
          // without treating this stop as the end of a profile.
          onIncomplete(const FunnelcakeException('Author pagination stalled'));
          break;
        }
        lastBoundary = boundary;
      }
    }
    if (publishedAfter != null) {
      videos.removeWhere((video) => video.createdAt <= publishedAfter);
    }
    videos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return publishedAfter != null ? videos : videos.take(limit).toList();
  }

  /// Every member's videos from relays: one filter per
  /// [_membersFeedRelayFilterAuthors] members, read in parallel, so a list
  /// past that size is still read whole.
  ///
  /// Full settlement matters here: the public relays answer this filter
  /// quickly with nothing, and the Divine relay that actually holds the
  /// videos can still be busy when the pool settles. Without it an empty
  /// partial answer reads as "these people have no videos".
  ///
  /// Throws [RelayReadUnavailableException] when any filter came back empty
  /// without a settled answer — no relay took it, or it timed out. The relay
  /// layer reports those as an empty list, the same value a genuinely empty
  /// answer has, and a feed missing those members' videos would pass for the
  /// complete one.
  Future<List<VideoEvent>> _videosByAuthorsFromRelays(
    List<String> authors, {
    required void Function(VideoEvent) onExpired,
    required int? publishedAfter,
    required void Function(Exception) onIncomplete,
    required int limit,
    int? until,
  }) async {
    final reads = await Future.wait([
      for (
        var start = 0;
        start < authors.length;
        start += _membersFeedRelayFilterAuthors
      )
        _readAuthorGroup(
          authors.skip(start).take(_membersFeedRelayFilterAuthors).toList(),
          limit,
          until,
          publishedAfter,
          onIncomplete,
          onExpired,
        ),
    ]);
    return reads.expand((group) => group).toList();
  }

  /// A relay limits raw events before the viewer's filters are applied.
  /// Follow the raw cursor for at most [_authorRefills] additional reads.
  Future<List<VideoEvent>> _readAuthorGroup(
    List<String> authors,
    int limit,
    int? until,
    int? publishedAfter,
    void Function(Exception) onIncomplete,
    void Function(VideoEvent) onExpired,
  ) async {
    final videos = <VideoEvent>[];
    final published = <String, int>{};
    final seen = <String>{};
    var cursor = until;
    var requested = limit;
    try {
      var remaining = 1 + _authorRefills;
      while (limit > 0) {
        if (remaining-- <= 0) {
          onIncomplete(AuthorPageLimitException(cursor!));
          break;
        }
        final filter = Filter(
          kinds: [_videoKind],
          authors: authors,
          limit: requested,
          until: cursor,
        );
        final read = await NostrClient.readForDisplay(
          () => _nostrClient.queryEventsDetailed([
            filter,
          ], requireAllRelaysSettled: true),
        );
        if (read.noRelays || read.timedOut) {
          final error = RelayReadUnavailableException(
            read.noRelays ? 'no relay took the read' : 'the read timed out',
          );
          if (read.events.isEmpty) throw error;
          // A timeout may carry locally cached rows. Keep them for display
          // without letting that partial answer replace a complete one.
          onIncomplete(error);
        }
        final fresh = read.events.where((event) => seen.add(event.id)).toList();
        final page = _transformAndFilter(
          fresh,
          onExpired: onExpired,
          applyContentPreferences: false,
        );
        videos.addAll(page);
        for (final video in page) {
          final judged = _judgedBySettings(video, includeFeedShape: true);
          if (judged.visible != null || judged.shownIfVerified) {
            published[video.feedDedupKey] = video.createdAt;
          }
        }
        if (read.timedOut || read.noRelays || read.events.length < requested) {
          break;
        }
        final oldest = read.events.map((event) => event.createdAt).reduce(min);
        // The playback cutoff is local. Only publication cursors belong
        // in requests to external video sources.
        if (publishedAfter != null && oldest <= publishedAfter) break;
        if (cursor != null && oldest > cursor) break;
        // The first inclusive retry can repeat an entire page of ties.
        // Widen once, then require new IDs before widening again.
        if (cursor == oldest && (requested == limit || fresh.isNotEmpty)) {
          requested += limit;
          continue;
        }
        requested = limit;
        // Relays sort by revision time. A recent edit can push a newer
        // publication out of a raw page. Stop only when unseen revisions
        // can no longer precede the last publication we need.
        if (published.length >= limit) {
          final dates = published.values.toList()
            ..sort((a, b) => b.compareTo(a));
          if (dates[limit - 1] >= oldest) break;
        }
        // Relay bounds are inclusive. Keep ties once, then step past them.
        cursor = cursor == oldest ? oldest - 1 : oldest;
      }
    } on Exception catch (error) {
      if (seen.isEmpty) rethrow;
      onIncomplete(error);
    }
    return videos;
  }

  /// Composes a single author's video feed page (profile feed).
  ///
  /// Pages by the time videos were signed: [before] is the
  /// [AuthorFeedResult.nextBefore] of the previous page. An offset would skip a
  /// video for each one deleted between two pages.
  ///
  /// Strategy (mirrors [getNewVideos]):
  /// 1. On the initial page (`before == null`) returns the in-memory cached
  ///    [AuthorFeedResult] when present, marked [AuthorFeedResult.isFromCache]
  ///    so callers can instant-reseed and then refresh (#4164, #4933).
  /// 2. REST-first: fetches the Funnelcake author page below [before]; maps via
  ///    `toVideoEvents()` (drops NIP-40 expired only — **no** block/content
  ///    filtering, so the cubit can re-filter on every emit, #4782); hydrates
  ///    engagement counts (bulk-stats then per-video views, filling live
  ///    `nostr*` counts only so the display seed can't double-count, #3384);
  ///    drops backend-leaked p-tagged collaborator events
  ///    (`v.pubkey != authorPubkey`); merges with [relaySeed] under the #3384
  ///    cross-source max policy; caches the initial page.
  /// 3. When Funnelcake is not configured, or throws [FunnelcakeException]
  ///    while [relaySeed] is non-empty, returns the [relaySeed] alone, with
  ///    [AuthorFeedResult.hasMore] left `null` — the relay/realtime source is
  ///    owned by the caller (the profile cubit, over `VideoEventService`);
  ///    this package stays Flutter-free and does not query relays here.
  ///
  /// [relaySeed] is the caller's current relay snapshot for the author, merged
  /// as the cross-source "primary" set. Pass `const []` for load-more pages
  /// (the caller accumulates new pages into its existing list via
  /// [mergeProfileFeedVideoLists]).
  ///
  /// Returned videos are **unfiltered** (see [AuthorFeedResult]).
  ///
  /// Throws:
  ///
  /// * [FunnelcakeException] when the API call fails and [relaySeed] is empty,
  ///   so there is nothing to serve instead. An empty result here would be
  ///   indistinguishable from an author who genuinely has no videos, and the
  ///   profile would render "No videos yet" for a network failure. Load-more
  ///   pages pass no seed, so they always surface the failure.
  /// * any non-[FunnelcakeException] error, unchanged.
  Future<AuthorFeedResult> getAuthorFeed({
    required String authorPubkey,
    int? before,
    List<VideoEvent> relaySeed = const [],
    bool skipCache = false,
  }) async {
    final cacheKey = '$_authorFeedCacheKeyPrefix$authorPubkey';
    final isInitialPage = before == null;

    if (!skipCache && isInitialPage) {
      final cached = _inMemoryFeedCache?.getAuthorFeed(cacheKey);
      if (cached != null) return cached.copyWith(isFromCache: true);
    }

    if (_funnelcakeApiClient != null && _funnelcakeApiClient.isAvailable) {
      try {
        final response = await _funnelcakeApiClient.getVideosByAuthor(
          pubkey: authorPubkey,
          before: before,
        );
        final restVideos = response.videos.toVideoEvents();
        final hydrated = await _hydrateAuthorRestVideos(restVideos);
        // Guard: the backend author endpoint can leak videos where the pubkey
        // is a p-tagged collaborator rather than the event author.
        final authored = hydrated
            .where((video) => !video.isRepost && video.pubkey == authorPubkey)
            .toList();
        final merged = mergeProfileFeedVideoLists(relaySeed, authored);

        final result = AuthorFeedResult(
          authorPubkey: authorPubkey,
          videos: merged,
          totalCount: response.totalCount,
          nextBefore: _nextAuthorFeedBefore(response, before: before),
          newestListed: authored.isEmpty
              ? null
              : authored.map((video) => video.nostrCreatedAt).reduce(max),
          hasMore: _authorFeedGoesOn(response, before: before),
        );

        if (isInitialPage) {
          _inMemoryFeedCache?.setAuthorFeed(cacheKey, result);
        }
        return result;
      } on FunnelcakeException {
        // The client already exhausted its retry budget, so this means the
        // API was unreachable — not that the author has no videos. Serving an
        // empty result here is indistinguishable from an empty account, and
        // the profile renders "No videos yet" for a network failure. Fall
        // through only when the relay seed can still show something.
        if (relaySeed.isEmpty) rethrow;
      }
    }

    return AuthorFeedResult(
      authorPubkey: authorPubkey,
      videos: mergeProfileFeedVideoLists(relaySeed, const []),
    );
  }

  /// Every video by [authorPubkey], newest first, for a search over one
  /// profile: the search API cannot be held to an author.
  ///
  /// Emits the whole list each time it grows: first the videos stored on this
  /// device, then each step of the API's pages. Cancelling the subscription
  /// stops the read after the requests already sent.
  ///
  /// Videos pass the block, deletion, transport, expiry and content filters.
  /// As on the profile itself, the feed-shape preference is left out and
  /// replies that stay in their thread are kept. Engagement counts are not
  /// hydrated.
  ///
  /// The stream closes after the last page. It ends in an error instead, after
  /// the videos read until then were emitted:
  ///
  /// * [FunnelcakeNotConfiguredException] when the API is not configured.
  /// * [FunnelcakeException] when a page fails, so a caller never mistakes a
  ///   partial list for all of an author's videos.
  Stream<List<VideoEvent>> loadAuthorCatalog(String authorPubkey) async* {
    // Keys of videos the viewer's preferences hide. The stored copy can lack
    // the metadata that hides the API's.
    final hiddenKeys = <String>{};
    bool belongs(VideoEvent video) =>
        !video.isRepost &&
        video.pubkey == authorPubkey &&
        !hiddenKeys.contains(video.feedDedupKey);

    final stored = await _localStorage?.getEventsByAuthors(
      authors: [authorPubkey],
      limit: _authorCatalogLocalLimit,
    );
    var catalog = [
      for (final event in stored ?? const <Event>[])
        ?_tryParseAndFilter(
          event,
          includeFeedShape: false,
          includeReplyOnly: true,
        ),
    ].where(belongs).toList()..sort(compareProfileFeedVideos);
    if (catalog.isNotEmpty) yield catalog;

    final client = _funnelcakeApiClient;
    if (client == null) throw const FunnelcakeNotConfiguredException();

    var offset = 0;
    var hasMore = true;
    while (hasMore && offset < _authorCatalogMaxVideos) {
      final pages = await Future.wait([
        for (
          var page = 0;
          page < (offset == 0 ? 1 : _authorCatalogParallelPages);
          page++
        )
          client.getVideosByAuthor(
            pubkey: authorPubkey,
            limit: _authorCatalogPageSize,
            offset: offset + page * _authorCatalogPageSize,
          ),
      ]);
      offset += pages.length * _authorCatalogPageSize;
      hasMore = pages.every(
        (page) => _isFullAuthorPage(page, _authorCatalogPageSize),
      );

      final read = _transformVideoStats(
        [for (final page in pages) ...page.videos],
        sortByCreatedAt: false,
        includeFeedShape: false,
        includeReplyOnly: true,
        onContentFiltered: (video) => hiddenKeys.add(video.feedDedupKey),
      );
      catalog = mergeProfileFeedVideoLists(
        catalog,
        read,
      ).where(belongs).toList();
      yield catalog;
    }
  }

  /// Whether more of an author's videos follow the profile feed's [page].
  ///
  /// If the server does not say, a first page with fewer rows than the total
  /// is not the whole list either. A later one does not tell how many came
  /// before it.
  bool _authorFeedGoesOn(VideosByAuthorResponse page, {int? before}) {
    if (_isFullAuthorPage(page, _authorFeedPaginationBatchSize)) return true;
    final totalCount = page.totalCount;
    return page.hasMore == null &&
        before == null &&
        totalCount != null &&
        (page.rowCount ?? page.videos.length) < totalCount;
  }

  /// Whether more of an author's videos follow [page], which was asked for
  /// [pageSize] of them. If the server does not say, counts the rows it sent,
  /// not the videos: a row without a media URL is left out of those.
  bool _isFullAuthorPage(VideosByAuthorResponse page, int pageSize) =>
      page.hasMore ?? (page.rowCount ?? page.videos.length) >= pageSize;

  /// The videos [authorPubkey] pinned to their profile, from the API, in pin
  /// order: `coordinates` is the pin list as the API last indexed it, and
  /// `videos` holds the pinned videos it can show, hydrated with engagement
  /// counts like [getAuthorFeed]'s page.
  ///
  /// Returns `null` when the API is not configured or the request fails, so
  /// the caller falls back to reading the pin list and the videos from
  /// relays. A coordinate without a video says nothing on its own about
  /// whether the video still exists: the API may not have indexed it.
  Future<({List<String> coordinates, List<VideoEvent> videos})?>
  getPinnedVideos(String authorPubkey) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) return null;
    try {
      final response = await client.getPinnedVideosByAuthor(
        pubkey: authorPubkey,
      );
      final hydrated = await _hydrateAuthorRestVideos(
        response.videos.toVideoEvents(),
      );
      return (
        coordinates: response.coordinates,
        videos: hydrated
            .where((video) => !video.isRepost && video.pubkey == authorPubkey)
            .toList(),
      );
    } on FunnelcakeException {
      return null;
    }
  }

  /// The exclusive bound the page after [page] starts from, where [page] was
  /// asked for the videos signed before [before]. `null` when no page follows,
  /// the rows name no time, or a server that ignores [before] sent newer ones.
  ///
  /// The oldest second of [page] is asked for again, because [page] can stop
  /// partway through it. If [page] got no further than the second it started
  /// at, it would come back unchanged, so the rest of that second is skipped.
  int? _nextAuthorFeedBefore(VideosByAuthorResponse page, {int? before}) {
    final oldest = page.oldestCreatedAt;
    if (oldest == null || !_authorFeedGoesOn(page, before: before)) return null;
    if (before == null || oldest + 1 < before) return oldest + 1;
    return oldest < before ? oldest : null;
  }

  /// Hydrates author REST videos with engagement counts: bulk-stats first
  /// (loops/views/unique viewers), then a per-video view-stats request only
  /// for rows still missing total views. Unique viewers are stored when bulk
  /// stats or that response already include them. A missing unique-viewer
  /// count does not by itself call the views endpoint: this is the profile
  /// feed, not creator analytics, and a failure here drops the REST page.
  ///
  /// Bulk stats are **live** Nostr engagement counts, so reactions/comments/
  /// reposts fill only the live `nostr*Count` fields (via `??`); the archival
  /// import counts in `original*` are left untouched. Keeping the two sources
  /// split is what lets the display seed (archival `original*` + live `nostr*`)
  /// add them without double-counting (#3384).
  Future<List<VideoEvent>> _hydrateAuthorRestVideos(
    List<VideoEvent> videos,
  ) async {
    if (videos.isEmpty) return videos;
    final client = _funnelcakeApiClient;
    if (client == null) return videos;
    final withBulkStats = await _hydrateAuthorVideosWithBulkStats(
      videos,
      client,
    );
    return _hydrateAuthorVideosWithViewStatsEndpoint(withBulkStats, client);
  }

  Future<List<VideoEvent>> _hydrateAuthorVideosWithBulkStats(
    List<VideoEvent> videos,
    FunnelcakeApiClient client,
  ) async {
    final idList = videos
        .map((video) => video.id)
        .where((id) => id.isNotEmpty)
        .toList();
    if (idList.isEmpty) return videos;

    final statsById = <String, BulkVideoStatsEntry>{};
    for (var i = 0; i < idList.length; i += 100) {
      final end = i + 100 > idList.length ? idList.length : i + 100;
      final chunk = idList.sublist(i, end);
      final response = await client.getBulkVideoStats(chunk);
      statsById.addAll(response.stats);
    }

    if (statsById.isEmpty) return videos;

    return videos.map((video) {
      final stats = statsById[video.id];
      if (stats == null) return video;

      final mergedTags = <String, String>{...video.rawTags};
      // rawTags['loops'] means "archival Vine loop count"; only the
      // embedded_loops value qualifies — live computed loops do not.
      if (stats.embeddedLoops != null) {
        mergedTags['loops'] = stats.embeddedLoops!.toString();
      }
      final mergedViews = mergeNullableEngagementMax(
        int.tryParse(video.rawTags['views'] ?? ''),
        stats.views,
      );
      if (mergedViews != null) {
        mergedTags['views'] = mergedViews.toString();
      }
      if (stats.uniqueViewers != null) {
        mergedTags['unique_viewers'] = stats.uniqueViewers!.toString();
      }

      return video.copyWith(
        rawTags: mergedTags,
        originalLoops: stats.embeddedLoops ?? video.originalLoops,
        liveLoops: mergeNullableEngagementMax(video.liveLoops, stats.loops),
        originalLikes: video.originalLikes,
        originalComments: video.originalComments,
        originalReposts: video.originalReposts,
        nostrLikeCount: video.nostrLikeCount ?? stats.reactions,
        nostrCommentCount: video.nostrCommentCount ?? stats.comments,
        nostrRepostCount: video.nostrRepostCount ?? stats.reposts,
        proofSummary: laterProofSummary(video.proofSummary, stats.proofSummary),
      );
    }).toList();
  }

  Future<List<VideoEvent>> _hydrateAuthorVideosWithViewStatsEndpoint(
    List<VideoEvent> videos,
    FunnelcakeApiClient client,
  ) async {
    final videosMissingViews = videos
        .where(
          (video) => !_authorVideoHasTotalViews(video) && video.id.isNotEmpty,
        )
        .toList();
    if (videosMissingViews.isEmpty) return videos;

    final fetchedStats = <String, VideoViewStats>{};
    for (var i = 0; i < videosMissingViews.length; i += 12) {
      final end = i + 12 > videosMissingViews.length
          ? videosMissingViews.length
          : i + 12;
      final chunk = videosMissingViews.sublist(i, end);
      final stats = await Future.wait(
        chunk.map((video) => client.getVideoViewStats(video.id)),
      );
      for (var j = 0; j < chunk.length; j++) {
        fetchedStats[chunk[j].id] = stats[j];
      }
    }

    if (fetchedStats.isEmpty) return videos;

    return videos.map((video) {
      final stats = fetchedStats[video.id];
      if (stats == null) return video;
      final tags = <String, String>{...video.rawTags};
      if (!_authorVideoHasTotalViews(video) && stats.views != null) {
        tags['views'] = '${stats.views}';
      }
      if (!_authorVideoHasUniqueViewers(video) && stats.uniqueViewers != null) {
        tags['unique_viewers'] = '${stats.uniqueViewers}';
      }
      return video.copyWith(rawTags: tags);
    }).toList();
  }

  bool _authorVideoHasTotalViews(VideoEvent video) {
    final viewTags = [
      video.rawTags['views'],
      video.rawTags['view_count'],
      video.rawTags['total_views'],
    ];
    return _hasNumericValue(viewTags);
  }

  bool _authorVideoHasUniqueViewers(VideoEvent video) => _hasNumericValue([
    video.rawTags['unique_views'],
    video.rawTags['unique_viewers'],
  ]);

  bool _hasNumericValue(List<String?> values) {
    for (final value in values) {
      if (value == null) continue;
      final normalized = value.replaceAll(',', '').trim();
      if (normalized.isEmpty) continue;
      if (int.tryParse(normalized) != null) return true;
      if (double.tryParse(normalized) != null) return true;
    }
    return false;
  }

  /// Fetches a single video by event ID and enriches it with REST-side stats
  /// (loop counts, view counts) from the Funnelcake bulk-stats endpoint.
  ///
  /// Uses the cache→relay lookup of [getVideosByIds], then runs bulk-stats
  /// enrichment bounded by [_statsFetchTimeout] and content-filters the video
  /// with the proof verdict it carries.
  ///
  /// Returns `null` when the event is not found or fails content filtering.
  /// On a stats timeout the video is judged without hydrated stats rather
  /// than blocking the caller indefinitely, so a video that only the
  /// backend's proof verdict could let past "verified only" is dropped.
  ///
  /// Intended for code paths that fetch a single video by ID outside of a
  /// feed context: notification taps and `divine.video/video/:id` deep-links.
  Future<VideoEvent?> fetchVideoWithStats(String eventId) async {
    if (eventId.isEmpty) return null;
    final videos = await _getVideosByIds(
      [eventId],
      includeFeedShape: false,
      replaceInteractionCounts: true,
      statsTimeout: _statsFetchTimeout,
    );
    return videos.firstOrNull;
  }

  /// Resolves a video route identifier and returns the hydrated video.
  ///
  /// Supports raw event IDs, plain stable IDs / d-tags, and NIP-19
  /// `note1...`, `nevent1...`, and `naddr1...` references.
  ///
  /// Lookup order is tuned for `divine.video/video/<id>` deep-links: local
  /// cache → Funnelcake REST → relay queries. REST runs before the WebSocket
  /// fallback because it answers in <1s without waiting on relay connection
  /// state, and the hash in a divine.video share URL is the canonical
  /// d-tag/sha256 served by Funnelcake. Relay queries are kept as a fallback
  /// for events that only exist on user-configured personal relays.
  ///
  /// Each relay branch caps its own `queryEvents` call at [_routeRelayTimeout]
  /// (the only thing that can block on cold-start EOSE) and bounds bulk-stats
  /// hydration with [_statsFetchTimeout] (degrades to the unhydrated video
  /// rather than restalling the spinner). The orchestrator deliberately does
  /// not wrap the helpers themselves — a successful relay result followed by
  /// slow stats enrichment must not be killed as if the relay had hung.
  ///
  /// Returns `null` when every candidate came back empty without an error —
  /// a confirmed absence, an unparseable route ID, or relay-only lookups that
  /// returned nothing. Callers may render "not found" on `null`.
  ///
  /// [expectedAuthor] holds the lookup to that author; see
  /// [lookupVideoForRouteId] for the candidates it applies to.
  ///
  /// Throws:
  ///
  /// * [FunnelcakeException] when a lookup could not reach the API and neither
  ///   the relay fallbacks nor any [fallbackRouteIds] produced a video.
  ///   Absence was never established, so callers must offer a retry rather
  ///   than claim the video is missing.
  Future<VideoEvent?> fetchVideoWithStatsForRouteId(
    String routeId, {
    List<String> fallbackRouteIds = const [],
    String? expectedAuthor,
  }) {
    if (fallbackRouteIds.isNotEmpty) {
      return _fetchRouteVideo(routeId, fallbackRouteIds, expectedAuthor);
    }
    final key = (routeId, expectedAuthor);
    final current = _pendingRouteVideos[key];
    if (current != null) return current.withStats;
    final playable = Completer<VideoEvent?>();
    final withStats =
        _fetchRouteVideo(
          routeId,
          fallbackRouteIds,
          expectedAuthor,
          onPlayable: playable.complete,
        ).whenComplete(() {
          if (!playable.isCompleted) playable.complete(null);
          _pendingRouteVideos.remove(key);
        });
    _pendingRouteVideos[key] = (
      playable: playable.future,
      withStats: withStats,
    );
    return withStats;
  }

  final _pendingRouteVideos =
      <
        (String, String?),
        ({
          Future<VideoEvent?> playable,
          Future<VideoEvent?> withStats,
        })
      >{};

  /// Joins an active canonical card lookup before optional stats hydration.
  /// Never starts a lookup or returns data from a previous resolver instance.
  Future<VideoEvent?>? pendingPlayableRoute(
    String routeId, {
    String? expectedAuthor,
  }) => _pendingRouteVideos[(routeId, expectedAuthor)]?.playable;

  Future<VideoEvent?> _fetchRouteVideo(
    String routeId,
    List<String> fallbackRouteIds,
    String? expectedAuthor, {
    void Function(VideoEvent)? onPlayable,
  }) async {
    final result = await _lookupRoute(
      routeId,
      fallbackRouteIds: fallbackRouteIds,
      expectedAuthor: expectedAuthor,
      onPlayable: onPlayable,
    );
    return result is VideoRouteFound ? result.video : null;
  }

  /// Resolves a `/video/<route-id>` reference, distinguishing a video no
  /// source could supply from one the viewer's content filters removed.
  ///
  /// Both collapsed to null before, so a video that exists and plays —
  /// often the viewer's own — rendered as a permanent "video not found"
  /// with nothing naming the setting responsible and no way to act on it
  /// (#7892). Callers that only need the video keep using
  /// [fetchVideoWithStatsForRouteId].
  ///
  /// A hex route id is also looked up as a `d` tag, which any account can
  /// publish under, so a known author has to travel with it: every candidate
  /// is held to [expectedAuthor] when that is a hex pubkey, or otherwise to
  /// the author an author-named [routeId] (a coordinate or `naddr1`) names.
  /// Any other [expectedAuthor] value is ignored. A candidate that names a
  /// different author is skipped (#10384).
  ///
  /// An `naddr1` or `nevent1` is held to its exact identity — kind, author and
  /// `d` tag, or event id — by [VideoRouteRef.matchesEvent], and an `naddr1`
  /// skips the any-kind `d`-tag relay lookup.
  ///
  /// [onPlayable] is called at most once, with the first copy the viewer may
  /// play, usually before its stats have loaded. The lookup can still end in
  /// [VideoRouteHiddenByFilter] after that.
  ///
  /// Throws [ProofVerdictUnavailableException] when the content preferences
  /// would show the video only with a proof verdict the backend could not be
  /// asked for.
  Future<VideoRouteLookupResult> lookupVideoForRouteId(
    String routeId, {
    List<String> fallbackRouteIds = const [],
    String? expectedAuthor,
    void Function(VideoEvent video)? onPlayable,
  }) => _lookupRoute(
    routeId,
    fallbackRouteIds: fallbackRouteIds,
    expectedAuthor: expectedAuthor,
    onPlayable: onPlayable,
  );

  Future<VideoRouteLookupResult> _lookupRoute(
    String routeId, {
    required List<String> fallbackRouteIds,
    String? expectedAuthor,
    void Function(VideoEvent)? onPlayable,
  }) async {
    FunnelcakeException? apiFailure;
    final attempted = <String>{};
    final routeAuthor = NostrHexUtils.isValidPubkey(expectedAuthor)
        ? expectedAuthor!.toLowerCase()
        : VideoRouteRef.parse(routeId)?.addressablePubkey;

    // Any source may parse the video and then have it filtered; keep the
    // first so the caller can explain the outcome instead of guessing.
    VideoEvent? filtered;
    void onContentFiltered(VideoEvent video) => filtered ??= video;
    VideoEvent? unanswered;

    var announced = false;
    void announce(VideoEvent video) {
      if (announced) return;
      announced = true;
      onPlayable?.call(video);
    }

    // The content preferences judge each source's video with its proof
    // verdict attached, so a hidden copy lets the next source answer. One
    // they accept without the verdict can start playing first and finish
    // bulk-stats hydration in the background without abandoning slow
    // responses past [_statsFetchTimeout].
    Future<VideoRouteFound?> shown(VideoEvent video) async {
      final initialJudged = _judgedBySettings(video, includeFeedShape: false);
      final playable = initialJudged.visible;
      if (playable != null) {
        announce(playable);
      } else if (!initialJudged.shownIfVerified) {
        onContentFiltered(video);
        return null;
      }

      final client = _funnelcakeApiClient;
      if (video.id.isEmpty || client == null || !client.isAvailable) {
        if (playable != null) return VideoRouteFound(playable);
        unanswered ??= video;
        return null;
      }

      final result = await _hydrateRouteVideoProgressively(
        client,
        video,
        playable: playable,
        onContentFiltered: onContentFiltered,
        onUnanswered: (item) => unanswered ??= item,
      );
      if (result != null) announce(result.video);
      return result;
    }

    for (final candidateRouteId in [routeId, ...fallbackRouteIds]) {
      if (!attempted.add(candidateRouteId)) continue;
      try {
        final found = await _fetchVideoForSingleRouteId(
          candidateRouteId,
          routeAuthor: routeAuthor,
          shown: shown,
        );
        if (found != null) return found;
      } on FunnelcakeException catch (e) {
        // Keep going: a fallback route is a different query shape (an
        // author-scoped addressable resolves against relays alone) and can
        // still answer while the API is unreachable.
        apiFailure ??= e;
      }
    }

    // Every candidate is exhausted here and nowhere else: the per-candidate
    // helper cannot tell a miss that a later fallback rescues from a net
    // failure, so it reports at INFO and this is the only WARNING.
    Log.warning(
      'Route lookup failed for every candidate: ${attempted.join(', ')}',
      name: 'VideosRepository',
      category: LogCategory.video,
    );

    // A rejected copy that already plays comes down even when another source
    // failed or left its verdict open: a retry would leave it on screen.
    final hiddenAfterPlaying = filtered;
    if (announced && hiddenAfterPlaying != null) {
      return VideoRouteHiddenByFilter(hiddenAfterPlaying);
    }

    final failure = apiFailure;
    if (failure != null) throw failure;

    // A revision hidden only for want of a verdict the backend could not be
    // asked for may be shown on retry, whatever the settings hid elsewhere.
    if (unanswered != null) throw const ProofVerdictUnavailableException();
    final hidden = filtered;
    if (hidden != null) return VideoRouteHiddenByFilter(hidden);

    return const VideoRouteMissing();
  }

  Future<VideoRouteFound?> _fetchVideoForSingleRouteId(
    String routeId, {
    required Future<VideoRouteFound?> Function(VideoEvent video) shown,
    String? routeAuthor,
  }) async {
    final candidate = VideoRouteRef.parse(routeId);
    if (candidate == null) {
      Log.warning(
        'Route lookup could not parse route id: $routeId',
        name: 'VideosRepository',
        category: LogCategory.video,
      );
      return null;
    }

    // A lookup held to one author never answers with another's video, so a
    // candidate naming a different author cannot satisfy it.
    final ownAuthor = candidate.addressablePubkey;
    if (ownAuthor != null && routeAuthor != null && ownAuthor != routeAuthor) {
      Log.info(
        'Route lookup skipped $routeId: it names a different author than '
        'the lookup is held to (${pubkeyForLogs(routeAuthor)})',
        name: 'VideosRepository',
        category: LogCategory.video,
      );
      return null;
    }
    final author = ownAuthor ?? routeAuthor;

    // Sources that answered "no", in the order they were tried. A null from
    // this method renders a permanent "video not found", so the misses are
    // reported alongside whichever source finally answered — otherwise the
    // failure is indistinguishable from the video genuinely not existing.
    final missed = <String>[];

    // A copy the viewer's settings hide counts as a miss, so the next copy
    // or source can answer with a video they show.
    Future<VideoRouteFound?> resolved(
      String source,
      List<VideoEvent> found,
    ) async {
      VideoRouteFound? matched;
      for (final copy in found) {
        matched = await shown(copy);
        if (matched != null) break;
      }
      if (matched == null) {
        missed.add(found.isEmpty ? source : '$source=hidden');
        return null;
      }
      Log.info(
        'Route lookup resolved $routeId via $source'
        '${missed.isEmpty ? '' : ' (missed: ${missed.join(', ')})'}',
        name: 'VideosRepository',
        category: LogCategory.video,
      );
      return matched;
    }

    final cached = await _fetchRouteVideoFromLocalCache(
      candidate,
      author: author,
    );
    if (await resolved('localCache', cached) case final video?) return video;

    FunnelcakeException? apiFailure;
    // Event id first: the hex branch of `parse` lowercases it and keeps the
    // caller's original case in `stableId`, and the REST route is case
    // sensitive — an upper-case hex id 404s there. Preferring `stableId`
    // therefore skipped this fast path for any link that was not already
    // lowercase. An addressable reference has no event id, so it still
    // resolves by d tag. Matches the order `_fetchRouteVideoFromLocalCache`
    // already uses.
    final funnelcakeRouteId = candidate.eventId ?? candidate.stableId;
    if (funnelcakeRouteId != null) {
      try {
        final byFunnelcake = await _fetchVideoFromRouteApi(
          funnelcakeRouteId,
          expectedPubkey: author,
          expectedRoute: candidate,
          permissive: true,
        );
        if (await resolved('funnelcake', [?byFunnelcake]) case final video?) {
          return video;
        }
      } on FunnelcakeException catch (e, stackTrace) {
        Log.error(
          'Funnelcake route lookup failed; falling back to relay',
          name: 'VideosRepository',
          category: LogCategory.video,
          error: e,
          stackTrace: stackTrace,
        );
        missed.add('funnelcake=error');
        apiFailure = e;
      }
    }

    if (candidate.eventId != null) {
      final byEventId = await _fetchRouteVideoByEventIdFromRelay(
        candidate.eventId!,
        author: author,
      );
      if (await resolved('relayEventId', byEventId) case final video?) {
        return video;
      }
    }

    if (candidate.addressableId != null) {
      final byAddressable = await _fetchAddressableVideoFromRelay(
        candidate.addressableId!,
      );
      if (await resolved('relayAddressable', byAddressable) case final video?) {
        return video;
      }
    }

    if (candidate.stableId != null && !candidate.isNaddr) {
      final byStableId = await _fetchVideoByStableIdFromRelay(
        candidate.stableId!,
        author: author,
      );
      if (await resolved('relayStableId', byStableId) case final video?) {
        return video;
      }
    }

    Log.info(
      'Route lookup exhausted every source for $routeId '
      '(eventId=${candidate.eventId}, '
      'addressableId=${candidate.addressableId}, '
      'stableId=${candidate.stableId}, '
      'heldToAuthor=${pubkeyForLogs(author, whenNull: 'none')}); '
      'missed: ${missed.join(', ')}',
      name: 'VideosRepository',
      category: LogCategory.video,
    );

    // Nothing answered. When the API was unreachable we cannot claim the video
    // is missing: null renders a permanent "could be gone, out of reach, or
    // hidden by your settings" for a video the API serves fine once the
    // connection recovers. A confirmed 404 still returns null below.
    if (apiFailure != null) throw apiFailure;

    return null;
  }

  /// Fetches stats for a single video.
  ///
  /// Returns null if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<VideoStats?> getVideoStats(String eventId) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getVideoStats(eventId);
  }

  /// Fetches view count for a single video.
  ///
  /// Returns null if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<int?> getVideoViews(String eventId) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getVideoViews(eventId);
  }

  /// Fetches the REST rows for [eventIds], keyed by event id, in as few
  /// requests as the server allows.
  ///
  /// Bulk results apply feed visibility filters, so an omitted id is checked
  /// through exact-event stats before being treated as missing. Ids neither
  /// endpoint knows are absent. Returns null if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<Map<String, VideoStats>?> getVideoStatsByIds(
    List<String> eventIds,
  ) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) return null;

    final rows = <String, VideoStats>{};
    const batchSize = FunnelcakeApiClient.maxVideosPerBulkRequest;
    for (var start = 0; start < eventIds.length; start += batchSize) {
      final end = min(start + batchSize, eventIds.length);
      final batch = await client.getVideosByIds(eventIds.sublist(start, end));
      for (final row in batch) {
        rows[row.id] = row;
      }
      for (final id in eventIds.sublist(start, end)) {
        if (rows.containsKey(id)) continue;
        final row = await client.getVideoStats(id);
        if (row != null) rows[id] = row;
      }
    }
    return rows;
  }

  /// Fetches bulk video stats for multiple event IDs.
  ///
  /// Returns null if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<BulkVideoStatsResponse?> getBulkVideoStats(
    List<String> eventIds,
  ) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getBulkVideoStats(eventIds);
  }

  /// Fetches discovery following an opened video, using For You for now.
  ///
  /// An opaque [cursor] continues recommendations. When recommendations fall
  /// back to popular videos, a synthetic fallback cursor keeps pagination
  /// alive so later pages can page popular videos and retry recommendations
  /// after a temporary fallback.
  ///
  /// Every opened video starts its own discovery, so the first page is always
  /// fetched rather than read from the For You tab's cached first page, which
  /// would replay the same videos after each opened video. It neither reads
  /// nor replaces that cache, and keeps the For You session seed, so the tab
  /// itself is undisturbed. Like the tab, it leaves out videos the viewer has
  /// already seen.
  Future<HomeFeedResult> getVideoDiscoveryPage({
    required String? userPubkey,
    int limit = _defaultLimit,
    String? cursor,
    String? seedVideoId,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) => _recommendedVideos(
    userPubkey: userPubkey,
    limit: limit,
    cursor: cursor,
    seedVideoId: seedVideoId,
    skipCache: false,
    revalidate: false,
    preferredLanguages: preferredLanguages,
    viewerCountry: viewerCountry,
    useFirstPageCache: false,
    readsFirstPageRestInBackground: false,
  );

  /// Fetches For You videos from the recommendations endpoint.
  ///
  /// The first page returns as soon as it has a video the viewer has not
  /// seen, so an empty feed fills without waiting for a second request. The
  /// rest of that page is read in the background, and the request for the
  /// page after it receives that read.
  ///
  /// - [skipCache]: Full manual refresh — bypasses the in-memory first-page
  ///   cache and draws a new recommendation session seed, so the first page
  ///   is reshuffled while later pages stay consistent with it.
  /// - [revalidate]: Bypasses the in-memory first-page cache read only and
  ///   keeps the current recommendation session seed, so session-start
  ///   revalidation refetches the first page without reshuffling the
  ///   session.
  /// - If a refresh or revalidation fails and the fallback has no videos or
  ///   continuation, the original [FunnelcakeException] reaches the caller.
  /// - [readFirstPageRestInBackground]: Pass `false` where more videos load
  ///   only on scroll, so a short first page would stay short. The first page
  ///   then reads on until half of it is unseen, and a short first page left
  ///   in the cache by an early return is fetched again.
  Future<HomeFeedResult> getRecommendedVideos({
    required String? userPubkey,
    int limit = _defaultLimit,
    int? until,
    String? cursor,
    String? seedVideoId,
    String? sessionTopics,
    bool skipCache = false,
    bool revalidate = false,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
    bool readFirstPageRestInBackground = true,
  }) => _recommendedVideos(
    userPubkey: userPubkey,
    limit: limit,
    until: until,
    cursor: cursor,
    seedVideoId: seedVideoId,
    sessionTopics: sessionTopics,
    skipCache: skipCache,
    revalidate: revalidate,
    preferredLanguages: preferredLanguages,
    viewerCountry: viewerCountry,
    useFirstPageCache: true,
    readsFirstPageRestInBackground: readFirstPageRestInBackground,
  );

  /// Loads a For You page; [useFirstPageCache] gates both reading and writing
  /// the tab's in-memory first page. With [readsFirstPageRestInBackground], a
  /// first page returns once it has an unseen video and reads the rest of its
  /// page ahead for the next request.
  Future<HomeFeedResult> _recommendedVideos({
    required String? userPubkey,
    required int limit,
    required bool skipCache,
    required bool revalidate,
    required List<String> preferredLanguages,
    required String? viewerCountry,
    required bool useFirstPageCache,
    required bool readsFirstPageRestInBackground,
    int? until,
    String? cursor,
    String? seedVideoId,
    String? sessionTopics,
  }) async {
    final effectiveUserPubkey =
        userPubkey ??
        (_nostrClient.publicKey.isNotEmpty ? _nostrClient.publicKey : null);
    final preferenceCacheSuffix = _popularPreferenceCacheSuffix(
      preferredLanguages: preferredLanguages,
    );
    final cacheKey =
        'recommended:${effectiveUserPubkey ?? 'anonymous'}'
        '$preferenceCacheSuffix';
    if (useFirstPageCache &&
        !skipCache &&
        !revalidate &&
        until == null &&
        cursor == null) {
      final cached = _inMemoryFeedCache?.get(cacheKey);
      if (cached != null) {
        await _prepareSeenVideos(cached.videos);
        final visible = _filterSavedRecommendationPage(cached);
        // Fetch again if the cached page no longer has a visible video.
        // A first page that returned early serves only callers that return
        // early too.
        if (visible.videos.isNotEmpty &&
            (readsFirstPageRestInBackground || !cached.returnedEarly)) {
          return visible;
        }
      }
    }

    final decodedFallback = _decodeRecommendedFallbackCursor(cursor);
    final isFallbackContinuation = decodedFallback.isFallback;
    // The home and discovery feeds share this repository. Keep retry seeds
    // with the continuation that produced them.
    final effectiveSeedVideoId = seedVideoId ?? decodedFallback.seedVideoId;
    final effectiveUntil = isFallbackContinuation
        ? decodedFallback.until
        : until;
    final isFirstPage = until == null && cursor == null;
    final requestSeed = skipCache && isFirstPage
        ? generateRecommendationSessionSeed()
        : _recommendationSessionSeed;

    if (decodedFallback.recommendationsExhausted ||
        effectiveUserPubkey == null ||
        _funnelcakeApiClient == null ||
        !_funnelcakeApiClient.isAvailable) {
      return _popularVideosInsteadOfRecommendations(
        reason: decodedFallback.recommendationsExhausted
            ? 'recommendation session exhausted'
            : 'recommendations unavailable',
        limit: limit,
        until: effectiveUntil,
        skipCache: skipCache || isFallbackContinuation,
        revalidate: revalidate,
        recommendationsExhausted: decodedFallback.recommendationsExhausted,
        seedVideoId: effectiveSeedVideoId,
      );
    }

    // Fallback continuation retries recommendations with a fresh cursor first
    // so the feed recovers personalized ranking once a transient failure
    // clears. If recommendations fail or return nothing unseen, continue the
    // popular stream from `effectiveUntil`.
    final recommendationCursor = isFallbackContinuation
        ? null
        : (cursor ?? until?.toString());
    _RecommendationPageKey pageKey(String? pageCursor) => (
      cacheKey: sessionTopics == null ? cacheKey : '$cacheKey:$sessionTopics',
      cursor: pageCursor,
      limit: limit,
      seed: requestSeed,
      seedVideoId: effectiveSeedVideoId,
      viewerCountry: viewerCountry,
    );

    // Reads the page at [pageCursor], asking for [requestLimit] candidates
    // first. With [readsRestInBackground] it returns once it has an unseen
    // video and reads the rest of the page ahead, by the next page's cursor.
    Future<HomeFeedResult> readPage(
      String? pageCursor,
      int requestLimit, {
      required bool readsRestInBackground,
    }) async {
      final response = await _fetchRecommendationsPage(
        sessionTopics: sessionTopics,
        pubkey: effectiveUserPubkey,
        limit: requestLimit,
        cursor: pageCursor,
        seed: requestSeed,
        seedVideoId: effectiveSeedVideoId,
        preferredLanguages: preferredLanguages,
        viewerCountry: viewerCountry,
      );
      return _buildRecommendedVideosResult(
        response: response,
        pubkey: effectiveUserPubkey,
        limit: limit,
        requestSeed: requestSeed,
        recommendationCursor: pageCursor,
        seedVideoId: effectiveSeedVideoId,
        preferredLanguages: preferredLanguages,
        viewerCountry: viewerCountry,
        readRestInBackground: readsRestInBackground
            ? (nextCursor, nextLimit) => _readRecommendationsAhead(
                pageKey(nextCursor),
                () => readPage(
                  nextCursor,
                  nextLimit,
                  readsRestInBackground: false,
                ),
              )
            : null,
      );
    }

    late final HomeFeedResult result;
    try {
      Future<HomeFeedResult> fetchPage() async {
        final readAhead = _takeRecommendationsReadAhead(
          pageKey(recommendationCursor),
        );
        // Videos seen, blocked or deleted since the read are left out, as
        // for the cached first page. If that leaves none, the page is read
        // again so the walk can go on from its cursor; a read that found
        // nothing is final.
        if (readAhead != null) {
          try {
            final page = await readAhead;
            final visible = _filterSavedRecommendationPage(page);
            if (visible.videos.isNotEmpty || page.videos.isEmpty) {
              return visible;
            }
          } on FunnelcakeException {
            // The read failed after this request took it, so this request
            // sends its own, as when the failure landed before.
          }
        }
        return readPage(
          recommendationCursor,
          limit,
          readsRestInBackground: readsFirstPageRestInBackground && isFirstPage,
        );
      }

      result = await (isFirstPage
          ? _joinRecommendationFirstPage((
              page: pageKey(null),
              readsRestInBackground: readsFirstPageRestInBackground,
            ), fetchPage)
          : fetchPage());
    } on FunnelcakeException catch (e) {
      final isInvalidCursor =
          recommendationCursor != null &&
          e is FunnelcakeApiException &&
          e.statusCode == 400;
      final fallback = await _popularVideosInsteadOfRecommendations(
        reason: isInvalidCursor
            ? 'cursor rejected (400): $e'
            : isFallbackContinuation
            ? 'recommendations retry failed: $e'
            : recommendationCursor != null
            ? 'recommendations page failed: $e'
            : 'first page failed: $e',
        limit: limit,
        until: effectiveUntil,
        skipCache:
            skipCache || isFallbackContinuation || recommendationCursor != null,
        revalidate: revalidate,
        // Once a multi-page session fails mid-pagination, stay in popular
        // pagination rather than restarting recommendations from page 1 with
        // the same session seed.
        recommendationsExhausted:
            recommendationCursor != null && !isInvalidCursor,
        seedVideoId: effectiveSeedVideoId,
      );
      // A failed refresh with no fallback would replace the visible feed
      // and its cursor with an empty page. As with pagination, let callers
      // retain their last good page and retry when connectivity returns.
      final refreshing = isFirstPage && (skipCache || revalidate);
      if ((recommendationCursor != null || refreshing) &&
          !isInvalidCursor &&
          fallback.videos.isEmpty &&
          fallback.hasMore != true) {
        rethrow;
      }
      return fallback;
    }

    if (result.videos.isEmpty) {
      return _popularVideosInsteadOfRecommendations(
        reason: 'no recommendations survived filtering',
        priorReasons: result.hiddenReasons,
        limit: limit,
        until: effectiveUntil,
        skipCache: skipCache || isFallbackContinuation,
        revalidate: revalidate,
        seedVideoId: effectiveSeedVideoId,
      );
    }

    final isTerminalPage =
        result.hasMore != true || result.paginationCursor == null;
    if (isFirstPage) {
      _recommendationSessionSeed = requestSeed;
    }

    // Even if an older server reports a terminal page with no next cursor,
    // keep For You paginated via a fallback continuation cursor so the viewer
    // never hits a dead end.
    final continuousResult = !isTerminalPage
        ? result
        : HomeFeedResult(
            videos: result.videos,
            videoListSources: result.videoListSources,
            listOnlyVideoIds: result.listOnlyVideoIds,
            consumedItemCount: result.consumedItemCount,
            nextCursor: result.nextCursor,
            // Keep the last recommendation batch and continue the popular
            // stream at its saved position. Restarting would replay page one.
            paginationCursor: _encodeRecommendedFallbackCursor(
              effectiveUntil,
              recommendationsExhausted: true,
            ),
            hasMore: true,
            recommendationPageCount: result.recommendationPageCount,
            followingPageCount: result.followingPageCount,
          );

    if (useFirstPageCache && until == null && cursor == null) {
      _inMemoryFeedCache?.set(cacheKey, continuousResult);
    }
    return continuousResult;
  }

  /// First pages of recommendations still in flight, by request.
  ///
  /// Home asks for the first page again while its start-up read of that page
  /// is still running: the cached window it serves first has no cursor. Both
  /// would send the same request, so the second joins the first. A first page
  /// that returns early and one that reads on build different results, so
  /// only requests with the same walk join.
  final _pendingRecommendationFirstPages =
      <
        ({_RecommendationPageKey page, bool readsRestInBackground}),
        Future<HomeFeedResult>
      >{};

  Future<HomeFeedResult> _joinRecommendationFirstPage(
    ({_RecommendationPageKey page, bool readsRestInBackground}) key,
    Future<HomeFeedResult> Function() fetch,
  ) {
    final pending = _pendingRecommendationFirstPages[key];
    if (pending != null) return pending;
    // Not `remove`: it returns this very future, which `whenComplete` would
    // then wait for.
    final request = fetch().whenComplete(
      () => _pendingRecommendationFirstPages.removeWhere(
        (pendingKey, _) => pendingKey == key,
      ),
    );
    _pendingRecommendationFirstPages[key] = request;
    return request;
  }

  /// The rest of a first page of For You, read in the background, and the
  /// request for the next page it answers. Only the latest read is kept.
  ({_RecommendationPageKey key, Future<HomeFeedResult> page})?
  _recommendationsReadAhead;

  void _readRecommendationsAhead(
    _RecommendationPageKey key,
    Future<HomeFeedResult> Function() read,
  ) {
    final page = read();
    _recommendationsReadAhead = (key: key, page: page);
    // A failed read is dropped, so the request for this page sends its own
    // instead of receiving an old failure.
    unawaited(
      page.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_recommendationsReadAhead?.page, page)) {
            _recommendationsReadAhead = null;
          }
        },
      ),
    );
  }

  /// The page read ahead for [key], handed out once.
  Future<HomeFeedResult>? _takeRecommendationsReadAhead(
    _RecommendationPageKey key,
  ) {
    final readAhead = _recommendationsReadAhead;
    if (readAhead == null || readAhead.key != key) return null;
    _recommendationsReadAhead = null;
    return readAhead.page;
  }

  /// Serves popular videos when the For You feed cannot be personalized.
  ///
  /// Returns a synthetic fallback cursor so For You stays paginated: the next
  /// `loadMore` continues by timestamp and can retry recommendations if the
  /// recommendation session has not already been exhausted.
  Future<HomeFeedResult> _popularVideosInsteadOfRecommendations({
    required String reason,
    required int limit,
    required int? until,
    required bool skipCache,
    required bool revalidate,
    Set<FeedHiddenReason> priorReasons = const {},
    bool recommendationsExhausted = false,
    String? seedVideoId,
  }) async {
    Log.warning(
      'For You falling back to popular videos: $reason',
      name: 'VideosRepository',
      category: LogCategory.video,
    );
    final hiddenReasons = {...priorReasons};
    final collected = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    var pageUntil = until;
    int? nextUntil;
    var pageCount = 0;

    while (true) {
      pageCount++;
      final page = await _legacyPopularPage(
        hiddenReasons: hiddenReasons,
        limit: limit,
        until: pageUntil,
        // This legacy, no-variant popular call has no heavier refresh
        // semantics, so revalidation bypasses its cache like manual refresh.
        skipCache: skipCache || revalidate || pageUntil != null,
      );
      final popular = page.videos;
      final sourceOldest = page.sourceOldest;
      if (sourceOldest == null) {
        nextUntil = null;
        break;
      }

      // Funnelcake switches from ranking to recency on timestamp requests.
      // Start that walk at the catalog head, since every ranked item could
      // be an archive clip. Subsequent pages advance on their own timestamps.
      // A page with nothing left to show, for example every video by someone
      // the viewer blocked, advances on the timestamps of what it left out.
      final oldest = popular.isEmpty
          ? sourceOldest
          : popular.map((video) => video.createdAt).reduce(min);
      final candidateNextUntil = pageUntil == null
          ? DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1
          // Funnelcake's before bound is exclusive. Only subtract a second
          // when a page from an inclusive source failed to move the cursor.
          : oldest < pageUntil
          ? oldest
          : pageUntil - 1;
      nextUntil = candidateNextUntil > 0 ? candidateNextUntil : null;

      // A first page can come from the session's cache, read before the
      // viewer blocked someone or a video was deleted.
      await _prepareSeenVideos(popular);
      final visible = _withoutHiddenVideos(popular);
      _appendUniqueVideos(
        collected,
        _withoutSeenVideos(visible),
        seenVideoKeys: seenVideoKeys,
      );

      // Keep walking when the current filters remove the whole page.
      if (collected.isNotEmpty ||
          pageCount >= maxSeenOnlyFeedPages ||
          nextUntil == null) {
        break;
      }
      pageUntil = nextUntil;
    }

    return HomeFeedResult(
      videos: collected,
      hiddenReasons: collected.isEmpty
          ? Set.unmodifiable(hiddenReasons)
          : const {},
      paginationCursor: nextUntil == null
          ? null
          : _encodeRecommendedFallbackCursor(
              nextUntil,
              recommendationsExhausted: recommendationsExhausted,
              seedVideoId: collected.lastOrNull?.id ?? seedVideoId,
            ),
      hasMore: nextUntil != null,
    );
  }

  Future<RecommendationsResponse> _fetchRecommendationsPage({
    required String pubkey,
    required int limit,
    required String? cursor,
    required String seed,
    required List<String> preferredLanguages,
    required String? viewerCountry,
    String? seedVideoId,
    String? sessionTopics,
  }) => _funnelcakeApiClient!.getRecommendations(
    pubkey: pubkey,
    limit: limit,
    cursor: cursor,
    seed: seed,
    seedVideoId: seedVideoId,
    sessionTopics: sessionTopics,
    preferredLanguages: preferredLanguages,
    viewerCountry: viewerCountry,
  );

  /// Builds a page from [response], reading further pages until half of
  /// [limit] is unseen. With [readRestInBackground] the page returns once it
  /// has an unseen video, and the callback receives the cursor and size of
  /// the request that continues it.
  Future<HomeFeedResult> _buildRecommendedVideosResult({
    required RecommendationsResponse response,
    required String pubkey,
    required int limit,
    required String requestSeed,
    required String? recommendationCursor,
    required List<String> preferredLanguages,
    required String? viewerCountry,
    String? seedVideoId,
    void Function(String cursor, int limit)? readRestInBackground,
  }) async {
    // Recommendation responses can carry the same addressable video more than
    // once in a page: the server's emitted-id cursor dedupes by event id, so a
    // republished coordinate (same kind:pubkey:d-tag, fresh event id) slips
    // through. Dedupe by feedDedupKey here — as getNewVideos already does — so
    // the forYou feed never shows the same video twice.
    final videos = <VideoEvent>[];
    final seenVideoKeys = <String>{};
    final hiddenReasons = <FeedHiddenReason>{};
    var currentResponse = response;
    var nextCursor = currentResponse.nextCursor;
    var hasMore = currentResponse.hasMore;
    var fetchedCursor = recommendationCursor;
    var pageCount = 1;
    var candidatesRead = 0;
    // Funnelcake leaves out only videos watched to 75%, so a page can come
    // back mostly seen here. Stopping at the first unseen video left loads
    // with one or two new videos, so read on until half a page is unseen.
    // The walk reads at most the candidates it did when every page was one
    // [limit] long, in fewer and larger requests.
    final minUnseen = max(1, limit ~/ 2);
    final candidateBudget = maxSeenOnlyFeedPages * limit;
    var returnedEarly = false;

    while (true) {
      await _seenVideoLookup?.ensurePage(
        currentResponse.videos.map((video) => video.id),
      );
      candidatesRead += currentResponse.videos.length;
      // A block or deletion can arrive during the fetch. Release hidden
      // videos' keys before merging so a newer revision can take their place.
      final previousCount = videos.length;
      videos.removeWhere((video) {
        if (!_isBlockedOrDeleted(video)) return false;
        seenVideoKeys.remove(video.feedDedupKey);
        return true;
      });
      final keptEarlierVideos = videos.length == previousCount;
      _appendUniqueVideos(
        videos,
        _transformVideoStats(
          currentResponse.videos,
          hiddenReasons: hiddenReasons,
        ),
        seenVideoKeys: seenVideoKeys,
      );

      final unseenCount = videos.where((video) => !_wasSeen(video)).length;
      if ((videos.isEmpty && currentResponse.videos.isEmpty) ||
          unseenCount >= minUnseen ||
          // Stop on a short usable page if there is no seen filter or nothing
          // was filtered. A nonempty batch filtered to zero can still advance.
          (unseenCount > 0 &&
              (_seenVideoLookup == null ||
                  (keptEarlierVideos && unseenCount == videos.length))) ||
          candidatesRead >= candidateBudget ||
          pageCount >= maxSeenOnlyFeedPages ||
          !hasMore ||
          nextCursor == null ||
          nextCursor == fetchedCursor) {
        break;
      }
      if (readRestInBackground != null && unseenCount > 0) {
        // Show what is unseen now. The request continuing the page is sized
        // for a whole half page, since it becomes the next page.
        readRestInBackground(
          nextCursor,
          _nextRecommendationPageLimit(
            limit: limit,
            missingUnseen: minUnseen,
            candidates: videos.length,
            unseen: unseenCount,
            remainingBudget: candidateBudget,
          ),
        );
        returnedEarly = true;
        break;
      }

      fetchedCursor = nextCursor;
      try {
        currentResponse = await _fetchRecommendationsPage(
          pubkey: pubkey,
          limit: _nextRecommendationPageLimit(
            limit: limit,
            missingUnseen: minUnseen - unseenCount,
            candidates: videos.length,
            unseen: unseenCount,
            remainingBudget: candidateBudget - candidatesRead,
          ),
          cursor: fetchedCursor,
          seed: requestSeed,
          seedVideoId: seedVideoId,
          preferredLanguages: preferredLanguages,
          viewerCountry: viewerCountry,
        );
      } on FunnelcakeException catch (e) {
        // Eligibility may have changed during the failed fetch. Propagate
        // the error when there is nothing to show so the caller can retry.
        final remainingUnseen = videos
            .where((video) => !_isBlockedOrDeleted(video) && !_wasSeen(video))
            .length;
        if (remainingUnseen == 0) rethrow;
        // The page already has new videos: show them, and resume from the
        // last cursor the server answered.
        Log.warning(
          'For You recommendations top-up failed, keeping '
          '$remainingUnseen unseen videos: $e',
          name: 'VideosRepository',
          category: LogCategory.video,
        );
        break;
      }
      pageCount++;
      nextCursor = currentResponse.nextCursor;
      hasMore = currentResponse.hasMore;
    }

    // A batch read before a later one was filtered when it arrived. Someone
    // blocked or a video deleted while the walk waited is left out now.
    final shown = _withoutSeenVideos(_withoutHiddenVideos(videos));
    return HomeFeedResult(
      videos: shown,
      hiddenReasons: shown.isEmpty ? Set.unmodifiable(hiddenReasons) : const {},
      paginationCursor: nextCursor,
      hasMore: hasMore,
      recommendationPageCount: pageCount,
      returnedEarly: returnedEarly,
    );
  }

  /// Sizes the next recommendations page so that, at the share of candidates
  /// the seen filter has kept so far, it brings [missingUnseen] more unseen
  /// videos, between [limit] and the largest page Funnelcake serves.
  static int _nextRecommendationPageLimit({
    required int limit,
    required int missingUnseen,
    required int candidates,
    required int unseen,
    required int remainingBudget,
  }) {
    final estimate = (missingUnseen * candidates / max(unseen, 1)).ceil();
    final ceiling = max(limit, _maxRecommendationPageLimit);
    return min(min(max(estimate, limit), ceiling), remainingBudget);
  }

  /// Whether a video by someone else was seen within
  /// [seenVideoExclusionWindow].
  bool _wasSeen(VideoEvent video) {
    final lookup = _seenVideoLookup;
    final viewerPubkey = _currentViewerPubkey;
    final isOwnVideo =
        viewerPubkey != null &&
        viewerPubkey.isNotEmpty &&
        video.pubkey == viewerPubkey;
    return !isOwnVideo &&
        lookup != null &&
        video.id.isNotEmpty &&
        lookup.wasSeenRecently(video.id, within: seenVideoExclusionWindow);
  }

  Future<void>? _prepareSeenVideos(List<VideoEvent> videos) =>
      _seenVideoLookup?.ensurePage(videos.map((video) => video.id));

  /// [videos] without the ones the viewer has already seen, order kept.
  List<VideoEvent> _withoutSeenVideos(List<VideoEvent> videos) =>
      filterOutRecentlySeenVideos(
        videos,
        seenVideoLookup: _seenVideoLookup,
        viewerPubkey: _currentViewerPubkey,
        retainAllWhenAllSeen: false,
      );

  /// Rechecks a saved page for blocks, deletions and recently seen videos,
  /// retaining its pagination and attribution.
  HomeFeedResult _filterSavedRecommendationPage(HomeFeedResult result) {
    final visible = _withoutSeenVideos(_withoutHiddenVideos(result.videos));
    return visible.length == result.videos.length
        ? result
        : result.withVideos(visible);
  }

  /// [videos] without those by blocked authors and those known deleted.
  List<VideoEvent> _withoutHiddenVideos(List<VideoEvent> videos) => [
    for (final video in videos)
      if (!_isBlockedOrDeleted(video)) video,
  ];

  bool _isBlockedOrDeleted(VideoEvent video) =>
      isBlocked(video) || isVideoKnownDeleted(video);

  /// Fetches personalized video recommendations.
  ///
  /// Returns null if Funnelcake API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<RecommendationsResponse?> getRecommendations({
    required String pubkey,
    int limit = 20,
    String fallback = 'popular',
    String? category,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getRecommendations(
      pubkey: pubkey,
      limit: limit,
      fallback: fallback,
      category: category,
      preferredLanguages: preferredLanguages,
      viewerCountry: viewerCountry,
    );
  }

  /// Returns a hydrated video from local storage when either the candidate's
  /// event id or stable id (d-tag) hits the cache.
  ///
  /// Shared links should be able to reopen a video on a cold start before the
  /// relay layer has finished connecting and before the REST fallback returns.
  /// A lookup held to an [author] stays author-scoped even through this fast
  /// path: a same-d-tag cache hit from another creator must fall through to
  /// the author-filtered relay lookup instead of satisfying the route.
  Future<List<VideoEvent>> _fetchRouteVideoFromLocalCache(
    VideoRouteRef candidate, {
    String? author,
  }) async {
    if (_localStorage == null) return const [];

    final candidates = <Event>[];

    if (candidate.eventId != null && candidate.eventId!.isNotEmpty) {
      candidates.addAll(
        await _localStorage.getEventsByIds([candidate.eventId!]),
      );
    }

    if (candidates.isEmpty &&
        candidate.stableId != null &&
        candidate.stableId!.isNotEmpty) {
      candidates.addAll(
        await _localStorage.getEventsByDTag(candidate.stableId!),
      );
    }

    candidates.removeWhere((event) {
      if (author != null && event.pubkey != author) return true;
      if (candidate.matchesEvent(event)) return false;
      _logRouteIdentityMismatch('cached', event, candidate);
      return true;
    });

    return [
      for (final video in _routeVideosNewestFirst(candidates))
        _applyCachedHydratedStats(video),
    ];
  }

  /// Hydrates a route-resolved [video] with live bulk stats without discarding
  /// the in-flight request when [_statsFetchTimeout] fires.
  ///
  /// Always replaces cached interaction counts so stale publish-time zeros
  /// (including `'views': '0'` and `0` counts) are overwritten with live
  /// server totals. When [playable] is non-null and the request exceeds
  /// [_statsFetchTimeout] or schedules a transient retry, returns
  /// [VideoRouteFound] with a live [VideoRouteFound.hydration] continuation so
  /// callers can render immediately and update once stats arrive. When
  /// [playable] is null (the viewer's settings require a verified proof verdict
  /// first), a timeout or failed request reports [onUnanswered] so the route
  /// still throws [ProofVerdictUnavailableException].
  Future<VideoRouteFound?> _hydrateRouteVideoProgressively(
    FunnelcakeApiClient client,
    VideoEvent video, {
    required VideoEvent? playable,
    required void Function(VideoEvent video) onContentFiltered,
    required void Function(VideoEvent video) onUnanswered,
  }) async {
    final hydrationCompleter = Completer<VideoRouteLookupResult?>();
    final race = Completer<VideoRouteFound?>();
    Timer? timer;

    VideoRouteLookupResult evaluate(
      VideoEvent candidate, {
      required bool answered,
    }) {
      final judged = _judgedBySettings(candidate, includeFeedShape: false);
      if (judged.visible case final shown?) {
        return VideoRouteFound(shown);
      }
      if (!answered && judged.shownIfVerified) {
        return const VideoRouteMissing();
      }
      return VideoRouteHiddenByFilter(candidate);
    }

    void resolveInitial(
      VideoEvent candidate, {
      required bool answered,
      required bool willRetry,
    }) {
      timer?.cancel();
      if (race.isCompleted) return;
      if (willRetry) {
        if (playable != null) {
          race.complete(
            VideoRouteFound(playable, hydration: hydrationCompleter.future),
          );
        } else {
          onUnanswered(video);
          race.complete(null);
        }
        return;
      }
      final judged = _judgedBySettings(candidate, includeFeedShape: false);
      if (judged.visible case final shown?) {
        race.complete(VideoRouteFound(shown));
      } else if (!answered && judged.shownIfVerified) {
        onUnanswered(candidate);
        race.complete(null);
      } else {
        onContentFiltered(candidate);
        race.complete(null);
      }
    }

    unawaited(
      _hydrateRouteVideoWithRetry(
        client,
        video,
        onInitialAttempt: resolveInitial,
      ).then((finalAttempt) {
        timer?.cancel();
        final finalResult = evaluate(
          finalAttempt.video,
          answered: finalAttempt.answered,
        );
        if (!hydrationCompleter.isCompleted) {
          hydrationCompleter.complete(
            finalResult is VideoRouteMissing ? null : finalResult,
          );
        }
        resolveInitial(
          finalAttempt.video,
          answered: finalAttempt.answered,
          willRetry: false,
        );
      }),
    );

    timer = Timer(_statsFetchTimeout, () {
      if (race.isCompleted) return;
      if (playable != null) {
        race.complete(
          VideoRouteFound(playable, hydration: hydrationCompleter.future),
        );
      } else {
        onUnanswered(video);
        race.complete(null);
      }
    });

    return race.future;
  }

  Future<({VideoEvent video, bool answered})> _hydrateRouteVideoWithRetry(
    FunnelcakeApiClient client,
    VideoEvent video, {
    required void Function(
      VideoEvent video, {
      required bool answered,
      required bool willRetry,
    })
    onInitialAttempt,
  }) async {
    final first = await _fetchRouteBulkStatsAttempt(client, video);
    onInitialAttempt(
      first.video,
      answered: first.answered,
      willRetry: first.shouldRetry,
    );
    if (!first.shouldRetry) {
      return (video: first.video, answered: first.answered);
    }

    await Future<void>.delayed(_routeStatsRetryDelay);
    if (client.isDisposed || !client.isAvailable) {
      return (video: video, answered: false);
    }
    final retry = await _fetchRouteBulkStatsAttempt(client, video);
    return (video: retry.video, answered: retry.answered);
  }

  Future<({VideoEvent video, bool answered, bool shouldRetry})>
  _fetchRouteBulkStatsAttempt(
    FunnelcakeApiClient client,
    VideoEvent video,
  ) async {
    try {
      final response = await client.getBulkVideoStats([video.id]);
      final stats = response.stats[video.id];
      if (stats == null) {
        return (video: video, answered: true, shouldRetry: false);
      }

      final fetchedAt = _now().toUtc();
      _recordHydratedBulkStats(response.stats, fetchedAt);
      final updated = _applyBulkStatsToVideo(
        video,
        stats,
        fetchedAt: fetchedAt,
        replaceInteractionCounts: true,
      );
      _inMemoryFeedCache?.updateVideo(
        video.id,
        (existing) => _applyBulkStatsToVideo(
          existing,
          stats,
          fetchedAt: fetchedAt,
          replaceInteractionCounts: true,
        ),
      );
      return (video: updated, answered: true, shouldRetry: false);
    } on Object catch (e, stackTrace) {
      if (client.isDisposed) {
        Log.debug(
          'Failed to hydrate route video with bulk stats: $e',
          name: 'VideosRepository',
          category: LogCategory.video,
        );
        return (video: video, answered: false, shouldRetry: false);
      }
      Log.error(
        'Failed to hydrate route video with bulk stats',
        name: 'VideosRepository',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return (
        video: video,
        answered: false,
        shouldRetry: _isTransientBulkStatsError(e),
      );
    }
  }

  /// Logs a result [VideoRouteRef.matchesEvent] rejected, so a kind alias or
  /// an impostor `d` tag does not read as a route that found nothing.
  void _logRouteIdentityMismatch(
    String source,
    Event event,
    VideoRouteRef route,
  ) {
    Log.info(
      'Route lookup rejected the $source event ${event.id} (kind '
      '${event.kind}, author ${pubkeyForLogs(event.pubkey)}): it does not '
      'match ${route.addressableId ?? route.eventId}',
      name: 'VideosRepository',
      category: LogCategory.video,
    );
  }

  Future<List<VideoEvent>> _fetchRouteVideoByEventIdFromRelay(
    String eventId, {
    String? author,
  }) async {
    if (eventId.isEmpty) return const [];

    final events = await _nostrClient
        .queryEvents([
          Filter(
            ids: [eventId],
            kinds: NIP71VideoKinds.getAllAcceptableVideoKinds(),
            authors: author == null ? null : [author],
          ),
        ])
        .timeout(_routeRelayTimeout, onTimeout: () => const <Event>[]);
    return _routeVideosNewestFirst(events);
  }

  /// Fetches a video by its `d` tag from relay only, limited to [author] when
  /// the lookup carries one.
  ///
  /// A `d` tag is unique only per author, and Divine's is the sha256 of the
  /// uploaded file, so without [author] another account's video can answer
  /// an author-named link (#10384).
  Future<List<VideoEvent>> _fetchVideoByStableIdFromRelay(
    String stableId, {
    String? author,
  }) async {
    final events = await _nostrClient
        .queryEvents([
          Filter(
            // Route-specific lookups accept all supported NIP-71 video kinds so
            // older shared links still resolve instead of failing as not found,
            // including the 34236 coordinates Divine wrote for 34235 videos
            // before #10776.
            kinds: NIP71VideoKinds.getAllAcceptableVideoKinds(),
            authors: author == null ? null : [author],
            d: [stableId],
            limit: 10,
          ),
        ])
        .timeout(_routeRelayTimeout, onTimeout: () => const <Event>[]);
    return _routeVideosNewestFirst(events);
  }

  /// Fetches a video by addressable id (`kind:pubkey:d-tag`) from relay only.
  ///
  /// Distinct from [getVideosByAddressableIds] which also runs Funnelcake
  /// fallback and bulk-stats hydration in the same pipeline. The route
  /// orchestrator caps relay I/O via [_routeRelayTimeout]; that cap belongs
  /// around the relay query specifically, not around enrichment that has its
  /// own timeout. Stats hydration here is bounded by [_statsFetchTimeout]
  /// so a stalled stats endpoint cannot re-stall deep-link UX.
  ///
  /// Funnelcake fallback for missing addressable ids is intentionally not
  /// duplicated here. The orchestrator already tries Funnelcake REST as
  /// step 2 with `funnelcakeRouteId = candidate.eventId ?? candidate.stableId`,
  /// and `VideoRouteRef.parse` populates `stableId` from
  /// `decoded.id` / `aid.dTag` for both naddr and raw `kind:pubkey:d-tag`
  /// inputs — so REST has already been attempted by the time we get here.
  ///
  /// Accepts every kind in [NIP71VideoKinds.getAllAcceptableVideoKinds] for
  /// parity with [_fetchRouteVideoByEventIdFromRelay] /
  /// [_fetchVideoByStableIdFromRelay]. Older share links pointing at legacy
  /// kinds (e.g. 21, 22, 34235) reach this branch via naddr1 references and
  /// must resolve the same way they do via raw event id or bare d-tag.
  Future<List<VideoEvent>> _fetchAddressableVideoFromRelay(
    String addressableId,
  ) async {
    final parsed = AId.fromString(addressableId);
    if (parsed == null || !NIP71VideoKinds.isAcceptableVideoKind(parsed.kind)) {
      return const [];
    }

    final events = await _nostrClient
        .queryEvents([
          Filter(
            kinds: [parsed.kind],
            authors: [parsed.pubkey],
            d: [parsed.dTag],
          ),
        ])
        .timeout(_routeRelayTimeout, onTimeout: () => const <Event>[]);
    return _routeVideosNewestFirst(events);
  }

  Future<VideoEvent?> _fetchVideoFromRouteApi(
    String routeId, {
    String? expectedPubkey,
    VideoRouteRef? expectedRoute,
    bool permissive = false,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }

    final event = await _funnelcakeApiClient.getVideoEvent(routeId);
    if (event == null) return null;
    // Checked before content filtering, so another author's filtered video
    // is not reported back as this route's hidden video.
    if (expectedPubkey != null && event.pubkey != expectedPubkey) return null;
    if (expectedRoute != null && !expectedRoute.matchesEvent(event)) {
      _logRouteIdentityMismatch('REST', event, expectedRoute);
      return null;
    }

    final video = _tryParseAndFilter(
      event,
      permissive: permissive,
      ignoreBlocks: true,
      includeFeedShape: false,
      includeReplyOnly: true,
      applyContentPreferences: false,
    );
    return video;
  }

  /// The videos among [events] a route can open, newest first: the newest
  /// parseable revision of each author's video at a `d` tag.
  ///
  /// A bare `d` tag can name videos by several authors, so one the settings
  /// hide must not stop the route from trying another author's. An older
  /// revision of the same author's video is left out, so hiding the newest
  /// never brings back the one it replaced.
  ///
  /// A video reply posted without "Also share to my feed" stays out of feeds,
  /// but a route names that one video: a notification about the reply or a
  /// link to it must open it, not end on the error state.
  List<VideoEvent> _routeVideosNewestFirst(List<Event> events) {
    final newest = <String, VideoEvent>{};
    for (final event in [
      ...events,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt))) {
      final video = _tryParseAndFilter(
        event,
        permissive: true,
        ignoreBlocks: true,
        includeFeedShape: false,
        includeReplyOnly: true,
        applyContentPreferences: false,
      );
      if (video == null) continue;
      newest.putIfAbsent('${video.pubkey}:${video.stableId}', () => video);
    }
    return newest.values.toList();
  }
}
