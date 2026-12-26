// ABOUTME: Repository for managing user likes (Kind 7 reactions).
// ABOUTME: Coordinates between NostrClient for relay operations and
// ABOUTME: LikesLocalStorage for persistence. Handles Kind 7 reactions
// ABOUTME: and Kind 5 deletions for likes/unlikes.
// ABOUTME: Supports offline queuing via callback injection.

import 'dart:async';
import 'dart:convert';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:likes_repository/src/blocked_liker_filter.dart';
import 'package:likes_repository/src/exceptions.dart';
import 'package:likes_repository/src/likes_local_storage.dart';
import 'package:likes_repository/src/likes_repository_reportable_sites.dart';
import 'package:likes_repository/src/models/like_counts.dart';
import 'package:likes_repository/src/models/like_record.dart';
import 'package:likes_repository/src/models/likers_page.dart';
import 'package:likes_repository/src/models/likes_sync_result.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// Default limit for fetching user reactions from relays.
const _defaultReactionFetchLimit = 500;

/// NIP-25 reaction content for a like/upvote.
const _likeContent = '+';

/// NIP-25 reaction content for a downvote.
const _downvoteContent = '-';

/// Max number of tag values per `#e` or `#a` REQ filter.
///
/// A 64-char id costs ~67 bytes in JSON, so a single `#e` filter with enough
/// of them builds a REQ frame near/over the relay's `max_message_length`
/// (512KB). An oversized frame errors the socket and `queryEvents` fails
/// open — silently counting deleted likes, or returning no reactions at all.
/// 500 ids is ~34KB, well under 512KB and the advertised `max_event_tags`
/// of 2000. See #5751.
const _reqEidChunkSize = 500;

/// Max cumulative UTF-8 bytes of tag values per `#e` or `#a` REQ filter.
///
/// The count cap only byte-bounds fixed-width values like event ids. A
/// `kind:pubkey:dtag` coordinate is typically ~135 bytes, but nothing
/// validates `d` tag length, so 500 coordinates minted by another client
/// can still blow past `max_message_length`. 128KB of values keeps 4x
/// headroom under the 512KB cap and never splits a typical batch. A single
/// value over the budget still ships, alone — that REQ cannot be made any
/// smaller.
const int _reqTagValueChunkBytes = 128 * 1024;

/// How long a read that waits for every relay gives them to answer: the
/// client's own default.
const _settledReadTimeout = Duration(seconds: 5);

/// How long a queued like's replay waits for the relays on each attempt.
///
/// A tap whose relay check could not tell whether the account already likes
/// the target queues the like rather than risk a second one (#9004). Its
/// replay checks again with this longer budget, so a slow relay can still
/// answer.
const _queuedLikeCheckTimeout = Duration(seconds: 15);

/// How many replay attempts a queued like gets before it is published
/// without the relays' answer.
///
/// An unconfirmed attempt throws, so the queue retries after its backoff,
/// past a reconnect or a burst of reads that cut the attempt short. The last
/// attempt publishes, so the like is not lost.
const _queuedLikeCheckAttempts = 3;

/// How long the first read of the votes on comments waits for the relays.
const _voteReadTimeout = Duration(seconds: 5);

/// How long the one read again of the targets whose first vote read did not
/// finish waits for the relays (#10996).
const _voteRereadTimeout = Duration(seconds: 15);

/// A chunked read, and the values whose chunk ended without a relay's answer.
typedef _ChunkedVoteRead = ({List<Event> events, Set<String> unfinished});

/// The live votes a read found, each with the target it counts toward, and
/// the targets whose votes it could not settle.
typedef _VoteSnapshot = ({
  List<({String targetId, Event vote})> votes,
  Set<String> unknownTargets,
});

/// What a relay read returned, and whether that answer was complete by the
/// rule of the reader that built it: `_readChunked` requires proof of absence
/// (`LikesRepository._provesAbsence`), `_queryChunkedDetailed` only that no
/// chunk ran out of time or reached no relay.
typedef _RelayRead = ({List<Event> events, bool isComplete});

/// A count read: its events, whether every relay settled it, and the filter
/// values a relay answered (#9223).
typedef _CountRead = ({
  List<Event> events,
  bool isComplete,
  Set<String> answeredValues,
});

/// One page from Funnelcake after the retraction check. `listedAnyone` says
/// whether the API listed someone before that check removed anyone.
typedef _ApiLikers = ({LikersPage page, bool listedAnyone});

final _eventIdPattern = RegExp(r'^[0-9a-f]{64}$');

/// What this account's deletions say about some of its reactions, by id: the
/// ones a deletion names, and the ones a short read leaves unknown.
typedef _Retractions = ({Set<String> retracted, Set<String> undecided});

typedef _VoteCounts = ({Map<String, int> upvotes, Map<String, int> downvotes});

/// A relay check for this account's live like or downvote on one target: the
/// newest one no deletion was seen for, if any, and whether the check proves
/// it (see `LikesRepository._checkRelayForLiveReaction`).
typedef _ReactionCheck = ({LikeRecord? newest, bool isConclusive});

/// Callback to check if the device is currently online
typedef IsOnlineCallback = bool Function();

/// Callback to queue an action for offline sync
typedef QueueOfflineActionCallback =
    Future<void> Function({
      required bool isLike,
      required String eventId,
      required String authorPubkey,
      String? addressableId,
      int? targetKind,
    });

/// A like or unlike of `eventId` the current user has queued, still waiting
/// to reach the relays or being replayed now.
typedef QueuedLikeAction = ({String eventId, bool isLike});

/// Reads the current user's queued likes and unlikes, oldest first.
///
/// The offline queue keeps a vote it could not publish yet. Relays do not
/// hold it, so the vote reads add it to what the relays report.
typedef QueuedLikeActionsReader = Future<List<QueuedLikeAction>> Function();

/// Reporter port for programming-invariant violations swallowed by the
/// best-effort local-storage paths.
///
/// The repository swallows local-storage failures so an unusable cache can
/// never block a relay publish. Expected IO and corruption failures stay in
/// the unified log, but an `Error` — `StateError`, `TypeError`,
/// `RangeError` — means the storage layer itself is broken, and a swallowed
/// bug is a bug nobody ever sees. Wiring an implementation routes that
/// signal to Crashlytics without crossing the `likes_repository` → app
/// package boundary.
///
/// [site] is one of `LikesRepositoryReportableSites`'s constants and is used
/// as the Crashlytics `reason:` suffix so the dashboard aggregates per
/// swallow site.
///
/// Implementations MUST NOT throw — the repository invokes this from inside
/// the swallow and any throw would defeat it.
typedef LikesRepositoryErrorReporter =
    void Function(Object error, StackTrace stackTrace, {required String site});

/// Repository for managing user likes (Kind 7 reactions) on Nostr events.
///
/// This repository provides a unified interface for:
/// - Liking events (publishing Kind 7 reaction events)
/// - Unliking events (publishing Kind 5 deletion events)
/// - Querying like status and counts
/// - Syncing user's reactions from relays
/// - Persisting like records locally
///
/// The repository abstracts away the complexity of:
/// - Managing the mapping between target event IDs and reaction event IDs
/// - Coordinating between Nostr relays and local storage
/// - Handling optimistic updates and error recovery
///
/// This implementation:
/// - Uses `NostrClient` to publish reactions and deletions to relays
/// - Uses `LikesLocalStorage` to persist like records locally
/// - Maintains an in-memory cache for fast lookups
/// - Provides reactive streams for UI updates
/// - Supports real-time cross-device sync via persistent subscriptions
class LikesRepository {
  /// Creates a new likes repository.
  ///
  /// Parameters:
  /// - [nostrClient]: Client for Nostr relay communication
  /// - [localStorage]: Optional local storage for persistence
  /// - [isOnline]: Optional callback to check connectivity status
  /// - [queueOfflineAction]: Optional callback to queue actions when offline
  /// - [queuedLikeActions]: Optional read of the likes and unlikes that
  ///   callback queued and that have not been published yet, so
  ///   [getVoteCounts] and [getUserVoteStatuses] include them (#10922)
  /// - [blockFilter]: Optional callback to hide blocked/muted users from
  ///   engagement lists ([fetchEventLikers])
  /// - [funnelcakeApiClient]: Optional REST client preferred by
  ///   [fetchEventLikers], which falls back to relay queries without it
  /// - [errorReporter]: Optional reporter invoked from the best-effort
  ///   local-storage swallow sites when the swallowed failure is a
  ///   programming-invariant violation (see [LikesRepositoryErrorReporter]).
  ///   Defaults to `null` so test fixtures need no rewiring; production
  ///   wires it through `likesRepositoryProvider` to forward to Crashlytics.
  LikesRepository({
    required NostrClient nostrClient,
    LikesLocalStorage? localStorage,
    IsOnlineCallback? isOnline,
    QueueOfflineActionCallback? queueOfflineAction,
    QueuedLikeActionsReader? queuedLikeActions,
    BlockedLikerFilter? blockFilter,
    FunnelcakeApiClient? funnelcakeApiClient,
    LikesRepositoryErrorReporter? errorReporter,
  }) : _nostrClient = nostrClient,
       _localStorage = localStorage,
       _isOnline = isOnline,
       _queueOfflineAction = queueOfflineAction,
       _queuedLikeActions = queuedLikeActions,
       _blockFilter = blockFilter,
       _funnelcakeApiClient = funnelcakeApiClient,
       _errorReporter = errorReporter;

  final NostrClient _nostrClient;
  final LikesLocalStorage? _localStorage;

  /// REST client preferred by [fetchEventLikers] over the relay resolver.
  final FunnelcakeApiClient? _funnelcakeApiClient;

  /// Reporter for invariant violations swallowed by the storage paths.
  final LikesRepositoryErrorReporter? _errorReporter;

  /// Callback to hide blocked/muted users from engagement lists
  final BlockedLikerFilter? _blockFilter;

  /// Callback to check if the device is online
  final IsOnlineCallback? _isOnline;

  /// Callback to queue actions for offline sync
  final QueueOfflineActionCallback? _queueOfflineAction;

  /// Read of the votes [_queueOfflineAction] queued and that are unpublished.
  final QueuedLikeActionsReader? _queuedLikeActions;

  /// In-memory cache of like records keyed by target event ID.
  final Map<String, LikeRecord> _likeRecords = {};

  /// Companion index of [_likeRecords], keyed by addressable coordinate
  /// (`kind:pubkey:d-tag`) instead of target event ID.
  ///
  /// Lets own-like state survive a target edit that mints a new event id
  /// for the same coordinate (#6020) — a like recorded against the pre-edit
  /// id stays resolvable via [isLikedByCoordinate]/[getLikeRecordByCoordinate]
  /// after the edit. Populated everywhere [_likeRecords] is written (see
  /// [_indexLikeRecord]) whenever an addressable id is known, including on
  /// load from persisted storage, so cold app starts resolve correctly too
  /// (unlike the in-memory-only precedent in #4478's comment count cache).
  final Map<String, LikeRecord> _likeRecordsByAddressableId = {};

  /// Pending like placeholder ids currently owned by an awaiting [likeEvent]
  /// publish, or by an [executeLikeAction] replay of a queued like.
  final Set<String> _inFlightLikePublishPlaceholders = {};

  /// Queued likes whose replay found the relays unable to confirm whether the
  /// account already likes the target, by target event id: how many attempts
  /// came back unconfirmed, and the placeholder the queued like holds. The
  /// queue retries the action; see [_queuedLikeCheckAttempts].
  final Map<String, ({int attempts, String? placeholderId})>
  _unconfirmedLikeReplays = {};

  /// Pending like placeholder ids whose in-flight publish must be retracted as
  /// soon as it resolves.
  ///
  /// [unlikeEvent] cannot reference a `pending_` placeholder in a Kind 5 —
  /// the real reaction id does not exist yet. The reaction may already be
  /// live on a relay by then, because [likeEvent] only swaps the placeholder
  /// after `sendLike` returns and a send succeeds as soon as one socket takes
  /// the frame. Dropping the intent strands the reaction: live and counted
  /// forever, while local state says "not liked", so the next tap publishes a
  /// second one (#7001).
  final Set<String> _unlikeRequestedWhilePending = {};

  /// Latest in-flight local intent token per target event.
  ///
  /// A relay response can arrive after a later tap. Reconciliation may only
  /// mutate the optimistic record/count when its token is still current.
  final Map<String, Object> _inFlightInteractions = {};
  int _nextInteractionRevision = 0;

  /// REST totals cannot prove that they include a vote changed this session.
  /// Keep those targets on the relay path until the account cache is cleared.
  final Set<String> _locallyChangedVoteTargets = {};

  /// In-memory cache of downvote records keyed by target event ID.
  ///
  /// Mirror of [_likeRecords] for kind-7 reactions whose content is `-`.
  /// Not persisted to local storage in v1 — relays repopulate via
  /// [syncUserReactions] / [getVoteCounts] on next fetch.
  final Map<String, LikeRecord> _downvoteRecords = {};

  /// Companion index of [_downvoteRecords] keyed by addressable coordinate.
  ///
  /// Mirror of [_likeRecordsByAddressableId] for the downvote side. An edit of
  /// an addressable target mints a new event id under the same coordinate, so
  /// an id-only index loses the downvote the moment the target is edited
  /// (#6124). Unlike the like side there is no persisted companion column:
  /// `personal_reactions` has no reaction-content discriminator and is keyed
  /// `{targetEventId, userPubkey}`, so it cannot represent a like and a
  /// downvote on the same target. Downvotes stay in-memory only, as in v1.
  final Map<String, LikeRecord> _downvoteRecordsByAddressableId = {};

  /// In-memory cache of global like counts keyed by event ID.
  ///
  /// Prevents redundant relay queries when the same video is scrolled
  /// back into view. Adjusted +1/−1 on like/unlike so the cached value
  /// stays consistent with optimistic UI updates.
  final Map<String, int> _likeCountCache = {};

  /// Companion of [_likeCountCache], keyed by addressable coordinate.
  ///
  /// Mirrors the dual-key pattern `comments_repository` shipped in #4478:
  /// a cached count survives a target edit that changes the event id, as
  /// long as the coordinate stayed the same. Read falls back to this map
  /// only on an event-id miss; writes are always dual when a coordinate is
  /// known (see [_readCachedLikeCount]/[_writeCachedLikeCount]).
  final Map<String, int> _likeCountCacheByAddressableId = {};

  /// Reactive stream controller for liked event IDs (ordered by recency).
  final _likedIdsController = BehaviorSubject<List<String>>.seeded([]);

  /// Reactive stream controller for liked addressable coordinates.
  ///
  /// Companion of [_likedIdsController], ticked alongside it (see
  /// [_emitLikedIds]) so a live subscriber (e.g. a video interactions BLoC)
  /// can resolve "is this coordinate liked" reactively, not just via a
  /// one-shot fetch — without this, a consumer subscribed only to
  /// [watchLikedEventIds] would have its own-like state silently flip back
  /// to unliked the next time *any* like/unlike ticks the stream anywhere
  /// in the app, since that stream is blind to coordinate membership
  /// (#6020).
  final _likedAddressableIdsController = BehaviorSubject<Set<String>>.seeded(
    <String>{},
  );

  /// Reactive stream controller for downvoted event IDs (ordered by recency).
  final _downvotedIdsController = BehaviorSubject<List<String>>.seeded(
    <String>[],
  );

  /// Whether the repository has been initialized with data from storage.
  bool _isInitialized = false;

  /// Completes after the startup relay reconciliation attempt finishes.
  ///
  /// The app starts [initialize] without awaiting it. Like publication can
  /// therefore race the initial relay snapshot unless it joins this future.
  Future<void>? _startupReconciliationFuture;

  /// Shared storage-only startup phase; never waits for relay reconciliation.
  Completer<bool>? _localHydration;
  int _cacheRevision = 0;
  final _pendingVoteCorrections = <Completer<_VoteCounts>>{};

  static const _VoteCounts _emptyVoteCounts = (
    upvotes: <String, int>{},
    downvotes: <String, int>{},
  );

  /// Whether the last relay reconciliation proved its snapshot complete.
  ///
  /// It does when the reactions read finished without reaching its limit and
  /// the deletions read settled every reaction it returned. Otherwise
  /// individual targets still need a relay check before publishing; a proven
  /// snapshot lets ordinary likes stay on the fast path for the rest of the
  /// session.
  bool _hasCompleteRelayReactionSnapshot = false;

  /// Whether [dispose] has been called.
  ///
  /// Once disposed, all stream emissions are no-ops.
  bool _isDisposed = false;

  /// Real-time sync subscription for cross-device synchronization.
  RefusalRetryingSubscription? _reactionSubscription;
  String? _reactionSubscriptionId;

  /// Writes [record] into [_likeRecords] and, when its
  /// [LikeRecord.addressableId] is non-empty, also into
  /// [_likeRecordsByAddressableId].
  ///
  /// Centralizes the dual-write so every write site (like, sync, live
  /// subscription, load-from-storage) stays consistent — mirrors the
  /// `_writeCachedCommentCount` helper from #4478.
  void _indexLikeRecord(LikeRecord record) {
    // Retire a canonical placeholder's index when sync replaces it with a
    // reaction carrying the legacy coordinate.
    _deindexLikeRecord(record.targetEventId);
    _likeRecords[record.targetEventId] = record;
    final addressableId = record.addressableId;
    if (addressableId != null && addressableId.isNotEmpty) {
      _likeRecordsByAddressableId[addressableId] = record;
    }
  }

  /// Loads stored records without undoing newer in-memory vote intents.
  void _indexStoredLikeRecords(Iterable<LikeRecord> records) {
    for (final record in records) {
      final coordinate = record.addressableId;
      if (_locallyChangedVoteTargets.contains(record.targetEventId) ||
          _locallyChangedVoteTargets.contains(coordinate)) {
        continue;
      }
      final current =
          _likeRecords[record.targetEventId] ??
          (coordinate == null ? null : _likeRecordForCoordinate(coordinate));
      if (current == null || record.createdAt.isAfter(current.createdAt)) {
        _indexLikeRecord(record);
      } else if (current.reactionEventId == record.reactionEventId &&
          (current.addressableId == null || current.addressableId!.isEmpty) &&
          coordinate != null &&
          coordinate.isNotEmpty) {
        _indexLikeRecord(current.copyWith(addressableId: coordinate));
      }
    }
  }

  /// Removes any record for [targetEventId] from both [_likeRecords] and
  /// [_likeRecordsByAddressableId].
  ///
  /// Looks up the record before removing so the addressable-id companion
  /// entry can be found and removed too — [_likeRecordsByAddressableId] is
  /// keyed by coordinate, not by [targetEventId].
  void _deindexLikeRecord(String targetEventId) {
    final record = _likeRecords.remove(targetEventId);
    final addressableId = record?.addressableId;
    if (addressableId != null && addressableId.isNotEmpty) {
      final indexed = _likeRecordsByAddressableId[addressableId];
      if (indexed?.reactionEventId == record?.reactionEventId &&
          indexed?.targetEventId == record?.targetEventId) {
        _likeRecordsByAddressableId.remove(addressableId);
      }
    }
  }

  /// Indexes [record] into [_downvoteRecords] and, when it carries a
  /// coordinate, [_downvoteRecordsByAddressableId].
  void _indexDownvoteRecord(LikeRecord record) {
    _downvoteRecords[record.targetEventId] = record;
    final addressableId = record.addressableId;
    if (addressableId != null && addressableId.isNotEmpty) {
      _downvoteRecordsByAddressableId[addressableId] = record;
    }
  }

  /// Removes any downvote record for [targetEventId] from both indexes.
  void _deindexDownvoteRecord(String targetEventId) {
    final record = _downvoteRecords.remove(targetEventId);
    final addressableId = record?.addressableId;
    if (addressableId != null && addressableId.isNotEmpty) {
      final indexed = _downvoteRecordsByAddressableId[addressableId];
      if (indexed?.reactionEventId == record?.reactionEventId &&
          indexed?.targetEventId == record?.targetEventId) {
        _downvoteRecordsByAddressableId.remove(addressableId);
      }
    }
  }

  /// Resolves a downvote record by target event id, falling back to
  /// [addressableId] when the id-keyed lookup misses.
  ///
  /// An addressable target that has been edited answers to a new event id but
  /// the same coordinate, so the coordinate is the durable key (#6124).
  LikeRecord? _lookupDownvoteRecord(String eventId, String? addressableId) {
    final byId = _downvoteRecords[eventId];
    if (byId != null) return byId;
    if (addressableId == null || addressableId.isEmpty) return null;
    return _recordForCoordinate(_downvoteRecordsByAddressableId, addressableId);
  }

