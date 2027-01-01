// ABOUTME: Repository for fetching and publishing user profiles (Kind 0).
// ABOUTME: Delegates to NostrClient for relay operations.
// ABOUTME: Throws typed ProfileRepositoryException subclasses on publish
// ABOUTME: failure.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:clock/clock.dart';
// Hide Drift table class to avoid collision with ProfileStats domain model.
import 'package:db_client/db_client.dart' hide Filter, ProfileStats;
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Event, EventKind, Filter, Nip19, RelayType;
import 'package:profile_repository/profile_repository.dart';
import 'package:profile_repository/src/identity_event_selection.dart';
import 'package:profile_repository/src/legacy_profile_version.dart';
import 'package:unified_logger/unified_logger.dart';

// How long a Divine-identity determination is trusted before re-querying.
//
// Kept equal to ModerationPubkeyResolver._resolvedPubkeyTtl (24h) so the app
// has one consistent "how long a NIP-05-derived identity is trusted" window.
//
// Trust posture note (#4948): this reverse lookup rides the same unpinned
// name-server HTTPS surface as the moderation-identity NIP-05 resolution.
// That issue owns the pin-vs-NIP-05 decision for that surface; this feature
// aligns to whatever #4948 lands on rather than making an independent call.
// Stakes here are lower (a compromise inflates community vote counts /
// surfaces a false content warning, mitigated by "View Anyway"), not the
// redirection of report DMs #4948 is primarily concerned with.
const _divineIdentityCacheTtl = Duration(hours: 24);

// Caps name-server HTTP calls so a slow or unreachable endpoint surfaces a
// fast UsernameClaimError / UsernameCheckError instead of waiting on the
// platform's TCP timeout (~20s on Android).
const _nameServerHttpTimeout = Duration(seconds: 10);

// Bounds the API and relay read behind a publish seed. A signing request has no
// such limit, see [_maxSaveQueueWait]. Covers the API's own 15 s, the 10 s a
// strict relay read takes to name a silent relay, and [_indexerWaitTimeout]:
// with less, a save behind a slow API could not say which relay it waited for.
// The wait for the user's relay list is not covered: it normally ends long
// before a save, and a longer limit would only delay the failure.
const _publishSeedReadTimeout = Duration(seconds: 30);

// Bounds each check that confirms a legacy seed, so an unresponsive relay, API
// or signer defers Save.
const _legacySeedCheckTimeout = Duration(seconds: 4);

// How long a raw read waits for an indexer that may hold a newer copy. Shorter
// than [_publishSeedReadTimeout], so a hanging indexer does not defer a save
// that has a usable copy without it.
const _indexerWaitTimeout = Duration(seconds: 3);

// How many seconds past this device's clock a save may be stamped without the
// default relay confirming it. Divine's relay refuses an event more than 60 s
// ahead of its own clock, which can itself differ from this device's.
const _maxUnconfirmedFutureSkew = 30;

// How long a save waits for its turn. Covers one earlier save's seed read,
// Keycast signature and two publishes (30 + 20 + 15 + 15 s), but is bounded: a
// browser extension can leave a signing request unanswered forever. Confirming
// a legacy seed can add 8 s to that, and a second seed read 30 s; a save that
// waits longer is deferred.
const _maxSaveQueueWait = Duration(seconds: 90);

/// A [FreshProfileRead] that also knows which relays left it unfinished.
class _ProfileRead {
  const _ProfileRead(this.profile, {required this.conclusive, this.relayGap});

  final UserProfile? profile;
  final bool conclusive;

  /// Set when a raw read stopped because a relay it needs did not answer, or
  /// because time ran out after every one had.
  final CurrentVersionFailed? relayGap;

  /// This read's outcome with [profile], which came from another source and so
  /// proves nothing about what the relays hold.
  _ProfileRead unconfirmed(UserProfile? profile) =>
      _ProfileRead(profile, conclusive: false, relayGap: relayGap);

  FreshProfileRead get asFreshRead => (
    profile: profile,
    conclusive: conclusive,
  );
}

/// Evidence from one save attempt, including an indexer result that arrives
/// after the first relay read but before the version checks finish.
class _LegacyProfileSeedRead {
  UserProfile? indexerProfile;
}

// Caps NIP-50 user search. The relay query has a slightly shorter inner
// budget and returns partial results on SDK timeout; the outer guard is a
// repository safety net for stalls before the SDK budget starts.
const _nip50SearchTimeout = Duration(seconds: 5);
const _nip50RelayQueryTimeout = Duration(milliseconds: 4500);

// How long people search waits for Funnelcake before the cache and NIP-50
// relays stand in. Shorter than the client's own timeout, which also spans its
// retries, so a stalled backend falls back within seconds.
const _restSearchTimeout = Duration(seconds: 5);

// Caps each step of the people-search lookup of who owns a typed Divine
// username: the name server's NIP-05 answer, which runs beside the local and
// REST phases, and the search that confirms the owner is discoverable.
const _usernameOwnerSearchTimeout = Duration(seconds: 3);

const int _searchProfileRecheckBatchSize = ProfileApiCache.maxBulkBatchSize;

// At most this many `/api/users/bulk` chunk requests from `fetchBatchProfiles`
// run at once, so a large batch does not trip Funnelcake's rate limit.
const int _maxConcurrentBulkProfileChunks = 4;

// Untimed REST projections must sort before any real profile event.
final _unknownProfileTimestamp = DateTime.fromMillisecondsSinceEpoch(
  0,
  isUtc: true,
);

// Divine usernames resolve as `<username>@divine.video` and are published as
// `_@<username>.divine.video`.
const _divineDomain = 'divine.video';
const _divineNip05Suffix = '.$_divineDomain';

/// Sort key for profile searches ordered by follower count.
const String profileSearchSortFollowers =
    FunnelcakeApiClient.profileSortFollowers;

/// Sort key for profile searches Funnelcake orders by one score of match
/// strength and creator activity; results keep the server's order.
const String profileSearchSortRelevance =
    FunnelcakeApiClient.profileSortRelevance;

// TODO(search): Move ProfileSearchFilter to a shared package
// (e.g., search_utils) when we need to reuse search logic across
// multiple repositories.
/// Callback to filter and sort profiles by search relevance.
/// Takes a query and list of profiles, returns filtered/sorted profiles.
typedef ProfileSearchFilter =
    List<UserProfile> Function(String query, List<UserProfile> profiles);

bool _isSearchCancelled(SearchCancellationToken? token) =>
    token?.isCancelled ?? false;

/// Bounded local identity lookup used by interactive people discovery.
typedef LocalProfileSearch =
    Future<List<UserProfile>> Function(
      String query,
      int limit,
    );

/// Default indexer relays for kind 0 profile lookups.
///
/// Production wiring overrides this via
/// `EnvironmentConfig.indexerRelays`. Keep this fallback
/// in sync with the environment defaults so non-app
/// construction paths behave the same way.
const defaultProfileIndexerRelays = [
  'wss://purplepag.es',
  'wss://user.kindpag.es',
  'wss://relay.nos.social',
];

/// Origin of the divine-name-server that owns `@divine.video` usernames.
///
/// Production wiring overrides this via
/// `EnvironmentConfig.nameServerBaseUrl`: LOCAL uses the local-stack registry,
/// while other environments use this host. Tests can inject their own endpoint.
const defaultNameServerBaseUrl = 'https://names.divine.video';

/// Keycast NIP-05 document consulted as a second username-availability
/// source.
///
/// Production wiring overrides this via `OAuthConfig.nip05Url`, which follows
/// the environment's Keycast origin. Keycast keys its username namespace on
/// the request Host, so this must name the same tenant the app signs in
/// against or availability answers describe a different registry.
const defaultKeycastNip05Url =
    'https://login.divine.video/.well-known/nostr.json';

/// Canonicalizes an injected endpoint, then strips a trailing separator.
///
/// Both steps are load-bearing, and the order matters.
///
/// `Uri.parse` normalizes exactly the way the wire URL and the name server
/// do — it lowercases the host, drops a default port, and resolves dot
/// segments. Without it, a non-canonical injected base makes the NIP-98 `u`
/// tag (signed from this string verbatim) differ from the request URL
/// (built via `Uri.parse`), and the server compares them as raw strings, so
/// every claim and release 401s while the unauthenticated `/check` keeps
/// working.
///
/// Stripping runs afterwards because canonicalization can reintroduce a
/// trailing slash (`https://x/.` becomes `https://x/`), and `'$base/name'`
/// on a base ending in `/` yields `//name`, which the origin routes to a
/// 404 rather than the intended handler.
String _normalizeEndpoint(String url) {
  final canonical = Uri.parse(url).toString();
  return canonical.endsWith('/')
      ? canonical.substring(0, canonical.length - 1)
      : canonical;
}

/// Synchronous view of durable vanish markers for repositories on one database.
class ProfileVanishState {
  static final _hydratedMarker = Object();
  final _pubkeys = <String, Object>{};
  final _revalidated = <String>{};
  final _pendingEvictions = <String>{};
  final _evictions = <String, Future<void>>{};
  Set<String>? _changedDuringLoad;
  Future<void>? _loadFuture;

  Future<void> _load(VanishedProfilesDao dao) =>
      _loadFuture ??= _loadFromDao(dao);

  Future<void> _loadFromDao(VanishedProfilesDao dao) async {
    final changed = _changedDuringLoad = <String>{};
    try {
      final pubkeys = await dao.getAllPubkeys();
      for (final pubkey in pubkeys) {
        if (!changed.contains(pubkey)) {
          _pubkeys.putIfAbsent(pubkey, () => _hydratedMarker);
        }
      }
    } on Object {
      _loadFuture = null;
      rethrow;
    } finally {
      _changedDuringLoad = null;
    }
  }

  /// Records [pubkey] as erased, and its re-check as done for this session.
  ///
  /// The response that reported the erasure *is* this session's re-check.
  /// Without the mark the next fresh fetch would spend a second request to be
  /// told the same thing; recovery from a wrong `has_vanish_request: true` +
  /// null-profile classification rides on the next session instead, which
  /// every session performs exactly once.
  void _add(String pubkey) {
    _changedDuringLoad?.add(pubkey);
    _pubkeys[pubkey] = Object();
    _revalidated.add(pubkey);
  }

  void _remove(String pubkey) {
    _changedDuringLoad?.add(pubkey);
    _pubkeys.remove(pubkey);
    _pendingEvictions.remove(pubkey);
  }
}

/// Repository for fetching and publishing user profiles (Kind 0 metadata).
class ProfileRepository implements ProfileReader {
  /// Creates a new profile repository.
  ProfileRepository({
    required NostrClient nostrClient,
    required UserProfilesDao userProfilesDao,
    required Client httpClient,
    ProfileStatsDao? profileStatsDao,
    FunnelcakeApiClient? funnelcakeApiClient,
    ProfileApiCache? profileApiCache,
    ProfileSearchFilter? profileSearchFilter,
    LocalProfileSearch? localProfileSearch,
    BlockedProfileFilter? blockFilter,
    PendingProfileSavesDao? pendingProfileSavesDao,
    IdentityEventsDao? identityEventsDao,
    VanishedProfilesDao? vanishedProfilesDao,
    ProfileVanishState? vanishState,
    List<String> indexerRelays = defaultProfileIndexerRelays,
    String nameServerBaseUrl = defaultNameServerBaseUrl,
    String keycastNip05Url = defaultKeycastNip05Url,
  }) : _nameServerBaseUrl = _normalizeEndpoint(nameServerBaseUrl),
       _keycastNip05Url = _normalizeEndpoint(keycastNip05Url),
       _nostrClient = nostrClient,
       _userProfilesDao = userProfilesDao,
       _httpClient = httpClient,
       _profileStatsDao = profileStatsDao,
       _funnelcakeApiClient = funnelcakeApiClient,
       _profileApiCache =
           profileApiCache ?? ProfileApiCache(client: funnelcakeApiClient),
       _profileSearchFilter = profileSearchFilter,
       _localProfileSearch = localProfileSearch,
       _blockFilter = blockFilter,
       _pendingProfileSavesDao = pendingProfileSavesDao,
       _identityEventsDao = identityEventsDao,
       _vanishedProfilesDao = vanishedProfilesDao,
       _vanishState = vanishState ?? ProfileVanishState(),
       _indexerRelays = indexerRelays;

  /// Event kind carrying NIP-39 identity claims since the 2026-02 spec
  /// revision (nostr-protocol/nips#2216). Kind-0 `i` tags are the legacy
  /// fallback for pre-migration profiles.
  static const int identityEventKind = 10011;

  final NostrClient _nostrClient;
  final UserProfilesDao _userProfilesDao;
  final Client _httpClient;
  final ProfileStatsDao? _profileStatsDao;
  final FunnelcakeApiClient? _funnelcakeApiClient;
  final ProfileApiCache _profileApiCache;
  final ProfileSearchFilter? _profileSearchFilter;
  final LocalProfileSearch? _localProfileSearch;
  final BlockedProfileFilter? _blockFilter;

  /// Durable single-row-per-user slot for a save whose kind-0 publish is not
  /// yet relay-confirmed (#3161). Null when the caller does not wire the
  /// offline-tolerant save path (e.g. legacy tests) — the queue methods
  /// no-op in that case.
  final PendingProfileSavesDao? _pendingProfileSavesDao;

  /// Cache of the NIP-39 identity-claims source (`i` tags) per profile
  /// (#3936). Null when the caller does not wire the identity cache — the
  /// identity-tag methods then skip persistence and fall through to the
  /// kind-0 tags.
  final IdentityEventsDao? _identityEventsDao;

  /// Durable record of accounts that requested NIP-62 deletion. Null when the
  /// caller does not wire it — the vanish handling then degrades to
  /// session-scoped, which still evicts but does not survive a restart.
  final VanishedProfilesDao? _vanishedProfilesDao;

  final List<String> _indexerRelays;

  final String _nameServerBaseUrl;
  final String _keycastNip05Url;

  /// NIP-98 signs the absolute request URL and the server compares it by
  /// exact string equality, so these getters are the single source for both
  /// the signed string and the requested string. Never rebuild either at a
  /// call site.
  String get _usernameClaimUrl => '$_nameServerBaseUrl/api/username/claim';

  String get _usernameCheckUrl => '$_nameServerBaseUrl/api/username/check';

  /// The name server's NIP-05 directory: an exact, active-only read, unlike
  /// [_usernameCheckUrl], which judges free names against a budget shared
  /// with claims.
  String get _nip05DirectoryUrl => '$_nameServerBaseUrl/.well-known/nostr.json';

  String get _usernameByPubkeyUrl =>
      '$_nameServerBaseUrl/api/username/by-pubkey';

  /// In-flight relay fetches keyed by pubkey. Concurrent callers for the
  /// same pubkey share the same future instead of firing duplicate requests.
  final _inFlightFetches = <String, Future<_ProfileRead>>{};

  /// Reuses eligibility learned by single/bulk profile reads this session.
  /// A warm Drift profile or a relay-only profile has no server answer yet;
  /// read the canonical profile once in that case, never Keycast.
  @override
  Future<bool> isOgDiviner(String pubkey) async {
    final normalized = pubkey.trim().toLowerCase();
    if (normalized.isEmpty || _vanished.containsKey(normalized)) return false;
    final eligible = await _profileApiCache.isOgDiviner(normalized);
    return !_vanished.containsKey(normalized) && eligible;
  }

  @override
  Stream<String> get ogDivinerEligibilityChanges =>
      _profileApiCache.eligibilityChanges;

  /// Pubkeys confirmed to have no Kind 0 profile by an authoritative source.
  /// Session-scoped — cleared on app restart.
  final _confirmedMissing = <String>{};

  /// Pubkeys with no raw Kind 0: every relay on the user's list answered an
  /// explicit raw-Kind-0 fetch with nothing, or the account vanished. A read
  /// that a relay left unanswered is not recorded here. A save always asks
  /// again, because the first Kind 0 can come from another device. This is
  /// narrower than [_confirmedMissing]: Funnelcake may still have a REST
  /// projection for the user, but there is no raw Kind 0 to recover fields
  /// that REST strips.
  final _rawKind0ConfirmedMissing = <String>{};

  /// Newest authoritative `created_at` the REST API has reported per pubkey
  /// this session. The cache cannot keep it: a REST row reloaded from the
  /// profile cache loses its authoritative flag, so a settings-only save that
  /// retries while REST is down would otherwise publish an older relay copy.
  final _newestRestProfileCreatedAt = <String, DateTime>{};

  /// Newest `created_at` of a raw Kind 0 a publish-seed read has returned per
  /// pubkey this session. A legacy cache row dated at its fetch time can
  /// refuse to cache that copy, so a save whose publish failed would otherwise
  /// retry from an older relay copy and revert it.
  final _newestRelayProfileCreatedAt = <String, DateTime>{};

  /// Newest `created_at` of a raw Kind 0 with tags this repository has read per
  /// pubkey this session. The cache drops tags, so without this a cached copy
  /// looks as if it never had any. Relay events other code caches are not
  /// covered.
  final _newestTaggedProfileCreatedAt = <String, DateTime>{};

  /// Pubkeys with a NIP-62 request to vanish, mirroring the durable
  /// `vanished_profiles` table. Kept in memory so [isVanished] can answer
  /// synchronously and so the write paths can reject a resurrected profile
  /// without an await.
  final ProfileVanishState _vanishState;
  Map<String, Object> get _vanished => _vanishState._pubkeys;

  /// Each account's last accepted save, including its raw content and tags.
  /// A relay can still serve the version before it. Carry the saved profile
  /// into raw reads and the next publish seed so a newer timestamp cannot
  /// restore old data.
  final _lastSavedProfiles = <String, UserProfile>{};

  /// Serializes the read-modify-publish sequence for this signing client.
  /// Overlapping editor, retry and settings saves must not allocate the same
  /// timestamp or build their replacements from the same older profile. A save
  /// never passes a pending one, which can still be signed and published: after
  /// [_maxSaveQueueWait] it fails instead.
  Future<void>? _profileSaveTail;

  /// Cache of Divine-identity determinations keyed by lowercase pubkey,
  /// with the timestamp of the lookup. Entries expire after
  /// [_divineIdentityCacheTtl]. Bounded to [_divineIdentityCacheMax] entries
  /// (oldest-inserted evicted first) so a long session can't grow it without
  /// limit.
  final _divineIdentityCache = <String, ({bool value, DateTime at})>{};

  /// Maximum number of cached Divine-identity determinations.
  static const _divineIdentityCacheMax = 500;

