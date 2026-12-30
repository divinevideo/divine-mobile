// ABOUTME: Repository for managing user reposts (Kind 16 generic reposts).
// ABOUTME: Coordinates between NostrClient for relay operations and
// ABOUTME: RepostsLocalStorage for persistence. Handles Kind 16 reposts
// ABOUTME: and Kind 5 deletions for repost/unrepost.
// ABOUTME: Supports offline queuing via callback injection.

import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:reposts_repository/src/blocked_reposter_filter.dart';
import 'package:reposts_repository/src/exceptions.dart';
import 'package:reposts_repository/src/models/repost_record.dart';
import 'package:reposts_repository/src/models/reposters_page.dart';
import 'package:reposts_repository/src/models/reposts_sync_result.dart';
import 'package:reposts_repository/src/reposts_local_storage.dart';
import 'package:reposts_repository/src/reposts_repository_reportable_sites.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// Most repost events one relay query asks for: a user's own reposts, and
/// the reposts of one video that [RepostsRepository.fetchEventReposters]
/// lists.
const _defaultRepostFetchLimit = 500;

/// Most repost ids one deletions query names in its `#e` filter.
const _deletionLookupChunkSize = 500;

/// How long a sync or a tap waits for every relay to finish a read.
const _settledReadTimeout = Duration(seconds: 5);

/// How long a queued action waits for every relay before it decides whether
/// the video is already reposted. Nobody watches it, so it can wait longer.
const _queuedCheckTimeout = Duration(seconds: 15);

/// Replays of a queued repost that check the relays before the last one
/// publishes even without a clear answer.
const _queuedRepostCheckAttempts = 2;

/// How old a repost that an earlier session left unpublished may be to still
/// be published at startup.
const _unpublishedRepostMaxAge = Duration(days: 1);

/// This account's live reposts of a video, newest first, and whether the
/// relays' answers prove it: that the newest is live, or that there is none.
typedef _RepostCheck = ({List<RepostRecord> live, bool isConclusive});

/// Which reposts a deletion names, and which ones the relays' answers leave
/// open because not every relay finished.
typedef _Retractions = ({Set<String> retracted, Set<String> undecided});

/// Callback to check if the device is currently online
typedef IsOnlineCallback = bool Function();

/// Callback to queue an action for offline sync. [takenBackAt] is the time
/// of the user's tap, even when the deletion failed much later.
/// For a take-back, [eventId] names the repost itself when known.
typedef QueueOfflineRepostCallback =
    Future<void> Function({
      required bool isRepost,
      required String addressableId,
      required String originalAuthorPubkey,
      String? eventId,
      DateTime? takenBackAt,
    });

/// Reporter port for programming-invariant violations swallowed by the
/// best-effort local-storage paths.
///
/// The repository swallows local-storage failures so an unusable cache can
/// never block a relay publish. Expected IO and corruption failures stay in
/// the unified log, but an `Error` — `StateError`, `TypeError`,
/// `RangeError` — means the storage layer itself is broken, and a swallowed
/// bug is a bug nobody ever sees. Wiring an implementation routes that
/// signal to Crashlytics without crossing the `reposts_repository` → app
/// package boundary.
///
/// [site] is one of `RepostsRepositoryReportableSites`'s constants and is
/// used as the Crashlytics `reason:` suffix so the dashboard aggregates per
/// swallow site.
///
/// Implementations MUST NOT throw — the repository invokes this from inside
/// the swallow and any throw would defeat it.
typedef RepostsRepositoryErrorReporter =
    void Function(Object error, StackTrace stackTrace, {required String site});

/// Repository for managing user reposts (Kind 16 generic reposts) on videos.
///
/// This repository provides a unified interface for:
/// - Reposting videos (publishing Kind 16 generic repost events)
/// - Unreposting videos (publishing Kind 5 deletion events)
/// - Querying repost status
/// - Syncing user's reposts from relays
/// - Persisting repost records locally
///
/// The repository abstracts away the complexity of:
/// - Managing the mapping between addressable IDs and repost event IDs
/// - Coordinating between Nostr relays and local storage
/// - Handling optimistic updates and error recovery
///
/// This implementation:
/// - Uses `NostrClient` to publish reposts and deletions to relays
/// - Uses `RepostsLocalStorage` to persist repost records locally
/// - Maintains an in-memory cache for fast lookups
/// - Provides reactive streams for UI updates
/// - Supports real-time cross-device sync via persistent subscriptions
class RepostsRepository {
  /// Creates a new reposts repository.
  ///
  /// Parameters:
  /// - [nostrClient]: Client for Nostr relay communication
  /// - [localStorage]: Optional local storage for persistence
  /// - [isOnline]: Optional callback to check connectivity status
  /// - [queueOfflineAction]: Optional callback to queue actions when offline
  /// - [queuedDeletions]: Reposts the queue still needs to delete
  /// - [blockFilter]: Optional callback to hide blocked/muted users from
  ///   engagement lists ([fetchEventReposters])
  /// - [errorReporter]: Optional reporter invoked from the best-effort
  ///   local-storage swallow sites when the swallowed failure is a
  ///   programming-invariant violation (see
  ///   [RepostsRepositoryErrorReporter]). Defaults to `null` so test
  ///   fixtures need no rewiring; production wires it through
  ///   `repostsRepositoryProvider` to forward to Crashlytics.
  RepostsRepository({
    required NostrClient nostrClient,
    FunnelcakeApiClient? funnelcakeApiClient,
    RepostsLocalStorage? localStorage,
    IsOnlineCallback? isOnline,
    QueueOfflineRepostCallback? queueOfflineAction,
    Future<Set<String>> Function()? queuedDeletions,
    BlockedReposterFilter? blockFilter,
    RepostsRepositoryErrorReporter? errorReporter,
  }) : _nostrClient = nostrClient,
       _funnelcakeApiClient = funnelcakeApiClient,
       _localStorage = localStorage,
       _isOnline = isOnline,
       _queueOfflineAction = queueOfflineAction,
       _queuedDeletions = queuedDeletions,
       _blockFilter = blockFilter,
       _errorReporter = errorReporter;

  final NostrClient _nostrClient;
  final FunnelcakeApiClient? _funnelcakeApiClient;
  final RepostsLocalStorage? _localStorage;

  /// Reporter for invariant violations swallowed by the storage paths.
  final RepostsRepositoryErrorReporter? _errorReporter;

  /// Callback to hide blocked/muted users from engagement lists
  final BlockedReposterFilter? _blockFilter;

  /// Callback to check if the device is online
  final IsOnlineCallback? _isOnline;

  /// Callback to queue actions for offline sync
  final QueueOfflineRepostCallback? _queueOfflineAction;
  final Future<Set<String>> Function()? _queuedDeletions;

  /// In-memory cache of repost records keyed by addressable ID.
  final Map<String, RepostRecord> _repostRecords = {};

  /// Local count cache keyed by addressable ID (or event ID for
  /// non-addressable videos).
  ///
  /// Populated on relay fetches and adjusted on toggle operations.
  /// This survives BLoC disposal (since the repository is a singleton) and
  /// prevents both redundant relay queries on scroll-back and stale NIP-45
  /// COUNT from relays that haven't processed Kind 5 deletions yet.
  final Map<String, int> _localCountCache = {};

  /// Reactive stream controller for reposted addressable IDs.
  final _repostedIdsController = BehaviorSubject<Set<String>>.seeded({});

  /// Whether the repository has been initialized with data from storage.
  bool _isInitialized = false;

  /// The running or finished [initialize], which every later call joins.
  Future<void>? _startup;

  /// Goes up with every [clearCache], so that a startup or a sync which began
  /// before it does not write the cleared reposts back.
  int _cacheRevision = 0;

  /// Videos whose repost a tap or a queue replay is looking up or publishing,
  /// with the time the user last asked for it. The repost counts as made then,
  /// so that a queued take-back from before that leaves it alone.
  final Map<String, DateTime> _publishing = {};

  /// Videos whose latest tap on this device took the repost back, so that a
  /// repost which is still being published has to be deleted again.
  final Map<String, DateTime> _takenBack = {};

  /// Reposts known to be taken back: this device asked for their deletion, or
  /// a sync found it. A relay that still serves one must not bring it back.
  final Set<String> _retractedRepostIds = {};

  /// How often the relays left it open whether the video of a queued repost is
  /// already reposted.
  final Map<String, int> _unconfirmedReplays = {};

  /// Whether local storage has proven unusable during this session.
  ///
  /// Latched by any swallowed storage failure. A store that cannot answer a
  /// read or a write also cannot serve a live query stream, so
  /// [watchRepostedAddressableIds] must not hand the UI a stream backed by
  /// it — see that method for why a dead stream costs the repost button its
  /// state.
  bool _storageDegraded = false;

  /// Whether [dispose] has been called.
  ///
  /// Once disposed, all stream emissions are no-ops.
  bool _isDisposed = false;

  /// Real-time sync subscription for cross-device synchronization.
  RefusalRetryingSubscription? _repostSubscription;
  String? _repostSubscriptionId;

  /// Emits the current set of reposted addressable IDs.
  ///
  /// Guards against emitting after [dispose] has been called or the controller
  /// has been closed, which can happen if [clearCache] runs during or after
  /// [dispose] (e.g. on logout).
  void _emitRepostedIds() {
    if (_isDisposed || _repostedIdsController.isClosed) return;
    _repostedIdsController.add(_repostRecords.keys.toSet());
  }

  /// Stream of reposted addressable IDs (reactive).
  ///
  /// Emits a new set whenever the user's reposts change.
  /// This is useful for UI components that need to reactively update.
  ///
  /// Backed by local storage's own query stream when storage is healthy, and
  /// by the repository's in-memory cache when it is not. The fallback is what
  /// keeps the repost button honest on a device whose database is present but
  /// unreadable: storage's stream never emits there, while every mutation
  /// still ticks [_repostedIdsController], so a UI wired to the dead stream
  /// would show the publish succeed and the button never flip.
  Stream<Set<String>> watchRepostedAddressableIds() async* {
    // Initialize before choosing the source so a broken store has already
    // been observed by the time the choice is made.
    await _ensureInitialized();
    final localStorage = _localStorage;
    if (localStorage != null && !_storageDegraded) {
      yield* localStorage.watchRepostedAddressableIds();
    } else {
      yield* _repostedIdsController.stream;
    }
  }