  /// The like record for [addressableId], or for its legacy `34236:` key
  /// (#10776): Divine stored likes of a Kind 34235 video under that key.
  LikeRecord? _likeRecordForCoordinate(String addressableId) =>
      _recordForCoordinate(_likeRecordsByAddressableId, addressableId);

  static LikeRecord? _recordForCoordinate(
    Map<String, LikeRecord> byCoordinate,
    String addressableId,
  ) {
    final legacy = legacyVideoCoordinateFor(addressableId);
    return byCoordinate[addressableId] ??
        (legacy == null ? null : byCoordinate[legacy]);
  }

  /// The stored like record for [addressableId], or for its legacy key.
  static Future<LikeRecord?> _storedLikeRecordForCoordinate(
    LikesLocalStorage localStorage,
    String addressableId,
  ) async {
    final stored = await localStorage.getLikeRecordByAddressableId(
      addressableId,
    );
    final legacy = legacyVideoCoordinateFor(addressableId);
    if (stored != null || legacy == null) return stored;
    return localStorage.getLikeRecordByAddressableId(legacy);
  }

  /// Emits the current liked event IDs ordered by recency (most recent
  /// first), and the current liked addressable coordinates alongside them.
  ///
  /// Guards against emitting after [dispose] has been called or the controller
  /// has been closed, which can happen if [clearCache] runs during or after
  /// [dispose] (e.g. on logout).
  void _emitLikedIds() {
    if (_isDisposed || _likedIdsController.isClosed) return;
    final sortedRecords = _likeRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _likedIdsController.add(sortedRecords.map((r) => r.targetEventId).toList());
    if (!_likedAddressableIdsController.isClosed) {
      _likedAddressableIdsController.add(
        _likeRecordsByAddressableId.keys.toSet(),
      );
    }
  }

  /// Emits the current downvoted event IDs ordered by recency.
  ///
  /// Mirror of [_emitLikedIds] for the downvote stream. Guarded against
  /// post-dispose / post-close emission for the same reason.
  void _emitDownvotedIds() {
    if (_isDisposed || _downvotedIdsController.isClosed) return;
    final sortedRecords = _downvoteRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _downvotedIdsController.add(
      sortedRecords.map((r) => r.targetEventId).toList(),
    );
  }

  /// Stream of liked event IDs ordered by recency (reactive).
  ///
  /// Emits an ordered list (most recent first) whenever the user's likes
  /// change. This is useful for UI components that need to reactively update
  /// while preserving pagination order.
  Stream<List<String>> watchLikedEventIds() async* {
    // The public stream follows the repository cache, not direct storage
    // watches, so it stays consistent with isLiked/getOrderedLikedEventIds.
    await _ensureInitialized();
    yield* _likedIdsController.stream;
  }

  /// Stream of liked addressable coordinates (reactive).
  ///
  /// Companion of [watchLikedEventIds] keyed by `kind:pubkey:d-tag`
  /// coordinate instead of event id. A live consumer that cares about an
  /// addressable target's own-like state should combine both streams —
  /// membership in either means the target is liked — so a coordinate-only
  /// hit (the target's underlying reaction is for a pre-edit event id)
  /// isn't missed (#6020).
  Stream<Set<String>> watchLikedAddressableIds() async* {
    await _ensureInitialized();
    yield* _likedAddressableIdsController.stream;
  }

  /// Get the current set of liked event IDs.
  ///
  /// This is a one-shot query that returns the current state.
  Future<Set<String>> getLikedEventIds() async {
    await _ensureInitialized();
    return _likeRecords.keys.toSet();
  }

  /// Get liked event IDs ordered by recency (most recently liked first).
  ///
  /// Returns a list of event IDs sorted by the `createdAt` timestamp
  /// of the like reaction, with the most recent likes first.
  Future<List<String>> getOrderedLikedEventIds() async {
    await _ensureInitialized();

    // Sort records by createdAt descending (most recent first)
    final sortedRecords = _likeRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return sortedRecords.map((r) => r.targetEventId).toList();
  }

  /// Check if a specific event is liked.
  ///
  /// Returns `true` if the user has liked the event, `false` otherwise.
  Future<bool> isLiked(String eventId) async {
    await _ensureInitialized();
    return _likeRecords.containsKey(eventId);
  }

  /// Get the like record for an addressable coordinate
  /// (`kind:pubkey:d-tag`), or `null` if the coordinate is not liked.
  ///
  /// Resolves own-like state for an addressable target across an edit that
  /// minted a new event id for the same coordinate (#6020) — a like made
  /// against a pre-edit version of the target is still found here after
  /// the edit, even though [isLiked] with the new event id would miss.
  Future<LikeRecord?> getLikeRecordByCoordinate(String addressableId) async {
    await _ensureInitialized();
    return _likeRecordForCoordinate(addressableId);
  }

  /// Check if a specific addressable coordinate is liked.
  ///
  /// Thin bool wrapper over [getLikeRecordByCoordinate], mirroring the
  /// [isLiked]/[getLikeRecord] pair shape.
  Future<bool> isLikedByCoordinate(String addressableId) async {
    return (await getLikeRecordByCoordinate(addressableId)) != null;
  }

  /// Check if [eventId] is liked, falling back to [addressableId] (when
  /// provided) on a miss.
  ///
  /// This is the composed check callers with both an event id and an
  /// optional coordinate should use — e.g. a video interactions BLoC
  /// resolving "is my own video liked" without needing to know whether the
  /// underlying reaction was recorded against this exact event id or a
  /// pre-edit version of the same coordinate (#6020). Mirrors
  /// [getLikeCount]'s existing eventId+addressableId parameter shape;
  /// keeps the fallback/composition policy in the repository layer per
  /// this codebase's architecture convention, rather than pushing two
  /// sequential calls onto the caller.
  Future<bool> isLikedResolvingCoordinate({
    required String eventId,
    String? addressableId,
  }) async {
    if (await isLiked(eventId)) return true;
    if (addressableId == null || addressableId.isEmpty) return false;
    return isLikedByCoordinate(addressableId);
  }

  /// Stream of downvoted event IDs ordered by recency (reactive).
  ///
  /// Mirror of [watchLikedEventIds] for the downvote side. Local storage
  /// does not yet persist downvotes (v1 limitation); the in-memory stream
  /// is used directly.
  Stream<List<String>> watchDownvotedEventIds() {
    return _downvotedIdsController.stream;
  }

  /// Get the current set of downvoted event IDs (one-shot).
  Future<Set<String>> getDownvotedEventIds() async {
    await _ensureInitialized();
    return _downvoteRecords.keys.toSet();
  }

  /// Get downvoted event IDs ordered by recency (most recent first).
  Future<List<String>> getOrderedDownvotedEventIds() async {
    await _ensureInitialized();
    final sortedRecords = _downvoteRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sortedRecords.map((r) => r.targetEventId).toList();
  }

  /// Check if a specific event is downvoted by the current user.
  Future<bool> isDownvoted(String eventId) async {
    await _ensureInitialized();
    return _downvoteRecords.containsKey(eventId);
  }

  /// Get the downvote record for an event, or null if not downvoted.
  Future<LikeRecord?> getDownvoteRecord(String eventId) async {
    await _ensureInitialized();
    return _downvoteRecords[eventId];
  }

  void _markVoteCountChanged(String eventId, String? addressableId) {
    _locallyChangedVoteTargets.add(eventId);
    if (addressableId != null && addressableId.isNotEmpty) {
      _locallyChangedVoteTargets.add(addressableId);
    }
  }

  Object _beginInteraction(String eventId, {String? addressableId}) {
    _markVoteCountChanged(eventId, addressableId);
    final token = Object();
    _inFlightInteractions[eventId] = token;
    return token;
  }

  bool _isCurrentInteraction(String eventId, Object token) =>
      identical(_inFlightInteractions[eventId], token);

  void _completeInteraction(String eventId, Object token) {
    if (_isCurrentInteraction(eventId, token)) {
      _inFlightInteractions.remove(eventId);
    }
  }

  void _logSocialPublishFailure(
    String message,
    SocialPublishException error,
    StackTrace stackTrace,
  ) {
    Log.error(
      message,
      name: 'LikesRepository',
      category: LogCategory.relay,
      error: error,
      stackTrace: stackTrace,
    );
  }

  Future<void> _rollbackLikeIfCurrent({
    required String eventId,
    required String placeholderId,
    required Object interactionToken,
    required int? previousCount,
    required String? addressableId,
  }) async {
    if (!_isCurrentInteraction(eventId, interactionToken) ||
        _likeRecords[eventId]?.reactionEventId != placeholderId) {
      return;
    }

    _deindexLikeRecord(eventId);
    await _bestEffortLocalStorage(
      () async => _localStorage?.deleteLikeRecord(eventId),
      description: 'rolling back the like placeholder',
      site: LikesRepositoryReportableSites.likeEventRollbackPlaceholder,
    );
    if (!_isCurrentInteraction(eventId, interactionToken)) {
      final currentRecord = _likeRecords[eventId];
      if (currentRecord != null) {
        await _bestEffortLocalStorage(
          () async => _localStorage?.saveLikeRecord(currentRecord),
          description: 'preserving the newer like record',
          site: LikesRepositoryReportableSites.likeEventSaveConfirmed,
        );
      }
      return;
    }
    if (previousCount != null) {
      _writeCachedLikeCount(
        eventId,
        previousCount,
        addressableId: addressableId,
      );
    }
    _emitLikedIds();
  }

  Future<void> _restoreUnlikeIfCurrent({
    required String eventId,
    required String resolvedEventId,
    required LikeRecord snapshotRecord,
    required Object interactionToken,
    required int? previousCount,
    required String? addressableId,
  }) async {
    if (!_isCurrentInteraction(eventId, interactionToken) ||
        _likeRecords.containsKey(resolvedEventId)) {
      return;
    }

    _indexLikeRecord(snapshotRecord);
    await _bestEffortLocalStorage(
      () async => _localStorage?.saveLikeRecord(snapshotRecord),
      description: 'restoring the like record',
      site: LikesRepositoryReportableSites.unlikeEventRestoreRecord,
    );
    if (!_isCurrentInteraction(eventId, interactionToken)) {
      final currentRecord = _likeRecords[resolvedEventId];
      if (currentRecord == null) {
        await _bestEffortLocalStorage(
          () async => _localStorage?.deleteLikeRecord(resolvedEventId),
          description: 'preserving the newer unlike state',
          site: LikesRepositoryReportableSites.unlikeEventDeleteRecord,
        );
      } else {
        await _bestEffortLocalStorage(
          () async => _localStorage?.saveLikeRecord(currentRecord),
          description: 'preserving the newer like record',
          site: LikesRepositoryReportableSites.unlikeEventRestoreRecord,
        );
      }
      return;
    }
    if (previousCount != null) {
      _writeCachedLikeCount(
        eventId,
        previousCount,
        addressableId: addressableId,
      );
    }
    _emitLikedIds();
  }

  /// Logs a reaction on an addressable target (Kind 30000-39999) that
  /// arrived without its coordinate. NIP-25 makes the `a` tag a SHOULD, so the
  /// reaction still goes out, but it cannot be found by coordinate once the
  /// target is edited (#6980).
  void _warnMissingCoordinate({
    required String eventId,
    required String? addressableId,
    required int? targetKind,
  }) {
    if (targetKind == null ||
        !EventKind.isParameterizedReplaceable(targetKind)) {
      return;
    }
    if (addressableId != null && addressableId.isNotEmpty) return;
    // Missing source metadata can come from remote events, not just an app
    // invariant. Keep the degradation in bug-report logs, not Crashlytics.
    Log.warning(
      'Reaction on addressable kind $targetKind target $eventId has no '
      'coordinate; publishing without an a tag',
      name: 'LikesRepository',
    );
  }

  /// Like an event.
  ///
  /// Creates and publishes a Kind 7 reaction event with content '+'.
  /// The reaction event is broadcast to Nostr relays and the mapping
  /// is stored locally for later retrieval.
  ///
  /// If the device is offline and offline queuing is enabled, the action
  /// is queued for later sync and the UI should be updated optimistically.
  ///
  /// Parameters:
  /// - [eventId]: The event ID to like (required)
  /// - [authorPubkey]: The pubkey of the event author (required)
  /// - [addressableId]: Optional addressable ID for Kind 30000+ events
  ///   (format: "kind:pubkey:d-tag"). When provided, adds an 'a' tag for
  ///   better discoverability of likes on addressable events like videos.
  ///   When [targetKind] is addressable and this is missing, the like is
  ///   still published and the gap is logged (#6980).
  /// - [targetKind]: Optional kind of the event being liked (e.g., 34236)
  ///
  /// Returns the reaction event ID (needed for unlikes), or a placeholder
  /// ID if the action was queued for offline sync. A like is also queued
  /// when the relays could not tell whether this account already likes the
  /// target, so the queue's replay checks again before publishing (#9004).
  ///
  /// Throws `LikeFailedException` if the operation fails.
  /// Throws `AlreadyLikedException` if the event is already liked — by a
  /// local record, or by a live reaction this account already holds on the
  /// relay that this device did not know about (#7001). In the latter case
  /// the relay's reaction is adopted into the local record first, so the
  /// caller's state settles on "liked" without a second publish.
  Future<String> likeEvent({
    required String eventId,
    required String authorPubkey,
    String? addressableId,
    int? targetKind,
  }) async {
    await _ensureInitialized();
    // Check if already liked — by event id, or (when addressableId is
    // known) by coordinate. The coordinate check catches the case where a
    // pre-edit version of this target was already liked under a different
    // event id: without it, a stale heart-unfilled UI (#6020) could lead
    // the user to create a second, duplicate live reaction whose original
    // becomes un-deletable via the normal unlike flow.
    final alreadyLikedByCoordinate =
        addressableId != null &&
        addressableId.isNotEmpty &&
        _likeRecordForCoordinate(addressableId) != null;
    if (_likeRecords.containsKey(eventId) || alreadyLikedByCoordinate) {
      throw AlreadyLikedException(eventId);
    }

    final interactionToken = _beginInteraction(
      eventId,
      addressableId: addressableId,
    );
    final interactionRevision = ++_nextInteractionRevision;
    try {
      // Snapshot for rollback if the network publish fails
      final previousCount = _readCachedLikeCount(
        eventId,
        addressableId: addressableId,
      );

      // 1. Optimistic-first: write to memory + local storage and tick the
      // watchLikedEventIds stream BEFORE any network I/O. The UI flips here.
      // Mirrors FollowRepository.follow's order-of-operations so likes match
      // the design rabble described — local DB first, network confirms.
      // Storage write is awaited so the placeholder survives an app crash
      // before sync; PendingActionService (offline) and executeLikeAction
      // (sync) reconcile the placeholder ID with the real reaction event ID.
      final placeholderId = 'pending_like_${interactionRevision}_$eventId';
      final placeholder = LikeRecord(
        targetEventId: eventId,
        reactionEventId: placeholderId,
        createdAt: DateTime.now(),
        addressableId: addressableId,
      );
      _indexLikeRecord(placeholder);
      await _bestEffortLocalStorage(
        () async => _localStorage?.saveLikeRecord(placeholder),
        description: 'saving the like placeholder',
        site: LikesRepositoryReportableSites.likeEventSavePlaceholder,
      );
      if (previousCount != null) {
        _writeCachedLikeCount(
          eventId,
          previousCount + 1,
          addressableId: addressableId,
        );
      }
      _emitLikedIds();

      // 2. Offline → leave the optimistic state in place; queue replays later
      if (_isOnline != null && !_isOnline() && _queueOfflineAction != null) {
        await _queueOfflineAction(
          isLike: true,
          eventId: eventId,
          authorPubkey: authorPubkey,
          addressableId: addressableId,
          targetKind: targetKind,
        );
        return placeholderId;
      }

      // Join the startup snapshot, then adopt any live `+` it or the live
      // subscription already indexed for the target or its coordinate. Only
      // an incomplete snapshot — timed out, capped, relay-less, failed, or
      // never run — still sends this tap to the relay for the target itself;
      // a complete one keeps ordinary likes off that read path. Replay keeps
      // its own relay check because a publish may have landed after the
      // snapshot without its OK reaching the client. The placeholder is
      // already indexed, so a second tap inside either wait still trips the
      // check above.
      _inFlightLikePublishPlaceholders.add(placeholderId);
      await _joinStartupReconciliation();
      final reconciled = _reconciledLikeRecord(
        eventId,
        addressableId: addressableId,
      );
      final check = reconciled != null || _hasCompleteRelayReactionSnapshot
          ? (newest: reconciled, isConclusive: true)
          : await _checkRelayForLiveReactionOrUnknown(
              eventId,
              addressableId: addressableId,
              timeout: _settledReadTimeout,
            );
      if (!check.isConclusive && _queueOfflineAction != null) {
        // The relays could not say whether this account already likes the
        // target: publishing could mint a second live `+`, and adopting what
        // came back could revive a like it took back. The queue's replay
        // checks again before it publishes (#9004).
        _inFlightLikePublishPlaceholders.remove(placeholderId);
        if (_unlikeRequestedWhilePending.remove(placeholderId)) {
          // Taken back while the check ran, and nothing was published.
          return placeholderId;
        }
        Log.info(
          'Relays did not confirm whether $eventId is already liked; '
          'queuing the like to check again before publishing',
          name: 'LikesRepository',
          category: LogCategory.relay,
        );
        await _queueOfflineAction(
          isLike: true,
          eventId: eventId,
          authorPubkey: authorPubkey,
          addressableId: addressableId,
          targetKind: targetKind,
        );
        return placeholderId;
      }
      // Without a queue an unconfirmed check still publishes, as it always
      // has, but never adopts a like it could not prove live.
      final liveRecord = check.isConclusive ? check.newest : null;
      if (liveRecord != null) {
        _inFlightLikePublishPlaceholders.remove(placeholderId);
        if (_unlikeRequestedWhilePending.remove(placeholderId)) {
          // The like the user just took back is the relay's existing one.
          await _retractLikeUnlikedMidPublish(
            confirmed: liveRecord,
            restoredCount: previousCount,
            countEventId: eventId,
            countAddressableId: addressableId,
            alreadyCounted: true,
          );
          return liveRecord.reactionEventId;
        }
        await _adoptRemoteLikeRecord(
          liveRecord,
          site: LikesRepositoryReportableSites.likeEventSaveAdopted,
        );
        // The relay's reaction is already inside the count the UI shows.
        if (previousCount != null) {
          _writeCachedLikeCount(
            eventId,
            previousCount,
            addressableId: addressableId,
          );
        }
        _emitLikedIds();
        throw AlreadyLikedException(eventId);
      }

      // 3. Online → publish kind 7; on success swap placeholder for real id.
      // On failure, prefer queuing via [_queueOfflineAction] when wired so the
      // optimistic state survives transient relay-pool problems (e.g. all
      // configured relays in `disconnected` state at publish time but
      // [ConnectionStatusService] still reports online because at least one
      // relay is technically connected). Without a wired callback, fall back
      // to rollback + rethrow to preserve the original contract for tests
      // and non-app embedders.
      try {
        _warnMissingCoordinate(
          eventId: eventId,
          addressableId: addressableId,
          targetKind: targetKind,
        );
        final reactionEvent = await _nostrClient.sendLike(
          eventId,
          content: _likeContent,
          addressableId: addressableId,
          targetAuthorPubkey: authorPubkey,
          targetKind: targetKind,
        );

        if (reactionEvent == null) {
          throw const LikeFailedException('Failed to publish like reaction');
        }

        final confirmed = LikeRecord(
          targetEventId: eventId,
          reactionEventId: reactionEvent.id,
          createdAt: placeholder.createdAt,
          addressableId: addressableId,
        );

        _inFlightLikePublishPlaceholders.remove(placeholderId);
        if (_unlikeRequestedWhilePending.remove(placeholderId)) {
          await _retractLikeUnlikedMidPublish(
            confirmed: confirmed,
            restoredCount: previousCount == null ? null : previousCount + 1,
            countEventId: eventId,
            countAddressableId: addressableId,
            alreadyCounted: false,
          );
          return reactionEvent.id;
        }

        _indexLikeRecord(confirmed);
        await _bestEffortLocalStorage(
          () async => _localStorage?.saveLikeRecord(confirmed),
          description: 'saving the confirmed like',
          site: LikesRepositoryReportableSites.likeEventSaveConfirmed,
        );

        return reactionEvent.id;
      } on SocialPublishException catch (e, stackTrace) {
        _inFlightLikePublishPlaceholders.remove(placeholderId);
        _unlikeRequestedWhilePending.remove(placeholderId);
        if (_queueOfflineAction == null || e.result.accountRestricted) {
          _logSocialPublishFailure(
            'Like publish was not accepted',
            e,
            stackTrace,
          );
        }
        if (!e.result.accountRestricted) {
          if (_queueOfflineAction != null) {
            Log.error(
              'Like publish failed; queuing optimistic action for retry',
              name: 'LikesRepository',
              category: LogCategory.relay,
              error: e,
              stackTrace: stackTrace,
            );
            await _queueOfflineAction(
              isLike: true,
              eventId: eventId,
              authorPubkey: authorPubkey,
              addressableId: addressableId,
              targetKind: targetKind,
            );
            return placeholderId;
          }
          await _rollbackLikeIfCurrent(
            eventId: eventId,
            placeholderId: placeholderId,
            interactionToken: interactionToken,
            previousCount: previousCount,
            addressableId: addressableId,
          );
          Error.throwWithStackTrace(
            const LikeFailedException('Failed to publish like reaction'),
            stackTrace,
          );
        }
        await _rollbackLikeIfCurrent(
          eventId: eventId,
          placeholderId: placeholderId,
          interactionToken: interactionToken,
          previousCount: previousCount,
          addressableId: addressableId,
        );
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      } catch (e, stackTrace) {
        _inFlightLikePublishPlaceholders.remove(placeholderId);
        // The publish did not produce a reaction id this method can retract.
        // Drop this attempt's intent so it cannot fire against a later like.
        _unlikeRequestedWhilePending.remove(placeholderId);
        if (_queueOfflineAction != null) {
          Log.error(
            'Like publish failed; queuing optimistic action for retry',
            name: 'LikesRepository',
            category: LogCategory.relay,
            error: e,
            stackTrace: stackTrace,
          );
          await _queueOfflineAction(
            isLike: true,
            eventId: eventId,
            authorPubkey: authorPubkey,
            addressableId: addressableId,
            targetKind: targetKind,
          );
          return placeholderId;
        }
        await _rollbackLikeIfCurrent(
          eventId: eventId,
          placeholderId: placeholderId,
          interactionToken: interactionToken,
          previousCount: previousCount,
          addressableId: addressableId,
        );
        rethrow;
      }
    } finally {
      _completeInteraction(eventId, interactionToken);
    }
  }

