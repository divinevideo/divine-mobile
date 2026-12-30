import 'dart:async';
import 'dart:math';
import 'package:cache_sync/cache_sync.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:follow_repository/src/confirmed_following_snapshot.dart';
import 'package:follow_repository/src/follow_list_kind.dart';
import 'package:follow_repository/src/follow_outcome.dart';
import 'package:follow_repository/src/follow_relationship.dart';
import 'package:follow_repository/src/follower_stats.dart';
import 'package:follow_repository/src/followers_snapshot.dart';
import 'package:follow_repository/src/following_cache_record.dart';
import 'package:follow_repository/src/following_snapshot.dart';
import 'package:follow_repository/src/incomplete_follower_lookup_exception.dart';
import 'package:follow_repository/src/incomplete_following_lookup_exception.dart';
import 'package:follow_repository/src/my_followers_sync_state.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:meta/meta.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/relay_info.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// One follower, as reported by a single source.
///
/// `followedAt` is the `created_at` of the follower's kind 3 contact-list
/// event, or `null` when the source answered with a bare pubkey — the REST
/// API does not expose event timestamps.
typedef _FollowerRef = ({String pubkey, int? followedAt});

typedef _FollowerSourceResult = ({
  List<_FollowerRef> refs,
  Object? error,
  StackTrace? stackTrace,
  bool anySourceFailed,
  bool anySourceAnswered,
});

/// What one source returned.
///
/// Both flags can be true: a source can stand for several relays, and an
/// answer can be cut short.
typedef _FollowerBatch = ({
  List<_FollowerRef> refs,
  bool anySourceFailed,
  bool anySourceAnswered,
});

typedef _OrderedFollowers = ({
  List<String> pubkeys,
  int datedCount,
  List<_FollowerRef> refs,
  bool anySourceFailed,
});

typedef _CachedFollowerStats = ({FollowerStats stats, DateTime cachedAt});

/// Receives the REST followers while the relay sources are still answering.
///
/// [relaysStillAnswering] tells whether showing them is still worth it: it
/// turns false once every relay source has answered, for example while the
/// callback waited for the follower count, and the merge is then moments
/// away.
typedef _EarlyFollowersCallback =
    Future<void> Function(
      _OrderedFollowers partial,
      bool Function() relaysStillAnswering,
    );

typedef _FollowerCountObservation = ({
  int count,
  bool isComplete,
  String source,
});

typedef _WebSocketFollowerStats = ({
  int following,
  List<_FollowerCountObservation> followerCounts,
});

/// The signed-in account changed while a contact-list publish waited for the
/// one ahead of it, so the edit it carried belongs to another account.
class _AccountChangedWhileQueuedException
    implements TerminalSocialActionException {
  const _AccountChangedWhileQueuedException();

  @override
  String toString() =>
      'AccountChangedWhileQueuedException: the signed-in account changed '
      'while the contact list publish waited';
}

/// The signed-in user's own follow graph was asked for while no account's
/// key could be resolved, so an empty answer would read as "nobody".
class _OwnerUnavailableException implements Exception {
  const _OwnerUnavailableException();

  @override
  String toString() =>
      'OwnerUnavailableException: no signed-in account to read the follow '
      'graph of';
}

/// Repository for managing follow relationships.
/// Single source of truth for follow data.
///
/// Responsibilities:
/// - In-memory cache of following pubkeys
/// - Local storage persistence (SharedPreferences)
/// - Network sync (Nostr Kind 3 events)
///
/// Exposes a stream for reactive updates to the following list.
class FollowRepository {
  FollowRepository({
    required NostrClient nostrClient,
    required List<String> indexerRelayUrls,
    IsCacheInitializedCallback? isCacheInitialized,
    GetCachedEventsByKindCallback? getCachedEventsByKind,
    CacheUserEventCallback? cacheUserEvent,
    FunnelcakeApiClient? funnelcakeApiClient,
    ProfileStatsDao? profileStatsDao,
    MyFollowersDao? myFollowersDao,
    int Function()? nowSeconds,
    IsOnlineCallback? isOnline,
    IsOnlineCallback? isConnected,
    QueueOfflineFollowCallback? queueOfflineAction,
    HasPendingOfflineFollowActionsCallback? hasPendingOfflineFollowActions,
    QueryContactListCallback? queryContactList,
    RelayFactory? relayFactory,
    BlockedPubkeysCallback? blockedPubkeys,
    DateTime Function()? now,
    Duration indexerQueryTimeout = const Duration(seconds: 8),
    Duration indexerOperationTimeout = const Duration(seconds: 12),
  }) : _nostrClient = nostrClient,
       _blockedPubkeys = blockedPubkeys,
       _isCacheInitialized = isCacheInitialized,
       _getCachedEventsByKind = getCachedEventsByKind,
       _cacheUserEvent = cacheUserEvent,
       _funnelcakeApiClient = funnelcakeApiClient,
       _profileStatsDao = profileStatsDao,
       _myFollowersDao = myFollowersDao,
       _nowSeconds = nowSeconds ?? _currentSeconds,
       _isOnline = isOnline,
       _isConnected = isConnected,
       _queueOfflineAction = queueOfflineAction,
       _hasPendingOfflineFollowActions = hasPendingOfflineFollowActions,
       _indexerRelayUrls = indexerRelayUrls,
       _queryContactList = queryContactList ?? _defaultQueryContactList,
       _relayFactory = relayFactory ?? _defaultRelayFactory,
       _now = now ?? DateTime.now,
       _indexerQueryTimeout = indexerQueryTimeout,
       _indexerOperationTimeout = indexerOperationTimeout;

  final NostrClient _nostrClient;
  final IsCacheInitializedCallback? _isCacheInitialized;
  final GetCachedEventsByKindCallback? _getCachedEventsByKind;
  final CacheUserEventCallback? _cacheUserEvent;
  final FunnelcakeApiClient? _funnelcakeApiClient;

  /// Callback to check if the device is online
  final IsOnlineCallback? _isOnline;

  /// Whether the network is reachable, whatever the signer state.
  ///
  /// Gates follower sync, which only reads. [_isOnline] can also require a
  /// ready signer, because follow and unfollow queue offline from it.
  final IsOnlineCallback? _isConnected;

  /// Callback to queue actions for offline sync
  final QueueOfflineFollowCallback? _queueOfflineAction;

  /// Callback reporting whether the offline action queue holds any unsettled
  /// follow or unfollow actions.
  final HasPendingOfflineFollowActionsCallback? _hasPendingOfflineFollowActions;

  /// Drift DAO for persisting follower stats across sessions.
  final ProfileStatsDao? _profileStatsDao;
  final MyFollowersDao? _myFollowersDao;
  final int Function() _nowSeconds;
  static int _currentSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final _myFollowersSyncState = MyFollowersSyncState();
  Future<void>? _myFollowersSyncFuture;
  Future<void>? _myFollowersWriteTail;

  // Reserve before fetching, not just before writing: an older full response
  // must never replace observations from a newer incremental query.
  ({Future<void>? ready, void Function() release}) _reserveFollowerWrite() {
    final previous = _myFollowersWriteTail;
    final done = Completer<void>();
    _myFollowersWriteTail = done.future;
    return (
      ready: previous,
      release: () {
        if (identical(_myFollowersWriteTail, done.future)) {
          _myFollowersWriteTail = null;
        }
        done.complete();
      },
    );
  }

  Future<T> _withFollowerWrite<T>(Future<T> Function() operation) async {
    final lease = _reserveFollowerWrite();
    if (lease.ready != null) await lease.ready;
    try {
      return await operation();
    } finally {
      lease.release();
    }
  }

  String? _myFollowersOwner;
  final Set<String> _followerWritesStoppedFor = {};
  Future<void>? _followerPersistenceTail;

  /// Stops follower writes for [owner] before its rows and markers clear.
  ///
  /// Network reads need not finish first: their late results are rejected.
  /// Already-started storage writes drain before account cleanup deletes them.
  /// Only [owner] stops, so removing an inactive account must not stop the
  /// active owner's sync. It reads neither the client's key cache nor the
  /// signer: cleanup can run before the cache fills, and a write that
  /// resolves [owner] afterwards must still be refused.
  Future<void> stopFollowerWrites(String owner) async {
    _followerWritesStoppedFor.add(owner);
    await _followerPersistenceTail;
  }

  Future<void> _withFollowerPersistence(
    String owner,
    Future<void> Function() operation,
  ) async {
    final previous = _followerPersistenceTail;
    final done = Completer<void>();
    _followerPersistenceTail = done.future;
    try {
      await previous;
      if (_isCurrentFollowerOwner(owner)) await operation();
    } finally {
      if (identical(_followerPersistenceTail, done.future)) {
        _followerPersistenceTail = null;
      }
      done.complete();
    }
  }

  /// Minimum interval between incremental follower queries.
  static const myFollowersIncrementalInterval = Duration(minutes: 15);

  /// Minimum interval between full attempts that have not completed.
  static const myFollowersFullRetryInterval = Duration(days: 1);

  /// Interval between complete follower reconciliations.
  static const myFollowersReconcileInterval = Duration(days: 7);

  /// Overlap retained when querying after the newest known contact list.
  static const myFollowersSinceSkew = Duration(minutes: 10);

  /// Indexer relay URLs for direct WebSocket queries.
  /// Pass empty list in tests to prevent real network connections.
  final List<String> _indexerRelayUrls;

  /// Callback to query a contact list from a relay event stream.
  final QueryContactListCallback _queryContactList;

  /// Factory for creating relay instances (injectable for testing).
  final RelayFactory _relayFactory;

  /// Callback supplying the accounts the signing user has blocked.
  ///
  /// Null leaves the published contact list unfiltered.
  final BlockedPubkeysCallback? _blockedPubkeys;

  /// Clock used by expiring caches and persisted-stat stabilization.
  final DateTime Function() _now;

  /// Maximum time to wait for an indexer relay to finish a count query.
  final Duration _indexerQueryTimeout;

  /// Maximum time for connect, response collection, and cleanup combined.
  final Duration _indexerOperationTimeout;