  /// Searches cached profiles from local storage only.
  ///
  /// This avoids remote work and is suitable for lightweight tab counts
  /// or instant local-first suggestions.
  Future<List<UserProfile>> searchUsersLocally({
    required String query,
    int? limit,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final cachedProfiles = await _userProfilesDao.getAllProfiles();

    final filtered = _profileSearchFilter != null
        ? _profileSearchFilter(trimmed, cachedProfiles)
        : cachedProfiles.where((profile) {
            final queryLower = trimmed.toLowerCase();
            return profile.bestDisplayName.toLowerCase().contains(queryLower) ||
                (profile.about?.toLowerCase().contains(queryLower) ?? false);
          }).toList();

    final blockFilter = _blockFilter;
    final unblocked = blockFilter == null
        ? filtered
        : filtered.where((p) => !blockFilter(p.pubkey)).toList();

    if (limit != null && unblocked.length > limit) {
      return unblocked.sublist(0, limit);
    }

    return unblocked;
  }

  /// Counts cached profiles matching [query] without performing remote search.
  Future<int> countUsersLocally({required String query}) async {
    final matches = await searchUsersLocally(query: query);
    return matches.length;
  }

  /// Bounded local search over identity fields (name, display name, NIP-05,
  /// exact pubkey) — never biography text, unlike [searchUsersLocally].
  ///
  /// Uses the DAO's bounded [LocalProfileSearch] query when injected (the
  /// production wiring, via `searchProfilesByIdentity`), falling back to
  /// the unbounded [searchUsersLocally] scan otherwise. This is the primitive
  /// for exact-match resolution — typed `@mention` resolution and mention-tap
  /// navigation — where a candidate's bio content is never a legitimate
  /// match. Applies the block filter itself: this is the only place that
  /// does for these callers, so the filter belongs at the shared entry point
  /// rather than duplicated at each call site.
  Future<List<UserProfile>> searchCachedProfilesByIdentity({
    required String query,
    required int limit,
  }) async {
    await loadVanishedPubkeys();
    final localSearch = _localProfileSearch;
    final candidates = localSearch == null
        ? await searchUsersLocally(query: query, limit: limit)
        : await localSearch(_localSearchTerm(query), limit);
    final filtered =
        _profileSearchFilter?.call(query, candidates) ?? candidates;
    final blockFilter = _blockFilter;
    return filtered
        .where(
          (p) =>
              !isVanished(p.pubkey) && !(blockFilter?.call(p.pubkey) ?? false),
        )
        .toList();
  }

  /// Translates a full `npub` query into the hex form the bounded local
  /// identity search matches on.
  ///
  /// The DAO search matches the stored `pubkey` column on hex only, so an
  /// `npub` query would otherwise return no local candidates even when the
  /// account is cached. A partial `npub` prefix cannot be decoded and is
  /// left for the raw-query path.
  static String _localSearchTerm(String query) =>
      _npubQueryToHex(query) ?? query;

  /// Whether the given pubkey is known to have no Kind 0 profile.
  ///
  /// Empty relay results are indeterminate because timeout and participation
  /// details are not preserved by the current relay query API.
  @override
  bool isConfirmedMissing(String pubkey) => _confirmedMissing.contains(pubkey);

  /// Whether the account behind [pubkey] has requested NIP-62 deletion.
  ///
  /// Synchronous so callers can gate a render without an await. Backed by the
  /// durable `vanished_profiles` table via [loadVanishedPubkeys], so a cold
  /// start on a deleted account resolves without a network round trip.
  @override
  bool isVanished(String pubkey) => _vanished.containsKey(pubkey);

  /// Pre-loads the in-memory vanished set from the durable table.
  ///
  /// Call once after construction, unconditionally — the write-path guards in
  /// [cacheProfile] depend on it, and a cache warm-up is not the only thing
  /// that can resurrect a profile.
  Future<void> loadVanishedPubkeys() async {
    final dao = _vanishedProfilesDao;
    if (dao == null) return;
    await _vanishState._load(dao);
  }

  /// Live view of the durable `vanished_profiles` table.
  ///
  /// The same source the inbox row reads through `profileVanishedProvider`,
  /// and deliberately not [isVanished]: that mirror is seeded by an unawaited
  /// [loadVanishedPubkeys], so until it resolves it is a strict subset of the
  /// table and a consumer sampling it names an account the row contradicts.
  ///
  /// Emits an empty set when no [VanishedProfilesDao] is wired, matching
  /// [isVanished]'s behaviour in the same configuration.
  Stream<Set<String>> watchVanishedPubkeys() {
    final dao = _vanishedProfilesDao;
    if (dao == null) return Stream.value(const <String>{});
    return dao.watchAllPubkeys().map(Set<String>.from);
  }

  /// Evicts the local profile, stats, identity-claims and Divine-identity
  /// entries for an account that requested deletion, and records the pubkey
  /// durably so the eviction survives a restart.
  ///
  /// Deliberately routed through [deleteCachedProfile] rather than folding a
  /// flag into it: that method's contract is "a local eviction does not prove
  /// remote absence", which is the opposite of what a vanish means.
  ///
  /// The raw kind 0 stays in `nostr_events`. Nothing renders a profile from
  /// there — every read path goes through `user_profiles` — so it is not a
  /// surface the account can reappear on.
  Future<void> _applyVanish(String pubkey) async {
    _vanishState._add(pubkey);
    _confirmedMissing.add(pubkey);
    // Load-bearing: stops the raw-Kind-0 retry ladder from re-querying relays
    // for a profile that is never coming back.
    _rawKind0ConfirmedMissing.add(pubkey);
    _divineIdentityCache.remove(pubkey.trim().toLowerCase());

    _vanishState._pendingEvictions.add(pubkey);
    await _persistVanish(pubkey);
  }

  Future<void> _persistVanish(String pubkey) =>
      _vanishState._evictions.putIfAbsent(pubkey, () async {
        try {
          try {
            await _vanishedProfilesDao?.markVanished(pubkey);
          } finally {
            // A failed marker write must still remove the old local content.
            await deleteCachedProfile(pubkey: pubkey);
            await _profileStatsDao?.deleteStats(pubkey);
            await _identityEventsDao?.deleteEvent(pubkey);
          }
          _vanishState._pendingEvictions.remove(pubkey);
        } finally {
          unawaited(_vanishState._evictions.remove(pubkey));
        }
      });

  /// Forgets a previously recorded vanish.
  ///
  /// Called whenever the server reports the account as live again, so a wrong
  /// `has_vanish_request: true` classification is recoverable instead of
  /// erasing the account from this device permanently.
  ///
  /// Deliberately **not** gated on [_vanished]. Its hydration is asynchronous,
  /// so a miss does not prove the durable row is absent. Trusting it would
  /// strand the tombstone: [UserProfilesDao] would keep silently dropping
  /// every re-cache attempt for that pubkey (the vanish guard in
  /// `upsertProfile`) while nothing here would say so. A delete matching
  /// nothing dirties no page; that disagreement is costlier.
  Future<bool> _clearVanish(String pubkey) async {
    final marker = _vanished[pubkey];
    await _vanishedProfilesDao?.clearVanished(pubkey);
    final current = _vanished[pubkey];
    // Hydration can finish during the delete. That marker describes the
    // pre-delete state. Only a newly observed erasure supersedes the clear.
    if (current != null &&
        current != marker &&
        current != ProfileVanishState._hydratedMarker) {
      return false;
    }
    _vanishState._remove(pubkey);
    _rawKind0ConfirmedMissing.remove(pubkey);
    return true;
  }

  /// Fires at most one background profile re-check per pubkey per session, for
  /// the read path that never otherwise reaches the network: an
  /// already-vanished pubkey, which [fetchFreshProfile] and
  /// [fetchBatchProfiles] both answer from the durable marker. This is
  /// therefore the only channel that can clear a wrong
  /// `has_vanish_request: true` + null-profile classification, and it runs
  /// once in *every* session. That includes after a restart, so recovery is
  /// not limited to the session that recorded the vanish.
  ///
  /// Deliberately calls the unguarded fetch: the guarded entry point would
  /// bounce straight back here for a vanished pubkey.
  ///
  /// The session set is load-bearing rather than an optimisation. The callers
  /// sit behind `autoDispose` providers, so they re-run every time a row
  /// scrolls back into view; without the set an inbox scroll would fire one
  /// request per row per scroll. `UserProfile` carries no fetch timestamp, so
  /// once-per-session is the tightest bound available without widening the
  /// model.
  void revalidateVanishOnce(String pubkey) {
    if (_vanishState._pendingEvictions.contains(pubkey)) {
      _persistVanish(pubkey).ignore();
      return;
    }
    if (!_vanishState._revalidated.add(pubkey)) return;
    unawaited(
      _fetchFreshProfileUnguarded(
        pubkey: pubkey,
      ).catchError((Object _, StackTrace _) => null),
    );
  }

  /// Returns the cached profile from local storage (SQLite) only.
  ///
  /// Does NOT fetch from Nostr relays. Use this for immediate UI display
  /// while [fetchFreshProfile] runs in parallel.
  ///
  /// Returns `null` if no cached profile exists for the given pubkey.
  @override
  Future<UserProfile?> getCachedProfile({required String pubkey}) async {
    return _userProfilesDao.getProfile(pubkey);
  }

  /// Returns the cached profiles for [pubkeys] in a single query.
  ///
  /// The batch counterpart to [getCachedProfile]: same local-storage-only
  /// semantics, but one `WHERE pubkey IN (...)` round trip instead of one per
  /// pubkey. Callers resolving a whole list (follow lists, pickers) should use
  /// this — the per-pubkey variant costs a Drift round trip each.
  ///
  /// Pubkeys without a cached profile, or profiles filtered by this
  /// repository's block policy, are absent from the result. The returned list
  /// may be shorter than [pubkeys] and is not order-aligned with it.
  @override
  Future<List<UserProfile>> getCachedProfiles({
    required List<String> pubkeys,
  }) async {
    if (pubkeys.isEmpty) return const [];
    final profiles = await _userProfilesDao.getProfilesByPubkeys(pubkeys);
    final blockFilter = _blockFilter;
    return profiles.where((profile) {
      if (isVanished(profile.pubkey)) {
        revalidateVanishOnce(profile.pubkey);
        return false;
      }
      return !(blockFilter?.call(profile.pubkey) ?? false);
    }).toList();
  }

  /// Persists a profile to local storage (SQLite).
  ///
  /// Use this to cache profiles obtained from relay events or REST APIs.
  /// If a profile with the same pubkey already exists, it is updated.
  /// Also clears the pubkey from the confirmed-missing set.
  ///
  /// No-ops for an account that requested deletion. This is the fast path
  /// only — relay ingestion (`EventRouter`) and the classic-viner seed import
  /// write straight to the DAO, so the authoritative guard is the tombstone
  /// check in [UserProfilesDao.upsertProfile]. Short-circuiting here also
  /// avoids an unnecessary DAO round trip for a pubkey already known to be
  /// vanished this session.
  Future<void> cacheProfile(UserProfile profile) {
    if (_vanished.containsKey(profile.pubkey)) return Future.value();
    _confirmedMissing.remove(profile.pubkey);
    if (!profile.isRestProjection) {
      _rawKind0ConfirmedMissing.remove(profile.pubkey);
    }
    return _userProfilesDao.upsertProfile(profile);
  }

  /// Deletes a cached profile from local storage.
  ///
  /// Returns the number of rows deleted (0 or 1). Does not add the pubkey
  /// to the confirmed-missing set — a local eviction does not prove remote
  /// absence. It also forgets the account's last save and the profile
  /// timestamps this session has seen for it, so a later save does not wait
  /// for a version only those remembered.
  Future<int> deleteCachedProfile({required String pubkey}) {
    _lastSavedProfiles.remove(pubkey);
    _newestRelayProfileCreatedAt.remove(pubkey);
    _newestTaggedProfileCreatedAt.remove(pubkey);
    _newestRestProfileCreatedAt.remove(pubkey);
    return _userProfilesDao.deleteProfile(pubkey);
  }

  /// Watches a profile by pubkey, emitting updates from local storage.
  ///
  /// Returns a stream that emits the current [UserProfile] whenever the
  /// cached profile changes (insert, update, or delete). Emits `null` if
  /// no cached profile exists for the given pubkey.
  ///
  /// Use this for reactive UI updates (e.g., BlocBuilder subscriptions).
  /// Pair with [fetchFreshProfile] to trigger relay fetches that write
  /// back to the cache and automatically flow through this stream.
  @override
  Stream<UserProfile?> watchProfile({required String pubkey}) {
    return _userProfilesDao.watchProfile(pubkey);
  }

  /// Returns the cached NIP-39 `i` tag list for [pubkey] from local storage.
  ///
  /// Does NOT hit the network. Returns `null` when no identity source has
  /// been cached yet, when the cached row is corrupt, or when no
  /// [IdentityEventsDao] is wired. Use for instant chip rendering while
  /// [freshIdentityTags] runs (#3936).
  @override
  Future<List<List<String>>?> cachedIdentityTags(String pubkey) async {
    final dao = _identityEventsDao;
    if (dao == null) return null;
    final row = await dao.getEvent(pubkey);
    if (row == null) return null;
    return _decodeIdentityTags(row.tagsJson);
  }

  /// Fetches the freshest NIP-39 identity-claims source for [pubkey] and
  /// returns its `i` tags, updating the local cache.
  ///
  /// Consult order mirrors the verifier web UI
  /// (divine-identify-verification-service): a live kind-10011 relay query
  /// wins; when none is found, a previously cached kind-10011 row wins over
  /// the kind-0 fallback so a transient relay miss never downgrades the
  /// source; otherwise the caller-provided kind-0 [kind0Tags] are used and
  /// cached so cold starts can render claims for pre-migration profiles.
  ///
  /// A live event that is an older revision than the cached row loses to it:
  /// kind 10011 is replaceable, so a relay serving a superseded event is
  /// behind rather than authoritative. Letting it overwrite the row would
  /// both flip the rendered chips back and erase what the write path checks
  /// a publish base against (#7081).
  ///
  /// Never throws — relay failures fall through the consult order, and
  /// cache reads/writes are best-effort so a local persistence failure
  /// never discards tags already in hand.
  @override
  Future<List<List<String>>> freshIdentityTags({
    required String pubkey,
    required List<List<String>> kind0Tags,
  }) async {
    final dao = _identityEventsDao;
    final live = await _fetchIdentityEvent(pubkey);
    if (live != null) {
      final superseding = await _cachedTagsSuperseding(pubkey, live);
      if (superseding != null) return superseding;
      final iTags = identityTagsOf(live.tags);
      await _cacheIdentityTags(
        pubkey,
        iTags,
        identityEventKind,
        sourceCreatedAt: live.createdAt,
        sourceEventId: live.id,
      );
      return iTags;
    }

    var cacheReadFailed = false;
    if (dao != null) {
      try {
        final cachedRow = await dao.getEvent(pubkey);
        if (cachedRow != null && cachedRow.sourceKind == identityEventKind) {
          final cachedTags = _decodeIdentityTags(cachedRow.tagsJson);
          if (cachedTags != null) return cachedTags;
        }
      } on Exception catch (e) {
        cacheReadFailed = true;
        Log.warning(
          'Identity-tags cache read failed for ${pubkeyForLogs(pubkey)}: $e',
          name: 'ProfileRepository',
        );
      }
    }

    final kind0ITags = identityTagsOf(kind0Tags);
    // When the cached row could not be read, skip the fallback write — a
    // blind upsert here could downgrade a valid but unreadable-this-tick
    // kind-10011 row to a kind-0 source.
    if (!cacheReadFailed) {
      await _cacheIdentityTags(pubkey, kind0ITags, 0);
    }
    return kind0ITags;
  }

  /// The cached `i` tags when the row mirrors an identity event that
  /// supersedes [live], or null when [live] is the one to keep.
  ///
  /// Null is also the answer when the row carries no source event — a kind-0
  /// fallback row, or one written before those columns existed. There is
  /// nothing to compare against there, and a live kind-10011 event is the
  /// better source in both cases.
  Future<List<List<String>>?> _cachedTagsSuperseding(
    String pubkey,
    Event live,
  ) async {
    final dao = _identityEventsDao;
    if (dao == null) return null;
    try {
      final row = await dao.getEvent(pubkey);
      final cachedCreatedAt = row?.sourceCreatedAt;
      final cachedId = row?.sourceEventId;
      if (row == null || cachedCreatedAt == null || cachedId == null) {
        return null;
      }
      if (compareIdentityEvents(
            createdAt: live.createdAt,
            id: live.id,
            otherCreatedAt: cachedCreatedAt,
            otherId: cachedId,
          ) >=
          0) {
        return null;
      }
      final cachedTags = _decodeIdentityTags(row.tagsJson);
      if (cachedTags == null) return null;
      Log.warning(
        'Kind-$identityEventKind read for ${pubkeyForLogs(pubkey)} (created_at '
        '${live.createdAt}) is superseded by the cached event (created_at '
        '$cachedCreatedAt); keeping the cached claims',
        name: 'ProfileRepository',
      );
      return cachedTags;
    } on Exception catch (e) {
      Log.warning(
        'Identity-tags cache read failed for ${pubkeyForLogs(pubkey)}: $e',
        name: 'ProfileRepository',
      );
      return null;
    }
  }

  /// Best-effort persistence of the identity-claims source cache — a
  /// failed write is logged and swallowed so [freshIdentityTags] can
  /// still return the tags it already fetched.
  ///
  /// [sourceCreatedAt] and [sourceEventId] identify the kind-10011 event
  /// [iTags] came from; the kind-0 fallback passes neither, which clears any
  /// coordinates left on the row so they cannot outlive the tags they
  /// described.
  Future<void> _cacheIdentityTags(
    String pubkey,
    List<List<String>> iTags,
    int sourceKind, {
    int? sourceCreatedAt,
    String? sourceEventId,
  }) async {
    try {
      await _identityEventsDao?.upsertEvent(
        pubkey: pubkey,
        tagsJson: jsonEncode(iTags),
        sourceKind: sourceKind,
        sourceCreatedAt: sourceCreatedAt,
        sourceEventId: sourceEventId,
      );
    } on Exception catch (e) {
      Log.warning(
        'Identity-tags cache write failed for ${pubkeyForLogs(pubkey)}: $e',
        name: 'ProfileRepository',
      );
    }
  }

  /// Queries relays for the newest kind-10011 identity event of [pubkey].
  ///
  /// Returns `null` when no event is found or the query fails.
  Future<Event?> _fetchIdentityEvent(String pubkey) async {
    try {
      // `requireAllRelaysSettled`, or a general-purpose relay answering EOSE
      // with nothing ends the read before relay.divine.video — where Divine's
      // identity events actually live — has replied. The empty result then
      // reads as "this profile has no linked accounts" and the verified
      // account chips vanish, with no error and nothing in the logs (#6154).
      final result = await _nostrClient.queryEventsDetailed(
        [
          Filter(kinds: const [identityEventKind], authors: [pubkey], limit: 5),
        ],
        useCache: false,
        requireAllRelaysSettled: true,
      );
      if (result.timedOut || result.noRelays) {
        // Diagnostic only. An unsettled read needs no special handling here:
        // an empty result already falls through to the cached kind-10011 row,
        // and a partial one is reconciled by _cachedTagsSuperseding (#7081),
        // which is the right owner of "is this live event actually newer".
        // Discarding a partial read would throw away a genuinely newer event
        // — the likely shape here, since the failure is relay.divine.video
        // answering late rather than not at all.
        //
        // The one gap: _cachedTagsSuperseding can only compare rows that have
        // source coordinates, so a pre-coordinates kind-10011 row lets an
        // older partial read win and drop a claim. It self-heals on the next
        // settled read and that population only shrinks, so it does not earn
        // a guard here.
        //
        // Note the write path in IdentityClaimsRepository answers the same
        // question the other way, deliberately: there a partial read is
        // authoritative as a publish base, because publishing on a stale one
        // silently unlinks claims. Display prefers completeness, the write
        // path prefers caution.
        Log.warning(
          'Kind-$identityEventKind read did not settle for '
          '${pubkeyForLogs(pubkey)} (${result.events.length} event(s) '
          'arrived); the cached source stands in for whatever did not',
          name: 'ProfileRepository',
        );
      }
      return newestIdentityEvent(
        result.events.where((e) => e.kind == identityEventKind).toList(),
      );
    } on Exception catch (e) {
      Log.warning(
        'Kind-$identityEventKind fetch failed for ${pubkeyForLogs(pubkey)}: $e',
        name: 'ProfileRepository',
      );
      return null;
    }
  }

  /// Decodes a stored `i` tag list; `null` when the JSON is malformed or
  /// wrong-shaped.
  ///
  /// Catches [Object] (not just [Exception]): a valid-JSON-but-wrong-shape
  /// row throws a [TypeError] (an [Error]) on the casts, which must still
  /// uphold the null-when-malformed contract rather than escaping to a
  /// reportable crash.
  static List<List<String>>? _decodeIdentityTags(String tagsJson) {
    try {
      final decoded = jsonDecode(tagsJson) as List<dynamic>;
      return [
        for (final tag in decoded)
          (tag as List<dynamic>).map((v) => v as String).toList(),
      ];
    } on Object {
      return null;
    }
  }

  /// Watches profile stats by pubkey, emitting updates from local storage.
  ///
  /// Returns a stream that maps [ProfileStatRow] from the database to
  /// [ProfileStats] domain models. Emits `null` if no stats exist.
  ///
  /// Returns an empty stream if [ProfileStatsDao] was not injected.
  @override
  Stream<ProfileStats?> watchProfileStats({required String pubkey}) {
    final dao = _profileStatsDao;
    if (dao == null) return const Stream.empty();
    return dao.watchStats(pubkey).map(_statsFromRowOrNull).distinct();
  }

  /// Returns fresh cached stats with a known lifetime loop total for [pubkey].
  ///
  /// Unlike [watchProfileStats], this read is for deciding whether the card
  /// should start a fetch. It reads the row without deleting it, then applies
  /// the five-minute cache window and treats a missing lifetime total as a
  /// cache miss. Returns `null` when no fresh total is cached or no DAO exists.
  @override
  Future<ProfileStats?> getCachedProfileStats({required String pubkey}) async {
    final dao = _profileStatsDao;
    if (dao == null) return null;
    final row = await dao.getStatsRaw(pubkey);
    if (row == null || row.totalViews == null) return null;
    if (row.cachedAt.isBefore(
      DateTime.now().subtract(profileStatsCacheDuration),
    )) {
      return null;
    }
    return _statsFromRowOrNull(row);
  }

  static ProfileStats? _statsFromRowOrNull(ProfileStatRow? row) {
    if (row == null) return null;
    return ProfileStats(
      pubkey: row.pubkey,
      videoCount: row.videoCount ?? 0,
      totalLikes: row.totalLikes ?? 0,
      followers: row.followerCount,
      following: row.followingCount,
      totalViews: row.totalViews ?? 0,
      hasKnownTotalViews: row.totalViews != null,
      lastUpdated: row.cachedAt,
    );
  }

  /// Caches profile stats — social counts, video stats and engagement data —
  /// from a [UserProfileResult] into the local [ProfileStatsDao].
  ///
  /// The REST `social` counts are cached here because they are the
  /// authoritative follower/following numbers (#8197) and the only ones
  /// available before any relay work finishes, so the profile header can
  /// render immediately. FollowRepository still owns the relay-fallback path
  /// and its hysteresis stabilization for the case where REST cannot answer.
  Future<void> _cacheProfileStatsFromResult(
    String pubkey,
    UserProfileResult result,
  ) async {
    final dao = _profileStatsDao;
    if (dao == null) return;

    // Both variants expose social/stats/engagement on the sealed base class,
    // so no switch is needed here.
    final stats = result.stats;
    final engagement = result.engagement;
    final social = result.social;

    if (stats == null && engagement == null && social == null) return;

    final lifetimeTotal = engagement == null
        ? null
        : await _lifetimeTotalToCache(pubkey, dao, engagement);

    // A zero field is not data. `/api/users/{pubkey}/social` answers 200 for
    // every pubkey, and funnelcake collapses ClickHouse failures into
    // `{0, 0}`, so "never indexed", "genuinely zero", "vanished" and "the
    // summary table is down" are indistinguishable here. Writing it would
    // overwrite a good baseline with zeros (#8259 review), so this writer
    // withholds each ambiguous field independently. The two counts come from
    // different inputs, so a positive value in one cannot legitimize a zero in
    // the other (#8259 review).

    await dao.upsertStats(
      pubkey: pubkey,
      // The REST social counts are the authoritative follower/following
      // numbers (#8197) and the only ones available before any relay work
      // finishes, so the profile header can render them immediately.
      followerCount: (social?.followerCount ?? 0) > 0
          ? social!.followerCount
          : null,
      followingCount: (social?.followingCount ?? 0) > 0
          ? social!.followingCount
          : null,
      // Same reasoning as the two counts above, and the same collapse:
      // `get_user_stats` maps both a miss and a ClickHouse failure to a
      // default, so funnelcake answers 200 with `video_count: 0` when the
      // summary table is down. Withholding it lets `upsertStats` keep the
      // previous real count instead of overwriting it with an ambiguous zero
      // (#8403).
      videoCount: (stats?.videoCount ?? 0) > 0 ? stats!.videoCount : null,
      totalLikes: engagement?.totalReactions,
      totalViews: lifetimeTotal,
    );
  }

  /// Returns the creator's lifetime loop total to cache from [engagement],
  /// or `null` to keep whatever total the row already holds.
  ///
  /// The total is archived Vine loops plus Divine-era views. Funnelcake
  /// reports the archive as `engagement.archived_loops`; while it does not
  /// (an older backend, or one that could not compute it), the response
  /// carries Divine-era views only, and is therefore not allowed to lower a
  /// cached total, such as the archived total the classic Vine seed writes
  /// into this row while that row stays cached.
  ///
  /// A null `total_views` means funnelcake could not complete the view lookup.
  /// A reported zero is valid data. An incomplete response may raise a cached
  /// total but never lower it. When the view lookup failed and the archive
  /// adds nothing, the response knows no part of the total and caches nothing.
  Future<int?> _lifetimeTotalToCache(
    String pubkey,
    ProfileStatsDao dao,
    ProfileEngagementData engagement,
  ) async {
    final totalViews = engagement.totalViews;
    final archivedLoops = engagement.archivedLoops;
    if (totalViews == null && (archivedLoops ?? 0) == 0) return null;

    final divineViews = totalViews ?? 0;
    final total = (archivedLoops ?? 0) + divineViews;
    final isIncomplete = archivedLoops == null || totalViews == null;
    if (!isIncomplete) return total;

    final cachedTotal = (await dao.getStatsRaw(pubkey))?.totalViews ?? 0;
    return total < cachedTotal ? null : total;
  }

  /// Fetches a fresh profile and updates the local cache.
  ///
  /// Strategy:
  /// 1. Funnelcake REST API (fast, broad coverage)
  /// 2. Connected relays and indexer relays —
  ///    both fired **in parallel**, first valid result returns immediately
  ///    and slower sources may upgrade the cache if they are newer. With
  ///    [requireRawKind0], every relay on the user's list has to answer
  ///    instead, connected or not
  ///
  /// Skips all fetches if the pubkey is confirmed missing.
  /// Deduplicates concurrent calls for the same pubkey —
  /// only one fetch pipeline runs, and all callers share
  /// the result.
  ///
  /// Answers `null` without any network call for an account known to have
  /// requested deletion. Eviction leaves no cached row, so every cache-miss
  /// caller — three `autoDispose` profile providers, each re-instantiated per
  /// widget — would otherwise take the network branch on every rebuild and
  /// re-run the eviction. [revalidateVanishOnce] carries the self-heal instead,
  /// bounded to one request per pubkey per session.
  ///
  /// Returns `null` if no profile exists across all sources.
  /// On success, the profile is automatically cached locally.
  @override
  Future<UserProfile?> fetchFreshProfile({
    required String pubkey,
    bool requireRawKind0 = false,
    List<Duration> rawKind0RetryDelays = const [],
  }) async {
    final read = await _readFreshProfile(
      pubkey: pubkey,
      requireRawKind0: requireRawKind0,
      rawKind0RetryDelays: rawKind0RetryDelays,
    );
    // The account can be erased after the read resolves but before this
    // display caller resumes.
    return _vanished.containsKey(pubkey) ? null : read.profile;
  }

  @override
  Future<FreshProfileRead> readFreshProfile({
    required String pubkey,
    bool requireRawKind0 = false,
    List<Duration> rawKind0RetryDelays = const [],
  }) async {
    final read = await _readFreshProfile(
      pubkey: pubkey,
      requireRawKind0: requireRawKind0,
      rawKind0RetryDelays: rawKind0RetryDelays,
    );
    return read.asFreshRead;
  }

  @override
  Stream<FreshProfileRead> readProfileForEditing({
    required String pubkey,
  }) async* {
    final strictRead = _readFreshProfile(
      pubkey: pubkey,
      requireRawKind0: true,
      // A profile absent on the previous editor load may have been created
      // on another device since then.
      recheckMissingRawProfile: true,
      includeRestProjection: true,
    );
    // One silent relay holds the strict read up for about 10 seconds. The form
    // doesn't wait for it: the final answer refreshes what the user hasn't
    // edited, and a save reads strictly again for the tags and unknown fields.
    final early = await Future.any<UserProfile?>([
      _readEarlyProfile(pubkey),
      strictRead.then((_) => null),
    ]);
    if (early != null && !_vanished.containsKey(pubkey)) {
      yield (profile: early, conclusive: false);
    }

    final strict = await strictRead;
    // A later save must re-read Kind 0 for its tags and custom metadata,
    // including when this editor found a profile already cached by ingestion.
    if (_vanished.containsKey(pubkey)) {
      yield strict.asFreshRead;
      return;
    }
    _rawKind0ConfirmedMissing.remove(pubkey);
    final read = strict.profile != null
        ? strict
        : early != null
        ? _ProfileRead(early, conclusive: false)
        : await _readFreshProfile(pubkey: pubkey);
    final profile = read.profile;
    if (profile == null) {
      yield (profile: null, conclusive: strict.conclusive || read.conclusive);
      return;
    }
    final newest = await _newestForEditing(profile);
    yield (
      profile: newest,
      conclusive:
          identical(newest, profile) &&
          strict.profile != null &&
          strict.conclusive,
    );
  }

  /// The profile the API has or, failing that, the first relay to answer, for
  /// an editor to open on while [readProfileForEditing] reads strictly.
  ///
  /// Skips the local event cache, which can hold an older copy than a relay
  /// that is about to answer. Returns `null` when nothing is found or the read
  /// fails: the strict read beside it reports those.
  Future<UserProfile?> _readEarlyProfile(String pubkey) async {
    if (_vanished.containsKey(pubkey)) return null;
    try {
      final read = await _doFetchFreshProfile(
        pubkey,
        requireRawKind0: false,
        includeRestProjection: false,
        includeDefaultRelay: false,
        useEventCache: false,
      );
      final profile = read.profile;
      return profile == null ? null : await _newestForEditing(profile);
    } on Exception catch (e) {
      Log.warning(
        'The early read for the profile editor failed: $e',
        name: 'ProfileRepository.readProfileForEditing',
        category: LogCategory.relay,
      );
      return null;
    }
  }

  /// [profile], or the cached copy when that one is newer.
  ///
  /// Relays can still be serving an older Kind 0 after a local publish, and
  /// untouched editor fields must not be refilled with that older metadata. A
  /// cached REST row has lost the proof that its timestamp is real, so it only
  /// wins while its fields differ from the raw copy's.
  Future<UserProfile> _newestForEditing(UserProfile profile) async {
    final cached = await getCachedProfile(pubkey: profile.pubkey);
    if (cached == null) return profile;
    // Two raw copies signed in the same second are ordered by event ID.
    final cachedWins = cached.hasAuthoritativeTimestamp
        ? _compareProfileVersions(cached, profile) > 0 ||
              !profile.hasAuthoritativeTimestamp
        : cached.createdAt.isAfter(profile.createdAt) &&
              !_matchesRestFields(cached, profile);
    return cachedWins ? cached : profile;
  }

  /// What a settings-only save would publish from right now, for a settings
  /// screen that must not offer a change its save would refuse.
  ///
  /// `conclusive` is false when the copies found would defer that save, and
  /// `profile` is then null. A null `profile` with `conclusive` true means the
  /// account has confirmably published no Kind 0.
  ///
  /// [retryDelays] are the waits before each further relay read when one finds
  /// no Kind 0. Pass [includeDefaultRelay] when the save will also publish to
  /// the default relay whether or not it is on the user's list, as one with
  /// `allowVideoReuse` does.
  ///
  /// Throws [ProfileRelaysUnansweredException] when some of the relays did not
  /// answer, and [NoRelaysConnectedException] when none did.
  ///
  /// Not part of [ProfileReader]: confirming an ambiguously dated cached
  /// profile signs an API request.
  Future<FreshProfileRead> readProfileForSettingsSave({
    required String pubkey,
    List<Duration> retryDelays = const [],
    bool includeDefaultRelay = false,
  }) async {
    final (:seed, :deferReason) = await _findPublishSeed(
      pubkey,
      null,
      useLatestProfileFields: true,
      includeDefaultRelay: includeDefaultRelay,
      isLoad: true,
      retryDelays: retryDelays,
    );
    if (deferReason == null) return (profile: seed, conclusive: true);
    Log.info(
      'A settings save for ${pubkeyForLogs(pubkey)} would wait: $deferReason',
      name: 'ProfileRepository.readProfileForSettingsSave',
      category: LogCategory.relay,
    );
    return (profile: null, conclusive: false);
  }

  @override
  Future<FreshProfileRead> readRawProfileFromRelays({
    required String pubkey,
    String? onlyRelayUrl,
  }) async {
    // A blocked account is never looked up, so its miss proves nothing.
    if (_blockFilter?.call(pubkey) ?? false) {
      return (profile: null, conclusive: false);
    }
    try {
      final read = await _nostrClient.queryEventsDetailed(
        [
          Filter(kinds: [0], authors: [pubkey]),
        ],
        tempRelays: onlyRelayUrl == null ? null : [onlyRelayUrl],
        relayTypes: onlyRelayUrl == null
            ? RelayType.all
            : const [RelayType.temp],
        useCache: false,
        requireAllRelaysSettled: true,
      );
      return (
        profile: _newestKind0Profile(read.events),
        conclusive: !read.timedOut && !read.noRelays,
      );
    } on Exception catch (e) {
      Log.warning(
        'Kind 0 read from ${onlyRelayUrl ?? 'the connected relays'} '
        'failed: $e',
        name: 'ProfileRepository.readRawProfileFromRelays',
        category: LogCategory.relay,
      );
      return (profile: null, conclusive: false);
    }
  }

  /// Reads optional raw Kind 0 metadata without delaying the ordinary REST
  /// profile read. Accepts partial relay results; unsafe as a publish seed.
  ///
  /// Skips REST and raw-read missing memos so a later display refresh can
  /// discover newly published metadata. Relay failures return `null`; local
  /// cache failures and programming invariants propagate to the caller.
  @override
  Future<UserProfile?> fetchRawProfileForDisplay({
    required String pubkey,
  }) async {
    if (_vanished.containsKey(pubkey) ||
        (_blockFilter?.call(pubkey) ?? false)) {
      return null;
    }
    final key = '$pubkey#display-kind0';
    final existing = _inFlightFetches[key];
    if (existing != null) {
      final read = await existing;
      return _vanished.containsKey(pubkey) ? null : read.profile;
    }
    final future = _fetchFromRelaysParallel(
      pubkey,
      requireRawKind0: false,
      useCache: false,
      propagateProgrammingErrors: true,
    );
    _inFlightFetches[key] = future;
    try {
      final read = await future;
      if (_vanished.containsKey(pubkey)) return null;
      if (read.profile != null) await _cacheProfileIfNewer(read.profile!);
      return read.profile;
    } finally {
      unawaited(_inFlightFetches.remove(key));
    }
  }

  /// [fetchFreshProfile], also reporting whether an empty answer is
  /// conclusive — the publish seed needs that distinction, display does not.
  Future<_ProfileRead> _readFreshProfile({
    required String pubkey,
    bool requireRawKind0 = false,
    List<Duration> rawKind0RetryDelays = const [],
    bool recheckMissingRawProfile = false,
    bool includeRestProjection = false,
    bool includeDefaultRelay = false,
    DateTime? indexerWaitFor,
    _LegacyProfileSeedRead? legacySeedRead,
  }) {
    if (_vanished.containsKey(pubkey)) {
      revalidateVanishOnce(pubkey);
      // The relays are not asked, so a raw read, which a save is seeded from,
      // reports itself unfinished rather than absent.
      return Future.value(_ProfileRead(null, conclusive: !requireRawKind0));
    }

    return _readFreshProfileUnguarded(
      pubkey: pubkey,
      requireRawKind0: requireRawKind0,
      rawKind0RetryDelays: rawKind0RetryDelays,
      recheckMissingRawProfile: recheckMissingRawProfile,
      includeRestProjection: includeRestProjection,
      includeDefaultRelay: includeDefaultRelay,
      indexerWaitFor: indexerWaitFor,
      legacySeedRead: legacySeedRead,
    );
  }

  /// [fetchFreshProfile] without the vanish short-circuit.
  ///
  /// Only [revalidateVanishOnce] calls this directly, so a vanished pubkey has
  /// exactly one way back to the network per session.
  Future<UserProfile?> _fetchFreshProfileUnguarded({
    required String pubkey,
  }) async {
    final read = await _readFreshProfileUnguarded(pubkey: pubkey);
    return read.profile;
  }

  Future<_ProfileRead> _readFreshProfileUnguarded({
    required String pubkey,
    bool requireRawKind0 = false,
    List<Duration> rawKind0RetryDelays = const [],
    bool recheckMissingRawProfile = false,
    bool includeRestProjection = false,
    bool includeDefaultRelay = false,
    DateTime? indexerWaitFor,
    _LegacyProfileSeedRead? legacySeedRead,
  }) {
    if (requireRawKind0 &&
        !recheckMissingRawProfile &&
        legacySeedRead == null &&
        _rawKind0ConfirmedMissing.contains(pubkey)) {
      return Future.value(const _ProfileRead(null, conclusive: true));
    }

    // Clear stale _confirmedMissing so we always re-check the REST API.
    // The sentinel may have been set by a batch fetch when the user had
    // no Kind 0 profile, but they may have published one since then.
    _confirmedMissing.remove(pubkey);

    // A recovery attempt needs to retain late observations from its own read.
    if (legacySeedRead != null) {
      return _doFetchFreshProfileWithRetries(
        pubkey,
        requireRawKind0: requireRawKind0,
        rawKind0RetryDelays: rawKind0RetryDelays,
        includeRestProjection: includeRestProjection,
        includeDefaultRelay: includeDefaultRelay,
        indexerWaitFor: indexerWaitFor,
        legacySeedRead: legacySeedRead,
      );
    }

    // Deduplicate: return existing in-flight future if present.
    final baseKey = includeRestProjection
        ? '$pubkey#raw-with-rest-projection'
        : requireRawKind0
        ? '$pubkey#raw-kind0#retry-${rawKind0RetryDelays.length}'
        : pubkey;
    final fetchKey = [
      baseKey,
      if (includeDefaultRelay) 'default-relay',
      if (indexerWaitFor != null)
        'indexer-${indexerWaitFor.microsecondsSinceEpoch}',
    ].join('#');
    final existing = _inFlightFetches[fetchKey];
    if (existing != null) return existing;

    final future = _doFetchFreshProfileWithRetries(
      pubkey,
      requireRawKind0: requireRawKind0,
      rawKind0RetryDelays: rawKind0RetryDelays,
      includeRestProjection: includeRestProjection,
      includeDefaultRelay: includeDefaultRelay,
      indexerWaitFor: indexerWaitFor,
    );
    _inFlightFetches[fetchKey] = future;

    return future.whenComplete(() => _inFlightFetches.remove(fetchKey));
  }

  Future<_ProfileRead> _doFetchFreshProfileWithRetries(
    String pubkey, {
    required bool requireRawKind0,
    required List<Duration> rawKind0RetryDelays,
    required bool includeRestProjection,
    required bool includeDefaultRelay,
    DateTime? indexerWaitFor,
    _LegacyProfileSeedRead? legacySeedRead,
  }) async {
    var read = await _doFetchFreshProfile(
      pubkey,
      requireRawKind0: requireRawKind0,
      includeRestProjection: includeRestProjection,
      includeDefaultRelay: includeDefaultRelay,
      indexerWaitFor: indexerWaitFor,
      legacySeedRead: legacySeedRead,
    );
    if (!requireRawKind0 || read.profile != null) return read;

    for (final delay in rawKind0RetryDelays) {
      // The strict relay read already asked again over new connections, so
      // another round would only keep the user waiting for the same silence.
      if (read.relayGap != null) return read;
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
      // An erasure learned during this read stops the retries. The caller
      // asked for more attempts, so the read is unfinished, not proof that no
      // Kind 0 exists: a save seeded from it would drop the relay copy's tags.
      if (_vanished.containsKey(pubkey)) {
        return const _ProfileRead(null, conclusive: false);
      }
      read = await _doFetchFreshProfile(
        pubkey,
        requireRawKind0: true,
        includeRestProjection: includeRestProjection,
        includeDefaultRelay: includeDefaultRelay,
        indexerWaitFor: indexerWaitFor,
        legacySeedRead: legacySeedRead,
      );
      if (read.profile != null) return read;
    }

    // Only a read every relay answered proves there is no Kind 0. A timeout,
    // a refusal or no relay at all must leave the next caller free to look
    // again, not cache the miss for the rest of the session.
    if (read.conclusive && legacySeedRead == null && !includeRestProjection) {
      _rawKind0ConfirmedMissing.add(pubkey);
    }
    return read;
  }

  Future<_ProfileRead> _doFetchFreshProfile(
    String pubkey, {
    required bool requireRawKind0,
    required bool includeRestProjection,
    required bool includeDefaultRelay,
    bool useEventCache = true,
    DateTime? indexerWaitFor,
    _LegacyProfileSeedRead? legacySeedRead,
  }) async {
    // The relays are not asked about an erased account, so a raw read, which a
    // save is seeded from, reports itself unfinished rather than absent.
    final vanished = _ProfileRead(null, conclusive: !requireRawKind0);
    // A blocked account is never looked up, so its miss proves nothing.
    if (_blockFilter?.call(pubkey) ?? false) {
      return const _ProfileRead(null, conclusive: false);
    }

    UserProfile? restProjection;
    DateTime? apiTimestamp;
    // Step 1: Try Funnelcake REST API (fast, broad coverage).
    if (_funnelcakeApiClient?.isAvailable ?? false) {
      try {
        final previousVanish = _vanished[pubkey];
        final result = await getUserProfileFromApi(pubkey: pubkey);
        final currentVanish = _vanished[pubkey];
        if (currentVanish != null &&
            currentVanish != previousVanish &&
            currentVanish != ProfileVanishState._hydratedMarker) {
          // Another lookup erased the account while this answer was pending,
          // so the answer is older than that verdict. A raw read never reached
          // the relays, so it reports itself unfinished rather than absent.
          return vanished;
        }
        switch (result) {
          case UserProfileVanished():
            // The account asked to be erased. Drop every local trace and stop
            // — unconditionally, even under requireRawKind0, so the relay
            // fallback cannot resurrect what we just deleted. A raw read
            // reports itself unfinished, since the relays were not asked.
            // A failed eviction write stops here too: the catch below would
            // take it for a REST failure and ask the relays.
            try {
              await _applyVanish(pubkey);
            } on Exception catch (e, stackTrace) {
              Log.warning(
                'Recording the erasure of ${pubkeyForLogs(pubkey)} failed',
                name: 'ProfileRepository.fetchFreshProfile',
                category: LogCategory.api,
                error: e,
                stackTrace: stackTrace,
              );
            }
            return vanished;
          case UserProfileFound():
            apiTimestamp = result.profile.createdAt;
            // Self-heal: the server says this account is live, so forget any
            // vanish we recorded earlier. Without this a single wrong
            // `has_vanish_request: true` + null profile would erase the account
            // from this device forever.
            if (!await _clearVanish(pubkey)) {
              return vanished;
            }
            final funnelcakeProfile = UserProfile.fromUserProfileFound(
              result,
              fallbackCreatedAt: _unknownProfileTimestamp,
            );
            _noteRestProfile(funnelcakeProfile);
            if (includeRestProjection) restProjection = funnelcakeProfile;
            await _cacheProfileStatsFromResult(pubkey, result);

            if (result.profile.createdAt != null && !requireRawKind0) {
              // Funnelcake exposes the original Nostr Kind 0 `created_at`
              // (the `profile.profile_updated` field), so a newest-wins
              // merge against the local cache is safe — a stale Funnelcake
              // copy can no longer clobber a freshly-saved bio, and a
              // genuinely newer Funnelcake profile can upgrade an older
              // local one (#3141).
              final existing = await _userProfilesDao.getProfile(pubkey);
              final funnelcakeWon = await _cacheProfileIfNewer(
                funnelcakeProfile,
                cached: existing,
                cachedResolved: true,
              );
              // Mirror the cache decision exactly: when the Funnelcake copy
              // did not win (older-or-equal, so the cache kept `existing`),
              // return `existing` too. Returning the Funnelcake copy here
              // would hand the caller a profile that disagrees with the
              // cache and may be missing fields the local one carries
              // (lud06, eventId, custom rawData).
              return _ProfileRead(
                funnelcakeWon
                    ? funnelcakeProfile
                    : existing?.copyWith(
                        hasAuthoritativeTimestamp:
                            existing.hasAuthoritativeTimestamp ||
                            (funnelcakeProfile.hasAuthoritativeTimestamp &&
                                existing.createdAt.isAtSameMomentAs(
                                  funnelcakeProfile.createdAt,
                                )),
                      ),
                conclusive: true,
              );
            }

            // Defensive fallback: a found profile without a parseable
            // timestamp. Keep the conservative behavior — only write to
            // cache when no local profile exists yet, otherwise fall
            // through to the relay/indexer path so a newer Kind 0 on
            // relays can still upgrade the cache.
            final existing = await _userProfilesDao.getProfile(pubkey);
            if (existing == null && !requireRawKind0) {
              await _userProfilesDao.upsertProfile(funnelcakeProfile);
              return _ProfileRead(funnelcakeProfile, conclusive: true);
            }
          // Local profile exists — let the relay/indexer path below run
          // so a newer Kind 0 can still win.
          case UserProfileNotPublished():
            // User exists but has no Kind 0. Cache stats and skip relay
            // fallback — the profile genuinely does not exist yet.
            if (!await _clearVanish(pubkey)) {
              return vanished;
            }
            await _cacheProfileStatsFromResult(pubkey, result);
            if (requireRawKind0) {
              break;
            }
            _confirmedMissing.add(pubkey);
            return const _ProfileRead(null, conclusive: true);
          case null:
            // 404 — user not found at all; fall through to relay.
            break;
        }
      } on Exception catch (e) {
        Log.warning(
          'REST API profile fetch failed: $e',
          name: 'ProfileRepository.fetchFreshProfile',
          category: LogCategory.api,
        );
      }
    }

    // A shared erasure can arrive during REST or a local write. Keep the
    // one REST recheck available, while suppressing relay fallback until
    // Funnelcake confirms the account is active again.
    if (_vanished.containsKey(pubkey)) {
      return vanished;
    }

    // Step 2: Ask the user's relays and the indexer relays concurrently. A
    // display read returns the first valid profile and lets slower sources
    // upgrade the cache; a raw read waits for every relay it needs.
    final relayRead = await _fetchFromRelaysParallel(
      pubkey,
      requireRawKind0: requireRawKind0,
      includeDefaultRelay: includeDefaultRelay,
      useCache: useEventCache,
      indexerWaitFor: indexerWaitFor,
      legacySeedRead: legacySeedRead,
    );
    if (_vanished.containsKey(pubkey)) {
      return vanished;
    }
    final relayProfile = relayRead.profile;
    // Keep the successful REST response from this load when relays have no
    // profile or are behind its timestamp. Republishing still requires raw.
    if (restProjection != null &&
        (relayProfile == null ||
            (restProjection.hasAuthoritativeTimestamp &&
                restProjection.createdAt.isAfter(relayProfile.createdAt)))) {
      if (!restProjection.hasAuthoritativeTimestamp) {
        // An undated projection cannot establish recency over a cached event.
        final cached = await getCachedProfile(pubkey: pubkey);
        if (cached != null) return relayRead.unconfirmed(cached);
      }
      await _cacheProfileIfNewer(restProjection);
      return relayRead.unconfirmed(restProjection);
    }
    // The API already has a newer Kind 0 than the relays serve, or one they do
    // not have. A raw read must not present the older copy as current.
    if (requireRawKind0 &&
        apiTimestamp != null &&
        (relayProfile == null ||
            apiTimestamp.isAfter(relayProfile.createdAt))) {
      return relayRead.unconfirmed(null);
    }
    if (relayProfile != null) {
      await _cacheProfileIfNewer(relayProfile);
      if (_vanished.containsKey(pubkey)) {
        return vanished;
      }
      return relayRead;
    }

    if (requireRawKind0) {
      return relayRead;
    }

    // Relay/indexer found nothing. If a local profile already exists
    // (e.g. Funnelcake had a hit but we skipped its upsert to protect
    // a freshly-saved bio), return it as a fallback rather than null.
    final fallback = await _userProfilesDao.getProfile(pubkey);
    if (fallback != null) return _ProfileRead(fallback, conclusive: true);

    // Empty relay/indexer results are indeterminate: queryEvents discards
    // timeout and participation details, so only an explicit server sentinel
    // can establish that no Kind 0 has been published.
    Log.debug(
      'No profile resolved for ${pubkeyForLogs(pubkey)} across all sources',
      name: 'ProfileRepository.fetchFreshProfile',
      category: LogCategory.relay,
    );
    return _ProfileRead(null, conclusive: relayRead.conclusive);
  }

  void _noteRestProfile(UserProfile profile) {
    if (!profile.hasAuthoritativeTimestamp || !_mayBeSigner(profile.pubkey)) {
      return;
    }
    _noteNewest(_newestRestProfileCreatedAt, profile);
  }

  void _noteTags(UserProfile profile) {
    if (profile.rawTags.isEmpty || !_mayBeSigner(profile.pubkey)) return;
    _noteNewest(_newestTaggedProfileCreatedAt, profile);
  }

  /// Whether the signed-in account can be [pubkey]. Only its saves read the
  /// noted timestamps. Until the client knows its key, keep every entry rather
  /// than lose the signer's.
  bool _mayBeSigner(String pubkey) {
    final signer = _nostrClient.publicKey;
    return signer.isEmpty || pubkey == signer;
  }

  static void _noteNewest(Map<String, DateTime> newest, UserProfile profile) {
    if (!profile.hasAuthoritativeTimestamp) return;
    final known = newest[profile.pubkey];
    if (known == null || profile.createdAt.isAfter(known)) {
      newest[profile.pubkey] = profile.createdAt;
    }
  }

  /// Upserts [profile] into the local cache only when it is strictly newer
  /// than the currently-cached profile for the same pubkey, or when raw Kind 0
  /// metadata completes an equal-timestamp REST projection.
  ///
  /// Returns `true` when the cache was written ([profile] won), `false` when
  /// an existing, newer-or-equal cache entry was kept.
  ///
  /// Pass [cached] together with `cachedResolved: true` when the caller has
  /// already read the current cache entry, to skip a redundant DAO read. A
  /// `null` [cached] with [cachedResolved] true means "confirmed no local
  /// profile".
  Future<bool> _cacheProfileIfNewer(
    UserProfile profile, {
    UserProfile? cached,
    bool cachedResolved = false,
  }) async {
    // Same guard as cacheProfile: the relay path writes through here.
    if (_vanished.containsKey(profile.pubkey)) return false;
    _noteTags(profile);

    final cachedProfile = cachedResolved
        ? cached
        : await _userProfilesDao.getProfile(profile.pubkey);
    if (!cachedResolved && _vanished.containsKey(profile.pubkey)) return false;
    if (cachedProfile != null &&
        !profile.createdAt.isAfter(cachedProfile.createdAt)) {
      final rawCompletesProjection =
          profile.createdAt.isAtSameMomentAs(cachedProfile.createdAt) &&
          !profile.isRestProjection &&
          cachedProfile.isRestProjection;
      if (!rawCompletesProjection) return false;
    }

    _confirmedMissing.remove(profile.pubkey);
    if (!profile.isRestProjection) {
      _rawKind0ConfirmedMissing.remove(profile.pubkey);
    }
    await _userProfilesDao.upsertProfile(profile);
    return true;
  }

  /// Queries the user's relays and indexer relays in parallel for a
  /// kind 0 profile event. Display reads return the first valid profile,
  /// then upgrade the cache if a slower source yields a newer event. Raw
  /// reads need an answer from every relay on the user's list, connected or
  /// not, and with [includeDefaultRelay] from the default relay too, because
  /// a subsequent publish replaces the copy each of them holds. When one does
  /// not answer, the read reports it as [_ProfileRead.relayGap].
  ///
  /// A raw-read miss is conclusive as soon as those relays answer. Indexers
  /// can supply a copy if they answered by then, but the read does not wait
  /// for them, because republished profiles do not land there. Only with
  /// [indexerWaitFor] does a raw read that has nothing or an older copy wait up
  /// to [_indexerWaitTimeout] for the indexer, which may hold the newer one. A
  /// conclusive raw read also counts the last save this repository confirmed,
  /// which the relays may not serve yet.
  Future<_ProfileRead> _fetchFromRelaysParallel(
    String pubkey, {
    required bool requireRawKind0,
    bool includeDefaultRelay = false,
    bool useCache = true,
    bool propagateProgrammingErrors = false,
    DateTime? indexerWaitFor,
    _LegacyProfileSeedRead? legacySeedRead,
  }) async {
    if (requireRawKind0) {
      UserProfile? indexerProfile;
      var indexerCompleted = false;
      var connectedReadCompleted = false;
      var connectedReadConclusive = false;
      var connectedReadFoundProfile = false;

      Future<void> handleIndexer() async {
        try {
          final profile = await _fetchFromIndexerRelays(
            pubkey,
            preserveSameSecondRivals: true,
          );
          indexerProfile = profile;
          indexerCompleted = true;
          legacySeedRead?.indexerProfile = profile;
          // Preserve cache upgrades when an indexer returns a newer copy
          // after a conclusive relay read that found a profile. A
          // conclusive miss there remains authoritative for raw reads.
          if (profile != null &&
              connectedReadCompleted &&
              connectedReadConclusive &&
              connectedReadFoundProfile) {
            await _cacheProfileIfNewer(profile);
          }
        } on Object {
          // Individual source failures should not abort the overall fetch.
        }
      }

      final indexerDone = handleIndexer();
      if (indexerWaitFor == null) unawaited(indexerDone);
      final indexerWait = indexerWaitFor == null
          ? null
          : indexerDone.timeout(_indexerWaitTimeout, onTimeout: () {});
      final connectedRead = await _readCurrentKind0(
        pubkey,
        includeDefaultRelay: includeDefaultRelay,
      );
      connectedReadCompleted = true;
      connectedReadConclusive = connectedRead.conclusive;
      connectedReadFoundProfile = connectedRead.profile != null;

      if (!connectedRead.conclusive) return connectedRead;

      var newestProfile = _newerVersion(
        connectedRead.profile,
        _lastSavedProfiles[pubkey],
      );
      if (indexerWaitFor != null &&
          (newestProfile == null ||
              newestProfile.createdAt.isBefore(indexerWaitFor))) {
        await indexerWait;
      }
      if (indexerCompleted) {
        newestProfile = _newerVersion(newestProfile, indexerProfile);
      }
      return _ProfileRead(newestProfile, conclusive: true);
    }

    final completer = Completer<_ProfileRead>();
    UserProfile? newestProfile;
    var remaining = 2;

    Future<void> handleSource(Future<UserProfile?> source) async {
      try {
        final profile = await source;
        if (profile != null) {
          final isNewer =
              newestProfile == null ||
              profile.createdAt.isAfter(newestProfile!.createdAt);
          if (isNewer) {
            newestProfile = profile;
            if (!completer.isCompleted) {
              completer.complete(_ProfileRead(profile, conclusive: true));
            } else {
              await _cacheProfileIfNewer(profile);
            }
          }
        }
      } on Exception {
        // Expected source failures leave the other source available.
      } on Object catch (error, stackTrace) {
        if (propagateProgrammingErrors) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          } else {
            // The display caller already returned and may be disposed. Keep
            // late failures observable without sending it an orphaned error.
            Log.error(
              'Late raw profile display source failed',
              name: 'ProfileRepository.fetchRawProfileForDisplay',
              error: error,
              stackTrace: stackTrace,
            );
          }
        }
        // Ordinary reads retain their source-isolation contract; see
        // "handles uncaught Error without hanging" in repository tests.
      } finally {
        remaining--;
        if (remaining == 0 && !completer.isCompleted) {
          completer.complete(const _ProfileRead(null, conclusive: false));
        }
      }
    }