  /// Publishes the Kind 5 for a reaction the user unliked while its own
  /// publish was still in flight (#7001).
  ///
  /// [alreadyCounted] says [confirmed] was inside the like count the UI
  /// showed before this tap — a reaction adopted from the relay — so its
  /// successful Kind 5 also removes it from the cached total. A reaction this
  /// tap published never entered that count.
  ///
  /// On failure the [confirmed] record is indexed after all, so a later
  /// unlike can still reference the real reaction id — dropping it would
  /// leave the reaction live and unreachable by the normal unlike flow.
  Future<void> _retractLikeUnlikedMidPublish({
    required LikeRecord confirmed,
    required int? restoredCount,
    required String countEventId,
    required String? countAddressableId,
    required bool alreadyCounted,
  }) async {
    try {
      final deletion = await _nostrClient.deleteEvent(
        confirmed.reactionEventId,
      );
      if (deletion == null) {
        throw const UnlikeFailedException('Failed to publish unlike deletion');
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to retract a like unliked mid-publish; keeping the record '
        'so a later unlike can reference the reaction',
        name: 'LikesRepository',
        category: LogCategory.relay,
        error: e,
        stackTrace: stackTrace,
      );
      _indexLikeRecord(confirmed);
      await _bestEffortLocalStorage(
        () async => _localStorage?.saveLikeRecord(confirmed),
        description: 'saving the confirmed like',
        site: LikesRepositoryReportableSites.likeEventSaveConfirmed,
      );
      if (restoredCount != null) {
        _writeCachedLikeCount(
          countEventId,
          restoredCount,
          addressableId: countAddressableId,
        );
      }
      _emitLikedIds();
      if (_queueOfflineAction != null) {
        await _queueOfflineAction(
          isLike: false,
          eventId: confirmed.targetEventId,
          authorPubkey: '', // Not needed for unlike
          addressableId: confirmed.addressableId,
        );
      }
      return;
    }

    // unlikeEvent already removed this tap's optimistic +1. A pre-existing
    // relay reaction was inside that count too, so its Kind 5 removes it
    // from the cached total; one this tap published was never counted.
    if (alreadyCounted) {
      _adjustCachedLikeCount(
        countEventId,
        -1,
        addressableId: countAddressableId,
      );
    }

    // The relay echoes a stored reaction on this account's own subscription
    // within milliseconds, and the startup snapshot can land in the same
    // window, so the reaction may have been re-indexed between the unlike
    // and this retraction — under the tapped target, or under the superseded
    // revision its own `e` tag names. It is retracted now; any record naming
    // it would read as liked for a like the user already took back.
    final staleTargetIds = [
      for (final record in _likeRecords.values)
        if (record.reactionEventId == confirmed.reactionEventId)
          record.targetEventId,
    ];
    if (staleTargetIds.isEmpty) return;
    for (final targetId in staleTargetIds) {
      _deindexLikeRecord(targetId);
      await _bestEffortLocalStorage(
        () async => _localStorage?.deleteLikeRecord(targetId),
        description: 'dropping a retracted reaction that was re-indexed',
        site: LikesRepositoryReportableSites.retractLikeDeleteEchoedRecord,
      );
    }
    _emitLikedIds();
  }

  /// Execute a like action directly (for use by sync service).
  ///
  /// This method bypasses offline queuing and directly publishes to relays.
  /// Used by PendingActionService to execute queued actions.
  ///
  /// A queued row can outlive the reaction it was queued for, and every
  /// replay that still publishes mints a second live `+` (#7001), so three
  /// guards run before the publish:
  ///
  /// * The record under [eventId] already holds a real reaction id — a
  ///   confirmed swap, the live subscription, or a sync filled it in while
  ///   the row sat in the queue.
  /// * [addressableId] is already liked by a *different* reaction than the
  ///   one queued for [eventId] — e.g. cross-device sync delivered a like for
  ///   this coordinate (under a different event id) while this action sat in
  ///   the offline queue. Reconciles to that reaction instead. The app-layer
  ///   queue's own dedup only cancels opposite actions on the same event id;
  ///   it has no visibility into reactions arriving from other devices
  ///   (#6020).
  /// * The relay already holds this account's live `+` on the target — the
  ///   original publish landed without its OK reaching this client, so the
  ///   queue knows only its own placeholder. Adopts that reaction instead.
  ///   This check waits up to [_queuedLikeCheckTimeout] for every relay
  ///   (#9004).
  ///
  /// When the relays cannot tell, the replay throws `LikeFailedException` so
  /// the queue retries it, and publishes on the last of
  /// [_queuedLikeCheckAttempts] attempts rather than hold the like back for
  /// good. An unlike that arrives while the replay runs, or between its
  /// attempts, takes back what it published or adopted, as [likeEvent] does
  /// for a tap.
  ///
  /// Throws `LikeFailedException` when the relays could not confirm the like
  /// or the publish failed, and `LikeAccountRestrictedException` when account
  /// policy rejects it.
  Future<String> executeLikeAction({
    required String eventId,
    required String authorPubkey,
    String? addressableId,
    int? targetKind,
  }) async {
    // Replay can race initialize(): both are fired unawaited at provider
    // build, and the guards below are memory-only, so an empty cache would
    // make them blind to a persisted reaction.
    await _ensureInitialized();
    // Earlier attempts that came back unconfirmed. Taken here so every exit
    // below leaves the next replay of this target starting fresh.
    final unconfirmed = _unconfirmedLikeReplays.remove(eventId);

    if (addressableId != null && addressableId.isNotEmpty) {
      final byCoordinate = _likeRecordForCoordinate(addressableId);
      final ownReactionEventId = _likeRecords[eventId]?.reactionEventId;
      if (byCoordinate != null &&
          byCoordinate.reactionEventId != ownReactionEventId) {
        if (ownReactionEventId != null &&
            _isPlaceholderId(ownReactionEventId)) {
          // Drop the queued placeholder now that the coordinate reaction
          // is authoritative; leaving it would make a later unlike resolve
          // the placeholder by event id, skip the Kind 5 publish, and
          // strand the real reaction live. NOT _deindexLikeRecord: the
          // placeholder shares the coordinate, so deindexing by event id
          // would evict the cross-device record from the coordinate index.
          _likeRecords.remove(eventId);
          await _localStorage?.deleteLikeRecord(eventId);
          _emitLikedIds();
        }
        return byCoordinate.reactionEventId;
      }
    }

    final indexedRecord = _likeRecords[eventId];
    if (indexedRecord != null &&
        !_isPlaceholderId(indexedRecord.reactionEventId)) {
      return indexedRecord.reactionEventId;
    }
    final earlierPlaceholder = unconfirmed?.placeholderId;
    if (earlierPlaceholder != null && indexedRecord == null) {
      // The placeholder an earlier attempt held is gone: the like was taken
      // back between attempts, so there is nothing left to publish.
      return earlierPlaceholder;
    }

    // While this replay checks the relays and publishes, an unlike of its
    // placeholder records the intent instead of acting on it, as during a
    // tap's own publish, and the replay takes back what it ends up holding.
    // Once the outcome is known the placeholder leaves the in-flight set, so
    // a later unlike goes to the queue like any other.
    final placeholderId = indexedRecord?.reactionEventId;
    if (placeholderId != null) {
      _inFlightLikePublishPlaceholders.add(placeholderId);
    }
    bool settleTakenBack() {
      if (placeholderId == null) return false;
      _inFlightLikePublishPlaceholders.remove(placeholderId);
      return _unlikeRequestedWhilePending.remove(placeholderId);
    }

    try {
      final check = await _checkRelayForLiveReactionOrUnknown(
        eventId,
        addressableId: addressableId,
        timeout: _queuedLikeCheckTimeout,
      );
      final remoteRecord = check.isConclusive ? check.newest : null;
      if (remoteRecord != null) {
        if (settleTakenBack()) {
          await _retractLikeUnlikedMidPublish(
            confirmed: remoteRecord,
            restoredCount: _readCachedLikeCount(
              eventId,
              addressableId: addressableId,
            ),
            countEventId: eventId,
            countAddressableId: addressableId,
            alreadyCounted: true,
          );
          return remoteRecord.reactionEventId;
        }
        await _adoptRemoteLikeRecord(
          remoteRecord,
          site: LikesRepositoryReportableSites.executeLikeActionSaveAdopted,
        );
        _emitLikedIds();
        return remoteRecord.reactionEventId;
      }
      if (!check.isConclusive) {
        final attempts = (unconfirmed?.attempts ?? 0) + 1;
        if (attempts < _queuedLikeCheckAttempts) {
          _unconfirmedLikeReplays[eventId] = (
            attempts: attempts,
            placeholderId: placeholderId,
          );
          throw const LikeFailedException(
            'Relays did not confirm whether this account already likes the '
            'target; the queue will check again',
          );
        }
        // Still unconfirmed on the last attempt. Publishing risks a second
        // `+`; holding the like back for good would lose it, which is worse.
        Log.warning(
          'Relays still did not confirm whether $eventId is already liked; '
          'publishing the queued like',
          name: 'LikesRepository',
          category: LogCategory.relay,
        );
      }

      final Event reactionEvent;
      try {
        reactionEvent = await _publishQueuedLike(
          eventId: eventId,
          authorPubkey: authorPubkey,
          addressableId: addressableId,
          targetKind: targetKind,
        );
      } on Object {
        // Taken back while it was being sent: there is nothing left to retry.
        if (settleTakenBack()) return placeholderId!;
        rethrow;
      }

      if (settleTakenBack()) {
        final shownCount = _readCachedLikeCount(
          eventId,
          addressableId: addressableId,
        );
        await _retractLikeUnlikedMidPublish(
          confirmed: LikeRecord(
            targetEventId: eventId,
            reactionEventId: reactionEvent.id,
            createdAt: indexedRecord?.createdAt ?? DateTime.now(),
            addressableId: addressableId ?? indexedRecord?.addressableId,
          ),
          restoredCount: shownCount == null ? null : shownCount + 1,
          countEventId: eventId,
          countAddressableId: addressableId,
          alreadyCounted: false,
        );
        return reactionEvent.id;
      }

      // Update local record with real event ID if we have a placeholder
      final existingRecord = _likeRecords[eventId];
      if (existingRecord != null &&
          _isPlaceholderId(existingRecord.reactionEventId)) {
        final record = LikeRecord(
          targetEventId: eventId,
          reactionEventId: reactionEvent.id,
          createdAt: existingRecord.createdAt,
          addressableId: addressableId ?? existingRecord.addressableId,
        );
        _indexLikeRecord(record);
        await _localStorage?.saveLikeRecord(record);
      }

      return reactionEvent.id;
    } finally {
      settleTakenBack();
    }
  }

  /// Publishes the Kind 7 for a queued like.
  ///
  /// Throws `LikeAccountRestrictedException` when account policy rejects it,
  /// and `LikeFailedException` when the publish otherwise fails.
  Future<Event> _publishQueuedLike({
    required String eventId,
    required String authorPubkey,
    required String? addressableId,
    required int? targetKind,
  }) async {
    final Event? reactionEvent;
    try {
      _warnMissingCoordinate(
        eventId: eventId,
        addressableId: addressableId,
        targetKind: targetKind,
      );
      reactionEvent = await _nostrClient.sendLike(
        eventId,
        content: _likeContent,
        addressableId: addressableId,
        targetAuthorPubkey: authorPubkey,
        targetKind: targetKind,
      );
    } on SocialPublishException catch (e, stackTrace) {
      _logSocialPublishFailure(
        'Queued like publish was not accepted',
        e,
        stackTrace,
      );
      if (e.result.accountRestricted) {
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      }
      Error.throwWithStackTrace(
        const LikeFailedException('Failed to publish like reaction'),
        stackTrace,
      );
    }

    if (reactionEvent == null) {
      throw const LikeFailedException('Failed to publish like reaction');
    }
    return reactionEvent;
  }

  /// Unlike an event.
  ///
  /// Creates and publishes a Kind 5 deletion event referencing the
  /// original reaction event. Removes the like record from local storage.
  ///
  /// If the device is offline and offline queuing is enabled, the action
  /// is queued for later sync and the UI should be updated optimistically.
  ///
  /// [addressableId], when provided, resolves the underlying reaction by
  /// coordinate when no record exists under [eventId] — the case where the
  /// like was recorded against a pre-edit version of this target (#6020).
  /// Without this fallback, unliking the current version after an edit
  /// would silently no-op on the original reaction, leaving it live and
  /// permanently un-deletable via this method.
  ///
  /// Throws `UnlikeFailedException` if the operation fails.
  /// Throws `NotLikedException` if the event is not currently liked.
  Future<void> unlikeEvent(String eventId, {String? addressableId}) async {
    await _ensureInitialized();
    // Try in-memory cache first (by event id, then by coordinate), then
    // fall back to database. This handles both the cache-not-populated-yet
    // case and the post-edit case where the record's real key is a
    // different (pre-edit) event id than the one the caller passed in.
    var record = _likeRecords[eventId];
    if (record == null && addressableId != null && addressableId.isNotEmpty) {
      record = _likeRecordForCoordinate(addressableId);
    }
    final localStorage = _localStorage;
    if (record == null && localStorage != null) {
      record = await _bestEffortLocalStorage<LikeRecord?>(
        () async {
          final stored = await localStorage.getLikeRecord(eventId);
          if (stored != null) return stored;
          if (addressableId == null || addressableId.isEmpty) return null;
          return _storedLikeRecordForCoordinate(localStorage, addressableId);
        },
        description: 'reading the like record',
        site: LikesRepositoryReportableSites.unlikeEventReadRecord,
      );
    }

    // A swallowed read failure is indistinguishable from "no such record"
    // here, so a degraded store reports "not liked" when the truth is
    // "cannot tell". Both answers end the same way — there is no reaction
    // event id to reference in a Kind 5, so nothing can be published either
    // way — and widening the contract with a second exception would push a
    // distinction the UI has no recovery for onto every caller.
    if (record == null) {
      throw NotLikedException(eventId);
    }

    // The record's own targetEventId is the correct key to deindex/delete
    // — it may be a pre-edit id the caller doesn't know about, when this
    // record was found via the addressableId fallback above.
    final resolvedEventId = record.targetEventId;

    // Snapshot for rollback if the network publish fails
    final snapshotRecord = record;
    final previousCount = _readCachedLikeCount(
      eventId,
      addressableId: addressableId,
    );

    final interactionToken = _beginInteraction(
      eventId,
      addressableId: addressableId,
    );
    try {
      // 1. Optimistic-first: remove from memory + local storage and tick the
      // watchLikedEventIds stream BEFORE any network I/O (mirror of likeEvent).
      _deindexLikeRecord(resolvedEventId);
      await _bestEffortLocalStorage(
        () async => _localStorage?.deleteLikeRecord(resolvedEventId),
        description: 'deleting the like record',
        site: LikesRepositoryReportableSites.unlikeEventDeleteRecord,
      );
      _decrementLikeCountCache(eventId, addressableId: addressableId);
      _emitLikedIds();

      // 2. Offline → leave the optimistic state in place; queue replays later
      if (_isOnline != null && !_isOnline() && _queueOfflineAction != null) {
        await _queueOfflineAction(
          isLike: false,
          eventId: resolvedEventId,
          authorPubkey: '', // Not needed for unlike
          addressableId: snapshotRecord.addressableId ?? addressableId,
        );
        return;
      }

      // 3. Online → publish kind 5 (deferred while the like is still in
      // flight; see [_unlikeRequestedWhilePending]).
      // On failure, prefer queuing via [_queueOfflineAction] when wired so the
      // optimistic unlike survives transient relay-pool problems (mirror of
      // [likeEvent]). Without a wired callback, fall back to rollback +
      // rethrow to preserve the original contract.
      if (_isPlaceholderId(snapshotRecord.reactionEventId)) {
        // The real reaction id does not exist yet, so nothing can be referenced
        // in a Kind 5 here. If this placeholder belongs to a currently awaited
        // publish, record the intent for that exact attempt — [likeEvent] or
        // [executeLikeAction] retracts it the moment the publish resolves
        // (#7001).
        if (_inFlightLikePublishPlaceholders.contains(
          snapshotRecord.reactionEventId,
        )) {
          _unlikeRequestedWhilePending.add(snapshotRecord.reactionEventId);
        } else if (_queueOfflineAction != null) {
          // Otherwise the like is waiting in the queue, which drops it when
          // this unlike arrives instead of publishing it later (#9004).
          await _queueOfflineAction(
            isLike: false,
            eventId: resolvedEventId,
            authorPubkey: '', // Not needed for unlike
            addressableId: snapshotRecord.addressableId ?? addressableId,
          );
        }
        return;
      }

      try {
        final deletionEvent = await _nostrClient.deleteEvent(
          snapshotRecord.reactionEventId,
        );
        if (deletionEvent == null) {
          throw const UnlikeFailedException(
            'Failed to publish unlike deletion',
          );
        }
      } on SocialPublishException catch (e, stackTrace) {
        if (_queueOfflineAction == null || e.result.accountRestricted) {
          _logSocialPublishFailure(
            'Unlike publish was not accepted',
            e,
            stackTrace,
          );
        }
        if (!e.result.accountRestricted) {
          if (_queueOfflineAction != null) {
            Log.error(
              'Unlike publish failed; queuing optimistic action for retry',
              name: 'LikesRepository',
              category: LogCategory.relay,
              error: e,
              stackTrace: stackTrace,
            );
            await _queueOfflineAction(
              isLike: false,
              eventId: resolvedEventId,
              authorPubkey: '',
              addressableId: snapshotRecord.addressableId ?? addressableId,
            );
            return;
          }
          await _restoreUnlikeIfCurrent(
            eventId: eventId,
            resolvedEventId: resolvedEventId,
            snapshotRecord: snapshotRecord,
            interactionToken: interactionToken,
            previousCount: previousCount,
            addressableId: addressableId,
          );
          Error.throwWithStackTrace(
            const UnlikeFailedException('Failed to publish unlike deletion'),
            stackTrace,
          );
        }
        // Funnelcake deliberately exempts Kind 5 erasure requests from account
        // enforcement. Keep this terminal branch for other trusted deployments
        // and for policy changes, but do not publish a compensating deletion.
        await _restoreUnlikeIfCurrent(
          eventId: eventId,
          resolvedEventId: resolvedEventId,
          snapshotRecord: snapshotRecord,
          interactionToken: interactionToken,
          previousCount: previousCount,
          addressableId: addressableId,
        );
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      } catch (e, stackTrace) {
        if (_queueOfflineAction != null) {
          Log.error(
            'Unlike publish failed; queuing optimistic action for retry',
            name: 'LikesRepository',
            category: LogCategory.relay,
            error: e,
            stackTrace: stackTrace,
          );
          await _queueOfflineAction(
            isLike: false,
            eventId: resolvedEventId,
            authorPubkey: '', // Not needed for unlike
            addressableId: snapshotRecord.addressableId ?? addressableId,
          );
          return;
        }
        await _restoreUnlikeIfCurrent(
          eventId: eventId,
          resolvedEventId: resolvedEventId,
          snapshotRecord: snapshotRecord,
          interactionToken: interactionToken,
          previousCount: previousCount,
          addressableId: addressableId,
        );
        rethrow;
      }
    } finally {
      _completeInteraction(eventId, interactionToken);
    }
  }