  /// Get the current set of reposted addressable IDs.
  ///
  /// This is a one-shot query that returns the current state.
  Future<Set<String>> getRepostedAddressableIds() async {
    await _ensureInitialized();
    return _repostRecords.keys.toSet();
  }

  /// Get reposted addressable IDs ordered by recency (most recent first).
  ///
  /// Returns a list of addressable IDs sorted by the `createdAt` timestamp
  /// of the repost, with the most recent reposts first.
  Future<List<String>> getOrderedRepostedAddressableIds() async {
    await _ensureInitialized();

    // Sort records by createdAt descending (most recent first)
    final sortedRecords = _repostRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return sortedRecords.map((r) => r.addressableId).toList();
  }

  /// Check if a specific video is reposted.
  ///
  /// Returns `true` if the user has reposted the video, `false` otherwise.
  Future<bool> isReposted(String addressableId) async {
    await _ensureInitialized();
    return _repostRecords.containsKey(_storedRepostKey(addressableId));
  }

  /// Check if a video is reposted (synchronous, from cache only).
  ///
  /// This is useful for UI components that need immediate feedback.
  /// Note: May return stale data if cache hasn't been initialized.
  bool isRepostedSync(String addressableId) {
    return _repostRecords.containsKey(_storedRepostKey(addressableId));
  }

  /// The key the repost of [addressableId] is stored under: its own, or the
  /// legacy `34236:` key Divine stored reposts of a Kind 34235 video under
  /// before #10776. [addressableId] itself when neither holds a record.
  String _storedRepostKey(String addressableId) {
    final legacy = legacyVideoCoordinateFor(addressableId);
    return legacy != null &&
            !_repostRecords.containsKey(addressableId) &&
            _repostRecords.containsKey(legacy)
        ? legacy
        : addressableId;
  }

  /// The kind a repost of [addressableId] names in its `k` tag: the
  /// coordinate's own kind (#10776), or 34236 when it does not parse.
  static int _targetKindOf(String addressableId) =>
      AId.fromString(addressableId)?.kind ?? EventKind.videoVertical;

  /// Cache a locally-adjusted repost count for a video.
  ///
  /// Called internally after a successful toggle to preserve the correct count
  /// across BLoC recreations (e.g. when scrolling away and back in the feed).
  /// This prevents stale NIP-45 COUNT from relays that haven't processed
  /// Kind 5 deletions yet.
  void _cacheRepostCount(String addressableId, int count) {
    _localCountCache[addressableId] = max(0, count);
  }

  /// Get the repost count for a video by its addressable ID.
  ///
  /// Returns a locally-cached count if available (set by recent toggle
  /// operations), otherwise queries relays via NIP-45 COUNT.
  ///
  /// Returns `null` when no relay answered. Nothing is cached then, so the
  /// next call asks again.
  ///
  /// A count another relay did not settle is returned but not cached either.
  ///
  /// Note: This counts all reposts from all users, not just the current user's.
  Future<int?> getRepostCount(String addressableId) async {
    // Use local cache if available (set by recent toggle operations or a
    // previous relay fetch). This prevents redundant relay queries when
    // scrolling back to an already-viewed video.
    if (_localCountCache.containsKey(addressableId)) {
      return _localCountCache[addressableId]!;
    }

    // Query relays for count of Kind 16 reposts referencing this addressable ID
    final filter = Filter(
      kinds: const [EventKind.genericRepost],
      a: [addressableId, ?legacyVideoCoordinateFor(addressableId)],
    );

    return _countAndCache(addressableId, filter);
  }

  /// Get the repost count for a video by its event ID.
  ///
  /// Queries relays for the count of Kind 6 (repost) and Kind 16 (generic
  /// repost) events referencing the video by its event ID (using the `e` tag).
  ///
  /// Use this method for non-addressable videos (videos without a d-tag).
  ///
  /// Returns `null` when no relay answered. Nothing is cached then, so the
  /// next call asks again.
  ///
  /// A count another relay did not settle is returned but not cached either.
  ///
  /// Note: This counts all reposts from all users, not just the current user's.
  Future<int?> getRepostCountByEventId(String eventId) async {
    if (_localCountCache.containsKey(eventId)) {
      return _localCountCache[eventId]!;
    }

    // Query relays for count of Kind 6 and Kind 16 reposts referencing this
    // event ID
    final filter = Filter(
      kinds: const [EventKind.repost, EventKind.genericRepost],
      e: [eventId],
    );

    return _countAndCache(eventId, filter);
  }

  Future<int?> _countAndCache(String cacheKey, Filter filter) async {
    final CountResult result;
    try {
      result = await _nostrClient.countEvents([filter]);
    } on CountUnavailableException {
      return null;
    }
    // A relay that did not settle may hold reposts this count lacks, so show
    // it but ask again next time.
    if (result.isComplete) _cacheRepostCount(cacheKey, result.count);
    return result.count;
  }

  /// Repost a video.
  ///
  /// Creates and publishes a Kind 16 generic repost event.
  /// The repost event is broadcast to Nostr relays and the mapping
  /// is stored locally for later retrieval.
  ///
  /// If the device is offline and offline queuing is enabled, the action
  /// is queued for later sync and the UI should be updated optimistically.
  ///
  /// The relays are asked for a live repost of the video first, and one they
  /// hold is adopted instead of publishing a second (#10810). When they cannot
  /// tell, the repost goes to the queue, which checks again; without a queue it
  /// is published. An [unrepostVideo] that arrives meanwhile takes back
  /// whatever this call ends up with.
  ///
  /// Parameters:
  /// - [addressableId]: The addressable ID of the video (kind:pubkey:d-tag)
  /// - [originalAuthorPubkey]: The pubkey of the video's author
  /// - [eventId]: Optional event ID for better relay compatibility. Including
  ///   this allows relays to index the repost by `#e` tag, which is more
  ///   universally supported than `#a` tag.
  ///
  /// Returns the repost event ID (needed for unreposts), or a placeholder
  /// ID if the action was queued for offline sync, taken back meanwhile, or
  /// left to an earlier call that is still publishing.
  ///
  /// Throws `RepostFailedException` if the operation fails.
  /// Throws `UnrepostFailedException` if the repost was taken back meanwhile
  /// and its deletion failed with no queue to retry it.
  /// Throws `AlreadyRepostedException` if the video is already reposted, on
  /// this device or on the relays.
  /// Throws `MissingDTagException` if the video is missing a d-tag.
  Future<String> repostVideo({
    required String addressableId,
    required String originalAuthorPubkey,
    String? eventId,
  }) async {
    await _ensureInitialized();

    if (_isHeld(addressableId)) throw AlreadyRepostedException(addressableId);

    // Hold the repost and update the UI before any network I/O, as
    // LikesRepository.likeEvent does. The write is awaited so that the
    // placeholder survives a crash before the real event id is known.
    final previousCount = _localCountCache[addressableId];
    final placeholder = RepostRecord(
      addressableId: addressableId,
      repostEventId: _placeholderIdFor(addressableId),
      originalAuthorPubkey: originalAuthorPubkey,
      createdAt: DateTime.now(),
    );
    _takenBack.remove(addressableId);
    // Reposted again while an earlier call is still publishing: that one goes
    // through after all. A second publish within the same second would sign
    // the same event id and so share the first one's deletion.
    final isPublishing = _publishing.containsKey(addressableId);
    _publishing[addressableId] = placeholder.createdAt;
    await _holdRecord(
      placeholder,
      description: 'saving the repost placeholder',
      site: RepostsRepositoryReportableSites.repostVideoSavePlaceholder,
    );
    if (previousCount != null) {
      _cacheRepostCount(addressableId, previousCount + 1);
    }
    _emitRepostedIds();
    if (isPublishing) return placeholder.repostEventId;

    final isOffline = _isOnline != null && !_isOnline();
    final outcome = isOffline && _queueOfflineAction != null
        ? const _Unconfirmed()
        : await _findOrPublishRepost(
            placeholder,
            eventId: eventId,
            timeout: _settledReadTimeout,
            publishesUnconfirmed: _queueOfflineAction == null,
          );
    // Ended before anything else is awaited, so that a tap from here on acts
    // on the outcome instead of waiting for this call.
    final requestedAt = _publishing.remove(addressableId);
    if (_takenBack.containsKey(addressableId)) {
      await _retractOutcome(outcome, requested: placeholder);
      return placeholder.repostEventId;
    }
    return _settleRepost(
      outcome,
      placeholder: placeholder.copyWith(createdAt: requestedAt),
      previousCount: previousCount,
      eventId: eventId,
    );
  }

  /// Brings the held [placeholder] in line with [outcome].
  ///
  /// A repost that could not be sent stays held and goes to the queue, like
  /// one the relays left open. Without a queue it is rolled back to
  /// [previousCount] and the error rethrown.
  Future<String> _settleRepost(
    _RepostOutcome outcome, {
    required RepostRecord placeholder,
    required int? previousCount,
    required String? eventId,
  }) async {
    final addressableId = placeholder.addressableId;
    switch (outcome) {
      case _FoundLive(:final live):
        await _adoptRepost(
          live.first,
          requested: placeholder,
          site: RepostsRepositoryReportableSites.repostVideoSaveAdopted,
        );
        // The relays' count already includes this repost.
        if (previousCount != null) {
          _cacheRepostCount(addressableId, previousCount);
        }
        throw AlreadyRepostedException(addressableId);
      case _Published(:final repostEventId):
        await _holdRecord(
          placeholder.copyWith(repostEventId: repostEventId),
          description: 'saving the confirmed repost',
          site: RepostsRepositoryReportableSites.repostVideoSaveConfirmed,
        );
        return repostEventId;
      case _NotSent(:final error, :final stackTrace)
          when _queueOfflineAction == null:
        await _dropRecord(
          placeholder,
          description: 'rolling back the repost placeholder',
          site: RepostsRepositoryReportableSites.repostVideoRollbackPlaceholder,
        );
        if (previousCount != null) {
          _cacheRepostCount(addressableId, previousCount);
        }
        _emitRepostedIds();
        Error.throwWithStackTrace(error, stackTrace);
      case _NotSent() || _Unconfirmed():
        _unconfirmedReplays.remove(addressableId);
        await _queueOfflineAction?.call(
          isRepost: true,
          addressableId: addressableId,
          originalAuthorPubkey: placeholder.originalAuthorPubkey,
          eventId: eventId,
        );
        return placeholder.repostEventId;
    }
  }