    unawaited(
      handleSource(_fetchFromConnectedRelays(pubkey, useCache: useCache)),
    );
    unawaited(handleSource(_fetchFromIndexerRelays(pubkey)));

    return completer.future;
  }

  /// The current Kind 0 on the user's relays, for a read that can seed a
  /// republish. A publish replaces the profile on every relay it reaches, so
  /// one that did not answer leaves this unfinished: it may hold the only copy
  /// of a newer version (#11317).
  Future<_ProfileRead> _readCurrentKind0(
    String pubkey, {
    required bool includeDefaultRelay,
  }) async {
    try {
      final read = await _nostrClient.readCurrentVersion(
        kind: EventKind.metadata,
        pubkey: pubkey,
        extraRelays: [if (includeDefaultRelay) _nostrClient.defaultRelayUrl],
      );
      return switch (read) {
        CurrentVersionFound(:final event) => _ProfileRead(
          UserProfile.fromNostrEvent(event),
          conclusive: true,
        ),
        CurrentVersionAbsent() => const _ProfileRead(null, conclusive: true),
        CurrentVersionFailed() => _ProfileRead(
          null,
          conclusive: false,
          relayGap: read,
        ),
      };
    } on Exception catch (e) {
      Log.warning(
        'Reading the current Kind 0 failed: $e',
        name: 'ProfileRepository.fetchFreshProfile',
        category: LogCategory.relay,
      );
      return const _ProfileRead(null, conclusive: false);
    }
  }

  Future<UserProfile?> _fetchFromConnectedRelays(
    String pubkey, {
    required bool useCache,
  }) async {
    try {
      final event = useCache
          ? await _nostrClient.fetchProfile(pubkey)
          : await _nostrClient.fetchProfile(pubkey, useCache: false);
      if (event == null) return null;
      final profile = UserProfile.fromNostrEvent(event);
      Log.debug(
        'Fetched profile from connected relay',
        name: 'ProfileRepository.fetchFreshProfile',
        category: LogCategory.relay,
      );
      return profile;
    } on Exception catch (e) {
      Log.warning(
        'Connected relay fetch failed: $e',
        name: 'ProfileRepository.fetchFreshProfile',
        category: LogCategory.relay,
      );
      return null;
    }
  }

  Future<UserProfile?> _fetchFromIndexerRelays(
    String pubkey, {
    bool preserveSameSecondRivals = false,
  }) async {
    try {
      final events = await _nostrClient
          .queryEvents(
            [
              Filter(
                kinds: [0],
                authors: [pubkey],
                limit: preserveSameSecondRivals ? null : 5,
              ),
            ],
            tempRelays: _indexerRelays,
            useCache: false,
          )
          .timeout(const Duration(seconds: 5), onTimeout: () => <Event>[]);

      final profile = _newestKind0Profile(events);
      if (profile != null) {
        Log.debug(
          'Fetched profile from indexer relay',
          name: 'ProfileRepository.fetchFreshProfile',
          category: LogCategory.relay,
        );
        return profile;
      }
    } on Exception catch (e) {
      Log.warning(
        'Indexer relay fetch failed: $e',
        name: 'ProfileRepository.fetchFreshProfile',
        category: LogCategory.relay,
      );
    }
    return null;
  }

  /// The newest Kind 0 in [events] as a profile, or null when there is none.
  ///
  /// Relays do not guarantee newest-first ordering. Follow NIP-01: prefer
  /// the highest createdAt and then the lowest event ID for a same-second tie.
  static UserProfile? _newestKind0Profile(Iterable<Event> events) {
    Event? newest;
    for (final event in events) {
      if (event.kind != 0) continue;
      if (newest == null ||
          event.createdAt > newest.createdAt ||
          (event.createdAt == newest.createdAt &&
              event.id.compareTo(newest.id) < 0)) {
        newest = event;
      }
    }
    return newest == null ? null : UserProfile.fromNostrEvent(newest);
  }

  /// Publishes profile metadata to Nostr relays and updates the local cache.
  ///
  /// Supports two NIP-05 modes:
  /// - **Divine.video username**: When [username] is provided, constructs the
  ///   NIP-05 identifier as `_@<username>.divine.video`.
  /// - **External NIP-05**: When [nip05] is provided, uses it directly as the
  ///   full NIP-05 identifier (e.g., `alice@example.com`).
  ///
  /// If both [nip05] and [username] are provided, [nip05] takes precedence.
  /// When neither is provided and a [currentProfile] is supplied, the existing
  /// NIP-05 value is preserved from `currentProfile.rawData`. Pass
  /// [clearNip05] as `true` to explicitly remove the NIP-05 from the profile
  /// (overriding any value in `currentProfile.rawData`).
  ///
  /// Publishes through [NostrClient.sendProfileAwaitOk], so success means at
  /// least one relay confirmed the Kind 0 with an `OK true` (NIP-20) — a save
  /// that is accepted at the socket layer but then rejected by every relay
  /// surfaces as a failure rather than a false success. After a confirmed
  /// publish, the profile is cached locally for immediate subsequent reads.
  ///
  /// [allowVideoReuse] `false` writes [divineAllowVideoReuseKey] as JSON
  /// `false`, blocking others from remixing this account's videos; `true`
  /// removes the key, since absence already means allowed; null leaves the
  /// seed's value alone. A non-null [allowVideoReuse] also requires the
  /// default relay's `OK true`: remix consent readers settle on that relay's
  /// kind 0, so a save other relays accepted but it did not is a failure.
  ///
  /// The Kind 0 is stamped at least one second past the version it replaces
  /// and this device's last save, so relays keep it when the clock is behind.
  /// A stamp too far ahead of that clock also requires the default relay's
  /// `OK true`.
  ///
  /// Set [useLatestProfileFields] for a settings-only save that should take
  /// display name, bio, website, picture and banner from the resolved seed.
  /// [openingTaggedProfileCreatedAt] records tag evidence from the editor
  /// when its queued save no longer has the original raw profile.
  /// [knownProfileCreatedAt] records the newest authoritative profile
  /// timestamp a queued save knows of; it publishes only once a source serves
  /// that version or this device holds it raw, with no known tags to lose.
  /// Every save also waits for the newest raw Kind 0 a publish-seed read has
  /// returned this session, and a settings-only save for the newest profile
  /// REST has reported. The last save this repository confirmed counts as
  /// served, so the next one does not wait for the relays to catch up to it.
  ///
  /// [replacedMonetizationProviders] scopes [monetizationLinks] to the
  /// providers a screen edited: links for those providers are replaced by
  /// [monetizationLinks], and every other entry in the resolved seed is kept as
  /// stored, including disabled entries and providers this version does not
  /// know. Left null, [monetizationLinks] replaces the whole list.
  ///
  /// Throws [ProfileSaveCancelledException] if [shouldPublish] returns false
  /// after the preparatory reads, before sending the event.
  /// Throws [ProfileRelaysUnansweredException] before publishing when some of
  /// the relays it has to read did not answer, and [NoRelaysConnectedException]
  /// when none did or none is connected for the publish.
  /// Throws [ProfilePublishFailedException] when relays were reached but none
  /// confirmed the event (rejection, timeout, or a send failure such as the
  /// signer returning null). Throws [ProfilePublishSeedUnavailableException]
  /// before publishing when the current Kind 0 cannot safely seed the save.
  /// A Kind 0 replaces the previous one whole, so publishing from a local
  /// copy that cannot carry its tags would erase them. The save is deferred
  /// for the caller or the durable pending-save retry to try again. A save
  /// still waiting for an earlier one after [_maxSaveQueueWait] is deferred the
  /// same way.
  Future<UserProfile> saveProfileEvent({
    required String displayName,
    String? about,
    String? website,
    String? username,
    String? nip05,
    bool clearNip05 = false,
    String? picture,
    String? banner,
    Iterable<MonetizationLink>? monetizationLinks,
    Set<MonetizationLinkProvider>? replacedMonetizationProviders,
    bool? allowVideoReuse,
    UserProfile? currentProfile,
    bool useLatestProfileFields = false,
    DateTime? openingTaggedProfileCreatedAt,
    DateTime? knownProfileCreatedAt,
    bool Function()? shouldPublish,
  }) async {
    final previous = _profileSaveTail;
    final completed = Completer<void>();
    _profileSaveTail = completed.future;
    if (previous != null) {
      try {
        await previous.timeout(_maxSaveQueueWait);
      } on TimeoutException {
        // The saves queued behind this one still have to wait for [previous].
        completed.complete(previous);
        Log.warning(
          'Deferring profile save: an earlier one is still being signed or '
          'published',
          name: 'ProfileRepository.saveProfileEvent',
          category: LogCategory.relay,
        );
        throw const ProfilePublishSeedUnavailableException(
          'Failed to publish profile. Please try again.',
        );
      }
    }
    try {
      return await _saveProfileEvent(
        displayName: displayName,
        about: about,
        website: website,
        username: username,
        nip05: nip05,
        clearNip05: clearNip05,
        picture: picture,
        banner: banner,
        monetizationLinks: monetizationLinks,
        replacedMonetizationProviders: replacedMonetizationProviders,
        allowVideoReuse: allowVideoReuse,
        currentProfile: currentProfile,
        useLatestProfileFields: useLatestProfileFields,
        openingTaggedProfileCreatedAt: openingTaggedProfileCreatedAt,
        knownProfileCreatedAt: knownProfileCreatedAt,
        shouldPublish: shouldPublish,
      );
    } finally {
      if (identical(_profileSaveTail, completed.future)) {
        _profileSaveTail = null;
      }
      completed.complete();
    }
  }

  /// The `created_at` of a save built from [seed], or null when this device's
  /// clock is already past it.
  ///
  /// Relays keep the newest Kind 0, and the lowest id on a tie (NIP-01), but
  /// still accept the one they drop. The save has to be newer than the version
  /// it was built from, even when this device's clock is behind.
  int? _createdAtAfter(UserProfile? seed) {
    if (seed == null) return null;
    final replacedAt = seed.createdAt.millisecondsSinceEpoch ~/ 1000;
    return replacedAt >= _nowSeconds() ? replacedAt + 1 : null;
  }

  /// Whether only the default relay can confirm a save stamped [createdAt].
  bool _isFarAhead(int? createdAt) =>
      createdAt != null &&
      createdAt > _nowSeconds() + _maxUnconfirmedFutureSkew;

  int _nowSeconds() => clock.now().millisecondsSinceEpoch ~/ 1000;

  Future<UserProfile> _saveProfileEvent({
    required String displayName,
    String? about,
    String? website,
    String? username,
    String? nip05,
    bool clearNip05 = false,
    String? picture,
    String? banner,
    Iterable<MonetizationLink>? monetizationLinks,
    Set<MonetizationLinkProvider>? replacedMonetizationProviders,
    bool? allowVideoReuse,
    UserProfile? currentProfile,
    bool useLatestProfileFields = false,
    DateTime? openingTaggedProfileCreatedAt,
    DateTime? knownProfileCreatedAt,
    bool Function()? shouldPublish,
  }) async {
    // External NIP-05 takes precedence when provided.
    final resolvedNip05 =
        nip05 ??
        (username != null ? '_@${username.toLowerCase()}.divine.video' : null);

    // Re-seed from the freshest Kind 0 we can get from relays. This is the
    // only path that preserves arbitrary unknown fields (custom client keys,
    // NIP-39 `i` tags, `bot`, future NIP additions) — the REST API does not
    // expose them, and the profile cache stores no tags at all. The best local
    // seed — [currentProfile] when the caller supplied one, otherwise the
    // cached profile for the signing key — competes with the relay copy on
    // recency. Settings-only saves also consider a newer local Kind 0 that
    // arrived since the screen opened. A failed relay read defers the save.
    Future<UserProfile?> resolveSeed({required bool includeDefaultRelay}) =>
        _resolvePublishSeed(
          currentProfile,
          useLatestProfileFields: useLatestProfileFields,
          openingTaggedProfileCreatedAt: openingTaggedProfileCreatedAt,
          knownProfileCreatedAt: knownProfileCreatedAt,
          includeDefaultRelay: includeDefaultRelay,
        );
    // A save that needs the default relay replaces the copy there, also when
    // the user's list lacks it, so the read has to hear it first. Only the
    // seed's date shows whether the save would be stamped too far ahead.
    var seed = await resolveSeed(includeDefaultRelay: allowVideoReuse != null);
    if (allowVideoReuse == null && _isFarAhead(_createdAtAfter(seed))) {
      seed = await resolveSeed(includeDefaultRelay: true);
    }

    final newContent = Map<String, dynamic>.from(seed?.rawData ?? const {});

    // A settings-only save applies the normalized fields from the resolved
    // seed so it keeps changes made to the profile since the caller's read.
    // For editor saves, the submitted form fields are authoritative.
    final fields = useLatestProfileFields
        ? (
            displayName: seed?.displayName ?? '',
            about: seed?.about,
            website: seed?.website,
            picture: seed?.picture,
            banner: seed?.banner,
          )
        : (
            displayName: displayName,
            about: about,
            website: website,
            picture: picture,
            banner: banner,
          );
    if (!useLatestProfileFields || newContent.containsKey('display_name')) {
      newContent['display_name'] = fields.displayName;
    }
    if (fields.about case final about? when about.isNotEmpty) {
      newContent['about'] = about;
    } else {
      newContent.remove('about');
    }
    if (fields.website case final website?) {
      if (website.isNotEmpty) {
        newContent['website'] = website;
      } else {
        newContent.remove('website');
      }
    }
    if (fields.picture case final picture? when picture.isNotEmpty) {
      newContent['picture'] = picture;
    } else {
      newContent.remove('picture');
    }
    if (fields.banner case final banner? when banner.isNotEmpty) {
      newContent['banner'] = banner;
    } else {
      newContent.remove('banner');
    }

    // nip05 keeps the race-protected clear semantics from #4022:
    // an empty/null `effectiveNip05` only REMOVES the key when the caller
    // sets `clearNip05: true`. Otherwise the seed's nip05 (if any) survives.
    final effectiveNip05 = resolvedNip05;
    if (effectiveNip05 != null && effectiveNip05.isNotEmpty) {
      newContent['nip05'] = effectiveNip05;
    } else if (clearNip05) {
      newContent.remove('nip05');
    }

    if (monetizationLinks != null) {
      final encoded = replacedMonetizationProviders == null
          ? encodeMonetizationLinks(
              monetizationLinks.where((link) => link.enabled),
            )
          : _mergeMonetizationLinks(
              newContent[divineMonetizationLinksKey],
              monetizationLinks,
              replacedMonetizationProviders,
            );
      if (encoded.isEmpty) {
        newContent.remove(divineMonetizationLinksKey);
      } else {
        newContent[divineMonetizationLinksKey] = encoded;
      }
    }

    if (allowVideoReuse == false) {
      newContent[divineAllowVideoReuseKey] = false;
    } else if (allowVideoReuse == true) {
      newContent.remove(divineAllowVideoReuseKey);
    }

    // Every other key — lud16, lud06, website, bot, NIP-39 `i` tags,
    // custom client fields, future NIPs — flows through from the seed
    // untouched. Adding new editable fields here MUST keep that invariant.

    final rawTags = seed?.rawTags ?? const <List<String>>[];
    final createdAt = _createdAtAfter(seed);
    // Remix consent readers trust the default relay's kind 0 on its own, so
    // a save that sets the block only counts once the default relay has it.
    // Nor can this device tell whether that relay refuses a stamp far ahead of
    // the local clock: that depends on the relay's own clock.
    final requireDefaultRelay =
        allowVideoReuse != null || _isFarAhead(createdAt);
    if (shouldPublish?.call() == false) {
      throw const ProfileSaveCancelledException();
    }
    final result = rawTags.isEmpty
        ? await _nostrClient.sendProfileAwaitOk(
            profileContent: newContent,
            requireDefaultRelay: requireDefaultRelay,
            createdAt: createdAt,
          )
        : await _nostrClient.sendProfileAwaitOk(
            profileContent: newContent,
            tags: rawTags,
            requireDefaultRelay: requireDefaultRelay,
            createdAt: createdAt,
          );

    // Switch exhaustively over the typed result — no post-failure
    // connectedRelays snapshot needed.
    switch (result) {
      case PublishSuccess(:final event):
        final profile = UserProfile.fromNostrEvent(event);
        _rawKind0ConfirmedMissing.remove(profile.pubkey);
        _lastSavedProfiles.update(
          profile.pubkey,
          (previous) => profile.createdAt.isAfter(previous.createdAt)
              ? profile
              : previous,
          ifAbsent: () => profile,
        );
        // A relay confirmed the kind-0 (OK true). The local cache write is
        // non-fatal from here on: a Drift hiccup must never turn a landed
        // publish into a thrown failure, or a durable re-drive would re-publish
        // an already-confirmed save forever (#3161 G3 / review). Callers that
        // need the cache warm re-read through the normal fetch path.
        try {
          await _userProfilesDao.upsertProfile(profile);
        } on Object catch (e) {
          Log.warning(
            'profile cache upsert after a confirmed publish failed '
            '(non-fatal): $e',
            name: 'ProfileRepository.saveProfileEvent',
            category: LogCategory.storage,
          );
        }
        return profile;

      case PublishNoRelays():
        Log.error(
          'sendProfileAwaitOk: no connected relays after retry',
          name: 'ProfileRepository.saveProfileEvent',
          category: LogCategory.relay,
        );
        throw const NoRelaysConnectedException(
          'No relays connected. Check your connection and try again.',
        );

      case PublishFailed():
        Log.error(
          'sendProfileAwaitOk: relay rejected the event or no relay confirmed',
          name: 'ProfileRepository.saveProfileEvent',
          category: LogCategory.relay,
        );
        throw const ProfilePublishFailedException(
          'Failed to publish profile. Please try again.',
        );
    }
  }

  // -------------------------------------------------------------------------
  // Pending-save slot (#3161): durable, background-re-driven profile save.
  // -------------------------------------------------------------------------

  /// Persist [payload] to the durable pending-save slot so a failed kind-0
  /// publish is re-driven in the background when connectivity returns.
  ///
  /// Latest intent wins — a fresh save replaces any in-flight row (kind 0 is
  /// replaceable). Pass [claimConfirmed] true when the divine.video username
  /// claim already succeeded for this payload (or when no claim is needed), so
  /// the re-drive skips the idempotent HTTP claim round-trip.
  ///
  /// Returns the `generation` token stamped on the queued row so the caller
  /// can scope its own [drivePendingSave] to exactly this intent. Returns null
  /// when no [PendingProfileSavesDao] was injected (a no-op).
  Future<String?> enqueuePendingSave(
    PendingProfileSave payload, {
    required bool claimConfirmed,
  }) async {
    final dao = _pendingProfileSavesDao;
    if (dao == null) return null;
    return dao.upsert(
      PendingProfileSaveEntry(
        userPubkey: payload.pubkey,
        payloadJson: payload.encode(),
        claimConfirmed: claimConfirmed,
        queuedAt: DateTime.now(),
      ),
    );
  }

  /// Reactive view of the pending save for [pubkey], or null when none is
  /// queued (e.g. after a confirmed publish clears it). Emits nothing when no
  /// [PendingProfileSavesDao] was injected.
  Stream<PendingProfileSaveEntry?> watchPendingSave(String pubkey) {
    final dao = _pendingProfileSavesDao;
    if (dao == null) return const Stream.empty();
    return dao.watch(pubkey);
  }

  /// The current pending save for [pubkey], or null.
  Future<PendingProfileSaveEntry?> getPendingSave(String pubkey) async {
    return _pendingProfileSavesDao?.get(pubkey);
  }

  /// Delete the pending save for [pubkey] (e.g. on an explicit user discard).
  Future<void> clearPendingSave(String pubkey) async {
    await _pendingProfileSavesDao?.clear(pubkey);
  }

  /// Reset a `syncing` slot back to `pending` for [pubkey] — call once on cold
  /// start so a save interrupted mid-publish is retried.
  Future<void> resetInterruptedPendingSave(String pubkey) async {
    await _pendingProfileSavesDao?.resetSyncingToPending(pubkey);
  }

  /// Re-queue the save for [pubkey] that the background retry gave up on, with
  /// a fresh retry budget and a new generation, so the retry service drives it
  /// again. Returns whether a failed save was re-queued: false when nothing is
  /// queued, when the queued save has not failed, or when no
  /// [PendingProfileSavesDao] was injected.
  Future<bool> retryFailedPendingSave(String pubkey) async {
    return await _pendingProfileSavesDao?.retryFailed(pubkey) ?? false;
  }

  /// Attempt to publish the queued save for [pubkey] once.
  ///
  /// Claim-first (only when not yet confirmed and a divine.video username is
  /// requested), then publish the kind-0 re-seeded from the freshest cached
  /// profile. On a relay-confirmed publish the slot is cleared (and the profile
  /// cached by [saveProfileEvent], non-fatally), returning
  /// [PendingSaveDriveOutcome.confirmed]. Slot bookkeeping on failure (retry
  /// count, mark-failed) is the caller's (retry service's) job — this method
  /// reports the typed outcome, writes the newest profile timestamps it saw
  /// and the relays that did not answer into the queued payload, and never
  /// increments retries.
  ///
  /// Every slot mutation here (claim-confirmed, payload, clear) is guarded by
  /// the generation captured at read time, so a newer save that replaces the
  /// row while this drive awaits relay work is never cleared or reclassified —
  /// the newer intent is left queued to be driven on its own (#3161 review).
  /// Pass [expectedGeneration] (from [enqueuePendingSave] / the retry service)
  /// to additionally bail out with [PendingSaveDriveOutcome.noPendingSave] when
  /// the row was already superseded before this drive started; omit it to drive
  /// whatever intent is currently queued.
  ///
  /// Throws only unexpected (non-[ProfileRepositoryException]) errors, which
  /// the retry service treats as a retryable failure.
  Future<PendingSaveDriveOutcome> drivePendingSave(
    String pubkey, {
    String? expectedGeneration,
  }) async {
    final dao = _pendingProfileSavesDao;
    if (dao == null) return PendingSaveDriveOutcome.noPendingSave;

    final entry = await dao.get(pubkey);
    if (entry == null) return PendingSaveDriveOutcome.noPendingSave;

    // A newer save replaced the row after the caller captured the generation
    // it wanted driven — that newer intent owns delivery now; don't touch it.
    if (expectedGeneration != null && entry.generation != expectedGeneration) {
      return PendingSaveDriveOutcome.noPendingSave;
    }
    final generation = entry.generation;

    final payload = PendingProfileSave.decode(entry.payloadJson);

    if (!entry.claimConfirmed && payload.requiresClaim) {
      final result = await claimUsername(username: payload.username!);
      switch (result) {
        case UsernameClaimSuccess():
          await dao.markClaimConfirmed(pubkey, generation: generation);
        case UsernameClaimTaken():
        case UsernameClaimReserved():
          return PendingSaveDriveOutcome.permanentFailure;
        case UsernameClaimNetworkError():
        case UsernameClaimError():
          return PendingSaveDriveOutcome.retryableFailure;
        case UsernameClaimInvalidFormat():
          return PendingSaveDriveOutcome.permanentFailure;
      }
    }

    try {
      final currentProfile = await getCachedProfile(pubkey: pubkey);
      // saveProfileEvent only returns on a relay-confirmed OK true, and its
      // post-publish cache write is non-fatal, so reaching here means the
      // kind-0 landed. Clearing the slot is generation-guarded: if a newer
      // save replaced this row while we awaited the publish, the delete
      // affects zero rows and the newer intent survives to be driven on its
      // own — latest intent wins (#3161 review).
      await saveProfileEvent(
        displayName: payload.displayName,
        about: payload.about,
        website: payload.website,
        username: payload.username,
        nip05: payload.nip05,
        clearNip05: payload.clearNip05,
        picture: payload.picture,
        banner: payload.banner,
        monetizationLinks: payload.monetizationLinks,
        allowVideoReuse: payload.allowVideoReuse,
        currentProfile: currentProfile,
        useLatestProfileFields: payload.useLatestProfileFields,
        openingTaggedProfileCreatedAt: payload.openingTaggedProfileCreatedAt,
        knownProfileCreatedAt: payload.knownProfileCreatedAt,
      );
      await dao.clear(pubkey, generation: generation);
      return PendingSaveDriveOutcome.confirmed;
    } on ProfileRelaysUnansweredException catch (e) {
      await _keepDriveEvidence(
        dao,
        payload,
        generation,
        unansweredRelays: e.relays,
      );
      return PendingSaveDriveOutcome.retryableFailure;
    } on NoRelaysConnectedException {
      await _keepDriveEvidence(dao, payload, generation);
      return PendingSaveDriveOutcome.retryableFailure;
    } on ProfilePublishSeedUnavailableException {
      await _keepDriveEvidence(dao, payload, generation);
      return PendingSaveDriveOutcome.retryableFailure;
    } on ProfilePublishFailedException {
      await _keepDriveEvidence(dao, payload, generation);
      return PendingSaveDriveOutcome.retryableFailure;
    } on Object {
      await _keepDriveEvidence(dao, payload, generation);
      rethrow;
    }
  }

  /// Writes the newest profile timestamps this session has seen into a save
  /// that failed and stays queued, so a retry after a restart still knows what
  /// it must not undo. That is a raw Kind 0 a publish-seed read returned, or
  /// for a settings-only save also one the REST API reported, and the newest
  /// raw Kind 0 with tags.
  ///
  /// [unansweredRelays] replaces what an earlier drive wrote, so a save that
  /// now fails for another reason stops naming a relay.
  Future<void> _keepDriveEvidence(
    PendingProfileSavesDao dao,
    PendingProfileSave payload,
    String generation, {
    UnansweredProfileRelays? unansweredRelays,
  }) async {
    final known = _latest([
      payload.knownProfileCreatedAt,
      _newestSeenCreatedAt(
        payload.pubkey,
        settingsOnly: payload.useLatestProfileFields,
      ),
    ]);
    final tagged = _latest([
      payload.openingTaggedProfileCreatedAt,
      _newestTaggedProfileCreatedAt[payload.pubkey],
    ]);
    if (known == payload.knownProfileCreatedAt &&
        tagged == payload.openingTaggedProfileCreatedAt &&
        unansweredRelays == payload.unansweredRelays) {
      return;
    }
    await dao.updatePayload(
      payload.pubkey,
      payload
          .withDriveEvidence(
            openingTaggedProfileCreatedAt: tagged,
            knownProfileCreatedAt: known,
            unansweredRelays: unansweredRelays,
          )
          .encode(),
      generation: generation,
    );
  }

  /// The profile a [saveProfileEvent] publish is composed from, as chosen by
  /// [_findPublishSeed].
  ///
  /// Throws [ProfilePublishSeedUnavailableException] before anything is
  /// published when no copy can safely seed the save, naming the relays that
  /// did not answer in a [ProfileRelaysUnansweredException]. Throws
  /// [NoRelaysConnectedException] when none of them answered.
  Future<UserProfile?> _resolvePublishSeed(
    UserProfile? currentProfile, {
    required bool useLatestProfileFields,
    required DateTime? openingTaggedProfileCreatedAt,
    required DateTime? knownProfileCreatedAt,
    required bool includeDefaultRelay,
  }) async {
    // `??` short-circuits, so the signer is consulted only when the caller gave
    // us no profile to take a pubkey from.
    final pubkey = currentProfile?.pubkey ?? _signerPubkeyOrNull();
    if (pubkey == null) {
      return currentProfile;
    }
    final (:seed, :deferReason) = await _findPublishSeed(
      pubkey,
      currentProfile,
      useLatestProfileFields: useLatestProfileFields,
      openingTaggedProfileCreatedAt: openingTaggedProfileCreatedAt,
      knownProfileCreatedAt: knownProfileCreatedAt,
      includeDefaultRelay: includeDefaultRelay,
    );
    if (deferReason != null) throw _deferSave(pubkey, deferReason);
    return seed;
  }

  /// Picks the freshest available [UserProfile] to publish from. Prefers a
  /// relay-fetched Kind 0 (which carries the full raw event content as
  /// `rawData`) over [currentProfile] (which may have been hydrated from the
  /// Funnelcake REST API and is missing keys the REST schema does not expose).
  ///
  /// The local seed is the newer of [currentProfile] and the cached profile, so
  /// a save without a [currentProfile] is still a read-modify-write rather than
  /// a full replace that erases every field outside the form. The last save
  /// this repository confirmed counts as served by the relays, so a lagging
  /// relay or caller cannot drop its tags or unknown fields.
  ///
  /// Returns the relay copy unless the local seed is strictly newer and
  /// carries the relay copy's tags when it has any. Returns the local seed, or
  /// null, when every relay answered and none holds a Kind 0.
  ///
  /// Throws [ProfileRelaysUnansweredException] or [NoRelaysConnectedException]
  /// when a relay on the user's list, or with [includeDefaultRelay] the default
  /// relay, did not answer.
  ///
  /// Returns a `deferReason` instead when:
  /// - the relay read ended early for another reason (an exception, or
  ///   [_publishSeedReadTimeout]),
  /// - REST returns a newer timestamped profile than the relays serve, or one
  ///   they do not have; for a settings-only save an undated one counts too,
  /// - the relays and a raw local seed are behind a known authoritative
  ///   timestamp: a REST [currentProfile]'s, [knownProfileCreatedAt], the
  ///   newest raw Kind 0 a seed read has returned this session, or for a
  ///   settings-only save the newest REST has reported this session,
  /// - a tagless local seed would drop tags known from [currentProfile],
  ///   [openingTaggedProfileCreatedAt] or a raw Kind 0 read this session, or
  ///   carried by an older relay copy,
  /// - the local seed is a REST projection from the cache, which has lost its
  ///   timestamp's provenance, and [_canUseOlderRelayProfile] cannot confirm
  ///   that the older relay copy is current, or
  /// - the cached profile changed while the relays answered.
  ///
  /// The profile cache stores no tags, so publishing in these cases could
  /// erase tags or newer fields on relays.
  ///
  /// [isLoad] resolves the seed for a screen instead of a save. Its relay read
  /// is not capped at [_publishSeedReadTimeout].
  Future<({UserProfile? seed, String? deferReason})> _findPublishSeed(
    String pubkey,
    UserProfile? currentProfile, {
    required bool useLatestProfileFields,
    required bool includeDefaultRelay,
    DateTime? openingTaggedProfileCreatedAt,
    DateTime? knownProfileCreatedAt,
    bool isLoad = false,
    List<Duration> retryDelays = const [],
  }) async {
    ({UserProfile? seed, String? deferReason}) use(UserProfile? seed) =>
        (seed: seed, deferReason: null);
    ({UserProfile? seed, String? deferReason}) defer(String reason) =>
        (seed: null, deferReason: reason);

    // A settings caller can hold a dated profile while Drift still contains
    // an older install's REST row with a later load time. Include that row
    // from the start so it goes through legacy confirmation if needed.
    final cachedAtStart = await getCachedProfile(pubkey: pubkey);
    final localSeed =
        currentProfile == null ||
            (cachedAtStart?.createdAt.isAfter(currentProfile.createdAt) ??
                false) ||
            _supersedesProfile(cachedAtStart, currentProfile)
        ? cachedAtStart
        : currentProfile;
    final legacySeedRead =
        localSeed != null &&
            localSeed.isRestProjection &&
            !localSeed.hasAuthoritativeTimestamp
        ? _LegacyProfileSeedRead()
        : null;

    // The newest profile this save already knows of, before reading. A
    // settings-only save waits for the REST copy below, so its read has to
    // wait for an indexer that serves it too.
    final knownCreatedAt = _latest([
      if (currentProfile != null &&
          currentProfile.isRestProjection &&
          currentProfile.hasAuthoritativeTimestamp)
        currentProfile.createdAt,
      knownProfileCreatedAt,
      _newestSeenCreatedAt(pubkey, settingsOnly: useLatestProfileFields),
    ]);
    // The screen may still hold raw tags that a newer Drift row cannot carry.
    DateTime? newestTaggedAt() => _latest([
      if (currentProfile != null && currentProfile.rawTags.isNotEmpty)
        currentProfile.createdAt,
      openingTaggedProfileCreatedAt,
      _newestTaggedProfileCreatedAt[pubkey],
    ]);
    final reading = _readFreshProfile(
      pubkey: pubkey,
      requireRawKind0: true,
      rawKind0RetryDelays: retryDelays,
      // An earlier raw read can have recorded a miss before the creator
      // published their first Kind 0 on another device.
      recheckMissingRawProfile: true,
      // REST holding an undated profile that no relay serves also shows
      // the relays are behind. Settings-only saves wait for its raw metadata.
      includeRestProjection: useLatestProfileFields,
      includeDefaultRelay: includeDefaultRelay,
      // A known newer copy can be one only an indexer still serves. So can the
      // raw copy of a cached profile, which a load has no opening tags for.
      indexerWaitFor: _latest([
        knownCreatedAt,
        if (isLoad || newestTaggedAt() != null) _datedWithoutTags(localSeed),
      ]),
      legacySeedRead: legacySeedRead,
    );
    final read = isLoad
        ? await reading
        : await reading.timeout(
            _publishSeedReadTimeout,
            onTimeout: () => const _ProfileRead(null, conclusive: false),
          );
    if (read.relayGap case final gap?) {
      if (_relayGapFailure(gap) case final failure?) throw failure;
    }
    // The relays, or a shared read that began earlier, can miss the last save
    // this repository confirmed. It is the full Kind 0, with the tags and
    // unknown fields that a cached or REST copy cannot carry.
    final fresh = _newerVersion(read.profile, _lastSavedProfiles[pubkey]);
    if (!read.conclusive ||
        (fresh != null &&
            _supersedesProfile(legacySeedRead?.indexerProfile, fresh))) {
      return defer(
        'the current Kind 0 could not be confirmed: the read did not finish, '
        'or the relays are behind an indexer or the REST API',
      );
    }
    if (fresh != null) _noteNewest(_newestRelayProfileCreatedAt, fresh);
    // Another read can have seen a newer profile or its tags while this one
    // ran. Saves run one at a time, but loads and display reads overlap them.
    final waitFor = _latest([
      knownCreatedAt,
      _newestSeenCreatedAt(pubkey, settingsOnly: useLatestProfileFields),
    ]);
    // The raw copy this device holds counts as well. When nothing serves it any
    // more, the wait would otherwise never end; the tag checks below still
    // hold it back when it is known to have lost tags.
    final newestRaw = _latest([
      fresh?.createdAt,
      if (localSeed != null && !localSeed.isRestProjection) localSeed.createdAt,
    ]);
    if (waitFor != null && (newestRaw == null || newestRaw.isBefore(waitFor))) {
      return defer('relays have not caught up to a known newer profile');
    }
    final taggedAt = newestTaggedAt();
    if (taggedAt != null &&
        (localSeed?.rawTags.isEmpty ?? true) &&
        (fresh == null ||
            (fresh.rawTags.isEmpty && fresh.createdAt.isBefore(taggedAt)))) {
      return defer('the current Kind 0 cannot carry known opening tags');
    }

    // A concurrent refresh can replace the starting cache row while the
    // relays answer. Drift loses timestamp provenance on REST rows, so use
    // their stored time to detect an advance beyond both fetched inputs.
    final cached = await _userProfilesDao.getProfile(pubkey);
    final freshest =
        fresh == null ||
            (localSeed?.createdAt.isAfter(fresh.createdAt) ?? false) ||
            _supersedesProfile(localSeed, fresh)
        ? localSeed
        : fresh;
    if (isVanished(pubkey) ||
        (cached != null &&
            (freshest == null ||
                cached.createdAt.isAfter(freshest.createdAt) ||
                _supersedesProfile(cached, freshest)))) {
      return defer('the profile changed while checking the relays');
    }
    if (fresh == null) {
      return legacySeedRead == null
          ? use(localSeed)
          : defer('no signed Kind 0 can confirm the cached copy');
    }
    if (localSeed == null) {
      return use(fresh);
    }

    // Recency decides first. A field the user removed on another client leaves
    // the newest Kind 0 both newer *and* sparser, so letting key count override
    // recency would re-publish the deletion away.
    // A REST projection may predate a same-second signed replacement even
    // when it carries the actual event timestamp.
    if (_compareProfileVersions(fresh, localSeed) > 0 ||
        (localSeed.isRestProjection &&
            fresh.createdAt.isAtSameMomentAs(localSeed.createdAt))) {
      return use(fresh);
    }
    if (localSeed.createdAt.isAfter(fresh.createdAt)) {
      if (legacySeedRead != null) {
        return await _canUseOlderRelayProfile(localSeed, fresh, legacySeedRead)
            ? use(fresh)
            : defer('the older relay Kind 0 could not be confirmed');
      }
      // This app never edits tags, so a newer local copy should carry the
      // relay copy's. A cached one has none, and the relay has not indexed it
      // yet: wait for the relay to catch up rather than erase the tags.
      if (localSeed.rawTags.isEmpty && fresh.rawTags.isNotEmpty) {
        return defer(
          'the relays still serve an older Kind 0 than the local copy, '
          'which has no tags to carry',
        );
      }
      return use(localSeed);
    }

    // At the same timestamp the lower signed ID wins. If that revision
    // only exists in the cache, wait for its raw event, including its tags.
    if (localSeed.eventId.compareTo(fresh.eventId) < 0) {
      return defer('the relays have not served the winning Kind 0');
    }
    return use(fresh);
  }

  /// The newest profile this session has seen for [pubkey] that a save must
  /// wait for: a raw Kind 0 a publish-seed read returned, and for a
  /// [settingsOnly] save also one the REST API reported. The settings load,
  /// the seed read and a queued save's evidence all read it here, so they
  /// cannot disagree on what a save waits for.
  DateTime? _newestSeenCreatedAt(
    String pubkey, {
    required bool settingsOnly,
  }) => _latest([
    _newestRelayProfileCreatedAt[pubkey],
    if (settingsOnly) _newestRestProfileCreatedAt[pubkey],
  ]);

  static DateTime? _latest(Iterable<DateTime?> times) {
    DateTime? latest;
    for (final time in times.nonNulls) {
      if (latest == null || time.isAfter(latest)) latest = time;
    }
    return latest;
  }

  /// The [saved] link entries with those of the [replaced] providers, and of
  /// any provider in [edited], swapped for the enabled [edited] links.
  ///
  /// Every other saved entry is kept exactly as stored, including a disabled
  /// entry and one for a provider this version does not know, so a save for
  /// one provider cannot erase another written by a newer client.
  static List<Object?> _mergeMonetizationLinks(
    Object? saved,
    Iterable<MonetizationLink> edited,
    Set<MonetizationLinkProvider> replaced,
  ) {
    final editedByProvider = {for (final link in edited) link.provider: link};
    final keptByProvider = <MonetizationLinkProvider, List<Object?>>{};
    final keptUnknown = <Object?>[];
    for (final entry in saved is List ? saved : const <Object?>[]) {
      final provider = entry is Map
          ? MonetizationLinkProvider.fromValue(entry['provider'])
          : null;
      if (provider == null) {
        keptUnknown.add(entry);
      } else if (!replaced.contains(provider) &&
          !editedByProvider.containsKey(provider)) {
        (keptByProvider[provider] ??= []).add(entry);
      }
    }
    return [
      for (final provider in MonetizationLinkProvider.values) ...[
        if (editedByProvider[provider] case final link? when link.enabled)
          ...encodeMonetizationLinks([link]),
        ...?keptByProvider[provider],
      ],
      ...keptUnknown,
    ];
  }

  /// Orders profiles by timestamp and, when both have real Nostr event IDs,
  /// by NIP-01's lowest-ID rule. REST projections use synthetic IDs, which
  /// cannot establish the winner of an equal-timestamp conflict.
  static int _compareProfileVersions(UserProfile first, UserProfile second) {
    final order = first.createdAt.compareTo(second.createdAt);
    if (order != 0) return order;
    if (NostrHexUtils.isValidEventId(first.eventId) &&
        NostrHexUtils.isValidEventId(second.eventId)) {
      return second.eventId.compareTo(first.eventId);
    }
    return 0;
  }

  /// The timestamp of [profile] when it is authoritative and the profile came
  /// without tags, as every cached one does: its raw copy may still have some.
  static DateTime? _datedWithoutTags(UserProfile? profile) =>
      profile != null &&
          profile.hasAuthoritativeTimestamp &&
          profile.rawTags.isEmpty
      ? profile.createdAt
      : null;

  /// The newer of two raw Kind 0 versions, or [first] when neither is newer.
  static UserProfile? _newerVersion(UserProfile? first, UserProfile? second) {
    if (first == null) return second;
    if (second == null) return first;
    return _compareProfileVersions(second, first) > 0 ? second : first;
  }

  /// The failure to throw when [gap] left the current profile unknown, or null
  /// when every relay answered and the read ran out of time after that.
  ProfileRepositoryException? _relayGapFailure(CurrentVersionFailed gap) {
    // Not one relay answered, which points at the connection.
    if (gap.answeredRelays.isEmpty) {
      return const NoRelaysConnectedException(
        'No relay answered. Check your connection and try again.',
      );
    }
    final urls = {...gap.unansweredRelays, ...gap.incompleteRelays};
    if (urls.isEmpty) return null;
    final defaultRelay = normalizeRelayUrl(_nostrClient.defaultRelayUrl);
    return ProfileRelaysUnansweredException(
      UnansweredProfileRelays(
        urls.map(_withoutSecrets).toSet().toList(),
        includesDefaultRelay: urls.any(
          (url) => normalizeRelayUrl(url) == defaultRelay,
        ),
      ),
    );
  }

  /// [relayUrl] without its login, query and fragment, which can hold a secret.
  /// A queued save keeps the address on the device, even after a sign-out.
  static String _withoutSecrets(String relayUrl) {
    final uri = Uri.parse(relayUrl);
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  }

  /// Logs why a save is deferred and returns the retryable failure to throw.
  ///
  /// [drivePendingSave] maps it to a retryable outcome, so an editor save
  /// stays queued and the durable retry tries again later.
  ProfilePublishSeedUnavailableException _deferSave(
    String pubkey,
    String reason,
  ) {
    Log.warning(
      'Deferring profile save for ${pubkeyForLogs(pubkey)}: $reason. '
      'Publishing now could erase what only the relay copy holds.',
      name: 'ProfileRepository.saveProfileEvent',
      category: LogCategory.relay,
    );
    return const ProfilePublishSeedUnavailableException(
      'Failed to publish profile. Please try again.',
    );
  }

  /// The signing key this repository publishes as, or `null` when the client
  /// has no key yet.
  String? _signerPubkeyOrNull() {
    final pubkey = _nostrClient.publicKey;
    return pubkey.isEmpty ? null : pubkey;
  }

  /// A legacy REST load time can outrank the actual Kind 0 timestamp.
  /// Require agreement from storage and a subsequent live read, including
  /// the default relay's own response. Relay state can change while the
  /// storage check is pending or before a queued change reaches storage.
  Future<bool> _canUseOlderRelayProfile(
    UserProfile localSeed,
    UserProfile relayProfile,
    _LegacyProfileSeedRead legacySeedRead,
  ) async {
    final api = _funnelcakeApiClient;
    if (api == null ||
        !api.isAvailable ||
        !_matchesRestFields(localSeed, relayProfile)) {
      return false;
    }

    try {
      final eventId = await _confirmProfileVersion(
        api,
        pubkey: localSeed.pubkey,
      ).timeout(_legacySeedCheckTimeout);
      final pubkey = localSeed.pubkey;
      if (eventId != relayProfile.eventId ||
          isVanished(pubkey) ||
          _supersedesProfile(legacySeedRead.indexerProfile, relayProfile)) {
        return false;
      }

      if (!await relaysConfirmLegacyProfileVersion(
        nostrClient: _nostrClient,
        pubkey: pubkey,
        eventId: relayProfile.eventId,
        timeout: _legacySeedCheckTimeout,
        readDefaultRelay: (url) =>
            readRawProfileFromRelays(pubkey: pubkey, onlyRelayUrl: url),
      )) {
        return false;
      }

      final cached = await _userProfilesDao.getProfile(pubkey);
      // Drift cannot reconstruct a REST row's timestamp provenance. A row
      // dated after the seed we started with still invalidates this attempt.
      return !isVanished(pubkey) &&
          !(cached?.createdAt.isAfter(localSeed.createdAt) ?? false) &&
          !_supersedesProfile(legacySeedRead.indexerProfile, relayProfile) &&
          !_supersedesProfile(cached, relayProfile);
    } on Exception {
      // A signer or API failure cannot confirm an older seed. The normal
      // publish deferral keeps the edit queued.
      return false;
    }
  }

  static bool _supersedesProfile(UserProfile? observed, UserProfile candidate) {
    if (observed == null || !observed.hasAuthoritativeTimestamp) return false;
    final timeOrder = observed.createdAt.compareTo(candidate.createdAt);
    return timeOrder > 0 ||
        (timeOrder == 0 &&
            !observed.isRestProjection &&
            observed.eventId.compareTo(candidate.eventId) < 0);
  }

  Future<String?> _confirmProfileVersion(
    FunnelcakeApiClient api, {
    required String pubkey,
  }) async {
    final uri = api.currentProfileVersionUri(pubkey: pubkey);
    final authorization = await _nostrClient.createNip98AuthHeader(
      url: uri.toString(),
      method: 'GET',
    );
    if (authorization == null) return null;
    return api.getCurrentProfileVersion(
      pubkey: pubkey,
      authorization: authorization,
    );
  }

  /// Compares the fields exposed by Funnelcake. Historical cached projections
  /// use empty strings for absent fields.
  static bool _matchesRestFields(UserProfile projection, UserProfile profile) {
    String? nonEmpty(String? value) => value == '' ? null : value;
    String? restString(String key) {
      final value = profile.rawData[key];
      return value is String ? nonEmpty(value) : null;
    }

    return profile.pubkey == projection.pubkey &&
        restString('name') == nonEmpty(projection.name) &&
        restString('display_name') == nonEmpty(projection.displayName) &&
        restString('about') == nonEmpty(projection.about) &&
        restString('picture') == nonEmpty(projection.picture) &&
        restString('banner') == nonEmpty(projection.banner) &&
        restString('website') == nonEmpty(projection.website) &&
        restString('nip05') == nonEmpty(projection.nip05) &&
        restString('lud16') == nonEmpty(projection.lud16);
  }

  /// Claims a username via NIP-98 authenticated request.
  ///
  /// Makes a POST request to the name server's `/api/username/claim` with the
  /// username. The pubkey is extracted from the NIP-98 auth header by the
  /// server.
  ///
  /// Returns a [UsernameClaimResult] indicating success or the type of failure.
  Future<UsernameClaimResult> claimUsername({required String username}) async {
    final validation = validateDivineUsername(username);
    if (validation case DivineUsernameInvalid(:final failure)) {
      return UsernameClaimInvalidFormat(failure);
    }

    final normalizedUsername = (validation as DivineUsernameValid).normalized;
    final payload = jsonEncode({'name': normalizedUsername});

    final String authHeader;
    try {
      final header = await _nostrClient.createNip98AuthHeader(
        url: _usernameClaimUrl,
        method: 'POST',
        payload: payload,
      );

      if (header == null) {
        Log.error(
          'NIP-98 auth header generation returned null '
          '(username: $normalizedUsername)',
          name: 'ProfileRepository.claimUsername',
          category: LogCategory.auth,
        );
        return const UsernameClaimError('Nip98 authorization failed');
      }
      authHeader = header;
    } on Object catch (e, st) {
      // Signer threw (e.g. a Keycast RPC error or timeout). Neither
      // createNip98AuthHeader nor Nostr.signEvent catches, and the method's
      // own handler below is `on Exception`, so without this the throw left
      // claimUsername entirely — including for a fully keyed account. The
      // request never reached the server, so no name was claimed.
      Log.error(
        'NIP-98 auth header generation threw '
        '(username: $normalizedUsername): $e',
        name: 'ProfileRepository.claimUsername',
        category: LogCategory.auth,
        error: e,
        stackTrace: st,
      );
      return const UsernameClaimError('Signing failed');
    }

    final Response response;
    try {
      response = await _httpClient
          .post(
            Uri.parse(_usernameClaimUrl),
            headers: {
              'Authorization': authHeader,
              'Content-Type': 'application/json',
            },
            body: payload,
          )
          .timeout(_nameServerHttpTimeout);

      // Parse server error message if available
      String? serverError;
      if (response.statusCode != 200 && response.statusCode != 201) {
        try {
          final errorData = jsonDecode(response.body) as Map<String, dynamic>;
          serverError = errorData['error'] as String?;
        } on Exception {
          // Ignore JSON parse failures
        }
        Log.warning(
          'claim returned ${response.statusCode}: '
          '${serverError ?? "(no server error)"} '
          '(username: $normalizedUsername)',
          name: 'ProfileRepository.claimUsername',
          category: LogCategory.api,
        );
      }

      final result = switch (response.statusCode) {
        200 || 201 => const UsernameClaimSuccess(),
        400 => UsernameClaimError(serverError ?? 'Invalid username format'),
        403 => const UsernameClaimReserved(),
        409 => const UsernameClaimTaken(),
        _ => UsernameClaimError(
          serverError ?? 'Unexpected response: ${response.statusCode}',
        ),
      };
      if (result is UsernameClaimSuccess) {
        Log.info(
          'claim succeeded for $normalizedUsername',
          name: 'ProfileRepository.claimUsername',
          category: LogCategory.auth,
        );
      }
      return result;
    } on Exception catch (e, st) {
      Log.error(
        'claim network error (username: $normalizedUsername)',
        name: 'ProfileRepository.claimUsername',
        category: LogCategory.api,
        error: e,
        stackTrace: st,
      );
      return const UsernameClaimNetworkError();
    }
  }

  /// Looks up the active `@divine.video` name owned by [pubkeyHex].
  ///
  /// Returns [DivineUsernameNotFound] only when divine-name-server returned a
  /// valid 200 response with `found:false`. Network, timeout, non-200, and
  /// wrong-shaped responses return [DivineUsernameUnknown] so callers do not
  /// confuse "could not check" with "no name exists."
  @override
  Future<DivineUsernameLookup> lookupUsernameByPubkey({
    required String pubkeyHex,
  }) async {
    try {
      final response = await _httpClient
          .get(Uri.parse('$_usernameByPubkeyUrl/$pubkeyHex'))
          .timeout(_nameServerHttpTimeout);
      if (response.statusCode != 200) return const DivineUsernameUnknown();
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['found'] != true) return const DivineUsernameNotFound();
      final name = data['name'] as String?;
      final canonical = data['canonical'] as String?;
      if (name == null || canonical == null) {
        return const DivineUsernameUnknown();
      }
      return DivineUsernameFound(name: name, canonical: canonical);
    } on Object catch (e) {
      Log.warning(
        'by-pubkey lookup failed: $e',
        name: 'ProfileRepository.lookupUsernameByPubkey',
        category: LogCategory.api,
      );
      return const DivineUsernameUnknown();
    }
  }

  /// Resolves whether [pubkey] is a Divine identity, distinguishing a genuine
  /// verdict from an undetermined one.
  ///
  /// Used to bound "community" membership for viewer-suggested content
  /// warnings (#4771): only suggestions from pubkeys with a Divine identity
  /// count toward the display threshold. Anyone can still publish a label;
  /// this only decides which authors the app counts.
  ///
  /// Returns `true`/`false` on a genuine `200` verdict (cached for
  /// [_divineIdentityCacheTtl], 24h), and **`null`** when the lookup could
  /// not be determined — a network/timeout error, a non-200 response, or an
  /// unparseable/non-object body. `null` verdicts are never cached, so the
  /// next lookup retries. See the `_divineIdentityCacheTtl` note for the
  /// #4948 alignment.
  Future<bool?> resolveDivineIdentity(String pubkey) async {
    final normalized = pubkey.trim().toLowerCase();
    // An empty pubkey is genuinely not a Divine identity, not "undetermined".
    if (normalized.isEmpty) return false;

    final cached = _divineIdentityCache[normalized];
    if (cached != null &&
        DateTime.now().difference(cached.at) < _divineIdentityCacheTtl) {
      return cached.value;
    }

    bool? verdict;
    try {
      final response = await _httpClient
          .get(Uri.parse('$_usernameByPubkeyUrl/$normalized'))
          .timeout(_nameServerHttpTimeout);
      if (response.statusCode == 200) {
        // Decode-then-check: a naive cast throws a TypeError (an Error, not
        // an Exception) for valid non-object JSON like `[]`, escaping the
        // catch below instead of resolving to the documented sentinel.
        final body = jsonDecode(response.body) as Object?;
        if (body is Map<String, dynamic>) {
          verdict = body['found'] == true;
        }
      }
    } on Exception catch (e) {
      Log.warning(
        'by-pubkey lookup failed: $e',
        name: 'ProfileRepository.resolveDivineIdentity',
        category: LogCategory.api,
      );
    }

    // Only a genuine 200 verdict is cached; undetermined lookups stay
    // uncached so the next lookup retries (same posture as the backend
    // identity cache).
    if (verdict != null) {
      if (_divineIdentityCache.length >= _divineIdentityCacheMax &&
          !_divineIdentityCache.containsKey(normalized)) {
        _divineIdentityCache.remove(_divineIdentityCache.keys.first);
      }
      _divineIdentityCache[normalized] = (value: verdict, at: DateTime.now());
    }
    return verdict;
  }

  /// Checks if a username is available for registration.
  ///
  /// Queries the NIP-05 endpoint to check if the username is already registered
  /// on the server.
  ///
  /// This method performs shared client-side validation before making network
  /// calls so editor and repository behavior stay in sync.
  ///
  /// Returns a [UsernameAvailabilityResult] indicating:
  /// - [UsernameAvailable] if the username is not registered on the server
  /// - [UsernameTaken] if the username is already registered
  /// - [UsernameCheckError] if a network error occurs or the server returns
  ///   an unexpected response
  Future<UsernameAvailabilityResult> checkUsernameAvailability({
    required String username,
    String? currentUserPubkey,
  }) async {
    final validation = validateDivineUsername(username);
    if (validation case DivineUsernameInvalid(:final failure)) {
      return UsernameInvalidFormat(failure);
    }
    final normalizedUsername = (validation as DivineUsernameValid).normalized;

    // Server-side check using the name-server API which validates format
    // and checks availability in one call.
    Log.debug(
      'checking availability for $normalizedUsername',
      name: 'ProfileRepository.checkUsernameAvailability',
      category: LogCategory.api,
    );
    try {
      final response = await _httpClient
          .get(Uri.parse('$_usernameCheckUrl/$normalizedUsername'))
          .timeout(_nameServerHttpTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final available = data['available'] as bool? ?? false;
        final reason = data['reason'] as String?;
        final code = data['code'] as String?;

        if (available) {
          // Also check keycast — username must be available on both the name
          // server and the login server.
          try {
            final keycastResponse = await _httpClient
                .get(Uri.parse('$_keycastNip05Url?name=$normalizedUsername'))
                .timeout(_nameServerHttpTimeout);
            if (keycastResponse.statusCode == 200) {
              final keycastData =
                  jsonDecode(keycastResponse.body) as Map<String, dynamic>;
              final names = keycastData['names'] as Map<String, dynamic>? ?? {};
              if (names.containsKey(normalizedUsername)) {
                return const UsernameTaken();
              }
            }
            // If keycast returns non-200 or no names entry, treat as available
          } on Exception catch (e) {
            // If keycast is unreachable, don't block — name-server said OK
            Log.warning(
              'Keycast availability check failed (non-blocking): $e',
              name: 'ProfileRepository.checkUsernameAvailability',
              category: LogCategory.api,
            );
          }
          return const UsernameAvailable();
        }

        // Name is taken, but check if it's assigned to the current user
        // (e.g. admin-reserved name assigned to this pubkey).
        if (currentUserPubkey != null) {
          final ownerPubkey = data['pubkey'] as String?;
          if (ownerPubkey != null && ownerPubkey == currentUserPubkey) {
            return const UsernameAvailable();
          }
        }

        if (code == null) {
          Log.error(
            'Name server response missing required code field '
            '(username: $normalizedUsername, reason: $reason)',
            name: 'ProfileRepository.checkUsernameAvailability',
            category: LogCategory.api,
          );
          return const UsernameTaken();
        }
        return switch (code) {
          'reserved' => const UsernameReserved(),
          'burned' => const UsernameBurned(),
          'invalid_format' => const UsernameInvalidFormat(),
          // taken, pending_confirmation, or any unknown code
          _ => const UsernameTaken(),
        };
      } else {
        Log.warning(
          'name server returned ${response.statusCode} '
          '(username: $normalizedUsername)',
          name: 'ProfileRepository.checkUsernameAvailability',
          category: LogCategory.api,
        );
        return UsernameCheckError(
          'Server returned status ${response.statusCode}',
        );
      }
    } on Exception catch (e, st) {
      Log.error(
        'name-server network error (username: $normalizedUsername)',
        name: 'ProfileRepository.checkUsernameAvailability',
        category: LogCategory.api,
        error: e,
        stackTrace: st,
      );
      return UsernameCheckError('Network error: $e');
    }
  }

  /// Searches for user profiles via the Funnelcake REST API only.
  ///
  /// This is for latency-sensitive typeahead surfaces that should not wait
  /// for NIP-50 relay search. Server-sorted results normally preserve server
  /// order, except for known no-op sorts that need client fallback ranking.
  ///
  /// [offset] skips results for pagination.
  /// [sortBy] requests server-side sorting (e.g.,
  /// [profileSearchSortFollowers]).
  /// [hasVideos] filters to only users who have published at least one video.
  /// Returns empty list if query is empty, Funnelcake is unavailable, or the
  /// REST request fails.
  Future<List<UserProfile>> searchUsersFromApi({
    required String query,
    int limit = 50,
    int offset = 0,
    String? sortBy,
    bool hasVideos = false,
  }) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return [];
    if (!(_funnelcakeApiClient?.isAvailable ?? false)) return [];

    try {
      final restResults = await _funnelcakeApiClient!.searchProfiles(
        query: trimmedQuery,
        limit: limit,
        offset: offset,
        sortBy: sortBy,
        hasVideos: hasVideos,
      );
      final profiles = restResults
          .map((result) => result.toUserProfile())
          .where((p) => !(_blockFilter?.call(p.pubkey) ?? false));
      final enriched = await _enrichFromCache(profiles.toList());
      return _rankServerSortedPage(enriched, sortBy);
    } on Exception catch (e) {
      Log.warning(
        'REST profile search failed: $e',
        name: 'ProfileRepository.searchUsersFromApi',
        category: LogCategory.api,
      );
      return [];
    }
  }

  /// Searches for user profiles matching the query.
  ///
  /// Uses a hybrid search approach:
  /// 1. First tries Funnelcake REST API (fast, if available)
  /// 2. Then fetches via NIP-50 WebSocket (comprehensive, first page only)
  /// 3. Merges results (REST results take priority by pubkey)
  ///
  /// [offset] skips results for pagination. When offset > 0, the NIP-50
  /// WebSocket fallback is skipped since it doesn't support offset.
  /// [sortBy] requests server-side sorting (e.g.,
  /// [profileSearchSortFollowers]).
  /// When set, most server order is preserved, with targeted fallback ranking
  /// for known no-op sorts.
  /// [hasVideos] filters to only users who have published at least one video.
  ///
  /// Filters using [ProfileSearchFilter] if provided (only when no server-side
  /// sort is active), otherwise falls back to simple bestDisplayName matching.
  /// Returns list of [UserProfile] matching the search query.
  /// Returns empty list if query is empty or no results found.
  Future<List<UserProfile>> searchUsers({
    required String query,
    int limit = 200,
    int offset = 0,
    String? sortBy,
    bool hasVideos = false,
  }) async {
    if (query.trim().isEmpty) return [];

    final resultMap = <String, UserProfile>{};
    final useServerSort = sortBy != null;

    // Phase 1: Try Funnelcake REST API (fast)
    if (_funnelcakeApiClient?.isAvailable ?? false) {
      try {
        final restResults = await _funnelcakeApiClient!.searchProfiles(
          query: query,
          limit: limit,
          offset: offset,
          sortBy: sortBy,
          hasVideos: hasVideos,
        );
        for (final result in restResults) {
          resultMap[result.pubkey] = result.toUserProfile();
        }
        final withPic = restResults.where((r) => r.picture != null).length;
        Log.debug(
          'Phase 1 (REST): ${restResults.length} results, '
          '$withPic with picture',
          name: 'ProfileRepository.searchUsers',
          category: LogCategory.api,
        );
      } on Exception catch (e) {
        Log.warning(
          'Phase 1 (REST) failed: $e',
          name: 'ProfileRepository.searchUsers',
          category: LogCategory.api,
        );
      }
    }

    // Phase 2: NIP-50 WebSocket search (comprehensive, first page only)
    // Skip on paginated requests since NIP-50 doesn't support offset.
    if (offset == 0) {
      try {
        final events = await _nostrClient.queryUsers(query, limit: limit);
        for (final event in events) {
          final profile = UserProfile.fromNostrEvent(event);
          // Don't overwrite REST results - they may have more complete data
          resultMap.putIfAbsent(profile.pubkey, () => profile);
        }
        final wsProfiles = resultMap.values.toList();
        final wsWithPic = wsProfiles.where((p) => p.picture != null).length;
        Log.debug(
          'Phase 2 (WS): ${events.length} events, '
          'merged total: ${wsProfiles.length}, $wsWithPic with picture',
          name: 'ProfileRepository.searchUsers',
          category: LogCategory.relay,
        );
      } on Object catch (e) {
        Log.warning(
          'Phase 2 (WebSocket NIP-50) failed: $e',
          name: 'ProfileRepository.searchUsers',
          category: LogCategory.relay,
        );
      }
    }

    // Apply the injected block filter, consistent with searchUsersLocally
    // and searchUsersProgressive. Unblocking happens via the Safety
    // Settings blocked-users list, not via search findability.
    final blockFilter = _blockFilter;
    final profiles = blockFilter == null
        ? resultMap.values.toList()
        : resultMap.values.where((p) => !blockFilter(p.pubkey)).toList();

    // Enrich profiles from local SQLite cache (fill in missing pictures, etc.)
    final enrichedProfiles = await _enrichFromCache(profiles);

    // When server-side sorting is active, trust server order — unless the
    // requested sort had nothing to order by on this page.
    if (useServerSort) {
      return _rankServerSortedPage(enrichedProfiles, sortBy);
    }

    // Use custom search filter if provided, otherwise simple contains match
    if (_profileSearchFilter != null) {
      return _profileSearchFilter(query, enrichedProfiles);
    }

    final queryLower = query.toLowerCase();
    return enrichedProfiles.where((profile) {
      return profile.bestDisplayName.toLowerCase().contains(queryLower);
    }).toList();
  }

  /// Progressively streams user profile search results.
  ///
  /// Each yield carries a [ProgressiveSearchResult] envelope containing:
  /// - the accumulated, deduplicated, filter+boost-applied profile list
  /// - a per-source outcome map ([ProgressiveSearchResult.sources])
  /// - an [ProgressiveSearchResult.isComplete] flag on the terminal yield
  ///
  /// Funnelcake REST is the result whenever it answers: its page is published
  /// once, in the server's order, and the NIP-50 relays are not asked
  /// ([SearchSourceSkipped]). The local cache search runs beside it on the
  /// first page, but only to supply newer revisions of profiles on the page.
  ///
  /// When Funnelcake fails, takes longer than [_restSearchTimeout] or is
  /// unconfigured, the cache matches and a NIP-50 WebSocket search (bounded
  /// by [_nip50SearchTimeout]) stand in, published as each answers. Both run
  /// on the first page only. Remote requests start while durable vanish
  /// policy loads, but no results are emitted before it is loaded.
  ///
  /// On [offset] > 0 the local and NIP-50 phases are recorded as
  /// [SearchSourceSkipped]. When Funnelcake is unconfigured it is also
  /// recorded as [SearchSourceSkipped]. Any phase that throws (REST as
  /// an [Exception], NIP-50 as an [Object] since WebSocket errors
  /// surface as [Error]) is recorded as [SearchSourceFailed].
  ///
  /// When [boostPubkeys] is non-empty, profiles whose pubkey is in the set
  /// are promoted to the front of each emission while preserving the
  /// server-relative order within both the boosted and non-boosted groups.
  /// Typical use: pass the follow graph so followed users appear first on
  /// the initial search page. Callers should omit [boostPubkeys] on
  /// load-more requests so already-visible positions stay stable as the
  /// user scrolls.
  ///
  /// When the first-page [query] names a Divine username (`alice`,
  /// `@alice`, `alice.divine.video`), the name server is asked who owns it
  /// while the other sources run. If people search lists that account, it
  /// leads every yield from the REST phase on and is reported as
  /// [ProgressiveSearchResult.usernameOwnerPubkey]: the search index can miss
  /// an owner whose visible name differs from the handle, and other profiles
  /// can claim the same NIP-05.
  Stream<ProgressiveSearchResult> searchUsersProgressive({
    required String query,
    int limit = 200,
    int offset = 0,
    String? sortBy,
    bool hasVideos = false,
    Set<String>? boostPubkeys,
    SearchCancellationToken? cancellationToken,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty || _isSearchCancelled(cancellationToken)) {
      return const Stream.empty();
    }

    var consumerCancelled = false;
    bool isCancelled() =>
        consumerCancelled || _isSearchCancelled(cancellationToken);
    late final StreamController<ProgressiveSearchResult> controller;

    Future<void> searchAll() async {
      if (isCancelled()) return;
      // Each source awaits the policy before it publishes, and a failure then
      // fails the stream. ignore() only keeps a failure that arrives before
      // any source awaits it from also being reported as unhandled.
      final visibilityReady = loadVanishedPubkeys()..ignore();
      final resultMap = <String, UserProfile>{};
      // Cache matches, published only when REST does not answer.
      final localResults = <String, UserProfile>{};
      SearchSourceStatus? localOutcome;
      var localApplied = false;
      var restAnswered = false;
      // Cache matches published as results, which REST did not vouch for.
      final localPubkeys = <String>{};
      final restResultsByPubkey = <String, ProfileSearchResult>{};
      final serverSelectedPubkeys = <String>{};
      final sources = <SearchSource, SearchSourceStatus>{
        SearchSource.localCache: offset == 0
            ? const SearchSourcePending()
            : const SearchSourceSkipped(),
        SearchSource.funnelcakeApi: (_funnelcakeApiClient?.isAvailable ?? false)
            ? const SearchSourcePending()
            : const SearchSourceSkipped(),
        SearchSource.nip50Relay: offset == 0
            ? const SearchSourcePending()
            : const SearchSourceSkipped(),
      };
      final useServerSort = sortBy != null;
      int? nextRestOffset;
      var restHasMore = false;
      String? ownerPubkey;
      final ownerLookup =
          offset == 0 &&
              !hasVideos &&
              (_funnelcakeApiClient?.isAvailable ?? false)
          ? _lookUpUsernameOwner(trimmed)
          : null;
      final restPubkeys = <String>{};
      final restPositions = <String, int>{};

      List<UserProfile> rank(List<UserProfile> profiles) => _applyFilter(
        trimmed,
        profiles,
        useServerSort,
        boostPubkeys,
        sortBy: sortBy,
        pinnedPubkey: ownerPubkey,
        serverPositions: restPositions,
      );

      ProgressiveSearchResult snapshot({
        required bool isComplete,
        List<UserProfile>? enriched,
      }) => ProgressiveSearchResult(
        profiles: enriched ?? rank(resultMap.values.toList()),
        sources: Map.unmodifiable(sources),
        isComplete: isComplete,
        nextRestOffset: nextRestOffset,
        restHasMore: restHasMore,
        usernameOwnerPubkey: ownerPubkey,
      );

      void emit() {
        if (!isCancelled() && resultMap.isNotEmpty) {
          controller.add(snapshot(isComplete: false));
        }
      }

      // Merges a REST profile with its local revision. A cached copy wins
      // only with a canonical event ID and a strictly newer event timestamp;
      // otherwise the server's revision is kept whole, including the fields it
      // cleared.
      void mergeRestResult(ProfileSearchResult result) {
        if (isVanished(result.pubkey)) revalidateVanishOnce(result.pubkey);
        final cached = localResults[result.pubkey];
        final serverRevision = result.createdAt;
        // Compare event revisions before conversion: an older API can omit
        // created_at, and toUserProfile's fallback is not an event timestamp.
        // Cached REST and bundled seed projections lack event provenance.
        if (cached != null &&
            NostrHexUtils.isValidEventId(cached.eventId) &&
            serverRevision != null &&
            cached.createdAt.isAfter(serverRevision)) {
          // Counts are not part of the profile event, so the newer revision
          // still ranks and renders with the server's numbers.
          serverSelectedPubkeys.remove(result.pubkey);
          resultMap[result.pubkey] = cached.copyWith(
            rawData: {
              ...cached.rawData,
              if (result.followerCount != null)
                'follower_count': result.followerCount,
              if (result.videoCount != null) 'video_count': result.videoCount,
            },
          );
          return;
        }
        resultMap[result.pubkey] = result.toUserProfile();
        serverSelectedPubkeys.add(result.pubkey);
      }

      Future<void> searchLocal() async {
        if (offset != 0 || isCancelled()) return;
        final watch = Stopwatch()..start();
        try {
          final local = await searchCachedProfilesByIdentity(
            query: trimmed,
            limit: limit,
          );
          await visibilityReady;
          if (isCancelled()) return;
          for (final profile in local) {
            localResults[profile.pubkey] = profile;
          }
          localOutcome = SearchSourceSuccess(
            resultCount: 0,
            latencyMs: watch.elapsedMilliseconds,
          );
        } on Object catch (e) {
          localOutcome = SearchSourceFailed(
            reason: SearchSourceFailureReason.other,
            latencyMs: watch.elapsedMilliseconds,
          );
          Log.warning(
            'Local cache search failed (${e.runtimeType})',
            name: 'ProfileRepository.searchUsersProgressive',
            category: LogCategory.api,
          );
        }
      }

      // Records the cache answer once it and REST have both settled. Beside a
      // REST page the cache only replaces revisions of the page's profiles, in
      // either completion order; without one its matches become results.
      // Returns whether anything was applied.
      bool applyLocal() {
        final outcome = localOutcome;
        if (localApplied || outcome == null || isCancelled()) return false;
        localApplied = true;
        final preCount = resultMap.length;
        for (final profile in localResults.values) {
          final rest = restResultsByPubkey[profile.pubkey];
          if (rest != null) {
            mergeRestResult(rest);
          } else if (!restAnswered) {
            localPubkeys.add(profile.pubkey);
            resultMap[profile.pubkey] = profile;
          }
        }
        sources[SearchSource.localCache] = switch (outcome) {
          SearchSourceSuccess(:final latencyMs) => SearchSourceSuccess(
            resultCount: resultMap.length - preCount,
            latencyMs: latencyMs,
          ),
          _ => outcome,
        };
        return true;
      }

      // Returns whether REST answered with a page; the other sources then
      // stay out of the results.
      Future<bool> searchRest() async {
        if (sources[SearchSource.funnelcakeApi] is SearchSourceSkipped ||
            isCancelled()) {
          return false;
        }
        final watch = Stopwatch()..start();
        final List<ProfileSearchResult> restResults;
        try {
          restResults = await _funnelcakeApiClient!
              .searchProfiles(
                query: trimmed,
                limit: limit,
                offset: offset,
                sortBy: sortBy,
                hasVideos: hasVideos,
              )
              .timeout(_restSearchTimeout);
          if (isCancelled()) return false;
        } on Exception catch (e) {
          // The owner is pinned only onto a REST page, which there is none of.
          ownerLookup?.ignore();
          sources[SearchSource.funnelcakeApi] = SearchSourceFailed(
            reason: e is TimeoutException
                ? SearchSourceFailureReason.timeout
                : SearchSourceFailureReason.network,
            latencyMs: watch.elapsedMilliseconds,
          );
          Log.warning(
            'REST search failed (${e.runtimeType})',
            name: 'ProfileRepository.searchUsersProgressive',
            category: LogCategory.api,
          );
          return false;
        }
        // Resolve the exact owner before publishing the REST page.
        final candidate = await ownerLookup;
        if (isCancelled()) return false;
        ProfileSearchResult? discovered;
        if (candidate != null &&
            !restResults.any((r) => r.pubkey == candidate.pubkey)) {
          discovered = await _discoverableUsernameOwner(candidate);
        }
        await visibilityReady;
        if (isCancelled()) return false;
        restAnswered = true;
        final preCount = resultMap.length;
        nextRestOffset = offset + restResults.length;
        restHasMore = restResults.length == limit;
        for (final result in restResults) {
          restPubkeys.add(result.pubkey);
          restPositions.putIfAbsent(result.pubkey, () => restPositions.length);
          restResultsByPubkey[result.pubkey] = result;
          mergeRestResult(result);
        }
        if (discovered != null) {
          restPubkeys.add(discovered.pubkey);
          restResultsByPubkey[discovered.pubkey] = discovered;
          mergeRestResult(discovered);
        }
        if (candidate != null && restPubkeys.contains(candidate.pubkey)) {
          ownerPubkey = candidate.pubkey;
        }
        sources[SearchSource.funnelcakeApi] = SearchSourceSuccess(
          resultCount: resultMap.length - preCount,
          latencyMs: watch.elapsedMilliseconds,
        );
        if (offset == 0) {
          sources[SearchSource.nip50Relay] = const SearchSourceSkipped();
        }
        applyLocal();
        emit();
        return true;
      }

      Future<void> searchRelay() async {
        if (offset != 0 || isCancelled()) return;
        final watch = Stopwatch()..start();
        try {
          final events = await _nostrClient
              .queryUsers(
                trimmed,
                limit: limit,
                timeout: _nip50RelayQueryTimeout,
              )
              .timeout(_nip50SearchTimeout);
          await visibilityReady;
          if (isCancelled()) return;
          final preCount = resultMap.length;
          for (final event in events) {
            final profile = UserProfile.fromNostrEvent(event);
            if (isVanished(profile.pubkey)) {
              revalidateVanishOnce(profile.pubkey);
            }
            resultMap.putIfAbsent(profile.pubkey, () => profile);
          }
          sources[SearchSource.nip50Relay] = SearchSourceSuccess(
            resultCount: resultMap.length - preCount,
            latencyMs: watch.elapsedMilliseconds,
          );
        } on TimeoutException {
          sources[SearchSource.nip50Relay] = SearchSourceFailed(
            reason: SearchSourceFailureReason.timeout,
            latencyMs: watch.elapsedMilliseconds,
          );
          Log.warning(
            'NIP-50 search timed out after ${_nip50SearchTimeout.inSeconds}s',
            name: 'ProfileRepository.searchUsersProgressive',
            category: LogCategory.relay,
          );
        } on Object catch (e) {
          sources[SearchSource.nip50Relay] = SearchSourceFailed(
            reason: SearchSourceFailureReason.other,
            latencyMs: watch.elapsedMilliseconds,
          );
          Log.warning(
            'NIP-50 search failed (${e.runtimeType})',
            name: 'ProfileRepository.searchUsersProgressive',
            category: LogCategory.relay,
          );
        }
        emit();
      }

      Future<void> recheckCached() async {
        if (offset != 0 ||
            isCancelled() ||
            !(_funnelcakeApiClient?.isAvailable ?? false)) {
          return;
        }
        final cachedOnly = localPubkeys
            .where(
              (pubkey) => !restPubkeys.contains(pubkey) && !isVanished(pubkey),
            )
            .toList();
        // A sparse miss is not deletion. Only an explicit vanish response
        // evicts a cached result; emit after each batch, including failures.
        for (
          var start = 0;
          start < cachedOnly.length;
          start += _searchProfileRecheckBatchSize
        ) {
          if (isCancelled()) return;
          final batch = cachedOnly
              .skip(start)
              .take(_searchProfileRecheckBatchSize)
              .toList();
          try {
            final response = await getBulkProfilesFromApi(batch);
            if (isCancelled()) return;
            for (final pubkey in batch) {
              if (isCancelled()) return;
              if (response?.profiles[pubkey] is UserProfileVanished) {
                await _applyVanish(pubkey);
                resultMap.remove(pubkey);
              }
            }
          } on Exception catch (e) {
            Log.warning(
              'Search profile recheck failed (${e.runtimeType})',
              name: 'ProfileRepository.searchUsersProgressive',
              category: LogCategory.api,
            );
          }
          if (isCancelled()) return;
          controller.add(snapshot(isComplete: false));
        }
      }

      final localSearch = searchLocal();
      if (await searchRest()) {
        // A revision the cache supplies now reaches the final yield.
        await localSearch;
        applyLocal();
      } else {
        Future<void> fallBackToCache() async {
          await localSearch;
          if (!applyLocal()) return;
          emit();
          await recheckCached();
        }

        await Future.wait([fallBackToCache(), searchRelay(), visibilityReady]);
      }
      if (isCancelled()) return;
      final enriched = await _enrichFromCache(
        resultMap.values.toList(),
        cancellationToken: cancellationToken,
        preserveRevisions: serverSelectedPubkeys,
        isCancelled: isCancelled,
      );
      if (isCancelled()) return;
      final result = snapshot(isComplete: true, enriched: rank(enriched));
      _logSearchSummary(result);
      controller.add(result);
    }

    Future<void> run() async {
      try {
        await searchAll();
      } on Object catch (error, stackTrace) {
        if (!isCancelled()) controller.addError(error, stackTrace);
      } finally {
        if (!consumerCancelled) await controller.close();
      }
    }

    controller = StreamController<ProgressiveSearchResult>(
      onListen: () => unawaited(run()),
      onCancel: () {
        consumerCancelled = true;
      },
    );
    return controller.stream;
  }

  void _logSearchSummary(ProgressiveSearchResult result) {
    String describe(SearchSourceStatus status) => switch (status) {
      SearchSourcePending() => 'pending',
      SearchSourceSkipped() => 'skipped',
      SearchSourceSuccess(:final resultCount, :final latencyMs) =>
        'success(count=$resultCount,latencyMs=$latencyMs)',
      SearchSourceFailed(:final reason, :final latencyMs) =>
        'failed(reason=${reason.name},latencyMs=$latencyMs)',
    };

    Log.info(
      'Search summary: total=${result.profiles.length}, '
      'local=${describe(result.sources[SearchSource.localCache]!)}, '
      'api=${describe(result.sources[SearchSource.funnelcakeApi]!)}, '
      'relay=${describe(result.sources[SearchSource.nip50Relay]!)}',
      name: 'ProfileRepository.searchUsersProgressive',
      category: LogCategory.api,
    );
  }

  /// Applies the configured search filter or falls back to name matching,
  /// removes blocked/muted users, and optionally promotes [boostPubkeys]
  /// to the front while preserving relative order.
  ///
  /// [pinnedPubkey] leads the result without having to match the query: the
  /// name server says it owns the username searched for.
  ///
  /// [serverPositions] maps each pubkey the REST page returned to its position
  /// there; a [profileSearchSortRelevance] search keeps that order.
  List<UserProfile> _applyFilter(
    String query,
    List<UserProfile> profiles,
    bool useServerSort,
    Set<String>? boostPubkeys, {
    String? sortBy,
    String? pinnedPubkey,
    Map<String, int> serverPositions = const {},
  }) {
    final pinned = profiles.where((p) => p.pubkey == pinnedPubkey).toList();
    final candidates = pinned.isEmpty
        ? profiles
        : profiles.where((p) => p.pubkey != pinnedPubkey).toList();

    List<UserProfile> filtered;
    if (useServerSort) {
      filtered = _rankSearchResults(
        query,
        candidates,
        sortBy,
        serverPositions,
      );
    } else if (_profileSearchFilter != null) {
      filtered = _profileSearchFilter(query, candidates);
    } else {
      final queryLower = query.toLowerCase();
      filtered = candidates.where((profile) {
        return profile.bestDisplayName.toLowerCase().contains(queryLower);
      }).toList();
    }

    final ordered = !useServerSort
        ? _boostProfiles(filtered, boostPubkeys)
        : sortBy == profileSearchSortRelevance
        ? _boostBelowExactMatches(query, filtered, boostPubkeys)
        : _boostBehindExactMatches(query, filtered, boostPubkeys);
    final blockFilter = _blockFilter;
    return [
          ...pinned,
          ...ordered,
        ]
        .where(
          (p) =>
              !isVanished(p.pubkey) && !(blockFilter?.call(p.pubkey) ?? false),
        )
        .toList();
  }

  /// Whether [profile] exactly matches the people-search [query]: its full
  /// pubkey or npub, name, display name, NIP-05, or NIP-05 name. A query in a
  /// Divine username form is compared as the bare username.
  ///
  /// Search keeps exact matches ahead of every boost, so a caller that
  /// reorders results applies the same rule.
  static bool isExactSearchMatch(UserProfile profile, String query) {
    final normalizedQuery = _matchQuery(query);
    return _searchRelevance(
          profile,
          normalizedQuery,
          _npubQueryToHex(normalizedQuery),
        ) ==
        _exactMatchRelevance;
  }

  /// Applies the follow-graph boost without letting it bury an exact account
  /// match. Exact matches stay first, followed ones ahead of unfollowed, and
  /// the boost then orders everything else; otherwise three followed partial
  /// matches would push the exact account out of the three-row preview.
  List<UserProfile> _boostBehindExactMatches(
    String query,
    List<UserProfile> profiles,
    Set<String>? boostPubkeys,
  ) {
    final normalizedQuery = _matchQuery(query);
    final queryHex = _npubQueryToHex(normalizedQuery);
    final exact = <UserProfile>[];
    final rest = <UserProfile>[];
    for (final profile in profiles) {
      final relevance = _searchRelevance(profile, normalizedQuery, queryHex);
      (relevance == _exactMatchRelevance ? exact : rest).add(profile);
    }
    return [
      ..._boostProfiles(exact, boostPubkeys),
      ..._boostProfiles(rest, boostPubkeys),
    ];
  }

  /// Applies the follow-graph boost within the server's order without moving a
  /// followed account above an exact account match: each run of profiles
  /// between two exact matches lists its followed ones first, and a followed
  /// exact match leads the run before it. No exact match passes another, so
  /// three followed partial matches cannot push an exact account out of the
  /// three-row preview (#8578), while the server still decides where an
  /// unfollowed exact match stands against unfollowed profiles.
  List<UserProfile> _boostBelowExactMatches(
    String query,
    List<UserProfile> profiles,
    Set<String>? boostPubkeys,
  ) {
    if (boostPubkeys == null || boostPubkeys.isEmpty) return profiles;
    final normalizedQuery = _matchQuery(query);
    final queryHex = _npubQueryToHex(normalizedQuery);
    final ordered = <UserProfile>[];
    var run = <UserProfile>[];
    for (final profile in profiles) {
      final relevance = _searchRelevance(profile, normalizedQuery, queryHex);
      if (relevance == _exactMatchRelevance) {
        final boostedRun = _boostProfiles(run, boostPubkeys);
        if (boostPubkeys.contains(profile.pubkey)) {
          ordered
            ..add(profile)
            ..addAll(boostedRun);
        } else {
          ordered
            ..addAll(boostedRun)
            ..add(profile);
        }
        run = [];
      } else {
        run.add(profile);
      }
    }
    return ordered..addAll(_boostProfiles(run, boostPubkeys));
  }

  /// Orders people search results.
  ///
  /// A [profileSearchSortRelevance] search keeps Funnelcake's order for the
  /// matching profiles it returned: the server already weighs match strength
  /// against creator activity, so an active near match can lead an empty
  /// exact one. Without a REST page, the cache and NIP-50 matches standing in
  /// for it are ordered by textual relevance. A follower sort orders by
  /// textual relevance before the REST counts, so an exact account match is
  /// never buried beneath popular substring matches.
  static List<UserProfile> _rankSearchResults(
    String query,
    List<UserProfile> profiles,
    String? sortBy,
    Map<String, int> serverPositions,
  ) {
    final normalizedQuery = _matchQuery(query);
    final queryHex = _npubQueryToHex(normalizedQuery);
    // The search endpoint can return accounts whose visible identity does not
    // match the query, such as a bio or letter-swap match. Keeping them lets a
    // later REST page bury good cached matches under unrelated, more popular
    // accounts.
    final matching = profiles
        .where((p) => _searchRelevance(p, normalizedQuery, queryHex) > 0)
        .toList();
    final serverOrdered = sortBy == profileSearchSortRelevance;
    final popularityRanked = serverOrdered
        ? matching
        : _rankServerSortedPage(matching, sortBy);
    final popularityIndex = {
      for (final (index, profile) in popularityRanked.indexed)
        profile.pubkey: index,
    };
    final relevanceByPubkey = {
      for (final profile in matching)
        profile.pubkey: _searchRelevance(profile, normalizedQuery, queryHex),
    };
    return matching..sort((a, b) {
      // Beside a REST page the results are the page's own rows.
      if (serverOrdered && serverPositions.isNotEmpty) {
        final last = serverPositions.length;
        return (serverPositions[a.pubkey] ?? last).compareTo(
          serverPositions[b.pubkey] ?? last,
        );
      }
      final relevance = relevanceByPubkey[b.pubkey]!.compareTo(
        relevanceByPubkey[a.pubkey]!,
      );
      if (relevance != 0) return relevance;
      return popularityIndex[a.pubkey]!.compareTo(popularityIndex[b.pubkey]!);
    });
  }

  /// The form of a people-search [query] profiles are matched against: the
  /// bare username for a Divine username form, as Funnelcake compares it, so
  /// `@alice` and `alice.divine.video` match `alice` exactly; otherwise the
  /// lowercased, trimmed query.
  static String _matchQuery(String query) =>
      _divineUsernameInQuery(query) ?? query.trim().toLowerCase();

  /// The name a lowercased [nip05] stands for: the local part, or the first
  /// label of the domain for a `_@` root identifier, as Funnelcake reads it,
  /// so `_@alice.divine.video` and `alice@divine.video` both name `alice`.
  static String _nip05Name(String nip05) {
    final at = nip05.indexOf('@');
    if (at < 0) return nip05;
    final local = nip05.substring(0, at);
    if (local != '_') return local;
    return nip05.substring(at + 1).split('.').first;
  }

  /// Relevance tier of [profile] for a [normalizedQuery] from [_matchQuery].
  /// [queryHex] is the decoded form when the query is an npub, so an exact
  /// account match never depends on encoding every candidate's pubkey.
  static int _searchRelevance(
    UserProfile profile,
    String normalizedQuery,
    String? queryHex,
  ) {
    final pubkey = profile.pubkey.toLowerCase();
    final name = profile.name?.trim().toLowerCase() ?? '';
    final displayName = profile.displayName?.trim().toLowerCase() ?? '';
    final nip05 = profile.nip05?.trim().toLowerCase() ?? '';
    final nip05Name = _nip05Name(nip05);

    if (pubkey == queryHex ||
        {pubkey, name, displayName, nip05, nip05Name}.contains(
          normalizedQuery,
        )) {
      return _exactMatchRelevance;
    }
    if (name.startsWith(normalizedQuery) ||
        displayName.startsWith(normalizedQuery) ||
        nip05Name.startsWith(normalizedQuery)) {
      return 3;
    }
    if (_hasWordPrefix(name, normalizedQuery) ||
        _hasWordPrefix(displayName, normalizedQuery)) {
      return 2;
    }
    if (name.contains(normalizedQuery) ||
        displayName.contains(normalizedQuery) ||
        nip05.contains(normalizedQuery)) {
      return 1;
    }
    return 0;
  }

  /// Relevance tier returned by [_searchRelevance] for an exact identifier,
  /// username, display name, or NIP-05 match.
  static const _exactMatchRelevance = 4;

  static bool _hasWordPrefix(String value, String query) =>
      value.split(RegExp(r'\s+')).any((word) => word.startsWith(query));

  /// The Divine username a people-search [query] names, or `null`.
  ///
  /// Accepts the forms people type or paste for a handle: `alice`, `@alice`,
  /// `alice@divine.video`, `_@alice.divine.video` and `alice.divine.video`.
  /// A complete npub has the shape of a username but names a key, so it is
  /// left to the pubkey match.
  static String? _divineUsernameInQuery(String query) {
    var candidate = query.trim().toLowerCase();
    if (_npubQueryToHex(candidate) != null) return null;
    if (candidate.startsWith('@')) candidate = candidate.substring(1);
    if (candidate.startsWith('_@')) candidate = candidate.substring(2);
    for (final suffix in const ['@$_divineDomain', _divineNip05Suffix]) {
      if (candidate.endsWith(suffix)) {
        candidate = candidate.substring(0, candidate.length - suffix.length);
        break;
      }
    }
    // Any other domain is left in place, and its `.` or `@` fails validation.
    return switch (validateDivineUsername(candidate)) {
      DivineUsernameValid(:final normalized) => normalized,
      DivineUsernameInvalid() => null,
    };
  }

  /// The username [query] names and the pubkey the name server's NIP-05
  /// directory resolves it to, or `null` when it names none, nobody holds it,
  /// or the lookup fails or outlasts [_usernameOwnerSearchTimeout].
  ///
  /// Throws nothing a failing network can cause: search goes on without the
  /// owner.
  Future<({String username, String pubkey})?> _lookUpUsernameOwner(
    String query,
  ) async {
    final username = _divineUsernameInQuery(query);
    if (username == null) return null;
    try {
      final response = await _httpClient
          .get(
            Uri.parse(
              _nip05DirectoryUrl,
            ).replace(queryParameters: {'name': username}),
          )
          .timeout(_usernameOwnerSearchTimeout);
      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Object?;
      final names = body is Map<String, dynamic> ? body['names'] : null;
      final pubkey = names is Map<String, dynamic> ? names[username] : null;
      if (pubkey is! String || !NostrHexUtils.isValidPubkey(pubkey)) {
        return null;
      }
      return (username: username, pubkey: pubkey.toLowerCase());
    } on Exception catch (e) {
      Log.warning(
        'Username owner lookup failed (${e.runtimeType})',
        name: 'ProfileRepository.searchUsersProgressive',
        category: LogCategory.api,
      );
      return null;
    }
  }

  /// The owner's search result when the first page of people search for its
  /// Divine NIP-05 lists it, otherwise `null`. Profiles that copy the
  /// identifier come back from the same query, ranked by followers.
  ///
  /// The name server keeps a username active after its account is banned,
  /// suspended, deactivated, vanished or made private; people search drops
  /// those accounts, so asking it keeps the pin from showing anyone search
  /// would hide.
  Future<ProfileSearchResult?> _discoverableUsernameOwner(
    ({String username, String pubkey}) candidate,
  ) async {
    try {
      final results = await _funnelcakeApiClient!
          .searchProfiles(
            query: '${candidate.username}$_divineNip05Suffix',
            sortBy: profileSearchSortFollowers,
          )
          .timeout(_usernameOwnerSearchTimeout);
      for (final result in results) {
        if (result.pubkey == candidate.pubkey) return result;
      }
      return null;
    } on Exception catch (e) {
      Log.warning(
        'Username owner discovery check failed (${e.runtimeType})',
        name: 'ProfileRepository.searchUsersProgressive',
        category: LogCategory.api,
      );
      return null;
    }
  }

  /// Hex pubkey for a complete `npub1…` [query], `null` for anything else.
  ///
  /// The cache and the REST payload carry hex, so a pasted npub has to be
  /// decoded before it can match an account. Partial npubs cannot decode and
  /// are left to the textual tiers.
  static String? _npubQueryToHex(String query) {
    final normalized = query.trim().toLowerCase();
    if (!Nip19.isPubkey(normalized) || normalized.length != _npubLength) {
      return null;
    }
    final hex = Nip19.decode(normalized);
    return hex.isEmpty ? null : hex;
  }

  /// Length of a bech32 `npub1…` string: the prefix plus 52 data characters
  /// and a 6-character checksum.
  static const _npubLength = 63;

  /// Orders a server-sorted result page by the signals the REST payload
  /// actually carries.
  ///
  /// For a `followers` sort, ranks by REST `follower_count` descending, then
  /// REST `video_count` descending, then server index. The video tie-breaker
  /// is what orders archive-imported profiles, which all carry
  /// `follower_count: 0`, and it also separates equally followed profiles.
  /// Profiles the viewer follows are promoted ahead of this ordering by the
  /// outer `_boostProfiles` step. Kind 0 Vine archive metrics are
  /// intentionally not used here because they are different quantities.
  static List<UserProfile> _rankServerSortedPage(
    List<UserProfile> profiles,
    String? sortBy,
  ) {
    if (sortBy != profileSearchSortFollowers || profiles.isEmpty) {
      return profiles;
    }

    final indexed =
        <(int, UserProfile)>[
          for (var i = 0; i < profiles.length; i++) (i, profiles[i]),
        ]..sort((a, b) {
          final aFollowers = a.$2.restFollowerCount ?? 0;
          final bFollowers = b.$2.restFollowerCount ?? 0;
          final byFollowers = bFollowers.compareTo(aFollowers);
          if (byFollowers != 0) return byFollowers;

          final byVideos = (b.$2.restVideoCount ?? 0).compareTo(
            a.$2.restVideoCount ?? 0,
          );
          return byVideos != 0 ? byVideos : a.$1.compareTo(b.$1);
        });
    return [for (final entry in indexed) entry.$2];
  }

  /// Moves profiles whose pubkey is in [boostPubkeys] to the front of
  /// [profiles] while preserving the server-relative order within each
  /// group.
  List<UserProfile> _boostProfiles(
    List<UserProfile> profiles,
    Set<String>? boostPubkeys,
  ) {
    if (boostPubkeys == null || boostPubkeys.isEmpty) return profiles;
    final boosted = <UserProfile>[];
    final rest = <UserProfile>[];
    for (final profile in profiles) {
      if (boostPubkeys.contains(profile.pubkey)) {
        boosted.add(profile);
      } else {
        rest.add(profile);
      }
    }
    if (boosted.isEmpty) return profiles;
    return [...boosted, ...rest];
  }

  /// Fetches a user profile from the Funnelcake REST API.
  ///
  /// Returns a [UserProfileResult] if the user is known to Funnelcake, or
  /// `null` if the user was not found or the API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<UserProfileResult?> getUserProfileFromApi({
    required String pubkey,
  }) async {
    return _profileApiCache.getProfile(pubkey);
  }

  /// Fetches follower/following counts from the Funnelcake REST API.
  ///
  /// Returns [SocialCounts] or null if the API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<SocialCounts?> getSocialCounts(String pubkey) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getSocialCounts(pubkey);
  }

  /// Fetches multiple user profiles in bulk from the Funnelcake REST API.
  ///
  /// Returns a [BulkProfilesResponse] containing a map of pubkey to profile
  /// data.
  /// Returns null if Funnelcake API is not available.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<BulkProfilesResponse?> getBulkProfilesFromApi(
    List<String> pubkeys,
  ) async {
    return _profileApiCache.getBulkProfiles(pubkeys);
  }

  /// Refreshes cached stats from REST in batches of at most 100 pubkeys.
  ///
  /// Does nothing when the API is unavailable. API and cache errors propagate
  /// so callers can decide when to retry this background refresh.
  Future<void> refreshStatsForPubkeys(List<String> pubkeys) async {
    const batchSize = ProfileApiCache.maxBulkBatchSize;
    for (var start = 0; start < pubkeys.length; start += batchSize) {
      final end = start + batchSize < pubkeys.length
          ? start + batchSize
          : pubkeys.length;
      final response = await getBulkProfilesFromApi(
        pubkeys.sublist(start, end),
      );
      if (response == null) return;
      for (final pubkey in pubkeys.sublist(start, end)) {
        final result = response.profiles[pubkey];
        if (result is UserProfileVanished) continue;
        if (result != null) await _cacheProfileStatsFromResult(pubkey, result);
        // A successful sparse response also records freshness for missing
        // stats. Unknown counters stay null; existing values are preserved.
        // Without a row, every list open would request this account again.
        await _profileStatsDao?.upsertStats(pubkey: pubkey);
      }
    }
  }

  /// Fetches profiles for multiple pubkeys using a layered
  /// strategy.
  ///
  /// Pipeline:
  /// 1. Batch-read Drift for cached profiles
  /// 2. [FunnelcakeApiClient.getBulkProfiles] for uncached
  /// 3. Connected relays and indexer relays —
  ///    both fired **in parallel** for remaining pubkeys
  /// 4. Batch-write all freshly fetched profiles to Drift
  ///
  /// Errors from the API or relay layers are caught and
  /// logged — partial results are returned rather than
  /// throwing.
  @override
  Future<Map<String, UserProfile>> fetchBatchProfiles({
    required List<String> pubkeys,
    bool ignoreBlockFilter = false,
  }) async {
    if (pubkeys.isEmpty) return {};

    final results = <String, UserProfile>{};
    final remaining = pubkeys.map((pubkey) => pubkey.toLowerCase()).toSet();

    Map<String, UserProfile> filteredResults() {
      results.removeWhere((pubkey, _) => _vanished.containsKey(pubkey));
      final blockFilter = _blockFilter;
      if (!ignoreBlockFilter && blockFilter != null) {
        results.removeWhere((pubkey, _) => blockFilter(pubkey));
      }
      return results;
    }

    // Step 1: Batch-read Drift cache
    final cached = await _userProfilesDao.getProfilesByPubkeys(
      remaining.toList(),
    );
    for (final profile in cached) {
      if (isVanished(profile.pubkey)) continue;
      results[profile.pubkey] = profile;
      remaining.remove(profile.pubkey);
    }
    // Same rule as [fetchFreshProfile]: an evicted account leaves no cached
    // row, so it would otherwise ride in every bulk request and re-run the
    // eviction each time. [revalidateVanishOnce] carries the self-heal.
    remaining.removeWhere((pubkey) {
      if (!_vanished.containsKey(pubkey)) return false;
      revalidateVanishOnce(pubkey);
      return true;
    });
    if (remaining.isEmpty) return filteredResults();

    Log.debug(
      'Batch fetch: ${cached.length} cached, ${remaining.length} uncached',
      name: 'ProfileRepository.fetchBatchProfiles',
      category: LogCategory.api,
    );

    final toCache = <UserProfile>[];

    // Step 2: Funnelcake REST API for uncached, chunked here so a failed chunk
    // falls back to relays without losing the chunks that succeeded.
    if (_funnelcakeApiClient?.isAvailable ?? false) {
      final uncached = remaining.toList(growable: false);
      const batchSize = ProfileApiCache.maxBulkBatchSize;
      final chunks = <List<String>>[
        for (var start = 0; start < uncached.length; start += batchSize)
          uncached.sublist(
            start,
            math.min(start + batchSize, uncached.length),
          ),
      ];

      final chunkResponses = await _fetchBulkProfileChunks(chunks);

      for (var i = 0; i < chunks.length; i++) {
        final bulkResponse = chunkResponses[i];
        if (bulkResponse == null) continue;
        // Only the pubkeys this chunk asked for: a row the server sent for
        // another chunk's pubkey must not answer for it.
        for (final pubkey in chunks[i]) {
          final result = bulkResponse.profiles[pubkey];
          if (result == null) continue;
          // Step 1 skipped every pubkey already marked erased, so a mark here
          // was set while this batch waited. Keep the account erased rather
          // than restore it from this batch's row.
          if (result is! UserProfileVanished && _vanished.containsKey(pubkey)) {
            remaining.remove(pubkey);
            continue;
          }

          // A local write failing for one row (vanish marker, stats row) must
          // not stop the rows and chunks after it from resolving.
          try {
            switch (result) {
              case UserProfileVanished():
                // This chunk already processed the erasure. Exclude the key
                // from fallback even if its durable write failed.
                remaining.remove(pubkey);
              case UserProfileNotPublished():
                // Funnelcake explicitly established that the user has no
                // Kind 0. Record that evidence and skip the unnecessary relay
                // fallback.
                if (await _clearVanish(pubkey)) {
                  _confirmedMissing.add(pubkey);
                }
                remaining.remove(pubkey);
              case UserProfileFound():
                if (await _clearVanish(pubkey)) {
                  await _cacheProfileStatsFromResult(pubkey, result);
                  // A projection without a source timestamp must not
                  // outrank a real event in an overlapping relay lookup.
                  // Keep local fetch time in lastFetched, not createdAt.
                  toCache.add(
                    UserProfile.fromUserProfileFound(
                      result,
                      eventIdPrefix: 'rest-bulk',
                      fallbackCreatedAt: _unknownProfileTimestamp,
                    ),
                  );
                }
                remaining.remove(pubkey);
            }
          } on Exception catch (e, stackTrace) {
            Log.warning(
              'Batch REST result for ${pubkeyForLogs(pubkey)} could not be '
              'stored',
              name: 'ProfileRepository.fetchBatchProfiles',
              category: LogCategory.api,
              error: e,
              stackTrace: stackTrace,
            );
          }
        }
      }
    }

    // Failed chunks and sparse responses leave unresolved pubkeys eligible
    // for fallback. An erasure learned while REST was pending takes priority.
    remaining.removeWhere(_vanished.containsKey);

    // Step 3: Connected relays and indexer relays in parallel
    if (remaining.isNotEmpty) {
      final remainingList = remaining.toList();

      // Connected relay fetches (one per pubkey, in parallel)
      final relayFuture = Future.wait(
        remainingList.map(
          (pubkey) => Future.sync(() => _nostrClient.fetchProfile(pubkey))
              .catchError((Object e) {
                Log.warning(
                  'Batch connected relay fetch failed for '
                  '${pubkeyForLogs(pubkey)}: $e',
                  name: 'ProfileRepository.fetchBatchProfiles',
                  category: LogCategory.relay,
                );
                return null;
              }, test: (_) => true),
        ),
      );

      // Indexer relay batch query
      final indexerFuture =
          Future.sync(
            () => _nostrClient.queryEvents(
              [
                Filter(
                  kinds: [0],
                  authors: remainingList,
                  limit: remainingList.length,
                ),
              ],
              tempRelays: _indexerRelays,
              useCache: false,
            ),
          ).timeout(const Duration(seconds: 5)).catchError((Object e) {
            Log.warning(
              'Batch indexer fetch failed: $e',
              name: 'ProfileRepository.fetchBatchProfiles',
              category: LogCategory.relay,
            );
            return <Event>[];
          }, test: (_) => true);

      final (relayEvents, indexerEvents) = await (
        relayFuture,
        indexerFuture,
      ).wait;

      // Collect all profiles per pubkey, pick newest by createdAt.
      final candidates = <String, List<UserProfile>>{};

      void collectEvent(Event? event) {
        if (event == null || event.kind != 0) return;
        final profile = UserProfile.fromNostrEvent(event);
        if (!remaining.contains(profile.pubkey)) return;
        (candidates[profile.pubkey] ??= []).add(profile);
      }

      relayEvents.forEach(collectEvent);
      indexerEvents.forEach(collectEvent);

      if (indexerEvents.isNotEmpty) {
        Log.debug(
          'Indexer fallback: found ${indexerEvents.length} profiles',
          name: 'ProfileRepository.fetchBatchProfiles',
          category: LogCategory.relay,
        );
      }

      // Pick the newest profile per pubkey.
      for (final entry in candidates.entries) {
        final newest = entry.value.reduce(
          (a, b) => b.createdAt.isAfter(a.createdAt) ? b : a,
        );
        results[entry.key] = newest;
        toCache.add(newest);
        remaining.remove(entry.key);
      }
    }

    // Step 4: Batch-write all freshly fetched to Drift.
    //
    // Writes to the DAO directly rather than through cacheProfile, so that
    // method's in-memory guards have to be applied here too. The vanish
    // check, or a relay copy of an erased account slips back into the cache
    // via the batch path. The confirmed-missing clear, or a pubkey an earlier
    // batch recorded as having no Kind 0 keeps that verdict after this batch
    // resolved a profile for it.
    toCache
      ..removeWhere((profile) => _vanished.containsKey(profile.pubkey))
      ..forEach(_noteTags);
    if (toCache.isNotEmpty) {
      final saved = await _userProfilesDao.upsertProfiles(toCache);
      for (final profile in toCache) {
        results.remove(profile.pubkey);
      }
      results.addAll(saved);
      _confirmedMissing.removeAll(saved.keys);
    }

    // Still-remaining pubkeys are indeterminate: an empty result cannot
    // distinguish absence from a failed, timed-out, or incomplete source.
    // Only an explicit server sentinel establishes confirmed absence.

    filteredResults();

    Log.debug(
      'Batch complete: ${results.length}/${pubkeys.length} resolved, '
      '${remaining.length} still missing',
      name: 'ProfileRepository.fetchBatchProfiles',
      category: LogCategory.api,
    );

    return results;
  }

  /// Fetches one bulk chunk and evicts its erased accounts immediately, so
  /// durable readers and later app launches see the same marks as live reads.
  Future<BulkProfilesResponse?> _fetchBulkProfileChunk(
    List<String> chunk,
  ) async {
    final response = await getBulkProfilesFromApi(chunk);

    Future<void> persistErasure(String pubkey) async {
      try {
        await _applyVanish(pubkey);
      } on Exception catch (e, stackTrace) {
        Log.warning(
          'Batch erasure for ${pubkeyForLogs(pubkey)} could not be stored',
          name: 'ProfileRepository.fetchBatchProfiles',
          category: LogCategory.api,
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    await Future.wait([
      for (final pubkey in chunk)
        if (response?.profiles[pubkey] is UserProfileVanished)
          persistErasure(pubkey),
    ]);
    return response;
  }

  /// Fetches bulk profile chunks with bounded concurrency and per-chunk error
  /// isolation.
  ///
  /// Each failed chunk is logged and recorded as `null` so profiles from
  /// successful chunks still resolve while only unresolved pubkeys fall back
  /// to relays.
  Future<List<BulkProfilesResponse?>> _fetchBulkProfileChunks(
    List<List<String>> chunks,
  ) async {
    if (chunks.length == 1) {
      try {
        return [await _fetchBulkProfileChunk(chunks.first)];
      } on Exception catch (e) {
        Log.warning(
          'Batch REST fetch failed: $e',
          name: 'ProfileRepository.fetchBatchProfiles',
          category: LogCategory.api,
        );
        return const [null];
      }
    }

    final responses = List<BulkProfilesResponse?>.filled(chunks.length, null);
    var nextIndex = 0;

    Future<void> worker() async {
      while (true) {
        final index = nextIndex++;
        if (index >= chunks.length) return;
        final chunk = chunks[index];
        try {
          responses[index] = await _fetchBulkProfileChunk(chunk);
        } on Exception catch (e) {
          Log.warning(
            'Batch REST fetch failed for chunk ${index + 1}/${chunks.length} '
            '(${chunk.length} pubkeys): $e',
            name: 'ProfileRepository.fetchBatchProfiles',
            category: LogCategory.api,
          );
        }
      }
    }

    final workerCount = math.min(
      _maxConcurrentBulkProfileChunks,
      chunks.length,
    );
    await Future.wait([
      for (var i = 0; i < workerCount; i++) worker(),
    ]);

    return responses;
  }

  /// Enriches search results from the local SQLite cache.
  ///
  /// For each profile, fills in null fields (picture, about, etc.) from
  /// the cached version without overwriting data from search results.
  Future<List<UserProfile>> _enrichFromCache(
    List<UserProfile> profiles, {
    SearchCancellationToken? cancellationToken,
    Set<String> preserveRevisions = const {},
    bool Function()? isCancelled,
  }) async {
    final enriched = <UserProfile>[];
    var cacheHits = 0;
    var pictureEnriched = 0;
    for (final profile in profiles) {
      if (_isSearchCancelled(cancellationToken) ||
          (isCancelled?.call() ?? false)) {
        break;
      }
      // A selected server revision includes intentional omissions. Mixing in
      // older cached fields would restore removed names and other metadata.
      if (preserveRevisions.contains(profile.pubkey)) {
        enriched.add(profile);
        continue;
      }
      final cached = await _userProfilesDao.getProfile(profile.pubkey);
      if (_isSearchCancelled(cancellationToken) ||
          (isCancelled?.call() ?? false)) {
        break;
      }
      if (cached == null) {
        enriched.add(profile);
        continue;
      }
      cacheHits++;
      final hadPicture = profile.picture != null;
      final cachedHasPicture = cached.picture != null;
      final willEnrichPicture = !hadPicture && cachedHasPicture;
      if (willEnrichPicture) pictureEnriched++;
      enriched.add(
        profile.copyWith(
          name: profile.name ?? cached.name,
          displayName: profile.displayName ?? cached.displayName,
          about: profile.about?.trim().isNotEmpty == true
              ? profile.about
              : cached.about,
          picture: profile.picture?.trim().isNotEmpty == true
              ? profile.picture
              : cached.picture,
          banner: profile.banner?.trim().isNotEmpty == true
              ? profile.banner
              : cached.banner,
          website: profile.website ?? cached.website,
          nip05: profile.nip05 ?? cached.nip05,
          lud16: profile.lud16 ?? cached.lud16,
          lud06: profile.lud06 ?? cached.lud06,
        ),
      );
    }
    Log.debug(
      'Enrichment summary: ${profiles.length} profiles, '
      '$cacheHits cache hits, $pictureEnriched pictures enriched',
      name: 'ProfileRepository._enrichFromCache',
      category: LogCategory.storage,
    );
    return enriched;
  }
}