  /// Execute an unlike action directly (for use by sync service).
  ///
  /// This method bypasses offline queuing and directly publishes to relays.
  /// Used by PendingActionService to execute queued actions.
  ///
  /// [addressableId] resolves the record by coordinate when [eventId] finds
  /// nothing — mirrors [unlikeEvent]'s fallback for the same reason (#6020).
  ///
  /// [unlikeEvent] removes the record before it queues the unlike, so the
  /// replay usually finds none. It then looks for the account's live like on
  /// the relays and deletes that, and does nothing when they conclusively
  /// hold none (#10922).
  ///
  /// Throws `UnlikeFailedException` when the relays cannot confirm whether
  /// the like is still live, or no public key is available to ask them, so
  /// the queue retries, or when the deletion fails;
  /// `LikeAccountRestrictedException` when account policy rejects it.
  Future<void> executeUnlikeAction(
    String eventId, {
    String? addressableId,
  }) async {
    _markVoteCountChanged(eventId, addressableId);
    // Usually gone: [unlikeEvent] removes the record before it queues this.
    var record = _likeRecords[eventId];
    if (record == null && addressableId != null && addressableId.isNotEmpty) {
      record = _likeRecordForCoordinate(addressableId);
    }
    if (record == null && _localStorage != null) {
      record = await _localStorage.getLikeRecord(eventId);
      if (record == null && addressableId != null && addressableId.isNotEmpty) {
        record = await _storedLikeRecordForCoordinate(
          _localStorage,
          addressableId,
        );
      }
    }

    // The like was published and the unlike's own removal took the record.
    final removedByUnlike = record == null;
    if (record == null) {
      // Without the account's key the relays cannot be asked, and the check
      // below would read that as "no like", dropping the unlike unsent.
      if (await _currentUserPubkey() == null) {
        throw const UnlikeFailedException(
          'No public key to look for the like with',
        );
      }
      final check = await _checkRelayForLiveReaction(
        eventId,
        addressableId: addressableId,
        timeout: _queuedLikeCheckTimeout,
      );
      if (!check.isConclusive) {
        throw const UnlikeFailedException(
          'Could not confirm whether the like is still live',
        );
      }
      record = check.newest;
      if (record == null) return;
    }

    final resolvedEventId = record.targetEventId;

    // Skip publishing if this was a pending like
    if (_isPlaceholderId(record.reactionEventId)) {
      // Just clean up local storage
      _deindexLikeRecord(resolvedEventId);
      await _localStorage?.deleteLikeRecord(resolvedEventId);
      _emitLikedIds();
      _decrementLikeCountCache(eventId, addressableId: addressableId);
      return;
    }

    // Publish Kind 5 deletion event via NostrClient
    final Event? deletionEvent;
    try {
      deletionEvent = await _nostrClient.deleteEvent(record.reactionEventId);
    } on SocialPublishException catch (e, stackTrace) {
      _logSocialPublishFailure(
        'Queued unlike publish was not accepted',
        e,
        stackTrace,
      );
      if (e.result.accountRestricted) {
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      }
      Error.throwWithStackTrace(
        const UnlikeFailedException('Failed to publish unlike deletion'),
        stackTrace,
      );
    }

    if (deletionEvent == null) {
      throw const UnlikeFailedException('Failed to publish unlike deletion');
    }

    // [unlikeEvent] already removed the record and lowered the count.
    if (removedByUnlike) return;

    // Remove from cache and storage
    _deindexLikeRecord(resolvedEventId);
    await _localStorage?.deleteLikeRecord(resolvedEventId);
    _emitLikedIds();
    _decrementLikeCountCache(eventId, addressableId: addressableId);
  }

  /// Takes back a like the offline queue gave up on (#10922).
  ///
  /// The queue marks a like failed after its last retry or a terminal
  /// refusal. It never reached the relays, so the placeholder it left would
  /// show [eventId] as liked for good. Does nothing once the record holds a
  /// real reaction, or while a publish of the placeholder is in flight.
  Future<void> abandonLikeAction(
    String eventId, {
    String? addressableId,
  }) async {
    await _ensureInitialized();
    final placeholderId = _likeRecords[eventId]?.reactionEventId;
    if (placeholderId == null ||
        !_isPlaceholderId(placeholderId) ||
        _inFlightLikePublishPlaceholders.contains(placeholderId)) {
      return;
    }
    _deindexLikeRecord(eventId);
    await _bestEffortLocalStorage(
      () async => _localStorage?.deleteLikeRecord(eventId),
      description: 'dropping a like the queue gave up on',
      site: LikesRepositoryReportableSites.abandonLikeDeletePlaceholder,
    );
    _decrementLikeCountCache(eventId, addressableId: addressableId);
    _emitLikedIds();
  }

  /// Restores a like whose unlike the offline queue gave up on (#10922).
  ///
  /// The Kind 5 never reached the relays, so the like is still live there
  /// while this device shows it removed. Adopts it again when the relays
  /// confirm it, and leaves [eventId] unliked when they show none, cannot
  /// tell, or it was liked again in the meantime.
  Future<void> abandonUnlikeAction(
    String eventId, {
    String? addressableId,
  }) async {
    await _ensureInitialized();
    if (_likeRecords.containsKey(eventId)) return;
    final check = await _checkRelayForLiveReaction(
      eventId,
      addressableId: addressableId,
      timeout: _queuedLikeCheckTimeout,
    );
    final liveRecord = check.isConclusive ? check.newest : null;
    if (liveRecord == null || _likeRecords.containsKey(eventId)) return;
    await _adoptRemoteLikeRecord(
      liveRecord,
      site: LikesRepositoryReportableSites.abandonUnlikeRestoreRecord,
    );
    _adjustCachedLikeCount(eventId, 1, addressableId: addressableId);
    _emitLikedIds();
  }

  /// Toggle like status for an event.
  ///
  /// If the event is not liked, likes it and returns `true`.
  /// If the event is liked, unlikes it and returns `false`.
  ///
  /// Parameters:
  /// - [eventId]: The event ID to toggle like on (required)
  /// - [authorPubkey]: The pubkey of the event author (required)
  /// - [addressableId]: Optional addressable ID for Kind 30000+ events
  ///   (format: "kind:pubkey:d-tag"). When provided, adds an 'a' tag for
  ///   better discoverability of likes on addressable events like videos.
  /// - [targetKind]: Optional kind of the event being liked (e.g., 34236)
  ///
  /// This is a convenience method that combines [isLiked], [likeEvent],
  /// and [unlikeEvent].
  Future<bool> toggleLike({
    required String eventId,
    required String authorPubkey,
    String? addressableId,
    int? targetKind,
  }) async {
    await _ensureInitialized();

    // Query the database directly as source of truth to avoid cache/db
    // inconsistency after app restart. Also check by coordinate: after an
    // edit, a like recorded pre-edit resolves under a different event id
    // than the one being toggled here (#6020) — without this check,
    // toggling the (correctly, post-fix) filled heart on the current
    // version would try to *like* again instead of unliking the original.
    // Best-effort for the same reason [likeEvent]'s writes are: this is the
    // only entry point the like button uses, so an unreadable cache throwing
    // here costs the Kind 7 outright. A swallowed read falls back to the
    // in-memory cache, which is what the null-storage branch already does.
    final likedByEventId =
        await _bestEffortLocalStorage<bool?>(
          () async => _localStorage?.isLiked(eventId),
          description: 'checking the like state',
          site: LikesRepositoryReportableSites.toggleLikeReadState,
        ) ??
        _likeRecords.containsKey(eventId);
    final likedByCoordinate =
        addressableId != null &&
        addressableId.isNotEmpty &&
        _likeRecordForCoordinate(addressableId) != null;
    final isCurrentlyLiked = likedByEventId || likedByCoordinate;

    if (isCurrentlyLiked) {
      await unlikeEvent(eventId, addressableId: addressableId);
      return false;
    } else {
      await likeEvent(
        eventId: eventId,
        authorPubkey: authorPubkey,
        addressableId: addressableId,
        targetKind: targetKind,
      );
      return true;
    }
  }

  /// Get the like count for an event.
  ///
  /// Returns a cached count when available to avoid redundant relay queries
  /// (e.g. when scrolling back to a previously viewed video). Otherwise
  /// queries relays for the count of Kind 7 reactions on the event.
  /// When [addressableId] is provided, resolves the active distinct liker set
  /// from relays.
  ///
  /// This is **not** the same set [fetchEventLikers] returns: that now prefers
  /// Funnelcake, which resolves the whole coordinate and applies server-side
  /// moderation, so it can legitimately be wider or narrower than this count
  /// (#6021). The two denominators are reconciled in divine-funnelcake#626.
  ///
  /// Returns `null` when the COUNT for a non-addressable event gets no
  /// answer from any relay, or when no relay answers the read for an
  /// addressable one (#10846), or when a missed retraction could change the
  /// count. Nothing is cached then, so the next call asks again.
  ///
  /// A count that missed a readable relay is returned as a floor. It is not
  /// cached, so the next call asks again (#9223).
  ///
  /// Note: This counts all likes, not just the current user's.
  Future<int?> getLikeCount(String eventId, {String? addressableId}) async {
    final cached = _readCachedLikeCount(eventId, addressableId: addressableId);
    if (cached != null) return cached;

    int count;
    bool isComplete;

    if (addressableId != null && addressableId.isNotEmpty) {
      // Resolve the count from a filtered event fetch rather than NIP-45
      // COUNT, so downvotes and retracted reactions are excluded. Trade-off:
      // it shares the relay cap, and it settles once the first relays answer
      // rather than waiting for every relay (#10846), so the count can fall
      // below the true total.
      final resolved = await _fetchResolvedLikersByEvent(
        [eventId],
        addressableIds: {eventId: addressableId},
        waitForEveryRelay: false,
      );
      if (!resolved.answeredEventIds.contains(eventId)) return null;
      count = resolved.likersByEvent[eventId]?.length ?? 0;
      isComplete = resolved.isComplete;
    } else {
      // Query relays for the count of Kind 7 reactions on this event.
      final filterByE = Filter(kinds: const [EventKind.reaction], e: [eventId]);
      try {
        final result = await _nostrClient.countEvents([filterByE]);
        count = result.count;
        isComplete = result.isComplete;
      } on CountUnavailableException {
        return null;
      }
    }

    // A count some relay did not settle is a floor: show it, then ask again.
    if (isComplete) {
      _writeCachedLikeCount(eventId, count, addressableId: addressableId);
    }
    return count;
  }

  /// Get like counts for multiple events in a single batched query.
  ///
  /// Queries relays for the count of Kind 7 reactions on each event.
  /// This is more efficient than calling [getLikeCount] multiple times
  /// as it sends a single request with multiple event IDs in the filter.
  ///
  /// Parameters:
  /// - [eventIds]: List of event IDs to get counts for
  /// - [addressableIds]: Optional map of event ID to addressable ID for
  ///   Kind 30000+ events. When provided, also queries by 'a' tag and counts
  ///   the relay-resolved active distinct liker set — not the possibly wider
  ///   set [fetchEventLikers] serves from Funnelcake (see [getLikeCount]).
  ///
  /// Note: when any uncached id in the batch has an addressable id, *all*
  /// uncached ids in that batch are counted via the resolved distinct-liker
  /// path (deduped + filtered); a batch with no addressable ids uses the raw
  /// e-tag tally. So a non-addressable id can get either count depending on
  /// batch composition, and whichever result lands first is cached for the
  /// session.
  ///
  /// Returns [LikeCounts] mapping event ID to like count. Events with zero
  /// likes are included with a count of 0. When no relay answers the read,
  /// the ids it was asked about are left out and nothing is cached for them,
  /// so the next call asks again (#10846). When a relay answered but another
  /// did not settle, the counts are returned as a floor, their ids are listed
  /// in [LikeCounts.incompleteIds], and they are not cached (#9223).
  ///
  /// Note: This counts all likes, not just the current user's.
  Future<LikeCounts> getLikeCounts(
    List<String> eventIds, {
    Map<String, String>? addressableIds,
  }) async {
    if (eventIds.isEmpty) return const LikeCounts(counts: {});

    // Separate cached vs uncached IDs to skip relay queries for known counts
    final counts = <String, int>{};
    final uncachedIds = <String>[];
    for (final id in eventIds) {
      final cached = _readCachedLikeCount(
        id,
        addressableId: addressableIds?[id],
      );
      if (cached != null) {
        counts[id] = cached;
      } else {
        uncachedIds.add(id);
      }
    }

    if (uncachedIds.isEmpty) return LikeCounts(counts: counts);

    final uncachedAddressableIds = <String, String>{};
    if (addressableIds != null && addressableIds.isNotEmpty) {
      for (final id in uncachedIds) {
        final aId = addressableIds[id];
        if (aId != null && aId.isNotEmpty) {
          uncachedAddressableIds[id] = aId;
        }
      }
    }

    if (uncachedAddressableIds.isNotEmpty) {
      final resolved = await _fetchResolvedLikersByEvent(
        uncachedIds,
        addressableIds: uncachedAddressableIds,
        waitForEveryRelay: false,
      );
      for (final id in resolved.answeredEventIds) {
        final count = resolved.likersByEvent[id]?.length ?? 0;
        counts[id] = count;
        if (resolved.isComplete) {
          _writeCachedLikeCount(
            id,
            count,
            addressableId: uncachedAddressableIds[id],
          );
        }
      }
      return LikeCounts(
        counts: counts,
        incompleteIds: resolved.isComplete
            ? const {}
            : resolved.answeredEventIds,
      );
    }

    // NIP-45 COUNT with multiple event IDs returns total count, not per-event
    // So we need to fall back to querying events and counting client-side
    final read = await _queryChunkedDetailed(
      uncachedIds,
      (chunk) => Filter(kinds: const [EventKind.reaction], e: chunk),
      waitForEveryRelay: false,
    );
    // Count only targets whose chunk received an answer, including zeroes.
    final answeredIds = read.answeredValues;
    for (final id in answeredIds) {
      counts[id] = 0;
    }

    for (final event in read.events) {
      final targetId = _extractTargetEventId(event);
      if (targetId != null && answeredIds.contains(targetId)) {
        counts[targetId] = (counts[targetId] ?? 0) + 1;
      }
    }

    // A read some relay did not settle is a floor: return it, cache nothing.
    if (!read.isComplete) {
      return LikeCounts(counts: counts, incompleteIds: answeredIds);
    }
    for (final id in answeredIds) {
      _writeCachedLikeCount(id, counts[id]!);
    }
    return LikeCounts(counts: counts);
  }

  /// Relay corrections for supplied REST totals on [eventIds].
  ///
  /// Clean targets need no aggregate relay read. Queued actions, locally
  /// changed targets and stored own votes use [getVoteCounts], which counts
  /// each voter once and applies the latest queued intent. A queued publish
  /// already on the relay is therefore never added twice. Clean or unsettled
  /// targets are omitted, so callers retain their supplied totals for them.
  /// Joins persisted-record hydration, never the startup relay sync. An
  /// unavailable local snapshot uses aggregate reads conservatively. Dispose
  /// or a successful cache clear cancels pending corrections.
  Future<({Map<String, int> upvotes, Map<String, int> downvotes})>
  getVoteCountCorrections(
    List<String> eventIds, {
    Map<String, String> addressableIds = const {},
  }) {
    if (eventIds.isEmpty || _isDisposed) {
      return Future.value(_emptyVoteCounts);
    }
    final result = Completer<_VoteCounts>();
    _pendingVoteCorrections.add(result);
    unawaited(
      _completeVoteCorrections(
        result,
        eventIds,
        addressableIds,
        _cacheRevision,
      ),
    );
    return result.future;
  }

  Future<void> _completeVoteCorrections(
    Completer<_VoteCounts> result,
    List<String> eventIds,
    Map<String, String> addressableIds,
    int revision,
  ) async {
    try {
      final counts = await _readVoteCorrections(
        eventIds,
        addressableIds,
        revision,
      );
      if (!result.isCompleted) result.complete(counts);
    } on Object catch (error, stackTrace) {
      if (!result.isCompleted) result.completeError(error, stackTrace);
    } finally {
      _pendingVoteCorrections.remove(result);
    }
  }

  Future<_VoteCounts> _readVoteCorrections(
    List<String> eventIds,
    Map<String, String> addressableIds,
    int revision,
  ) async {
    final hydrated = await _hydrateLocalRecords(
      description: 'loading persisted reactions before REST reconciliation',
      site: LikesRepositoryReportableSites.ensureInitializedLoadRecords,
    );
    if (!_isCurrentCache(revision)) return _emptyVoteCounts;
    final queued = await _queuedLikesOn(eventIds.toSet());
    if (!_isCurrentCache(revision)) return _emptyVoteCounts;
    final refresh = [
      for (final id in eventIds)
        if (!hydrated ||
            queued.containsKey(id) ||
            _locallyChangedVoteTargets.contains(id) ||
            _locallyChangedVoteTargets.contains(addressableIds[id]) ||
            _likeRecords.containsKey(id) ||
            (addressableIds[id] != null &&
                _likeRecordForCoordinate(addressableIds[id]!) != null) ||
            _lookupDownvoteRecord(id, addressableIds[id]) != null)
          id,
    ];
    if (refresh.isEmpty) return _emptyVoteCounts;
    final counts = await getVoteCounts(refresh, addressableIds: addressableIds);
    return _isCurrentCache(revision) ? counts : _emptyVoteCounts;
  }

  /// Get vote counts (upvotes and downvotes) for multiple events.
  ///
  /// Queries relays for Kind 7 reactions on each event, differentiating
  /// between `+` or empty (upvote) and `-` (downvote) content. Emoji
  /// reactions are not votes (NIP-25).
  ///
  /// Pass [addressableIds] — event id to `kind:pubkey:d-tag` coordinate — for
  /// targets that are addressable. An edit republishes such a target under a
  /// new event id, so every vote cast against the previous revision is only
  /// reachable by coordinate; an `e`-only query reports zero and the score
  /// vanishes for every viewer the moment the target is edited (#6124).
  ///
  /// The current user's like or unlike that is still queued counts as
  /// published, so the totals agree with [getUserVoteStatuses] (#10922).
  ///
  /// A target whose votes the relays did not settle, even when read again
  /// with a longer budget, is left out of both maps: its count is unknown,
  /// not zero (#10996).
  ///
  /// Returns a record of upvote and downvote count maps.
  Future<({Map<String, int> upvotes, Map<String, int> downvotes})>
  getVoteCounts(
    List<String> eventIds, {
    Map<String, String> addressableIds = const {},
  }) async {
    if (eventIds.isEmpty) {
      return (upvotes: <String, int>{}, downvotes: <String, int>{});
    }

    final eventIdByCoordinate = _voteTargetsByCoordinate(
      eventIds,
      addressableIds,
    );
    // Read the queue before the relays: a vote already gone from it was
    // published, so the relay read that follows has it, and one still in it
    // is counted once even if its publish lands during that read.
    final queuedLikesFuture = _queuedLikesOn(eventIds.toSet());

    final snapshot = await _readVotes(eventIds, eventIdByCoordinate);

    final upvotes = <String, int>{
      for (final eventId in eventIds)
        if (!snapshot.unknownTargets.contains(eventId)) eventId: 0,
    };
    final downvotes = {...upvotes};

    // One vote per account per target, decided by the account's newest
    // surviving reaction. Kind 7 is a regular event, so a relay keeps every
    // reaction an account publishes; counting events would let one account
    // cast any number of votes and set a comment's place in the Top order.
    final newestVoteByVoter = <(String, String), Event>{};
    for (final (:targetId, :vote) in snapshot.votes) {
      final key = (targetId, vote.pubkey);
      final current = newestVoteByVoter[key];
      if (current == null || _isNewerReaction(vote, current)) {
        newestVoteByVoter[key] = vote;
      }
    }

    final isDownvoteByVoter = {
      for (final MapEntry(:key, value: event) in newestVoteByVoter.entries)
        key: event.content == _downvoteContent,
    };
    final queuedLikes = await queuedLikesFuture;
    final viewer = queuedLikes.isEmpty ? null : await _currentUserPubkey();
    if (viewer != null) {
      for (final MapEntry(key: targetId, value: isLike)
          in queuedLikes.entries) {
        if (!upvotes.containsKey(targetId)) continue;
        final key = (targetId, viewer);
        if (isLike) {
          isDownvoteByVoter[key] = false;
        } else if (isDownvoteByVoter[key] == false) {
          isDownvoteByVoter.remove(key);
        }
      }
    }

    for (final MapEntry(key: (targetId, _), value: isDownvote)
        in isDownvoteByVoter.entries) {
      if (isDownvote) {
        downvotes[targetId] = downvotes[targetId]! + 1;
      } else {
        upvotes[targetId] = upvotes[targetId]! + 1;
      }
    }

    return (upvotes: upvotes, downvotes: downvotes);
  }

