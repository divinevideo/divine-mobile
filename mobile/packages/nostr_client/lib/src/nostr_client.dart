import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:meta/meta.dart';
import 'package:nostr_client/src/current_version_read.dart';
import 'package:nostr_client/src/models/models.dart';
import 'package:nostr_client/src/nip89_client_tag.dart';
import 'package:nostr_client/src/priority_query_pool.dart';
import 'package:nostr_client/src/publish_result.dart';
import 'package:nostr_client/src/relay_diagnostics_adapter.dart';
import 'package:nostr_client/src/relay_manager.dart';
import 'package:nostr_client/src/relay_rejection_classifier.dart';
import 'package:nostr_client/src/social_publish_result.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/utils/hash_util.dart';
import 'package:unified_logger/unified_logger.dart';

/// The relay ended a live subscription before the client unsubscribed.
class RelaySubscriptionRefusedException implements Exception {
  /// Creates an exception preserving the relay-provided [reason].
  const RelaySubscriptionRefusedException(this.reason);

  /// The reason supplied by the relay's `CLOSED` frame.
  final String reason;

  @override
  String toString() => 'RelaySubscriptionRefusedException: $reason';
}

/// Observer for NostrClient activity statistics.
///
/// Implement this interface and set it via [NostrClient.statisticsObserver]
/// to receive callbacks for subscription and event activity.
abstract class NostrClientStatisticsObserver {
  /// Called when a new subscription is created
  void onSubscriptionStarted(String subscriptionId);

  /// Called when a subscription is closed
  void onSubscriptionClosed(String subscriptionId);

  /// Called when an event is received from a relay
  void onEventReceived();

  /// Called when an event is sent to relays
  void onEventSent();
}

/// A blocking stage within [NostrClient.initialize].
///
/// Callers can record these transitions so a startup timeout identifies the
/// operation that was still pending instead of reporting one opaque failure.
enum NostrClientInitializationStage {
  /// Refreshing the cached public key from the active signer.
  refreshingPublicKey,

  /// Loading persisted, previously verified event identifiers.
  loadingVerifiedEvents,

  /// Starting the background signature-verification worker.
  startingVerificationWorker,

  /// Loading relay configuration and establishing relay connections.
  connectingRelays,
}

/// Receives initialization stage transitions before their asynchronous work
/// begins. Implementations are diagnostic only; exceptions are logged and do
/// not fail client initialization.
typedef NostrClientInitializationObserver =
    void Function(NostrClientInitializationStage stage);

/// What a Kind 5 names for deletion: event ids and addressable coordinates.
typedef _DeletionTargets = ({List<String> eventIds, List<AId> addressableIds});

/// What [NostrClient.queryEventsDetailed] returns.
typedef _DetailedRead = ({List<Event> events, bool timedOut, bool noRelays});

/// What a read over new connections brought back, and which of the relays it
/// asked answered.
typedef _FreshConnectionsRead = ({
  List<Event> events,
  bool timedOut,
  bool noRelays,
  List<String> answeredRelays,
  List<String> unansweredRelays,
  List<String> incompleteRelays,
});

/// How [NostrClient] finds the relays on the signed-in user's published list.
///
/// `lookUp` returns the relays [NostrClient] should ask besides the ones it
/// has, an empty list when `pubkey` published no list, and null when that
/// could not be found out.
typedef OwnRelayListSource = ({
  String pubkey,
  Future<List<String>?> Function() lookUp,
});

/// {@template nostr_client}
/// Abstraction layer for Nostr communication
///
/// This client wraps nostr_sdk and provides:
/// - Subscription lifecycle (relay REQ closed when the last listener cancels)
/// - Local database caching for faster queries
/// - Clean API for repositories to use
/// - Proper resource management
/// - Relay management via RelayManager
/// {@endtemplate}
class NostrClient {
  /// {@macro nostr_client}
  ///
  /// Creates a new NostrClient instance with the given configuration.
  /// The RelayManager is created internally using the Nostr instance's
  /// RelayPool to ensure they share the same connection pool.
  ///
  /// Optional [dbClient] enables local caching of events for faster
  /// queries and auto-caching of subscription events.
  factory NostrClient({
    required NostrClientConfig config,
    required RelayManagerConfig relayManagerConfig,
    AppDbClient? dbClient,
  }) {
    final relayDiagnostics = RelayDiagnosticsAdapter();
    final nostr = _createNostr(config, relayDiagnostics.call);
    final relayManager = RelayManager(
      config: relayManagerConfig,
      relayPool: nostr.relayPool,
      diagnosticsSink: relayDiagnostics.call,
    );
    return NostrClient._internal(
      nostr: nostr,
      relayManager: relayManager,
      dbClient: dbClient,
      eventVerifyWorkerSpawner: config.eventVerifyWorkerSpawner,
    );
  }

  /// Internal constructor used by factory and testing constructors
  NostrClient._internal({
    required Nostr nostr,
    required RelayManager relayManager,
    AppDbClient? dbClient,
    EventVerifyWorkerSpawner? eventVerifyWorkerSpawner,
  }) : _nostr = nostr,
       _relayManager = relayManager,
       _dbClient = dbClient,
       _eventVerifyWorkerSpawner = eventVerifyWorkerSpawner;

  /// Creates a NostrClient with injected dependencies for testing
  @visibleForTesting
  NostrClient.forTesting({
    required Nostr nostr,
    required RelayManager relayManager,
    AppDbClient? dbClient,
    EventVerifyWorkerSpawner? eventVerifyWorkerSpawner,
  }) : _nostr = nostr,
       _relayManager = relayManager,
       _dbClient = dbClient,
       _eventVerifyWorkerSpawner = eventVerifyWorkerSpawner;

  static Nostr _createNostr(
    NostrClientConfig config,
    RelayDiagnosticsSink diagnosticsSink,
  ) {
    RelayBase tempRelayGenerator(String url) => RelayBase(
      url,
      RelayStatus(url),
      channelFactory: config.webSocketChannelFactory,
      diagnosticsSink: diagnosticsSink,
    );
    return Nostr(
      config.signer,
      config.eventFilters,
      tempRelayGenerator,
      onNotice: config.onNotice,
      diagnosticsSink: diagnosticsSink,
      channelFactory: config.webSocketChannelFactory,
      signatureVerificationPolicy: config.signatureVerificationPolicy,
    );
  }

  final Nostr _nostr;
  final RelayManager _relayManager;
  final AppDbClient? _dbClient;

  /// Spawns the off-main event-verify isolate (#5863). Null in tests / on web,
  /// where verify falls back to the main isolate.
  final EventVerifyWorkerSpawner? _eventVerifyWorkerSpawner;

  /// The spawned verify worker, if any. Closed on [dispose].
  EventVerifyWorker? _verifyWorker;

  /// Maximum number of concurrent one-shot relay queries ([queryEvents]).
  ///
  /// Caps the per-item fan-out (like counts, badges, profiles, repost-source
  /// fetches) a high-volume screen triggers, so the app can't trip a relay's
  /// "too many concurrent REQs" limit. Override in tests before the first
  /// query. Backed by a [PriorityQueryPool].
  ///
  /// Sizes both query pools: the one for reads that ask the pool's own
  /// relays, and the one for reads that ask only relays outside it.
  @visibleForTesting
  static int maxConcurrentQueries = 6;

  /// How long [queryEventsDetailed] lets a websocket leg run past the caller's
  /// deadline before abandoning it, and every event it holds.
  ///
  /// The deadline is handed to the SDK, which ends the read there and hands
  /// back what arrived, so this only catches a leg that does not end itself.
  /// It must exceed timer latency, or an honest leg would lose the race —
  /// racing it against the same instant is what made a timed-out read return
  /// an empty list (#6238).
  static const Duration _websocketLegOverrunGrace = Duration(
    milliseconds: 250,
  );

  late final PriorityQueryPool _queryPool = PriorityQueryPool(
    maxConcurrentQueries,
  );

  /// The query pool for reads that ask only relays outside [_queryPool]'s
  /// relays (see [_asksOnlyRelaysOutsidePool]).
  ///
  /// Kept apart so those reads never queue behind feed reads (#10004), and
  /// sized like [_queryPool] for the same reason that one exists: a group send
  /// resolves every member's DM inbox at once against the same indexer, and
  /// an unbounded burst could trip that relay's concurrent-REQ limit too.
  late final PriorityQueryPool _outsidePoolQueryPool = PriorityQueryPool(
    maxConcurrentQueries,
  );

  /// Isolated reads owned by this client, so disposal can end them before
  /// their deadlines and close their sockets.
  final Map<Nostr, ReadScope> _freshConnectionReads = {};

  /// The signer used by this client for event signing and NIP-44 encryption.
  ///
  /// Exposes the same `NostrSigner` instance that the client was created with.
  /// Other components that need NIP-44 operations (e.g. DM decryption) should
  /// reuse this signer rather than creating their own, to ensure consistent
  /// key material.
  NostrSigner get signer => _nostr.nostrSigner;

  /// Policy for expensive inbound relay EVENT signature verification.
  SignatureVerificationPolicy get signatureVerificationPolicy =>
      _nostr.relayPool.signatureVerificationPolicy;

  set signatureVerificationPolicy(SignatureVerificationPolicy policy) {
    _nostr.relayPool.signatureVerificationPolicy = policy;
  }

  /// Convenience getter for the NostrEventsDao
  NostrEventsDao? get _nostrEventsDao => _dbClient?.database.nostrEventsDao;

  /// Upper bound on remembered NIP-09 tombstones, per set.
  static const int _maxTrackedTombstones = 2000;

  /// Ids one cache lookup names when checking who signed a deletion
  /// request's targets, keeping each query well under SQLite's variable limit.
  static const int _cachedIdLookupBatchSize = 500;

  /// `pubkey:event-id` pairs removed by an observed or published Kind 5.
  ///
  /// Keyed by the *deletion author* so a forged `e` tag cannot suppress
  /// another author's event: NIP-09 requires a client to check that the
  /// referenced event's pubkey matches the deletion request's, and the
  /// referenced event is often not in the store to check against, so the
  /// pubkey is carried in the key and compared when the event arrives.
  final Set<String> _tombstonedEventKeys = <String>{};

  /// `kind:pubkey:d-tag` coordinate to the `created_at` of the deletion that
  /// removed it. NIP-09 scopes an `a` deletion to versions up to that
  /// timestamp, so a coordinate republished afterwards must cache again.
  ///
  /// Insertion-ordered (`LinkedHashMap`) so eviction drops the oldest.
  final Map<String, int> _tombstonedCoordinates = <String, int>{};

  /// `"id:sig"` keys verified and persisted in a previous session. Seeded
  /// at [initialize] so the relay pool can skip re-verifying events that
  /// relays re-send on cold start. The signature is part of the key because a
  /// Nostr event id does not commit to `sig`; trusting an id alone would let a
  /// replayed id carrying a forged signature bypass verification.
  final Set<String> _knownVerifiedEventKeys = <String>{};