  Duration _remainingIndexerTime(DateTime deadline, {Duration? cap}) {
    final remaining = deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) return Duration.zero;
    if (cap != null && cap < remaining) return cap;
    return remaining;
  }

  Future<T> _awaitIndexerOperation<T>(
    Future<T> future,
    DateTime deadline, {
    required FutureOr<T> Function() onTimeout,
    Duration? cap,
  }) => future.timeout(
    _remainingIndexerTime(deadline, cap: cap),
    onTimeout: onTimeout,
  );

  Future<void> _disconnectIndexer(
    RelayBase relay,
    String indexerUrl,
    DateTime deadline,
  ) async {
    try {
      await _awaitIndexerOperation<void>(
        relay.disconnect(),
        deadline,
        onTimeout: () {},
      );
    } catch (e) {
      Log.warning(
        'Error disconnecting from $indexerUrl: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Default relay factory — creates a real [RelayBase].
  static RelayBase _defaultRelayFactory(String url, RelayStatus status) =>
      RelayBase(url, status);

  /// Default implementation: listen for the first matching contact list
  /// event, with a timeout fallback.
  static Future<Event?> _defaultQueryContactList({
    required Stream<Event> eventStream,
    required String pubkey,
    int fallbackTimeoutSeconds = 10,
  }) async {
    final completer = Completer<Event?>();
    StreamSubscription<Event>? subscription;
    Timer? timeoutTimer;
    try {
      timeoutTimer = Timer(Duration(seconds: fallbackTimeoutSeconds), () {
        if (!completer.isCompleted) {
          final activeSubscription = subscription;
          subscription = null;
          unawaited(activeSubscription?.cancel());
          completer.complete(null);
        }
      });

      subscription = eventStream.listen(
        (event) {
          if (event.kind == EventKind.contactList && event.pubkey == pubkey) {
            if (!completer.isCompleted) {
              completer.complete(event);
            }
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        },
      );

      return await completer.future;
    } finally {
      timeoutTimer?.cancel();
      await subscription?.cancel();
    }
  }

  // BehaviorSubject replays last value to late subscribers, fixing race condition
  // where BLoC subscribes AFTER initial emission.
  // Seeded with null to distinguish "not yet initialized" from "empty following list".
  final _followingSubject = BehaviorSubject<List<String>?>.seeded(null);
  Stream<List<String>> get followingStream =>
      _followingSubject.stream.whereType<List<String>>();

  /// Emits a creator only after an unfollow of them is published, or a
  /// newer contact list confirms that the viewer no longer follows them. An
  /// unfollow queued while offline emits once the queue publishes it, never
  /// when it is queued, when its publish fails, or when a later follow
  /// superseded it. An unfollow whose broadcast is withheld emits when a
  /// later broadcast publishes the list without the account.
  ///
  /// Unlike [followingStream], this does not emit for optimistic mutations.
  /// Consumers that trigger irreversible side effects (such as removing a
  /// notification subscription) can therefore ignore a local unfollow that
  /// later rolls back.
  final _confirmedUnfollowController = StreamController<String>.broadcast(
    sync: true,
  );
  Stream<String> get confirmedUnfollowStream =>
      _confirmedUnfollowController.stream;

  /// Emits an account whose follow failed to publish and was rolled back:
  /// it was shown as followed, on [followingStream] and to anything acting on
  /// the list, and never was. No [confirmedUnfollowStream] event follows a
  /// rollback, so whatever was granted on the strength of that follow is
  /// withdrawn from here.
  final _rolledBackFollowController = StreamController<String>.broadcast(
    sync: true,
  );
  Stream<String> get rolledBackFollowStream =>
      _rolledBackFollowController.stream;

  /// Emits an account when the viewer follows or unfollows it on this device,
  /// before [followingStream] shows the edit. A list loaded from a cache or
  /// adopted from a relay emits nothing, and neither does an edit that fails
  /// and is taken back, so a listener can tell the viewer's own edit, made by
  /// any control, from the list arriving.
  final _localFollowEditController = StreamController<String>.broadcast(
    sync: true,
  );
  Stream<String> get localFollowEditStream => _localFollowEditController.stream;

  void _emitLocalFollowEdit(String pubkey) {
    if (!_localFollowEditController.isClosed) {
      _localFollowEditController.add(pubkey);
    }
  }

  // In-memory cache — following
  List<String> _followingPubkeys = [];
  Event? _currentUserContactListEvent;
  ({String id, Set<String> pubkeys})? _confirmedContactList;

  // ── Contact-list freshness (NIP-01) ──────────────────────────────────
  //
  // Kind 3 is replaceable, so NIP-01 already fixes which of two copies is
  // authoritative: the higher `created_at`, and on an exact tie the lower
  // event id. Nothing about the number of `p` tags enters that rule, and it
  // cannot: a shorter list is what a legitimate unfollow produces, so
  // "whichever has more follows wins" resurrects every removal made on
  // another device (#8266).
  //
  // Two of this repository's five sources cannot state a `created_at` at all
  // — the legacy bare-array cache written before this record existed, and the
  // funnelcake REST index, which is derived and lags. Their freshness is
  // unknowable rather than old, so they seed an empty state and lose to any
  // source that can name a timestamp.

  /// Where the list currently in [_followingPubkeys] came from, for ordering.
  ///
  /// `null` means nothing has been adopted yet. A non-null record with a
  /// `createdAt` of `null` means the source carried no timestamp.
  ({int? createdAt, String? id})? _followingProvenance;

  /// The list exactly as adopted, before any local follow/unfollow was
  /// applied on top. [_broadcastContactList] diffs [_followingPubkeys]
  /// against this to know what the pending local change actually is.
  List<String> _adoptedFollows = const [];

  /// Whether a relay has answered with the user's kind 3 this session, or
  /// this session has published one. See [isFollowingConfirmedByRelay].
  bool _followingConfirmedByRelay = false;
  final _confirmedFollowing =
      BehaviorSubject<ConfirmedFollowingSnapshot?>.seeded(null);

  /// Emits confirmation even when selected membership equals a cached list.
  Stream<ConfirmedFollowingSnapshot?> get confirmedFollowingStream =>
      _confirmedFollowing.stream;

  /// Never describes an optimistic mutation or another account's selection.
  ConfirmedFollowingSnapshot? get confirmedFollowingSnapshot {
    final confirmed = _confirmedFollowing.valueOrNull;
    if (_isDisposed ||
        confirmed == null ||
        confirmed.ownerPubkey != _nostrClient.publicKey ||
        confirmed.eventId != _followingProvenance?.id ||
        confirmed.createdAt != _followingProvenance?.createdAt) {
      return null;
    }
    return confirmed;
  }

  void _confirmContactList(Event event) {
    if (_isDisposed ||
        event.pubkey != _nostrClient.publicKey ||
        event.kind != EventKind.contactList ||
        event.id != _followingProvenance?.id ||
        event.createdAt != _followingProvenance?.createdAt) {
      return;
    }
    final previous = _confirmedFollowing.valueOrNull;
    if (previous?.ownerPubkey == event.pubkey &&
        previous?.eventId == event.id) {
      return;
    }
    _confirmedFollowing.add(
      ConfirmedFollowingSnapshot(
        ownerPubkey: event.pubkey,
        eventId: event.id,
        createdAt: event.createdAt,
        pubkeys: _followsOf(
          event,
          source: 'confirmed contact list ${event.id}',
        ),
      ),
    );
  }

  /// Adopt [pubkeys] when [createdAt] makes its source the newest one seen.
  ///
  /// Returns whether the list was adopted. [createdAt] `null` means the source
  /// carries no timestamp; such a source can seed an empty state but never
  /// displace one that has a timestamp.
  bool _adoptContactList(
    List<String> pubkeys, {
    required int? createdAt,
    required String source,
    String? eventId,
    ({List<String> added, Set<String> removed})? pending,
    bool force = false,
  }) {
    final incumbent = _followingProvenance;

    if (!force &&
        incumbent != null &&
        !_isNewer(createdAt, eventId, incumbent)) {
      Log.debug(
        'Keeping the contact list already loaded '
        '(created_at ${incumbent.createdAt ?? 'unknown'}) over $source '
        '(created_at ${createdAt ?? 'unknown'})',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return false;
    }

    final adoptedPubkeys = _adoptedFollows.toSet();
    final nextPubkeys = pubkeys.toSet();
    final removedPubkeys = adoptedPubkeys
        .where((pubkey) => !nextPubkeys.contains(pubkey))
        .toList(growable: false);
    _adoptedFollows = List<String>.from(pubkeys);
    // Publish the selected membership only after pending edits are applied.
    _followingPubkeys = pending == null
        ? pubkeys
        : [
            ...pubkeys.where((pubkey) => !pending.removed.contains(pubkey)),
            ...pending.added.where((pubkey) => !nextPubkeys.contains(pubkey)),
          ];
    _followingProvenance = (createdAt: createdAt, id: eventId);
    _emitFollowingList();
    if (!force) {
      // A restored base includes pending removals. Let the publisher
      // confirm each one once, even when a newer read already omits it.
      for (final pubkey in removedPubkeys) {
        if (!_withheldUnfollows.contains(pubkey) &&
            _pendingFollowEdits[pubkey]?.isFollow != false) {
          _emitConfirmedUnfollow(pubkey);
        }
      }
    }

    Log.info(
      'Adopted contact list from $source: ${pubkeys.length} following '
      '(created_at ${createdAt ?? 'unknown'})',
      name: 'FollowRepository',
      category: LogCategory.system,
    );
    return true;
  }

  /// NIP-01's ordering for replaceable events, with "no timestamp" ranked
  /// below every real one.
  static bool _isNewer(
    int? createdAt,
    String? eventId,
    ({int? createdAt, String? id}) incumbent,
  ) {
    if (createdAt == null) return false;
    final incumbentCreatedAt = incumbent.createdAt;
    if (incumbentCreatedAt == null) return true;
    if (createdAt != incumbentCreatedAt) return createdAt > incumbentCreatedAt;

    // Same second. NIP-01: "the event with the lowest id (first in lexical
    // order) should be retained". Only decidable when both ids are known;
    // otherwise the incumbent stands.
    final incumbentId = incumbent.id;
    if (eventId == null || incumbentId == null) return false;
    return eventId.compareTo(incumbentId) < 0;
  }

  /// Remember [event] when it is the newest kind 3 seen so far.
  ///
  /// Deliberately independent of whether its *list* was adopted. Those are
  /// two questions: which copy is authoritative, and where `content` comes
  /// from. When a source already names the event the relay returns there is
  /// no list to adopt, but `content` must still come from it — NIP-02 puts
  /// the user's relay list there, and publishing `''` over it is #8265.
  void _rememberContactListEvent(Event event) {
    _currentUserContactListEvent = _pickBestContactList(
      _currentUserContactListEvent,
      event,
    );
  }

  /// Extract the `p`-tagged pubkeys of a kind 3 event.
  List<String> _followsOf(Event event, {required String source}) =>
      _sanitizePubkeys(
        event.tags
            .where((tag) => tag.length > 1 && tag[0] == 'p')
            .map((tag) => tag[1])
            .toList(),
        source: source,
      );

  // A contact-list broadcast withheld because the read that precedes it came
  // back inconclusive. Flushed by [retryPendingContactListBroadcast] and by
  // the next follow or unfollow that publishes, since every publish carries
  // the whole list.
  bool _contactListBroadcastPending = false;

  // Completes when the newest contact-list broadcast so far has finished,
  // whichever way. See [_broadcastContactList].
  Future<void>? _contactListBroadcastTail;

  // A failed publish may undo only its own edit, not a newer edit to the same
  // account that is still waiting to publish.
  final _pendingFollowEdits = <String, ({Object token, bool isFollow})>{};

  // Follows and unfollows queued for offline sync and not yet executed. Kept
  // in memory: after a restart the queue's own persistence holds them, and
  // the list loaded on startup already shows them.
  final _queuedOfflineEdits = <String>{};

  // The unfollows among them, and those a later follow of the same account
  // superseded before the queue ran them. In memory like the set above: an
  // unfollow superseded before a restart is not known as such after it.
  final _queuedOfflineUnfollows = <String>{};
  final _supersededOfflineUnfollows = <String>{};

  // Follows and unfollows whose broadcast was withheld: applied here, on no
  // relay yet. The broadcast that finally publishes the list resolves them and
  // confirms the unfollows then.
  final _withheldFollows = <String>{};
  final _withheldUnfollows = <String>{};

  // Event ID most recently published by this session. Distinguishes a
  // same-session publish that intentionally omitted blocked follows from a
  // cold-start LocalStorage record whose membership diverges from the relay.
  String? _lastPublishedEventId;

  // Set when a relay answered, conclusively, that this account has no kind 3:
  // the list is as settled as a confirmed one, and empty on the relay.
  bool _followingAnsweredEmpty = false;

  final _settledChangesController = StreamController<void>.broadcast(
    sync: true,
  );
  bool _isInitialized = false;
  final Completer<void> _initializedCompleter = Completer<void>();

  // Set by [dispose]. An [initialize] still running stops at its next step,
  // because its account's clients are torn down with it (#10291).
  bool _isDisposed = false;

  /// The [initialize] run in flight. A second caller waits for it rather than
  /// loading, querying and subscribing a second time alongside it.
  Future<void>? _initializing;
  ({String owner, Future<void> load})? _localFollowingLoad;

  /// Emits an account whenever its known follower count or list was updated.
  final _followerSummaryChanges = StreamController<String>.broadcast();

  // In-memory cache — my followers (populated after first fetch)
  List<String> _cachedMyFollowersPubkeys = [];
  List<String>? _myFollowersLookupSource;
  Set<String> _myFollowersLookupCache = const {};
  int _cachedMyFollowersDatedCount = 0;
  int _cachedMyFollowerCount = 0;
  bool _hasMyFollowersCache = false;
  static const _profileListCacheTtl = Duration(seconds: 30);

  // Real-time sync subscription for cross-device synchronization
  RefusalRetryingSubscription? _contactListSubscription;
  String? _contactListSubscriptionId;

  // Getters
  List<String> get followingPubkeys => List.unmodifiable(_followingPubkeys);
  bool get isInitialized => _isInitialized;
  int get followingCount => _followingPubkeys.length;

  /// Completes once [initialize] has finished, including the authoritative
  /// relay query.
  ///
  /// Anything that publishes a contact list on its own schedule — rather
  /// than in response to the user following someone — must wait for this.
  /// [initialize] emits the LocalStorage snapshot on [followingStream]
  /// seconds before the relay answers, and every derived source can lag or
  /// truncate (#6109); publishing from one destroys the follows it is
  /// missing. Never completes while the user has no keys, since
  /// [initialize] returns early and stays retryable, nor if the repository
  /// is disposed before [initialize] finishes.
  Future<void> get initialized => _initializedCompleter.future;

  /// Whether [followingPubkeys] reflects a contact list a relay returned (or
  /// that this session published), rather than only derived local caches.
  ///
  /// [initialized] also completes when the relay read times out or returns
  /// nothing, leaving the list at whatever LocalStorage or the REST index
  /// held — possibly empty on a fresh install. Anything that deletes data for
  /// creators missing from the list must check this first.
  /// Optimistic edits can change the visible list afterwards. Policy consumers
  /// use [confirmedFollowingSnapshot] for exact confirmed membership.
  bool get isFollowingConfirmedByRelay => _followingConfirmedByRelay;

  /// Whether a follow or unfollow of the user's own, already shown in
  /// [followingPubkeys] and [followingStream], is not settled on a relay yet:
  /// its publish is still in flight, its broadcast was withheld because the
  /// read before it was inconclusive and has not gone out since, or it is
  /// queued for offline sync. Queued edits are tracked in memory only, so
  /// after a restart this no longer counts them. Until it settles, an account
  /// missing from the list is no evidence of an unfollow: a publish can still
  /// fail and roll back, and a withheld or queued edit is on no relay yet.
  bool get hasPendingContactListChange =>
      _pendingFollowEdits.isNotEmpty ||
      _contactListBroadcastPending ||
      _queuedOfflineEdits.isNotEmpty;

  /// Whether relay evidence backs every absence from [followingPubkeys]: the
  /// relay's copy of the current list names no one, blocked accounts aside,
  /// whom the local list lacks. A matching event ID is not enough, since a
  /// restart loses a queued offline unfollow but not the cached list it
  /// edited. Extra local entries are fine, such as a follow the published
  /// list left out while its account was blocked: they cannot make anyone
  /// look unfollowed. A conclusive empty answer settles only an empty list.
  ///
  /// "None" counts only from a read that skipped the cache, that every
  /// network relay taking part finished, that at least one network relay
  /// answered and that left no readable relay unasked. A timeout, a cache
  /// relay answering alone and a relay that never took the request settle
  /// nothing: an absence from this list can revoke something for good.
  bool get isFollowingSettledByRelay {
    final confirmed = _confirmedContactList;
    if (confirmed == null) {
      return !_followingConfirmedByRelay &&
          _followingAnsweredEmpty &&
          _followingPubkeys.isEmpty;
    }
    if (confirmed.id != _currentUserContactListEvent?.id) return false;
    final blocked =
        _blockedPubkeys?.call(_nostrClient.publicKey) ?? const <String>{};
    final local = _followingPubkeys.toSet();
    return confirmed.pubkeys.every(
      (pubkey) => blocked.contains(pubkey) || local.contains(pubkey),
    );
  }

  /// Fires when the list may have become settled, or a pending change
  /// resolved: [initialize] finished, a relay confirmed the list or sent a
  /// newer one, the relays answered that there is none, a follow or unfollow
  /// finished publishing or rolled back, a withheld broadcast went out, or a
  /// queued offline edit was executed. Read [isFollowingSettledByRelay] and
  /// [hasPendingContactListChange] then. Unlike [followingStream], it fires
  /// even when the list itself did not change.
  Stream<void> get settledChanges => _settledChangesController.stream;

  void _notifySettled() {
    if (!_settledChangesController.isClosed) {
      _settledChangesController.add(null);
    }
  }

  /// Keeps distinct 32-byte hex pubkeys in their original order.
  ///
  /// Every source of the following list is untrusted: Kind 3 events are
  /// written by any Nostr client, and both the REST API and our caches are
  /// derived from those events. A single non-hex entry makes
  /// [_broadcastContactList] throw in `Contact`'s constructor, which aborts
  /// the publish and permanently blocks every follow and unfollow — a real
  /// contact list on `wss://relay.divine.video` carries a `["p","nos"]` entry.
  /// Its origin was never identified: `"nos"` matches `tag[1]` of the
  /// `["client","nos",...]` tag the Nos app writes, but no parser reading that
  /// value without filtering on `p` exists in this repo or its history.
  List<String> _sanitizePubkeys(
    List<String> pubkeys, {
    required String source,
  }) {
    final valid = pubkeys.where(keyIsValid).toList();

    final droppedCount = pubkeys.length - valid.length;
    if (droppedCount > 0) {
      final dropped = pubkeys.where((pubkey) => !keyIsValid(pubkey));
      Log.warning(
        'Dropped $droppedCount invalid pubkey(s) from $source: '
        '${dropped.join(', ')}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }

    return valid.toSet().toList();
  }

  /// Emit current state to stream (only if the list actually changed)
  void _emitFollowingList() {
    if (!_followingSubject.isClosed) {
      final newList = List<String>.unmodifiable(_followingPubkeys);
      final currentList = _followingSubject.valueOrNull;
      if (currentList == null ||
          newList.length != currentList.length ||
          !_listsEqual(newList, currentList)) {
        _followingSubject.add(newList);
      }
    }
  }

  void _emitConfirmedUnfollow(String pubkey) {
    if (!_confirmedUnfollowController.isClosed) {
      _confirmedUnfollowController.add(pubkey);
    }
  }

  /// Compare two lists for equality by value
  bool _listsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Dispose resources (idempotent — safe to call multiple times).
  Future<void> dispose() async {
    _isDisposed = true;
    unawaited(_followerSummaryChanges.close());
    unawaited(_contactListSubscription?.cancel());
    if (_contactListSubscriptionId != null) {
      await _nostrClient.unsubscribe(_contactListSubscriptionId!);
      _contactListSubscriptionId = null;
    }
    if (!_followingSubject.isClosed) {
      unawaited(_followingSubject.close());
    }
    if (!_confirmedFollowing.isClosed) unawaited(_confirmedFollowing.close());
    if (!_confirmedUnfollowController.isClosed) {
      unawaited(_confirmedUnfollowController.close());
    }
    if (!_settledChangesController.isClosed) {
      unawaited(_settledChangesController.close());
    }
    if (!_rolledBackFollowController.isClosed) {
      unawaited(_rolledBackFollowController.close());
    }
    if (!_localFollowEditController.isClosed) {
      unawaited(_localFollowEditController.close());
    }
  }

  /// Check if current user is following a specific pubkey
  bool isFollowing(String pubkey) => _followingPubkeys.contains(pubkey);

  /// The current user's follow relationship with [pubkey].
  ///
  /// Reads only the in-memory following and follower caches, so it is cheap
  /// enough to call per row while a list scrolls and never issues a network
  /// request. Returns [FollowRelationship.none] for the current user's own
  /// pubkey and for an empty [pubkey].
  ///
  /// Before initialization loads persisted followers or a fetch completes,
  /// "follows you" is unknown, so a mutual reads as
  /// [FollowRelationship.youFollow] and a one-way follower reads as
  /// [FollowRelationship.none]. The cache upgrades as data arrives.
  /// A cached relationship can remain stale until a complete reconciliation.
  /// Sources can also serve superseded kind 3 events, so a stale relay can
  /// still report [FollowRelationship.followsYou] or
  /// [FollowRelationship.mutual] after an unfollow. Partial queries preserve
  /// existing followers until every source can answer.
  FollowRelationship relationshipTo(String pubkey) {
    if (pubkey.isEmpty || pubkey == _nostrClient.publicKey) {
      return FollowRelationship.none;
    }
    final youFollow = isFollowing(pubkey);
    final followsYou =
        _hasMyFollowersCache && _myFollowersLookup.contains(pubkey);
    return switch ((youFollow, followsYou)) {
      (true, true) => FollowRelationship.mutual,
      (true, false) => FollowRelationship.youFollow,
      (false, true) => FollowRelationship.followsYou,
      (false, false) => FollowRelationship.none,
    };
  }

  /// [_cachedMyFollowersPubkeys] as a set, rebuilt only when that list is
  /// replaced, so per-row membership tests stay O(1) on accounts with many
  /// thousands of followers. Every update assigns a fresh list instance, which
  /// is what makes the identity check a sufficient invalidation signal.
  Set<String> get _myFollowersLookup {
    if (_myFollowersOwner != _nostrClient.publicKey) return const {};
    if (!identical(_myFollowersLookupSource, _cachedMyFollowersPubkeys)) {
      _myFollowersLookupSource = _cachedMyFollowersPubkeys;
      _myFollowersLookupCache = _cachedMyFollowersPubkeys.toSet();
    }
    return _myFollowersLookupCache;
  }

  /// Get the list of followers for the current user.
  ///
  /// Queries Nostr relays for Kind 3 (contact list) events that mention
  /// the current user's pubkey in their 'p' tags.
  ///
  /// Returns a list of unique pubkeys of users who follow the current user,
  /// newest follower first — see [_newestFirst] for what "newest" means and
  /// where it is approximate.
  Future<List<String>> getMyFollowers() async =>
      (await _fetchMyFollowers()).pubkeys;

  /// [getMyFollowers] plus the size of the datable prefix.
  ///
  /// [onPartial] is passed on to [_fetchOrderedFollowers].
  Future<({List<String> pubkeys, int datedCount})> _fetchMyFollowers({
    _EarlyFollowersCallback? onPartial,
  }) async {
    final pubkey = _nostrClient.publicKey;
    if (pubkey.isEmpty) return (pubkeys: <String>[], datedCount: 0);

    return _withFollowerWrite(() async {
      if (!_isCurrentFollowerOwner(pubkey)) {
        return (pubkeys: <String>[], datedCount: 0);
      }
      await _withFollowerPersistence(
        pubkey,
        () => _myFollowersSyncState.stampFullAttempt(pubkey, _nowSeconds()),
      );
      final result = await _fetchOrderedFollowers(
        pubkey,
        onPartial: onPartial,
      );
      await _completeFullFollowers(
        pubkey,
        result.refs,
        complete: !result.anySourceFailed,
      );
      return (pubkeys: result.pubkeys, datedCount: result.datedCount);
    });
  }

  bool _isCurrentFollowerOwner(String owner) =>
      !_isDisposed &&
      !_followerWritesStoppedFor.contains(owner) &&
      _nostrClient.hasKeys &&
      _nostrClient.publicKey == owner;

  void _cacheMyFollowers(String owner, Iterable<_FollowerRef> refs) {
    final ordered = _newestFirst(refs);
    _cachedMyFollowersPubkeys = ordered.pubkeys;
    _cachedMyFollowersDatedCount = ordered.datedCount;
    _hasMyFollowersCache = true;
    _myFollowersOwner = owner;
    if (!_isDisposed) _followerSummaryChanges.add(owner);
  }

  Future<void> _loadPersistedMyFollowers(String owner) async {
    final dao = _myFollowersDao;
    if (dao == null || owner.isEmpty) return;
    final refs = await dao.followersOf(owner);
    if (_isCurrentFollowerOwner(owner)) _cacheMyFollowers(owner, refs);
  }

  /// Seeds follower relationships during [initialize] without letting a
  /// failed table read skip the following-list steps that come after it.
  Future<void> _restorePersistedMyFollowers() async {
    try {
      await _loadPersistedMyFollowers(_nostrClient.publicKey);
    } catch (e) {
      Log.error(
        'Failed to load persisted followers: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _persistMyFollowers(
    String owner,
    List<_FollowerRef> refs, {
    required bool replace,
  }) async {
    if (!_isCurrentFollowerOwner(owner)) return;
    final dao = _myFollowersDao;
    if (dao == null) {
      _cacheMyFollowers(owner, refs);
      return;
    }
    final write = replace ? dao.replaceAll : dao.upsertAll;
    await write(ownerPubkey: owner, followers: refs, seenAt: _nowSeconds());
    await _loadPersistedMyFollowers(owner);
  }

  Future<void> _completeFullFollowers(
    String owner,
    List<_FollowerRef> refs, {
    required bool complete,
  }) async {
    try {
      await _withFollowerPersistence(owner, () async {
        await _persistMyFollowers(owner, refs, replace: complete);
        if (complete && _isCurrentFollowerOwner(owner)) {
          await _myFollowersSyncState.stampFull(
            owner,
            _nowSeconds(),
            watermark: refs.fold<int>(
              0,
              (latest, ref) => max(latest, ref.followedAt ?? 0),
            ),
          );
        }
      });
    } catch (error) {
      Log.warning(
        'Failed to persist followers: $error',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      // Network success remains usable when the optional durable cache fails.
      // Incomplete reads retain any relationship observations already in memory.
      if (_isCurrentFollowerOwner(owner)) {
        _cacheMyFollowers(owner, [
          if (!complete && _myFollowersOwner == owner)
            for (final key in _cachedMyFollowersPubkeys)
              (pubkey: key, followedAt: null),
          ...refs,
        ]);
      }
    }
  }

  /// Refreshes the owner's persisted followers, sharing concurrent work.
  ///
  /// Partial full queries only merge: a failed source cannot prove an unfollow.
  Future<void> syncMyFollowers() {
    final owner = _nostrClient.publicKey;
    if (_isDisposed ||
        _followerWritesStoppedFor.contains(owner) ||
        _myFollowersDao == null ||
        !_nostrClient.hasKeys ||
        owner.isEmpty ||
        !(_isConnected?.call() ?? true)) {
      return Future<void>.value();
    }
    return _myFollowersSyncFuture ??= _withFollowerWrite(
      () => _syncMyFollowers(owner),
    ).whenComplete(() => _myFollowersSyncFuture = null);
  }

  /// Whether [interval] has passed since [stamp], in epoch seconds.
  ///
  /// A stamp later than [now] was written while the clock ran ahead; counting
  /// it as recent would stop syncing until the corrected clock caught up.
  static bool _elapsed(int? stamp, int now, Duration interval) =>
      stamp == null || stamp > now || now - stamp > interval.inSeconds;

  Future<void> _syncMyFollowers(String owner) async {
    final state = await _myFollowersSyncState.read(owner);
    if (!_isCurrentFollowerOwner(owner)) return;
    final now = _nowSeconds();
    if (!_elapsed(state.attempt, now, myFollowersIncrementalInterval)) return;
    final fullDue = _elapsed(state.full, now, myFollowersReconcileInterval);
    final fullRetryDue = _elapsed(
      state.fullAttempt,
      now,
      myFollowersFullRetryInterval,
    );
    if (fullDue && fullRetryDue) {
      await _withFollowerPersistence(
        owner,
        () => _myFollowersSyncState.stampFullAttempt(owner, now),
      );
      final result = await _fetchOrderedFollowers(owner);
      await _completeFullFollowers(
        owner,
        result.refs,
        complete: !result.anySourceFailed,
      );
    } else if (_elapsed(
      state.incremental,
      now,
      myFollowersIncrementalInterval,
    )) {
      await _withFollowerPersistence(
        owner,
        () => _myFollowersSyncState.stampAttempt(owner, now),
      );
      final highWater = min(
        await _myFollowersSyncState.readWatermark(owner),
        now,
      );
      if (!_isCurrentFollowerOwner(owner)) return;
      final result = await _nostrClient
          .readEvents([
            Filter(
              kinds: const [EventKind.contactList],
              p: [owner],
              since: max(0, highWater - myFollowersSinceSkew.inSeconds),
              limit: 5000,
            ),
          ], requireAllRelaysSettled: true)
          .timeout(_fetchFollowersTimeout);
      if (!_isCurrentFollowerOwner(owner)) return;
      final refs = [
        for (final event in result.events)
          (
            pubkey: event.pubkey,
            followedAt: _datableFollowedAt(event.createdAt),
          ),
      ];
      await _withFollowerPersistence(owner, () async {
        await _persistMyFollowers(owner, refs, replace: false);
        if (!_isCurrentFollowerOwner(owner)) return;
        // Observations remain useful after an early/capped read, but cannot
        // move the next window past matching events that were not returned.
        if (result.isComplete && !result.possiblyCapped) {
          await _myFollowersSyncState.stampIncremental(
            owner,
            now,
            watermark: refs.fold<int>(
              highWater,
              (latest, ref) => max(latest, ref.followedAt ?? 0),
            ),
          );
        }
      });
    }
  }

  /// Get the list of followers for another user.
  ///
  /// Queries Nostr relays for Kind 3 (contact list) events that mention
  /// the target pubkey in their 'p' tags.
  ///
  /// Returns a list of unique pubkeys of users who follow the target, newest
  /// follower first — see [_newestFirst].
  Future<List<String>> getFollowers(String pubkey) async {
    return _fetchFollowers(pubkey);
  }

  /// Fetches another user's followers and their authoritative count.
  ///
  /// Emits the REST followers first while the relay sources are still
  /// answering, then the merge of all three; see [_fetchOrderedFollowers].
  /// The seam behind [watchOthersFollowersCached],
  /// for the same reason [watchMyFollowersSnapshots] is one.
  @visibleForOverriding
  Stream<FollowersSnapshot> watchFollowersSnapshots(String pubkey) =>
      _snapshotStream((emit) async {
        final countFuture = getFollowerCount(pubkey);
        final followers = await _fetchOrderedFollowers(
          pubkey,
          onPartial: (partial, relaysStillAnswering) async {
            final count = await countFuture;
            if (relaysStillAnswering()) {
              emit(_earlyFollowersSnapshot(partial, count));
            }
          },
        );
        emit(
          _followersSnapshot(
            followers.pubkeys,
            followers.datedCount,
            await countFuture,
          ),
        );
      });

  /// A follower list with the service's follower count.
  ///
  /// The service count is the displayed number, full stop. Substituting the
  /// relay list length when it is 0 would put a relay-derived number back on
  /// screen — the exact inflation #8197 removes — and it would swap the
  /// rendered value a second time once the list resolved (#8259 review).
  /// The count getters already fall back to the persisted baseline when
  /// neither REST nor the relays can answer.
  static FollowersSnapshot _followersSnapshot(
    List<String> pubkeys,
    int datedCount,
    int count,
  ) => FollowersSnapshot(
    pubkeys: pubkeys,
    count: count,
    datedCount: datedCount,
  );

  /// The follower lists built from the REST followers alone.
  ///
  /// Keyed by identity: an early list and the merge can be equal.
  static final _earlySnapshots = Expando<bool>('early follower list');

  /// A follower list built from the REST followers alone, marked so that it
  /// is neither cached nor allowed to shrink or reorder a list on screen.
  static FollowersSnapshot _earlyFollowersSnapshot(
    _OrderedFollowers partial,
    int count,
  ) {
    final snapshot = _followersSnapshot(
      partial.pubkeys,
      partial.datedCount,
      count,
    );
    _earlySnapshots[snapshot] = true;
    return snapshot;
  }

  static bool _isEarly(FollowersSnapshot snapshot) =>
      _earlySnapshots[snapshot] ?? false;

  /// The cache payload for a follower list.
  ///
  /// An early list is not cached: when its listener leaves before the relays
  /// answer, the merge is never written, and a cached early list would be
  /// served as fresh, without the followers only the relays know, until it
  /// expires. An empty payload tells [CacheSync] to skip the write.
  static String _followersPayload(FollowersSnapshot snapshot) =>
      _isEarly(snapshot) ? '' : snapshot.toJson();

  /// Keeps an early list from shrinking or reordering a list on screen.
  ///
  /// A cached list holds the followers the relays found last time, and the
  /// REST followers alone often lack some of them. Replacing it with the
  /// early list would remove those rows, and move the rest, until the merge
  /// arrives. So the early list adds only the followers the shown list does
  /// not have, above it, and leaves the shown rows where they are. The
  /// service lists followers newest first, so the added ones start the dated
  /// prefix. The merge replaces both. [shown] is a list the caller already
  /// emitted.
  static Stream<CacheResult<FollowersSnapshot>> _keepingShownFollowers(
    Stream<CacheResult<FollowersSnapshot>> results, {
    FollowersSnapshot? shown,
  }) {
    var onScreen = shown;
    return results.map((result) {
      final snapshot = result.data;
      final kept = onScreen;
      if (result.isLive && _isEarly(snapshot) && kept != null) {
        final listed = kept.pubkeys.toSet();
        final added = snapshot.pubkeys
            .where((pubkey) => !listed.contains(pubkey))
            .toList();
        return CacheResult.live(
          FollowersSnapshot(
            pubkeys: List.unmodifiable([...added, ...kept.pubkeys]),
            count: snapshot.count,
            datedCount: added.length + kept.datedCount,
          ),
        );
      }
      onScreen = snapshot;
      return result;
    });
  }

  /// A stream fed by [produce], which ends when [produce] completes.
  ///
  /// Cancelling it neither waits for nor stops [produce]: a listener that
  /// leaves while the relay sources are still answering must not have its
  /// cancel held up by them, and the owner's merged followers are persisted
  /// either way.
  static Stream<T> _snapshotStream<T>(
    Future<void> Function(void Function(T value) emit) produce,
  ) {
    final controller = StreamController<T>();
    controller.onListen = () => unawaited(
      produce(
        controller.add,
      ).catchError(controller.addError).whenComplete(controller.close),
    );
    return controller.stream;
  }

  /// Get an accurate follower count for the current user.
  ///
  /// REST-authoritative, with relay fallback (see [getFollowerStats]).
  /// Returns 0 without asking any source when no account is signed in.
  Future<int> getMyFollowerCount() async {
    final owner = await _nostrClient.resolvePublicKey();
    if (owner == null) return 0;
    final count = await getFollowerCount(owner);
    _cachedMyFollowerCount = count;
    return count;
  }

  /// The profile header needs the aggregate and only the followers already
  /// known locally for block filtering. Fetching the list here would download
  /// every follower's contact list even if the user never opens Followers.
  ///
  /// Keep up with local hydration and independent syncs without starting one.
  /// Emits nothing while the count is unknown, or when [owner] is not the
  /// signed-in account.
  Stream<FollowersSnapshot> watchMyFollowerSummary(String owner) async* {
    if (await _nostrClient.resolvePublicKey() != owner ||
        !_isCurrentFollowerOwner(owner)) {
      return;
    }
    // Confirming a zero takes several seconds, so show the last one meanwhile.
    if (_foundNoFollowers.contains(owner)) {
      yield const FollowersSnapshot(pubkeys: [], count: 0);
    }
    await getFollowerCount(owner);
    if (!_isCurrentFollowerOwner(owner)) return;

    yield* _followerSummaryChanges.stream
        .startWith(owner)
        .takeWhile((_) => _isCurrentFollowerOwner(owner))
        .where((key) => key == owner)
        // A running lookup clears the cached count, so the last one is kept.
        .scan<int?>(
          (last, _, _) =>
              _followerStatsCache[owner]?.stats.followers ??
              last ??
              (_foundNoFollowers.contains(owner) ? 0 : null),
          null,
        )
        .whereType<int>()
        .map(
          (count) => FollowersSnapshot(
            count: count,
            pubkeys: _myFollowersOwner == owner
                ? List.unmodifiable(_cachedMyFollowersPubkeys)
                : const [],
          ),
        );
  }

  /// Progressively streams the current user's followers.
  ///
  /// Yields cached data immediately when available (from a previous fetch),
  /// then fetches fresh data from all sources and yields the updated result.
  /// Each emission contains the full follower list and an accurate count.
  ///
  /// Follows the same progressive-yield pattern as
  /// `VideosRepository.searchVideos`.
  ///
  /// Ends without emitting when no account is signed in: an empty snapshot
  /// would claim the account has no followers.
  Stream<FollowersSnapshot> watchMyFollowers() async* {
    final owner = await _nostrClient.resolvePublicKey();
    if (owner == null) return;

    // Phase 1: Yield cached data immediately (if available)
    if (_hasMyFollowersCache && _myFollowersOwner == owner) {
      yield FollowersSnapshot(
        pubkeys: List<String>.unmodifiable(_cachedMyFollowersPubkeys),
        count: _cachedMyFollowerCount,
        datedCount: _cachedMyFollowersDatedCount,
      );
    }

    // Phase 2: Fetch fresh data from all sources in parallel. Only the merge
    // of all of them: this stream promises one fresh result.
    yield await watchMyFollowersSnapshots().last;
  }

  /// Fetches the current user's followers and their authoritative count.
  ///
  /// Emits the REST followers first while the relay sources are still
  /// answering, then the merge of all three; see [_fetchOrderedFollowers].
  /// Only the merge is written to the follower table.
  ///
  /// Shared by [watchMyFollowers] and [watchMyFollowersCached] so both build
  /// the snapshot — including its dated-prefix boundary — the same way.
  ///
  /// This, rather than [getMyFollowers], is the seam to override in a test
  /// double: a plain pubkey list cannot carry [FollowersSnapshot.datedCount].
  @visibleForOverriding
  Stream<FollowersSnapshot> watchMyFollowersSnapshots() => _snapshotStream((
    emit,
  ) async {
    final countFuture = getMyFollowerCount();
    final followers = await _fetchMyFollowers(
      onPartial: (partial, relaysStillAnswering) async {
        final count = await countFuture;
        if (relaysStillAnswering()) {
          emit(_earlyFollowersSnapshot(partial, count));
        }
      },
    );
    final count = await countFuture;
    // The list caches are updated by _fetchMyFollowers/getMyFollowerCount;
    // store the count so the next watchMyFollowers call yields it.
    _cachedMyFollowerCount = count;
    emit(_followersSnapshot(followers.pubkeys, followers.datedCount, count));
  });

  /// Maps the current user's following stream to [FollowingSnapshot] objects.
  Stream<FollowingSnapshot> watchMyFollowing() {
    return followingStream.map(
      (pubkeys) => FollowingSnapshot(pubkeys: pubkeys, count: pubkeys.length),
    );
  }

  /// Fetches the following list for any user by querying their Kind 3
  /// contact list event from Nostr relays.
  ///
  /// Returns a [FollowingSnapshot] with the deduplicated list of followed
  /// pubkeys. It is empty when the contact list names nobody, or when a relay
  /// answered that it holds none and no other relay may still have one to send.
  ///
  /// Throws an [IncompleteFollowingLookupException] when no contact list was
  /// found and the relays' answers do not show that there is none.
  ///
  /// If the first read settles empty while a relay can still answer, the
  /// second read waits for all participating relays or its own deadline,
  /// even if one of them returns a contact list first.
  Future<FollowingSnapshot> getOthersFollowing(String pubkey) async {
    final filters = [
      Filter(
        authors: [pubkey],
        kinds: const [EventKind.contactList],
        limit: 1,
      ),
    ];
    var read = await _nostrClient.readEvents(
      filters,
      timeout: _fetchFollowersTimeout,
    );
    // One relay answering that it has no list ends this read about a second
    // later, even while the relay that holds the list is still working on it.
    if (read.events.isEmpty &&
        read.unansweredRelayCount > 0 &&
        read.endedBy != QueryEnd.deadline) {
      read = await _nostrClient.readEvents(
        filters,
        requireAllRelaysSettled: true,
        timeout: _fetchFollowersTimeout,
      );
    }

    if (read.events.isEmpty) {
      if (!_showsNoContactList(read)) {
        throw const IncompleteFollowingLookupException();
      }
      return const FollowingSnapshot(pubkeys: [], count: 0);
    }

    final follows = _followsOf(
      read.events.first,
      source: 'Kind 3 event from $pubkey',
    );
    return FollowingSnapshot(pubkeys: follows, count: follows.length);
  }

  /// Whether [read], which found no contact list, shows that there is none:
  /// a relay answered so, and no relay that took the request held events back
  /// or may still send one.
  ///
  /// Unlike in [_isConclusiveNetworkAnswer], a relay that could not be asked
  /// or refuses to serve this viewer does not matter. One such relay in the
  /// viewer's own list would otherwise turn every account that follows nobody
  /// into a failed lookup.
  static bool _showsNoContactList(QueryResult read) =>
      read.answeredNetworkRelayCount > 0 &&
      !read.hasCapEvidence &&
      (read.isComplete || NostrClient.isSettledByRefusals(read));

  // ---- CacheSync-backed stale-while-revalidate watchers --------------------
  //
  // These wrap repository snapshots and network refreshes with [CacheSync]
  // so consumers (BLoCs) get
  // cache-first emissions followed by live data without knowing about
  // [CacheSync] or cache-key conventions. Cache keys are private to this
  // repository — changing them invalidates every cached entry on every user's
  // device.

  // Cache keys follow the `${pubkey}:${operation}` convention (RFC #4244) so
  // `CacheSync.invalidatePrefix(pubkey)` at sign-out clears every entry for
  // that account without touching other accounts on the same device.
  static String _myFollowersCacheKey(String pubkey) => '$pubkey:my_followers';
  static String _myFollowingCacheKey(String pubkey) => '$pubkey:my_following';
  static String _othersFollowersCacheKey(String pubkey) =>
      '$pubkey:others_followers';
  static String _othersFollowingCacheKey(String pubkey) =>
      '$pubkey:others_following';

  /// Best-effort invalidation of the cached following-list snapshot.
  ///
  /// `follow`/`unfollow` and the offline-sync/merge paths mutate the in-memory
  /// list and SharedPreferences but never the CacheSync disk entry. Retire
  /// that pre-mutation snapshot as well. The own-Following watcher reads
  /// membership from the repository even if invalidation fails (#5144).
  /// A cache failure must not fail an otherwise-successful follow.
  Future<void> _invalidateMyFollowingCache() async {
    final pubkey = _nostrClient.publicKey;
    if (pubkey.isEmpty) return;
    try {
      await CacheSync.invalidate(_myFollowingCacheKey(pubkey));
    } on Exception catch (e) {
      Log.warning(
        'Failed to invalidate my_following cache: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Cache-backed stream of the current user's followers.
  ///
  /// Emits a [CacheResult.cached] if disk-cached data exists, then a
  /// [CacheResult.live] for each network result of [watchMyFollowersSnapshots]
  /// — the REST followers while the relay sources are still answering, then
  /// the merge of all three — or the fetch's error if
  /// it fails. If the account changes or the repository is disposed before a
  /// result arrives, the stream ends without it; an error can still arrive.
  /// When no account is signed in, it emits an error, as [streamMyFollowers]
  /// does, and touches no cache entry.
  ///
  /// Durable relationship rows take precedence over an older CacheSync entry.
  /// They are explicitly stale; only network snapshots are live.
  /// Authoritative counts are read separately from persisted profile stats.
  ///
  /// The network half serves [watchMyFollowersSnapshots], not
  /// [watchMyFollowers], so that [CacheSync] is the single owner of the
  /// stale/live boundary. Wrapping [watchMyFollowers] with
  /// [CacheSync.watchStream] created two cache layers: CacheSync emitted the
  /// disk entry as [CacheResult.cached], but [watchMyFollowers]'s own
  /// in-memory phase then emitted an additional snapshot that CacheSync
  /// incorrectly tagged as [CacheResult.live] before the real network fetch
  /// had completed, breaking [CacheResult.isLive] semantics.
  Stream<CacheResult<FollowersSnapshot>> watchMyFollowersCached() async* {
    final owner = await _nostrClient.resolvePublicKey();
    if (owner == null) throw const _OwnerUnavailableException();
    var deliveredDurable = false;
    FollowersSnapshot? durable;
    final dao = _myFollowersDao;
    if (dao != null) {
      try {
        final rows = await dao.followersOf(owner);
        final checkpoint = await _myFollowersSyncState.read(owner);
        if (!_isCurrentFollowerOwner(owner)) return;
        if (rows.isNotEmpty || checkpoint.full != null) {
          _cacheMyFollowers(owner, rows);
          final persisted = await _loadPersistedStats(owner);
          if (!_isCurrentFollowerOwner(owner)) return;
          final count =
              _followerStatsCache[owner]?.stats.followers ??
              persisted?.followers ??
              0;
          deliveredDurable = true;
          durable = FollowersSnapshot(
            pubkeys: List.unmodifiable(_cachedMyFollowersPubkeys),
            count: count,
            datedCount: _cachedMyFollowersDatedCount,
          );
          yield CacheResult.cached(durable);
        }
      } catch (error) {
        Log.warning(
          'Failed to load durable followers: $error',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      }
    }
    if (_isDisposed || owner != _nostrClient.publicKey) return;
    // `yield*`, not `await for`: a cancelled subscription stops an async*
    // body only at a yield, so an `await for` would keep waiting on the fetch
    // and fail the listener's cancel future with the fetch's late error.
    yield* _keepingShownFollowers(
      CacheSync.watchStream<FollowersSnapshot>(
            key: _myFollowersCacheKey(owner),
            source: watchMyFollowersSnapshots,
            fromJson: FollowersSnapshot.fromJson,
            toJson: _followersPayload,
            ttl: _profileListCacheTtl,
          )
          .takeWhile((_) => !_isDisposed && owner == _nostrClient.publicKey)
          .where((result) => result.isLive || !deliveredDurable),
      shown: durable,
    );
  }

  /// Cache-backed refresh of the current user's repository-owned follows.
  ///
  /// Both phases prefer [followingPubkeys], including pending local edits.
  /// The profile cache can fill in until the repository has selected a list.
  /// A relay refresh uses the same timestamp ordering and pending-edit
  /// reconciliation as a pre-publish read.
  ///
  /// A replay or inconclusive refresh remains [CacheResult.cached]. Only a
  /// conclusive read is [CacheResult.live] and written to the profile cache.
  /// Ongoing changes arrive on [followingStream].
  ///
  /// Emits an error when no account can be resolved or an inconclusive
  /// refresh returns no contact list. The disk snapshot stays available.
  Stream<CacheResult<FollowingSnapshot>> watchMyFollowingCached() async* {
    final owner = await _nostrClient.resolvePublicKey();
    if (owner == null) throw const _OwnerUnavailableException();
    var refreshed = false;
    var replayedDiskMembership = false;
    bool isCurrentOwner() =>
        !_isDisposed && _nostrClient.hasKeys && owner == _nostrClient.publicKey;
    if (!isCurrentOwner()) return;
    await _hydrateLocalFollowing(owner);
    if (!isCurrentOwner()) return;

    FollowingSnapshot snapshot() {
      final pubkeys = followingPubkeys;
      return FollowingSnapshot(pubkeys: pubkeys, count: pubkeys.length);
    }

    yield* CacheSync.watchOne<FollowingSnapshot>(
      key: _myFollowingCacheKey(owner),
      fetch: () async {
        if (isCurrentOwner()) {
          refreshed = await _refreshCurrentUserContactList(
            forOwnFollowing: true,
          );
        }
        return snapshot();
      },
      fromJson: FollowingSnapshot.fromJson,
      toJson: (s) => refreshed && isCurrentOwner() ? s.toJson() : '',
      ttl: _profileListCacheTtl,
    ).takeWhile((_) => isCurrentOwner()).map<CacheResult<FollowingSnapshot>?>((
      result,
    ) {
      // Re-read at delivery: an edit may have happened during cache I/O.
      final current = snapshot();
      if (_followingProvenance == null && current.pubkeys.isEmpty) {
        if (result.isStale) {
          final cached = _sanitizePubkeys(
            result.data.pubkeys,
            source: 'own Following cache',
          );
          if (cached.isEmpty) return null;
          replayedDiskMembership = true;
          return CacheResult.cached(
            FollowingSnapshot(pubkeys: cached, count: cached.length),
          );
        }
        // Leave the replay visible when a partial read cannot establish
        // a repository selection. A conclusive empty answer can replace it.
        if (!refreshed && replayedDiskMembership) return null;
      }
      return result.isLive && refreshed
          ? CacheResult.live(current)
          : CacheResult.cached(current);
    }).whereType<CacheResult<FollowingSnapshot>>();
  }

  /// Cache-backed stream of another user's followers.
  ///
  /// Serves [watchFollowersSnapshots] under [CacheSync.watchStream]: each
  /// network result is live, and only the merge is cached. The early REST
  /// list adds its new followers above a cached list rather than replacing
  /// it; see [_keepingShownFollowers].
  /// When [forceRefresh] is true, bypasses the cache and fetches live. That is
  /// a pull to refresh over a list already on screen, which this stream never
  /// saw, so the early list is skipped there rather than replacing that list
  /// with a shorter one.
  Stream<CacheResult<FollowersSnapshot>> watchOthersFollowersCached(
    String pubkey, {
    bool forceRefresh = false,
  }) {
    return _keepingShownFollowers(
      CacheSync.watchStream<FollowersSnapshot>(
        key: _othersFollowersCacheKey(pubkey),
        source: () => watchFollowersSnapshots(pubkey),
        fromJson: FollowersSnapshot.fromJson,
        toJson: _followersPayload,
        ttl: _profileListCacheTtl,
        policy: forceRefresh
            ? CacheFetchPolicy.networkOnly
            : CacheFetchPolicy.cacheFirst,
      ).where((result) => !forceRefresh || !_isEarly(result.data)),
    );
  }

  /// Cache-backed stream of another user's following list.
  ///
  /// Wraps [getOthersFollowing] in a one-shot fetch under [CacheSync.watchOne].
  /// When [forceRefresh] is true, bypasses the cache and fetches live.
  Stream<CacheResult<FollowingSnapshot>> watchOthersFollowingCached(
    String pubkey, {
    bool forceRefresh = false,
  }) {
    return CacheSync.watchOne<FollowingSnapshot>(
      key: _othersFollowingCacheKey(pubkey),
      fetch: () => getOthersFollowing(pubkey),
      fromJson: FollowingSnapshot.fromJson,
      toJson: (s) => s.toJson(),
      ttl: _profileListCacheTtl,
      policy: forceRefresh
          ? CacheFetchPolicy.networkOnly
          : CacheFetchPolicy.cacheFirst,
    );
  }

  /// Get an accurate follower count for any user.
  ///
  /// Fetches from multiple sources (REST + WebSocket + indexer relays),
  /// applies hysteresis stabilization, and persists via Drift.
  Future<int> getFollowerCount(String pubkey) async {
    try {
      final stats = await getFollowerStats(pubkey);
      return stats.followers;
    } catch (e) {
      Log.warning(
        'Error fetching follower count for ${pubkeyForLogs(pubkey)}: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return 0;
    }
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

  /// Fetches paginated followers from the Funnelcake REST API.
  ///
  /// Unlike [getFollowers] which merges multiple sources,
  /// this returns paginated results from the API only.
  /// Returns null if the API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<PaginatedPubkeys?> getFollowersFromApi({
    required String pubkey,
    int limit = 100,
    int offset = 0,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getFollowers(
      pubkey: pubkey,
      limit: limit,
      offset: offset,
    );
  }

  /// Fetches paginated following list from the Funnelcake REST API.
  ///
  /// Returns null if the API is unavailable.
  ///
  /// Throws [FunnelcakeException] subtypes on API errors.
  Future<PaginatedPubkeys?> getFollowingFromApi({
    required String pubkey,
    int limit = 100,
    int offset = 0,
  }) async {
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }
    return _funnelcakeApiClient.getFollowing(
      pubkey: pubkey,
      limit: limit,
      offset: offset,
    );
  }

  /// Server-side name search within [pubkey]'s follower or following list.
  ///
  /// Returns the members of that list whose name, display name, or shown
  /// NIP-05 matches [query], best match first — the work a client would
  /// otherwise do by pulling every profile down to the device.
  ///
  /// Returns `null` when the search cannot be answered: no Funnelcake client,
  /// a blank query, an API error, or a deployment whose follow endpoints do
  /// not understand `q` yet. An empty list is an answer: the API searched the
  /// list and nothing matched.
  ///
  /// Even an answer means "no remote matches", never "no matches" — the API
  /// only indexes kind-3 events seen on the Divine relay, so a list member it
  /// does not know can still match on a name this device has.
  ///
  /// The unsupported-deployment case is the dangerous one and is why the
  /// response's echoed filter is checked rather than assumed: an older server
  /// ignores the unknown `q` key and answers with the plain first page, which
  /// would otherwise be read as "these hundred people all match".
  ///
  /// Capped at one page: a filter UI does not page its own results, and the
  /// server clamps `limit` to 100 regardless.
  Future<List<String>?> searchFollowList({
    required String pubkey,
    required String query,
    required FollowListKind kind,
  }) async {
    final trimmed = query.trim();
    if (pubkey.isEmpty || trimmed.isEmpty) return null;
    if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
      return null;
    }

    try {
      final page = switch (kind) {
        FollowListKind.followers => await _funnelcakeApiClient.getFollowers(
          pubkey: pubkey,
          query: trimmed,
        ),
        FollowListKind.following => await _funnelcakeApiClient.getFollowing(
          pubkey: pubkey,
          query: trimmed,
        ),
      };
      // Only trust the page when the server says which filter produced it.
      if (page.appliedQuery?.trim().toLowerCase() != trimmed.toLowerCase()) {
        Log.warning(
          'Follow-list search ignored by the API; falling back to local '
          'matching',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        return null;
      }
      return page.pubkeys;
    } on FunnelcakeException catch (e) {
      // Expected while the `q` parameter is rolling out, and on any network
      // blip. The caller still has its local filter.
      Log.warning(
        'Follow-list search unavailable: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return null;
    }
  }

  // === FOLLOWER STATS ===
  //
  // Positive REST counts are authoritative per field (#8197). Funnelcake's
  // follower and following counts come from independent inputs, so a positive
  // value in one cannot make an ambiguous zero in the other authoritative.
  // Hysteresis applies only to fields resolved through relay fallback.

  /// Counts older than this are considered stale and will be replaced
  /// even if the new value is lower.
  ///
  /// This has to outlast the gap between closing the app at night and opening
  /// it the next day, because that gap is the failure in #6902: a count that
  /// dropped overnight and stayed wrong. A one-hour window expired during every
  /// such gap, so the persisted baseline was always considered stale by morning
  /// and the low fresh count was accepted outright — the stabilization never
  /// ran in the one case it exists for.
  ///
  /// A genuine drop larger than [_hysteresisThreshold] still shows up
  /// immediately; only drops small enough to look like relay variance wait for
  /// this window.
  static const _staleDuration = Duration(hours: 24);

  /// A new count must drop below this fraction of the persisted count
  /// before being treated as a genuine decrease (when not stale).
  /// Drops within this threshold are assumed to be relay query variance.
  static const _hysteresisThreshold = 0.8;

  /// Small accounts should reflect one-person changes immediately; percentage
  /// hysteresis is only useful once counts are large enough for relay variance
  /// to dominate individual follow/unfollow events.
  static const _hysteresisMinimumCount = 20;

  /// Short-lived in-memory cache for follower/following counts.
  final Map<String, _CachedFollowerStats> _followerStatsCache = {};

  /// Accounts last seen with no followers. That may only mean "not counted
  /// yet", so lookups ignore this: only the profile header shows the zero at
  /// once, while it asks again.
  final _foundNoFollowers = <String>{};

  /// Load persisted follower stats from the Drift database.
  ///
  /// Returns null if no persisted data exists for this pubkey.
  Future<({int followers, int following, DateTime timestamp})?>
  _loadPersistedStats(String pubkey) async {
    final dao = _profileStatsDao;
    if (dao == null) return null;

    final row = await dao.getStatsRaw(pubkey);
    if (row == null) return null;

    return (
      followers: row.followerCount ?? 0,
      following: row.followingCount ?? 0,
      timestamp: row.followerCountsUpdatedAt ?? row.cachedAt,
    );
  }

  /// Persist follower stats to the Drift database.
  ///
  /// This refreshes the row's count-freshness stamp, which is correct for both
  /// of its readers: retention keeps the row, and the relay hysteresis treats
  /// the baseline as recently confirmed. Each ambiguous REST zero is withheld
  /// upstream, so a stamp means at least one count came from a trusted source
  /// or an established fallback baseline.
  Future<void> _persistFollowerStats(String pubkey, FollowerStats stats) async {
    await _profileStatsDao?.upsertStats(
      pubkey: pubkey,
      followerCount: stats.followers,
      followingCount: stats.following,
    );
  }

  /// Apply hysteresis: keep the persisted (higher) count when the fresh
  /// count is lower but within the threshold, unless the persisted value
  /// is stale.
  ///
  /// Returns the stabilized count.
  int _applyHysteresis({
    required int freshCount,
    required int persistedCount,
    required DateTime persistedTimestamp,
  }) {
    // Fresh count is higher → always accept
    if (freshCount >= persistedCount) return freshCount;

    // One-person changes are meaningful for small accounts.
    if (persistedCount < _hysteresisMinimumCount) return freshCount;

    // Persisted count is stale → accept the fresh count
    if (_now().difference(persistedTimestamp) > _staleDuration) {
      return freshCount;
    }

    // Fresh count is lower — if the drop is within the threshold, keep
    // the persisted count (assumed relay variance). If it dropped below
    // the threshold, accept the new count as a genuine change.
    final threshold = (persistedCount * _hysteresisThreshold).ceil();
    if (freshCount >= threshold) {
      return persistedCount;
    }

    return freshCount;
  }

  /// Compare fresh network counts against the persistent cache and apply
  /// hysteresis to each counter independently.
  FollowerStats _stabilizeStats(
    String pubkey,
    FollowerStats freshStats, {
    required ({int followers, int following, DateTime timestamp})? persisted,
    required bool followersAuthoritative,
    required bool followingAuthoritative,
  }) {
    if (persisted == null) return freshStats;

    final stableFollowers = followersAuthoritative
        ? freshStats.followers
        : _applyHysteresis(
            freshCount: freshStats.followers,
            persistedCount: persisted.followers,
            persistedTimestamp: persisted.timestamp,
          );
    final stableFollowing = followingAuthoritative
        ? freshStats.following
        : _applyHysteresis(
            freshCount: freshStats.following,
            persistedCount: persisted.following,
            persistedTimestamp: persisted.timestamp,
          );

    if (stableFollowers != freshStats.followers ||
        stableFollowing != freshStats.following) {
      Log.info(
        'Hysteresis stabilized stats for ${pubkeyForLogs(pubkey)}: '
        'fresh=${freshStats.followers}/${freshStats.following} '
        '-> stable=$stableFollowers/$stableFollowing '
        '(persisted=${persisted.followers}/'
        '${persisted.following})',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }

    return FollowerStats(
      followers: stableFollowers,
      following: stableFollowing,
    );
  }

  /// Get follower and following counts for a specific pubkey.
  ///
  /// Returns in-memory cached data when available. Otherwise each positive
  /// REST field is authoritative (#8197), while an ambiguous zero field falls
  /// back to relays and the persisted baseline with hysteresis.
  Future<FollowerStats> getFollowerStats(String pubkey) async {
    Log.debug(
      'Fetching follower stats for: ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    try {
      // Check in-memory cache first
      final cachedStats = _followerStatsCache[pubkey];
      if (cachedStats != null &&
          _now().difference(cachedStats.cachedAt) < _profileListCacheTtl) {
        Log.debug(
          'Using cached follower stats: ${cachedStats.stats}',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        return cachedStats.stats;
      }
      _followerStatsCache.remove(pubkey);

      // Fetch from network
      final fetch = await _fetchFollowerStats(pubkey);
      final freshStats = fetch.stats;
      if (fetch.restAnswered && freshStats.followers == 0) {
        _foundNoFollowers.add(pubkey);
        if (!_isDisposed) _followerSummaryChanges.add(pubkey);
      }

      if (fetch.followersAuthoritative && fetch.followingAuthoritative) {
        // Both REST fields carry signal, so they are definitive (#8197): a
        // drop is a real drop and no relay hysteresis applies.
        _cacheFollowerStats(pubkey, freshStats);
        final persisted = await _loadPersistedStats(pubkey);
        if (persisted == null ||
            freshStats.followers != persisted.followers ||
            freshStats.following != persisted.following) {
          await _persistFollowerStats(pubkey, freshStats);
        }
        return freshStats;
      }

      final persisted = await _loadPersistedStats(pubkey);

      // Relay fallback below: counts are partial observations, so guard
      // zeros and stabilize drops before display.
      // When all sources returned zero, treat it as a network failure
      // and fall back to persisted data rather than showing 0.
      if (freshStats.followers == 0 && freshStats.following == 0) {
        if (persisted != null &&
            (persisted.followers > 0 || persisted.following > 0)) {
          final fallback = FollowerStats(
            followers: persisted.followers,
            following: persisted.following,
          );
          _cacheFollowerStats(pubkey, fallback);
          return fallback;
        }
        return freshStats;
      }

      // A zero with no authoritative REST signal and no relay observation is
      // absence, not a measured drop. Preserve that field's known baseline;
      // otherwise the large-drop branch in hysteresis would accept it as real.
      final fallbackStats = FollowerStats(
        followers:
            !fetch.followersAuthoritative &&
                freshStats.followers == 0 &&
                (persisted?.followers ?? 0) > 0
            ? persisted!.followers
            : freshStats.followers,
        following:
            !fetch.followingAuthoritative &&
                freshStats.following == 0 &&
                (persisted?.following ?? 0) > 0
            ? persisted!.following
            : freshStats.following,
      );

      // Apply hysteresis against the persistent cache so relay observations
      // don't visibly fluctuate across app restarts.
      final stats = _stabilizeStats(
        pubkey,
        fallbackStats,
        persisted: persisted,
        followersAuthoritative: fetch.followersAuthoritative,
        followingAuthoritative: fetch.followingAuthoritative,
      );

      // Cache in memory.
      _cacheFollowerStats(pubkey, stats);

      // Only re-persist when the value actually changed. When hysteresis
      // keeps the old persisted count, skipping the write preserves the
      // original timestamp so the stale check can eventually trigger.
      if (persisted == null ||
          stats.followers != persisted.followers ||
          stats.following != persisted.following) {
        await _persistFollowerStats(pubkey, stats);
      }

      Log.debug(
        'Follower stats fetched: $stats',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return stats;
    } catch (e) {
      Log.error(
        'Error fetching follower stats: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );

      // On network failure, try returning persisted data so the UI
      // shows the last known count instead of zero.
      final persisted = await _loadPersistedStats(pubkey);
      if (persisted != null) {
        final fallback = FollowerStats(
          followers: persisted.followers,
          following: persisted.following,
        );
        _cacheFollowerStats(pubkey, fallback);
        return fallback;
      }

      return FollowerStats.zero;
    }
  }

  void _cacheFollowerStats(String pubkey, FollowerStats stats) {
    _followerStatsCache[pubkey] = (stats: stats, cachedAt: _now());
    if (stats.followers > 0) _foundNoFollowers.remove(pubkey);
    if (!_isDisposed) _followerSummaryChanges.add(pubkey);
  }

  /// Fetch follower stats from the network.
  ///
  /// The Funnelcake REST API is queried first. Each positive field is used
  /// verbatim as authoritative (#8197); an ambiguous zero field is resolved
  /// through relays and the persisted baseline instead. Relay observations
  /// are partial and vary per query, so only fallback fields feed hysteresis.
  Future<
    ({
      FollowerStats stats,
      bool followersAuthoritative,
      bool followingAuthoritative,
      bool restAnswered,
    })
  >
  _fetchFollowerStats(String pubkey) async {
    final restResult = await _fetchFollowerStatsViaRest(pubkey);
    // Authority is per field. The two counts come from independent inputs, so
    // a positive value in one is no evidence that zero in the other means
    // "genuinely zero" rather than "not indexed" (#8259 review).
    // `/api/users/{pubkey}/social` answers 200 for every pubkey — there is no
    // 404 for an account funnelcake has never ingested — and `get_social_stats`
    // collapses any ClickHouse failure into `{0, 0}` rather than an error. Four
    // different server states therefore arrive byte-identical: never indexed,
    // genuinely zero, vanished, and the summary table being down. Treating them
    // as authoritative would display zeros and, worse, persist them over a good
    // baseline; the last of those states was observed returning zeros for every
    // pubkey in production during review of this change.
    final followersAuthoritative = (restResult?.followers ?? 0) > 0;
    final followingAuthoritative = (restResult?.following ?? 0) > 0;
    if (followersAuthoritative && followingAuthoritative) {
      final authoritativeRestResult = restResult!;
      Log.info(
        'Follower counts from REST (authoritative): '
        '${authoritativeRestResult.followers} followers, '
        '${authoritativeRestResult.following} following '
        'for ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return (
        stats: authoritativeRestResult,
        followersAuthoritative: true,
        followingAuthoritative: true,
        restAnswered: true,
      );
    }
    if (restResult != null) {
      Log.info(
        'REST follower stats need per-field fallback for '
        '${pubkeyForLogs(pubkey)}: '
        '${restResult.followers} followers, ${restResult.following} following',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }

    final wsResult = await _fetchFollowerStatsViaWebSocket(pubkey);
    final relayFollowers = _selectFollowerCount(wsResult.followerCounts);
    final followers = followersAuthoritative
        ? restResult!.followers
        : relayFollowers;
    final following = followingAuthoritative
        ? restResult!.following
        : wsResult.following;
    final observationSummary = wsResult.followerCounts.isEmpty
        ? 'none'
        : wsResult.followerCounts
              .map(
                (result) =>
                    '${result.source}=${result.count}'
                    '${result.isComplete ? '(complete)' : '(partial)'}',
              )
              .join(', ');

    Log.info(
      'Follower count fallback observations: $observationSummary, '
      'using $followers for ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    return (
      stats: FollowerStats(followers: followers, following: following),
      followersAuthoritative: followersAuthoritative,
      followingAuthoritative: followingAuthoritative,
      restAnswered: restResult != null,
    );
  }

  /// Selects the best-covered follower count across relay observations.
  ///
  /// Only used on the relay-fallback path, where aggregate counts cannot
  /// distinguish a stale over-count from a source with broader relay
  /// coverage. Completion only means that source finished answering; it
  /// does not make its holdings globally authoritative, so a lower
  /// observation must not discard a potentially better-covered source.
  static int _selectFollowerCount(
    List<_FollowerCountObservation> observations,
  ) {
    if (observations.isEmpty) return 0;
    return observations.map((result) => result.count).reduce(max);
  }

  /// Try fetching follower stats via the Funnelcake REST API.
  ///
  /// Returns null if the REST API is unavailable or the request fails.
  Future<FollowerStats?> _fetchFollowerStatsViaRest(String pubkey) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      return null;
    }

    try {
      final counts = await client.getSocialCounts(pubkey);
      if (counts != null) {
        Log.debug(
          'REST API follower stats: '
          '${counts.followerCount} followers, '
          '${counts.followingCount} following '
          'for ${pubkeyForLogs(pubkey)}',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        return FollowerStats(
          followers: counts.followerCount,
          following: counts.followingCount,
        );
      }
    } catch (e) {
      Log.warning(
        'REST API follower stats failed, '
        'falling back to WebSocket: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
    return null;
  }

  /// Fetch follower stats via WebSocket queries (parallel).
  Future<_WebSocketFollowerStats> _fetchFollowerStatsViaWebSocket(
    String pubkey,
  ) async {
    try {
      final (following, followerCounts) = await (
        _fetchFollowingCountViaWebSocket(pubkey),
        _fetchFollowersCountViaIndexers(pubkey),
      ).wait;

      return (following: following, followerCounts: followerCounts);
    } catch (e) {
      Log.error(
        'Error fetching follower stats via WebSocket: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return (
        following: 0,
        followerCounts: const <_FollowerCountObservation>[],
      );
    }
  }

  /// Get following count via WebSocket (Kind 3 contact list).
  Future<int> _fetchFollowingCountViaWebSocket(String pubkey) async {
    final eventStream = _nostrClient.subscribe([
      Filter(authors: [pubkey], kinds: [EventKind.contactList], limit: 1),
    ]);

    final event = await _queryContactList(
      eventStream: eventStream,
      pubkey: pubkey,
      fallbackTimeoutSeconds: 3,
    );

    if (event != null) {
      final count = event.tags
          .where((tag) => tag.isNotEmpty && tag[0] == 'p')
          .length;
      Log.debug(
        'WebSocket following count: $count for ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return count;
    }
    return 0;
  }

  /// Get follower-count observations by querying indexer relays directly.
  Future<List<_FollowerCountObservation>> _fetchFollowersCountViaIndexers(
    String pubkey,
  ) async {
    final results = await Future.wait(
      _indexerRelayUrls.map(
        (url) =>
            _queryIndexerForFollowerCount(url, pubkey).catchError((Object e) {
              Log.warning(
                'Indexer $url follower count query '
                'failed: $e',
                name: 'FollowRepository',
                category: LogCategory.system,
              );
              return null;
            }),
      ),
    );

    return results.whereType<_FollowerCountObservation>().toList();
  }

  /// Query a single indexer relay for kind 3 events mentioning pubkey.
  Future<_FollowerCountObservation?> _queryIndexerForFollowerCount(
    String indexerUrl,
    String pubkey,
  ) async {
    final deadline = DateTime.now().add(_indexerOperationTimeout);
    final relayStatus = RelayStatus(indexerUrl);
    final relay = _relayFactory(indexerUrl, relayStatus);
    final completer = Completer<int>();
    final followerPubkeys = <String>{};
    final subscriptionId = StringUtil.rndSecureNameStr(16);
    var isComplete = false;

    relay.onMessage = (relay, jsonMsg) async {
      if (jsonMsg.isEmpty) return;

      final messageType = jsonMsg[0] as String;

      if (messageType == 'EVENT' && jsonMsg.length >= 3) {
        final eventJson = jsonMsg[2] as Map<String, dynamic>;
        final eventPubkey = eventJson['pubkey'] as String?;
        if (eventPubkey != null) {
          followerPubkeys.add(eventPubkey);
        }
      } else if (messageType == 'EOSE') {
        if (!completer.isCompleted) {
          isComplete = true;
          completer.complete(followerPubkeys.length);
        }
      } else if (messageType == 'CLOSED') {
        // The indexer refused or ended the request; no EOSE follows, so stop
        // waiting with what arrived rather than running into the timeout.
        if (!completer.isCompleted) {
          completer.complete(followerPubkeys.length);
        }
      }
    };

    try {
      final filter = <String, dynamic>{
        'kinds': <int>[EventKind.contactList],
        '#p': <String>[pubkey],
      };
      relay.pendingMessages.add(<dynamic>['REQ', subscriptionId, filter]);

      final connected = await _awaitIndexerOperation<bool>(
        relay.connect(),
        deadline,
        onTimeout: () => false,
      );
      if (!connected) {
        return null;
      }

      final result = await _awaitIndexerOperation<int>(
        completer.future,
        deadline,
        cap: _indexerQueryTimeout,
        onTimeout: () => followerPubkeys.length,
      );

      await _awaitIndexerOperation<bool>(
        relay.send(<dynamic>['CLOSE', subscriptionId]),
        deadline,
        onTimeout: () => false,
      );
      Log.debug(
        'Indexer $indexerUrl returned $result '
        'followers for ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return (count: result, isComplete: isComplete, source: indexerUrl);
    } catch (e) {
      Log.warning(
        'Error querying $indexerUrl for followers: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return followerPubkeys.isEmpty
          ? null
          : (
              count: followerPubkeys.length,
              isComplete: isComplete,
              source: indexerUrl,
            );
    } finally {
      await _disconnectIndexer(relay, indexerUrl, deadline);
    }
  }

  /// Timeout for fetching followers from relays
  static const _fetchFollowersTimeout = Duration(seconds: 8);

  /// Fetch followers for a given pubkey, newest follower first.
  ///
  /// Runs REST API, connected relay, and indexer relay queries in parallel
  /// and merges results (union of pubkeys). The REST API (Funnelcake) only
  /// indexes kind 3 events seen on the Divine relay, so follower lists are
  /// often incomplete. Connected relays may timeout. Indexer relays
  /// (relay.damus.io, purplepag.es) maintain broad kind 3 indexes and
  /// provide the most complete follower lists.
  ///
  /// Ordering comes from [_newestFirst].
  ///
  /// Returns an empty list when every successful source reports no followers.
  /// Propagates a source error when no source returns a usable follower, since
  /// callers cannot distinguish that result from a genuinely empty list.
  Future<List<String>> _fetchFollowers(String pubkey) async =>
      (await _fetchOrderedFollowers(pubkey)).pubkeys;

  /// [_fetchFollowers] plus the size of the datable prefix.
  ///
  /// Snapshot builders need the boundary so `FollowersSnapshot.orderedBy` can
  /// flip the list without dragging the undated followers to the top.
  ///
  /// [onPartial] receives the REST followers while the relay sources are
  /// still answering; see [_reportRestFollowers].
  Future<_OrderedFollowers> _fetchOrderedFollowers(
    String pubkey, {
    _EarlyFollowersCallback? onPartial,
  }) async {
    if (pubkey.isEmpty) {
      return (
        pubkeys: <String>[],
        datedCount: 0,
        refs: <_FollowerRef>[],
        anySourceFailed: false,
      );
    }

    // One unavailable source must not discard usable observations from the
    // others, but total failure is not evidence that the user has no followers.
    final sources = _followerSources(
      pubkey,
    ).map(_guardFollowerSource).toList();
    if (onPartial != null) {
      await _reportRestFollowers(pubkey, sources, onPartial);
    }
    final results = await Future.wait<_FollowerSourceResult>(sources);
    final apiFollowers = results[0].refs;
    final relayFollowers = results[1].refs;
    final indexerFollowers = results[2].refs;

    // Merge all sources (union of pubkeys)
    final merged = _newestFirst([
      ...apiFollowers,
      ...relayFollowers,
      ...indexerFollowers,
    ]);

    _FollowerSourceResult? failed;
    for (final result in results) {
      if (result.error != null) failed = result;
    }
    if (merged.pubkeys.isEmpty && failed != null) {
      Error.throwWithStackTrace(
        failed.error!,
        failed.stackTrace ?? StackTrace.empty,
      );
    }

    // Unique per source, not raw events: the relay and indexer paths hand
    // back one ref per kind 3 they saw, so a follower whose superseded event
    // is still being served would otherwise inflate them against `merged`.
    int uniqueCount(List<_FollowerRef> refs) =>
        refs.map((ref) => ref.pubkey).toSet().length;

    Log.info(
      'Followers for ${pubkeyForLogs(pubkey)}: '
      'API=${uniqueCount(apiFollowers)}, '
      'relays=${uniqueCount(relayFollowers)}, '
      'indexers=${uniqueCount(indexerFollowers)}, '
      'merged=${merged.pubkeys.length}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    return (
      pubkeys: merged.pubkeys,
      datedCount: merged.datedCount,
      refs: [...apiFollowers, ...relayFollowers, ...indexerFollowers],
      anySourceFailed: results.any((result) => result.anySourceFailed),
    );
  }

  /// Hands the REST followers to [onPartial] while the relay sources are still
  /// answering.
  ///
  /// The REST list is a few kilobytes and answers in under a second. The
  /// relay sources send every follower's whole contact list, about a megabyte
  /// for 70 followers and 30 MB for 700, and one indexer often never answers,
  /// which held every follower list behind an 8-second timeout. A caller can
  /// show the REST list and stop waiting, and take what the relays add when
  /// they arrive. Nothing is reported when the REST read failed or found
  /// nobody, or when every relay source answered first.
  ///
  /// The service lists followers newest first by their contact list's
  /// `created_at`, so the whole REST list is reported as the dated prefix: an
  /// oldest-first view turns it around as it will the merged list.
  Future<void> _reportRestFollowers(
    String pubkey,
    List<Future<_FollowerSourceResult>> sources,
    _EarlyFollowersCallback onPartial,
  ) async {
    var relaySourcesAnswered = 0;
    for (final source in sources.skip(1)) {
      unawaited(source.then((_) => relaySourcesAnswered++));
    }
    final rest = await sources.first;
    if (rest.error != null ||
        rest.refs.isEmpty ||
        relaySourcesAnswered == sources.length - 1) {
      return;
    }
    final pubkeys = _newestFirst(rest.refs).pubkeys;
    Log.info(
      'Followers for ${pubkeyForLogs(pubkey)} from REST before the relays: '
      '${pubkeys.length}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );
    await onPartial(
      (
        pubkeys: pubkeys,
        datedCount: pubkeys.length,
        refs: rest.refs,
        anySourceFailed: true,
      ),
      () => relaySourcesAnswered < sources.length - 1,
    );
  }

  /// How far ahead of now a contact list's `created_at` may sit and still be
  /// trusted as a sort key.
  ///
  /// Honest clock skew is measured in minutes. `created_at` is author-signed
  /// and nothing on the read path bounds it, so without this an event dated
  /// 2100 would pin its author to the top of every follower list it appears
  /// in, permanently. The indexers are third-party relays, so their skew
  /// policy is not ours to lean on.
  ///
  /// Stricter than `DmSyncState.maxFutureSkewSeconds` (one day) because the
  /// costs differ: a DM must be kept and can only have its ordering clamped,
  /// while a follower demoted here still appears — just in the undated tail.
  static const _maxFutureFollowSkewSeconds = 300;

  /// The `created_at` to sort a follower by, or `null` when it cannot be
  /// trusted as one.
  ///
  /// A future-dated contact list is demoted to the undated tail rather than
  /// clamped to now, because clamping would still leave it at the very top —
  /// which is the thing worth preventing.
  int? _datableFollowedAt(int? createdAt) {
    if (createdAt == null) return null;
    final now = _nowSeconds();
    return createdAt > now + _maxFutureFollowSkewSeconds ? null : createdAt;
  }

  /// Orders follower references newest first and drops duplicates.
  ///
  /// `followedAt` is the `created_at` of the follower's kind 3 event. Kind 3
  /// is replaceable, so that is when they last edited their contact list, not
  /// the moment they followed — but for someone who *just* followed, the two
  /// are the same, which is what makes a new follower reachable at the top of
  /// the list. The REST source answers with bare pubkeys and no timestamp;
  /// those keep their arrival order behind every timestamped follower rather
  /// than being guessed at.
  ///
  /// When several sources report the same follower, the freshest timestamp
  /// wins.
  ///
  /// `datedCount` counts the timestamped followers. Because every one of them
  /// sorts ahead of every undated one, it doubles as the index where the
  /// undated tail begins.
  static ({List<String> pubkeys, int datedCount}) _newestFirst(
    Iterable<_FollowerRef> refs,
  ) {
    final followedAt = <String, int?>{};
    final arrival = <String, int>{};

    for (final ref in refs) {
      if (!arrival.containsKey(ref.pubkey)) {
        arrival[ref.pubkey] = arrival.length;
        followedAt[ref.pubkey] = ref.followedAt;
        continue;
      }
      final known = followedAt[ref.pubkey];
      final incoming = ref.followedAt;
      if (incoming != null && (known == null || incoming > known)) {
        followedAt[ref.pubkey] = incoming;
      }
    }

    // List.sort is not stable, and arrival order is the only ordering the
    // untimestamped REST followers have — tie-break on it explicitly.
    final ordered = arrival.keys.toList()
      ..sort((a, b) {
        final left = followedAt[a];
        final right = followedAt[b];
        if (left != right) {
          if (left == null) return 1;
          if (right == null) return -1;
          return right.compareTo(left);
        }
        return arrival[a]!.compareTo(arrival[b]!);
      });

    return (
      pubkeys: ordered,
      datedCount: followedAt.values.where((at) => at != null).length,
    );
  }

  static const _FollowerBatch _noFollowerAnswer = (
    refs: [],
    anySourceFailed: true,
    anySourceAnswered: false,
  );

  /// The three follower sources, started in parallel.
  ///
  /// Order is fixed — `[REST API, connected relays, indexer relays]` — because
  /// [_fetchFollowers] indexes into the results to log per-source counts, and
  /// because [_newestFirst] falls back to arrival order for the REST source,
  /// which carries no timestamp.
  /// Failures are *not* swallowed here; each caller applies its own policy.
  List<Future<_FollowerBatch>> _followerSources(String pubkey) {
    final apiFuture = (_funnelcakeApiClient?.isAvailable ?? false)
        ? _funnelcakeApiClient!
              .getFollowers(pubkey: pubkey, limit: 5000)
              .then<_FollowerBatch>(
                (page) => (
                  refs: [
                    for (final follower in page.pubkeys)
                      (pubkey: follower, followedAt: null),
                  ],
                  anySourceFailed:
                      page.hasMore || page.total > page.pubkeys.length,
                  anySourceAnswered: true,
                ),
              )
        : Future<_FollowerBatch>.value((
            refs: const <_FollowerRef>[],
            anySourceFailed: false,
            anySourceAnswered: false,
          ));

    return [
      apiFuture,
      _fetchFollowersFromRelays(pubkey),
      _fetchFollowerRefsFromIndexers(pubkey),
    ];
  }

  Future<_FollowerSourceResult> _guardFollowerSource(
    Future<_FollowerBatch> source,
  ) => source.then<_FollowerSourceResult>(
    (result) => (
      refs: result.refs,
      error: null,
      stackTrace: null,
      anySourceFailed: result.anySourceFailed,
      anySourceAnswered: result.anySourceAnswered,
    ),
    onError: (Object error, StackTrace stackTrace) => (
      refs: const <_FollowerRef>[],
      error: error,
      stackTrace: stackTrace,
      anySourceFailed: true,
      anySourceAnswered: false,
    ),
  );

  /// Streams the current user's followers as each source resolves.
  ///
  /// Every emission is the union of all sources that have answered so far, so
  /// the list only ever grows and a pubkey that has been emitted is always
  /// backed by a live source. Consumers that must not show a stale follower
  /// (the mutual-follow user picker) can therefore render the first emission
  /// immediately instead of waiting for the slowest relay.
  ///
  /// The REST API typically answers in ~150ms while indexer relays take up to
  /// ~2s, so the first emission carries the large majority of the final list.
  /// Each emission is ordered newest follower first, so a late relay can move
  /// an already-emitted follower up once it supplies a timestamp the REST
  /// source lacked.
  ///
  /// A failing source is skipped — a working one still yields a usable list,
  /// and a strict consumer keeps filtering rather than falling back. The
  /// stream only emits an error when it ends up with *no* followers at all,
  /// at least one source failed and the REST API did not answer in full,
  /// which is the case where the caller genuinely cannot tell "you have no
  /// followers" from "the lookup broke".
  /// That error is an [IncompleteFollowerLookupException] when a source did
  /// answer, so a caller can tell it from a lookup nobody answered.
  /// It emits an error, and asks no source, when no account is signed in.
  Stream<List<String>> streamMyFollowers() => Stream.multi((controller) {
    var canceled = false;
    controller.onCancel = () => canceled = true;

    // Closing a picker stops emissions but lets its started reconcile finish.
    // Hold the write lease until persistence settles, even after cancellation.
    Future<void> collect() async {
      final lease = _reserveFollowerWrite();
      try {
        final owner = await _nostrClient.resolvePublicKey();
        if (owner == null) throw const _OwnerUnavailableException();
        if (_isCurrentFollowerOwner(owner)) {
          await _withFollowerPersistence(
            owner,
            () => _myFollowersSyncState.stampFullAttempt(owner, _nowSeconds()),
          );
        }
        await _streamFollowers(owner, beforePersist: lease.ready).forEach((
          keys,
        ) {
          if (!canceled) controller.add(keys);
        });
      } catch (error, stackTrace) {
        if (!canceled) controller.addError(error, stackTrace);
      } finally {
        if (lease.ready != null) await lease.ready;
        lease.release();
        unawaited(controller.close());
      }
    }

    unawaited(collect());
  });

  Stream<List<String>> _streamFollowers(
    String pubkey, {
    Future<void>? beforePersist,
  }) async* {
    final merged = <_FollowerRef>[];
    var lastOrdered = (pubkeys: const <String>[], datedCount: 0);
    Object? lastError;
    StackTrace? lastStackTrace;
    var anySourceFailed = false;
    var anySourceAnswered = false;

    final guarded = _followerSources(
      pubkey,
    ).map(_guardFollowerSource).toList();

    await for (final result in Stream<_FollowerSourceResult>.fromFutures(
      guarded,
    )) {
      final (
        :refs,
        :error,
        :stackTrace,
        anySourceFailed: failed,
        anySourceAnswered: answered,
      ) = result;
      anySourceFailed |= failed;
      anySourceAnswered |= answered;
      if (error != null) {
        lastError = error;
        lastStackTrace = stackTrace;
        Log.warning(
          'Follower source failed: $error',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        continue;
      }
      merged.addAll(refs);
      final ordered = _newestFirst(merged);
      // The union only grows, but a later source can still reorder it by
      // supplying a timestamp for a follower the REST source reported bare.
      // Comparing the ordered list keeps the "nobody new, nothing moved"
      // emission from churning the consumer's UI.
      final reordered = !_sameOrder(ordered.pubkeys, lastOrdered.pubkeys);
      // Tracked even when the order held: a late timestamp for a follower
      // already in place moves the dated boundary without moving anybody.
      lastOrdered = ordered;
      if (reordered) {
        yield List<String>.unmodifiable(ordered.pubkeys);
      }
    }

    // The relays only add to the REST list. When that list arrived in full and
    // names nobody, a silent relay doesn't make this a failed lookup.
    final restAnswered =
        (_funnelcakeApiClient?.isAvailable ?? false) &&
        !(await guarded.first).anySourceFailed;
    if (merged.isEmpty && anySourceFailed && !restAnswered) {
      if (anySourceAnswered) throw const IncompleteFollowerLookupException();
      if (lastError != null) {
        Error.throwWithStackTrace(
          lastError,
          lastStackTrace ?? StackTrace.empty,
        );
      }
      // Relay timeouts and incomplete query results can report failure without
      // throwing. An empty partial union cannot establish zero followers.
      throw Exception('No follower source answered');
    }

    if (beforePersist != null) await beforePersist;
    if (pubkey == _nostrClient.publicKey) {
      await _completeFullFollowers(pubkey, merged, complete: !anySourceFailed);
    }
  }

  /// Whether both lists hold the same pubkeys in the same positions.
  static bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Query connected relays for kind 3 events mentioning a pubkey.
  ///
  /// Carries each event's `created_at` through so [_newestFirst] can order
  /// the merged list; duplicates are collapsed there.
  Future<_FollowerBatch> _fetchFollowersFromRelays(String pubkey) async {
    try {
      final isOwner = pubkey == _nostrClient.publicKey;
      final filters = [
        Filter(
          kinds: const [EventKind.contactList],
          p: [pubkey],
          // Only owner reconciliation needs completeness and its explicit cap.
          limit: isOwner ? 5000 : null,
        ),
      ];
      final result = isOwner
          ? await _nostrClient
                .readEvents(filters, requireAllRelaysSettled: true)
                .timeout(_fetchFollowersTimeout)
          : null;
      final events =
          result?.events ??
          await _nostrClient
              .queryEvents(filters)
              .timeout(_fetchFollowersTimeout);
      return (
        refs: [
          for (final event in events)
            (
              pubkey: event.pubkey,
              followedAt: _datableFollowedAt(event.createdAt),
            ),
        ],
        // EOSE can finish a capped read. Neither an early return nor a cap
        // proves that a missing follower has unfollowed.
        anySourceFailed:
            result != null && (!result.isComplete || result.possiblyCapped),
        anySourceAnswered:
            result == null ||
            result.isComplete ||
            result.answeredNetworkRelayCount > 0,
      );
    } on TimeoutException {
      Log.warning(
        'Followers relay query timed out for ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return _noFollowerAnswer;
    }
  }

  /// Query indexer relays for kind 3 events mentioning a pubkey.
  ///
  /// Returns actual pubkeys (not just a count) so results can be merged
  /// with API and connected relay results.
  Future<_FollowerBatch> _fetchFollowerRefsFromIndexers(
    String pubkey,
  ) async {
    final results = await Future.wait(
      _indexerRelayUrls.map(
        (url) => _queryIndexerForFollowerRefs(
          url,
          pubkey,
        ).catchError((_) => _noFollowerAnswer),
      ),
    );

    final refs = results.expand((result) => result.refs).toList();

    Log.debug(
      'Indexer follower pubkeys: '
      '${refs.map((ref) => ref.pubkey).toSet().length} for ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    return (
      refs: refs,
      anySourceFailed: results.any((result) => result.anySourceFailed),
      anySourceAnswered: results.any((result) => result.anySourceAnswered),
    );
  }

  /// The most follower contact lists asked of one indexer.
  ///
  /// The indexers cap a request at 500: `purplepag.es` refuses anything larger
  /// with `CLOSED` ("limit too high") and returned no followers at all while
  /// the app asked for 5000, and `relay.nos.social` advertises the same cap
  /// over NIP-11 (both checked 2026-12-10). The REST list is the complete
  /// source; the indexers add followers it misses.
  static const _indexerFollowerLimit = 500;

  /// Query a single indexer relay for kind 3 events mentioning pubkey.
  ///
  /// Returns each follower with the event's `created_at`, so [_newestFirst]
  /// can order them.
  Future<_FollowerBatch> _queryIndexerForFollowerRefs(
    String indexerUrl,
    String pubkey,
  ) async {
    final deadline = DateTime.now().add(_indexerOperationTimeout);
    final relayStatus = RelayStatus(indexerUrl);
    final relay = _relayFactory(indexerUrl, relayStatus);
    final completer = Completer<List<_FollowerRef>>();
    final followers = <_FollowerRef>[];
    var failed = false;
    var closedByRelay = false;
    final subscriptionId = StringUtil.rndSecureNameStr(16);

    relay.onMessage = (relay, jsonMsg) async {
      if (jsonMsg.isEmpty) return;

      final messageType = jsonMsg[0] as String;

      if (messageType == 'EVENT' && jsonMsg.length >= 3) {
        final eventJson = jsonMsg[2] as Map<String, dynamic>;
        final eventPubkey = eventJson['pubkey'] as String?;
        if (eventPubkey != null) {
          followers.add((
            pubkey: eventPubkey,
            followedAt: _datableFollowedAt(
              (eventJson['created_at'] as num?)?.toInt(),
            ),
          ));
        }
      } else if (messageType == 'EOSE') {
        if (!completer.isCompleted) {
          completer.complete(List<_FollowerRef>.of(followers));
        }
      } else if (messageType == 'CLOSED') {
        // The indexer refused or ended the request; no EOSE follows, so stop
        // waiting with what arrived rather than running into the timeout.
        // What arrived cannot prove anyone absent.
        if (!completer.isCompleted) {
          failed = true;
          closedByRelay = true;
          completer.complete(List<_FollowerRef>.of(followers));
        }
      }
    };

    try {
      final filter = <String, dynamic>{
        'kinds': <int>[EventKind.contactList],
        '#p': <String>[pubkey],
        'limit': _indexerFollowerLimit,
      };
      relay.pendingMessages.add(<dynamic>['REQ', subscriptionId, filter]);

      final connected = await _awaitIndexerOperation<bool>(
        relay.connect(),
        deadline,
        onTimeout: () => false,
      );
      if (!connected) return _noFollowerAnswer;

      final result = await _awaitIndexerOperation<List<_FollowerRef>>(
        completer.future,
        deadline,
        cap: _fetchFollowersTimeout,
        onTimeout: () {
          failed = true;
          return List<_FollowerRef>.of(followers);
        },
      );

      // A read that already failed cannot prove anyone absent, whatever the
      // relay allows, so it does not wait for the relay's information. A
      // subscription the relay closed itself needs no CLOSE either.
      if (failed) {
        if (!closedByRelay) {
          await _awaitIndexerOperation<bool>(
            relay.send(<dynamic>['CLOSE', subscriptionId]),
            deadline,
            onTimeout: () => false,
          );
        }
        return (
          refs: result,
          anySourceFailed: true,
          anySourceAnswered: false,
        );
      }

      // Connection starts NIP-11 asynchronously. EOSE can beat it, so wait
      // within this operation's existing budget before trusting an uncapped
      // read. Missing information cannot authorize pruning cached followers.
      final relayInfo =
          relay.info ??
          await _awaitIndexerOperation<RelayInfo?>(
            relay.getRelayInfo(indexerUrl).then((_) => relay.info),
            deadline,
            onTimeout: () => null,
          );
      final advertisedLimit = relayInfo?.maxLimit;

      await _awaitIndexerOperation<bool>(
        relay.send(<dynamic>['CLOSE', subscriptionId]),
        deadline,
        onTimeout: () => false,
      );
      return (
        refs: result,
        // Match the SDK's size-cap rule: EOSE at either the requested bound
        // or the relay's advertised smaller bound cannot prove absence.
        anySourceFailed:
            relayInfo == null ||
            result.length >=
                min(
                  _indexerFollowerLimit,
                  advertisedLimit ?? _indexerFollowerLimit,
                ),
        anySourceAnswered: true,
      );
    } catch (e) {
      Log.warning(
        'Error querying $indexerUrl for followers: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return (
        refs: List<_FollowerRef>.of(followers),
        anySourceFailed: true,
        // The relay can drop after its answer, while the read is closing.
        anySourceAnswered: completer.isCompleted && !failed,
      );
    } finally {
      await _disconnectIndexer(relay, indexerUrl, deadline);
    }
  }

  /// Check if the current user and another user mutually follow each other.
  ///
  /// Returns true only if:
  /// 1. The current user is following [pubkey] (local cache check, instant)
  /// 2. [pubkey] is following the current user (relay query for their Kind 3)
  ///
  /// Returns false if either direction is not a follow, or on timeout/error.
  Future<bool> isMutualFollow(String pubkey) async {
    // Step 1: Check if we follow them (instant, from local cache)
    if (!isFollowing(pubkey)) return false;

    // Step 2: Check if they follow us (requires relay query)
    try {
      final theirFollowers = await _fetchFollowers(_nostrClient.publicKey);
      return theirFollowers.contains(pubkey) ||
          // They follow us means their contact list mentions our pubkey.
          // _fetchFollowers returns authors of events mentioning us in p-tags,
          // so we check if the target pubkey is among those authors.
          await _checkIfTheyFollowUs(pubkey);
    } catch (e) {
      Log.warning(
        'Failed to check mutual follow for ${pubkeyForLogs(pubkey)}: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Check if [pubkey] follows the current user by querying their Kind 3 event.
  Future<bool> _checkIfTheyFollowUs(String pubkey) async {
    if (pubkey.isEmpty || _nostrClient.publicKey.isEmpty) {
      return false;
    }

    try {
      final events = await _nostrClient
          .queryEvents([
            Filter(
              authors: [pubkey],
              kinds: const [EventKind.contactList],
              limit: 1,
            ),
          ])
          .timeout(_fetchFollowersTimeout, onTimeout: () => <Event>[]);

      if (events.isEmpty) return false;

      // Check if our pubkey is in their contact list p-tags
      final contactList = events.first;
      for (final tag in contactList.tags) {
        if (tag.isNotEmpty &&
            tag[0] == 'p' &&
            tag.length > 1 &&
            tag[1] == _nostrClient.publicKey) {
          return true;
        }
      }
      return false;
    } catch (e) {
      Log.warning(
        'Failed to check if ${pubkeyForLogs(pubkey)} follows us: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Initialize the repository - load from local cache, then sync with network
  ///
  /// A call while a run is in flight waits for that run. A run that ends
  /// without initializing, such as one made before the user has keys, leaves
  /// the next call free to try again. A disposed repository does nothing.
  Future<void> initialize() {
    if (_isInitialized || _isDisposed) return Future<void>.value();
    final initializing = _initializing;
    if (initializing != null) return initializing;
    // Missing keys have not started a run that a ready caller can join.
    if (!_nostrClient.hasKeys) {
      Log.debug(
        'FollowRepository.initialize() skipped '
        '- no keys yet',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return Future<void>.value();
    }
    return _initializing = _initialize().whenComplete(
      () => _initializing = null,
    );
  }

  Future<void> _initialize() async {
    try {
      await _restorePersistedMyFollowers();

      // 1. Load from local storage first for immediate UI display
      await _hydrateLocalFollowing(_nostrClient.publicKey);

      // 2. Load from PersonalEventCache if available
      await _loadFromPersonalEventCache();
      // A returning account skips REST, so this guards the relay step too.
      if (_isDisposed) return;

      // 3. If still empty, try REST API (funnelcake) for fast bootstrap
      if (_followingPubkeys.isEmpty &&
          (_funnelcakeApiClient?.isAvailable ?? false)) {
        await _loadFromRestApi();
        if (_isDisposed) return;
      }

      // 4. Always query relays for the authoritative kind 3 event, even when
      // a derived source already answered. LocalStorage, PersonalEventCache
      // and the REST index are all derived from this event and can lag or
      // truncate; because the next follow rebuilds and republishes the whole
      // list, accepting an incomplete one destroys every follow it is
      // missing (#6109).
      if (_nostrClient.hasKeys) {
        await _loadFromRelay();
        if (_isDisposed) return;
      }

      // 5. Subscribe to contact list for real-time sync and cross-device
      // updates (fires on future changes, not initial load)
      if (_nostrClient.hasKeys) {
        _subscribeToContactList();
      }

      _isInitialized = true;
      if (!_initializedCompleter.isCompleted) {
        _initializedCompleter.complete();
      }

      // Guarantee at least one post-seed emission for "no follows" users.
      // When the user follows nobody, _emitFollowingList() never fires
      // because the list stays [] which equals the previous value.
      // With null seed, this force-emit of [] will always be distinct.
      if (_followingPubkeys.isEmpty && !_followingSubject.isClosed) {
        _followingSubject.add(const []);
      }

      // Whatever the load settled is only readable from here on: a listener
      // that checks [isInitialized] ignores every earlier event.
      _notifySettled();
      // Neither startup lookup tells a relay that answered "none" from one
      // that timed out. A conclusive read does, and settles an account that
      // has never published a contact list. Nothing waits for it: its answer
      // arrives on [settledChanges].
      if (!_followingConfirmedByRelay && _nostrClient.hasKeys) {
        _startMissingContactListProbe(_nostrClient.publicKey);
      }

      // A withheld follow/unfollow persisted across a restart will not wait
      // for a foreground or reconnect edge when the session is already online.
      if (_contactListBroadcastPending &&
          _nostrClient.hasKeys &&
          (_isOnline?.call() ?? true)) {
        unawaited(retryPendingContactListBroadcast());
      }
    } catch (e) {
      Log.error(
        'FollowRepository initialization error: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Follow a user.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if [pubkey] is not a 32-byte hex pubkey.
  /// * [Exception] if the user is not authenticated, or if the signed-in
  ///   account changed while the publish waited for an earlier one.
  /// * Anything the Kind 3 publish or the local-storage write threw, after
  ///   rolling the optimistic update back. Not when the relays already hold
  ///   a contact list that follows [pubkey]: the follow stands, and the call
  ///   completes.
  Future<void> follow(String pubkey) async {
    await followWithResult(pubkey);
  }

  /// Follows an account and reports whether its contact list was published.
  ///
  /// Preserves the optimistic local update and errors of [follow]. A queued
  /// result includes offline sync and a publish withheld until a safe relay read.
  /// The result is unchanged when an unfollow undid the follow before its
  /// contact list was published, and when the publish failed but the relays
  /// already held a contact list following the account.
  Future<FollowOutcome> followWithResult(String pubkey) async {
    if (!_nostrClient.hasKeys) {
      Log.error(
        'Cannot follow - user not authenticated',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      throw Exception('User not authenticated');
    }

    // Guard: keep invalid keys out of the list rather than letting them fail
    // the Kind 3 publish later, which would block every subsequent follow.
    if (!keyIsValid(pubkey)) {
      Log.error(
        'Cannot follow - invalid pubkey: ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      throw ArgumentError.value(pubkey, 'pubkey', 'Invalid key');
    }

    // Guard: Prevent following self
    if (pubkey == _nostrClient.publicKey) {
      Log.warning(
        'Attempted to follow self - ignoring',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return FollowOutcome.unchanged;
    }

    if (_followingPubkeys.contains(pubkey)) {
      Log.debug(
        'Already following user: ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return FollowOutcome.unchanged;
    }

    Log.debug(
      'Following user: ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    // Following again an account whose unfollow is still queued: that
    // unfollow no longer says what the user wants.
    if (_queuedOfflineUnfollows.remove(pubkey)) {
      _supersededOfflineUnfollows.add(pubkey);
    }
    _withheldUnfollows.remove(pubkey);

    final edit = (token: Object(), isFollow: true);
    _pendingFollowEdits[pubkey] = edit;
    try {
      // 1. Update in-memory cache immediately
      _emitLocalFollowEdit(pubkey);
      _followingPubkeys = [..._followingPubkeys, pubkey];
      _emitFollowingList();
      await _invalidateMyFollowingCache();

      // Check if offline and queue if needed
      if (_isOnline != null && !_isOnline() && _queueOfflineAction != null) {
        await _queueOfflineEdit(pubkey, isFollow: true);

        // Save to local storage for persistence
        await _saveToLocalStorage();

        Log.info(
          'Queued follow action for offline sync: '
          '${pubkeyForLogs(pubkey)}',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        return FollowOutcome.queued;
      }

      try {
        // 2. Broadcast to network
        final published = await _broadcastContactList();

        if (!published && _followingPubkeys.contains(pubkey)) {
          _withheldFollows.add(pubkey);
        }

        // 3. Save to local storage
        await _saveToLocalStorage();

        Log.info(
          'Follow ${published ? 'published' : 'pending broadcast'}: '
          '${pubkeyForLogs(pubkey)}',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        if (!published) return FollowOutcome.queued;
        // An unfollow sent meanwhile can undo the follow before its list is
        // built; then nothing about this account reached the relay.
        return _followingPubkeys.contains(pubkey)
            ? FollowOutcome.published
            : FollowOutcome.unchanged;
      } catch (e) {
        // Roll back this follow only. Restoring a whole pre-follow snapshot
        // would also throw away a newer contact list the pre-publish read
        // adopted, putting the stale list back (#8266).
        final isLatestEdit = identical(
          _pendingFollowEdits[pubkey]?.token,
          edit.token,
        );
        // A contact list the pre-publish read adopted may already follow
        // this account, from another device. Then nothing of this follow is
        // left to undo, taking the account out would turn into an unfollow
        // the user never made, and what the user asked for holds: the
        // failed publish is no failure to report.
        final heldByRelays = _adoptedFollows.contains(pubkey);
        if (isLatestEdit && !heldByRelays) {
          _followingPubkeys = _followingPubkeys
              .where((p) => p != pubkey)
              .toList();
          _emitFollowingList();
          if (!_rolledBackFollowController.isClosed) {
            _rolledBackFollowController.add(pubkey);
          }
        }

        Log.error(
          'Error following user: $e',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        if (isLatestEdit && heldByRelays) return FollowOutcome.unchanged;
        rethrow;
      }
    } finally {
      if (identical(_pendingFollowEdits[pubkey]?.token, edit.token)) {
        _pendingFollowEdits.remove(pubkey);
        _notifySettled();
      }
    }
  }

  /// Execute a follow action directly (for use by sync service).
  ///
  /// This method bypasses offline queuing and directly broadcasts to relays.
  /// Used by PendingActionService to execute queued actions.
  Future<void> executeFollowAction(String pubkey) async {
    if (!_nostrClient.hasKeys) {
      throw Exception('User not authenticated');
    }

    // Ensure pubkey is in the list (it should be from optimistic update)
    if (!_followingPubkeys.contains(pubkey)) {
      _followingPubkeys = [..._followingPubkeys, pubkey];
      _emitFollowingList();
    }
    _withheldUnfollows.remove(pubkey);
    final published = await _broadcastOfflineEdit(pubkey, isFollow: true);

    if (!published && _followingPubkeys.contains(pubkey)) {
      _withheldFollows.add(pubkey);
    }

    // Save to local storage
    await _saveToLocalStorage();

    if (_queuedOfflineEdits.remove(pubkey)) _notifySettled();

    Log.info(
      'Executed follow action for: ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );
  }

  /// Unfollow a user
  Future<void> unfollow(String pubkey) async {
    if (!_nostrClient.hasKeys) {
      Log.error(
        'Cannot unfollow - user not authenticated',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      throw Exception('User not authenticated');
    }

    // Guard: Prevent unfollowing self
    if (pubkey == _nostrClient.publicKey) {
      Log.warning(
        'Attempted to unfollow self - ignoring',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return;
    }

    final wasFollowingLocally = _followingPubkeys.contains(pubkey);
    final unfollowAlreadyInFlight =
        _pendingFollowEdits[pubkey]?.isFollow == false;
    // The cache-free own-list refresh can confirm membership before the
    // subscription delivers a contact list. Prefer that current snapshot.
    final confirmedFollows =
        confirmedFollowingSnapshot?.pubkeys.contains(pubkey) ??
        _confirmedContactList?.pubkeys.contains(pubkey) ??
        false;
    final relayStillFollows =
        !unfollowAlreadyInFlight &&
        (confirmedFollows || _withheldUnfollows.contains(pubkey));
    if (!wasFollowingLocally && !relayStillFollows) {
      Log.debug(
        'Not following user: ${pubkeyForLogs(pubkey)}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return;
    }
    if (!wasFollowingLocally &&
        _queuedOfflineUnfollows.contains(pubkey) &&
        _isOnline != null &&
        !_isOnline()) {
      return;
    }

    Log.debug(
      'Unfollowing user: ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    _withheldFollows.remove(pubkey);
    final wasWithheld = _withheldUnfollows.remove(pubkey);
    final edit = (token: Object(), isFollow: false);
    _pendingFollowEdits[pubkey] = edit;
    try {
      // 1. Update in-memory cache immediately
      if (wasFollowingLocally) {
        _emitLocalFollowEdit(pubkey);
        _followingPubkeys = _followingPubkeys
            .where((p) => p != pubkey)
            .toList();
        _emitFollowingList();
      }
      await _invalidateMyFollowingCache();

      // Check if offline and queue if needed
      if (_isOnline != null && !_isOnline() && _queueOfflineAction != null) {
        await _queueOfflineEdit(pubkey, isFollow: false);

        // Save to local storage for persistence
        await _saveToLocalStorage();

        // Not confirmed yet: [executeUnfollowAction] reports it once the
        // queue has published it. Consumers act on a confirmed unfollow in
        // ways that cannot be undone.

        Log.info(
          'Queued unfollow action for offline sync: '
          '${pubkeyForLogs(pubkey)}',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        return;
      }

      try {
        // 2. Broadcast to network
        final published = await _broadcastContactList();

        // Track withheld unfollows before persisting so LocalStorage captures
        // the pending removal across restarts.
        if (!published && !_followingPubkeys.contains(pubkey)) {
          _withheldUnfollows.add(pubkey);
        }

        // 3. Save to local storage
        await _saveToLocalStorage();

        // Confirmed only once a relay has the list without the account: a
        // withheld broadcast has reached none, and consumers act on a
        // confirmed unfollow in ways that cannot be undone. The broadcast
        // that publishes a withheld one confirms it then.
        if (published && !_followingPubkeys.contains(pubkey)) {
          _emitConfirmedUnfollow(pubkey);
        }

        Log.info(
          'Unfollow ${published ? 'published' : 'pending broadcast'}: '
          '${pubkeyForLogs(pubkey)}',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      } catch (e) {
        // Roll back this unfollow only, for the same reason as [follow].
        if (wasFollowingLocally &&
            identical(_pendingFollowEdits[pubkey]?.token, edit.token)) {
          if (!_followingPubkeys.contains(pubkey)) {
            _followingPubkeys = [..._followingPubkeys, pubkey];
          }
          _emitFollowingList();
        } else if (wasWithheld && !_followingPubkeys.contains(pubkey)) {
          _withheldUnfollows.add(pubkey);
        }

        Log.error(
          'Error unfollowing user: $e',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        rethrow;
      }
    } finally {
      if (identical(_pendingFollowEdits[pubkey]?.token, edit.token)) {
        _pendingFollowEdits.remove(pubkey);
        _notifySettled();
      }
    }
  }

  /// Execute an unfollow action directly (for use by sync service).
  ///
  /// This method bypasses offline queuing and directly broadcasts to relays.
  /// Used by PendingActionService to execute queued actions.
  Future<void> executeUnfollowAction(String pubkey) async {
    if (!_nostrClient.hasKeys) {
      throw Exception('User not authenticated');
    }

    // Ensure pubkey is removed from the list (it should be from optimistic update)
    if (_followingPubkeys.contains(pubkey)) {
      _followingPubkeys = _followingPubkeys.where((p) => p != pubkey).toList();
      _emitFollowingList();
    }
    _withheldFollows.remove(pubkey);
    _queuedOfflineUnfollows.remove(pubkey);
    final superseded = _supersededOfflineUnfollows.remove(pubkey);
    final published = await _broadcastOfflineEdit(pubkey, isFollow: false);

    if (!published && !superseded && !_followingPubkeys.contains(pubkey)) {
      _withheldUnfollows.add(pubkey);
    }

    // Save to local storage
    await _saveToLocalStorage();

    // Confirmed only now that a relay has the list without the account. A
    // withheld broadcast has reached no relay, and an unfollow the user
    // followed over is not what they want any more: its follow comes next.
    if (published && !superseded && !_followingPubkeys.contains(pubkey)) {
      _emitConfirmedUnfollow(pubkey);
    }
    if (_queuedOfflineEdits.remove(pubkey)) _notifySettled();

    Log.info(
      'Executed unfollow action for: ${pubkeyForLogs(pubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );
  }

  // On restart the cached list can already include the queued edit, so a
  // diff against that list alone cannot preserve it over a newer kind 3.
  // Track it through the read just like a direct follow or unfollow.
  Future<bool> _broadcastOfflineEdit(
    String pubkey, {
    required bool isFollow,
  }) async {
    final token = Object();
    _pendingFollowEdits[pubkey] = (token: token, isFollow: isFollow);
    try {
      await _invalidateMyFollowingCache();
      return await _broadcastContactList();
    } finally {
      if (identical(_pendingFollowEdits[pubkey]?.token, token)) {
        _pendingFollowEdits.remove(pubkey);
        _notifySettled();
      }
    }
  }

  /// Shares local hydration between startup and a display refresh.
  Future<void> _hydrateLocalFollowing(String owner) {
    final existing = _localFollowingLoad;
    if (existing != null && existing.owner == owner) return existing.load;
    final load = _loadFromLocalStorage(owner);
    _localFollowingLoad = (owner: owner, load: load);
    return load;
  }

  /// Load following list from local storage (SharedPreferences).
  ///
  /// Reads both schema versions: a bare JSON array is the pre-#8266 v1 record
  /// and yields no timestamp, so it seeds the list but loses to the first
  /// source that can name one.
  Future<void> _loadFromLocalStorage(String owner) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_isDisposed || owner.isEmpty || _nostrClient.publicKey != owner) {
        return;
      }

      final cached = prefs.getString(
        FollowingCacheRecord.storageKey(owner),
      );
      if (cached == null) return;

      final record = FollowingCacheRecord.decode(cached);
      final cachedPubkeys = record.pubkeys;
      final sanitizedPubkeys = _sanitizePubkeys(
        cachedPubkeys,
        source: 'LocalStorage',
      );
      final source = record.needsMigration
          ? 'LocalStorage (legacy)'
          : 'LocalStorage';

      var droppedPendingEntries = false;
      if (record.broadcastPending) {
        final sanitizedSet = sanitizedPubkeys.toSet();
        final pendingAdded = _sanitizePubkeys(
          record.pendingAdded,
          source: 'LocalStorage pending_added',
        ).where(sanitizedSet.contains).toList();
        final pendingRemoved = _sanitizePubkeys(
          record.pendingRemoved,
          source: 'LocalStorage pending_removed',
        ).where((p) => !sanitizedSet.contains(p)).toSet();
        droppedPendingEntries =
            pendingAdded.length != record.pendingAdded.length ||
            pendingRemoved.length != record.pendingRemoved.length;
        final pendingAddedSet = pendingAdded.toSet();
        final basePubkeys = [
          ...sanitizedPubkeys.where((p) => !pendingAddedSet.contains(p)),
          ...pendingRemoved,
        ];
        final adopted = _adoptContactList(
          basePubkeys,
          createdAt: record.createdAt,
          eventId: record.eventId,
          source: source,
          pending: (added: pendingAdded, removed: pendingRemoved),
        );
        if (adopted) {
          _contactListBroadcastPending = true;
          _withheldFollows.addAll(
            pendingAdded.where(_followingPubkeys.contains),
          );
          _withheldUnfollows.addAll(
            pendingRemoved.where((p) => !_followingPubkeys.contains(p)),
          );
        }
      } else {
        _adoptContactList(
          sanitizedPubkeys,
          createdAt: record.createdAt,
          eventId: record.eventId,
          source: source,
        );
      }

      // Rewrite when entries were dropped, and to migrate a v1 record onto the
      // versioned envelope so the next launch can order it.
      if (record.needsMigration ||
          sanitizedPubkeys.length != cachedPubkeys.length ||
          droppedPendingEntries) {
        await _saveToLocalStorage(expectedOwner: owner);
      }
    } catch (e) {
      Log.error(
        'Failed to load following list from cache: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Load from PersonalEventCache (Kind 3 events)
  Future<void> _loadFromPersonalEventCache() async {
    if (_isCacheInitialized?.call() != true) {
      return;
    }

    try {
      final cachedContactLists = _getCachedEventsByKind!(EventKind.contactList);
      if (cachedContactLists.isEmpty) return;

      // PersonalEventCache orders by `created_at` alone, so two kind 3s
      // written in the same second come back in an arbitrary order. Apply
      // NIP-01's full rule here rather than trusting `.first`.
      final latestContactList = cachedContactLists
          .where((event) => event.kind == EventKind.contactList)
          .fold<Event?>(null, _pickBestContactList);
      if (latestContactList == null) return;

      _rememberContactListEvent(latestContactList);
      _adoptContactList(
        _followsOf(latestContactList, source: 'PersonalEventCache'),
        createdAt: latestContactList.createdAt,
        eventId: latestContactList.id,
        source: 'PersonalEventCache',
        pending: _pendingLocalChange(),
      );
    } catch (e) {
      Log.error(
        'Failed to load from PersonalEventCache: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Upper bound on REST bootstrap paging, mirroring the ceiling the old
  /// single `limit: 5000` request implied.
  static const _restFollowingMaxPubkeys = 5000;

  /// Load following list from REST API (funnelcake) for fast bootstrap.
  ///
  /// Called only when local cache and PersonalEventCache are both empty
  /// (e.g., first login or after identity change cleanup). This provides
  /// the following list before the WebSocket subscription can deliver it.
  ///
  /// The result is a fast first paint, never the last word: it comes from a
  /// derived index that lags, so [initialize] always follows it with the
  /// authoritative Kind 3 from the relay.
  Future<void> _loadFromRestApi() async {
    try {
      final currentUserPubkey = _nostrClient.publicKey;
      if (currentUserPubkey.isEmpty) return;
      if (_funnelcakeApiClient == null || !_funnelcakeApiClient.isAvailable) {
        return;
      }

      Log.info(
        'Loading following list from REST API '
        '(cache was empty)',
        name: 'FollowRepository',
        category: LogCategory.system,
      );

      // The server clamps `limit` to 100 however much we ask for, so page on
      // `offset` instead of requesting one large batch. Asking for 5000 and
      // silently receiving 100 is what let a truncated list become the base
      // for the next publish (#6109).
      final collected = <String>[];
      while (!_isDisposed && collected.length < _restFollowingMaxPubkeys) {
        final page = await _funnelcakeApiClient.getFollowing(
          pubkey: currentUserPubkey,
          offset: collected.length,
        );

        if (page.pubkeys.isEmpty) break;
        collected.addAll(page.pubkeys);

        if (!page.hasMore && collected.length >= page.total) break;
      }
      if (_isDisposed) return;

      final pubkeys = _sanitizePubkeys(collected, source: 'REST API');

      if (pubkeys.isNotEmpty) {
        // The REST index is derived from the kind 3 and carries no
        // `created_at` of its own, so it seeds an empty state and loses to
        // any real event (#8266).
        if (_adoptContactList(pubkeys, createdAt: null, source: 'REST API')) {
          // Persist to SharedPreferences so redirect logic can use it
          await _saveToLocalStorage();
        }
      } else {
        Log.debug(
          'REST API returned empty following list',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      }
    } catch (e) {
      // Disposal closes the API client under a call still in flight, so the
      // failure is expected and nothing will rely on the relay afterwards.
      if (_isDisposed) {
        Log.debug(
          'REST following load ended by dispose: $e',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
        return;
      }
      Log.warning(
        'Failed to load following from REST API '
        '(will rely on relay): $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Save following list to local storage
  Future<void> _saveToLocalStorage({
    String? expectedOwner,
    List<String>? pubkeys,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserPubkey = _nostrClient.publicKey;
      if (expectedOwner != null &&
          (_isDisposed ||
              !_nostrClient.hasKeys ||
              currentUserPubkey != expectedOwner)) {
        return;
      }

      if (currentUserPubkey.isNotEmpty) {
        final provenance = _followingProvenance;
        final pending = _contactListBroadcastPending
            ? _pendingLocalChange()
            : null;
        final listToSave = pubkeys ?? _followingPubkeys;
        await prefs.setString(
          FollowingCacheRecord.storageKey(currentUserPubkey),
          FollowingCacheRecord(
            pubkeys: listToSave,
            createdAt: provenance?.createdAt,
            eventId: provenance?.id,
            broadcastPending: _contactListBroadcastPending,
            pendingAdded: pending?.added ?? const [],
            pendingRemoved: pending?.removed.toList() ?? const [],
          ).encode(),
        );

        Log.debug(
          'Saved following list to cache: '
          '${listToSave.length} users '
          '(created_at ${provenance?.createdAt ?? 'unknown'})',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      }
      // coverage:ignore-start
    } catch (e) {
      Log.error(
        'Failed to save following list to cache: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
    // coverage:ignore-end
  }

  /// Query relays for the user's kind 3 contact list.
  ///
  /// Uses [_queryContactList] to do a one-shot query with proper EOSE
  /// handling.
  /// Called on every authenticated initialization so the relay's
  /// authoritative event can supersede stale derived caches.
  Future<void> _loadFromRelay() async {
    try {
      final currentUserPubkey = _nostrClient.publicKey;
      if (currentUserPubkey.isEmpty) return;

      Log.info(
        'Querying relay for authoritative kind 3 contact list',
        name: 'FollowRepository',
        category: LogCategory.system,
      );

      // Query connected relays and indexer relays in parallel.
      // Connected relays may not have the contact list yet (relay discovery
      // runs in background and may not have completed), so also query indexer
      // relays directly as a fallback.
      final results = await Future.wait([
        _loadContactListFromConnectedRelays(currentUserPubkey),
        _loadContactListFromIndexer(currentUserPubkey),
      ]);
      // An indexer socket outlives the client's dispose and can still answer.
      if (_isDisposed) return;

      // Use whichever returned a result, newest first (NIP-01).
      final connectedResult = results[0];
      final indexerResult = results[1];

      final event = _pickBestContactList(connectedResult, indexerResult);

      if (event != null) {
        _processContactListEvent(event);

        Log.info(
          'Loaded following from relay kind 3: '
          '${_followingPubkeys.length} users',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      } else {
        Log.debug(
          'No kind 3 contact list found on relay '
          '(user may genuinely follow nobody)',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      }
      // coverage:ignore-start
    } catch (e) {
      Log.warning(
        'Failed to load following from relay: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
    // coverage:ignore-end
  }

  /// Whether [result] is the relays' own, finished answer: every relay that
  /// took part settled, at least one network relay answered, no readable
  /// relay was left unasked, and none may have capped its answer. A cache
  /// relay counts as taking part, so a finished read alone can be the cache
  /// answering by itself.
  static bool _isConclusiveNetworkAnswer(QueryResult result) =>
      result.isComplete &&
      result.answeredNetworkRelayCount > 0 &&
      result.unsentNetworkRelayCount == 0 &&
      !result.hasCapEvidence;

  // The probe in flight, so that reads which each want one share it.
  Future<void>? _missingContactListProbe;

  /// Starts [_probeForMissingContactList] unless a relay already confirmed
  /// the list or answered that there is none, or a probe is running. Never
  /// awaited: the answer arrives on [settledChanges].
  void _startMissingContactListProbe(String pubkey) {
    if (_followingConfirmedByRelay ||
        _followingAnsweredEmpty ||
        _missingContactListProbe != null) {
      return;
    }
    final probe = _probeForMissingContactList(pubkey);
    _missingContactListProbe = probe;
    unawaited(probe.whenComplete(() => _missingContactListProbe = null));
  }

  /// Asks the relays, conclusively, whether [pubkey] has a kind 3, and
  /// records a settled "none" ([isFollowingSettledByRelay]). Adopts nothing:
  /// an event it finds also reaches the contact-list subscription, which
  /// decides whether it is newer. Never throws.
  Future<void> _probeForMissingContactList(String pubkey) async {
    try {
      // A cached event, or a cache relay answering alone, proves nothing
      // about what the relays hold.
      final result = await _nostrClient.readEvents(
        [
          Filter(authors: [pubkey], kinds: const [EventKind.contactList]),
        ],
        useCache: false,
        requireAllRelaysSettled: true,
        timeout: _contactListReadTimeout,
      );
      if (_isDisposed || _nostrClient.publicKey != pubkey) return;
      final found = result.events.any(
        (event) =>
            event.pubkey == pubkey && event.kind == EventKind.contactList,
      );
      if (found || !_isConclusiveNetworkAnswer(result)) return;
      _markAnsweredEmpty();
    } on Object catch (e) {
      // Inconclusive, like a timeout: the next refresh asks again.
      Log.warning(
        'Could not ask the relays whether a contact list exists: '
        '${e.runtimeType}',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }
  }

  void _markAnsweredEmpty() {
    if (_followingAnsweredEmpty) return;
    _followingAnsweredEmpty = true;
    _notifySettled();
  }

  /// Query connected relays for kind 3 contact list.
  Future<Event?> _loadContactListFromConnectedRelays(String pubkey) async {
    try {
      final eventStream = _nostrClient.subscribe([
        Filter(
          authors: [pubkey],
          kinds: const [EventKind.contactList],
          limit: 1,
        ),
      ]);

      final event = await _queryContactList(
        eventStream: eventStream,
        pubkey: pubkey,
        fallbackTimeoutSeconds: 5,
      );
      return event;
    } catch (e) {
      Log.warning(
        'Connected relay contact list query '
        'failed: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Query indexer relays directly for the user's kind 3 contact list.
  ///
  /// Connected relays may not be ready yet (relay discovery runs in
  /// background), so this provides a reliable fallback via direct WebSocket.
  Future<Event?> _loadContactListFromIndexer(String pubkey) async {
    for (final indexerUrl in _indexerRelayUrls) {
      try {
        final event = await _queryIndexerForContactList(indexerUrl, pubkey);
        if (event != null) {
          Log.info(
            'Got contact list from indexer '
            '$indexerUrl',
            name: 'FollowRepository',
            category: LogCategory.system,
          );
          return event;
        }
      } catch (e) {
        Log.warning(
          'Indexer $indexerUrl contact list query '
          'failed: $e',
          name: 'FollowRepository',
          category: LogCategory.system,
        );
      }
    }
    return null;
  }

  /// Query a single indexer relay for kind 3 via direct WebSocket.
  Future<Event?> _queryIndexerForContactList(
    String indexerUrl,
    String pubkey,
  ) async {
    final deadline = DateTime.now().add(_indexerOperationTimeout);
    final relayStatus = RelayStatus(indexerUrl);
    final relay = _relayFactory(indexerUrl, relayStatus);
    final completer = Completer<Event?>();
    final subscriptionId = StringUtil.rndSecureNameStr(16);
    Event? bestEvent;

    relay.onMessage = (relay, jsonMsg) async {
      if (jsonMsg.isEmpty) return;

      final messageType = jsonMsg[0] as String;

      if (messageType == 'EVENT' && jsonMsg.length >= 3) {
        try {
          final event = Event.fromJson(jsonMsg[2] as Map<String, dynamic>);
          if (event.pubkey != pubkey ||
              event.kind != EventKind.contactList ||
              !event.isValid ||
              !event.isSigned) {
            return;
          }
          bestEvent = _pickBestContactList(bestEvent, event);
        } catch (e) {
          Log.warning(
            'Failed to parse kind 3 event from '
            '$indexerUrl: $e',
            name: 'FollowRepository',
            category: LogCategory.system,
          );
        }
      } else if (messageType == 'EOSE') {
        if (!completer.isCompleted) {
          completer.complete(bestEvent);
        }
      } else if (messageType == 'CLOSED') {
        // The indexer refused or ended the request; no EOSE follows, so stop
        // waiting with what arrived rather than running into the timeout.
        if (!completer.isCompleted) {
          completer.complete(bestEvent);
        }
      }
    };

    try {
      final filter = <String, dynamic>{
        'kinds': <int>[EventKind.contactList],
        'authors': <String>[pubkey],
        'limit': 1,
      };
      relay.pendingMessages.add(<dynamic>['REQ', subscriptionId, filter]);

      final connected = await _awaitIndexerOperation<bool>(
        relay.connect(),
        deadline,
        onTimeout: () => false,
      );
      if (!connected) return null;

      final result = await _awaitIndexerOperation<Event?>(
        completer.future,
        deadline,
        cap: const Duration(seconds: 5),
        onTimeout: () => bestEvent,
      );

      await _awaitIndexerOperation<bool>(
        relay.send(<dynamic>['CLOSE', subscriptionId]),
        deadline,
        onTimeout: () => false,
      );
      return result;
    } catch (e) {
      Log.warning(
        'Error querying $indexerUrl for '
        'contact list: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return bestEvent;
    } finally {
      await _disconnectIndexer(relay, indexerUrl, deadline);
    }
  }

  /// Pick the authoritative contact list of two, per NIP-01's rule for
  /// replaceable events: newest `created_at`, lowest event id on a tie.
  Event? _pickBestContactList(Event? a, Event? b) {
    if (a == null) return b;
    if (b == null) return a;
    return _isNewer(b.createdAt, b.id, (createdAt: a.createdAt, id: a.id))
        ? b
        : a;
  }

  /// Subscribe to contact list for real-time sync and cross-device updates.
  ///
  /// Creates a long-running subscription to the current user's Kind 3 events.
  /// When a newer contact list arrives (from another device or this one),
  /// updates the local list.
  void _subscribeToContactList() {
    final currentUserPubkey = _nostrClient.publicKey;
    if (currentUserPubkey.isEmpty) return;

    Log.debug(
      'Subscribing to contact list for: '
      '${pubkeyForLogs(currentUserPubkey)}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );

    // Use a deterministic subscription ID so we can unsubscribe later
    final subscriptionId = _contactListSubscriptionId = scopedSubscriptionId(
      'follow_repo_contact_list',
      currentUserPubkey,
    );

    // A pending reopen of an earlier subscription would outlive dispose.
    unawaited(_contactListSubscription?.cancel());
    _contactListSubscription = RefusalRetryingSubscription(
      open: () => _nostrClient.subscribe([
        Filter(
          authors: [currentUserPubkey],
          kinds: const [EventKind.contactList],
          limit: 1,
        ),
      ], subscriptionId: subscriptionId),
      onEvent: (event) {
        // Only process Kind 3 events from the current user
        if (event.kind == EventKind.contactList &&
            event.pubkey == currentUserPubkey) {
          _processContactListEvent(event);
        }
      },
      onRefused: (reasonCategory, retryIn) => Log.warning(
        'Every relay refused the live contact list subscription '
        '(reason=$reasonCategory); retrying in ${retryIn.inSeconds}s',
        name: 'FollowRepository',
        category: LogCategory.system,
      ),
      onError: (error) => Log.warning(
        'Live contact list subscription ended: $error',
        name: 'FollowRepository',
        category: LogCategory.system,
      ),
    )..start();
  }

  /// Republish the contact list without changing who is followed.
  ///
  /// Blocking never runs through follow/unfollow, and nothing republishes
  /// kind 3 on a schedule, so a block that contradicts the follow list would
  /// otherwise sit on relays until the user's next unrelated follow — which
  /// may never come. The app layer calls this to settle that contradiction
  /// (#6903); the omission itself happens in [_publishableFollows].
  ///
  /// Throws if the user is not authenticated.
  Future<void> republishContactList() async {
    if (!_nostrClient.hasKeys) {
      throw Exception('User not authenticated');
    }
    final owner = _nostrClient.publicKey;
    final published = await _broadcastContactList();
    if (published && !_isDisposed) {
      final confirmed = _confirmedContactList;
      final matched = confirmed?.id == _followingProvenance?.id;
      await _saveToLocalStorage(
        expectedOwner: owner,
        pubkeys: matched ? confirmed?.pubkeys.toList() : null,
      );
    }
  }

  /// The follows to publish: [_followingPubkeys] minus the accounts the
  /// signing user has blocked.
  ///
  /// Blocking hides an account throughout the app, but leaving it in the
  /// published kind 3 tells every other client — and Divine's own public,
  /// unauthenticated follower APIs — that the user still follows them
  /// (#6903).
  ///
  /// The local list is deliberately **not** mutated here, so a block never
  /// costs the follow synchronously and unblocking re-includes it on the
  /// next publish.
  ///
  /// That is a publish-boundary property, not a durable one. The filtered
  /// event is what relays hold from then on, so the next [initialize] reads
  /// it back and [_processContactListEvent] replaces the local list with it
  /// — the newest event is adopted wholesale, so the filtered list stands.
  /// In practice the follow survives locally for the rest of the session
  /// that blocked, and is gone after the next launch. Whether it should be
  /// restorable at all is open with T&S (#6903).
  List<String> _publishableFollows() {
    final blocked = _blockedPubkeys?.call(_nostrClient.publicKey);
    if (blocked == null || blocked.isEmpty) return _followingPubkeys;

    final publishable = _followingPubkeys
        .where((pubkey) => !blocked.contains(pubkey))
        .toList();

    final omittedCount = _followingPubkeys.length - publishable.length;
    if (omittedCount > 0) {
      Log.info(
        'Omitting $omittedCount blocked pubkey(s) from the published '
        'contact list',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
    }

    return publishable;
  }

  /// How long the pre-broadcast read waits for every relay to settle.
  ///
  /// Deliberately shorter than the 5s default: an expiry reports `timedOut`,
  /// which withholds the broadcast, so erring short errs toward not
  /// overwriting. It also bounds what a follow tap costs.
  static const _contactListReadTimeout = Duration(seconds: 3);

  /// Establishes whether the current direct-follow list is safe for a feed read.
  ///
  /// A settled empty relay answer permits an account without a kind 3 to use
  /// badge subscriptions. It does not confirm an unfollow or change
  /// [isFollowingConfirmedByRelay]. Inconclusive reads remain retryable.
  Future<bool> refreshFollowingForFeed() =>
      _refreshCurrentUserContactList(forFeed: true);

  /// Re-read our own kind 3 and report whether the answer was conclusive.
  ///
  /// Returns `false` when no relay settled the query — a timeout, or a
  /// fan-out no relay took. That is not the same as "this account follows
  /// nobody", and the difference decides whether it is safe to replace the
  /// event: kind 3 is replaceable, so a broadcast built on an unread answer
  /// deletes whatever only the unread event held. A *settled* answer of zero
  /// events is conclusive and returns `true`, so a first-ever follow still
  /// publishes.
  ///
  /// [NostrClient.queryEvents] cannot express this — it drops `timedOut` and
  /// `noRelays` — which is why the detailed form is used, with
  /// `requireAllRelaysSettled` so a relay abandoned by the settle window
  /// arrives as a timeout rather than as an empty answer.
  Future<bool> _refreshCurrentUserContactList({
    bool forOwnFollowing = false,
    bool forFeed = false,
  }) async {
    final pubkey = _nostrClient.publicKey;
    bool isCurrentOwner() =>
        !_isDisposed &&
        _nostrClient.hasKeys &&
        _nostrClient.publicKey == pubkey;
    if (pubkey.isEmpty || !isCurrentOwner()) return false;

    final filters = [
      Filter(authors: [pubkey], kinds: const [EventKind.contactList]),
    ];
    final List<Event> events;
    final bool conclusive;
    if (forOwnFollowing) {
      // A cached event cannot confirm a relay-backed removal.
      final result = await _nostrClient.readEvents(
        filters,
        useCache: false,
        requireAllRelaysSettled: true,
        timeout: _contactListReadTimeout,
      );
      if (!isCurrentOwner()) return false;
      // Opening the profile list can trigger cleanup only from a settled read.
      conclusive = _isConclusiveNetworkAnswer(result);
      if (!conclusive) {
        if (result.events.isEmpty) {
          throw Exception(
            'Following list refresh did not get a conclusive answer from '
            'relays (${result.endedBy.name})',
          );
        }
        return false;
      }
      events = result.events;
    } else {
      Future<({List<Event> events, bool timedOut, bool noRelays})> read() =>
          _nostrClient.queryEventsDetailed(
            filters,
            requireAllRelaysSettled: true,
            timeout: _contactListReadTimeout,
          );
      // Only the feed can use the current pool. Keep the separate probe that
      // confirms absence, and the read before a broadcast, on the full list.
      final result = await (forFeed
          ? NostrClient.readForDisplay(read)
          : read());
      if (!isCurrentOwner()) return false;
      events = result.events;
      conclusive = !result.timedOut && !result.noRelays;
    }

    Event? newest;
    for (final event in events) {
      if (event.pubkey != pubkey) continue;
      if (event.kind != EventKind.contactList) continue;
      newest = _pickBestContactList(newest, event);
    }
    if (conclusive && newest == null) {
      if (forOwnFollowing) {
        _markAnsweredEmpty();
      } else {
        // This read cannot tell a cache relay answering alone, or a relay
        // that never took the request, from the relays holding nothing. That
        // is enough to publish a first contact list, not to settle the list
        // as empty: ask conclusively.
        _startMissingContactListProbe(pubkey);
      }
    }

    if (newest != null) {
      _rememberContactListEvent(newest);

      // Adopt what the relay holds as the base to publish from, then put the
      // pending local change back on top. Reading the authoritative event and
      // using it only for `content` is what let a stale hydration republish
      // follows the newest event had already dropped (#8266): the `p` tags
      // come from [_publishableFollows], not from this event.
      final source = forOwnFollowing
          ? 'following refresh'
          : 'contact-list read';
      final remotePubkeys = _followsOf(newest, source: source);
      var adopted = _adoptContactList(
        remotePubkeys,
        createdAt: newest.createdAt,
        eventId: newest.id,
        source: source,
        pending: _pendingLocalChange(),
      );
      if (!adopted &&
          conclusive &&
          forOwnFollowing &&
          _shouldReconcileOrphanedCache(newest, remotePubkeys)) {
        adopted = _adoptContactList(
          remotePubkeys,
          createdAt: newest.createdAt,
          eventId: newest.id,
          source: '$source (reconciled cache)',
          force: true,
        );
      }
      // Only the cache-free read proves a relay still holds this event.
      if (conclusive && forOwnFollowing) _confirmContactList(newest);
      if (adopted && forOwnFollowing) {
        // A later relay subscription may replay this same event and skip it.
        await _saveToLocalStorage(expectedOwner: pubkey);
        if (!isCurrentOwner()) return false;
      }
    }

    return conclusive;
  }

  /// The local follow/unfollow not yet reflected in the adopted base.
  ({List<String> added, Set<String> removed}) _pendingLocalChange() {
    final adopted = _adoptedFollows.toSet();
    final current = _followingPubkeys.toSet();
    final added = <String>[
      for (final pubkey in _followingPubkeys)
        if (!adopted.contains(pubkey)) pubkey,
    ];
    final addedSet = added.toSet();
    for (final pubkey in _withheldFollows) {
      if (current.contains(pubkey) && addedSet.add(pubkey)) {
        added.add(pubkey);
      }
    }
    final removed = <String>{
      for (final pubkey in adopted)
        if (!current.contains(pubkey)) pubkey,
      for (final pubkey in _withheldUnfollows)
        if (!current.contains(pubkey)) pubkey,
    };
    for (final entry in _pendingFollowEdits.entries) {
      if (entry.value.isFollow) {
        if (current.contains(entry.key) && addedSet.add(entry.key)) {
          added.add(entry.key);
        }
      } else {
        if (!current.contains(entry.key)) {
          removed.add(entry.key);
        }
      }
    }
    return (added: added, removed: removed);
  }

  /// Rebroadcast a contact list whose publish was withheld by an inconclusive
  /// read.
  ///
  /// A no-op unless something is pending, so callers can fire it on any "we
  /// might be healthy again" signal. Follows and unfollows rebroadcast the
  /// whole list themselves, so this only matters for a user who followed once
  /// while relays were unhealthy and has not followed since.
  ///
  /// Returns whether the broadcast reached a relay. [_broadcastContactList]
  /// throws when the publish itself fails; this is a background retry with no
  /// caller to surface that to, so it is logged and reported as `false` rather
  /// than propagated. The pending flag stays set, so the next signal retries.
  Future<bool> retryPendingContactListBroadcast() async {
    if (!_contactListBroadcastPending) return false;
    final owner = _nostrClient.publicKey;
    try {
      final published = await _broadcastContactList();
      if (published && !_isDisposed) {
        await _saveToLocalStorage(expectedOwner: owner);
      }
      return !_contactListBroadcastPending;
    } on Object catch (e) {
      Log.warning(
        'Retry of a withheld contact list broadcast failed: $e',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return false;
    }
  }

  Future<void> _queueOfflineEdit(
    String pubkey, {
    required bool isFollow,
  }) async {
    final remainsQueued = await _queueOfflineAction!(
      isFollow: isFollow,
      pubkey: pubkey,
    );
    if (remainsQueued) {
      _queuedOfflineEdits.add(pubkey);
      if (!isFollow) _queuedOfflineUnfollows.add(pubkey);
    } else {
      _queuedOfflineEdits.remove(pubkey);
      _queuedOfflineUnfollows.remove(pubkey);
      _supersededOfflineUnfollows.remove(pubkey);
    }
  }

  /// Broadcast updated contact list to network (Kind 3 event), one at a time.
  ///
  /// Every publish replaces the whole list (NIP-02), so two in flight at once
  /// race to replace each other, and one that fails rolls its own edit back
  /// locally while the other carries it to the relay (#10784). A broadcast
  /// that has to wait publishes nothing when the one ahead of it already
  /// carried its edit, so a later refusal cannot roll back a follow that is on
  /// the relay. It fails when the account changed while it waited.
  Future<bool> _broadcastContactList() async {
    final previous = _contactListBroadcastTail;
    final turn = Completer<void>();
    _contactListBroadcastTail = turn.future;
    try {
      if (previous == null) return await _broadcastContactListNow();

      final owner = _nostrClient.publicKey;
      await previous;
      // Dispose closes the following stream only after it unsubscribes, so
      // the pre-publish read's own check can miss a dispose still under way.
      if (_isDisposed) return false;
      // Failing rather than reporting it withheld keeps the caller from
      // saving this account's list under the new account's storage key.
      if (_nostrClient.publicKey != owner) {
        throw const _AccountChangedWhileQueuedException();
      }
      if (_newestContactListMatchesPublishable()) return true;
      return await _broadcastContactListNow();
    } finally {
      turn.complete();
      if (identical(_contactListBroadcastTail, turn.future)) {
        _contactListBroadcastTail = null;
      }
    }
  }

  /// Whether the newest contact list known to be on a relay already holds
  /// exactly the follows a broadcast would publish now.
  bool _newestContactListMatchesPublishable() {
    final newest = _currentUserContactListEvent;
    if (newest == null || newest.id != _confirmedContactList?.id) {
      return false;
    }
    final published = {
      for (final tag in newest.tags)
        if (tag.length > 1 && tag[0] == 'p') tag[1],
    };
    final publishable = _publishableFollows();
    return publishable.length == published.length &&
        publishable.every(published.contains);
  }

  Future<bool> _broadcastContactListNow() async {
    // Last line of defence: [executeFollowAction] appends without validating,
    // and an invalid pubkey here makes Contact's constructor throw and abort
    // the publish, blocking every follow and unfollow until the entry is gone.
    // Emit so observers do not keep a dropped entry the getter no longer has.
    _followingPubkeys = _sanitizePubkeys(
      _followingPubkeys,
      source: 'in-memory following list',
    );
    _emitFollowingList();

    // Establish what the relay currently holds before replacing it. Without
    // this, a cold start publishes `content: ''` over whatever was there —
    // `_currentUserContactListEvent` is memory-only, and NIP-02 puts the
    // user's relay list in that field (#8265). The follow is already applied
    // locally and persisted, so withholding costs propagation, not the follow.
    if (!await _refreshCurrentUserContactList()) {
      _contactListBroadcastPending = true;
      Log.warning(
        'Withholding contact list broadcast - could not confirm the current '
        'kind 3. Follows stay local until a read succeeds.',
        name: 'FollowRepository',
        category: LogCategory.system,
      );
      return false;
    }

    // The list this publish is built from. An edit made while it is sending is
    // still pending, so it must not become part of the adopted base.
    final base = List<String>.from(_followingPubkeys);
    final publishable = _publishableFollows();
    final contactList = ContactList();
    for (final pubkey in publishable) {
      contactList.add(Contact(publicKey: pubkey));
    }

    // Preserve existing content from previous contact list event if available
    final content = _currentUserContactListEvent?.content ?? '';

    // Send the contact list via NostrClient (creates, signs, and broadcasts)
    final event = await _nostrClient.sendContactList(contactList, content);

    if (event == null) {
      throw Exception('Failed to broadcast contact list');
    }

    // Cache the contact list event
    _cacheUserEvent?.call(event);

    // A newer remote base may have arrived on the subscription while this
    // event was sending. Do not replace its content or adopted list with an
    // older event merely because that send finished later.
    _rememberContactListEvent(event);
    if (_currentUserContactListEvent?.id == event.id) {
      _confirmedContactList = (id: event.id, pubkeys: publishable.toSet());
    }
    final provenance = _followingProvenance;
    if (provenance == null || _isNewer(event.createdAt, event.id, provenance)) {
      _followingProvenance = (createdAt: event.createdAt, id: event.id);
      _adoptedFollows = base;
    }
    _lastPublishedEventId = event.id;
    _contactListBroadcastPending = false;
    _withheldFollows.clear();
    _followingConfirmedByRelay = true;
    // The unfollows an earlier, withheld broadcast left unconfirmed are on a
    // relay now, unless the account was followed again since.
    for (final pubkey in _withheldUnfollows.toList()) {
      _withheldUnfollows.remove(pubkey);
      // An offline replay can also be present in the restored diff.
      // Its executor owns the confirmation, including supersession checks.
      if (!base.contains(pubkey) &&
          _pendingFollowEdits[pubkey]?.isFollow != false) {
        _emitConfirmedUnfollow(pubkey);
      }
    }
    _notifySettled();
    _confirmContactList(event);

    Log.debug(
      'Broadcasted contact list: ${event.id}',
      name: 'FollowRepository',
      category: LogCategory.system,
    );
    return true;
  }

  /// Whether a network kind 3 matching the cached provenance proves that
  /// LocalStorage holds an orphaned divergence (for example a withheld edit
  /// persisted by an older build that did not record `broadcast_pending`, or an
  /// abandoned offline action) with no pending local or offline edits left to
  /// publish it.
  bool _shouldReconcileOrphanedCache(
    Event event,
    List<String> remotePubkeys,
  ) {
    final incumbent = _followingProvenance;
    if (incumbent == null) return false;
    if (incumbent.createdAt != event.createdAt) return false;
    if (incumbent.id != null && incumbent.id != event.id) return false;
    if (_lastPublishedEventId == event.id) return false;
    if (hasPendingContactListChange) return false;
    // Require positive confirmation from the offline action queue that no
    // follow/unfollow action is still waiting to sync. When the queue is not
    // wired or not yet initialized, keep the local list intact.
    if (_hasPendingOfflineFollowActions?.call() != false) return false;

    final blocked =
        _blockedPubkeys?.call(_nostrClient.publicKey) ?? const <String>{};
    final localSet = _followingPubkeys.toSet();
    final remoteSet = remotePubkeys.toSet();
    final relayHasMissingFollow = remoteSet.any(
      (pubkey) => !localSet.contains(pubkey) && !blocked.contains(pubkey),
    );
    final localHasUnpublishedFollow = localSet.any(
      (pubkey) => !remoteSet.contains(pubkey) && !blocked.contains(pubkey),
    );
    return relayHasMissingFollow || localHasUnpublishedFollow;
  }

  /// Process a NIP-02 contact list event (Kind 3).
  ///
  /// Kind 3 is replaceable, so the newest event is the whole truth: whatever
  /// it omits, the user removed. There is deliberately no size check here.
  /// The union-merge that used to guard against a "drastically smaller" remote
  /// list could not tell a buggy client apart from a real cross-device edit —
  /// unfollowing several people and following one produces exactly the
  /// fingerprint it looked for — and it re-broadcast the union, publishing the
  /// resurrected follows back to the relay (#8266).
  void _processContactListEvent(Event event) {
    final settledBefore = isFollowingSettledByRelay;
    // Preserve edits while a publish is in flight or waiting for a retry.
    final pending =
        _pendingFollowEdits.isNotEmpty || _contactListBroadcastPending
        ? _pendingLocalChange()
        : null;
    final pubkeys = _followsOf(
      event,
      source: 'network Kind 3 event ${event.id}',
    );
    var adopted = _adoptContactList(
      pubkeys,
      createdAt: event.createdAt,
      eventId: event.id,
      source: 'network Kind 3 event ${event.id}',
      pending: pending,
    );
    if (!adopted && _shouldReconcileOrphanedCache(event, pubkeys)) {
      adopted = _adoptContactList(
        pubkeys,
        createdAt: event.createdAt,
        eventId: event.id,
        source: 'network Kind 3 event ${event.id} (reconciled cache)',
        force: true,
      );
    }
    _rememberContactListEvent(event);
    if (_currentUserContactListEvent?.id == event.id) {
      _confirmedContactList = (id: event.id, pubkeys: pubkeys.toSet());
    }
    final firstConfirmation = !_followingConfirmedByRelay;
    _followingConfirmedByRelay = true;
    // A relay replaying the event already held settles nothing new, unless a
    // read adopted it first and only this copy confirms it.
    if (adopted ||
        firstConfirmation ||
        (!settledBefore && isFollowingSettledByRelay)) {
      _notifySettled();
    }
    _confirmContactList(event);
    if (!adopted) return;
    unawaited(_saveToLocalStorage());
    unawaited(_invalidateMyFollowingCache());
  }
}