  /// Get the user's current vote status for multiple events.
  ///
  /// Pass [addressableIds] for addressable targets, for the same reason
  /// [getVoteCounts] needs it: without the coordinate the voter's own arrow
  /// silently un-fills after the target is edited (#6124).
  ///
  /// A like or unlike that is still queued counts as published (#10922).
  ///
  /// Returns the sets of event IDs the user has upvoted or downvoted.
  /// `unknownIds` names the targets whose votes could not be settled, even
  /// when read again with a longer budget: the sets say nothing about those
  /// targets, and stay right for the rest (#10996). Only a proven answer
  /// settles a target, since a short one would clear the arrow of a vote that
  /// is still live or keep the arrow of one already taken back (#10809).
  Future<
    ({Set<String> upvotedIds, Set<String> downvotedIds, Set<String> unknownIds})
  >
  getUserVoteStatuses(
    List<String> eventIds, {
    Map<String, String> addressableIds = const {},
  }) async {
    if (eventIds.isEmpty) {
      return (
        upvotedIds: <String>{},
        downvotedIds: <String>{},
        unknownIds: <String>{},
      );
    }

    // Signed out: both queries below are author-scoped, and a null author
    // would widen them to every user's votes rather than narrowing to none.
    final pubkey = await _currentUserPubkey();
    if (pubkey == null) {
      return (
        upvotedIds: <String>{},
        downvotedIds: <String>{},
        unknownIds: <String>{},
      );
    }

    final eventIdByCoordinate = _voteTargetsByCoordinate(
      eventIds,
      addressableIds,
    );
    // Read before the relays, as in [getVoteCounts].
    final queuedLikesFuture = _queuedLikesOn(eventIds.toSet());

    final snapshot = await _readVotes(
      eventIds,
      eventIdByCoordinate,
      voter: pubkey,
    );

    final upvotedIds = <String>{};
    final downvotedIds = <String>{};
    for (final (:targetId, :vote) in snapshot.votes) {
      if (vote.content == _downvoteContent) {
        downvotedIds.add(targetId);
      } else {
        upvotedIds.add(targetId);
      }
    }

    final queuedLikes = await queuedLikesFuture;
    for (final MapEntry(key: targetId, value: isLike) in queuedLikes.entries) {
      if (isLike) {
        upvotedIds.add(targetId);
        downvotedIds.remove(targetId);
      } else {
        upvotedIds.remove(targetId);
      }
    }

    return (
      upvotedIds: upvotedIds,
      downvotedIds: downvotedIds,
      unknownIds: snapshot.unknownTargets,
    );
  }

  /// Reads the live votes on [eventIds], and reads once more, with a longer
  /// budget, the targets whose first read did not finish (#10996).
  ///
  /// With [voter], only that account's votes and deletions are read, and a
  /// target settles only on a proven answer (#10809). Without it, every
  /// account's votes are read, and a relay's answer settles a target.
  Future<_VoteSnapshot> _readVotes(
    List<String> eventIds,
    Map<String, String> eventIdByCoordinate, {
    String? voter,
  }) async {
    final first = await _readVotesOnce(
      eventIds,
      eventIdByCoordinate,
      voter: voter,
      timeout: _voteReadTimeout,
    );
    final unknown = first.unknownTargets;
    if (unknown.isEmpty) return first;

    final again = await _readVotesOnce(
      eventIds,
      eventIdByCoordinate,
      voter: voter,
      timeout: _voteRereadTimeout,
      targetsToRead: unknown,
    );
    return (
      votes: [...first.votes, ...again.votes],
      unknownTargets: again.unknownTargets,
    );
  }

  /// One read of the live votes on [eventIds], by `#e` and by coordinate.
  ///
  /// A target is unknown, and its votes left out, when a read asking for it,
  /// or for the retractions of a vote found on it, ended without a relay's
  /// answer.
  Future<_VoteSnapshot> _readVotesOnce(
    List<String> eventIds,
    Map<String, String> eventIdByCoordinate, {
    required Duration timeout,
    String? voter,
    Set<String>? targetsToRead,
  }) async {
    // Narrow the queries, not target resolution: a reaction returned for a
    // copied ancestor tag must still resolve to its already-settled target.
    final readIds = targetsToRead == null
        ? eventIds
        : eventIds.where(targetsToRead.contains).toList();
    final readCoordinates = [
      for (final MapEntry(key: coordinate, value: eventId)
          in eventIdByCoordinate.entries)
        if (targetsToRead == null || targetsToRead.contains(eventId))
          coordinate,
    ];
    // A proof needs a `limit`: without one, a relay that publishes no
    // `max_limit` counts as possibly capped once it returns a single vote.
    Filter votesOn({List<String>? e, List<String>? a}) => Filter(
      kinds: const [EventKind.reaction],
      authors: voter == null ? null : [voter],
      e: e,
      a: a,
      limit: voter == null ? null : _defaultReactionFetchLimit,
    );
    final reads = await Future.wait([
      _readVoteChunks(
        readIds,
        (chunk) => votesOn(e: chunk),
        timeout: timeout,
        requireProof: voter != null,
      ),
      _readVoteChunks(
        readCoordinates,
        (chunk) => votesOn(a: chunk),
        timeout: timeout,
        requireProof: voter != null,
      ),
    ]);
    final unknownTargets = <String>{
      ...reads[0].unfinished,
      for (final coordinate in reads[1].unfinished)
        ?eventIdByCoordinate[coordinate],
    };

    // Retracted votes have to be excluded. The coordinate leg reaches
    // reactions cast against every earlier revision of the target, including
    // ones their author has since deleted — switching an upvote to a downvote
    // on an edited reply publishes exactly that pair (#6124). Emoji reactions
    // are dropped first, since a retracted emoji can't change a vote. A relay
    // that ignores `authors`, or a merged cache hit, must not give [voter]
    // someone else's vote.
    final votesById = {
      for (final event in [...reads[0].events, ...reads[1].events])
        if (_isVoteReaction(event) && (voter == null || event.pubkey == voter))
          event.id: event,
    };
    final retractions = await _readVoteRetractions(
      votesById,
      voter: voter,
      timeout: timeout,
    );

    final knownEventIds = eventIds.toSet();
    final votes = <({String targetId, Event vote})>[];
    for (final vote in votesById.values) {
      final targetId = _resolveVoteTarget(
        vote,
        knownEventIds,
        eventIdByCoordinate,
      );
      if (targetId == null ||
          (targetsToRead != null && !targetsToRead.contains(targetId)) ||
          retractions.retracted.contains(vote.id)) {
        continue;
      }
      if (retractions.undecided.contains(vote.id)) {
        unknownTargets.add(targetId);
      } else {
        votes.add((targetId: targetId, vote: vote));
      }
    }
    return (
      votes: [
        for (final entry in votes)
          if (!unknownTargets.contains(entry.targetId)) entry,
      ],
      unknownTargets: unknownTargets,
    );
  }

  /// Reads the retractions of [votesById]: a vote is retracted when a
  /// deletion its own author signed names it, and undecided when the read
  /// asking for it ended without a relay's answer, or without proof of it
  /// when the votes are [voter]'s.
  Future<_Retractions> _readVoteRetractions(
    Map<String, Event> votesById, {
    required Duration timeout,
    String? voter,
  }) async {
    final read = await _readVoteChunks(
      votesById.keys.toList(),
      (chunk) => Filter(
        kinds: const [EventKind.eventDeletion],
        authors: voter == null ? null : [voter],
        e: chunk,
        limit: voter == null ? null : _defaultReactionFetchLimit,
      ),
      timeout: timeout,
      requireProof: voter != null,
    );
    final retracted = <String>{};
    for (final deletion in read.events) {
      for (final tag in deletion.tags) {
        if (tag.length > 1 && tag[0] == 'e') {
          final vote = votesById[tag[1]];
          if (vote != null && vote.pubkey == deletion.pubkey) {
            retracted.add(vote.id);
          }
        }
      }
    }
    return (
      retracted: retracted,
      undecided: read.unfinished.difference(retracted),
    );
  }

  /// Runs [buildFilter] over [values] in chunks, as [_queryChunked] does, and
  /// names the values whose chunk ended without a relay's answer.
  ///
  /// Without [requireProof] a chunk settles shortly after the first relays
  /// answer, so a silent extra relay does not hold it to its deadline. With
  /// it, a chunk waits for every relay and needs [_provesAbsence] too.
  Future<_ChunkedVoteRead> _readVoteChunks(
    List<String> values,
    Filter Function(List<String> chunk) buildFilter, {
    required Duration timeout,
    required bool requireProof,
  }) async {
    if (values.isEmpty) {
      return (events: const <Event>[], unfinished: const <String>{});
    }

    final chunks = _chunkStrings(values, _reqEidChunkSize);
    final filters = [for (final chunk in chunks) buildFilter(chunk)];
    final results = await Future.wait([
      for (final filter in filters)
        _nostrClient.readEvents(
          [filter],
          requireAllRelaysSettled: requireProof,
          timeout: timeout,
        ),
    ]);
    return (
      events: {
        for (final result in results)
          for (final event in result.events) event.id: event,
      }.values.toList(),
      unfinished: {
        for (var i = 0; i < chunks.length; i++)
          if (!_aRelayAnswered(results[i]) ||
              (requireProof && !_provesAbsence(results[i], filters[i])))
            ...chunks[i],
      },
    );
  }

  /// Whether [read] ended on a relay's answer: a network relay sent `EOSE`
  /// and the read did not stop at its deadline. A relay's `CLOSED`, a dropped
  /// socket or a read no relay took is no answer, though one relay refusing
  /// beside another's `EOSE` still leaves an answer (#10996).
  static bool _aRelayAnswered(QueryResult read) =>
      read.answeredNetworkRelayCount > 0 && read.endedBy != QueryEnd.deadline;

  /// The current user's queued vote on each of [targets]: `true` for a
  /// queued like, `false` for a queued unlike, decided by the newest queued
  /// action. Empty when nothing is queued or the queue cannot be read, which
  /// leaves the relays' answer as it is.
  Future<Map<String, bool>> _queuedLikesOn(Set<String> targets) async {
    final reader = _queuedLikeActions;
    if (reader == null) return const {};
    final actions = await _bestEffortLocalStorage(
      reader,
      description: 'reading the queued likes',
      site: LikesRepositoryReportableSites.readQueuedLikeActions,
    );
    return {
      for (final action in actions ?? const <QueuedLikeAction>[])
        if (targets.contains(action.eventId)) action.eventId: action.isLike,
    };
  }

  /// Inverts [addressableIds] into a coordinate → event-id lookup, limited to
  /// the ids actually being queried and skipping blank coordinates.
  Map<String, String> _voteTargetsByCoordinate(
    List<String> eventIds,
    Map<String, String> addressableIds,
  ) {
    final byCoordinate = <String, String>{};
    for (final eventId in eventIds) {
      final coordinate = addressableIds[eventId];
      if (coordinate != null && coordinate.isNotEmpty) {
        byCoordinate[coordinate] = eventId;
        // Divine tagged votes on a Kind 34235 video with this key (#10776).
        // A real coordinate keeps its entry over an alias.
        final legacy = legacyVideoCoordinateFor(coordinate);
        if (legacy != null) byCoordinate.putIfAbsent(legacy, () => eventId);
      }
    }
    return byCoordinate;
  }

  /// Resolves which queried target a reaction belongs to.
  ///
  /// Matches the `e` tag first, then falls back to the `a` tag so a reaction
  /// cast against a superseded revision of an addressable target still lands
  /// on the revision the caller is currently showing (#6124). Returns `null`
  /// when the reaction targets nothing in the queried set.
  ///
  /// Scans the `e` tags last-first: NIP-25 says that when a reaction carries
  /// more than one, "the target event `id` should be last of the `e` tags".
  /// Reading forwards credits a copied ancestor tag instead of the real
  /// target — Divine's own writer emits a single `e` tag, so this only
  /// affects reactions from other clients.
  String? _resolveVoteTarget(
    Event event,
    Set<String> knownEventIds,
    Map<String, String> eventIdByCoordinate,
  ) {
    for (final tag in event.tags.reversed) {
      if (tag.isNotEmpty && tag[0] == 'e' && tag.length > 1) {
        final targetId = tag[1];
        if (knownEventIds.contains(targetId)) return targetId;
      }
    }
    if (eventIdByCoordinate.isEmpty) return null;
    final coordinate = _extractAddressableId(event);
    if (coordinate == null) return null;
    return eventIdByCoordinate[coordinate];
  }

  /// Publish a downvote (Kind 7 reaction with content '-').
  ///
  /// Writes the downvote record into [_downvoteRecords] and ticks
  /// [watchDownvotedEventIds] before the kind-7 publish. On publish failure
  /// the record is removed and the stream is ticked again.
  ///
  /// Returns the reaction event ID, or a `pending_downvote_*` placeholder
  /// when the network call hasn't been awaited yet (offline or pre-publish
  /// failure).
  ///
  /// Pass [addressableId] (`kind:pubkey:d-tag`) when the target is
  /// addressable, so the reaction carries NIP-25's `a` tag and survives an
  /// edit of the target. When [targetKind] is addressable and it is missing,
  /// the downvote is still published and the gap is logged (#6980).
  ///
  /// Before publishing it looks for a live downvote this device does not
  /// hold, whether or not the target has a coordinate, and adopts it instead
  /// of publishing a second one (#10992). When the relays cannot prove
  /// whether there is one, it publishes without adopting anything (#10809).
  /// The check runs before the downvote is recorded locally, so callers
  /// serialise downvotes on one target, as `CommentReactionsBloc` does per
  /// comment.
  ///
  /// Throws [AlreadyDownvotedException] if the event is already downvoted.
  /// Throws [LikeFailedException] if the publish fails.
  Future<String> downvoteEvent({
    required String eventId,
    required String authorPubkey,
    int? targetKind,
    String? addressableId,
  }) async {
    await _ensureInitialized();

    if (_lookupDownvoteRecord(eventId, addressableId) != null) {
      throw AlreadyDownvotedException(eventId);
    }
    final check = await _checkForLiveDownvote(
      eventId,
      addressableId: addressableId,
    );
    final liveDownvote = check.isConclusive ? check.newest : null;
    if (liveDownvote != null) {
      _indexDownvoteRecord(liveDownvote);
      _emitDownvotedIds();
      throw AlreadyDownvotedException(eventId);
    }
    if (!check.isConclusive) {
      Log.info(
        'Relays did not confirm whether $eventId is already downvoted; '
        'publishing without adopting a downvote',
        name: 'LikesRepository',
        category: LogCategory.relay,
      );
    }

    // 1. Record the downvote and tick the stream before the publish. Unlike
    // [likeEvent], this comes after the relay check above.
    final placeholderId = 'pending_downvote_$eventId';
    final placeholder = LikeRecord(
      targetEventId: eventId,
      reactionEventId: placeholderId,
      createdAt: DateTime.now(),
      addressableId: addressableId,
    );
    _markVoteCountChanged(eventId, addressableId);
    _indexDownvoteRecord(placeholder);
    _emitDownvotedIds();

    // 2. Online → publish kind 7 with '-'; on success swap the placeholder
    // for the real id, on failure roll back memory + stream.
    try {
      _warnMissingCoordinate(
        eventId: eventId,
        addressableId: addressableId,
        targetKind: targetKind,
      );
      final reactionEvent = await _nostrClient.sendLike(
        eventId,
        content: _downvoteContent,
        addressableId: addressableId,
        targetAuthorPubkey: authorPubkey,
        targetKind: targetKind,
      );

      if (reactionEvent == null) {
        throw const LikeFailedException('Failed to publish downvote reaction');
      }

      _indexDownvoteRecord(
        LikeRecord(
          targetEventId: eventId,
          reactionEventId: reactionEvent.id,
          createdAt: placeholder.createdAt,
          addressableId: addressableId,
        ),
      );

      return reactionEvent.id;
    } on SocialPublishException catch (e, stackTrace) {
      _deindexDownvoteRecord(eventId);
      _emitDownvotedIds();
      _logSocialPublishFailure(
        'Downvote publish was not accepted',
        e,
        stackTrace,
      );
      if (e.result.accountRestricted) {
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      }
      Error.throwWithStackTrace(
        const LikeFailedException('Failed to publish downvote reaction'),
        stackTrace,
      );
    } catch (_) {
      _deindexDownvoteRecord(eventId);
      _emitDownvotedIds();
      rethrow;
    }
  }

  /// Remove the current user's downvote on an event.
  ///
  /// Optimistic-first: removes the record + ticks [watchDownvotedEventIds]
  /// BEFORE the kind-5 deletion publish. On failure restores the record and
  /// re-ticks the stream. Mirrors [unlikeEvent].
  ///
  /// Pass [addressableId] when the target is addressable: an edit mints a new
  /// event id under the same coordinate, so the coordinate is the only durable
  /// way to find the reaction afterwards. When the in-memory cache holds
  /// nothing, the startup snapshot and then the relays are consulted before
  /// giving up.
  ///
  /// Throws [NotDownvotedException] when the cache, the snapshot and the
  /// relays prove there is no live downvote for the target.
  /// Throws [UnlikeFailedException] if the relays could not say whether there
  /// is one (#10809), or if the deletion publish fails.
  Future<void> removeDownvote(String eventId, {String? addressableId}) async {
    await _ensureInitialized();

    // [_downvoteRecords] is in-memory only in v1, so a cold start leaves it
    // empty while the kind-7 downvote is still live on relays. Falling back
    // to the relay copy keeps the deletion honest: without it this throws
    // [NotDownvotedException], the caller clears its UI, and the downvote
    // survives untouched and reappears on the next fetch (#6124). A relay
    // read that ended short is not that proof, so it fails instead (#10809).
    var record = _lookupDownvoteRecord(eventId, addressableId);
    if (record == null) {
      final check = await _checkForLiveDownvote(
        eventId,
        addressableId: addressableId,
      );
      if (!check.isConclusive) {
        throw const UnlikeFailedException(
          'Relays did not confirm whether this account has a downvote to '
          'remove',
        );
      }
      record = check.newest;
    }
    if (record == null) {
      throw NotDownvotedException(eventId);
    }

    final snapshotRecord = record;

    // 1. Optimistic-first: remove from memory and tick the stream. Deindex by
    // the record's own target id: a coordinate hit can resolve to a record
    // filed under a superseded event id.
    _markVoteCountChanged(eventId, addressableId);
    _deindexDownvoteRecord(snapshotRecord.targetEventId);
    _emitDownvotedIds();

    // 2. Skip publishing deletion for placeholders that never reached the
    // relay (e.g. publish failed and the user retried before sync).
    if (_isPlaceholderId(snapshotRecord.reactionEventId)) {
      return;
    }

    // 3. Publish kind 5 deletion; on failure roll back memory + stream.
    try {
      final deletionEvent = await _nostrClient.deleteEvent(
        snapshotRecord.reactionEventId,
      );
      if (deletionEvent == null) {
        throw const UnlikeFailedException(
          'Failed to publish downvote deletion',
        );
      }
    } on SocialPublishException catch (e, stackTrace) {
      _indexDownvoteRecord(snapshotRecord);
      _emitDownvotedIds();
      _logSocialPublishFailure(
        'Downvote deletion was not accepted',
        e,
        stackTrace,
      );
      if (e.result.accountRestricted) {
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      }
      Error.throwWithStackTrace(
        const UnlikeFailedException('Failed to publish downvote deletion'),
        stackTrace,
      );
    } catch (_) {
      _indexDownvoteRecord(snapshotRecord);
      _emitDownvotedIds();
      rethrow;
    }
  }