  /// Looks for a live repost of the video [requested] names, and publishes one
  /// when the relays hold none.
  ///
  /// [publishesUnconfirmed] says whether to publish when they cannot tell.
  /// Nothing is published once the repost has been taken back. Never throws.
  Future<_RepostOutcome> _findOrPublishRepost(
    RepostRecord requested, {
    required String? eventId,
    required Duration timeout,
    required bool publishesUnconfirmed,
  }) async {
    final addressableId = requested.addressableId;
    final check = await _checkForLiveReposts(requested, timeout: timeout);
    final isTakenBack = _takenBack.containsKey(addressableId);
    if (check.live.isNotEmpty && (check.isConclusive || isTakenBack)) {
      return _FoundLive(check.live);
    }
    if (isTakenBack) return const _Unconfirmed();
    if (!check.isConclusive) {
      Log.warning(
        'Relays did not confirm whether $addressableId is already reposted; '
        '${publishesUnconfirmed ? 'going ahead' : 'the queue checks again'}',
        name: 'RepostsRepository',
        category: LogCategory.relay,
      );
      if (!publishesUnconfirmed) return const _Unconfirmed();
      // Rather than publish a second one.
      final held = _heldRepost(addressableId);
      if (held != null) return _FoundLive([held]);
    }
    try {
      final repostEventId = await _publishRepost(requested, eventId: eventId);
      // Deleted while it was being sent, or it repeats the event of a repost
      // deleted within the same second. If the user wants the repost again by
      // now, it needs a new event.
      if (_retractedRepostIds.contains(repostEventId)) {
        throw const RepostFailedException(
          'The repost was deleted while it was being published',
        );
      }
      return _Published(repostEventId);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Repost publish failed',
        name: 'RepostsRepository',
        category: LogCategory.relay,
        error: e,
        stackTrace: stackTrace,
      );
      return _NotSent(e, stackTrace);
    }
  }

  /// Deletes what an attempt found or published after the user took the repost
  /// back.
  Future<void> _retractOutcome(
    _RepostOutcome outcome, {
    required RepostRecord requested,
  }) async {
    switch (outcome) {
      case _FoundLive(:final live):
        await _retractReposts(
          live,
          coordinate: requested.addressableId,
          fromLookup: true,
        );
      case _Published(:final repostEventId):
        await _retractReposts(
          [requested.copyWith(repostEventId: repostEventId)],
          coordinate: requested.addressableId,
          fromLookup: false,
        );
      case _NotSent() || _Unconfirmed():
        // Nothing reached the relays.
        return;
    }
  }

  /// Execute a repost action directly (for use by sync service).
  ///
  /// This method bypasses offline queuing and directly publishes to relays.
  /// Used by PendingActionService to execute queued actions.
  ///
  /// A queued action can outlive the repost it asks for: the first publish may
  /// have landed without its OK reaching this device, or another device may
  /// have reposted the video. Check for deletions of both held and returned
  /// reposts before adopting one instead of publishing a second (#10810).
  ///
  /// [requestedAt] is when the user asked for the repost. The held record keeps
  /// it, so that a queued take-back can tell this repost from a later one.
  ///
  /// When the relays cannot tell, this throws `RepostUnansweredException` so
  /// that the queue tries again later, and publishes from attempt
  /// [_queuedRepostCheckAttempts] on rather than hold the repost back for
  /// good. It throws `RepostFailedException` while a tap is publishing the same
  /// video, and when the publish fails.
  Future<String> executeRepostAction({
    required String addressableId,
    required String originalAuthorPubkey,
    String? eventId,
    DateTime? requestedAt,
  }) async {
    // A replay can start before initialize() has loaded the local reposts.
    await _ensureInitialized();
    final requested = RepostRecord(
      addressableId: addressableId,
      repostEventId: _placeholderIdFor(addressableId),
      originalAuthorPubkey: originalAuthorPubkey,
      createdAt:
          _repostRecords[addressableId]?.createdAt ??
          requestedAt ??
          DateTime.now(),
    );
    if (_takenBack.containsKey(addressableId)) return requested.repostEventId;
    if (_publishing.containsKey(addressableId)) {
      throw const RepostFailedException(
        'The video is being reposted already; the queue will check again',
      );
    }
    _publishing[addressableId] = requested.createdAt;

    final attempt = (_unconfirmedReplays[addressableId] ?? 0) + 1;
    final outcome = await _findOrPublishRepost(
      requested,
      eventId: eventId,
      timeout: _queuedCheckTimeout,
      publishesUnconfirmed: attempt >= _queuedRepostCheckAttempts,
    );
    final latest = requested.copyWith(
      createdAt: _publishing.remove(addressableId),
    );
    if (_takenBack.containsKey(addressableId)) {
      await _retractOutcome(outcome, requested: requested);
      return requested.repostEventId;
    }
    final isRepostedAgain = latest.createdAt != requested.createdAt;
    if (isRepostedAgain && (outcome is _NotSent || outcome is _Unconfirmed)) {
      // That tap left the publishing to this call, whose own action the queue
      // drops because the take-back in between is newer.
      await _queueOfflineAction?.call(
        isRepost: true,
        addressableId: addressableId,
        originalAuthorPubkey: originalAuthorPubkey,
        eventId: eventId,
      );
    }
    switch (outcome) {
      case _FoundLive(:final live):
        await _adoptRepost(
          live.first,
          requested: latest,
          site: RepostsRepositoryReportableSites.executeRepostActionSaveAdopted,
        );
        // The tap added one for a repost the relays already count.
        _localCountCache.remove(addressableId);
        return live.first.repostEventId;
      case _Published(:final repostEventId):
        await _holdRecord(
          latest.copyWith(repostEventId: repostEventId),
          description: 'saving the confirmed queued repost',
          site:
              RepostsRepositoryReportableSites.executeRepostActionSaveConfirmed,
        );
        _emitRepostedIds();
        return repostEventId;
      case _Unconfirmed():
        _unconfirmedReplays[addressableId] = attempt;
        throw const RepostUnansweredException(
          'Relays did not confirm whether the video is already reposted; '
          'the queue will check again',
        );
      case _NotSent(:final error, :final stackTrace):
        Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Unrepost a video.
  ///
  /// Creates and publishes a Kind 5 deletion event referencing the
  /// original repost event. Removes the repost record from local storage.
  ///
  /// If the device is offline and offline queuing is enabled, the action
  /// is queued for later sync and the UI should be updated optimistically.
  ///
  /// A repost that is still being published has no event to delete yet, so
  /// the publishing call takes it back once it knows the outcome. A take-back
  /// is queued as well, in case the app is closed before that. It also takes
  /// the place of a repost that waits in the queue, because the video can have
  /// an older one that the relays did not tell about.
  ///
  /// The video can have more than one live repost, for example from two
  /// devices. The older ones are deleted in the background, or the next sync
  /// would bring one of them back (#10810).
  ///
  /// Throws `UnrepostFailedException` if the operation fails.
  /// Throws `NotRepostedException` if the video is not currently reposted.
  Future<void> unrepostVideo(String coordinate) async {
    await _ensureInitialized();
    final addressableId = _storedRepostKey(coordinate);

    // Try in-memory cache first, then fall back to database.
    // This handles the case where the cache hasn't been populated yet.
    var record = _repostRecords[addressableId];
    final localStorage = _localStorage;
    if (record == null && localStorage != null) {
      record = await _bestEffortLocalStorage<RepostRecord?>(
        () => localStorage.getRepostRecord(addressableId),
        description: 'reading the repost record',
        site: RepostsRepositoryReportableSites.unrepostVideoReadRecord,
      );
    }

    // A swallowed read failure is indistinguishable from "no such record"
    // here, so a degraded store reports "not reposted" when the truth is
    // "cannot tell". Both answers end the same way — there is no repost
    // event id to reference in a Kind 5, so nothing can be published either
    // way — and widening the contract with a second exception would push a
    // distinction the UI has no recovery for onto every caller.
    if (record == null) {
      throw NotRepostedException(addressableId);
    }

    final takenBackAt = clock.now();
    _takenBack[coordinate] = takenBackAt;
    final isPlaceholder = _isPlaceholder(record);
    if (!isPlaceholder) _retractedRepostIds.add(record.repostEventId);

    // The count is cached under the video's own coordinate, which is not the
    // stored key when the repost predates #10776.
    final previousCount = _localCountCache[coordinate];
    await _dropRecord(
      record,
      description: 'deleting the repost record',
      site: RepostsRepositoryReportableSites.unrepostVideoDeleteRecord,
    );
    if (previousCount != null) {
      _cacheRepostCount(coordinate, previousCount - 1);
    }
    _emitRepostedIds();

    final isOffline = _isOnline != null && !_isOnline();
    if (_queueOfflineAction != null && (isOffline || isPlaceholder)) {
      // Replay needs the video's own coordinate to query both it and the
      // legacy key, even when the only stored record used the legacy key.
      await _queueOfflineAction(
        isRepost: false,
        addressableId: coordinate,
        originalAuthorPubkey: record.originalAuthorPubkey,
        eventId: isPlaceholder ? null : record.repostEventId,
        takenBackAt: takenBackAt,
      );
      return;
    }
    // A placeholder names no event to delete. The call that is publishing it
    // takes it back.
    if (isPlaceholder) return;

    final isDeleted = await _publishUnrepost(
      record,
      coordinate: coordinate,
      takenBackAt: takenBackAt,
      restoredCount: previousCount,
    );
    if (isDeleted) {
      unawaited(_deleteOlderReposts(coordinate, takenBackAt: takenBackAt));
    }
  }

  /// Deletes the live reposts of [coordinate] that this device did not hold,
  /// unless they were made after [takenBackAt].
  ///
  /// Nobody waits for it, so it only logs a failure the queue cannot take.
  Future<void> _deleteOlderReposts(
    String coordinate, {
    required DateTime takenBackAt,
  }) async {
    final check = await _checkRelaysForLiveReposts(
      coordinate,
      timeout: _settledReadTimeout,
    );
    try {
      await _retractReposts(
        check.live,
        coordinate: coordinate,
        takenBackAt: takenBackAt,
        fromLookup: true,
      );
    } on Object catch (e, stackTrace) {
      Log.warning(
        'Could not delete an older repost of $coordinate',
        name: 'RepostsRepository',
        category: LogCategory.relay,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Publishes the Kind 5 for [record], which this device no longer holds, and
  /// returns whether a relay took it.
  ///
  /// On failure, prefer queuing via [_queueOfflineAction] when wired so the
  /// optimistic unrepost survives transient relay-pool problems (mirror of
  /// [repostVideo]). Without a wired callback, put [record] and
  /// [restoredCount] back and rethrow to preserve the original contract. A
  /// video that is held again by then is left alone: both would act on the
  /// newer repost.
  Future<bool> _publishUnrepost(
    RepostRecord record, {
    required String coordinate,
    required DateTime takenBackAt,
    required int? restoredCount,
  }) async {
    try {
      await _publishDeletion(record.repostEventId);
      return true;
    } catch (e, stackTrace) {
      final isHeldAgain = _isHeld(coordinate);
      Log.error(
        'Unrepost publish failed; '
        '${isHeldAgain ? 'the video is reposted again' : 'taking it back'}',
        name: 'RepostsRepository',
        category: LogCategory.relay,
        error: e,
        stackTrace: stackTrace,
      );
      if (isHeldAgain) {
        // Still live, so the next take-back has to find it.
        _retractedRepostIds.remove(record.repostEventId);
        return false;
      }
      if (_queueOfflineAction != null) {
        // A later repost can arrive on another device while we wait for OK.
        // Replay must use the original tap as its cutoff.
        await _queueOfflineAction(
          isRepost: false,
          addressableId: coordinate,
          originalAuthorPubkey: record.originalAuthorPubkey,
          eventId: record.repostEventId,
          takenBackAt: takenBackAt,
        );
        return false;
      }
      _retractedRepostIds.remove(record.repostEventId);
      await _holdRecord(
        record,
        description: 'restoring the repost record',
        site: RepostsRepositoryReportableSites.unrepostVideoRestoreRecord,
      );
      if (restoredCount != null) {
        _cacheRepostCount(coordinate, restoredCount);
      }
      _emitRepostedIds();
      rethrow;
    }
  }

  /// Publishes the Kind 5 that deletes [repostEventId].
  ///
  /// Throws `UnrepostFailedException` when no relay accepted it.
  Future<void> _publishDeletion(String repostEventId) async {
    const failure = UnrepostFailedException(
      'Failed to publish unrepost deletion',
    );
    final Event? deletionEvent;
    try {
      deletionEvent = await _nostrClient.deleteEvent(repostEventId);
    } on SocialPublishException catch (error, stackTrace) {
      Log.error(
        'Unrepost deletion was not accepted',
        name: 'RepostsRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      Error.throwWithStackTrace(failure, stackTrace);
    }
    if (deletionEvent == null) throw failure;
  }

  /// Deletes [reposts], which this device did not hold when the user took the
  /// repost of [coordinate] back. Stops when the user reposts it again, or once
  /// the queue has taken over.
  ///
  /// [fromLookup] distinguishes existing reposts from this tap's own publish.
  /// Only delete lookup results from before the take-back and adjust their
  /// count. The tap's own event can be sent later and its +1 is already undone.
  Future<void> _retractReposts(
    List<RepostRecord> reposts, {
    required String coordinate,
    required bool fromLookup,
    DateTime? takenBackAt,
  }) async {
    final cutoff = takenBackAt ?? _takenBack[coordinate];
    if (cutoff == null) return;
    for (final repost in reposts) {
      if (_takenBack[coordinate] != cutoff) return;
      if (fromLookup && repost.createdAt.isAfter(cutoff)) continue;
      // Deleted already: the unrepost held it itself, and a relay may serve it
      // for a while longer.
      if (!_retractedRepostIds.add(repost.repostEventId)) continue;
      // The live subscription or a sync may have indexed it meanwhile.
      await _dropRecord(
        repost,
        description: 'dropping a repost that was taken back',
        site: RepostsRepositoryReportableSites.retractTakenBackDeleteRecord,
      );
      _emitRepostedIds();
      final shownCount = _localCountCache[coordinate];
      if (shownCount != null && fromLookup) {
        _cacheRepostCount(coordinate, shownCount - 1);
      }
      final isDeleted = await _publishUnrepost(
        repost,
        coordinate: coordinate,
        takenBackAt: cutoff,
        restoredCount: shownCount == null || fromLookup
            ? shownCount
            : shownCount + 1,
      );
      if (!isDeleted) return;
    }
  }

  /// Execute an unrepost action directly (for use by sync service).
  ///
  /// This method bypasses offline queuing and directly publishes to relays.
  /// Used by PendingActionService to execute queued actions.
  ///
  /// [unrepostVideo] removes the record before it queues the unrepost, so a
  /// replay usually finds none. It asks the relays for the live reposts of the
  /// video and deletes all of them, or does nothing when they hold none
  /// (#10810).
  ///
  /// [takenBackAt] is when the user took the repost back. A repost made after
  /// that is another one, which the user wants to keep.
  /// [repostEventId] identifies the exact repost the user took back even
  /// after a restart, when that event came from a device with a faster clock.
  ///
  /// Throws `UnrepostFailedException` when a deletion fails, and
  /// `UnrepostUnansweredException` when there was nothing to delete and the
  /// relays cannot tell, or when a repost of the video is still being
  /// published. The queue tries again after both.
  Future<void> executeUnrepostAction(
    String coordinate, {
    DateTime? takenBackAt,
    String? repostEventId,
  }) async {
    await _ensureInitialized();
    // The event of a repost made on another device carries that device's clock.
    bool isTakenBack(RepostRecord repost) =>
        takenBackAt == null ||
        repost.repostEventId == repostEventId ||
        _retractedRepostIds.contains(repost.repostEventId) ||
        !repost.createdAt.isAfter(takenBackAt);

    // Its event may not be on the relays yet, so they would not know it.
    if (_publishing.containsKey(coordinate)) {
      throw const UnrepostUnansweredException(
        'A repost of the video is still being published',
      );
    }

    final addressableId = _storedRepostKey(coordinate);
    final held =
        _repostRecords[addressableId] ??
        await _localStorage?.getRepostRecord(addressableId);
    var hasDeleted = false;
    if (held != null && isTakenBack(held)) {
      await _deleteTakenBack(held);
      hasDeleted = !_isPlaceholder(held);
    }
    // The queue can name the exact event even if the local row is gone
    // and the relay does not index the video's #a tag.
    if (repostEventId != null && repostEventId != held?.repostEventId) {
      await _deleteRepostEvent(repostEventId);
      hasDeleted = true;
    }

    final check = await _checkRelaysForLiveReposts(
      coordinate,
      timeout: _queuedCheckTimeout,
    );
    if (!hasDeleted && check.live.isEmpty && !check.isConclusive) {
      throw const UnrepostUnansweredException(
        'Could not confirm whether the repost is still live',
      );
    }
    for (final live in check.live) {
      if (live.repostEventId == held?.repostEventId ||
          live.repostEventId == repostEventId) {
        continue;
      }
      // The held record knows when the user asked for the repost, which can be
      // earlier than its event.
      final record = _repostRecords[live.addressableId];
      final repost = record?.repostEventId == live.repostEventId
          ? record!
          : live;
      if (isTakenBack(repost)) await _deleteTakenBack(repost);
    }
  }

  /// Mark the event before sending the deletion so a concurrent tap
  /// publishes a new repost instead of adopting this one.
  Future<void> _deleteRepostEvent(String repostEventId) async {
    _retractedRepostIds.add(repostEventId);
    try {
      await _publishDeletion(repostEventId);
    } on Object {
      _retractedRepostIds.remove(repostEventId);
      rethrow;
    }
  }

  /// Deletes [repost] for a queued unrepost and drops its record.
  Future<void> _deleteTakenBack(RepostRecord repost) async {
    // A placeholder was never published, so there is nothing to delete.
    if (!_isPlaceholder(repost)) await _deleteRepostEvent(repost.repostEventId);
    await _dropRecord(
      repost,
      description: 'deleting the record of a queued unrepost',
      site: RepostsRepositoryReportableSites.executeUnrepostActionDeleteRecord,
    );
    _emitRepostedIds();
  }

  /// Toggle repost status for a video.
  ///
  /// If the video is not reposted, reposts it and returns `true`.
  /// If the video is reposted, unreposts it and returns `false`.
  ///
  /// Parameters:
  /// - [addressableId]: The addressable ID of the video (kind:pubkey:d-tag)
  /// - [originalAuthorPubkey]: The pubkey of the video's author
  /// - [eventId]: Optional event ID for better relay compatibility
  ///
  /// This is a convenience method that combines [isReposted], [repostVideo],
  /// and [unrepostVideo]. Local count cache is maintained inside those
  /// methods, so the displayed count survives BLoC recreation without the
  /// caller needing to thread it through.
  Future<bool> toggleRepost({
    required String addressableId,
    required String originalAuthorPubkey,
    String? eventId,
  }) async {
    await _ensureInitialized();
    final storedKey = _storedRepostKey(addressableId);

    // Query the database directly as source of truth to avoid cache/db
    // inconsistency after app restart. Best-effort for the same reason
    // [repostVideo]'s writes are: this is the only entry point the repost
    // button uses, so an unreadable cache throwing here costs the Kind 16
    // outright. A swallowed read falls back to the in-memory cache, which is
    // exactly what the null-storage branch of the `??` already does.
    final isCurrentlyReposted =
        await _bestEffortLocalStorage<bool?>(
          () async => _localStorage?.isReposted(storedKey),
          description: 'checking the repost state',
          site: RepostsRepositoryReportableSites.toggleRepostReadState,
        ) ??
        _repostRecords.containsKey(storedKey);

    if (isCurrentlyReposted) {
      await unrepostVideo(addressableId);
      return false;
    } else {
      await repostVideo(
        addressableId: addressableId,
        originalAuthorPubkey: originalAuthorPubkey,
        eventId: eventId,
      );
      return true;
    }
  }

  /// Get a repost record by addressable ID.
  ///
  /// Returns the full [RepostRecord] including the repost event ID,
  /// or `null` if the video is not reposted.
  Future<RepostRecord?> getRepostRecord(String addressableId) async {
    await _ensureInitialized();
    return _repostRecords[_storedRepostKey(addressableId)];
  }

  /// Sync all user's reposts from relays.
  ///
  /// Fetches the user's Kind 16 events and the Kind 5 deletions naming them or
  /// a repost this device holds, and updates local storage. Deletions are
  /// looked up for held reposts too, because a relay that honours one no
  /// longer returns the repost it names (#10810).
  ///
  /// Both reads wait for every relay to settle. A held repost is removed only
  /// when a deletion names it, never because the relays did not return it. A
  /// silent relay may be the only one with a deletion, so a repost taken back
  /// elsewhere can show until a later sync hears that relay; holding every
  /// repost back instead would leave a new device empty (#11182).
  ///
  /// Returns a [RepostsSyncResult] containing all synced data needed by UI.
  /// It is empty when the repository was disposed or cleared meanwhile.
  ///
  /// Throws `SyncFailedException` if syncing fails, unless this device already
  /// holds reposts to show. That includes a reposts read no relay answered,
  /// which does not show the account has none (#11182).
  Future<RepostsSyncResult> syncUserReposts() async {
    final revision = _cacheRevision;
    // First, load from local storage (fast). Best-effort and deliberately
    // outside the relay try/catch below: an unreadable cache must not skip
    // the authoritative relay fetch, which is the whole point of a sync.
    await _loadStoredRecords(
      description: 'loading persisted reposts for sync',
      site: RepostsRepositoryReportableSites.syncUserRepostsLoadRecords,
    );

    try {
      if (!_isCurrentCache(revision)) return const RepostsSyncResult.empty();
      // Signed out: keep whatever local storage gave us rather than throwing —
      // there is nothing to reconcile against, which is not a sync failure.
      final pubkey = await _currentUserPubkey();
      if (!_isCurrentCache(revision)) return const RepostsSyncResult.empty();
      if (pubkey == null) {
        Log.warning(
          'Skipping repost sync: signer has no public key',
          name: 'RepostsRepository',
        );
      } else {
        await _reconcileWithRelays(pubkey, revision: revision);
        if (!_isCurrentCache(revision)) return const RepostsSyncResult.empty();
      }
      _isInitialized = true;
      return _buildSyncResult();
    } catch (e, stackTrace) {
      if (!_isCurrentCache(revision)) return const RepostsSyncResult.empty();
      // If relay sync fails but we have local data, don't throw
      if (_repostRecords.isNotEmpty) {
        Log.warning(
          'Repost sync failed; showing the reposts this device holds',
          name: 'RepostsRepository',
          category: LogCategory.relay,
          error: e,
          stackTrace: stackTrace,
        );
        _isInitialized = true;
        return _buildSyncResult();
      }
      throw SyncFailedException('Failed to sync user reposts: $e');
    }
  }

  /// Brings the held reposts in line with what the relays hold for [pubkey].
  ///
  /// Throws [_UnansweredRelayRead] when the answers say nothing about this
  /// account's reposts. Stops when [revision] is no longer current.
  Future<void> _reconcileWithRelays(
    String pubkey, {
    required int revision,
  }) async {
    final filter = Filter(
      kinds: const [EventKind.genericRepost],
      authors: [pubkey],
      limit: _defaultRepostFetchLimit,
    );
    final read = await _nostrClient.readEvents(
      [filter],
      requireAllRelaysSettled: true,
    );
    // Only a relay's EOSE says this account has no reposts (#11182).
    if (read.answeredNetworkRelayCount == 0 && read.events.isEmpty) {
      throw const _UnansweredRelayRead();
    }

    final retractions = await _readRetractions(
      {
        for (final event in read.events) event.id,
        for (final record in _repostRecords.values)
          if (!_isPlaceholder(record)) record.repostEventId,
      },
      pubkey: pubkey,
      timeout: _settledReadTimeout,
    );
    final takenBackIds = {
      ...retractions.retracted,
      ...await _takenBackRepostIds(),
    };
    if (!_isCurrentCache(revision)) return;

    _retractedRepostIds.addAll(retractions.retracted);
    final updated = <RepostRecord>[];
    for (final event in read.events) {
      final record = _recordOf(event);
      if (record == null || takenBackIds.contains(event.id)) continue;
      final existing = _repostRecords[record.addressableId];
      // Held already, with the time of the tap rather than of the event.
      if (existing?.repostEventId == event.id) continue;
      // A placeholder waits for the queue, which must not take a repost that
      // may be deleted for the one the user asked for.
      if (existing == null ||
          (_isPlaceholder(existing) &&
              !retractions.undecided.contains(event.id)) ||
          takenBackIds.contains(existing.repostEventId) ||
          record.createdAt.isAfter(existing.createdAt)) {
        _repostRecords[record.addressableId] = record;
        updated.add(record);
      }
    }
    final localStorage = _localStorage;
    if (updated.isNotEmpty && localStorage != null) {
      await _bestEffortLocalStorage(
        () => localStorage.saveRepostRecordsBatch(updated),
        description: 'persisting the synced reposts',
        site: RepostsRepositoryReportableSites.syncUserRepostsSaveBatch,
      );
    }
    final takenBack = [
      for (final record in _repostRecords.values)
        if (retractions.retracted.contains(record.repostEventId)) record,
    ];
    for (final record in takenBack) {
      await _dropRecord(
        record,
        description: 'dropping a repost taken back elsewhere',
        site: RepostsRepositoryReportableSites.syncUserRepostsDeleteRecord,
      );
    }
    _emitRepostedIds();
  }

  /// This account's live reposts of the video, for a repost that is about
  /// to be published: what the relays hold, and one that the live subscription
  /// or a sync delivers while they are asked.
  Future<_RepostCheck> _checkForLiveReposts(
    RepostRecord requested, {
    required Duration timeout,
  }) async {
    final addressableId = requested.addressableId;
    final heldBefore = _heldRepost(addressableId);
    final check = await _checkRelaysForLiveReposts(
      addressableId,
      timeout: timeout,
      includeHeld: true,
    );
    final takenBack = await _takenBackRepostIds();
    final held = _heldRepost(addressableId);
    if (held == null) return check;
    // Nothing says that the repost this device already held is gone.
    if (held.repostEventId == heldBefore?.repostEventId &&
        !takenBack.contains(held.repostEventId)) {
      return check;
    }
    final wasChecked = check.live.any(
      (record) => record.repostEventId == held.repostEventId,
    );
    if (wasChecked && check.isConclusive) return check;

    // A later repost belongs to another tap. A cancelled lookup cannot
    // discard it just because it arrived after the deletion query started.
    final cutoff = _takenBack[addressableId];
    if (cutoff != null &&
        held.createdAt.isAfter(cutoff) &&
        !_retractedRepostIds.contains(held.repostEventId)) {
      return check;
    }

    // An echo can replace the placeholder during the read. Keep the tap
    // pending if that echo was deleted or its deletion check is unresolved.
    await _dropRecord(
      held,
      description: 'dropping a repost that could not be confirmed',
      site: RepostsRepositoryReportableSites.syncUserRepostsDeleteRecord,
    );
    if (!_takenBack.containsKey(addressableId) && !_isHeld(addressableId)) {
      await _holdRecord(
        requested,
        description: 'restoring the repost placeholder after a relay check',
        site: RepostsRepositoryReportableSites.repostVideoSavePlaceholder,
      );
    }
    // An echo that arrived after the deletion lookup began still needs one.
    if (!wasChecked && !takenBack.contains(held.repostEventId)) {
      return (live: check.live, isConclusive: false);
    }
    return check;
  }

  /// Asks the relays for this account's live reposts of [addressableId], under
  /// its own coordinate or the legacy one (#10776).
  ///
  /// Never throws: a check that fails proves nothing either way, so it comes
  /// back inconclusive, like one without a signed-in account to ask about.
  ///
  /// [includeHeld] checks the local record too before publishing.
  /// A relay may hide a deleted repost while still returning its deletion.
  Future<_RepostCheck> _checkRelaysForLiveReposts(
    String addressableId, {
    required Duration timeout,
    bool includeHeld = false,
  }) async {
    const unknown = (live: <RepostRecord>[], isConclusive: false);
    try {
      final pubkey = await _currentUserPubkey();
      if (pubkey == null) return unknown;

      final coordinates = [
        addressableId,
        ?legacyVideoCoordinateFor(addressableId),
      ];
      final filter = Filter(
        kinds: const [EventKind.genericRepost],
        authors: [pubkey],
        a: coordinates,
        limit: _defaultRepostFetchLimit,
      );
      final read = await _nostrClient.readEvents(
        [filter],
        requireAllRelaysSettled: true,
        timeout: timeout,
      );
      // A relay may ignore part of the filter; never adopt a repost that is
      // someone else's or names another video.
      final candidates = [
        for (final event in read.events)
          if (event.pubkey == pubkey) ?_recordOf(event),
      ].where((record) => coordinates.contains(record.addressableId)).toList();
      final held = includeHeld ? _heldRepost(addressableId) : null;
      if (held != null &&
          !candidates.any(
            (record) => record.repostEventId == held.repostEventId,
          )) {
        candidates.add(held);
      }
      final retractions = await _readRetractions(
        {for (final record in candidates) record.repostEventId},
        pubkey: pubkey,
        timeout: timeout,
      );
      _retractedRepostIds.addAll(retractions.retracted);
      final ignored = includeHeld
          ? await _takenBackRepostIds()
          : retractions.retracted;
      final live = [
        for (final record in candidates)
          if (!ignored.contains(record.repostEventId)) record,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return (
        live: live,
        isConclusive: live.isEmpty
            ? _provesAbsence(read, filter)
            : !retractions.undecided.contains(live.first.repostEventId),
      );
    } on Object catch (e, stackTrace) {
      Log.warning(
        'Could not check the relays for a repost of $addressableId',
        name: 'RepostsRepository',
        category: LogCategory.relay,
        error: e,
        stackTrace: stackTrace,
      );
      return unknown;
    }
  }

  /// The reposts that no longer count although a relay may still serve them:
  /// those known to be taken back, and those the queue still has to delete.
  Future<Set<String>> _takenBackRepostIds() async {
    final queued = await _bestEffortLocalStorage(
      () async => _queuedDeletions?.call(),
      description: 'reading the queued deletions',
      site: RepostsRepositoryReportableSites.takenBackReadQueue,
    );
    // Read last, so that it has the ones found during the wait.
    return {...?queued, ..._retractedRepostIds};
  }

  /// Reads this account's deletions of [repostIds].
  ///
  /// A repost that no returned deletion names is proven live only when the
  /// read finished on every relay. Otherwise it is undecided, since its
  /// deletion may be on a relay that did not answer.
  Future<_Retractions> _readRetractions(
    Set<String> repostIds, {
    required String pubkey,
    required Duration timeout,
  }) async {
    final ids = repostIds.toList();
    final filters = [
      for (var i = 0; i < ids.length; i += _deletionLookupChunkSize)
        Filter(
          kinds: const [EventKind.eventDeletion],
          authors: [pubkey],
          e: ids.sublist(i, min(i + _deletionLookupChunkSize, ids.length)),
          limit: _defaultRepostFetchLimit,
        ),
    ];
    final reads = await Future.wait([
      for (final filter in filters)
        _nostrClient.readEvents(
          [filter],
          requireAllRelaysSettled: true,
          timeout: timeout,
        ),
    ]);
    final retracted = {
      for (final read in reads)
        for (final deletion in read.events)
          // Only the author's own deletion counts (NIP-09).
          if (deletion.pubkey == pubkey)
            for (final tag in deletion.tags)
              if (tag.length > 1 && tag[0] == 'e') tag[1],
    }.intersection(repostIds);
    return (
      retracted: retracted,
      undecided: {
        for (final (index, filter) in filters.indexed)
          if (!_provesAbsence(reads[index], filter))
            ...filter.e!.where((id) => !retracted.contains(id)),
      },
    );
  }

  /// Whether [read] of [filter] proves that an event it did not return does
  /// not exist: every relay it was sent to finished on its own, none may have
  /// held events back at its result-size limit, and the answer merged with the
  /// local cache was not cut off at the filter's own limit.
  ///
  /// A relay the read could not be sent to does not count against it, nor does
  /// one that refuses such reads for good while another answered. One dead or
  /// members-only relay would otherwise send every repost through the queue.
  static bool _provesAbsence(QueryResult read, Filter filter) =>
      (read.isComplete || NostrClient.isSettledByRefusals(read)) &&
      !read.possiblyCapped &&
      read.events.length < filter.limit!;

  /// Fetch reposted addressable IDs from the index with a relay fallback.
  ///
  /// Unlike [syncUserReposts], this method:
  /// - Does NOT cache results locally (since it's not the current user's data)
  /// - Does NOT require authentication
  /// - Is intended for viewing other users' reposted content
  ///
  /// Returns a list of addressable IDs that the specified user has reposted,
  /// ordered by recency (most recent first).
  ///
  /// Parameters:
  /// - [pubkey]: The public key (hex) of the user whose reposts to fetch
  ///
  /// Throws [FetchRepostsFailedException] if the fetch fails, including a
  /// read no relay answered (#11182).
  Future<List<String>> fetchUserReposts(String pubkey) async {
    final filter = Filter(
      kinds: const [EventKind.genericRepost],
      authors: [pubkey],
      limit: _defaultRepostFetchLimit,
    );

    try {
      ProfileActivityPage? page;
      try {
        page = await _funnelcakeApiClient?.getProfileActivity(
          pubkey,
          ProfileActivity.reposts,
          limit: _defaultRepostFetchLimit,
        );
      } on FunnelcakeException {
        // Older deployments and unreachable indexes still have relay reads.
      }
      final events = page?.events.toList() ?? await _readAnswered(filter);
      final repostedIds = <String>[];
      final seenIds = <String>{};

      // Sort events by createdAt descending (most recent first)
      events.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      for (final event in events) {
        final addressableId = _extractAddressableId(event);
        if (addressableId != null && !seenIds.contains(addressableId)) {
          seenIds.add(addressableId);
          repostedIds.add(addressableId);
        }
      }

      return repostedIds;
    } catch (e) {
      throw FetchRepostsFailedException(
        'Failed to fetch reposts for user $pubkey: $e',
      );
    }
  }

  /// Fetch repost records for any user from relays with full metadata.
  ///
  /// Similar to [fetchUserReposts] but returns full [RepostRecord] objects
  /// including repost event IDs and timestamps.
  ///
  /// Parameters:
  /// - [pubkey]: The public key (hex) of the user whose reposts to fetch
  ///
  /// Throws [FetchRepostsFailedException] if the fetch fails, including a
  /// read no relay answered (#11182).
  Future<List<RepostRecord>> fetchUserRepostRecords(String pubkey) async {
    final filter = Filter(
      kinds: const [EventKind.genericRepost],
      authors: [pubkey],
      limit: _defaultRepostFetchLimit,
    );

    try {
      final events = await _readAnswered(filter);
      final records = <RepostRecord>[];
      final seenIds = <String>{};

      // Sort events by createdAt descending (most recent first)
      events.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      for (final event in events) {
        final addressableId = _extractAddressableId(event);
        final authorPubkey = _extractOriginalAuthorPubkey(event);

        if (addressableId != null &&
            authorPubkey != null &&
            !seenIds.contains(addressableId)) {
          seenIds.add(addressableId);
          records.add(
            RepostRecord(
              addressableId: addressableId,
              repostEventId: event.id,
              originalAuthorPubkey: authorPubkey,
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                event.createdAt * 1000,
              ),
            ),
          );
        }
      }

      return records;
    } catch (e) {
      throw FetchRepostsFailedException(
        'Failed to fetch reposts for user $pubkey: $e',
      );
    }
  }

  /// Fetch the list of pubkeys that reposted the given video event.
  ///
  /// Queries Nostr relays for NIP-18 repost events (kind 6 and kind 16)
  /// that reference the target event via the `e` tag (when [eventId] is a
  /// 32-byte hex event id) and via the `a` tag (when [addressableId] is
  /// provided). Both are queried for a concrete event that is also
  /// addressable, because clients may reference it either way and querying
  /// one alone would miss reposters tagged with the other. An `e` tag never
  /// holds a `d` tag, so the `e` filter is skipped rather than sent when
  /// [eventId] is a `d` tag.
  ///
  /// Considers only the newest 500 reposts, however many a popular video has,
  /// so the relay work stays bounded: each repost filter carries that limit,
  /// and deletions are looked up by the ids and authors of those reposts
  /// alone. Filters out reposts deleted via Kind 5 deletion events from their
  /// author, and reposters hidden by the injected block filter (blocked/muted
  /// users), so fewer than 500 pubkeys can come back. Pubkeys are
  /// deduplicated and ordered by repost recency, most recent first.
  ///
  /// Parameters:
  /// - [eventId]: Hex event ID of the target event, or — for an addressable
  ///   target that names no single version — its `d` tag (required). This
  ///   path is relay-only, and the `e` filter matches a hex event id alone,
  ///   so an addressable target is found through [addressableId].
  /// - [addressableId]: Optional `kind:pubkey:d-tag` for Kind 30000+
  ///   events.
  ///
  /// The repost reads wait for every relay, and the page says whether they
  /// all finished, so a read cut short is not mistaken for nobody (#10846).
  /// A relay's terminal refusal counts as finished once another relay
  /// answered. The deletion read does not affect completeness: a deletion it
  /// misses leaves someone listed, never anyone missing.
  ///
  /// Throws [FetchRepostersFailedException] if relay queries fail.
  Future<RepostersPage> fetchEventReposters({
    required String eventId,
    String? addressableId,
  }) async {
    const repostKinds = [EventKind.repost, EventKind.genericRepost];

    try {
      // An `e` tag holds a 32-byte hex event id, so that filter is built
      // only when [eventId] is one. For an addressable target it is the `d`
      // tag instead, which can never appear in an `e` tag: the query could
      // only ever come back empty, and [addressableId] is what finds those
      // reposts.
      final filters = <Filter>[
        if (keyIsValid(eventId))
          Filter(
            kinds: repostKinds,
            e: [eventId],
            limit: _defaultRepostFetchLimit,
          ),
        if (addressableId != null && addressableId.isNotEmpty)
          Filter(
            kinds: repostKinds,
            a: [addressableId, ?legacyVideoCoordinateFor(addressableId)],
            limit: _defaultRepostFetchLimit,
          ),
      ];
      final results = await Future.wait([
        for (final filter in filters)
          _nostrClient.queryEventsDetailed(
            [filter],
            requireAllRelaysSettled: true,
            acceptRelayClosedWhenOthersAnswered: true,
          ),
      ]);
      final isComplete = results.every(
        (result) => !result.timedOut && !result.noRelays,
      );

      final repostsById = <String, Event>{};
      for (final result in results) {
        for (final event in result.events) {
          repostsById[event.id] = event;
        }
      }

      if (repostsById.isEmpty) {
        return RepostersPage(pubkeys: const [], isComplete: isComplete);
      }

      // The newest 500 overall lie within the union of each filter's newest
      // 500. Reposts have one-second resolution and `sort` is not stable, so
      // ties fall to the lowest id, as NIP-01 orders a limited answer, and the
      // cut does not depend on arrival order.
      final newestReposts =
          (repostsById.values.toList()..sort((a, b) {
                final byRecency = b.createdAt.compareTo(a.createdAt);
                return byRecency != 0 ? byRecency : a.id.compareTo(b.id);
              }))
              .take(_defaultRepostFetchLimit)
              .toList();
      // Only a repost's own author can delete it. Naming the authors keeps a
      // stranger's kind 5s from filling the limit and pushing a real deletion
      // out of the answer.
      final deletionFilter = Filter(
        kinds: const [EventKind.eventDeletion],
        authors: {for (final repost in newestReposts) repost.pubkey}.toList(),
        e: [for (final repost in newestReposts) repost.id],
        limit: newestReposts.length,
      );
      final deletionEvents = await _nostrClient.queryEvents([deletionFilter]);

      final deletedRepostIds = <String>{};
      for (final deletion in deletionEvents) {
        for (final tag in deletion.tags) {
          if (tag.length > 1 && tag[0] == 'e') {
            final targetId = tag[1];
            final target = repostsById[targetId];
            if (target != null && target.pubkey == deletion.pubkey) {
              deletedRepostIds.add(targetId);
            }
          }
        }
      }

      final orderedPubkeys = <String>[];
      final seen = <String>{};
      for (final event in newestReposts) {
        if (deletedRepostIds.contains(event.id)) continue;
        if (_blockFilter?.call(event.pubkey) ?? false) continue;
        if (seen.add(event.pubkey)) {
          orderedPubkeys.add(event.pubkey);
        }
      }
      return RepostersPage(pubkeys: orderedPubkeys, isComplete: isComplete);
    } catch (e) {
      throw FetchRepostersFailedException(
        'Failed to fetch reposters for event $eventId: $e',
      );
    }
  }

  /// Builds a [RepostsSyncResult] from the current in-memory cache.
  RepostsSyncResult _buildSyncResult() {
    // Sort records by createdAt descending (most recent first)
    final sortedRecords = _repostRecords.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final orderedAddressableIds = sortedRecords
        .map((r) => r.addressableId)
        .toList();
    final addressableIdToRepostId = <String, String>{};
    for (final record in sortedRecords) {
      addressableIdToRepostId[record.addressableId] = record.repostEventId;
    }

    return RepostsSyncResult(
      orderedAddressableIds: orderedAddressableIds,
      addressableIdToRepostId: addressableIdToRepostId,
    );
  }

  /// Initialize the repository — load from local cache, then subscribe for
  /// real-time cross-device sync.
  ///
  /// Follows the same pattern as `FollowRepository.initialize()`:
  /// 1. Load persisted records from local storage for immediate UI display.
  /// 2. Set up a persistent Kind 16 subscription for live updates.
  /// 3. Queue the reposts that the app was closed on before it could publish
  ///    them.
  /// 4. Reconcile with the relays, so that a repost made or taken back on
  ///    another device is right from a cold start (#10810). Best-effort: a
  ///    relay failure leaves the local records in place.
  ///
  /// Other calls need only the first step and do not wait for this sync.
  ///
  /// Safe to call multiple times (idempotent).
  Future<void> initialize() {
    if (_isDisposed) return Future.value();
    final startup = _startup;
    if (startup != null) return startup;
    return _startup = _initialize(_cacheRevision);
  }

  Future<void> _initialize(int revision) async {
    try {
      // Load from local storage first for immediate UI display. An unreadable
      // cache does not throw, which would also cost the session its
      // cross-device sync.
      await _ensureInitialized();
      if (!_isCurrentCache(revision)) return;

      final pubkey = await _currentUserPubkey();
      if (!_isCurrentCache(revision)) return;
      if (pubkey != null) {
        _subscribeToReposts(pubkey);
      }

      await _queueUnpublishedReposts();
      if (!_isCurrentCache(revision)) return;

      if (pubkey != null) {
        try {
          await _reconcileWithRelays(pubkey, revision: revision);
        } on Exception catch (e) {
          Log.warning(
            'Startup repost sync failed; showing the reposts this device '
            'holds: $e',
            name: 'RepostsRepository',
            category: LogCategory.relay,
          );
        }
      }
    } on Object {
      // Let a later call try again instead of joining this failure for good.
      if (_isCurrentCache(revision)) _startup = null;
      rethrow;
    }
  }

  /// Hands the reposts that an earlier session neither published nor queued to
  /// the queue, which asks the relays before it publishes one.
  ///
  /// A placeholder does not say whether the queue has it already; the queue
  /// keeps one waiting repost per video. An old one stays as it is, because
  /// publishing it now would surprise the user.
  Future<void> _queueUnpublishedReposts() async {
    final queueOfflineAction = _queueOfflineAction;
    if (queueOfflineAction == null) return;
    final oldest = DateTime.now().subtract(_unpublishedRepostMaxAge);
    final unpublished = [
      for (final record in _repostRecords.values)
        if (_isPlaceholder(record) &&
            !_publishing.containsKey(record.addressableId) &&
            record.createdAt.isAfter(oldest))
          record,
    ];
    for (final record in unpublished) {
      // Taken back, or published by a tap, while an earlier one was queued.
      if (!identical(_repostRecords[record.addressableId], record)) continue;
      try {
        await queueOfflineAction(
          isRepost: true,
          addressableId: record.addressableId,
          originalAuthorPubkey: record.originalAuthorPubkey,
        );
      } on Object catch (e, stackTrace) {
        Log.error(
          'Could not queue a repost left unpublished; the next start tries '
          'again',
          name: 'RepostsRepository',
          category: LogCategory.storage,
          error: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  /// Subscribe to reposts for real-time sync and cross-device updates.
  ///
  /// Creates a long-running subscription to the current user's Kind 16 events.
  /// When a newer repost arrives (from another device or this one),
  /// updates the local cache.
  void _subscribeToReposts(String currentUserPubkey) {
    // Use a deterministic subscription ID so we can unsubscribe later
    final subscriptionId = _repostSubscriptionId = scopedSubscriptionId(
      'reposts_repo_reposts',
      currentUserPubkey,
    );

    // A pending reopen of an earlier subscription would outlive dispose.
    unawaited(_repostSubscription?.cancel());
    _repostSubscription = RefusalRetryingSubscription(
      open: () => _nostrClient.subscribe([
        Filter(
          authors: [currentUserPubkey],
          kinds: const [EventKind.genericRepost],
          limit: 1,
        ),
      ], subscriptionId: subscriptionId),
      onEvent: _processIncomingRepost,
      onRefused: (reasonCategory, retryIn) => Log.warning(
        'Every relay refused the live reposts subscription '
        '(reason=$reasonCategory); retrying in ${retryIn.inSeconds}s',
        name: 'RepostsRepository',
      ),
      onError: (error) => Log.warning(
        'Live reposts subscription ended: $error',
        name: 'RepostsRepository',
      ),
    )..start();
  }

  /// Process an incoming Kind 16 repost event from the subscription.
  ///
  /// Validates the event, deduplicates against existing records, and
  /// updates the in-memory cache + local storage.
  void _processIncomingRepost(Event event) {
    if (_isDisposed) return;

    // Only process Kind 16 generic reposts from the current user
    if (event.kind != EventKind.genericRepost) return;
    if (event.pubkey != _nostrClient.publicKey) return;

    if (_retractedRepostIds.contains(event.id)) return;

    final record = _recordOf(event);
    if (record == null) return;

    // Deduplicate: only update if newer than existing record. A held repost
    // keeps the time of its tap when its own event comes back.
    final existing = _repostRecords[record.addressableId];
    if (existing?.repostEventId == record.repostEventId) return;
    if (existing != null && !_replaces(record, existing)) return;

    _repostRecords[record.addressableId] = record;
    // Best-effort: `unawaited` attaches no error handler, so a raw rejection
    // here would surface as an uncaught async error in the app's zone guard
    // and reach Crashlytics as exactly the expected-IO noise the decision
    // matrix keeps out.
    unawaited(
      _bestEffortLocalStorage(
        () async => _localStorage?.saveRepostRecord(record),
        description: 'saving a repost from the live subscription',
        site: RepostsRepositoryReportableSites.processIncomingRepostSaveRecord,
      ),
    );
    _emitRepostedIds();
  }

  /// Clear all local repost data. Does not affect data on relays.
  ///
  /// Clears the durable store first, so the clear is all-or-nothing: if
  /// [RepostsLocalStorage.clearAll] throws, the in-memory caches are left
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
    _cacheRevision++;
    _startup = null;
    _repostRecords.clear();
    _localCountCache.clear();
    _takenBack.clear();
    _retractedRepostIds.clear();
    _unconfirmedReplays.clear();
    _emitRepostedIds();
    _isInitialized = false;
  }

  /// Dispose of resources.
  ///
  /// Cancels the repost subscription and closes the stream controller.
  /// Should be called when the repository is no longer needed.
  void dispose() {
    _isDisposed = true;
    unawaited(_repostSubscription?.cancel());
    if (_repostSubscriptionId != null) {
      unawaited(_nostrClient.unsubscribe(_repostSubscriptionId!));
      _repostSubscriptionId = null;
    }
    unawaited(_repostedIdsController.close());
  }

  /// The signed-in user's pubkey, or `null` when the signer has no key.
  ///
  /// Resolves through [NostrClient.resolvePublicKey] rather than reading
  /// `publicKey` directly, so a signer that acquired its key after the client
  /// initialized is picked up here instead of leaving the author-scoped sync
  /// query filtering on an empty author (#6813).
  Future<String?> _currentUserPubkey() => _nostrClient.resolvePublicKey();

  /// Ensures the repository is initialized with data from storage.
  Future<void> _ensureInitialized() async {
    if (_isInitialized) return;

    // Degrade to an in-memory-only cache rather than failing the caller.
    // Callers are publish paths: an unreadable cache costs a stale
    // already-reposted check, while throwing here costs the Kind 16.
    await _loadStoredRecords(
      description: 'loading persisted reposts',
      site: RepostsRepositoryReportableSites.ensureInitializedLoadRecords,
    );
    // Latched on both paths: an unreadable database stays unreadable for the
    // session, so retrying would re-throw on every call instead of degrading.
    _isInitialized = true;
  }

  /// Adds the persisted reposts to the held ones, best-effort.
  ///
  /// Memory is written first, so what it holds, or has taken back, is newer
  /// than the row.
  Future<void> _loadStoredRecords({
    required String description,
    required String site,
  }) async {
    final revision = _cacheRevision;
    final records = await _bestEffortLocalStorage(
      () async => _localStorage?.getAllRepostRecords(),
      description: description,
      site: site,
    );
    if (records == null || !_isCurrentCache(revision)) return;
    for (final record in records) {
      final isTakenBack = _isPlaceholder(record)
          ? _takenBack.containsKey(record.addressableId)
          : _retractedRepostIds.contains(record.repostEventId);
      if (isTakenBack) continue;
      _repostRecords.putIfAbsent(record.addressableId, () => record);
    }
    _emitRepostedIds();
  }

  /// Whether work that started at [revision] may still write to the cache.
  bool _isCurrentCache(int revision) =>
      !_isDisposed && revision == _cacheRevision;

  /// The id of a repost that has no event yet.
  static String _placeholderIdFor(String addressableId) =>
      'pending_repost_$addressableId';

  static bool _isPlaceholder(RepostRecord record) =>
      record.repostEventId.startsWith('pending_');

  /// Whether [incoming], from the live subscription, takes the place of
  /// [existing].
  ///
  /// A placeholder gives way to its own event, whose time has no fraction of a
  /// second, and to any later one. An older repost may be deleted without this
  /// device knowing, so the check before the publish decides about it.
  static bool _replaces(RepostRecord incoming, RepostRecord existing) =>
      _isPlaceholder(existing)
      ? incoming.createdAt
            .add(const Duration(seconds: 1))
            .isAfter(existing.createdAt)
      : incoming.createdAt.isAfter(existing.createdAt);

  /// The held repost of [addressableId] that has an event, under its own
  /// coordinate or the legacy one (#10776).
  RepostRecord? _heldRepost(String addressableId) {
    final records = [
      _repostRecords[addressableId],
      _repostRecords[legacyVideoCoordinateFor(addressableId)],
    ];
    return records.nonNulls
        .where((record) => !_isPlaceholder(record))
        .firstOrNull;
  }

  /// Whether this device holds a repost of [coordinate], published or not.
  bool _isHeld(String coordinate) =>
      _repostRecords.containsKey(_storedRepostKey(coordinate));

  /// Publishes the Kind 16 for [requested] and returns its id.
  ///
  /// Throws `RepostFailedException` when no relay took it.
  Future<String> _publishRepost(
    RepostRecord requested, {
    required String? eventId,
  }) async {
    final sentEvent = await _nostrClient.sendGenericRepost(
      addressableId: requested.addressableId,
      targetKind: _targetKindOf(requested.addressableId),
      authorPubkey: requested.originalAuthorPubkey,
      eventId: eventId,
    );
    if (sentEvent == null) {
      throw const RepostFailedException('Failed to publish repost to relays');
    }
    return sentEvent.id;
  }

  /// Holds [live], found on the relays, for the repost [requested] asked for.
  ///
  /// It counts as made at the later of the two times, so that a queued
  /// take-back of an earlier repost leaves it alone.
  Future<void> _adoptRepost(
    RepostRecord live, {
    required RepostRecord requested,
    required String site,
  }) async {
    if (live.addressableId != requested.addressableId) {
      await _dropRecord(
        requested,
        description: 'dropping the placeholder of a repost found elsewhere',
        site: site,
      );
    }
    await _holdRecord(
      live.createdAt.isBefore(requested.createdAt)
          ? live.copyWith(createdAt: requested.createdAt)
          : live,
      description: 'saving a repost found on the relays',
      site: site,
    );
    _emitRepostedIds();
  }

  /// Keeps [record] in memory and, best-effort, in storage.
  Future<void> _holdRecord(
    RepostRecord record, {
    required String description,
    required String site,
  }) async {
    _repostRecords[record.addressableId] = record;
    await _bestEffortLocalStorage(
      () async => _localStorage?.saveRepostRecord(record),
      description: description,
      site: site,
    );
  }

  /// Drops [record] from memory and, best-effort, from storage, unless its
  /// video is held under another repost by now.
  Future<void> _dropRecord(
    RepostRecord record, {
    required String description,
    required String site,
  }) async {
    final held = _repostRecords[record.addressableId];
    if (held != null && held.repostEventId != record.repostEventId) return;
    _repostRecords.remove(record.addressableId);
    await _bestEffortLocalStorage(
      () async => _localStorage?.deleteRepostRecord(record.addressableId),
      description: description,
      site: site,
    );
  }

  /// Runs a local-storage side effect that must never block a relay publish.
  ///
  /// The local database is a cache. A repost that reached relays survives
  /// without its cache row; a repost blocked by an unwritable cache is lost
  /// outright. Storage failures are therefore logged and swallowed.
  ///
  /// Expected IO/corruption failures are not Crashlytics-reportable (see the
  /// decision matrix in `.claude/rules/error_handling.md`); the unified log is
  /// where a degraded cache surfaces. Programming-invariant violations are
  /// routed to [_errorReporter] instead of vanishing — see
  /// [_markStorageDegraded].
  ///
  /// [site] is the stable `RepostsRepositoryReportableSites` identifier for
  /// this call site; [description] is the human phrasing used in the log.
  Future<T?> _bestEffortLocalStorage<T>(
    Future<T> Function() operation, {
    required String description,
    required String site,
  }) async {
    try {
      return await operation();
    } on Object catch (e, stackTrace) {
      _markStorageDegraded(e, stackTrace, site: site);
      Log.warning(
        'Local repost storage unavailable ($description); '
        'continuing without it: $e',
        name: 'RepostsRepository',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Latches [_storageDegraded] and reports [error] when it is a
  /// programming-invariant violation.
  ///
  /// Storage IO and corruption failures arrive as `Exception`s
  /// (`SqliteException`, `IOException`) and are expected on a broken device,
  /// so per the decision matrix in `.claude/rules/error_handling.md` they
  /// stay out of Crashlytics. `Error` subtypes — `StateError`, `TypeError`,
  /// `RangeError` — mean the storage layer itself is buggy; swallowing those
  /// silently is how a real defect ships unnoticed behind a warning log.
  void _markStorageDegraded(
    Object error,
    StackTrace stackTrace, {
    required String site,
  }) {
    _storageDegraded = true;
    if (error is! Error) return;
    _errorReporter?.call(error, stackTrace, site: site);
  }

  /// Reads [filter], throwing [_UnansweredRelayRead] when no relay
  /// answered and nothing came back.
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

  /// The record of a repost [event], or null when it names no addressable
  /// event or author.
  RepostRecord? _recordOf(Event event) {
    final addressableId = _extractAddressableId(event);
    final authorPubkey = _extractOriginalAuthorPubkey(event);
    if (addressableId == null || authorPubkey == null) return null;
    return RepostRecord(
      addressableId: addressableId,
      repostEventId: event.id,
      originalAuthorPubkey: authorPubkey,
      createdAt: DateTime.fromMillisecondsSinceEpoch(event.createdAt * 1000),
    );
  }

  /// Extracts the addressable ID from a repost event's 'a' tag.
  ///
  /// According to NIP-18, generic reposts use the 'a' tag to reference
  /// the addressable event being reposted.
  String? _extractAddressableId(Event event) {
    for (final tag in event.tags) {
      if (tag.isNotEmpty && tag[0] == 'a' && tag.length > 1) {
        return tag[1];
      }
    }
    return null;
  }

  /// Extracts the original author pubkey from a repost event's 'p' tag.
  String? _extractOriginalAuthorPubkey(Event event) {
    for (final tag in event.tags) {
      if (tag.isNotEmpty && tag[0] == 'p' && tag.length > 1) {
        return tag[1];
      }
    }
    return null;
  }
}

/// How an attempt to repost a video ended.
sealed class _RepostOutcome {
  const _RepostOutcome();
}

/// The video has these [live] reposts already, newest first.
class _FoundLive extends _RepostOutcome {
  const _FoundLive(this.live);

  final List<RepostRecord> live;
}

/// The repost went out as [repostEventId].
class _Published extends _RepostOutcome {
  const _Published(this.repostEventId);

  final String repostEventId;
}

/// Nothing was published, because the relays could not be asked or left it open
/// whether the video is reposted, or because the user took the repost back.
class _Unconfirmed extends _RepostOutcome {
  const _Unconfirmed();
}

/// The repost could not be sent.
class _NotSent extends _RepostOutcome {
  const _NotSent(this.error, this.stackTrace);

  final Object error;
  final StackTrace stackTrace;
}

/// A read no relay answered, which callers translate into their own
/// failure rather than treating it as an empty answer (#11182).
class _UnansweredRelayRead implements Exception {
  const _UnansweredRelayRead();

  @override
  String toString() => 'no relay answered the read';
}