  /// Loads recently-persisted `(id, sig)` pairs into
  /// [_knownVerifiedEventKeys] and wires the relay pool to consult it. No-op
  /// when there is no local store.
  ///
  /// Called before relays connect so the lookup is in place before the
  /// cold-start event flood arrives.
  Future<void> _seedVerifiedEventIds() async {
    final dao = _nostrEventsDao;
    if (dao == null) return;
    try {
      final pairs = await dao.getRecentVerifiedEventIdSigs();
      _knownVerifiedEventKeys
        ..clear()
        ..addAll(pairs.map((pair) => '${pair.id}:${pair.sig}'));
      _nostr.relayPool.isKnownVerifiedEvent = (id, sig) =>
          _knownVerifiedEventKeys.contains('$id:$sig');
      log(
        '🔏 Seeded ${_knownVerifiedEventKeys.length} known-verified events',
        name: 'NostrClient',
      );
    } on Object catch (e, st) {
      // Non-fatal: without the seed the pool simply verifies every event.
      log(
        'Failed to seed known-verified event ids',
        name: 'NostrClient',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Spawns the off-main relay-event verify isolate (if a spawner was
  /// configured) and wires it into the relay pool. A spawn failure is
  /// non-fatal: the relay pool falls back to inline main-isolate verification.
  Future<void> _maybeStartEventVerifyWorker() async {
    final spawner = _eventVerifyWorkerSpawner;
    if (spawner == null || _verifyWorker != null) return;
    try {
      final worker = await spawner();
      _verifyWorker = worker;
      _nostr.relayPool.eventVerifyWorker = worker;
    } on Object catch (_) {
      // Non-fatal: without a worker the relay pool verifies inline as before.
    }
  }

  /// Whether [event] is kept out of the local event cache on every path:
  /// subscription, query and publish. A kind-21059 wrap carries a typing
  /// signal, which is never stored.
  static bool _neverCached(Event event) =>
      event.kind == EventKind.ephemeralGiftWrap;

  /// Helper to cache an event with default expiry.
  ///
  /// Caching failures do not affect the send operation's success.
  void _cacheEvent(Event event) {
    if (_neverCached(event)) return;
    _writeCacheInBackground(
      'cache sent event',
      () => _nostrEventsDao?.upsertEvent(event),
    );
  }

  /// Whether the last background cache write failed. A full disk fails every
  /// write, so a run of failures logs one warning instead of one per event.
  bool _cacheWritesFailing = false;

  /// Runs a best-effort write to the local event cache without awaiting it.
  ///
  /// A failed write is logged and dropped, unless it failed with a programming
  /// error, which is logged and still reported. The cache only saves a later
  /// network read, and its failures are not ones this client can fix: a full
  /// disk, or iOS data protection closing the database file while the device
  /// is locked. A `try` around `unawaited(write)` does not catch them, because
  /// the write fails after the `try` has returned, and the error then reached
  /// the zone as an unhandled crash.
  void _writeCacheInBackground(
    String operation,
    Future<Object?>? Function() write,
  ) {
    final Future<Object?>? pending;
    try {
      pending = write();
    } on Object catch (error) {
      _logCacheWriteFailure(operation, error);
      return;
    }
    if (pending == null) return;
    unawaited(
      pending.then<void>(
        (_) {
          _cacheWritesFailing = false;
        },
        onError: (Object error, StackTrace stackTrace) {
          _logCacheWriteFailure(operation, error);
          // A StateError, TypeError or RangeError is a defect, not a disk
          // condition, and detached work must not silence it
          // (.claude/rules/error_handling.md), so it still reaches the
          // uncaught-error reporter as before.
          if (error is StateError ||
              error is TypeError ||
              error is RangeError) {
            Error.throwWithStackTrace(error, stackTrace);
          }
        },
      ),
    );
  }

  void _logCacheWriteFailure(String operation, Object error) {
    if (_cacheWritesFailing) return;
    _cacheWritesFailing = true;
    // First line only: a SqliteException goes on to quote the whole statement
    // with every bound parameter, which is the event itself.
    final summary = '$error'.split('\n').first;
    Log.warning(
      'Local event cache write failed ($operation): $summary',
      name: 'NostrClient',
      category: LogCategory.relay,
    );
  }

  /// Checks if an event kind supports safe optimistic caching.
  ///
  /// Returns `false` for:
  /// - Deletion events (Kind 5): They remove data, not add
  /// - Replaceable events (Kind 0, 3, 10000-19999): Upsert deletes old event
  /// - Parameterized replaceable (Kind 30000-39999): Same issue
  ///
  /// For these kinds, caching on success is safer to avoid data loss on
  /// rollback.
  bool _canOptimisticallyCache(int kind) {
    if (kind == EventKind.eventDeletion) return false;
    if (EventKind.isReplaceable(kind)) return false;
    if (EventKind.isParameterizedReplaceable(kind)) return false;
    return true;
  }

  /// Removes an optimistically cached event on send failure.
  ///
  /// Rollback failures do not affect the operation's result.
  void _rollbackCachedEvent(String eventId) {
    _writeCacheInBackground(
      'roll back unsent event',
      () => _nostrEventsDao?.deleteEventsByIds([eventId]),
    );
  }

  /// Handles a NIP-09 deletion event (Kind 5) by removing target events
  /// from the local database.
  ///
  /// Extracts event IDs from `e` tags and addressable coordinates from `a`
  /// tags, then deletes matching cached events. A request [publishedHere]
  /// names this client's own events and removes them by id. A request a relay
  /// delivered can come from any account and name any id, so it removes only
  /// cached events its own signer wrote.
  Future<void> _handleDeletionEvent(
    Event deletionEvent, {
    bool publishedHere = false,
  }) async {
    if (deletionEvent.kind != EventKind.eventDeletion) return;

    final targets = _rememberTombstones(deletionEvent);
    if (targets.eventIds.isEmpty && targets.addressableIds.isEmpty) return;

    await _deleteCachedEventsForDeletion(
      eventIds: targets.eventIds,
      addressableIds: targets.addressableIds,
      deletionPubkey: deletionEvent.pubkey,
      deletionCreatedAt: deletionEvent.createdAt,
      publishedHere: publishedHere,
    );
  }

  /// The event ids and addressable coordinates [deletionEvent] names.
  static _DeletionTargets _deletionTargets(Event deletionEvent) {
    final targetEventIds = <String>[];
    final targetAddressableIds = <AId>[];
    for (final dynamic tag in deletionEvent.tags) {
      if (tag is List && tag.length > 1) {
        final tagName = tag[0];
        final tagValue = tag[1];
        if (tagName == 'e' && tagValue is String) {
          targetEventIds.add(tagValue);
        } else if (tagName == 'a' && tagValue is String) {
          final addressableId = AId.fromString(tagValue);
          if (addressableId != null) {
            targetAddressableIds.add(addressableId);
          }
        }
      }
    }
    return (eventIds: targetEventIds, addressableIds: targetAddressableIds);
  }

  /// Records what a Kind 5 tombstoned so [_shouldSkipAutoCache] can keep the
  /// auto-cache from writing the row back when a relay redelivers it, and
  /// returns it.
  ///
  /// Bounded: the oldest entries are evicted past [_maxTrackedTombstones], so
  /// a long session cannot grow these sets without limit. Losing an old entry
  /// only costs a redundant row that the next deletion purges again.
  _DeletionTargets _rememberTombstones(Event deletionEvent) {
    final targets = _deletionTargets(deletionEvent);
    final deletionPubkey = deletionEvent.pubkey;
    final deletionCreatedAt = deletionEvent.createdAt;
    for (final eventId in targets.eventIds) {
      final key = _tombstoneEventKey(pubkey: deletionPubkey, eventId: eventId);
      _tombstonedEventKeys
        ..remove(key)
        ..add(key);
    }
    for (final addressableId in targets.addressableIds) {
      if (addressableId.pubkey != deletionPubkey) continue;
      final key = _tombstoneCoordinateKey(
        kind: addressableId.kind,
        pubkey: addressableId.pubkey,
        dTag: addressableId.dTag,
      );
      // Keep the newest deletion for a coordinate, and re-insert so eviction
      // still drops the least recently tombstoned.
      final known = _tombstonedCoordinates.remove(key);
      _tombstonedCoordinates[key] = known == null
          ? deletionCreatedAt
          : (known > deletionCreatedAt ? known : deletionCreatedAt);
    }
    while (_tombstonedEventKeys.length > _maxTrackedTombstones) {
      _tombstonedEventKeys.remove(_tombstonedEventKeys.first);
    }
    while (_tombstonedCoordinates.length > _maxTrackedTombstones) {
      _tombstonedCoordinates.remove(_tombstonedCoordinates.keys.first);
    }
    return targets;
  }

  static String _tombstoneEventKey({
    required String pubkey,
    required String eventId,
  }) => '${pubkey.toLowerCase()}:${eventId.toLowerCase()}';

  static String _tombstoneCoordinateKey({
    required int kind,
    required String pubkey,
    required String dTag,
  }) => '$kind:${pubkey.toLowerCase()}:$dTag';

  /// Whether the auto-cache must skip [event]: an ephemeral gift wrap, or an
  /// event a Kind 5 already removed.
  ///
  /// An ephemeral gift wrap is one of the events [_neverCached] names.
  /// Without the tombstone check a subscription or a one-shot read re-inserts
  /// a deleted event the moment any relay redelivers it, undoing the purge and
  /// re-serving the clip from the local store on the next launch.
  bool _shouldSkipAutoCache(Event event) {
    if (_neverCached(event)) return true;
    // The key carries the deletion author, so this only matches when the
    // event's own pubkey signed the deletion that named it.
    if (_tombstonedEventKeys.contains(
      _tombstoneEventKey(pubkey: event.pubkey, eventId: event.id),
    )) {
      return true;
    }
    if (!EventKind.isParameterizedReplaceable(event.kind)) return false;

    for (final tag in event.tags) {
      if (tag.length < 2 || tag[0] != 'd' || tag[1].isEmpty) continue;
      final deletedUpTo =
          _tombstonedCoordinates[_tombstoneCoordinateKey(
            kind: event.kind,
            pubkey: event.pubkey,
            dTag: tag[1],
          )];
      // A version published after the deletion request is not covered by it.
      return deletedUpTo != null && event.createdAt <= deletedUpTo;
    }
    return false;
  }

  Future<void> _deleteCachedEventsForDeletion({
    required List<String> eventIds,
    required List<AId> addressableIds,
    required String deletionPubkey,
    required int deletionCreatedAt,
    required bool publishedHere,
  }) async {
    final dao = _nostrEventsDao;
    if (dao == null) return;

    final idsToDelete = publishedHere
        ? eventIds.toSet()
        : await _cachedEventIdsSignedBy(dao, eventIds, deletionPubkey);
    for (final addressableId in addressableIds) {
      if (addressableId.pubkey != deletionPubkey) continue;

      final matches = await dao.getEventsByFilter(
        Filter(
          kinds: [addressableId.kind],
          authors: [addressableId.pubkey],
          d: [addressableId.dTag],
          until: deletionCreatedAt,
        ),
      );
      idsToDelete.addAll(matches.map((event) => event.id));
    }

    if (idsToDelete.isEmpty) return;
    await dao.deleteEventsByIds(idsToDelete.toList());
  }

  /// The ids among [eventIds] of cached events that [pubkey] signed.
  Future<Set<String>> _cachedEventIdsSignedBy(
    NostrEventsDao dao,
    List<String> eventIds,
    String pubkey,
  ) async {
    final ids = eventIds.toSet().toList();
    final signed = <String>{};
    for (var start = 0; start < ids.length; start += _cachedIdLookupBatchSize) {
      final batch = ids.skip(start).take(_cachedIdLookupBatchSize).toList();
      final events = await dao.getEventsByFilter(
        Filter(ids: batch, authors: [pubkey], limit: batch.length),
      );
      signed.addAll(events.map((event) => event.id));
    }
    return signed;
  }

  Future<void> _handleDeletionEventAfterPublish(Event deletionEvent) async {
    try {
      await _handleDeletionEvent(deletionEvent, publishedHere: true);
    } on Object {
      // Cache cleanup is best effort after a relay accepted the deletion.
      // Local DAO failures must not change the publish outcome.
    }
    // Keep the request itself. A relay can go on serving the target until it
    // applies the request (#7048), and a reader that enforces NIP-09 finds
    // this copy offline and after a restart.
    _cacheEvent(deletionEvent);
  }

  /// Tracks whether dispose() has been called
  bool _isDisposed = false;

  /// Set as [dispose] starts; [_isDisposed] only once it has finished.
  bool _isClosing = false;

  /// Adds Divine's NIP-89 `client` tag before publishing, unless [event]
  /// already carries a signature.
  ///
  /// Appending the tag rebuilds the event, which changes its id and so
  /// invalidates any signature already on it. `nostr_sdk` signs whenever `sig`
  /// is blank, so clobbering it here silently buys a second signature — with a
  /// remote signer, a whole extra network round trip per publish (#8166).
  ///
  /// Events signed through `SignerFactory.createAndSignEvent` already carry the
  /// tag, so the only events skipped here are the ones a call site signed
  /// itself with a raw signer. Those forfeit attribution rather than a round
  /// trip; NIP-89 makes the tag optional.
  Future<void> _prepareEventForPublish(Event event) async {
    if (event.sig.isNotEmpty) {
      return;
    }

    await Nip89ClientTag.applyToEvent(event);
  }

  /// Completes the first time [initialize] finishes, so consumers can await
  /// readiness without polling `hasKeys`. `NostrClient` is one-shot — after
  /// `dispose()` a fresh instance is constructed for the next session, so
  /// this completer is final.
  final Completer<void> _readyCompleter = Completer<void>();

  /// Resolves the first time [initialize] completes. Returns the same
  /// resolved future on subsequent reads.
  ///
  /// Use this from Riverpod providers or services that need to react to
  /// "signer is ready" without busy-polling `hasKeys` — see #3352.
  Future<void> get ready => _readyCompleter.future;

  /// Synchronous companion to [ready]: whether [initialize] has settled
  /// (successfully or with an error).
  ///
  /// Consumers that attach `.then(...)` to [ready] on every rebuild must
  /// check this first — once the completer is settled, every fresh
  /// `.then(...)` fires on the next microtask, so re-arming without a
  /// gate produces a tight invalidate loop on the "ready resolved but
  /// `hasKeys` still false" path (signer started empty during cold
  /// boot, then `refreshPublicKey()` returned `''`).
  bool get isReadyResolved => _readyCompleter.isCompleted;

  /// Public key of the client
  String get publicKey => _nostr.publicKey;

  /// The signed-in user's public key, or `null` when the signer has none.
  ///
  /// [publicKey] is a plain cache read, and the cache stays empty when the
  /// signer had no key at [initialize] time but acquired one afterwards —
  /// nothing re-runs the refresh on its own. Resolving through here retries
  /// the signer on a cache miss, so a late signer is picked up on the next
  /// call instead of leaving author-scoped queries filtering on an empty
  /// author for the rest of the session (#6813).
  ///
  /// Returns `null` rather than throwing, for callers that should skip their
  /// query when signed out. Use [Nostr.ensurePublicKey] when the absence of a
  /// key is a programming error instead.
  ///
  /// Concurrent callers share one refresh. A cache miss reaches the signer,
  /// and for NIP-55 that is an Amber intent — a user-visible prompt — so the
  /// several repositories that resolve the key at startup must not each raise
  /// their own.
  Future<String?> resolvePublicKey() async {
    final cached = _nostr.publicKey;
    if (cached.isNotEmpty) return cached;

    try {
      await _refreshPublicKeyFromSigner();
    } on Object catch (e, st) {
      // Non-fatal: the caller skips its author-scoped query. Logged so a
      // failed signer stays distinguishable from a signed-out session —
      // callers report both as "no public key".
      log(
        'Signer refresh failed while resolving the public key',
        name: 'NostrClient',
        error: e,
        stackTrace: st,
      );
      return null;
    }

    final key = _nostr.publicKey;
    return key.isEmpty ? null : key;
  }

  /// In-flight signer refresh, shared by initialize and resolving callers.
  Future<void>? _pendingPublicKeyRefresh;

  Future<void> _refreshPublicKeyFromSigner() {
    return _pendingPublicKeyRefresh ??= _nostr.refreshPublicKey().whenComplete(
      () => _pendingPublicKeyRefresh = null,
    );
  }

  /// Whether the client has been initialized
  ///
  /// Returns true if the relay manager is initialized
  bool get isInitialized => _relayManager.isInitialized;

  /// Ensure the user-removal intent ledger has been loaded from storage.
  ///
  /// Delegates to [RelayManager.ensureUserRemovedRelaysLoaded]. See that
  /// method for when a caller needs this: [addRelay], [addRelays] and
  /// [initialize] already load the ledger themselves.
  Future<void> ensureUserRemovedRelaysLoaded() =>
      _relayManager.ensureUserRemovedRelaysLoaded();

  /// Whether the client has been disposed
  ///
  /// After disposal, the client should not be used
  bool get isDisposed => _isDisposed;

  /// Whether the client has keys configured
  ///
  /// Returns true if the public key is not empty
  bool get hasKeys => publicKey.isNotEmpty;

  /// Initializes the client by connecting to configured relays
  ///
  /// This must be called before using the client to ensure relay connections
  /// are established. Also refreshes the public key from the signer to ensure
  /// the client has the correct key. Can be called multiple times safely.
  ///
  /// On failure, [ready] resolves with the same error so consumers awaiting
  /// readiness fail fast instead of hanging until a wall-clock timeout.
  Future<void> initialize() async {
    try {
      // Signer is the single source of truth for the public key.
      _reportInitializationStage(
        NostrClientInitializationStage.refreshingPublicKey,
      );
      await _refreshPublicKeyFromSigner();
      // Seed the already-verified set before relays connect, so re-sent
      // events skip re-verification during the cold-start flood.
      _reportInitializationStage(
        NostrClientInitializationStage.loadingVerifiedEvents,
      );
      await _seedVerifiedEventIds();
      // Wire the off-main verify isolate before relays connect, so the fresh
      // verifies during the cold-start flood run off the main isolate (#5863).
      _reportInitializationStage(
        NostrClientInitializationStage.startingVerificationWorker,
      );
      await _maybeStartEventVerifyWorker();
      _reportInitializationStage(
        NostrClientInitializationStage.connectingRelays,
      );
      await _relayManager.initialize();
      if (!_readyCompleter.isCompleted) {
        _readyCompleter.complete();
      }
    } catch (e, st) {
      if (!_readyCompleter.isCompleted) {
        _readyCompleter.completeError(e, st);
      }
      rethrow;
    }
  }

  /// Optional diagnostic observer for blocking initialization stages.
  ///
  /// The owner may clear this while initialization is still pending (for
  /// example, after applying its own timeout), so asynchronous work does not
  /// retain a per-attempt callback for the lifetime of the client.
  NostrClientInitializationObserver? initializationObserver;

  void _reportInitializationStage(NostrClientInitializationStage stage) {
    try {
      initializationObserver?.call(stage);
    } on Object catch (e, st) {
      log(
        'Initialization stage observer failed',
        name: 'NostrClient',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Finds the relays on the signed-in user's published list, or null when
  /// this client should not look for them.
  ///
  /// A replaceable event is replaced whole, so a save built without the relay
  /// that holds the newest version deletes it. While this is set,
  /// [readCurrentVersion], [queryEventsOnFreshConnections] and every read with
  /// `requireAllRelaysSettled` first wait for the list (up to 12 seconds) and
  /// for the relays still connecting (up to 13), on top of their own timeout.
  /// If another relay joins during the read, they wait and read once more.
  /// Without the list, with a relay still connecting, or before the relays
  /// saved on this device are loaded, the read is unfinished, whatever the
  /// other relays answered.
  ///
  /// That applies only to filters for this user's replaceable events, not to a
  /// read that asks only the relays it names or runs in [readForDisplay].
  OwnRelayListSource? ownRelayList;

  /// Optional observer for tracking statistics (subscriptions, events)
  NostrClientStatisticsObserver? statisticsObserver;

  /// Number of active subscriptions
  int get activeSubscriptionCount => _subscriptionStreams.length;

  /// Map of active subscriptions
  final Map<String, StreamController<Event>> _subscriptionStreams = {};

  /// Publishes an event to relays
  ///
  /// Delegates to nostr_sdk for relay management and broadcasting.
  ///
  /// **Caching strategy:**
  /// - Regular events: Optimistic cache before send, rollback on failure
  /// - Replaceable events (0, 3, 10000-39999): Cache on success only
  ///   (upsert deletes old record, so rollback would lose data)
  /// - Ephemeral gift wraps (21059): never cached
  /// - Deletion events (Kind 5): Removes target events from cache on success
  ///   and keeps the request itself, so a NIP-09 reader finds it before a
  ///   relay serves it back
  ///
  /// Returns a [PublishResult] describing the outcome:
  /// - [PublishSuccess] — at least one relay's socket took the frame. That
  ///   is not acceptance: use [publishEventAwaitOk] when the caller needs a
  ///   relay's `OK` (#11524).
  /// - [PublishNoRelays] — no relays were connected even after retry.
  /// - [PublishFailed] — the relay pool was reachable but the SDK send
  ///   returned null (e.g. a serialisation error).
  ///
  /// When supplied, [canPublish] must still permit every socket write of
  /// this EVENT, including a replay after authentication.
  Future<PublishResult> publishEvent(
    Event event, {
    List<String>? targetRelays,
    bool Function()? canPublish,
  }) async {
    final effectiveTargets = _allowedRelays(targetRelays);
    await _prepareEventForPublish(event);
    final useOptimisticCache = _canOptimisticallyCache(event.kind);

    // Optimistic cache for regular events only
    if (useOptimisticCache) {
      _cacheEvent(event);
    }

    final hasExplicitTargets =
        effectiveTargets != null && effectiveTargets.isNotEmpty;

    // The default fan-out needs one working configured relay. An explicit
    // publish can also go to targets outside the configured pool.
    if (!hasExplicitTargets && !await _prepareConfiguredPublish()) {
      if (useOptimisticCache) _rollbackCachedEvent(event.id);
      return const PublishNoRelays();
    }

    final recoveringTargets = effectiveTargets == null
        ? const <String>{}
        : await _relayManager.recoverSuspendedPublishTargets(effectiveTargets);
    final sentEvent = await _nostr.sendEvent(
      event,
      canPublish: canPublish,
      targetRelays: effectiveTargets,
      // A managed recovery owns that URL through the handshake. Opening a
      // second socket would race its relay AUTH bookkeeping.
      tempRelays: effectiveTargets
          ?.where((target) => !recoveringTargets.contains(target))
          .toList(),
    );

    if (sentEvent == null) {
      // Rollback optimistic cache on failure
      if (useOptimisticCache) {
        _rollbackCachedEvent(event.id);
      }
      return const PublishFailed();
    }

    // Handle successful send
    if (sentEvent.kind == EventKind.eventDeletion) {
      // NIP-09: Remove target events from cache
      await _handleDeletionEventAfterPublish(sentEvent);
    } else if (!useOptimisticCache) {
      // Cache replaceable events on success (not optimistically)
      _cacheEvent(sentEvent);
    }

    statisticsObserver?.onEventSent();

    return PublishSuccess(event: sentEvent);
  }

  /// Publishes an event and waits for the targeted relays to answer with
  /// NIP-01 `OK` frames.
  ///
  /// Unlike [publishEvent], this does NOT treat the publish as successful
  /// just because the WebSocket accepted the frame.
  ///
  /// ## When the future completes
  ///
  /// Whichever of these happens first:
  ///  * every relay the fan-out reached has answered or was lost with no
  ///    socket left to answer on, or
  ///  * a short settle window elapses after the first answer, or
  ///  * [timeout] elapses.
  ///
  /// [timeout] covers the reconnect as well as the `OK` wait. When no relay is
  /// connected and none was named, the reconnect in front of the send is spent
  /// from it, and one [PublishTracker.defaultSettleWindow] stays back for the
  /// send. A reconnect still running by then is abandoned and the publish goes
  /// ahead with whatever connected, or reports that no relay was reached when
  /// nothing did. Signing an event that arrives unsigned is not part of it.
  ///
  /// It does **not** complete on the first acceptance. A publish that one
  /// relay accepts and another rejects reports both, and relays that were
  /// targeted but never reached are reported in
  /// [PublishOutcome.unreachableTargets].
  ///
  /// ## What acceptance means
  ///
  /// `OK true` means a relay accepted the event for writing — NIP-01 defines
  /// the flag as "accepted by the relay", and Divine's relay acknowledges
  /// from an in-memory queue and commits to storage afterwards. Even
  /// [PublishOutcome.acceptedByAll] is therefore a statement about breadth of
  /// acceptance, never a durability guarantee. Do not surface it to a user as
  /// "saved".
  ///
  /// Nothing in this client republishes to relays that did not accept once
  /// the publish has settled, so a partial publish stays partial. Before it
  /// settles, an `EVENT` is sent again on a relay's new socket when the one it
  /// went out on is replaced or reconnects. That makes
  /// [PublishOutcome.acceptedByAll] a poor gate for anything the user is
  /// waiting on: one pool member that is down, wedged, or refusing blocks it
  /// on every attempt, and the pool keeps relays it never managed to connect
  /// to. Gate progress on [PublishOutcome.acceptedByAny] and report
  /// [PublishOutcome.acceptedByAll] as breadth — which is what it measures.
  ///
  /// Cache writes follow the same rules as [publishEvent], except that the
  /// optimistic cache is rolled back when no relay accepted, and
  /// deletion-event cache cleanup only runs once something accepted.
  ///
  /// Ephemeral events (20000–29999) should use [publishEvent] because relays
  /// are not required to answer them with `OK`.
  ///
  /// [canPublish] is evaluated synchronously at the socket, including when
  /// retrying the same signed EVENT after reconnect or authentication. A
  /// transport that cannot evaluate it there leaves the frame unsent.
  Future<PublishOutcome> publishEventAwaitOk(
    Event event, {
    List<String>? targetRelays,
    Duration timeout = const Duration(seconds: 15),
    String? diagnosticTag,
    bool Function()? canPublish,
  }) async {
    final effectiveTargets = _allowedRelays(targetRelays);
    await _prepareEventForPublish(event);
    final useOptimisticCache = _canOptimisticallyCache(event.kind);

    if (useOptimisticCache) {
      _cacheEvent(event);
    }

    PublishOutcome rollbackOnFailure(PublishOutcome outcome) {
      if (outcome.failed && useOptimisticCache) {
        _rollbackCachedEvent(event.id);
      }
      return outcome;
    }

    final hasExplicitTargets =
        effectiveTargets != null && effectiveTargets.isNotEmpty;

    var sendTimeout = timeout;
    if (!hasExplicitTargets &&
        (_relayManager.connectedRelays.isEmpty ||
            _relayManager.needsBackgroundPublishRecovery)) {
      // One deadline for the reconnect and the send, as the read paths keep
      // (#7091). A settle window stays back for the send: a relay that
      // connects at the deadline must still get time to answer (#8451).
      final reserve = timeout < PublishTracker.defaultSettleWindow
          ? timeout
          : PublishTracker.defaultSettleWindow;
      final reconnecting = clock.stopwatch()..start();
      var abandoned = false;
      final budget = timeout - reserve;
      await _relayManager
          .retryDisconnectedRelays(forPublish: true, publishBudget: budget)
          .timeout(budget, onTimeout: () => abandoned = true);
      final left = timeout - reconnecting.elapsed;
      sendTimeout = left.isNegative ? Duration.zero : left;
      if (abandoned) {
        Log.info(
          'Reconnect still dialling after '
          '${reconnecting.elapsed.inMilliseconds}ms; carrying on with '
          'whatever connected',
          name: 'NostrClient',
          category: LogCategory.relay,
        );
      }
      // The sweep leaves an SDK-owned handshake in place. The pool's send
      // waits for that socket within the remaining budget.
      if (_relayManager.connectedRelays.isEmpty &&
          !_relayManager.hasWritableRelayConnecting) {
        return rollbackOnFailure(
          PublishOutcome(
            eventId: event.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );
      }
    }

    PublishOutcome outcome;
    try {
      outcome =
          await _nostr.sendEventAwaitOk(
            event,
            targetRelays: effectiveTargets,
            tempRelays: effectiveTargets,
            timeout: sendTimeout,
            canPublish: canPublish,
          ) ??
          PublishOutcome(
            eventId: event.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
    } on Object {
      if (useOptimisticCache) {
        _rollbackCachedEvent(event.id);
      }
      rethrow;
    }

    if (outcome.failed) {
      return rollbackOnFailure(outcome);
    }

    // Relay confirmed acceptance — apply post-publish cache effects.
    if (event.kind == EventKind.eventDeletion) {
      await _handleDeletionEventAfterPublish(event);
    } else if (!useOptimisticCache) {
      _cacheEvent(event);
    }

    statisticsObserver?.onEventSent();

    return outcome;
  }

  /// Completes `true` once [relayUrl] answers `OK true` for [eventId], and
  /// `false` when [within] passes first, the client is disposed, or
  /// [relayUrl] is not a valid relay URL.
  ///
  /// [publishEventAwaitOk] settles a short window after the first relay
  /// answers, so a slower relay's acceptance can be missing from its outcome.
  /// This watches one relay on its own clock. Arm it before publishing.
  Future<bool> watchRelayAcceptance(
    String eventId, {
    required String relayUrl,
    required Duration within,
  }) {
    final url = normalizeRelayUrl(relayUrl);
    if (url == null || _isDisposed || _isClosing) return Future.value(false);
    return _nostr.watchAcceptance(
      eventId: eventId,
      relayUrl: url,
      within: within,
    );
  }

  /// Queries events with health details for callers that must distinguish an
  /// empty result from an unreachable relay query.
  ///
  /// Query flow: **Cache + WebSocket**
  ///
  /// If [useCache] is `true` and cache is available, checks local cache first.
  /// Then queries via WebSocket and merges results.
  ///
  /// Results from websocket are cached for future queries, except ephemeral
  /// gift wraps (kind 21059).
  ///
  /// Calling this on a disposed client is a no-op that returns an empty
  /// list. If the client is disposed while a call is in flight, the
  /// network query is skipped and only cached results are returned.
  ///
  /// [timeout] is an end-to-end deadline for the cache read, reconnect sweep,
  /// query-pool acquisition, and WebSocket query together. Only the wait for
  /// the user's own relays comes on top, see [ownRelayList]. Exhausting it
  /// returns `timedOut: true` alongside whatever the relays that did answer
  /// had delivered by then. The relay SDK's one-second settle window is
  /// reserved for the WebSocket leg; preparatory work that cannot finish
  /// before that reservation begins is abandoned. For a timeout at or below
  /// the reserved window, the whole timeout is reserved for a relay read that
  /// can start immediately: the cache read, reconnect sweep and query-pool wait
  /// get no preparation budget, so any of them that cannot finish in a
  /// microtask is abandoned.
  /// A WebSocket query that does not honor its own
  /// budget may run for up to 250 ms beyond that deadline before its partial
  /// events are abandoned. A pool waiter that expires remains in the package's
  /// FIFO only until a resource reaches it; it releases that resource without
  /// dispatching network work.
  ///
  /// `timedOut: false` with an empty `events` normally means "the relays
  /// answered and there is nothing", but only for a caller that is content to
  /// be told about the relays that answered *first*: a relay that stays
  /// connected and never sends a terminal frame is skipped past after
  /// `RelayPool.querySettleWindow` and the result still reports
  /// `timedOut: false`. Set [requireAllRelaysSettled] when that distinction
  /// is load-bearing — a caller about to replace what it read cannot act on a
  /// partial answer — and an incomplete answer arrives as `timedOut: true`
  /// instead. That covers the answers nobody gave as well as the partial ones:
  /// a fan-out no relay accepted, and a query skipped because the client is
  /// being disposed, both report `timedOut: true` rather than an empty answer.
  /// Note this only bounds the WebSocket leg; cached rows are merged in either
  /// way.
  ///
  /// [acceptRelayClosedWhenOthersAnswered] lets a [requireAllRelaysSettled]
  /// read settle on relay refusals once a non-cache relay sent `EOSE` and no
  /// relay is still unanswered. It never settles on silence, a dropped socket,
  /// a deadline, or a `rate-limited` refusal, all of which a retry may change.
  /// Transient `error:`, unclassified (`other`) and NIP-42 `auth-required`
  /// refusals remain incomplete. A caller that must confirm such a refusal
  /// across attempts reads through [readEvents] and compares
  /// [QueryResult.closedRelayReasons]; this method reports the read only as
  /// `timedOut: true`. It never issues an immediate confirmation read: a relay
  /// may still be completing AUTH or recovering from a transient failure.
  /// Other terminal refusal categories may settle on the first read. Only a
  /// relay that sent `CLOSED` carries a category: one whose NIP-42 gate shut
  /// before it sent a frame counts as closed without one.
  ///
  /// [silentRelayTimeout] turns [timeout] into a cap for a read that may
  /// legitimately take long: the read also ends, unfinished, once a relay that
  /// still owes its answer has sent no frame at all for that long. A relay
  /// still sending, for this read or the requests queued ahead of it, is
  /// waited for. See [Nostr.readEvents]. Throws [ArgumentError] when it is not
  /// positive.
  ///
  /// A read started inside a [ReadScope] ends, as one the relays did not
  /// finish, when its owner ends that scope, including one still waiting for a
  /// query-pool slot or for relays to reconnect.
  ///
  /// `noRelays` says nothing was asked, whatever the flag. It covers a client
  /// with no connected relay and no temp relay, a client already disposed when
  /// the call arrived, and a fan-out no relay took — the last of which a
  /// connected-relay snapshot cannot see, since a write-only relay and one
  /// whose socket died since its last status update both still count as
  /// connected. A relay that answers only out of the local event cache counts
  /// as participation, so this is "nothing took the REQ", not "no network
  /// relay took it".
  ///
  /// A client disposed *mid-call* is deliberately not in that list: the relays
  /// were reachable and only this one query was dropped, so it arrives as
  /// `timedOut` for a full-settlement caller instead.
  ///
  /// `timedOut: true` is never an empty answer by itself: a read that spends
  /// its whole budget still returns the events that arrived before it ran
  /// out, merged with the cached rows. Use [readEvents] to see *how* the read
  /// ended rather than only whether it ran out of time, or [readAllEvents] to
  /// walk every event a filter matches across many pages instead of one
  /// capped read.
  ///
  /// A read that asks only temp relays ([relayTypes] of just
  /// [RelayType.temp]), none of them a pool member, takes its slot from a
  /// separate query pool of the same size, so it never queues behind reads of
  /// the pool's own relays but a burst of such reads is still bounded.
  Future<({List<Event> events, bool timedOut, bool noRelays})>
  queryEventsDetailed(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth = false,
    bool useCache = true,
    bool useQueryPool = true,
    Duration timeout = const Duration(seconds: 5),
    bool requireAllRelaysSettled = false,
    bool acceptRelayClosedWhenOthersAnswered = false,
    Duration? silentRelayTimeout,
    QueryPriority? priority,
  }) {
    Future<_DetailedRead> read() async {
      final first = await _read(
        filters,
        subscriptionId: subscriptionId,
        tempRelays: tempRelays,
        relayTypes: relayTypes,
        sendAfterAuth: sendAfterAuth,
        useCache: useCache,
        useQueryPool: useQueryPool,
        timeout: timeout,
        requireAllRelaysSettled: requireAllRelaysSettled,
        silentRelayTimeout: silentRelayTimeout,
        priority: priority,
      );
      return (
        events: first.result.events,
        timedOut:
            first.timedOut &&
            !(acceptRelayClosedWhenOthersAnswered &&
                isSettledByRefusals(first.result)),
        noRelays: first.noRelays,
      );
    }

    if (!requireAllRelaysSettled || !relayTypes.contains(RelayType.normal)) {
      return read();
    }
    return _readWithOwnRelays(
      filters,
      read: read,
      amend: (read, {required finished, earlier}) => _amendDetailedRead(
        read,
        finished: finished,
        earlier: earlier,
        limit: filters.length == 1 ? filters.single.limit : null,
      ),
    );
  }

  /// Reads [filters] from every connected relay over connections opened for
  /// this read alone, waiting for each relay to settle, and closes them when
  /// the read ends.
  ///
  /// A relay may serve one connection's requests in order — Divine's relay
  /// does — so a read queued on the shared connection behind a slow request
  /// waits for that request, however long it takes, while the same read on a
  /// new connection is answered at once (#9335). Use this to ask again after
  /// a full-settlement [queryEventsDetailed] timed out; it costs one new
  /// connection per relay, so it is not a first choice.
  ///
  /// [requiredRelays] keeps relays from an earlier read in the retry even if
  /// their shared connections have since dropped. Every required relay and
  /// every currently connected relay must answer for the read to complete.
  /// For the user's own replaceable events, this also requires the relays
  /// configured after discovery, even if their pooled connections failed.
  /// If any required relay is disallowed, the read reports `timedOut` and
  /// opens no connections.
  ///
  /// The result reads like a [queryEventsDetailed] with
  /// `requireAllRelaysSettled` and no cache: `timedOut` unless every relay
  /// answered within [timeout], and `noRelays` when the call starts with no
  /// relay connected or required, or with the client already disposing.
  /// An in-flight read ends incomplete when [dispose] starts or its owning
  /// [ReadScope] ends. Opening each connection is
  /// also bounded by the pool's own `RelayPool.perRelaySendTimeout` (5 s),
  /// whatever [timeout] is: a relay whose connection does not open by then is
  /// never asked, and the read reports it as unfinished.
  Future<({List<Event> events, bool timedOut, bool noRelays})>
  queryEventsOnFreshConnections(
    List<Filter> filters, {
    Duration timeout = const Duration(seconds: 10),
    List<String> requiredRelays = const [],
  }) => _readWithOwnRelays(
    filters,
    read: () async {
      // Discovery can add a relay after the caller took its snapshot. A failed
      // pooled dial is precisely why the fresh read must still ask it.
      final read = await _readOnFreshConnections(
        filters,
        timeout: timeout,
        requiredRelays: _readsOwnReplaceables(filters)
            ? {...requiredRelays, ...configuredRelays}.toList()
            : requiredRelays,
      );
      return (
        events: read.events,
        timedOut: read.timedOut,
        noRelays: read.noRelays,
      );
    },
    amend: _amendDetailedRead,
  );

  /// Runs [read], a read that needs every relay's answer. When [filters] ask
  /// for the user's own replaceable events, it runs once their relays have
  /// joined the pool, and a second time when another relay joined meanwhile.
  ///
  /// [amend] adds what an earlier run found to a result and, for `finished:
  /// false`, marks it as one that did not hear every relay.
  Future<T> _readWithOwnRelays<T>(
    List<Filter> filters, {
    required Future<T> Function() read,
    required T Function(T result, {required bool finished, T? earlier}) amend,
  }) async {
    if (!_readsOwnReplaceables(filters)) return read();
    final own = await _joinOwnRelays();
    final asked = configuredRelays.toSet();
    final first = await read();
    if (!own.connected) return amend(first, finished: false);
    if (asked.containsAll(configuredRelays)) return first;
    final rejoined = await _joinOwnRelays();
    final askedAgain = configuredRelays.toSet();
    final second = await read();
    return amend(
      second,
      earlier: first,
      finished: rejoined.connected && askedAgain.containsAll(configuredRelays),
    );
  }

  _DetailedRead _amendDetailedRead(
    _DetailedRead read, {
    required bool finished,
    _DetailedRead? earlier,
    int? limit,
  }) => (
    events: _mergeEvents(
      earlier?.events ?? const [],
      read.events,
      limit: limit,
    ),
    timedOut: read.timedOut || !finished,
    noRelays: read.noRelays,
  );

  /// Whether [filters] ask only for replaceable events of [ownRelayList]'s
  /// user, which is what a save of theirs is built on.
  bool _readsOwnReplaceables(List<Filter> filters) {
    final owner = ownRelayList?.pubkey;
    if (owner == null || _isDisposed || _isClosing) return false;
    if (isReadingForDisplay) return false;
    return filters.isNotEmpty &&
        filters.every((filter) {
          final authors = filter.authors ?? const [];
          final kinds = filter.kinds ?? const [];
          return authors.length == 1 &&
              authors.single == owner &&
              kinds.isNotEmpty &&
              kinds.every(
                (kind) =>
                    EventKind.isReplaceable(kind) ||
                    EventKind.isParameterizedReplaceable(kind),
              );
        });
  }

  static final Object _displayReadKey = Object();

  /// Whether the current code runs inside [readForDisplay].
  static bool get isReadingForDisplay => Zone.current[_displayReadKey] == true;

  /// Runs [body], whose reads only show what they find.
  ///
  /// They ask the relays connected now instead of waiting for [ownRelayList].
  /// Never build a replaceable event on such a read. It rides the zone, as
  /// [observeSkippedReads] does.
  static R readForDisplay<R>(R Function() body) =>
      runZoned(body, zoneValues: {_displayReadKey: true});

  /// Longer than the 10 seconds a connected indexer gets to answer.
  static const _ownRelayListTimeout = Duration(seconds: 12);

  /// Longer than one attempt at a relay that never answers: 10 seconds, and 2
  /// more to close it. That relay then counts as out of reach.
  static const _ownRelayConnectTimeout = Duration(seconds: 13);

  /// Adds the relays on [ownRelayList] to the pool.
  ///
  /// `listed` says the list was found, so [configuredRelays] now names every
  /// relay to ask. `connected` says none of them is still connecting.
  Future<({bool listed, bool connected})> _joinOwnRelays() async {
    final source = ownRelayList;
    if (source == null) return (listed: true, connected: true);
    final scope = ReadScope.current;
    // Its own future, so that it can end with null whatever [lookUp] returns.
    Future<List<String>?> lookUp() async => source.lookUp();
    var listed = false;
    try {
      final urls = await _unlessScopeEnds(
        lookUp().timeout(_ownRelayListTimeout, onTimeout: () => null),
        scope,
      );
      if (_isDisposed || _isClosing || (scope?.isEnded ?? false)) {
        return (listed: false, connected: false);
      }
      if (!_relayManager.hasLoadedRelays) {
        Log.warning(
          'The saved relays are not loaded yet, so a read of the own events of '
          '${pubkeyForLogs(source.pubkey)} is unfinished',
          name: 'NostrClient',
          category: LogCategory.relay,
        );
        return (listed: false, connected: false);
      }
      if (urls != null) {
        listed = true;
        final connected = await _unlessScopeEnds(
          _connectOwnRelays(urls).timeout(
            _ownRelayConnectTimeout,
            onTimeout: () => false,
          ),
          scope,
        );
        return (listed: true, connected: connected ?? false);
      }
      Log.warning(
        'The relay list of ${pubkeyForLogs(source.pubkey)} could not be '
        'looked up, so a read of their own events is unfinished',
        name: 'NostrClient',
        category: LogCategory.relay,
      );
    } on Object catch (e, st) {
      Log.warning(
        'The relays of ${pubkeyForLogs(source.pubkey)} could not be added, '
        'so a read of their own events is unfinished',
        name: 'NostrClient',
        category: LogCategory.relay,
        error: e,
        stackTrace: st,
      );
    }
    return (listed: listed, connected: false);
  }

  /// Completes with true once every connection attempt has ended.
  Future<bool> _connectOwnRelays(List<String> urls) async {
    final known = configuredRelays.toSet();
    await addRelays([
      for (final url in urls)
        if (!known.contains(normalizeRelayUrl(url))) url,
    ]);
    await _relayManager.runningConnectionAttempts();
    return true;
  }

  /// Keeps the first spelling of each relay, preferring the caller's list.
  static List<String> _distinctRelayUrls(Iterable<String> urls) {
    final seen = <String>{};
    return [
      for (final url in urls)
        if (seen.add(normalizeRelayUrl(url) ?? url)) url,
    ];
  }

  /// The relays in [asked] that are not in [answered], however either side
  /// spells them: the pool adds a trailing slash to some urls.
  static List<String> _unansweredOf(
    List<String> asked,
    List<String> answered,
  ) {
    String spelled(String url) => normalizeRelayUrl(url) ?? url;
    final known = answered.map(spelled).toSet();
    return [
      for (final url in asked)
        if (!known.contains(spelled(url))) url,
    ];
  }

  /// Where [url] points, without what can carry a secret: login, path, query.
  static String _endpointForLog(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return '(unknown relay)';
    return Uri(scheme: uri.scheme, host: uri.host, port: uri.port).toString();
  }

  /// The read behind [queryEventsOnFreshConnections], which also says which
  /// relays answered it.
  Future<_FreshConnectionsRead> _readOnFreshConnections(
    List<Filter> filters, {
    required Duration timeout,
    required List<String> requiredRelays,
  }) async {
    final relayUrls = _isClosing
        ? const <String>[]
        : {...requiredRelays, ...connectedRelays}.toList();
    if (relayUrls.isEmpty) {
      return (
        events: const <Event>[],
        timedOut: false,
        noRelays: true,
        answeredRelays: const <String>[],
        unansweredRelays: const <String>[],
        incompleteRelays: const <String>[],
      );
    }
    final disallowed = [
      for (final url in requiredRelays)
        if (!_relayManager.isRelayAllowed(url)) url,
    ];
    if (disallowed.isNotEmpty) {
      return (
        events: const <Event>[],
        timedOut: true,
        noRelays: false,
        answeredRelays: const <String>[],
        unansweredRelays: _distinctRelayUrls(disallowed),
        incompleteRelays: const <String>[],
      );
    }
    final pool = _nostr.relayPool;
    // A pool of its own: one sharing [_nostr]'s pool would reuse the pooled
    // socket for every url it already holds.
    final isolated = Nostr(
      _nostr.nostrSigner,
      pool.eventFilters,
      _nostr.tempRelayGener,
      onNotice: pool.onNotice,
      diagnosticsSink: pool.diagnosticsSink,
      signatureVerificationPolicy: pool.signatureVerificationPolicy,
    );
    isolated.relayPool
      ..eventVerifyWorker = _verifyWorker
      ..isKnownVerifiedEvent = pool.isKnownVerifiedEvent;
    final scope = ReadScope();
    final leaveParent = ReadScope.current?.onEnd(scope.end);
    _freshConnectionReads[isolated] = scope;
    try {
      final result = await scope.run(
        () => isolated.readEvents(
          filters.map((filter) => filter.toJson()).toList(),
          tempRelays: relayUrls,
          relayTypes: const [RelayType.temp],
          timeout: timeout,
          requireAllRelaysSettled: true,
        ),
      );
      final asked = _distinctRelayUrls(relayUrls);
      final unanswered = _unansweredOf(asked, result.answeredRelays);
      final withheld = {
        ...result.authRestrictedRelays,
        ...result.moreRelays,
      }.map((url) => normalizeRelayUrl(url) ?? url).toSet();
      return (
        events: result.events,
        // A connection that never took the REQ is left out of the pool's
        // settlement, so the read can complete on the others: check answers.
        timedOut: !result.isComplete || unanswered.isNotEmpty,
        noRelays: result.endedBy == QueryEnd.noRelay,
        answeredRelays: [
          for (final url in asked)
            if (!unanswered.contains(url)) url,
        ],
        unansweredRelays: unanswered,
        incompleteRelays: [
          for (final url in asked)
            if (withheld.contains(normalizeRelayUrl(url) ?? url)) url,
        ],
      );
    } finally {
      leaveParent?.call();
      _freshConnectionReads.remove(isolated);
      // Not [Nostr.close]: that closes the signer, which is the client's own.
      isolated
        ..beginClose()
        ..relayPool.removeAll();
    }
  }

  /// How long [queryEventsHedged] waits for the shared connections before it
  /// asks over new ones as well.
  ///
  /// A new connection to Divine's relay answers in about 0.7 s, while a read
  /// queued on the shared connection behind the reads a profile's feed opens
  /// with took 3.6 s on a phone.
  static const Duration hedgeDelay = Duration(milliseconds: 500);

  /// Reads [filters] on the shared connections and, when they have not
  /// answered within [hedgeDelay], over new connections as well
  /// ([queryEventsOnFreshConnections]): the first read that answers is taken
  /// and the other ends.
  ///
  /// Divine's relay answers one connection's requests in order (#9335), so on
  /// a shared connection a read waits behind whatever was asked before it,
  /// such as the reads a profile's feed opens with, while a new connection is
  /// answered at once. The new connections ask every configured relay, even
  /// one whose shared connection is down. Use this for a read someone is
  /// waiting to see: it can cost one new connection per relay.
  ///
  /// A read answers when every relay it asked did, or when it returned an
  /// event [isAnswer] accepts. The shared read waits for every relay too
  /// (`requireAllRelaysSettled`), so one cut short by a dropped socket or a
  /// relay's `CLOSED` is no answer unless it holds such an event. Each read
  /// gets [timeout].
  ///
  /// The result holds the events of every read that ended by the time one
  /// answered, each event once even when both reads returned it. `timedOut`
  /// says neither answered, and `noRelays` that neither could ask a relay.
  ///
  /// Throws whatever either read or [isAnswer] throws, which ends the other.
  Future<({List<Event> events, bool timedOut, bool noRelays})>
  queryEventsHedged(
    List<Filter> filters, {
    bool Function(Event event)? isAnswer,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    bool answered(({List<Event> events, bool timedOut, bool noRelays}) read) =>
        (!read.timedOut && !read.noRelays) ||
        (isAnswer != null && read.events.any(isAnswer));

    final sharedScope = ReadScope();
    final shared = _inScope(
      sharedScope,
      () => queryEventsDetailed(
        filters,
        timeout: timeout,
        requireAllRelaysSettled: true,
      ),
    );
    final events = <Event>[];
    final seen = <String>{};
    void collect(List<Event> read) =>
        events.addAll(read.where((event) => seen.add(event.id)));
    ({List<Event> events, bool timedOut, bool noRelays})? early;
    try {
      early = await shared.timeout(hedgeDelay);
    } on TimeoutException {
      // Not answered yet: asked over new connections too, below.
    }
    // Outside the try, so a TimeoutException from isAnswer is not taken for
    // the hedge timer.
    final sharedEnded = early != null;
    if (early != null) {
      if (answered(early)) {
        return (events: early.events, timedOut: false, noRelays: false);
      }
      collect(early.events);
    }

    final freshScope = ReadScope();
    final fresh = _inScope(
      freshScope,
      () => queryEventsOnFreshConnections(
        filters,
        timeout: timeout,
        requiredRelays: configuredRelays,
      ),
    );
    final reads = [if (!sharedEnded) shared, fresh];
    final first =
        Completer<({List<Event> events, bool timedOut, bool noRelays})>();
    var unanswered = reads.length;
    var noRelays = true;
    for (final read in reads) {
      read
          .then(
            (read) {
              if (first.isCompleted) return;
              collect(read.events);
              noRelays = noRelays && read.noRelays;
              final bool isAnswered;
              try {
                isAnswered = answered(read);
              } on Object catch (error, stackTrace) {
                first.completeError(error, stackTrace);
                return;
              }
              if (isAnswered) {
                first.complete((
                  events: events,
                  timedOut: false,
                  noRelays: false,
                ));
              } else if (--unanswered == 0) {
                first.complete((
                  events: events,
                  timedOut: true,
                  noRelays: noRelays,
                ));
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!first.isCompleted) first.completeError(error, stackTrace);
            },
          )
          .ignore();
    }
    try {
      return await first.future;
    } finally {
      sharedScope.end();
      freshScope.end();
    }
  }

  /// Runs [read] in [scope], which also ends when the caller's scope does.
  static Future<T> _inScope<T>(ReadScope scope, Future<T> Function() read) {
    final leaveParent = ReadScope.current?.onEnd(scope.end);
    return scope.run(read).whenComplete(() => leaveParent?.call());
  }

  /// `CLOSED` categories [isSettledByRefusals] never settles on: `error` and
  /// `other` may be transient, and `auth-required` asks for NIP-42 rather than
  /// answering, so the gate may open moments later once a remote signer
  /// produces the signature.
  static const Set<String> _deferredConfirmationRefusalCategories = {
    'auth-required',
    'error',
    'other',
  };

  /// Whether [result] ended on refusals a retry would not change while a
  /// non-cache relay answered, with no relay still unanswered.
  ///
  /// What [queryEventsDetailed] settles on when told to with
  /// `acceptRelayClosedWhenOthersAnswered`, for a caller of [readEvents].
  static bool isSettledByRefusals(QueryResult result) =>
      result.endedBy == QueryEnd.relayClosed &&
      result.answeredNetworkRelayCount > 0 &&
      result.unansweredRelayCount == 0 &&
      result.rateLimitedRelayCount == 0 &&
      !result.closedRelayReasons.values.any(
        _deferredConfirmationRefusalCategories.contains,
      );

  /// Reads the events [filters] match and reports how the read ended.
  ///
  /// Runs the same read as [queryEventsDetailed] and [queryEvents] — cache
  /// and WebSocket, merged — but keeps the outcome instead of reducing it to
  /// two flags. [QueryResult.endedBy] says how the read ended, and
  /// [QueryResult.possiblyCapped] / [QueryResult.confirmedExhaustive] how
  /// complete the relays' answer was.
  ///
  /// Every field except [QueryResult.events] describes the **network leg
  /// only**. A cached row merged into
  /// [QueryResult.events] can never make a read the relays did not finish
  /// look finished.
  ///
  /// A read the relays were never asked at all is reported as the nearest
  /// thing they could have said: a disposed client as [QueryEnd.noRelay]; a
  /// query pool that closed mid-call, or a pool slot that never arrived, as
  /// [QueryEnd.deadline]. Every other read reports how the relay pool's own
  /// read ended, including one this client believed had no relay connected —
  /// `queryEventsDetailed`'s `noRelays` flag is what carries that belief.
  /// [maxCollectedEvents] and [maxCollectedBytes] optionally bound the SDK
  /// network collector. Use [useCache] false for a bounded returned batch;
  /// excess network events are discarded and reported as possibly capped.
  ///
  /// [preserveAllPageEvents] skips the final merged-result limit, retaining
  /// every unique page row. Relay evidence still describes only the network;
  /// cached events must never determine a history cursor. Collection budgets
  /// are unchanged.
  ///
  /// [silentRelayTimeout] works as on [queryEventsDetailed], and throws the
  /// same [ArgumentError] when it is not positive.
  Future<QueryResult> readEvents(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth = false,
    bool useCache = true,
    bool useQueryPool = true,
    Duration timeout = const Duration(seconds: 5),
    bool requireAllRelaysSettled = false,
    Duration? silentRelayTimeout,
    int? maxCollectedEvents,
    int? maxCollectedBytes,
    bool preserveAllPageEvents = false,
    QueryPriority? priority,
  }) {
    Future<QueryResult> read() async {
      final (:result, timedOut: _, noRelays: _) = await _read(
        filters,
        subscriptionId: subscriptionId,
        tempRelays: tempRelays,
        relayTypes: relayTypes,
        sendAfterAuth: sendAfterAuth,
        useCache: useCache,
        useQueryPool: useQueryPool,
        timeout: timeout,
        requireAllRelaysSettled: requireAllRelaysSettled,
        silentRelayTimeout: silentRelayTimeout,
        maxCollectedEvents: maxCollectedEvents,
        maxCollectedBytes: maxCollectedBytes,
        preserveAllPageEvents: preserveAllPageEvents,
        priority: priority,
      );
      return result;
    }

    if (!requireAllRelaysSettled || !relayTypes.contains(RelayType.normal)) {
      return read();
    }
    return _readWithOwnRelays(
      filters,
      read: read,
      amend: (result, {required finished, earlier}) => _amendQueryResult(
        result,
        events: _mergeEvents(
          earlier?.events ?? const [],
          result.events,
          limit: !preserveAllPageEvents && filters.length == 1
              ? filters.single.limit
              : null,
        ),
        finished: finished,
      ),
    );
  }

  static QueryResult _amendQueryResult(
    QueryResult result, {
    required List<Event> events,
    required bool finished,
  }) => QueryResult(
    events: events,
    endedBy: finished || !result.isComplete
        ? result.endedBy
        : QueryEnd.deadline,
    answeredNetworkRelayCount: result.answeredNetworkRelayCount,
    answeredRelays: result.answeredRelays,
    unsentNetworkRelayCount: result.unsentNetworkRelayCount,
    unansweredRelayCount: result.unansweredRelayCount,
    rateLimitedRelayCount: result.rateLimitedRelayCount,
    closedRelayReasons: result.closedRelayReasons,
    relays: result.relays,
    cappedWithoutEvents: result.cappedWithoutEvents,
    authRestrictedRelays: result.authRestrictedRelays,
    moreRelays: result.moreRelays,
    sentTo: result.sentTo,
    possiblyCapped: result.possiblyCapped,
    hasCapEvidence: result.hasCapEvidence,
    confirmedExhaustive: finished && result.confirmedExhaustive,
  );

  /// Reads the current version of one replaceable or addressable event:
  /// [kind] and [pubkey], plus [dTag] for an addressable kind.
  ///
  /// Build a replacement on this read and nothing else. Publishing a
  /// replaceable event replaces it whole, so a replacement built from a read
  /// that missed a relay deletes whatever only that relay held (#11317).
  ///
  /// * [CurrentVersionFound]: every relay the user publishes to, and each of
  ///   [extraRelays], answered, and its event is the newest version any of
  ///   them holds.
  /// * [CurrentVersionAbsent]: every one of them answered with nothing.
  /// * [CurrentVersionFailed]: a relay did not answer — it stayed silent,
  ///   refused, dropped, could not be reached, ran out of time, or declared
  ///   it withheld events — even if another relay returned a version. Do not
  ///   publish. It names the relays with missing or incomplete answers, or
  ///   none when [ownRelayList] could not be looked up or the relays saved on
  ///   this device are not loaded yet.
  ///
  /// [extraRelays] names relays outside the user's set that the replacement
  /// will also go to, such as the indexers a relay list is published to. A
  /// publish replaces whatever each relay it reaches holds, so their answers
  /// are needed too.
  ///
  /// It asks relays only: a cached copy the relays no longer hold must never
  /// become the base of a republish. A version counts only when it matches
  /// the address exactly and is validly signed by [pubkey], whatever a relay
  /// sent or whether the pool checked signatures.
  ///
  /// A first read that leaves a relay unanswered, or finishes without one it
  /// needs, is asked once more over new connections with every such relay
  /// required ([queryEventsOnFreshConnections]): a relay busy behind a long
  /// replay on the shared connection still answers, and one that cannot be
  /// reached makes the read fail. Each read gets [timeout].
  ///
  /// Throws [ArgumentError] when [kind] is neither replaceable nor
  /// addressable, when an addressable kind has no [dTag] or an empty one,
  /// when a replaceable kind has one, or when [pubkey] is not a 64-character
  /// lowercase hex key. Each would read as absent and invite a replacement
  /// built from nothing: no `#d` filter matches a version without a `d` tag,
  /// and no event matches a key in another encoding.
  Future<CurrentVersionRead> readCurrentVersion({
    required int kind,
    required String pubkey,
    String? dTag,
    List<String> extraRelays = const [],
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final addressable = EventKind.isParameterizedReplaceable(kind);
    if (!addressable && !EventKind.isReplaceable(kind)) {
      throw ArgumentError.value(kind, 'kind', 'is not replaceable');
    }
    if (addressable && (dTag == null || dTag.isEmpty)) {
      throw ArgumentError.value(
        dTag,
        'dTag',
        'an addressable kind needs a non-empty one',
      );
    }
    if (!addressable && dTag != null) {
      throw ArgumentError.value(dTag, 'dTag', 'a replaceable kind has none');
    }
    if (!_lowercaseHexKey.hasMatch(pubkey)) {
      throw ArgumentError.value(pubkey, 'pubkey', 'is not a lowercase hex key');
    }
    // No `limit`: on a one-filter read the client keeps only the newest
    // `created_at`, which would drop a same-second rival before the lowest-id
    // tie-break and a valid version hidden behind an invalid one.
    final filter = Filter(
      kinds: [kind],
      authors: [pubkey],
      d: dTag == null ? null : [dTag],
    );
    if (_readsOwnReplaceables([filter]) && !(await _joinOwnRelays()).listed) {
      return const CurrentVersionFailed(noRelay: true);
    }
    // Read again after every step: a relay can join while one is running.
    List<String> requiredRelays() => {
      ..._relayManager.configuredRelays,
      ...extraRelays,
    }.toList();
    final (result: first, timedOut: _, noRelays: _) = await _read(
      [filter],
      subscriptionId: null,
      tempRelays: extraRelays.isEmpty ? null : extraRelays,
      relayTypes: RelayType.all,
      sendAfterAuth: false,
      useCache: false,
      useQueryPool: true,
      requireAllRelaysSettled: true,
      timeout: timeout,
    );
    // A NIP-67 auth or more hint explicitly says the relay may be holding
    // back matching events, even when it sent EOSE.
    if (first.isComplete &&
        first.authRestrictedRelays.isEmpty &&
        first.moreRelays.isEmpty &&
        _unansweredOf(requiredRelays(), first.answeredRelays).isEmpty) {
      return _newestVersionOf(first.events, dTag);
    }
    final asked = requiredRelays();
    final retry = await _readOnFreshConnections(
      [filter],
      timeout: timeout,
      requiredRelays: asked,
    );
    final unanswered = [
      ...retry.unansweredRelays,
      ..._unansweredOf(requiredRelays(), [...asked, ...retry.answeredRelays]),
    ];
    if (retry.noRelays ||
        retry.timedOut ||
        unanswered.isNotEmpty ||
        retry.incompleteRelays.isNotEmpty) {
      final silent = unanswered.map(_endpointForLog).join(', ');
      final incomplete = retry.incompleteRelays.map(_endpointForLog).join(', ');
      final why = retry.noRelays
          ? 'no relay took the read'
          : [
              if (silent.isNotEmpty) 'no answer from $silent',
              if (incomplete.isNotEmpty) 'incomplete answer from $incomplete',
              if (silent.isEmpty && incomplete.isEmpty)
                'time ran out while checking the answers',
            ].join(', ');
      Log.warning(
        'Current version of kind $kind'
        '${dTag == null ? '' : ' (d=$dTag)'} by ${pubkeyForLogs(pubkey)} '
        'is unknown: $why',
        name: 'NostrClient',
        category: LogCategory.relay,
      );
      return CurrentVersionFailed(
        noRelay: retry.noRelays,
        answeredRelays: retry.answeredRelays,
        unansweredRelays: unanswered,
        incompleteRelays: retry.incompleteRelays,
      );
    }
    return _newestVersionOf([...first.events, ...retry.events], dTag);
  }

  /// The newest version at the address among [events]: the latest
  /// `created_at`, then the lowest id (NIP-01), counting only events with a
  /// valid id and signature. The pool already dropped events off the filter,
  /// but it admits one whose any `d` tag matches, and the address is the
  /// first.
  static CurrentVersionRead _newestVersionOf(
    Iterable<Event> events,
    String? dTag,
  ) {
    Event? newest;
    for (final event in events) {
      if (dTag != null && event.dTagValue != dTag) continue;
      if (newest != null && !_isNewerVersion(event, newest)) continue;
      // The pool marks only a signature it verified; check every other one.
      if (!event.isValid || !(event.hasVerifiedSignature || event.isSigned)) {
        continue;
      }
      newest = event;
    }
    return newest == null
        ? const CurrentVersionAbsent()
        : CurrentVersionFound(newest);
  }

  static bool _isNewerVersion(Event candidate, Event current) =>
      candidate.createdAt != current.createdAt
      ? candidate.createdAt > current.createdAt
      : candidate.id.compareTo(current.id) < 0;

  static final RegExp _lowercaseHexKey = RegExp(r'^[0-9a-f]{64}$');

  /// Zone key [observeSkippedReads] puts its listener under.
  static final Object _skippedReadListenerKey = Object();

  /// Runs [body], telling [onSkipped] why each read started inside it was
  /// skipped on this device without reaching any relay.
  ///
  /// That covers a read that found the query pool closing, and one no
  /// query-pool slot reached before its network window. Both report like a
  /// read the relays left unfinished — `timedOut` for a full-settlement
  /// caller, [QueryEnd.deadline] from [readEvents] — so a caller that logs
  /// why a read was inconclusive cannot otherwise tell a local queue from a
  /// relay that did not answer, and blames the relay (#10004). This rides
  /// the zone rather than a new field on every result type and every caller
  /// and test that builds one.
  ///
  /// Only reads started inside [body]'s own call chain report here; the
  /// innermost observer wins when they nest. A paged walk ([readAllEvents])
  /// ends through its own exits and is not reported.
  static Future<T> observeSkippedReads<T>(
    Future<T> Function() body, {
    required void Function(String reason) onSkipped,
  }) => runZoned(body, zoneValues: {_skippedReadListenerKey: onSkipped});

  /// Runs the one read behind [readEvents], [queryEventsDetailed] and
  /// [queryEvents].
  ///
  /// `timedOut` is [QueryResult.endedBy] plus the one case it cannot express:
  /// a read that ends [QueryEnd.noRelay] at or after the deadline had a relay
  /// still holding the REQ when the deadline fired, so it timed out too. A
  /// read skipped because the query pool closed keeps the flag it has always
  /// reported instead — see that branch.
  ///
  /// `noRelays` adds what [QueryResult.endedBy] deliberately leaves out: a
  /// pre-flight snapshot with no connected relay proves this client asked
  /// nothing, even when the read the pool ran still ended some other way.
  Future<({QueryResult result, bool timedOut, bool noRelays})> _read(
    List<Filter> filters, {
    required String? subscriptionId,
    required List<String>? tempRelays,
    required List<int> relayTypes,
    required bool sendAfterAuth,
    required bool useCache,
    required bool useQueryPool,
    required Duration timeout,
    required bool requireAllRelaysSettled,
    Duration? silentRelayTimeout,
    int? maxCollectedEvents,
    int? maxCollectedBytes,
    bool preserveAllPageEvents = false,
    QueryPriority? priority,
  }) async {
    final startedAt = clock.now();
    final effectivePriority = priority ?? currentNostrQueryPriority();
    final scope = ReadScope.current;
    // A disposed client's query pool is closed; querying it is a no-op
    // rather than an error. This is the common case (checked upfront to
    // skip pointless cache/reconnect work below) — the narrower re-check
    // right before `withResource` (see below) closes the residual race
    // where dispose() runs during the awaits in between. See #5952.
    if (_isDisposed) {
      const skipped = QueryResult(events: [], endedBy: QueryEnd.noRelay);
      _reportQueryCompletion(
        filters: filters,
        endedBy: skipped.endedBy,
        reason:
            'the client was disposed before the read started, so no '
            'relay was asked',
        events: 0,
        startedAt: startedAt,
      );
      return (result: skipped, timedOut: false, noRelays: true);
    }

    // One deadline for the whole call, spent by every awaited step below.
    // Without it `timeout` bounds only the websocket leg while the cache read,
    // the reconnect and the pool wait run unbounded beside it — so a caller
    // that asked for 5s could wait 48s (#7091). This mirrors the same
    // discipline `Nostr.queryEventsDetailed` already applies one layer down.
    final deadline = startedAt.add(timeout);
    // Preserve one relay settle window for the network leg without extending
    // the caller's end-to-end deadline.
    final networkReservation = timeout < RelayPool.querySettleWindow
        ? timeout
        : RelayPool.querySettleWindow;
    final preparationDeadline = deadline.subtract(networkReservation);
    Duration remainingTimeout() {
      final remaining = deadline.difference(clock.now());
      return remaining.isNegative ? Duration.zero : remaining;
    }

    Duration remainingPreparationTime() {
      final remaining = preparationDeadline.difference(clock.now());
      return remaining.isNegative ? Duration.zero : remaining;
    }

    final effectiveTempRelays = _allowedRelays(tempRelays);
    final cacheResults = <Event>[];

    // 1. Get cache results (don't return early - we'll merge with network)
    //
    // Held to the same filter as the network leg. The local store is not an
    // admission oracle: its rows are remote-sourced, several writers put them
    // there without ever seeing this filter, and rows written by a build that
    // predates the gate are still inside the cache TTL. The DAO's SQL narrows
    // on most dimensions but not all — an empty-but-non-null list emits no
    // condition at all, where `checkEvent` matches nothing — so relying on
    // SQL/`checkEvent` parity would rest a boundary on a cross-package
    // coincidence neither side declares.
    final dao = _nostrEventsDao;
    if (useCache && dao != null && filters.length == 1) {
      try {
        cacheResults.addAll(
          _eventsMatchingAnyFilter(
            await dao
                .getEventsByFilter(filters.first)
                .timeout(
                  remainingPreparationTime(),
                ),
            filters,
          ),
        );
      } on TimeoutException {
        // The local read outlived the caller's budget. Cache is an
        // accelerator, never the answer, so proceed without it.
      }
    }

    // 2. Query via WebSocket.
    // A cold query — e.g. the DM history drain firing before the relay
    // pool has finished connecting — would otherwise short-circuit to an
    // empty result (RelayPool completes immediately when no relay accepts
    // the REQ). Reconnect first, mirroring publish()/subscribe(). See #5202.
    //
    // A temp relay outside the pool answers on its own socket, so a lookup
    // that names one keeps its no-wait path. A temp relay that IS a pool
    // member does not: RelayPool resolves it to the pooled relay object, and
    // with the pool disconnected and its own redial up to minutes away, nobody
    // takes the REQ. The DM history drain dials the account's own kind-10050
    // inbox this way, and for a divine account that list is the pool itself —
    // so every page it issued into an idle pool failed within milliseconds as
    // "no relay answered", and the Retry that re-issued the same page could
    // never recover. See #8550.
    final canAnswerWithoutPool =
        _relayManager.connectedRelays.isEmpty &&
        _hasRelayOutsidePool(effectiveTempRelays);
    if (_relayManager.connectedRelays.isEmpty && !canAnswerWithoutPool) {
      try {
        await _unlessScopeEnds(
          retryDisconnectedRelays(),
          scope,
        ).timeout(remainingPreparationTime());
      } on TimeoutException {
        // Reconnecting is best-effort: query whatever came up in the budget
        // rather than spending the caller's whole timeout dialling hosts that
        // are not answering.
      }
    }
    // A pre-flight snapshot, so it can only catch the relayless case it can
    // see from here; the fan-out's own account of who took the REQ is folded
    // in below.
    final noConnectedRelays =
        _relayManager.connectedRelays.isEmpty && !canAnswerWithoutPool;
    final filtersJson = filters.map((f) => f.toJson()).toList();
    // The caller's own deadline, not a second budget beside it. Handing the
    // SDK the full `timeout` again let the outer one always win, and its
    // catch replaced a read that had already received hundreds of events with
    // an empty list — 594 delivered, 0 returned, on device (#6238). An
    // absolute deadline subsumes #9030's spend-what-is-left fix: it cannot
    // drift between being computed and being spent.
    Future<QueryResult> runWebSocketQuery() => _nostr.readEvents(
      filtersJson,
      id: subscriptionId,
      tempRelays: effectiveTempRelays,
      relayTypes: relayTypes,
      sendAfterAuth: sendAfterAuth,
      deadline: deadline,
      requireAllRelaysSettled: requireAllRelaysSettled,
      silentRelayTimeout: silentRelayTimeout,
      maxCollectedEvents: maxCollectedEvents,
      maxCollectedBytes: maxCollectedBytes,
    );

    // Always at least the grace from now: a read whose budget is already
    // spent still needs a moment to hand back what it holds.
    Duration overrunBackstop() =>
        remainingTimeout() + _websocketLegOverrunGrace;

    Future<QueryResult> runPooledWebSocketQuery(
      PriorityQueryPool pool,
    ) async {
      final lease = pool.request(priority: effectivePriority);
      PriorityPoolResource? resource;
      try {
        resource = await _unlessScopeEnds(
          lease.future,
          scope,
        ).timeout(remainingPreparationTime());
      } on TimeoutException {
        lease.cancel();
        throw const _QueryPoolWaitExpired();
      }
      if (resource == null) {
        lease.cancel();
        throw const _ReadEndedWhileQueued();
      }
      // dispose() can run while this read is queued, and a closed pool still
      // wakes queued requests. Asking the relays now would put a REQ on a
      // client that is tearing down and hold dispose() for the whole read, so
      // it ends as a read that found the pool closed.
      if (_queryPool.isClosed) {
        resource.release();
        throw const _QueryPoolClosedWhileQueued();
      }
      try {
        return await runWebSocketQuery().timeout(overrunBackstop());
      } finally {
        resource.release();
      }
    }

    // Throttle concurrent one-shot REQs so high fan-out (a profile with many
    // videos → per-item like-count/badge/profile/repost fetches) can't trip a
    // relay's "too many concurrent REQs" limit. `withResource` releases the
    // slot when the (time-bounded) query completes, so it can't leak.
    //
    // Re-check the pool's own closed state immediately before the query,
    // independent of `useQueryPool`: dispose() can run during the awaits
    // above, and `_queryPool.close()` flips `isClosed` before `_isDisposed`
    // is set (dispose() closes the pool first), so it's a reliable
    // dispose-in-progress sentinel for every path. That includes reads bound
    // for [_outsidePoolQueryPool], which dispose() closes only after this one,
    // so a read that passes this check never finds its own pool closed. The
    // non-pooled path (`queryUsers`, `useQueryPool: false`) matters here too:
    // a query that fell through after `_nostr.close()` would re-open fresh
    // WebSockets to the NIP-50 search relays and leak temp relays nothing
    // would clean up.
    // This check-then-call has no await before the query, so it closes the
    // race rather than narrowing it. See #5952.
    // What a read the relay pool never finished hands back, overwritten by
    // the pool's own answer whenever there was one.
    var network = const QueryResult(events: [], endedBy: QueryEnd.deadline);
    // Set only while the relay pool never saw this read, which is what
    // decides who owes the read its one `queryCompletion` line.
    String? skippedReason;
    bool? timedOutOverride;
    const poolClosedReason =
        'the query pool closed mid-call, so the read was skipped';
    if (_queryPool.isClosed) {
      // Nothing was asked of the relays here, which is a different thing from
      // their having nothing. A display read is content to fall back on cache;
      // a full-settlement caller is about to replace what it read, so it gets
      // the same inconclusive answer a relay that never settled would give.
      // That split is what `timedOut` has always carried here, and it is the
      // one place it and `endedBy` disagree on purpose: the read itself never
      // ran, whoever was asking.
      skippedReason = poolClosedReason;
      timedOutOverride = requireAllRelaysSettled;
    } else {
      try {
        network = useQueryPool
            ? await runPooledWebSocketQuery(
                _asksOnlyRelaysOutsidePool(effectiveTempRelays, relayTypes)
                    ? _outsidePoolQueryPool
                    : _queryPool,
              )
            : await runWebSocketQuery().timeout(overrunBackstop());
      } on _QueryPoolClosedWhileQueued {
        // Nothing was asked here either, so it answers as the check above.
        skippedReason = poolClosedReason;
        timedOutOverride = requireAllRelaysSettled;
      } on _ReadEndedWhileQueued {
        // Unlike a closing pool, this is no answer for a display read either:
        // it reports `timedOut` as the same read ended in flight does, so a
        // caller that memoizes an empty answer does not keep this one.
        skippedReason =
            'its owner ended its reads while it waited for a query-pool '
            'slot, so the read was skipped';
      } on _QueryPoolWaitExpired {
        // `Pool`'s own `timeout:` cannot express the acquisition half: it is
        // an inactivity timer reset on every acquire and release, so a busy
        // pool resets it forever while one waiter starves.
        skippedReason =
            'no query-pool slot arrived before the reserved network window, '
            'so the read was skipped';
      } on TimeoutException {
        // The read outlived its own deadline by the whole grace period. The
        // relay pool saw it and files its own line when it concludes, so the
        // inconclusive default above is the whole answer here.
      }
    }
    final websocketEvents = _eventsMatchingAnyFilter(network.events, filters);

    // Recorded first, so a copy the same read returned is not cached either.
    websocketEvents
        .where((event) => event.kind == EventKind.eventDeletion)
        .forEach(_rememberTombstones);

    // Cache websocket results (fire-and-forget)
    final cacheable = websocketEvents
        .where((event) => !_shouldSkipAutoCache(event))
        .toList();
    if (cacheable.isNotEmpty) {
      _writeCacheInBackground(
        'cache query results',
        () => _nostrEventsDao?.upsertEventsBatch(cacheable),
      );
    }

    // Merge cache + websocket and return (respecting original limit)
    // Only apply limit when using a single filter - with multiple filters,
    // each filter has its own limit and we shouldn't restrict the combined
    // result set (e.g., getVideosByAddressableIds sends N filters with limit=1
    // each, expecting N results total).
    final limit = !preserveAllPageEvents && filters.length == 1
        ? filters.first.limit
        : null;
    final events = _mergeEvents(cacheResults, websocketEvents, limit: limit);

    // How the read ended is the network leg's own account of it, whatever the
    // pre-flight snapshot said: a read whose relays answered did not end
    // `noRelay` just because a stale snapshot listed none. The completeness
    // flags are its own too — a cached row is not an answer from a relay.
    final result = QueryResult(
      events: events,
      endedBy: network.endedBy,
      answeredNetworkRelayCount: network.answeredNetworkRelayCount,
      answeredRelays: network.answeredRelays,
      unsentNetworkRelayCount: network.unsentNetworkRelayCount,
      unansweredRelayCount: network.unansweredRelayCount,
      rateLimitedRelayCount: network.rateLimitedRelayCount,
      closedRelayReasons: network.closedRelayReasons,
      relays: network.relays,
      cappedWithoutEvents: network.cappedWithoutEvents,
      authRestrictedRelays: network.authRestrictedRelays,
      moreRelays: network.moreRelays,
      sentTo: network.sentTo,
      possiblyCapped: network.possiblyCapped,
      hasCapEvidence: network.hasCapEvidence,
      confirmedExhaustive: network.confirmedExhaustive,
    );

    // The relay pool files a line for every read it saw that ended worth one,
    // so the client owes one only for the reads the pool never saw — all of
    // which end `noRelay` or `deadline`, so all of them are worth a line.
    if (skippedReason != null) {
      _reportQueryCompletion(
        filters: filters,
        endedBy: result.endedBy,
        reason: skippedReason,
        events: events.length,
        startedAt: startedAt,
      );
      final onSkipped = Zone.current[_skippedReadListenerKey];
      if (onSkipped is void Function(String)) {
        try {
          onSkipped(skippedReason);
        } on Object catch (e, st) {
          // Diagnostics only: the read already ended, and a listener that
          // throws must not turn its answer into an error.
          Log.warning(
            'A skipped-read listener threw',
            name: 'NostrClient',
            category: LogCategory.relay,
            error: e,
            stackTrace: st,
          );
        }
      }
    }

    return (
      result: result,
      // The snapshot still carries the legacy flag: it proves this client
      // asked nothing, which an empty answer alone cannot say.
      noRelays: noConnectedRelays || network.endedBy == QueryEnd.noRelay,
      timedOut:
          timedOutOverride ??
          (requireAllRelaysSettled
              ? !network.isComplete
              : network.endedBy == QueryEnd.deadline ||
                    // A read no relay took, ending at or after the deadline,
                    // had a relay still holding the REQ when the deadline
                    // fired.
                    (network.endedBy == QueryEnd.noRelay &&
                        !clock.now().isBefore(deadline))),
    );
  }

  /// Queries events with given filters
  ///
  /// Query flow: **Cache + WebSocket**
  ///
  /// If [useCache] is `true` and cache is available, checks local cache first.
  /// Then queries via WebSocket and merges results.
  ///
  /// Results from websocket are cached for future queries, except ephemeral
  /// gift wraps (kind 21059).
  ///
  /// A read that stops before it finishes — [timeout] elapsing, a relay
  /// closing the subscription, or a socket dropping — still returns whatever
  /// events had already arrived, merged with the cache, rather than an empty
  /// list; the returned list alone does not say whether the read finished.
  /// Use [readEvents] for the full [QueryResult], or [queryEventsDetailed]
  /// for a lighter timed-out/no-relays summary. Use [readAllEvents] to walk
  /// every event a filter matches across many pages instead of one capped
  /// read.
  ///
  /// Calling this on a disposed client is a no-op that returns an empty
  /// list. If the client is disposed while a call is in flight, the
  /// network query is skipped and only cached results are returned.
  Future<List<Event>> queryEvents(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth = false,
    bool useCache = true,
    bool useQueryPool = true,
    Duration timeout = const Duration(seconds: 5),
    QueryPriority? priority,
  }) async {
    final result = await queryEventsDetailed(
      filters,
      subscriptionId: subscriptionId,
      tempRelays: tempRelays,
      relayTypes: relayTypes,
      sendAfterAuth: sendAfterAuth,
      useCache: useCache,
      useQueryPool: useQueryPool,
      timeout: timeout,
      priority: priority,
    );
    return result.events;
  }

  /// Reads what the local cache holds for [filter], asking no relay.
  ///
  /// For showing something at once while [queryEvents] runs. An empty answer
  /// means nothing is saved here, never that nothing exists. Empty too on a
  /// disposed client and on one without a cache.
  Future<List<Event>> readCachedEvents(Filter filter) async {
    final dao = _nostrEventsDao;
    if (_isDisposed || dao == null) return const [];
    return _eventsMatchingAnyFilter(await dao.getEventsByFilter(filter), [
      filter,
    ]);
  }

  /// Reads every event [filter] matches, a page of [pageSize] at a time,
  /// walking back through the relays' history.
  ///
  /// Unlike [readEvents] this never reads or writes the local cache: the walk
  /// asks the relays for everything they hold, and a cached row can neither
  /// extend nor confirm that. Every page requires full relay settlement, so
  /// [PagedQueryResult.isComplete] means the relays that took part said they
  /// had nothing older left — see `Nostr.readAllEvents` for the four cases
  /// that can still lose events while reporting complete. Check
  /// [PagedQueryResult.missedReadableRelay] when every readable relay must
  /// participate.
  ///
  /// [timeout] bounds the whole walk, including the waits before page 1, and
  /// defaults to two minutes because the walk holds a query-pool slot for all
  /// of it. A walk large enough to need longer should pass a bigger budget
  /// explicitly; an explicit null asks for no overall bound at all, leaving
  /// [maxPages] and [pageTimeout] as the only ceiling. The walk stops
  /// [PagedQueryResult.isComplete] `false` with what it collected when a page
  /// does not settle.
  /// [tempRelays] also lets public reads run before account relays initialize;
  /// like every other read leg, relays outside the environment are dropped.
  /// With [relayTypes] of just [RelayType.temp] the walk asks them alone. A
  /// relay that fails a page ends the walk for every relay in it, so a caller
  /// that needs what each relay holds walks them one by one.
  Future<PagedQueryResult> readAllEvents(
    Filter filter, {
    int pageSize = 500,
    int maxPages = 50,
    Duration pageTimeout = const Duration(seconds: 10),
    Duration? timeout = const Duration(minutes: 2),
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    QueryPriority? priority,
  }) async {
    final startedAt = clock.now();
    final effectivePriority = priority ?? currentNostrQueryPriority();
    final deadline = timeout == null ? null : startedAt.add(timeout);
    // With no overall deadline, one page's budget bounds each step that has
    // to settle before the walk can start.
    Duration budget() {
      if (deadline == null) return pageTimeout;
      final remaining = deadline.difference(clock.now());
      return remaining.isNegative ? Duration.zero : remaining;
    }

    PagedQueryResult stopped(QueryEnd stoppedBy, String reason) {
      _reportQueryCompletion(
        filters: [filter],
        endedBy: stoppedBy,
        reason: reason,
        events: 0,
        startedAt: startedAt,
      );
      return PagedQueryResult(
        events: const [],
        isComplete: false,
        pages: 0,
        stoppedBy: stoppedBy,
      );
    }

    if (_isDisposed) {
      return stopped(
        QueryEnd.noRelay,
        'the client was disposed before the walk started, so no relay was '
        'asked',
      );
    }

    // The pager follows the relays that answered page 1, and stops the walk
    // incomplete when one joins later or drops out. A cold start whose
    // sockets come up during page 2 would therefore end after two pages, so
    // the relay set is settled first — by the same reconnect a one-shot read
    // uses, and then by the wait for a query slot.
    if (_relayManager.connectedRelays.isEmpty) {
      try {
        await retryDisconnectedRelays().timeout(budget());
      } on TimeoutException {
        // Best-effort, as in a one-shot read: walk whatever came up rather
        // than spending the budget dialling hosts that are not answering.
      }
    }

    if (_queryPool.isClosed) {
      return stopped(
        QueryEnd.deadline,
        'the query pool closed mid-walk, so no page was opened',
      );
    }
    // One slot for the walk rather than one per page: the pager owns its page
    // loop, and a walk issues one REQ at a time, so holding the slot bounds
    // this client's concurrent REQs exactly as a one-shot read does.
    final lease = _queryPool.request(priority: effectivePriority);
    PriorityPoolResource resource;
    try {
      resource = await lease.future.timeout(budget());
    } on TimeoutException {
      lease.cancel();
      return stopped(
        QueryEnd.deadline,
        'no query-pool slot arrived inside the budget, so no page was opened',
      );
    }
    if (_queryPool.isClosed) {
      resource.release();
      return stopped(
        QueryEnd.deadline,
        'the query pool closed mid-walk, so no page was opened',
      );
    }
    try {
      final walked = await _nostr.readAllEvents(
        filter.toJson(),
        pageSize: pageSize,
        maxPages: maxPages,
        pageTimeout: pageTimeout,
        deadline: deadline,
        tempRelays: _allowedRelays(tempRelays),
        relayTypes: relayTypes,
      );
      // Relay-supplied events are held to the filter here as they are on
      // every other read leg. How the walk went is the pager's own account of
      // it — its per-relay tallies counted the events as they arrived, so
      // re-deriving that from what survives the filter would report a walk
      // that never happened.
      return PagedQueryResult(
        events: _eventsMatchingAnyFilter(walked.events, [filter]),
        isComplete: walked.isComplete,
        pages: walked.pages,
        missedReadableRelay: walked.missedReadableRelay,
        stoppedBy: walked.stoppedBy,
      );
    } finally {
      resource.release();
    }
  }

  /// Files the one [RelayDiagnosticSite.queryCompletion] line a read owes when
  /// the relay pool never saw it — every read the pool did see it files for
  /// itself.
  ///
  /// [reason] is the whole explanation and reads as one clause, since what
  /// stopped the read differs by exit. Beside it the line carries the end
  /// reason, the event count, the elapsed time and each filter's kinds and
  /// limit — never a pubkey, an event id, or a filter's `ids`, `authors` or
  /// tag values.
  ///
  /// Every line here is filed under one relay url, and the diagnostics
  /// adapter rate-limits per relay, site and level, so they all share one
  /// bucket: three a minute, then a suppression summary. A cold start that
  /// skips many reads at once surfaces the first three and a count, not one
  /// line per read.
  void _reportQueryCompletion({
    required List<Filter> filters,
    required QueryEnd endedBy,
    required String reason,
    required int events,
    required DateTime startedAt,
  }) {
    final sink = _relayManager.diagnosticsSink;
    if (sink == null) return;
    final elapsedMs = clock.now().difference(startedAt).inMilliseconds;
    emitRelayDiagnostic(
      sink,
      RelayDiagnostic(
        site: RelayDiagnosticSite.queryCompletion,
        // Every end the client files for itself is one the relays were never
        // asked about, which is the level the pool gives those too.
        level: RelayDiagnosticLevel.warning,
        relayUrl: RelayDiagnostic.clientScope,
        message:
            'Query ended ${endedBy.name} after ${elapsedMs}ms '
            '(events=$events): $reason; '
            'filters: ${filters.map(_describeFilter).join(', ')}',
      ),
    );
  }

  static String _describeFilter(Filter filter) {
    final kinds = filter.kinds;
    return '{kinds: ${kinds == null ? 'any' : '[${kinds.join(', ')}]'}, '
        'limit: ${filter.limit ?? 'none'}}';
  }

  /// Counts events matching the given filters using NIP-45 COUNT.
  ///
  /// This is more efficient than [queryEvents] when you only need the count,
  /// not the actual events.
  ///
  /// [timeout] bounds the whole call. When no relay took the COUNT, because
  /// the pool went idle or every relay dropped, the relays are redialled once
  /// and the COUNT is asked again within what is left of it.
  ///
  /// [CountResult.isComplete] is `false` when a relay timed out, refused with
  /// CLOSED or could not be sent the COUNT while another answered: the count
  /// is then a floor, to be shown but not cached.
  ///
  /// Throws [CountUnavailableException] when no relay answered. The count is
  /// then unknown, and no number is substituted for it.
  ///
  /// Example - Count followers:
  /// ```dart
  /// final result = await client.countEvents([
  ///   Filter(kinds: [3], p: [pubkey]),
  /// ]);
  /// print('Follower count: ${result.count}');
  /// ```
  ///
  /// Example - Count reactions on an event:
  /// ```dart
  /// final result = await client.countEvents([
  ///   Filter(kinds: [7], e: [eventId]),
  /// ]);
  /// print('Reaction count: ${result.count}');
  /// ```
  Future<CountResult> countEvents(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final deadline = clock.now().add(timeout);
    Duration remainingTimeout() {
      final remaining = deadline.difference(clock.now());
      return remaining.isNegative ? Duration.zero : remaining;
    }

    final effectiveTempRelays = _allowedRelays(tempRelays);
    final filtersJson = filters.map((f) => f.toJson()).toList();
    Future<CountResponse> askRelays(Duration budget) => _nostr.countEvents(
      filtersJson,
      id: subscriptionId,
      tempRelays: effectiveTempRelays,
      relayTypes: relayTypes,
      timeout: budget,
    );

    try {
      CountResponse response;
      try {
        response = await askRelays(timeout);
      } on CountNotSentException catch (e) {
        // No relay took the COUNT, so the pool is idle or down. Redial once,
        // as queries do, and ask again within what is left of the budget.
        var deadlineExpired = false;
        try {
          await retryDisconnectedRelays().timeout(
            remainingTimeout(),
            onTimeout: () {
              deadlineExpired = true;
            },
          );
        } on TimeoutException {
          // An independently thrown reconnect timeout may leave caller budget.
        }
        if (deadlineExpired || remainingTimeout() == Duration.zero) {
          throw CountUnavailableException(e.reason);
        }
        response = await askRelays(remainingTimeout());
      }

      return CountResult(
        count: _normalizeRelayCount(response.count),
        approximate: response.approximate,
        isComplete: response.isComplete,
      );
    } on CountNotSupportedException catch (e) {
      throw CountUnavailableException(e.reason);
    }
  }

  /// Fetches a single event by ID
  ///
  /// Query flow: **Cache → WebSocket**
  ///
  /// If [useCache] is `true` and cache is available, checks local cache first.
  /// Falls back to WebSocket query if cache miss.
  ///
  /// Results from websocket are cached for future queries, except ephemeral
  /// gift wraps (kind 21059).
  Future<Event?> fetchEventById(
    String eventId, {
    String? relayUrl,
    bool useCache = true,
  }) async {
    // 1. Check cache first
    final dao = _nostrEventsDao;
    if (useCache && dao != null) {
      final cached = await dao.getEventById(eventId);
      if (cached != null) {
        return cached;
      }
    }

    // 2. Query via WebSocket
    final targetRelays = relayUrl != null ? [relayUrl] : null;
    final filters = [
      Filter(ids: [eventId], limit: 1),
    ];
    final events = await queryEvents(
      filters,
      useCache: false, // Already checked cache above
      tempRelays: targetRelays,
    );
    if (events.isNotEmpty) {
      // queryEvents already persists fetched websocket events via
      // upsertEventsBatch, so avoid a redundant second write here.
      return events.first;
    }
    return null;
  }

  /// Fetches a profile (kind 0) by pubkey
  ///
  /// Query flow: **Cache → WebSocket**
  ///
  /// If [useCache] is `true` and cache is available, checks local cache first.
  /// Falls back to WebSocket query if cache miss.
  ///
  /// Results from websocket are cached for future queries.
  Future<Event?> fetchProfile(String pubkey, {bool useCache = true}) async {
    // 1. Check cache first
    final dao = _nostrEventsDao;
    if (useCache && dao != null) {
      final cached = await dao.getProfileByPubkey(pubkey);
      if (cached != null) {
        return cached;
      }
    }

    // 2. Query via WebSocket
    final filters = [
      Filter(authors: [pubkey], kinds: [EventKind.metadata], limit: 1),
    ];
    final events = await queryEvents(
      filters,
      useCache: false, // Already checked cache above
    );
    if (events.isNotEmpty) {
      // queryEvents already persists fetched websocket events via
      // upsertEventsBatch, so avoid a redundant second write here.
      return events.first;
    }
    return null;
  }

  /// Subscribes to events matching the given filters.
  ///
  /// Returns a broadcast stream of events. Anonymous subscriptions receive a
  /// fresh relay subscription every call so bounded query screens can
  /// re-enter safely after a previous listener was canceled. The returned
  /// stream is closed when its last listener cancels; call [subscribe] again
  /// instead of retaining and re-listening to the old stream.
  ///
  /// Set [closeOnEose] for bounded reads. Their stream closes when [onEose]
  /// would fire, and the relay subscription is released.
  ///
  /// A NIP-09 deletion request (kind 5) the subscription delivers removes the
  /// cached events its own signer wrote. Clear [handleDeletionRequests] for a
  /// subscription that reaches every account's requests: the caller still
  /// receives them, and they leave the shared cache alone.
  ///
  /// The stream emits a [RelaySubscriptionRefusedException] if every serving
  /// relay ends the REQ with `CLOSED` and no relay still connecting can take
  /// it.
  ///
  /// [onStoredEventsEnd] fires when every relay that can still send stored
  /// events has finished, with the number of events this subscription has
  /// received so far and the relays whose batch may have stopped at their
  /// result-size limit. A relay that drops before starting a batch does not
  /// hold it up, but can hold [onEose] for the pool's EOSE settle window.
  /// [onStoredEventsStart] fires when a relay sends them again, after a
  /// reconnect or a REQ re-sent after AUTH. See
  /// [Subscription.onStoredEventsEnd].
  /// Like [onEose], both belong to the call that opens the subscription: a
  /// call that gets an already-open [subscriptionId]'s stream back does not
  /// register them.
  Stream<Event> subscribe(
    List<Filter> filters, {
    String? subscriptionId,
    List<String>? tempRelays,
    List<String>? targetRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth = false,
    void Function()? onEose,
    bool closeOnEose = false,
    bool handleDeletionRequests = true,
    void Function()? onStoredEventsStart,
    void Function(StoredEventsEnd end)? onStoredEventsEnd,
    void Function(SubscriptionCoverage coverage)? onCoverageChanged,
  }) {
    final effectiveTempRelays = _allowedRelays(tempRelays);
    final effectiveTargetRelays = _allowedRelays(targetRelays);
    final id = subscriptionId ?? StringUtil.rndSecureNameStr(16);

    // Explicit subscription IDs are caller-owned. Preserve their sharing
    // semantics so manual unsubscribe call sites keep working as before.
    if (subscriptionId != null &&
        _subscriptionStreams.containsKey(id) &&
        !_subscriptionStreams[id]!.isClosed) {
      return _subscriptionStreams[id]!.stream;
    }

    // Ensure relays are connected before subscribing
    if (_relayManager.connectedRelays.isEmpty) {
      unawaited(retryDisconnectedRelays());
    }

    late final StreamController<Event> controller;
    var effectiveId = id;

    void cleanupSubscription() {
      if (!_subscriptionStreams.containsKey(effectiveId)) return;
      _nostr.unsubscribe(effectiveId);
      _subscriptionStreams.remove(effectiveId);
      statisticsObserver?.onSubscriptionClosed(effectiveId);
      if (!controller.isClosed) {
        unawaited(controller.close());
      }
    }

    // Create new stream controller
    controller = StreamController<Event>.broadcast(
      onCancel: cleanupSubscription,
    );
    _subscriptionStreams[id] = controller;

    // Convert filters to JSON format expected by nostr_sdk
    final filtersJson = filters.map((f) => f.toJson()).toList();

    // Subscribe using nostr_sdk
    final actualId = _nostr.subscribe(
      filtersJson,
      (event) {
        // Handle NIP-09 deletion events by removing target events from DB
        if (event.kind == EventKind.eventDeletion) {
          if (handleDeletionRequests) {
            unawaited(_handleDeletionEvent(event).catchError((Object _) {}));
          }
        } else if (!_shouldSkipAutoCache(event)) {
          // Auto-cache non-deletion events (fire-and-forget)
          _writeCacheInBackground(
            'cache subscription event',
            () => _nostrEventsDao?.upsertEvent(event),
          );
        }

        if (!controller.isClosed) {
          controller.add(event);
        }

        statisticsObserver?.onEventReceived();
      },
      id: id,
      tempRelays: effectiveTempRelays,
      targetRelays: effectiveTargetRelays,
      relayTypes: relayTypes,
      sendAfterAuth: sendAfterAuth,
      onEose: () {
        onEose?.call();
        if (closeOnEose) cleanupSubscription();
      },
      onStoredEventsStart: onStoredEventsStart,
      onStoredEventsEnd: onStoredEventsEnd,
      onCoverageChanged: onCoverageChanged,
      onClosed: (reason) {
        if (!controller.isClosed) {
          controller.addError(RelaySubscriptionRefusedException(reason));
        }
        cleanupSubscription();
      },
    );

    // If nostr_sdk generated a different ID, update our mapping
    effectiveId = (actualId != id && actualId.isNotEmpty) ? actualId : id;
    if (effectiveId != id) {
      _subscriptionStreams.remove(id);
      _subscriptionStreams[effectiveId] = controller;
    }

    statisticsObserver?.onSubscriptionStarted(effectiveId);

    return controller.stream;
  }

  /// The relays whose stored batch for the live subscription
  /// [subscriptionId] has been judged possibly capped since its stored
  /// events last ended, without ending that phase; see
  /// [StoredEventsEnd.possiblyCappedRelays]. A subscriber that stops waiting
  /// for a slow relay reads this before acting on what has arrived.
  Map<String, int?> storedEventsPossiblyCapped(String subscriptionId) =>
      _nostr.storedEventsPossiblyCapped(subscriptionId);

  /// Unsubscribes from a subscription
  Future<void> unsubscribe(String subscriptionId) async {
    _nostr.unsubscribe(subscriptionId);
    final controller = _subscriptionStreams.remove(subscriptionId);
    if (controller != null && !controller.isClosed) {
      await controller.close();
    }
    statisticsObserver?.onSubscriptionClosed(subscriptionId);
  }

  /// Closes all subscriptions
  ///
  /// Properly awaits each subscription's stream controller closure to ensure
  /// all resources are cleaned up before returning.
  Future<void> closeAllSubscriptions() async {
    final subscriptionIds = _subscriptionStreams.keys.toList();
    for (final id in subscriptionIds) {
      await unsubscribe(id);
    }
  }

  /// Adds a relay connection
  ///
  /// Delegates to RelayManager for persistence and status tracking.
  Future<bool> addRelay(
    String relayUrl, {
    RelayAddSource source = RelayAddSource.automatic,
  }) async {
    return _relayManager.addRelay(relayUrl, source: source);
  }

  /// Adds multiple relay connections, all at once: a relay that is slow to
  /// connect keeps none of the others off the list.
  ///
  /// This should be called and awaited BEFORE calling initialize() to ensure
  /// all relays are connected before the client starts making requests.
  ///
  /// Returns the number of relays successfully added.
  Future<int> addRelays(
    List<String> relayUrls, {
    RelayAddSource source = RelayAddSource.automatic,
  }) async {
    final added = await Future.wait([
      for (final relayUrl in relayUrls) addRelay(relayUrl, source: source),
    ]);
    return added.where((connected) => connected).length;
  }

  /// Filters one-off [relays] (e.g. `targetRelays` / `tempRelays`) to those
  /// admissible in the current environment, using the same rule as
  /// [RelayManager.isRelayAllowed].
  ///
  /// Returns null when [relays] is null or nothing survives the filter, so the
  /// caller falls back to the already-env-locked connected pool rather than an
  /// ambiguous empty target list.
  List<String>? _allowedRelays(List<String>? relays) {
    if (relays == null) return null;
    final allowed = relays.where(_relayManager.isRelayAllowed).toList();
    return allowed.isEmpty ? null : allowed;
  }

  /// A test for whether a relay address is one of the pool's own relays.
  ///
  /// Compared on normalized URLs, since the pool stores them that way and a
  /// trailing slash must not make a pool member look like an outsider.
  bool Function(String url) _poolMembership() {
    final pooled = _relayManager.configuredRelays.toSet();
    return (url) => pooled.contains(normalizeRelayUrl(url) ?? url);
  }

  /// Whether [tempRelays] names at least one relay the pool does not own.
  ///
  /// Only such a relay can answer a fan-out while every pooled relay is
  /// disconnected: `RelayPool` hands a temp address that matches a pool
  /// member to the pooled relay object rather than opening a socket of its
  /// own.
  bool _hasRelayOutsidePool(List<String>? tempRelays) {
    if (tempRelays == null || tempRelays.isEmpty) return false;
    final isPoolMember = _poolMembership();
    return tempRelays.any((url) => !isPoolMember(url));
  }

  /// Whether a read over [tempRelays] and [relayTypes] asks no relay the pool
  /// owns: it asks temp relays alone, and none of them is a pool member.
  ///
  /// Such a read takes its slot from [_outsidePoolQueryPool] instead of
  /// [_queryPool]. The main pool exists to keep a burst of one-shot REQs from
  /// tripping a pooled relay's concurrent-REQ limit, and this read sends those
  /// relays nothing, so queueing it behind feed reads only starves it. A
  /// recipient-inbox lookup's 2s indexer leg got 1s to win a slot right after
  /// a publish, was skipped, and held the collaborator invite pending (#10004).
  /// A temp relay that IS a pool member resolves to the pooled socket (see
  /// [_hasRelayOutsidePool]), so naming one keeps the whole read in the pool.
  ///
  /// The reads that land there today are DmRepository's kind-10050 legs and
  /// its catch-up debt pages for an inbox relay outside the pool, which read
  /// one page at a time (#10192). Each kind-10050 leg takes one slot, fanning
  /// out to its relays, and a lookup runs at most one such leg at a time.
  /// Lookups are not deduplicated, so a send and a retry resolving the same
  /// recipient together hold a slot each. A send resolves every recipient at
  /// once against the same indexer, which is why they still share a bounded
  /// pool rather than going unthrottled.
  /// Collaborator invites (at most 5) fit in its [maxConcurrentQueries] slots
  /// while nothing else is resolving an inbox beside them. Past that the legs
  /// queue, and with a slow indexer the queued ones can miss their slot
  /// window and hold the send for a retry, as #10004 did before this pool. A
  /// group send to more members is the plain case; groups are behind a
  /// feature flag, so sizing for them is left to that work.
  bool _asksOnlyRelaysOutsidePool(
    List<String>? tempRelays,
    List<int> relayTypes,
  ) {
    if (tempRelays == null || tempRelays.isEmpty) return false;
    if (relayTypes.isEmpty ||
        relayTypes.any((type) => type != RelayType.temp)) {
      return false;
    }
    final isPoolMember = _poolMembership();
    return tempRelays.every((url) => !isPoolMember(url));
  }

  /// Removes a relay connection.
  ///
  /// User removals are remembered so automatic discovery does not re-add the
  /// relay. Automatic removals are only reconciliation cleanup.
  Future<bool> removeRelay(
    String relayUrl, {
    required RelayRemoveSource source,
  }) async {
    return _relayManager.removeRelay(relayUrl, source: source);
  }

  /// Whether [url] is admissible under the configured environment lock.
  ///
  /// Delegates to [RelayManager.isRelayAllowed] — the single source of truth
  /// for the rule. Non-production builds lock to their own relay host.
  bool isRelayAllowed(String url) => _relayManager.isRelayAllowed(url);

  /// Whether [url] is currently suppressed by user-removal intent.
  Future<bool> isUserRemovedRelay(String url) {
    return _relayManager.isUserRemovedRelay(url);
  }

  /// The environment default relay URL.
  ///
  /// Resolves per environment (e.g. the staging relay on staging). Users can
  /// remove it from Settings, but doing so may degrade the app experience until
  /// it is restored.
  String get defaultRelayUrl => _relayManager.defaultRelayUrl;

  /// Gets list of configured relay URLs
  List<String> get configuredRelays => _relayManager.configuredRelays;

  /// Configured relays that currently permit EVENT writes. Explicit delivery
  /// adapters must not turn a read-only pool member into a temporary writer.
  List<String> get writableRelays => configuredRelays
      .where(
        (url) =>
            isRelayAllowed(url) &&
            _nostr.getRelay(url)?.relayStatus.writeAccess == true,
      )
      .toList();

  /// Gets list of connected relay URLs
  List<String> get connectedRelays => _relayManager.connectedRelays;

  /// Gets count of connected relays
  int get connectedRelayCount => _relayManager.connectedRelayCount;

  /// Gets count of configured relays
  int get configuredRelayCount => _relayManager.configuredRelayCount;

  /// Gets relay statuses
  Map<String, RelayConnectionStatus> get relayStatuses =>
      _relayManager.currentStatuses;

  /// Stream of relay status updates
  Stream<Map<String, RelayConnectionStatus>> get relayStatusStream =>
      _relayManager.statusStream;

  /// Primary relay for client operations
  ///
  /// Returns the first connected relay, or first configured relay,
  /// or the environment default relay URL if none are configured.
  String get primaryRelay {
    if (connectedRelays.isNotEmpty) {
      return connectedRelays.first;
    }
    if (configuredRelays.isNotEmpty) {
      return configuredRelays.first;
    }
    return _relayManager.defaultRelayUrl;
  }

  /// Returns per-relay counters from the SDK's [RelayStatus].
  ///
  /// These are the actual per-relay statistics tracked by the SDK
  /// (events received, queries sent, errors) — not app-level aggregates.
  Map<String, ({int eventsReceived, int queriesSent, int errors})>
  getRelayPoolCounters() {
    return _relayManager.getRelayPoolCounters();
  }

  /// Gets relay statistics for diagnostics
  ///
  /// Returns a map containing relay connection stats.
  Future<Map<String, dynamic>?> getRelayStats() async {
    return {
      'connectedRelays': connectedRelayCount,
      'configuredRelays': configuredRelayCount,
      'relays': configuredRelays,
    };
  }

  /// Retry connecting to all disconnected relays
  Future<void> retryDisconnectedRelays() async {
    await _relayManager.retryDisconnectedRelays();
  }

  /// Preserves the no-relays outcome for APIs that classify it before send.
  Future<bool> _prepareConfiguredPublish() async {
    final recoverWriter = _relayManager.needsBackgroundPublishRecovery;
    if (!recoverWriter && connectedRelays.isNotEmpty) return true;
    await _relayManager.retryDisconnectedRelays(forPublish: recoverWriter);
    return connectedRelays.isNotEmpty ||
        _relayManager.hasWritableRelayConnecting;
  }

  /// Releases spare relay sockets during extended background.
  void suspendIdleRelayConnections() =>
      _relayManager.suspendIdleRelayConnections();

  /// Releases background suspension before the foreground redial.
  void resumeIdleRelayConnections() =>
      _relayManager.resumeIdleRelayConnections();

  /// Redials every relay on a fresh socket, replacing any dial in flight.
  ///
  /// Use this when WebSocket connections may have been silently dropped
  /// (e.g., after app backgrounding). Concurrent callers share one cycle;
  /// see [RelayManager.forceReconnectAll].
  ///
  /// Returns whether the cycle finished, so a caller reporting the result to
  /// the user can tell a completed reconnect from one still in flight.
  Future<ForceReconnectOutcome> forceReconnectAll() =>
      _relayManager.forceReconnectAll();

  /// Gets relay connection status as a simple map.
  ///
  /// Returns `Map<String, bool>` where the value indicates if
  /// the relay is connected.
  Map<String, bool> getRelayStatus() {
    final statuses = relayStatuses;
    final result = <String, bool>{};
    for (final entry in statuses.entries) {
      result[entry.key] =
          entry.value.state == RelayState.connected ||
          entry.value.state == RelayState.authenticated;
    }
    return result;
  }

  /// Sends a like reaction to an event
  ///
  /// Parameters:
  /// - [eventId]: The event ID being liked (required)
  /// - [content]: Reaction content, defaults to '+' for likes
  /// - [addressableId]: Optional addressable ID for Kind 30000+ events
  ///   (format: "kind:pubkey:d-tag"). When provided, adds an 'a' tag for
  ///   better discoverability of likes on addressable events.
  /// - [targetAuthorPubkey]: Optional pubkey of the liked event's author
  /// - [targetKind]: Optional kind of the event being liked (e.g., 34236)
  ///
  /// Successfully sent events are cached locally with 1-day expiry.
  Future<Event?> sendLike(
    String eventId, {
    String? content,
    String? addressableId,
    String? targetAuthorPubkey,
    int? targetKind,
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final tags = <List<String>>[
      ['e', eventId],
      if (addressableId != null && addressableId.isNotEmpty)
        ['a', addressableId],
      if (targetAuthorPubkey != null && targetAuthorPubkey.isNotEmpty)
        ['p', targetAuthorPubkey],
      if (targetKind != null) ['k', targetKind.toString()],
    ];

    final likeEvent = Event(
      publicKey,
      EventKind.reaction,
      tags,
      content ?? '+',
    );

    final result = await publishSocialEventAwaitOk(
      likeEvent,
      targetRelays: targetRelays ?? tempRelays,
    );
    if (!result.accepted) throw SocialPublishException(result);
    return likeEvent;
  }

  /// Sends a user profile (Kind 0 metadata event), waiting for relay
  /// confirmation before reporting success.
  ///
  /// Routes through [publishEventAwaitOk] and only reports [PublishSuccess]
  /// once at least one relay has returned `OK true` (NIP-20). A Kind 0 that is
  /// accepted at the socket layer but then rejected by every relay (rate limit,
  /// PoW, auth required) is reported as [PublishFailed]. Kind 0 is replaceable,
  /// so [publishEventAwaitOk] caches it only after confirmation.
  ///
  /// The underlying [PublishOutcome] is mapped onto [PublishResult]:
  /// - [PublishSuccess] — at least one relay confirmed the event.
  /// - [PublishNoRelays] — no relay was connected even after retry, so the
  ///   publish never left the device. Preserves the dedicated no-relays
  ///   signal callers branch on.
  /// - [PublishFailed] — relays were connected but the event was not confirmed:
  ///   every relay rejected it, none responded before the confirmation
  ///   timeout, or the send failed before reaching them (e.g. the signer
  ///   returned null).
  ///
  /// With [requireDefaultRelay], success also needs [defaultRelayUrl]'s
  /// `OK true`: a Kind 0 that other relays accepted but the default relay
  /// rejected is [PublishFailed]. When the default relay did not answer the
  /// pool publish in time, was unreachable, or is not in the pool, the event
  /// is sent to it alone after the pool accepts it, and that answer decides.
  ///
  /// [createdAt] stamps the event in Unix seconds and defaults to now.
  Future<PublishResult> sendProfileAwaitOk({
    required Map<String, dynamic> profileContent,
    List<List<String>> tags = const [],
    bool requireDefaultRelay = false,
    int? createdAt,
  }) async {
    // Resolve the no-relays case up front. [publishEventAwaitOk] returns an
    // all-empty [PublishOutcome] both when no relay was ever connected AND
    // when the relay pool was connected but the send failed before any `OK`
    // could arrive (e.g. the signer returned null) — the two are
    // indistinguishable from its result. Only the former is [PublishNoRelays],
    // so detect it here, mirroring [publishEvent]'s connectivity check. Any
    // non-confirmed outcome afterwards means relays were reached but did not
    // persist the event, which is [PublishFailed].
    if (connectedRelays.isEmpty && !await _prepareConfiguredPublish()) {
      return const PublishNoRelays();
    }

    final event = Event(
      publicKey,
      EventKind.metadata,
      tags.map(List<String>.from).toList(growable: false),
      jsonEncode(profileContent),
      createdAt: createdAt,
    );

    final outcome = await publishEventAwaitOk(event);

    if (!outcome.confirmed) {
      return const PublishFailed();
    }
    if (requireDefaultRelay && !await _defaultRelayAccepted(event, outcome)) {
      return const PublishFailed();
    }
    return PublishSuccess(event: event);
  }

  /// Whether [defaultRelayUrl] accepted [event], given the pool's [outcome].
  ///
  /// Only an explicit rejection in [outcome] is final. A default relay that
  /// had not answered when the pool publish settled — which completes shortly
  /// after the first `OK`, so a slower relay that accepted can still be listed
  /// as silent — or that was unreachable or never targeted, is sent [event]
  /// alone, and its answer decides. A relay that already stored the event
  /// acknowledges the duplicate with `OK true`.
  Future<bool> _defaultRelayAccepted(
    Event event,
    PublishOutcome outcome,
  ) async {
    final defaultRelay = normalizeRelayUrl(defaultRelayUrl) ?? defaultRelayUrl;
    bool isDefault(String url) =>
        (normalizeRelayUrl(url) ?? url) == defaultRelay;

    if (outcome.acceptedBy.any(isDefault)) return true;
    if (outcome.rejectedBy.keys.any(isDefault)) return false;

    final direct = await publishEventAwaitOk(
      event,
      targetRelays: [defaultRelayUrl],
    );
    return direct.acceptedBy.any(isDefault);
  }

  /// Sends a repost
  ///
  /// Successfully sent events are cached locally with 1-day expiry.
  Future<Event?> sendRepost(
    String eventId, {
    String? relayAddr,
    String content = '',
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final tags = <List<String>>[
      if (relayAddr != null && relayAddr.isNotEmpty)
        ['e', eventId, relayAddr]
      else
        ['e', eventId],
    ];

    final repostEvent = Event(publicKey, EventKind.repost, tags, content);

    final result = await publishEvent(
      repostEvent,
      targetRelays: targetRelays ?? tempRelays,
    );
    if (result case PublishSuccess(:final event)) {
      return event;
    }
    return null;
  }

  /// Sends a generic repost (Kind 16) for addressable events.
  ///
  /// Generic reposts (NIP-18) are used for reposting addressable events
  /// like videos (Kind 34236) using the 'a' tag instead of 'e' tag.
  ///
  /// Parameters:
  /// - [addressableId]: The addressable event identifier
  ///   (e.g., "34236:pubkey:d-tag")
  /// - [targetKind]: The kind of the event being reposted
  ///   (e.g., 34236 for videos)
  /// - [authorPubkey]: The public key of the original event author
  /// - [content]: Optional content for the repost (usually empty)
  ///
  /// Successfully sent events are cached locally with 1-day expiry.
  ///
  /// Note: Including [eventId] is recommended for better relay compatibility.
  /// Some relays don't properly index `#a` tags, but `#e` tags are universally
  /// supported.
  Future<Event?> sendGenericRepost({
    required String addressableId,
    required int targetKind,
    required String authorPubkey,
    String? eventId,
    String content = '',
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final tags = <List<String>>[
      ['k', '$targetKind'],
      ['a', addressableId],
      ['p', authorPubkey],
    ];

    // Include e tag for better relay compatibility (NIP-18 recommends this)
    if (eventId != null) {
      tags.add(['e', eventId]);
    }

    final event = Event(publicKey, EventKind.genericRepost, tags, content);

    final result = await publishEvent(
      event,
      targetRelays: targetRelays ?? tempRelays,
    );
    if (result case PublishSuccess(:final event)) {
      return event;
    }
    return null;
  }

  /// Deletes an event
  ///
  /// Sends a NIP-09 deletion event (Kind 5) and removes the target event
  /// from the local database cache.
  Future<Event?> deleteEvent(
    String eventId, {
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final deletionEvent = Event(publicKey, EventKind.eventDeletion, [
      ['e', eventId],
    ], 'delete');

    final result = await publishSocialEventAwaitOk(
      deletionEvent,
      targetRelays: targetRelays ?? tempRelays,
    );
    if (!result.accepted) throw SocialPublishException(result);
    return deletionEvent;
  }

  /// Publishes a social event and classifies its relay acknowledgement.
  ///
  /// Any relay acceptance wins. Account restrictions are only classified
  /// from the trusted default relay when no relay accepted the event.
  Future<SocialPublishResult> publishSocialEventAwaitOk(
    Event event, {
    List<String>? targetRelays,
  }) async {
    final hasExplicitTargets = targetRelays != null && targetRelays.isNotEmpty;
    if (!hasExplicitTargets &&
        connectedRelays.isEmpty &&
        !await _prepareConfiguredPublish()) {
      return SocialPublishResult(
        status: SocialPublishStatus.noRelays,
        event: event,
      );
    }

    final PublishOutcome outcome;
    try {
      outcome = await publishEventAwaitOk(
        event,
        targetRelays: targetRelays,
      );
    } on Object catch (error, stackTrace) {
      log(
        'Social event dispatch failed before relay acknowledgement',
        name: 'NostrClient',
        error: error,
        stackTrace: stackTrace,
      );
      return SocialPublishResult(
        status: SocialPublishStatus.sendFailed,
        event: event,
      );
    }
    final status = switch (outcome) {
      PublishOutcome(:final acceptedBy) when acceptedBy.isNotEmpty =>
        SocialPublishStatus.accepted,
      _
          when isAccountRestrictedOutcome(
            outcome,
            trustedRelayUrl: defaultRelayUrl,
          ) =>
        SocialPublishStatus.accountRestricted,
      _ when isRateLimitedOutcome(outcome) => SocialPublishStatus.rateLimited,
      PublishOutcome(:final rejectedBy) when rejectedBy.isNotEmpty =>
        SocialPublishStatus.rejected,
      PublishOutcome(:final noResponseFrom) when noResponseFrom.isNotEmpty =>
        SocialPublishStatus.noResponse,
      PublishOutcome(:final unreachableTargets)
          when unreachableTargets.isNotEmpty =>
        SocialPublishStatus.noRelays,
      _ => SocialPublishStatus.sendFailed,
    };
    return SocialPublishResult(status: status, event: event, outcome: outcome);
  }

  /// Deletes multiple events
  ///
  /// Sends a NIP-09 deletion event (Kind 5) and removes the target events
  /// from the local database cache.
  Future<Event?> deleteEvents(
    List<String> eventIds, {
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final deletionEvent = Event(
      publicKey,
      EventKind.eventDeletion,
      eventIds.map((eventId) => ['e', eventId]).toList(),
      'delete',
    );

    final result = await publishEvent(
      deletionEvent,
      targetRelays: targetRelays ?? tempRelays,
    );
    if (result case PublishSuccess(:final event)) {
      return event;
    }
    return null;
  }

  /// Sends a contact list and returns it once a relay accepts it.
  ///
  /// Successfully sent events are cached locally with 1-day expiry.
  Future<Event?> sendContactList(
    ContactList contacts,
    String content, {
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final contactListEvent = Event(
      publicKey,
      EventKind.contactList,
      contacts.toJson(),
      content,
    );

    final result = await publishEventAwaitOk(
      contactListEvent,
      targetRelays: targetRelays ?? tempRelays,
    );
    return result.acceptedByAny ? contactListEvent : null;
  }

  /// Known NIP-50 compatible search relays.
  static const List<String> _nip50SearchRelays = [
    'wss://relay.nostr.band',
    'wss://search.nos.today',
    'wss://nostr.wine',
  ];

  /// Searches for video events using NIP-50 search.
  ///
  /// Includes known NIP-50 relays for better coverage. The stream closes once
  /// every relay has sent its stored results. A silent relay can hold that up
  /// for the pool's EOSE settle window, or for good while no relay has
  /// answered, so callers set their own limit.
  Stream<Event> searchVideos(
    String query, {
    List<String>? authors,
    DateTime? since,
    DateTime? until,
    int? limit,
  }) {
    final filter = Filter(
      kinds: const [34236],
      authors: authors,
      since: since != null ? since.millisecondsSinceEpoch ~/ 1000 : null,
      until: until != null ? until.millisecondsSinceEpoch ~/ 1000 : null,
      limit: limit ?? 100,
      search: query,
    );

    return subscribe(
      [filter],
      tempRelays: _nip50SearchRelays,
      closeOnEose: true,
    );
  }

  /// Searches for user profiles using NIP-50 search.
  ///
  /// Includes known NIP-50 relays for better coverage.
  Stream<Event> searchUsers(String query, {int? limit}) {
    final filter = Filter(
      kinds: const [EventKind.metadata],
      limit: limit ?? 100,
      search: query,
    );

    return subscribe([filter], tempRelays: _nip50SearchRelays);
  }

  /// Queries for user profiles using NIP-50 search
  ///
  /// Returns a list of profile events (kind 0) matching the search query.
  /// Uses NIP-50 search parameter for full-text search on compatible relays.
  ///
  /// Unlike [searchUsers], this returns a Future that completes once,
  /// making it suitable for one-time search operations.
  Future<List<Event>> queryUsers(
    String query, {
    int? limit,
    Duration timeout = const Duration(seconds: 5),
  }) {
    final filter = Filter(
      kinds: const [EventKind.metadata],
      limit: limit ?? 100,
      search: query,
    );

    return queryEvents(
      [filter],
      tempRelays: _nip50SearchRelays,
      useQueryPool: false,
      timeout: timeout,
    );
  }

  /// Creates a NIP-98 HTTP authentication header.
  ///
  /// Generates a signed kind 27235 event containing the [url] and [method],
  /// plus an optional SHA256 hash of the [payload]. Returns the header value
  /// in the format `Nostr <base64-encoded-event>`.
  Future<String?> createNip98AuthHeader({
    required String url,
    required String method,
    String? payload,
  }) async {
    final tags = [
      ['u', url],
      ['method', method],
      if (payload != null)
        ['payload', HashUtil.sha256Bytes(utf8.encode(payload))],
    ];
    final nip98Event = Event(_nostr.publicKey, EventKind.httpAuth, tags, '');
    await _nostr.signEvent(nip98Event);

    if (nip98Event.id.isEmpty || nip98Event.sig.isEmpty) return null;

    final eventJson = jsonEncode(nip98Event.toJson());
    final base64Event = base64Encode(utf8.encode(eventJson));
    return 'Nostr $base64Event';
  }

  /// Disposes the client and cleans up resources
  ///
  /// Closes all subscriptions, disconnects from relays, and cleans up
  /// internal state. After calling this, the client should not be used.
  ///
  /// If [initialize] never completed, [ready] is left pending forever — the
  /// provider/service tree that holds this client should rebuild against a
  /// new instance after dispose, so a stale awaiter on [ready] would be
  /// reading against the wrong identity anyway. Callers that await [ready]
  /// must check [isDisposed] (or their own ownership signal) before using
  /// the client.
  Future<void> dispose() async {
    // Before the first await: every await below is a window in which an armed
    // relay repair can fire and open a socket that the teardown at the end has
    // already walked past, leaving a live WebSocket and heartbeat timer nothing
    // can reach (#7367).
    _isClosing = true;
    for (final read in _freshConnectionReads.entries.toList()) {
      // Stop repairs before ending the query, then close its sockets without
      // touching the shared signer. The read's finally releases its entry.
      read.key.beginClose();
      read.value.end();
      read.key.relayPool.removeAll();
    }
    _nostr.beginClose();
    await closeAllSubscriptions();
    await _relayManager.dispose();
    // [_queryPool] first: its `isClosed` is the sentinel `_read` checks
    // before requesting a slot from either pool.
    final mainPoolClosed = _queryPool.close();
    await Future.wait([mainPoolClosed, _outsidePoolQueryPool.close()]);
    _nostr.close();
    _verifyWorker?.close();
    _verifyWorker = null;
    _isDisposed = true;
  }

  List<Event> _eventsMatchingAnyFilter(
    List<Event> events,
    List<Filter> filters,
  ) {
    return [
      for (final event in events)
        if (filters.any((filter) => filter.checkEvent(event))) event,
    ];
  }

  /// Merges cached and network events, deduplicating by event ID.
  /// Network events take precedence (considered fresher).
  ///
  /// If [limit] is provided, returns at most [limit] events sorted by
  /// `created_at` descending (most recent first), breaking ties by ascending
  /// event ID as NIP-01 specifies for replaceable events. This ensures a
  /// limited read cannot discard the winning same-second version when
  /// combining multiple sources.
  List<Event> _mergeEvents(
    List<Event> cached,
    List<Event> network, {
    int? limit,
  }) {
    int newestFirst(Event first, Event second) {
      final order = second.createdAt.compareTo(first.createdAt);
      return order != 0 ? order : first.id.compareTo(second.id);
    }

    if (cached.isEmpty && network.isEmpty) return [];
    if (cached.isEmpty) {
      final result = List<Event>.of(network);
      if (limit != null && result.length > limit) {
        result.sort(newestFirst);
        return result.take(limit).toList();
      }
      return result;
    }
    if (network.isEmpty) {
      final result = List<Event>.of(cached);
      if (limit != null && result.length > limit) {
        result.sort(newestFirst);
        return result.take(limit).toList();
      }
      return result;
    }

    final eventMap = <String, Event>{};
    // Add cached events first
    for (final event in cached) {
      eventMap[event.id] = event;
    }
    // Network events overwrite cached (fresher data)
    for (final event in network) {
      eventMap[event.id] = event;
    }

    final merged = eventMap.values.toList();

    // Apply limit if specified, returning the most recent events
    if (limit != null && merged.length > limit) {
      merged.sort(newestFirst);
      return merged.take(limit).toList();
    }

    return merged;
  }
}

/// The query pool never handed a slot over inside the read's budget, so the
/// relay pool never saw the read and owes no line for it.
class _QueryPoolWaitExpired implements Exception {
  const _QueryPoolWaitExpired();
}

/// The query pool closed while the read was queued for a slot, so the read
/// ends without asking a relay.
class _QueryPoolClosedWhileQueued implements Exception {
  const _QueryPoolClosedWhileQueued();
}

/// The read's [ReadScope] ended while it was queued for a slot, so the read
/// ends without asking a relay.
class _ReadEndedWhileQueued implements Exception {
  const _ReadEndedWhileQueued();
}

/// [work]'s value, or null once [scope] ends first.
///
/// A read waiting to start must not hold its owner's stop for the rest of a
/// long cap: [Nostr] ends it before it asks a relay, but only once it gets
/// there.
Future<T?> _unlessScopeEnds<T>(Future<T> work, ReadScope? scope) async {
  if (scope == null) return work;
  final ended = Completer<T?>();
  final leave = scope.onEnd(() {
    if (!ended.isCompleted) ended.complete(null);
  });
  try {
    return await Future.any<T?>([work, ended.future]);
  } finally {
    leave();
  }
}

const _invalidRelayCountSentinels = {
  '2147483647',
  '4294967295',
  '9223372036854775807',
};

int _normalizeRelayCount(int count) {
  if (count < 0 || _invalidRelayCountSentinels.contains(count.toString())) {
    return 0;
  }
  return count;
}