  /// Toggle the current user's downvote on an event.
  ///
  /// Returns `true` when the event ends up downvoted, `false` when the
  /// downvote was removed. Convenience wrapper around [downvoteEvent] /
  /// [removeDownvote] mirroring [toggleLike].
  Future<bool> toggleDownvote({
    required String eventId,
    required String authorPubkey,
    int? targetKind,
    String? addressableId,
  }) async {
    await _ensureInitialized();

    if (_lookupDownvoteRecord(eventId, addressableId) != null) {
      await removeDownvote(eventId, addressableId: addressableId);
      return false;
    }

    await downvoteEvent(
      eventId: eventId,
      authorPubkey: authorPubkey,
      targetKind: targetKind,
      addressableId: addressableId,
    );
    return true;
  }

  /// Delete a reaction event by its ID (Kind 5 deletion).
  ///
  /// Used for vote switching (removing old vote before publishing new one).
  Future<void> deleteReaction(String reactionEventId) async {
    final Event? deletionEvent;
    try {
      deletionEvent = await _nostrClient.deleteEvent(reactionEventId);
    } on SocialPublishException catch (e, stackTrace) {
      _logSocialPublishFailure(
        'Reaction deletion was not accepted',
        e,
        stackTrace,
      );
      if (e.result.accountRestricted) {
        Error.throwWithStackTrace(
          const LikeAccountRestrictedException(),
          stackTrace,
        );
      }
      Error.throwWithStackTrace(
        const UnlikeFailedException('Failed to delete reaction'),
        stackTrace,
      );
    }
    if (deletionEvent == null) {
      throw const UnlikeFailedException('Failed to delete reaction');
    }
  }

  /// Get a like record by target event ID.
  ///
  /// Returns the full [LikeRecord] including the reaction event ID,
  /// or `null` if the event is not liked.
  Future<LikeRecord?> getLikeRecord(String eventId) async {
    await _ensureInitialized();
    return _likeRecords[eventId];
  }

  /// Sync all user's reactions from relays.
  ///
  /// Fetches the user's Kind 7 events from relays and updates local storage.
  /// Also fetches the Kind 5 deletions naming them to filter out unliked
  /// reactions. This should be called on startup to ensure local state
  /// matches relay state.
  ///
  /// Both reads wait for every relay to settle. A reaction is saved only when
  /// the deletions read completed, so a short answer leaves it out rather
  /// than restoring a like that was taken back (#9004).
  ///
  /// Returns a [LikesSyncResult] containing all synced data needed by the UI.
  ///
  /// When [requireCompleteRelaySnapshot] is true, also records whether the
  /// bounded result proves that the in-memory reaction set is complete.
  /// Ordinary likes may skip their target-specific relay lookup only after
  /// that proof succeeds.
  ///
  /// Throws `SyncFailedException` if syncing fails, unless this device already
  /// holds likes to show. That includes a reactions read no relay answered,
  /// and one whose likes all wait on a deletions read that did not finish:
  /// neither shows the account has none (#11182).
  Future<LikesSyncResult> syncUserReactions({
    bool requireCompleteRelaySnapshot = false,
  }) async {
    final revision = _cacheRevision;
    if (_isDisposed) return const LikesSyncResult.empty();
    if (requireCompleteRelaySnapshot) {
      // Completeness belongs to this attempt. A later timeout or exception
      // must not inherit success from an earlier forced reconciliation.
      _hasCompleteRelayReactionSnapshot = false;
    }

    // First, load from local storage (fast). Best-effort and deliberately
    // outside the relay try/catch below: an unreadable cache must not skip
    // the authoritative relay fetch, which is the whole point of a sync.
    final localStorage = _localStorage;
    if (localStorage != null) {
      final records = await _bestEffortLocalStorage(
        localStorage.getAllLikeRecords,
        description: 'loading persisted reactions for sync',
        site: LikesRepositoryReportableSites.syncUserReactionsLoadRecords,
      );
      if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      if (records != null) {
        _indexStoredLikeRecords(records);
        _emitLikedIds();
      }
    }

    try {
      // Signed out: keep whatever local storage gave us rather than throwing —
      // there is nothing to reconcile against, which is not a sync failure.
      final pubkey = await _currentUserPubkey();
      if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      if (pubkey == null) {
        Log.warning(
          'Skipping reaction sync: signer has no public key',
          name: 'LikesRepository',
        );
        _isInitialized = true;
        return _buildSyncResult();
      }

      // Fetch the reactions, then the deletions naming them, from relays
      // (authoritative). Both wait for every relay, and only a complete
      // deletions read lets a reaction count as live (#9004).
      final reactionsFilter = Filter(
        kinds: const [EventKind.reaction],
        authors: [pubkey],
        limit: _defaultReactionFetchLimit,
      );
      final reactionsRead = await _nostrClient.readEvents(
        [reactionsFilter],
        requireAllRelaysSettled: true,
      );
      if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      final reactionEvents = reactionsRead.events;
      // Only a relay's EOSE says this account has no reactions (#11182).
      if (reactionsRead.answeredNetworkRelayCount == 0 &&
          reactionEvents.isEmpty) {
        throw const _UnansweredRelayRead();
      }
      final retractions = await _readRetractions(
        {for (final event in reactionEvents) event.id: event},
        pubkey: pubkey,
      );
      if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      if (requireCompleteRelaySnapshot) {
        _hasCompleteRelayReactionSnapshot =
            _provesAbsence(reactionsRead, reactionsFilter) &&
            retractions.undecided.isEmpty;
      }

      final newRecords = <LikeRecord>[];
      final deletedTargetIds = <String>[];
      final deletedDownvoteTargetIds = <String>[];
      var downvoteCacheChanged = false;
      var heldBackUndecidedLike = false;

      for (final event in reactionEvents) {
        final targetId = _extractTargetEventId(event);
        if (targetId == null) {
          // The global snapshot has no current target-id context with which to
          // index an `a`-only reaction. It may still match a later tap's known
          // coordinate, so this snapshot cannot license skipping that tap's
          // target-specific query.
          _hasCompleteRelayReactionSnapshot = false;
          continue;
        }

        // Skip reactions that have been deleted
        if (retractions.retracted.contains(event.id)) {
          if (_likeRecords.containsKey(targetId)) {
            deletedTargetIds.add(targetId);
          }
          if (_downvoteRecords.containsKey(targetId)) {
            deletedDownvoteTargetIds.add(targetId);
          }
          continue;
        }

        // The deletions read ended short, so this reaction may have been
        // taken back; saving it could restore a like the user removed.
        if (retractions.undecided.contains(event.id)) {
          if (_isLikeReaction(event)) heldBackUndecidedLike = true;
          continue;
        }

        if (_isLikeReaction(event)) {
          final record = LikeRecord(
            targetEventId: targetId,
            reactionEventId: event.id,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              event.createdAt * 1000,
            ),
            addressableId: _extractAddressableId(event),
          );

          // Only update if we don't have this record or the new one is
          // newer — except to backfill a missing coordinate. Rows persisted
          // before the addressable_id column existed carry no coordinate,
          // and the relay copy of the same reaction is never *newer*, so
          // without the exemption they would stay coordinate-less forever
          // (#6123). Restricted to the same reaction id: accepting a
          // different (older) coordinate-bearing reaction would repoint the
          // record at the wrong wire event, so unlike would delete the
          // wrong reaction. A retracted cached record cannot defend its
          // timestamp: an older reaction may still be live on the target.
          final existing = _likeRecords[targetId];
          final canBackfillCoordinate =
              existing != null &&
              existing.reactionEventId == record.reactionEventId &&
              (existing.addressableId == null ||
                  existing.addressableId!.isEmpty) &&
              record.addressableId != null &&
              record.addressableId!.isNotEmpty;
          if (existing == null ||
              _isPlaceholderId(existing.reactionEventId) ||
              retractions.retracted.contains(existing.reactionEventId) ||
              record.createdAt.isAfter(existing.createdAt) ||
              canBackfillCoordinate) {
            _indexLikeRecord(record);
            newRecords.add(record);
          }
        } else if (event.content == _downvoteContent) {
          final record = LikeRecord(
            targetEventId: targetId,
            reactionEventId: event.id,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              event.createdAt * 1000,
            ),
            addressableId: _extractAddressableId(event),
          );

          // Mirror the upvote freshness/retraction check; downvotes aren't
          // persisted in v1 so there's no batch save. The coordinate is indexed
          // alongside the id so an edited target still resolves (#6124).
          final existing = _downvoteRecords[targetId];
          if (existing == null ||
              retractions.retracted.contains(existing.reactionEventId) ||
              record.createdAt.isAfter(existing.createdAt)) {
            _indexDownvoteRecord(record);
            downvoteCacheChanged = true;
          }
        }
      }

      // A deletion takes back only the reaction it names. A target reacted
      // to again after an earlier reaction was taken back keeps its live
      // record, whichever of the two the relays sent first.
      bool isRetracted(LikeRecord? record) =>
          record != null &&
          retractions.retracted.contains(record.reactionEventId);

      // Remove deleted likes from cache and storage
      for (final targetId in deletedTargetIds) {
        if (!isRetracted(_likeRecords[targetId])) continue;
        _deindexLikeRecord(targetId);
        await _bestEffortLocalStorage(
          () async => localStorage?.deleteLikeRecord(targetId),
          description: 'dropping a deleted reaction',
          site: LikesRepositoryReportableSites.syncUserReactionsDeleteRecord,
        );
        if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      }

      // Remove deleted downvotes from in-memory cache (no local storage in v1)
      for (final targetId in deletedDownvoteTargetIds) {
        if (!isRetracted(_downvoteRecords[targetId])) continue;
        _deindexDownvoteRecord(targetId);
        downvoteCacheChanged = true;
      }

      // Batch save new records to storage
      if (newRecords.isNotEmpty && localStorage != null) {
        await _bestEffortLocalStorage(
          () => localStorage.saveLikeRecordsBatch(newRecords),
          description: 'persisting the synced reactions',
          site: LikesRepositoryReportableSites.syncUserReactionsSaveBatch,
        );
        if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      }

      _emitLikedIds();
      if (downvoteCacheChanged) {
        _emitDownvotedIds();
      }
      // Every like it read waits on a deletions read that did not finish,
      // so an empty result says nothing about this account (#11182).
      if (heldBackUndecidedLike && _likeRecords.isEmpty) {
        throw const _UnansweredRelayRead();
      }
      _isInitialized = true;

      return _buildSyncResult();
    } catch (e, stackTrace) {
      if (!_isCurrentCache(revision)) return const LikesSyncResult.empty();
      // If relay sync fails but we have local data, don't throw
      if (_likeRecords.isNotEmpty) {
        Log.warning(
          'Reaction sync failed; showing the likes this device holds',
          name: 'LikesRepository',
          category: LogCategory.relay,
          error: e,
          stackTrace: stackTrace,
        );
        _isInitialized = true;
        return _buildSyncResult();
      }
      throw SyncFailedException('Failed to sync user reactions: $e');
    }
  }

  /// Fetch liked event IDs from the index with a relay fallback.
  ///
  /// Unlike [syncUserReactions], this method:
  /// - Does NOT cache results locally (since it's not the current user's data)
  /// - Does NOT require authentication
  /// - Is intended for viewing other users' liked content
  ///
  /// Returns a list of event IDs that the specified user has liked,
  /// ordered by recency (most recent first).
  ///
  /// Parameters:
  /// - [pubkey]: The public key (hex) of the user whose likes to fetch
  ///
  /// Throws [FetchLikesFailedException] if the fetch fails, including a read
  /// no relay answered (#11182).
  Future<List<String>> fetchUserLikes(String pubkey) async {
    final filter = Filter(
      kinds: const [EventKind.reaction],
      authors: [pubkey],
      limit: _defaultReactionFetchLimit,
    );

    try {
      ProfileActivityPage? page;
      try {
        page = await _funnelcakeApiClient?.getProfileActivity(
          pubkey,
          ProfileActivity.reactions,
          limit: _defaultReactionFetchLimit,
        );
      } on FunnelcakeException {
        // Older deployments and unreachable indexes still have relay reads.
      }
      final events = page?.events.toList() ?? await _readAnswered(filter);
      final likedEventIds = <String>[];
      final seenIds = <String>{};

      // Sort events by createdAt descending (most recent first)
      events.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      for (final event in events) {
        // Only process '+' reactions (likes)
        if (!_isLikeReaction(event)) continue;

        final targetId = _extractTargetEventId(event);
        if (targetId != null && !seenIds.contains(targetId)) {
          seenIds.add(targetId);
          likedEventIds.add(targetId);
        }
      }

      return likedEventIds;
    } catch (e) {
      throw FetchLikesFailedException(
        'Failed to fetch likes for user $pubkey: $e',
      );
    }
  }

  /// Reads [filter], throwing [_UnansweredRelayRead] when no relay answered
  /// and nothing came back.
  ///
  /// Only a relay's EOSE says it holds nothing (NIP-01): a read that timed
  /// out, was refused with CLOSED or found no relay connected is not an
  /// empty answer (#11182). Events a read did collect, from a relay or the
  /// local event cache, are returned even when it did not finish.
  Future<List<Event>> _readAnswered(Filter filter) async {
    final read = await _nostrClient.readEvents([filter]);
    if (read.answeredNetworkRelayCount == 0 && read.events.isEmpty) {
      throw const _UnansweredRelayRead();
    }
    return read.events;
  }

  /// Fetch the list of pubkeys that liked the given video event.
  ///
  /// Prefers Funnelcake's `/api/videos/{id}/likers`, falling back to relay
  /// queries when no client is wired, the API is unreachable, or it answers
  /// with nobody. The API resolves the target's whole NIP-33 coordinate,
  /// including superseded revision ids, so it recovers reactions that carry
  /// no `a` tag and reference only a pre-edit event id — those match neither
  /// relay filter below (#6021). It also drops accounts the server has
  /// moderated, which the relay path cannot know about.
  ///
  /// The API list is checked against the relays for one thing: a liker whose
  /// reaction a kind 5 from the same key retracts on a relay the API never
  /// read is removed (#9357). The check never adds anyone — people only other
  /// relays know about, and accounts the server hides, stay the API's call —
  /// and an unfinished or failed read leaves the list as the API sent it.
  ///
  /// The relay fallback queries kind 7 (NIP-25) reactions referencing the
  /// target via the `e` tag and (when [addressableId] is provided) the `a`
  /// tag. Both filters are queried because clients may reference addressable
  /// Kind 30000+ events using either form, and querying only one would miss
  /// likers tagged with the other.
  ///
  /// Either way, the result excludes:
  /// - Reactions with content `'-'` (downvotes)
  /// - Reactions deleted via Kind 5 deletion events from their author
  /// - Likers hidden by the injected block filter (blocked/muted users)
  ///
  /// Pubkeys are deduplicated (a user who liked via both `e` and `a` tags
  /// only appears once) and ordered by reaction recency, most recent first.
  /// The list is per-liker, so it is legitimately shorter than a reaction
  /// count — never assert the two are equal.
  ///
  /// The API caps a page at [FunnelcakeApiClient.maxVideoLikersLimit], so a
  /// popular video spans several pages: pass the previous
  /// [LikersPage.nextCursor] back as [cursor] until it is null. The relay
  /// fallback is not paginated and always answers with a cursorless page.
  ///
  /// The relay fallback waits for every relay, and a page it builds from a
  /// read the relays did not finish carries [LikersPage.isComplete] `false`,
  /// so a short answer is not mistaken for everyone (#10846). An API that
  /// listed nobody is trusted over such a read when it found nobody either.
  ///
  /// Parameters:
  /// - [eventId]: Hex event ID of the target event, or — for an addressable
  ///   target that names no single version — its `d` tag, which the API
  ///   resolves the same way. The relay fallback's `e` filter matches only a
  ///   hex event id, so an addressable target depends on [addressableId]
  ///   there (required).
  /// - [addressableId]: Optional `kind:pubkey:d-tag` for Kind 30000+ events.
  /// - [cursor]: Continue a previous page. Omit it to ask for the first.
  ///
  /// Throws [FetchLikersFailedException] if the relay fallback fails.
  Future<LikersPage> fetchEventLikers({
    required String eventId,
    String? addressableId,
    String? cursor,
  }) async {
    final continuing = cursor != null && cursor.isNotEmpty;
    try {
      final fromApi = await _fetchLikersFromApi(
        eventId: eventId,
        addressableId: addressableId,
        cursor: cursor,
        isContinuation: continuing,
      );
      if (fromApi != null && fromApi.listedAnyone) return fromApi.page;

      // A cursor is a Funnelcake concept: relays cannot continue someone
      // else's page, and re-running the relay query would replay the likers
      // already on screen. So a continuation never falls back — it returns
      // the API's own page, cursor included. An empty page can still carry
      // a cursor (every row block-filtered above), and collapsing it to
      // LikersPage.empty would end the list with pages still to come. A
      // failed continuation throws from _fetchLikersFromApi instead, so
      // the caller can offer a retry.
      if (continuing) return fromApi?.page ?? LikersPage.empty;

      final resolved = await _fetchResolvedLikersByEvent(
        [eventId],
        addressableIds: addressableId == null || addressableId.isEmpty
            ? null
            : {eventId: addressableId},
        waitForEveryRelay: true,
      );
      final pubkeys = resolved.likersByEvent[eventId] ?? const <String>[];
      return LikersPage(
        pubkeys: pubkeys,
        // Reaching here with an API answer means it listed nobody.
        isComplete: resolved.isComplete || (fromApi != null && pubkeys.isEmpty),
      );
    } catch (e) {
      throw FetchLikersFailedException(
        'Failed to fetch likers for event $eventId: $e',
      );
    }
  }

  /// Likers from Funnelcake, or `null` when the API could not answer.
  ///
  /// On the first page every failure degrades to `null` so the relay path
  /// still runs — an unreachable API must not turn a working screen into an
  /// error state. On a continuation ([isContinuation]) there is no fallback
  /// to degrade to, so the failure is rethrown: swallowing it would end the
  /// list early and silently, which is the defect this pagination exists to
  /// fix (#9358).
  ///
  /// One page only: the caller follows [LikersPage.nextCursor] for the rest.
  Future<_ApiLikers?> _fetchLikersFromApi({
    required String eventId,
    String? addressableId,
    String? cursor,
    bool isContinuation = false,
  }) async {
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable || eventId.isEmpty) return null;

    try {
      final page = await client.getVideoLikers(
        eventId,
        addressableId: addressableId,
        cursor: cursor,
      );
      final blockFilter = _blockFilter;
      final filtered = blockFilter == null
          ? page.pubkeys
          : page.pubkeys.where((pubkey) => !blockFilter(pubkey));
      // Dedupe defensively so the documented per-liker guarantee holds even
      // if the endpoint ever repeats a pubkey; mirrors the relay path.
      final listed = {...filtered}.toList();
      final retracted = await _retractedLikers(page.eventIdByPubkey, listed);
      return (
        page: LikersPage(
          pubkeys: [
            for (final pubkey in listed)
              if (!retracted.contains(pubkey)) pubkey,
          ],
          nextCursor: page.nextCursor,
        ),
        listedAnyone: listed.isNotEmpty,
      );
    } on FunnelcakeException catch (e) {
      if (isContinuation) rethrow;
      Log.warning(
        'Funnelcake likers lookup failed for $eventId, '
        'falling back to relays: $e',
        name: 'LikesRepository',
        category: LogCategory.api,
      );
      return null;
    }
  }

  /// The likers in [listed] whose own reaction a kind 5 from the same key
  /// retracts on the relays (#9357).
  ///
  /// [reactionByLiker] is the reaction each API row reports: the newest one
  /// the server still counts as live. A person with another live reaction it
  /// does not report is dropped when that one is retracted. Only a kind 5 this
  /// read returned removes anyone; a read that is short, unanswered or failed
  /// leaves everyone listed. Waits at most [_settledReadTimeout], and asks
  /// about at most one chunk of well-formed ids, since they come from a REST
  /// body.
  Future<Set<String>> _retractedLikers(
    Map<String, String> reactionByLiker,
    Iterable<String> listed,
  ) async {
    final likerByReaction = <String, String>{
      for (final pubkey in listed.take(_reqEidChunkSize))
        if (reactionByLiker[pubkey] case final reactionId?
            when _eventIdPattern.hasMatch(reactionId))
          reactionId: pubkey,
    };
    if (likerByReaction.isEmpty) return const {};

    try {
      final read = await _readChunked(
        likerByReaction.keys.toList(),
        (chunk) => Filter(
          kinds: const [EventKind.eventDeletion],
          e: chunk,
          limit: _defaultReactionFetchLimit,
        ),
      );
      final retracted = <String>{};
      for (final deletion in read.events) {
        for (final tag in deletion.tags) {
          if (tag.length > 1 &&
              tag[0] == 'e' &&
              likerByReaction[tag[1]] == deletion.pubkey) {
            retracted.add(deletion.pubkey);
          }
        }
      }
      return retracted;
    } on Exception catch (e) {
      Log.warning(
        'Retraction check for the likers list failed, listing everyone '
        'the API returned: $e',
        name: 'LikesRepository',
        category: LogCategory.relay,
      );
      return const {};
    }
  }

  /// The active likers of each of [eventIds], read from the relays, and
  /// whether the reaction reads finished.
  ///
  /// Lists use the settlement rules in [_queryChunkedDetailed] and apply
  /// whatever retractions arrived. Counts require a settled retraction read
  /// before reporting a target with candidate reactions: missing a retraction
  /// could inflate the apparent floor.
  Future<
    ({
      Map<String, List<String>> likersByEvent,
      bool isComplete,
      Set<String> answeredEventIds,
    })
  >
  _fetchResolvedLikersByEvent(
    List<String> eventIds, {
    required bool waitForEveryRelay,
    Map<String, String>? addressableIds,
  }) async {
    if (eventIds.isEmpty) {
      return (
        likersByEvent: const <String, List<String>>{},
        isComplete: true,
        answeredEventIds: const <String>{},
      );
    }

    final eventIdSet = eventIds.toSet();
    final coordinates = {
      for (final entry in (addressableIds ?? const <String, String>{}).entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    };
    final aTagToEventId = <String, String>{
      // Divine tagged likes of a Kind 34235 video with its legacy key
      // (#10776). Real coordinates come after, so one wins over an alias.
      for (final entry in coordinates.entries)
        ?legacyVideoCoordinateFor(entry.value): entry.key,
      for (final entry in coordinates.entries) entry.value: entry.key,
    };

    final reads = await Future.wait([
      _queryChunkedDetailed(
        eventIds,
        (chunk) => Filter(kinds: const [EventKind.reaction], e: chunk),
        waitForEveryRelay: waitForEveryRelay,
      ),
      _queryChunkedDetailed(
        aTagToEventId.keys.toList(),
        (chunk) => Filter(kinds: const [EventKind.reaction], a: chunk),
        waitForEveryRelay: waitForEveryRelay,
      ),
    ]);
    final isComplete = reads.every((read) => read.isComplete);
    final answeredEventIds = {
      ...reads[0].answeredValues,
      for (final coordinate in reads[1].answeredValues)
        aTagToEventId[coordinate]!,
    };

    final reactionsByTarget = {
      for (final eventId in eventIds) eventId: <String, Event>{},
    };
    final allReactionsById = <String, Event>{};
    for (final event in [...reads[0].events, ...reads[1].events]) {
      allReactionsById[event.id] = event;
      final targetIds = _reactionTargetEventIds(
        event,
        eventIdSet: eventIdSet,
        aTagToEventId: aTagToEventId,
      );
      for (final targetId in targetIds) {
        reactionsByTarget[targetId]?[event.id] = event;
      }
    }

    if (allReactionsById.isEmpty) {
      return (
        likersByEvent: {for (final eventId in eventIds) eventId: <String>[]},
        isComplete: isComplete,
        answeredEventIds: answeredEventIds,
      );
    }

    final reactionIds = allReactionsById.keys.toList();
    Filter deletionFilter(List<String> chunk) =>
        Filter(kinds: const [EventKind.eventDeletion], e: chunk);

    final List<Event> deletions;
    if (waitForEveryRelay) {
      deletions = await _queryChunked(reactionIds, deletionFilter);
    } else {
      final read = await _readCountChunks(
        reactionIds,
        deletionFilter,
        requireAllRelaysSettled: true,
      );
      if (!read.isComplete) {
        return (
          likersByEvent: const <String, List<String>>{},
          isComplete: false,
          answeredEventIds: {
            for (final id in answeredEventIds)
              if (reactionsByTarget[id]!.isEmpty) id,
          },
        );
      }
      deletions = read.events;
    }
    final deletedReactionIds = _deletedReactionIds(allReactionsById, deletions);

    return (
      likersByEvent: {
        for (final entry in reactionsByTarget.entries)
          entry.key: _activeLikerPubkeys(
            entry.value.values,
            deletedReactionIds: deletedReactionIds,
          ),
      },
      isComplete: isComplete,
      answeredEventIds: answeredEventIds,
    );
  }

  /// Resolves which of [reactionsById] their own author has since retracted.
  ///
  /// Only honors a Kind 5 whose author matches the reaction's author.
  Set<String> _deletedReactionIds(
    Map<String, Event> reactionsById,
    List<Event> deletions,
  ) {
    final deleted = <String>{};
    for (final deletion in deletions) {
      for (final tag in deletion.tags) {
        if (tag.length > 1 && tag[0] == 'e') {
          final targetId = tag[1];
          final target = reactionsById[targetId];
          if (target != null && target.pubkey == deletion.pubkey) {
            deleted.add(targetId);
          }
        }
      }
    }
    return deleted;
  }

  /// Runs [buildFilter] over [values] in chunks capped at [_reqEidChunkSize]
  /// values and [_reqTagValueChunkBytes] bytes, so no single REQ frame can
  /// exceed the relay's message cap.
  ///
  /// Deduplicates by event id across chunks. An event that tags targets in
  /// two chunks can come back from both reads.
  Future<List<Event>> _queryChunked(
    List<String> values,
    Filter Function(List<String> chunk) buildFilter,
  ) async {
    if (values.isEmpty) return const <Event>[];

    final results = await Future.wait([
      for (final chunk in _chunkStrings(values, _reqEidChunkSize))
        _nostrClient.queryEvents([buildFilter(chunk)]),
    ]);
    if (results.length == 1) return results.first;
    return {
      for (final chunk in results)
        for (final event in chunk) event.id: event,
    }.values.toList();
  }

  /// [_queryChunked] that also reports completeness and which chunks received
  /// an answer.
  ///
  /// With [waitForEveryRelay] every chunk waits for every relay, so a list
  /// read does not pass a short answer off as the whole one (#10846): a slow
  /// relay is not cut off a settle window after a faster one answers, and a
  /// relay's terminal refusal counts as settled once another relay answered.
  /// The read is then complete only when no chunk ran out of time and each
  /// asked at least one relay.
  ///
  /// Without it each chunk settles a window after the first relays answer,
  /// read through `readEvents`. Each chunk must end [QueryEnd.complete]
  /// and reach every readable network relay. A failed send, early settlement,
  /// CLOSED refusal, dropped socket, deadline or evidence of truncation
  /// leaves a floor (#9223).
  Future<_CountRead> _queryChunkedDetailed(
    List<String> values,
    Filter Function(List<String> chunk) buildFilter, {
    required bool waitForEveryRelay,
  }) async {
    if (values.isEmpty) {
      return (
        events: const <Event>[],
        isComplete: true,
        answeredValues: const <String>{},
      );
    }

    if (!waitForEveryRelay) return _readCountChunks(values, buildFilter);
    final chunks = _chunkStrings(values, _reqEidChunkSize);

    final results = await Future.wait([
      for (final chunk in chunks)
        _nostrClient.queryEventsDetailed(
          [buildFilter(chunk)],
          requireAllRelaysSettled: true,
          acceptRelayClosedWhenOthersAnswered: true,
        ),
    ]);
    final answeredValues = {
      for (var i = 0; i < chunks.length; i++)
        if (!results[i].timedOut && !results[i].noRelays) ...chunks[i],
    };
    return (
      events: {
        for (final result in results)
          for (final event in result.events) event.id: event,
      }.values.toList(),
      isComplete: results.every(
        (result) => !result.timedOut && !result.noRelays,
      ),
      answeredValues: answeredValues,
    );
  }

  /// Reads chunked reaction or retraction filters and preserves count coverage.
  Future<_CountRead> _readCountChunks(
    List<String> values,
    Filter Function(List<String> chunk) buildFilter, {
    bool requireAllRelaysSettled = false,
  }) async {
    final chunks = _chunkStrings(values, _reqEidChunkSize);
    final reads = await Future.wait([
      for (final chunk in chunks)
        _nostrClient.readEvents(
          [buildFilter(chunk)],
          requireAllRelaysSettled: requireAllRelaysSettled,
        ),
    ]);
    return (
      // A single read is already deduplicated by the client.
      events: reads.length == 1
          ? reads.first.events
          : {
              for (final read in reads)
                for (final event in read.events) event.id: event,
            }.values.toList(),
      isComplete: reads.every(
        (read) =>
            read.isComplete &&
            read.answeredNetworkRelayCount > 0 &&
            read.unsentNetworkRelayCount == 0 &&
            !read.hasCapEvidence,
      ),
      answeredValues: {
        for (var i = 0; i < chunks.length; i++)
          if (reads[i].answeredNetworkRelayCount > 0) ...chunks[i],
      },
    );
  }

  /// [_queryChunked] that also says whether the relays' answer was complete.
  ///
  /// Every chunk waits for every relay to settle, so a slower relay is not
  /// cut off a settle window after the first one answers. The answer is
  /// complete only when [_provesAbsence] holds for every chunk.
  Future<_RelayRead> _readChunked(
    List<String> values,
    Filter Function(List<String> chunk) buildFilter, {
    Duration timeout = _settledReadTimeout,
  }) async {
    if (values.isEmpty) return (events: const <Event>[], isComplete: true);

    final filters = [
      for (final chunk in _chunkStrings(values, _reqEidChunkSize))
        buildFilter(chunk),
    ];
    final results = await Future.wait([
      for (final filter in filters)
        _nostrClient.readEvents(
          [filter],
          requireAllRelaysSettled: true,
          timeout: timeout,
        ),
    ]);
    return (
      events: {
        for (final result in results)
          for (final event in result.events) event.id: event,
      }.values.toList(),
      isComplete: [
        for (var i = 0; i < filters.length; i++)
          _provesAbsence(results[i], filters[i]),
      ].every((proved) => proved),
    );
  }

  /// Whether [read] of [filter] proves that an event it did not return does
  /// not exist: every relay finished on its own, none may have held events
  /// back at its result-size limit, and the answer merged with the local
  /// cache was not cut off at the filter's own limit.
  static bool _provesAbsence(QueryResult read, Filter filter) {
    final limit = filter.limit;
    return read.isComplete &&
        !read.possiblyCapped &&
        (limit == null || read.events.length < limit);
  }

  /// Reads this account's deletions of [reactionsById] and sorts the
  /// reactions by what they show.
  ///
  /// A reaction is retracted when a deletion its own author signed names it.
  /// One that no returned deletion names is proven live only when the read
  /// was complete; otherwise its retraction is undecided, since the deletion
  /// may be on a relay that did not finish answering (#9004).
  Future<_Retractions> _readRetractions(
    Map<String, Event> reactionsById, {
    required String pubkey,
    Duration timeout = _settledReadTimeout,
  }) async {
    final read = await _readChunked(
      reactionsById.keys.toList(),
      (chunk) => Filter(
        kinds: const [EventKind.eventDeletion],
        authors: [pubkey],
        e: chunk,
        limit: _defaultReactionFetchLimit,
      ),
      timeout: timeout,
    );

    final retracted = <String>{};
    for (final deletion in read.events) {
      for (final tag in deletion.tags) {
        if (tag.length > 1 && tag[0] == 'e') {
          final reaction = reactionsById[tag[1]];
          if (reaction != null && reaction.pubkey == deletion.pubkey) {
            retracted.add(reaction.id);
          }
        }
      }
    }
    return (
      retracted: retracted,
      undecided: read.isComplete
          ? const <String>{}
          : {
              for (final id in reactionsById.keys)
                if (!retracted.contains(id)) id,
            },
    );
  }

  List<List<String>> _chunkStrings(List<String> values, int chunkSize) {
    final chunks = <List<String>>[];
    var chunk = <String>[];
    var chunkBytes = 0;
    for (final value in values) {
      final valueBytes = utf8.encode(value).length;
      final closesChunk =
          chunk.length >= chunkSize ||
          (chunk.isNotEmpty &&
              chunkBytes + valueBytes > _reqTagValueChunkBytes);
      if (closesChunk) {
        chunks.add(chunk);
        chunk = <String>[];
        chunkBytes = 0;
      }
      chunk.add(value);
      chunkBytes += valueBytes;
    }
    if (chunk.isNotEmpty) chunks.add(chunk);
    return chunks;
  }

  Set<String> _reactionTargetEventIds(
    Event event, {
    required Set<String> eventIdSet,
    required Map<String, String> aTagToEventId,
  }) {
    final targetEventId = _extractTargetEventId(event);
    if (targetEventId != null && eventIdSet.contains(targetEventId)) {
      return {targetEventId};
    }

    final targetIds = <String>{};
    for (final tag in event.tags) {
      if (tag.length <= 1) continue;
      final marker = tag[0];
      final value = tag[1];
      if (marker == 'a') {
        final eventId = aTagToEventId[value];
        if (eventId != null) targetIds.add(eventId);
      }
    }
    return targetIds;
  }

  List<String> _activeLikerPubkeys(
    Iterable<Event> reactions, {
    required Set<String> deletedReactionIds,
  }) {
    final survivors =
        reactions
            .where((event) => event.content != _downvoteContent)
            .where((event) => !deletedReactionIds.contains(event.id))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final likerPubkeys = <String>[];
    final seenPubkeys = <String>{};
    for (final event in survivors) {
      if (_blockFilter?.call(event.pubkey) ?? false) continue;
      if (seenPubkeys.add(event.pubkey)) {
        likerPubkeys.add(event.pubkey);
      }
    }
    return likerPubkeys;
  }

  /// Builds a [LikesSyncResult] from the current in-memory cache.
  LikesSyncResult _buildSyncResult() {
    // Sort records by createdAt descending (most recent first)
    final sortedRecords = _likeRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final orderedEventIds = sortedRecords.map((r) => r.targetEventId).toList();
    final eventIdToReactionId = <String, String>{};
    for (final record in sortedRecords) {
      eventIdToReactionId[record.targetEventId] = record.reactionEventId;
    }

    return LikesSyncResult(
      orderedEventIds: orderedEventIds,
      eventIdToReactionId: eventIdToReactionId,
    );
  }

  /// Initialize the repository — load from local cache, then subscribe for
  /// real-time cross-device sync.
  ///
  /// Follows the same pattern as `FollowRepository.initialize()`:
  /// 1. Load persisted records from local storage for immediate UI display.
  /// 2. Set up a persistent Kind 7 subscription for live updates.
  /// 3. Reconcile the account's recent reactions and deletions. This repairs
  ///    cold or stale caches once per startup rather than making every normal
  ///    like wait for target-specific relay reads (#7001), and also backfills
  ///    coordinates for rows created before the addressable_id column (#6123).
  ///
  /// Safe to call multiple times (idempotent).
  Future<void> initialize() {
    if (_isDisposed) return Future.value();
    final inFlight = _startupReconciliationFuture;
    if (inFlight != null) return inFlight;
    if (_isInitialized) return Future.value();

    final initialization = _initializeWithFailureReset(_cacheRevision);
    _startupReconciliationFuture = initialization;
    return initialization;
  }

  Future<void> _initializeWithFailureReset(int revision) async {
    try {
      await _initialize(revision);
    } on Object {
      // A failed attempt must not poison every later like with the same cached
      // rejected future. A failure before initialization remains retryable;
      // one after the local cache/subscription are ready leaves later likes on
      // their target-specific relay safety check.
      if (_isCurrentCache(revision)) _startupReconciliationFuture = null;
      rethrow;
    }
  }

  Future<void> _initialize(int revision) async {
    await _hydrateLocalRecords(
      description: 'loading persisted reactions at startup',
      site: LikesRepositoryReportableSites.initializeLoadRecords,
    );
    if (!_isCurrentCache(revision)) return;

    final pubkey = await _currentUserPubkey();
    if (!_isCurrentCache(revision)) return;
    if (pubkey != null) {
      _subscribeToReactions(pubkey);
    }

    // Flip the flag before the backfill sync so _ensureInitialized callers
    // aren't blocked on a relay round-trip.
    _isInitialized = true;

    if (pubkey != null) {
      try {
        await syncUserReactions(requireCompleteRelaySnapshot: true);
      } on Exception catch (_) {
        // Best-effort startup reconciliation; initialize() must not fail on
        // relay errors. A later like retains its target-specific safety check
        // because the snapshot remains marked incomplete.
      }
    }
  }

  /// Subscribe to reactions for real-time sync and cross-device updates.
  ///
  /// Creates a long-running subscription to the current user's Kind 7 events.
  /// When a newer reaction arrives (from another device or this one),
  /// updates the local cache.
  void _subscribeToReactions(String currentUserPubkey) {
    // Use a deterministic subscription ID so we can unsubscribe later
    final subscriptionId = _reactionSubscriptionId = scopedSubscriptionId(
      'likes_repo_reactions',
      currentUserPubkey,
    );

    // A pending reopen of an earlier subscription would outlive dispose.
    unawaited(_reactionSubscription?.cancel());
    _reactionSubscription = RefusalRetryingSubscription(
      open: () => _nostrClient.subscribe([
        Filter(
          authors: [currentUserPubkey],
          kinds: const [EventKind.reaction],
          limit: 1,
        ),
      ], subscriptionId: subscriptionId),
      onEvent: _processIncomingReaction,
      onRefused: (reasonCategory, retryIn) => Log.warning(
        'Every relay refused the live reactions subscription '
        '(reason=$reasonCategory); retrying in ${retryIn.inSeconds}s',
        name: 'LikesRepository',
      ),
      onError: (error) => Log.warning(
        'Live reactions subscription ended: $error',
        name: 'LikesRepository',
      ),
    )..start();
  }

  /// Process an incoming Kind 7 reaction event from the subscription.
  ///
  /// Validates the event, deduplicates against existing records, and
  /// updates the in-memory cache + local storage.
  void _processIncomingReaction(Event event) {
    if (_isDisposed) return;

    // Only process Kind 7 reactions from the current user
    if (event.kind != EventKind.reaction) return;
    if (event.pubkey != _nostrClient.publicKey) return;

    final targetId = _extractTargetEventId(event);
    if (targetId == null) return;

    final createdAt = DateTime.fromMillisecondsSinceEpoch(
      event.createdAt * 1000,
    );

    if (_isLikeReaction(event)) {
      // Deduplicate upvotes. A placeholder is the absence of a real record,
      // not one to defend: the relay's echo of the reaction it stands for is
      // what upgrades it, and that echo's created_at (whole seconds) never
      // reads as newer than a placeholder stamped milliseconds earlier in
      // the same second (#7001).
      final existing = _likeRecords[targetId];
      if (existing != null &&
          !_isPlaceholderId(existing.reactionEventId) &&
          !createdAt.isAfter(existing.createdAt)) {
        return;
      }

      final record = LikeRecord(
        targetEventId: targetId,
        reactionEventId: event.id,
        createdAt: createdAt,
        addressableId: _extractAddressableId(event),
      );

      _indexLikeRecord(record);
      // Best-effort: `unawaited` attaches no error handler, so a raw
      // rejection here would surface as an uncaught async error in the app's
      // zone guard and reach Crashlytics as exactly the expected-IO noise the
      // decision matrix keeps out.
      unawaited(
        _bestEffortLocalStorage(
          () async => _localStorage?.saveLikeRecord(record),
          description: 'saving a reaction from the live subscription',
          site:
              LikesRepositoryReportableSites.processIncomingReactionSaveRecord,
        ),
      );
      _emitLikedIds();
    } else if (event.content == _downvoteContent) {
      // Mirror the like placeholder exemption above. A relay echo has
      // whole-second precision and otherwise loses to the optimistic record
      // stamped later within that same second, leaving no real id for Kind 5.
      final existing = _downvoteRecords[targetId];
      if (existing != null &&
          !_isPlaceholderId(existing.reactionEventId) &&
          !createdAt.isAfter(existing.createdAt)) {
        return;
      }

      _indexDownvoteRecord(
        LikeRecord(
          targetEventId: targetId,
          reactionEventId: event.id,
          createdAt: createdAt,
          addressableId: _extractAddressableId(event),
        ),
      );
      _emitDownvotedIds();
    }
  }

  void _decrementLikeCountCache(String eventId, {String? addressableId}) {
    _adjustCachedLikeCount(eventId, -1, addressableId: addressableId);
  }

  /// Reads the cached like count, checking event-id first then the
  /// addressable-id companion cache. Returns `null` on a full miss.
  ///
  /// Mirrors `comments_repository`'s `_readCachedCommentCount` (#4478),
  /// applied to like counts (#6020's in-scope follow-up on #4478's own
  /// suggested-but-unimplemented extension).
  int? _readCachedLikeCount(String eventId, {String? addressableId}) {
    final byEventId = _likeCountCache[eventId];
    if (byEventId != null) return byEventId;
    if (addressableId == null || addressableId.isEmpty) return null;
    return _likeCountCacheByAddressableId[addressableId];
  }

  /// Writes [count] into both caches when [addressableId] is provided.
  /// Otherwise writes only the event-id cache.
  void _writeCachedLikeCount(
    String eventId,
    int count, {
    String? addressableId,
  }) {
    _likeCountCache[eventId] = count;
    if (addressableId != null && addressableId.isNotEmpty) {
      _likeCountCacheByAddressableId[addressableId] = count;
    }
  }

  /// Adjusts the cached like count by [delta] (clamped at zero), dual-
  /// writing both caches. No-op if neither cache has a baseline value yet
  /// — an isolated delta without a known total would lie.
  void _adjustCachedLikeCount(
    String eventId,
    int delta, {
    String? addressableId,
  }) {
    final current = _readCachedLikeCount(eventId, addressableId: addressableId);
    if (current == null) return;
    final updated = current + delta;
    _writeCachedLikeCount(
      eventId,
      updated < 0 ? 0 : updated,
      addressableId: addressableId,
    );
  }

  /// Clear all local like data. Does not affect data on relays.
  ///
  /// Clears the durable store first, so the clear is all-or-nothing: if
  /// [LikesLocalStorage.clearAll] throws, the in-memory caches are left
  /// intact, nothing is emitted, and the failure reaches the caller. A clear
  /// that did not happen is therefore never reported as one.
  ///
  /// This is deliberately not routed through `_bestEffortLocalStorage`. That
  /// helper exists so a dead cache cannot block a relay publish; clearing
  /// publishes nothing, and the thing at risk here is the deletion itself.
  /// Erasing a signed-out account's rows is handled by the cleanup in
  /// `social_providers.dart`, which is likewise required to surface failures
  /// rather than swallow them.
  ///
  /// Safe to call after [dispose] -- a successful clear still clears the
  /// cache, but no stream emission is attempted.
  Future<void> clearCache() async {
    await _localStorage?.clearAll();
    _invalidateLocalReads();
    _likeRecords.clear();
    _likeRecordsByAddressableId.clear();
    _inFlightLikePublishPlaceholders.clear();
    _unlikeRequestedWhilePending.clear();
    _downvoteRecords.clear();
    _downvoteRecordsByAddressableId.clear();
    _locallyChangedVoteTargets.clear();
    _likeCountCache.clear();
    _likeCountCacheByAddressableId.clear();
    _emitLikedIds();
    _emitDownvotedIds();
    _isInitialized = false;
    _startupReconciliationFuture = null;
    _hasCompleteRelayReactionSnapshot = false;
  }

  /// Dispose of resources.
  ///
  /// Cancels the reaction subscription and closes all stream controllers.
  /// Should be called when the repository is no longer needed.
  void dispose() {
    _isDisposed = true;
    _invalidateLocalReads();
    unawaited(_reactionSubscription?.cancel());
    if (_reactionSubscriptionId != null) {
      unawaited(_nostrClient.unsubscribe(_reactionSubscriptionId!));
      _reactionSubscriptionId = null;
    }
    unawaited(_likedIdsController.close());
    unawaited(_likedAddressableIdsController.close());
    unawaited(_downvotedIdsController.close());
  }

  /// The signed-in user's pubkey, or `null` when the signer has no key.
  ///
  /// Resolves through [NostrClient.resolvePublicKey] rather than reading
  /// `publicKey` directly, so a signer that acquired its key after the client
  /// initialized is picked up here instead of leaving every author-scoped
  /// query below filtering on an empty author (#6813).
  Future<String?> _currentUserPubkey() => _nostrClient.resolvePublicKey();

  /// Ensures the repository is initialized with data from storage.
  Future<void> _ensureInitialized() async {
    if (_isInitialized || _isDisposed) return;
    final revision = _cacheRevision;
    await _hydrateLocalRecords(
      description: 'loading persisted reactions',
      site: LikesRepositoryReportableSites.ensureInitializedLoadRecords,
    );
    // Publish paths retain their existing in-memory fallback after a failed
    // storage read. REST correction can retry the separate local phase later.
    if (_isCurrentCache(revision)) _isInitialized = true;
  }

  bool _isCurrentCache(int revision) =>
      !_isDisposed && revision == _cacheRevision;

  Future<bool> _hydrateLocalRecords({
    required String description,
    required String site,
  }) {
    if (_isDisposed) return Future.value(false);
    final existing = _localHydration;
    if (existing != null) return existing.future;
    final result = Completer<bool>();
    _localHydration = result;
    unawaited(
      _loadLocalRecords(
        result,
        _cacheRevision,
        description: description,
        site: site,
      ),
    );
    return result.future;
  }

  Future<void> _loadLocalRecords(
    Completer<bool> result,
    int revision, {
    required String description,
    required String site,
  }) async {
    try {
      final storage = _localStorage;
      final records = storage == null
          ? const <LikeRecord>[]
          : await _bestEffortLocalStorage(
              storage.getAllLikeRecords,
              description: description,
              site: site,
            );
      if (!_isCurrentCache(revision)) return;
      if (records != null && storage != null) {
        _indexStoredLikeRecords(records);
        _emitLikedIds();
      }
      // A failed read is uncertainty, not an empty cache. Retry on a later
      // correction request while this request uses the aggregate relay path.
      if (records == null && identical(_localHydration, result)) {
        _localHydration = null;
      }
      if (!result.isCompleted) result.complete(records != null);
    } on Object catch (error, stackTrace) {
      if (identical(_localHydration, result)) _localHydration = null;
      if (!result.isCompleted) result.completeError(error, stackTrace);
    }
  }

  void _invalidateLocalReads() {
    _cacheRevision++;
    final hydration = _localHydration;
    _localHydration = null;
    if (hydration != null && !hydration.isCompleted) hydration.complete(false);
    for (final pending in _pendingVoteCorrections) {
      if (!pending.isCompleted) pending.complete(_emptyVoteCounts);
    }
    _pendingVoteCorrections.clear();
  }

  /// Runs a local-storage side effect that must never block a relay publish.
  ///
  /// The local database is a cache. A reaction that reached relays survives
  /// without its cache row; a reaction blocked by an unwritable cache is lost
  /// outright. Storage failures are therefore logged and swallowed.
  ///
  /// Expected IO/corruption failures are not Crashlytics-reportable (see the
  /// decision matrix in `.claude/rules/error_handling.md`); the unified log is
  /// where a degraded cache surfaces. Programming-invariant violations are
  /// routed to [_errorReporter] instead of vanishing — see
  /// [_reportIfInvariantViolation].
  ///
  /// [site] is the stable `LikesRepositoryReportableSites` identifier for
  /// this call site; [description] is the human phrasing used in the log.
  Future<T?> _bestEffortLocalStorage<T>(
    Future<T> Function() operation, {
    required String description,
    required String site,
  }) async {
    try {
      return await operation();
    } on Object catch (e, stackTrace) {
      _reportIfInvariantViolation(e, stackTrace, site: site);
      Log.warning(
        'Local like storage unavailable ($description); '
        'continuing without it: $e',
        name: 'LikesRepository',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Reports [error] when it is a programming-invariant violation.
  ///
  /// Storage IO and corruption failures arrive as `Exception`s
  /// (`SqliteException`, `IOException`) and are expected on a broken device,
  /// so per the decision matrix in `.claude/rules/error_handling.md` they
  /// stay out of Crashlytics. `Error` subtypes — `StateError`, `TypeError`,
  /// `RangeError` — mean the storage layer itself is buggy; swallowing those
  /// silently is how a real defect ships unnoticed behind a warning log.
  void _reportIfInvariantViolation(
    Object error,
    StackTrace stackTrace, {
    required String site,
  }) {
    if (error is! Error) return;
    _errorReporter?.call(error, stackTrace, site: site);
  }

  /// Extracts the target event ID from a reaction event's 'e' tag.
  ///
  /// Scans the `e` tags last-first: NIP-25 says that when a reaction carries
  /// more than one, "the target event `id` should be last of the `e` tags".
  /// Reading forwards credits a copied ancestor tag instead of the real
  /// target. Divine's own writer emits a single `e` tag, so the ordering
  /// matters when ingesting reactions from clients that include extras,
  /// including another client using the same account key.
  String? _extractTargetEventId(Event event) {
    for (final tag in event.tags.reversed) {
      if (tag.isNotEmpty && tag[0] == 'e' && tag.length > 1) {
        return tag[1];
      }
    }
    return null;
  }

  /// Extracts the addressable coordinate from a reaction event's 'a' tag.
  ///
  /// Per NIP-25, an 'a' tag SHOULD be included together with the 'e' tag
  /// when reacting to an addressable event, set to the `kind:pubkey:d-tag`
  /// coordinate. Returns `null` when absent (e.g. reactions to non-
  /// addressable targets like comments, or reactions published before this
  /// tag was added). Used to keep own-like state resolvable by coordinate
  /// across a target edit that mints a new event id (#6020).
  ///
  /// Deliberately scans forwards, unlike [_extractTargetEventId]. NIP-25
  /// states the last-wins rule for `e` and `p` tags only; for `a` it says
  /// just that one SHOULD accompany the `e` tag, so there is no specified
  /// ordering to honour and reversing would invent a convention.
  String? _extractAddressableId(Event event) {
    for (final tag in event.tags) {
      if (tag.isNotEmpty && tag[0] == 'a' && tag.length > 1) {
        return tag[1];
      }
    }
    return null;
  }

  /// Whether [reactionEventId] is an optimistic placeholder rather than the
  /// id of a reaction that reached a relay.
  static bool _isPlaceholderId(String reactionEventId) =>
      reactionEventId.startsWith('pending_');

  /// NIP-25: a reaction whose `content` is `+` or empty MUST be read as a
  /// like. Divine writes `+`; another client on the same key may write the
  /// empty form.
  static bool _isLikeReaction(Event event) =>
      event.content == _likeContent || event.content.isEmpty;

  /// Whether [event] is an upvote or a downvote. NIP-25 says an emoji
  /// reaction SHOULD NOT be read as either, so it neither counts as a vote
  /// nor replaces the account's earlier one.
  static bool _isVoteReaction(Event event) =>
      _isLikeReaction(event) || _isDownvoteReaction(event);

  /// NIP-25: a reaction whose `content` is `-` MUST be read as a downvote.
  static bool _isDownvoteReaction(Event event) =>
      event.content == _downvoteContent;

  /// Whether [event] supersedes [other] as one account's vote. Reactions
  /// from the same second are ordered by id, so every reader keeps the same
  /// one regardless of the order relays return them in.
  static bool _isNewerReaction(Event event, Event other) =>
      event.createdAt > other.createdAt ||
      (event.createdAt == other.createdAt && event.id.compareTo(other.id) > 0);

  /// The live reaction that startup reconciliation or the live subscription
  /// has already indexed for [eventId] or its coordinate, shaped exactly as
  /// [_checkRelayForLiveReaction] would return it: keyed under [eventId], so
  /// the caller's later unlike resolves it, and carrying [addressableId] when
  /// the reaction itself has no `a` tag, so adopting it evicts this tap's
  /// placeholder from the coordinate index too.
  ///
  /// The event-id slot holds this tap's own placeholder and so cannot answer
  /// alone: a like cast on a superseded revision is filed under that
  /// revision's id, and only the coordinate reveals it. Returns `null` when
  /// neither slot names a reaction that reached a relay.
  LikeRecord? _reconciledLikeRecord(
    String eventId, {
    required String? addressableId,
  }) {
    final hasCoordinate = addressableId != null && addressableId.isNotEmpty;
    LikeRecord? indexed;
    // Reconciliation needs a real reaction even when this tap's canonical
    // placeholder is indexed ahead of a legacy reaction on an earlier revision.
    for (final candidate in [
      _likeRecords[eventId],
      if (hasCoordinate) ...[
        _likeRecordsByAddressableId[addressableId],
        _likeRecordsByAddressableId[legacyVideoCoordinateFor(addressableId)],
      ],
    ]) {
      if (candidate != null && !_isPlaceholderId(candidate.reactionEventId)) {
        indexed = candidate;
        break;
      }
    }
    if (indexed == null) return null;
    final indexedCoordinate = indexed.addressableId;
    return LikeRecord(
      targetEventId: eventId,
      reactionEventId: indexed.reactionEventId,
      createdAt: indexed.createdAt,
      addressableId: indexedCoordinate != null && indexedCoordinate.isNotEmpty
          ? indexedCoordinate
          : addressableId,
    );
  }

  /// Indexes and persists a reaction the relay already holds for this
  /// account, so local state reflects it instead of minting a second one.
  Future<void> _adoptRemoteLikeRecord(
    LikeRecord record, {
    required String site,
  }) async {
    final aliasedTargetIds = [
      for (final indexed in _likeRecords.values)
        if (indexed.reactionEventId == record.reactionEventId &&
            indexed.targetEventId != record.targetEventId)
          indexed.targetEventId,
    ];
    for (final targetId in aliasedTargetIds) {
      _deindexLikeRecord(targetId);
      await _bestEffortLocalStorage(
        () async => _localStorage?.deleteLikeRecord(targetId),
        description: 'dropping an alias of an adopted relay reaction',
        site: LikesRepositoryReportableSites.adoptRemoteLikeDeleteAlias,
      );
    }
    // Also retires the placeholder this reaction replaces, under either
    // coordinate form (see _indexLikeRecord).
    _indexLikeRecord(record);
    await _bestEffortLocalStorage(
      () async => _localStorage?.saveLikeRecord(record),
      description: 'saving a reaction adopted from the relay',
      site: site,
    );
  }

  /// Awaits the startup reconciliation attempt without adopting its failure.
  ///
  /// Reconciliation is best-effort. [initialize] reports a failure to its own
  /// caller, but a like that merely joined the attempt must not fail with it:
  /// the optimistic heart is already filled and this path has published
  /// nothing to roll back or queue. The snapshot stays marked incomplete, so
  /// the target-specific relay check still guards the publish that follows.
  Future<void> _joinStartupReconciliation() async {
    final inFlight = _startupReconciliationFuture;
    if (inFlight == null) return;
    try {
      await inFlight;
    } on Object catch (e) {
      Log.warning(
        'Startup reaction reconciliation failed; this vote falls back to its '
        'target-specific relay check: $e',
        name: 'LikesRepository',
        category: LogCategory.relay,
      );
    }
  }

  /// This account's live downvote on [eventId] or [addressableId], found the
  /// way [likeEvent] finds an existing like.
  ///
  /// Joins the startup snapshot first, then answers from what it or the live
  /// subscription indexed. Only when that snapshot is incomplete does it read
  /// the relays for the target itself, whether or not the target has a
  /// coordinate (#10992). The answer is conclusive only when it was proven
  /// (#10809).
  Future<_ReactionCheck> _checkForLiveDownvote(
    String eventId, {
    required String? addressableId,
  }) async {
    await _joinStartupReconciliation();
    final indexed = _lookupDownvoteRecord(eventId, addressableId);
    if (indexed != null || _hasCompleteRelayReactionSnapshot) {
      return (newest: indexed, isConclusive: true);
    }
    return _checkRelayForLiveReactionOrUnknown(
      eventId,
      addressableId: addressableId,
      timeout: _settledReadTimeout,
      isWanted: _isDownvoteReaction,
    );
  }

  /// [_checkRelayForLiveReaction] that never throws.
  ///
  /// A check that fails proves nothing either way, so it comes back
  /// inconclusive and the caller treats it as a relay that did not finish.
  Future<_ReactionCheck> _checkRelayForLiveReactionOrUnknown(
    String eventId, {
    required String? addressableId,
    required Duration timeout,
    bool Function(Event reaction) isWanted = _isLikeReaction,
  }) async {
    try {
      return await _checkRelayForLiveReaction(
        eventId,
        addressableId: addressableId,
        timeout: timeout,
        isWanted: isWanted,
      );
    } on Object catch (e) {
      Log.warning(
        'Could not check the relay for an existing vote on $eventId: $e',
        name: 'LikesRepository',
        category: LogCategory.relay,
      );
      return (newest: null, isConclusive: false);
    }
  }

  /// Checks the relays for the current user's still-live reaction on
  /// [eventId] or its coordinate, of the kind [isWanted] accepts: a `+` by
  /// default. Backs the pre-publish checks in [likeEvent] and
  /// [downvoteEvent], the replay guard in [executeLikeAction] (#7001), and
  /// [removeDownvote]'s fallback for a downvote this device does not hold.
  ///
  /// The check is conclusive when it proves its answer: that the newest
  /// reaction it found has no deletion, or, when it found none, that the
  /// relays hold none. A read that ended short proves neither (#9004).
  Future<_ReactionCheck> _checkRelayForLiveReaction(
    String eventId, {
    required String? addressableId,
    required Duration timeout,
    bool Function(Event reaction) isWanted = _isLikeReaction,
  }) async {
    final pubkey = await _currentUserPubkey();
    if (pubkey == null) return (newest: null, isConclusive: true);

    final hasCoordinate = addressableId != null && addressableId.isNotEmpty;
    Filter reactionsOn(List<String>? e, List<String>? a) => Filter(
      kinds: const [EventKind.reaction],
      authors: [pubkey],
      e: e,
      a: a,
      limit: _defaultReactionFetchLimit,
    );
    final reads = await Future.wait([
      _readChunked(
        [eventId],
        (ids) => reactionsOn(ids, null),
        timeout: timeout,
      ),
      if (hasCoordinate)
        _readChunked(
          [addressableId, ?legacyVideoCoordinateFor(addressableId)],
          (coordinates) => reactionsOn(null, coordinates),
          timeout: timeout,
        ),
    ]);

    // The REQ carries `authors`, but a relay that ignores it, or a merged
    // cache hit, must not hand this account someone else's reaction to adopt
    // as its own.
    final candidatesById = {
      for (final read in reads)
        for (final event in read.events)
          if (event.pubkey == pubkey &&
              isWanted(event) &&
              _isReactionOn(event, eventId, addressableId))
            event.id: event,
    };
    final retractions = await _readRetractions(
      candidatesById,
      pubkey: pubkey,
      timeout: timeout,
    );
    final unretracted = candidatesById.values
        .where((event) => !retractions.retracted.contains(event.id))
        .toList();
    if (unretracted.isEmpty) {
      return (
        newest: null,
        isConclusive: reads.every((read) => read.isComplete),
      );
    }
    return (
      newest: _newestAsRecord(unretracted, eventId, addressableId),
      isConclusive: retractions.undecided.isEmpty,
    );
  }

  /// Whether [reaction] targets [eventId], or [addressableId] or its legacy
  /// key when a coordinate is given.
  bool _isReactionOn(Event reaction, String eventId, String? addressableId) {
    if (_extractTargetEventId(reaction) == eventId) return true;
    if (addressableId == null || addressableId.isEmpty) return false;
    final coordinate = _extractAddressableId(reaction);
    final legacy = legacyVideoCoordinateFor(addressableId);
    return coordinate == addressableId ||
        (legacy != null && coordinate == legacy);
  }

  /// The newest of [reactions] as the record for [eventId], carrying
  /// [addressableId] when the reaction itself has no `a` tag.
  LikeRecord _newestAsRecord(
    List<Event> reactions,
    String eventId,
    String? addressableId,
  ) {
    final newest = ([
      ...reactions,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt))).first;
    return LikeRecord(
      targetEventId: eventId,
      reactionEventId: newest.id,
      createdAt: DateTime.fromMillisecondsSinceEpoch(newest.createdAt * 1000),
      addressableId: _extractAddressableId(newest) ?? addressableId,
    );
  }
}

/// A read no relay answered, which callers translate into their own
/// failure rather than treating it as an empty answer (#11182).
class _UnansweredRelayRead implements Exception {
  const _UnansweredRelayRead();

  @override
  String toString() => 'no relay answered the read';
}
