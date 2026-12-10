// ABOUTME: Content blocklist service for filtering unwanted content from feeds
// ABOUTME: Tracks our blocks, our kind-10000 mutes, and mutual block/mute state
// ABOUTME: Persists to SharedPreferences and publishes the kind 10000 mute list

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:content_blocklist_repository/src/blocklist_change.dart';
import 'package:content_blocklist_repository/src/blocklist_sync_state.dart';
import 'package:content_policy/content_policy.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/utils/nostr_timestamp.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// SharedPreferences key for persisted block list
const _blockedUsersPrefsKey = 'blocked_users_list';

/// SharedPreferences key for our own kind-10000 muted authors
const _mutedUsersPrefsKey = 'muted_users_list';

/// Retired key under which earlier versions kept the accounts blocked on this
/// device, hidden from follower lists even after an unblock. Nothing consults
/// it any more; [ContentBlocklistRepository] deletes each account's copy when
/// that account is adopted.
const _retiredSeveredFollowersPrefsKey = 'severed_followers_list';

/// SharedPreferences key for unblocks whose kind 10000 publish has not been
/// confirmed, as `pubkey -> intent-recorded-at` in Unix seconds.
///
/// Once a pubkey leaves the block set, "the user unblocked them" and "another
/// client muted them" look identical until a list without the tag is observed
/// (#8263).
const _pendingUnblocksPrefsKey = 'pending_unblocks';

/// SharedPreferences key for blocks whose kind 10000 publish has not been
/// confirmed, as `pubkey -> intent-recorded-at` in Unix seconds.
///
/// Separates explicit unconfirmed local blocks from cached historical blocks
/// so a remote unblock on another device removes the cached entry instead of
/// triggering a stale kind-10000 republication (#10812).
const _pendingBlocksPrefsKey = 'pending_blocks';

/// SharedPreferences key recording which account's per-account state the
/// persisted sets belong to. Written on identity adoption so the next
/// construction hydrates the right account before auth resolves.
const _activePubkeyPrefsKey = 'blocklist_active_pubkey';

// Account-scoped provenance, local-only decisions and migration progress.
const _syncStatePrefsKey = 'blocklist_sync_state';

/// SharedPreferences key prefix recording that the one-time migration of a
/// legacy kind 30000 (d=block) block list into the standard kind 10000 mute
/// list has completed for an account. Scoped per account as `base.pubkey`.
const _blockListMigratedPrefsKeyBase = 'block_list_migrated_to_mute_list';

/// SharedPreferences key prefix recording that an account's legacy kind 30000
/// (d=block) list has been replaced with an empty one, so this app never has
/// to touch that kind again. Scoped per account as `base.pubkey`.
const _blockListRetiredPrefsKeyBase = 'block_list_retired';

class _MuteListPublishShape {
  const _MuteListPublishShape({required this.tags, required this.content});

  final List<List<String>> tags;
  final String content;
}

/// Service for managing content blocklist
///
/// This service maintains an internal blocklist of npubs whose content
/// should be filtered from all general feeds (home, explore, hashtag feeds).
/// Users can still explicitly visit blocked profiles if they choose to
/// follow them.
///
/// Blocks are persisted to SharedPreferences for survival across restarts,
/// and published to Nostr as the standard NIP-51 kind 10000 mute list so
/// they interoperate with other clients (Amethyst, Damus, etc.) and the
/// Divine backend (#4037). Kind 10000 is the only list this app authors for
/// blocks; the non-standard kind 30000 (d=block) list it used to dual-write
/// is retired once per account by [_retireLegacyBlockList] (#5462).
///
/// Kind 30000 is still *read* for other authors, because clients that have
/// not upgraded yet keep publishing their blocks there and [hasBlockedUs]
/// drives blockee-side gating.
class ContentBlocklistRepository {
  /// Creates a [ContentBlocklistRepository].
  ///
  /// [prefs] is used to persist blocks across app restarts. Pass `null` for
  /// in-memory-only operation (e.g. in tests).
  /// [onChanged] is invoked whenever the blocklist changes so listeners
  /// can refresh dependent state.
  /// [onDmPeersHidden] durably revokes DM grants for the given owner and
  /// immutable set of newly hidden peers, using the original edge time.
  /// [knownIssuedHashes] captures known grants for a local block or a first
  /// undated adoption. Eligibility stays closed until revocation commits.
  ContentBlocklistRepository({
    SharedPreferences? prefs,
    void Function()? onChanged,
    Future<void> Function(
      String owner,
      Set<String> peers,
      int? through,
      Set<String> known,
    )?
    onDmPeersHidden,
    Future<Set<String>> Function(String owner, String peer)? knownIssuedHashes,
  }) : _prefs = prefs,
       _onChanged = onChanged,
       _knownIssuedHashes = knownIssuedHashes,
       _onDmPeersHidden = onDmPeersHidden {
    // Initialize with the specific npub requested
    _addInitialBlockedContent();
    _activeAccountPubkey = _prefs?.getString(_activePubkeyPrefsKey);
    final seededAccount = _activeAccountPubkey;
    _scopedBasesPresentAtConstruction = seededAccount == null
        ? const <String>{}
        : <String>{
            for (final base in {
              ..._legacySetsByBase.keys,
              _pendingUnblocksPrefsKey,
              _pendingBlocksPrefsKey,
            })
              if (_prefs?.getString('$base.$seededAccount') != null) base,
          };
    _loadBlockedUsers();
    _loadMutedUsers();
    _loadPendingBlocks();
    _loadPendingUnblocks();
    _loadSyncState();
    _reconcileLoadedPendingIntents();
    _restorePendingBlocks(seededAccount);
    _restoreDmHides(seededAccount);
    Log.info(
      'ContentBlocklistRepository initialized with '
      '$totalBlockedCount blocked accounts',
      name: 'ContentBlocklistRepository',
      category: LogCategory.system,
    );
  }

  /// Preference prefix for account-specific DM hide and publication journals.
  static const moderationJournalPrefix = 'blocklist_journal.';

  /// The durable moderation journal for [owner].
  static String moderationJournalKey(String owner) =>
      '$moderationJournalPrefix${owner.toLowerCase()}';

  Map<String, dynamic> _journal(String owner) {
    final encoded = _prefs?.getString(moderationJournalKey(owner));
    return encoded == null ? {} : jsonDecode(encoded) as Map<String, dynamic>;
  }

  Future<void> _saveJournal(String owner, Map<String, dynamic> journal) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final key = moderationJournalKey(owner);
    final saved = journal.isEmpty
        ? await prefs.remove(key)
        : await prefs.setString(key, jsonEncode(journal));
    if (!saved) throw StateError('Could not persist moderation intent');
  }

  void _restorePendingBlocks(String? owner) {
    if (owner == null || _onDmPeersHidden == null) return;
    final journal = _journal(owner);
    final pending = journal['blocks'] as List<dynamic>?;
    if (pending == null || pending.isEmpty) return;
    final stamped = (journal['blockIntents'] as Map<String, dynamic>? ?? {})
        .cast<String, int>();
    var restored = false;
    for (final peer in pending.cast<String>()) {
      final timestamp = stamped[peer];
      final existing = _pendingBlocks[peer];
      if (timestamp != null) {
        // The DM journal is a second durable copy of the exact local edit.
        // An older acknowledged edit cannot erase a fresh saved reblock
        // merely because writing the timestamped preferences key failed.
        final floor = math.max(
          _syncState.accountedBlocks[peer] ?? -1,
          _syncState.accountedUnblocks[peer] ?? -1,
        );
        if (timestamp <= floor || (_pendingUnblocks[peer] ?? -1) > timestamp) {
          continue;
        }
        if (existing == null || timestamp > existing) {
          _pendingBlocks[peer] = timestamp;
          _pendingBlockRevisions[peer] = ++_intentRevision;
          restored = true;
        }
      } else {
        // Untyped entries predate this recovery format. Once an account
        // has recorded an exact acknowledgment for this peer, an untyped
        // leftover cannot establish a newer edit. New writes carry stamps.
        if (_pendingUnblocks.containsKey(peer) ||
            (existing == null &&
                (_syncState.accountedBlocks.containsKey(peer) ||
                    _syncState.accountedUnblocks.containsKey(peer)))) {
          continue;
        }
        if (existing == null) {
          _pendingBlocks[peer] = _nextIntentTimestamp(peer);
          _pendingBlockRevisions[peer] = ++_intentRevision;
          restored = true;
        }
      }
      _addOwnedHide(_runtimeBlocklist, peer);
    }
    if (restored) {
      _reconcileLoadedPendingIntents();
      unawaited(_savePendingBlocks());
      unawaited(_saveBlockedUsers());
    }
    if (_pendingBlocks.isNotEmpty) _muteListPublishPending = true;
  }

  Future<void> _markPendingBlocks(
    String? owner,
    Map<String, int> intents,
  ) async {
    _muteListPublishPending = true;
    if (owner == null || _onDmPeersHidden == null || _prefs == null) return;
    final journal = _journal(owner);
    journal['blocks'] = {
      ...(journal['blocks'] as List<dynamic>? ?? []).cast<String>(),
      ...intents.keys,
    }.toList();
    journal['blockIntents'] = {
      ...(journal['blockIntents'] as Map<String, dynamic>? ?? {}),
      ...intents,
    };
    await _saveJournal(owner, journal);
  }

  Future<void> _forgetPendingBlocks(
    String? owner,
    Iterable<String> peers,
  ) async {
    if (owner == null || _onDmPeersHidden == null || _prefs == null) return;
    final journal = _journal(owner);
    final pending = journal['blocks'] as List<dynamic>?;
    if (pending == null) return;
    pending.removeWhere(peers.contains);
    if (pending.isEmpty) journal.remove('blocks');
    final stamps = journal['blockIntents'] as Map<String, dynamic>?;
    if (stamps != null) {
      stamps.removeWhere((peer, _) => peers.contains(peer));
      if (stamps.isEmpty) journal.remove('blockIntents');
    }
    await _saveJournal(owner, journal);
  }

  /// Persisted keys removed only when this account's local data is erased.
  /// Ordinary sign-out and switching retain this account's local protections.
  static List<String> localAccountKeys(String pubkey) => [
    for (final base in [
      _blockedUsersPrefsKey,
      _mutedUsersPrefsKey,
      _pendingBlocksPrefsKey,
      _pendingUnblocksPrefsKey,
      _syncStatePrefsKey,
      _blockListMigratedPrefsKeyBase,
      _blockListRetiredPrefsKeyBase,
      _retiredSeveredFollowersPrefsKey,
    ])
      '$base.$pubkey',
  ];

  final SharedPreferences? _prefs;
  final void Function()? _onChanged;
  final Future<void> Function(
    String owner,
    Set<String> peers,
    int? through,
    Set<String> known,
  )?
  _onDmPeersHidden;
  final Future<Set<String>> Function(String owner, String peer)?
  _knownIssuedHashes;
  // Only outstanding commits survive here. A failed batch retains its peer
  // identities so a subsequent policy write can retry it after an unblock.
  final _dmHideWrites = <String, Set<_DmHideWrite>>{};
  // Internal blocklist of public keys (hex format) - kept empty for now
  static const Set<String> _internalBlocklist = {
    // Add blocked public keys here in hex format if needed
  };

  // Runtime blocklist (can be modified)
  final Set<String> _runtimeBlocklist = <String>{};

  // Mutual mute blocklist (populated from kind 10000 events)
  final Set<String> _mutualMuteBlocklist = <String>{};

  // Authors muted on our own kind 10000 mute list from *other* clients.
  // Our own in-app blocks live in [_runtimeBlocklist] and are deliberately
  // excluded from this set (see [_handleOwnMuteListEvent]) so a block stays
  // tracked as a block and unblocking actually removes the entry. A fully
  // confirmed own kind 10000 event replaces this set; provisional additions
  // only extend it while the exhaustive read is pending.
  // Only public 'p' tags are interpreted as authored mutes. Other NIP-51
  // public mute tags and encrypted private entries are preserved verbatim
  // from [_latestOwnMuteListEvent] when we republish.
  final Set<String> _mutedPubkeys = <String>{};

  // Additive relay deliveries hide immediately, but remain outside the
  // confirmed publish base until every configured relay answers.
  final Set<String> _provisionalMutedPubkeys = <String>{};

  // Full latest own kind-10000 event, retained so republishing Divine blocks
  // preserves other clients' public t/word/e mutes and encrypted content.
  Event? _latestOwnMuteListEvent;

  // Newer stored versions invalidate a write under construction while a
  // settled read is queued to establish the authoritative version.
  Event? _newestReplayedOwnMuteList;

  // A mute-list publish that has not been confirmed yet: withheld by an
  // inconclusive read, or restored with pending intents on load. Flushed by
  // [refreshOwnMuteList] and by the next block or unblock.
  bool _muteListPublishPending = false;

  // Unblocks whose removal from the published kind 10000 is not yet
  // confirmed, as pubkey -> intent-recorded-at in Unix seconds. The map is
  // persisted because the whole point is to survive the restart that loses
  // [_muteListPublishPending].
  final Map<String, int> _pendingUnblocks = <String, int>{};

  // Explicit local blocks whose addition to the published kind 10000 is not
  // yet confirmed, as pubkey -> intent-recorded-at in Unix seconds (#10812).
  final Map<String, int> _pendingBlocks = <String, int>{};

  // Retained after a failed migration publish so a later ACK or exhaustive
  // confirmation can finish the cutover before retiring its intents.
  Set<String>? _legacyMigrationTargets;
  // Only successful metadata transactions replace this committed record.
  BlocklistSyncState _syncState = BlocklistSyncState();
  int _accountStateGeneration = 0;
  final Map<String, int> _localUnblockRevisions = {};
  bool _syncStateValid = true;
  Map<String, int> _recoveredBlockIntents = {};
  Map<String, int> _recoveredUnblockIntents = {};
  ({String owner, NostrClient client, Future<CurrentVersionRead> result})?
  _legacyMigrationRead;

  // Monotonic per-intent revision counters so a delayed publish ACK only
  // retires the exact edit revision it published and never clears a newer
  // local block/unblock made while the publish was in flight.
  int _intentRevision = 0;
  final Map<String, int> _pendingBlockRevisions = <String, int>{};
  final Map<String, int> _pendingUnblockRevisions = <String, int>{};

  // Set once an own kind-10000 event is applied this session; a settled read
  // that finds no list leaves it false. The follow and hidden-commenter
  // reconcilers re-run when it flips (#10812).
  bool _ownMuteListReconciled = false;

  // Serializes read-merge-publish and explicit own-list refresh operations so
  // concurrent edits and retries never interleave across relay awaits.
  Future<void> _publishQueue = Future<void>.value();

  // Serializes every persisted list write so a later write cannot overtake
  // an earlier one. Each write captures its account key and snapshot when it
  // is queued.
  Future<void> _listStateWrites = Future<void>.value();

  // Latest replaceable kind-10000 mute-list event timestamp per author.
  // Prevent stale relay delivery order from resurrecting old mute state.
  final Map<String, int> _latestMuteListEventCreatedAtByAuthor =
      <String, int>{};

  // Users who have blocked us (populated from kind 30000 events with d=block)
  final Set<String> _blockedByOthers = <String>{};

  // Direct by-author watches on the lists of everyone who blocks or mutes
  // us. The `#p = us` discovery filters cannot observe a block/mute being
  // *lifted*; see [_AuthorListWatch] for why.
  final _AuthorListWatch _blockAuthorWatch = _AuthorListWatch(
    kind: 30000,
    label: 'block-list',
  );
  final _AuthorListWatch _muteAuthorWatch = _AuthorListWatch(
    kind: 10000,
    label: 'mute-list',
  );

  // Latest replaceable kind-30000 block-list event timestamp per author.
  // Prevent stale relay delivery order from resurrecting old block state.
  final Map<String, int> _latestBlockListEventCreatedAtByAuthor =
      <String, int>{};

  // Persisted sets that migrate from legacy un-namespaced keys, by key.
  late final Map<String, Set<String>> _legacySetsByBase = {
    _blockedUsersPrefsKey: _runtimeBlocklist,
    _mutedUsersPrefsKey: _mutedPubkeys,
  };

  // Scoped keys of the seeded account that already held data when this
  // instance hydrated. _migrateLegacyKeys treats those as authoritative
  // over the legacy snapshot; a scoped key that appears later in the
  // session was written by a save racing the migration and must be
  // merged with the legacy data, not preferred over it.
  late final Set<String> _scopedBasesPresentAtConstruction;

  final _stateController = StreamController<ContentPolicyState>.broadcast();

  // Granular per-pubkey change events. Subscribers (e.g. VideoEventService)
  // react per-author rather than diffing snapshots from [stateStream].
  // See [changes] for the public getter.
  final _changesController = StreamController<BlocklistChange>.broadcast();

  // Subscription tracking for mutual mutes
  String? _mutualMuteSubscriptionId;
  bool _mutualMuteSyncStarted = false;
  String? _ourPubkey;

  // Account whose persisted sets are currently loaded. Seeded from prefs at
  // construction so hydration covers the window before auth resolves;
  // corrected by [_adoptIdentity] once the session identity is known.
  String? _activeAccountPubkey;

  // Subscription tracking for block list sync
  bool _blockListSyncStarted = false;

  // Services for Nostr publishing (injected via sync methods)
  BlockListSigner? _signer;
  NostrClient? _nostrClient;

  // The client each background sync actually subscribed on. Tracked per
  // sync path, not off the shared _nostrClient: the app starts both syncs
  // in one turn (moderation_providers.dart), and neither body awaits, so
  // whichever runs first would otherwise overwrite _nostrClient and hide
  // the client swap from the other.
  NostrClient? _mutualMuteSyncClient;
  NostrClient? _blockListSyncClient;

  /// A synchronous snapshot of the current policy state.
  ContentPolicyState get currentState => _buildCurrentState();

  /// Emits a new [ContentPolicyState] snapshot whenever the policy changes.
  Stream<ContentPolicyState> get stateStream => _stateController.stream;

  /// Emits per-pubkey [BlocklistChange] events the moment the
  /// composition mutates (block, unblock, mute, unmute, externally-applied
  /// changes).
  ///
  /// Subscribers should use this stream when they need to react to a
  /// specific pubkey transitioning into or out of a hide-bucket — e.g.
  /// dropping that author's videos from open feed surfaces. Diffing the
  /// snapshots from [stateStream] would also work but is brittle and
  /// allocation-heavy.
  ///
  /// Broadcast semantics: late subscribers do not receive past emissions;
  /// the canonical truth is [currentState] / the contains-checks.
  Stream<BlocklistChange> get changes => _changesController.stream;

  ContentPolicyState _buildCurrentState() => ContentPolicyState(
    currentUserPubkey: _ourPubkey,
    mutedPubkeys: Set.unmodifiable(_mutedPubkeys),
    blockedPubkeys: Set.unmodifiable({
      ..._internalBlocklist,
      ..._runtimeBlocklist,
    }),
    pubkeysBlockingUs: Set.unmodifiable(_blockedByOthers),
    pubkeysMutingUs: Set.unmodifiable(_mutualMuteBlocklist),
  );

  void _notifyChanged({bool listsChanged = true}) {
    if (listsChanged) _onChanged?.call();
    if (!_stateController.isClosed) {
      _stateController.add(_buildCurrentState());
    }
  }

  /// Emit a granular change on [changes]. Call sites pair this with
  /// [_notifyChanged] so the broad-state listeners and the per-pubkey
  /// listeners stay in sync.
  void _emitChange(BlocklistChange change) {
    if (!_changesController.isClosed) {
      _changesController.add(change);
    }
  }

  void _addInitialBlockedContent() {
    // No hardcoded blocks - moderation should happen at relay level
    // Users can still block individuals via the app UI
  }

  /// Storage key for [base] scoped to the active account.
  ///
  /// Falls back to the legacy un-namespaced key while no account has been
  /// adopted yet (pre-auth or pre-migration installs).
  String _scopedKey(String base) {
    final account = _activeAccountPubkey;
    return account == null ? base : '$base.$account';
  }

  /// Adopts [pubkey] as the session identity, resetting state that
  /// belongs to a different account.
  ///
  /// All in-memory sets are keyed to one identity: `_blockedByOthers` /
  /// `_mutualMuteBlocklist` hold who blocks/mutes *us*, and the persisted
  /// sets are stored per account. Before this existed, the keepAlive
  /// repository carried account A's state into account B after a switch,
  /// filtering the wrong authors and showing false "account not
  /// available" gates (#4969).
  void _adoptIdentity(String pubkey) {
    if (_ourPubkey == pubkey) return;
    final isSwitch = _ourPubkey != null;
    final storedAccountDiffers =
        _activeAccountPubkey != null && _activeAccountPubkey != pubkey;

    if (_activeAccountPubkey != pubkey || isSwitch) {
      _accountStateGeneration++;
    }
    _ourPubkey = pubkey;

    if (isSwitch || storedAccountDiffers) {
      _runtimeBlocklist.clear();
      _mutedPubkeys.clear();
      _provisionalMutedPubkeys.clear();
      _mutualMuteBlocklist.clear();
      _blockedByOthers.clear();
      _latestOwnMuteListEvent = null;
      _newestReplayedOwnMuteList = null;
      _muteListPublishPending = false;
      _pendingUnblocks.clear();
      _pendingBlocks.clear();
      _legacyMigrationTargets = null;
      _syncState = BlocklistSyncState();
      _localUnblockRevisions.clear();
      _syncStateValid = true;
      _recoveredBlockIntents = {};
      _recoveredUnblockIntents = {};
      _legacyMigrationRead = null;
      _pendingUnblockRevisions.clear();
      _pendingBlockRevisions.clear();
      _ownMuteListReconciled = false;
      _latestMuteListEventCreatedAtByAuthor.clear();
      _latestBlockListEventCreatedAtByAuthor.clear();
      // "Who blocks/mutes us" is meaningless for the incoming account.
      _blockAuthorWatch.clear();
      _muteAuthorWatch.clear();
      // Force fresh subscriptions filtered on the new pubkey. On a
      // same-client switch the old subscription's listener is
      // intentionally left in place (no handle is retained to cancel
      // it); its deliveries stay harmless because every handler
      // re-checks the live _ourPubkey at delivery time.
      _mutualMuteSyncStarted = false;
      _blockListSyncStarted = false;
    }

    // Legacy un-namespaced data predates per-account keys and follows
    // the first identity that signed in; the move no-ops for any other
    // account. Must run before _activeAccountPubkey is reassigned.
    unawaited(_migrateLegacyKeys(pubkey));

    unawaited(_dropRetiredSeveredFollowers(pubkey));

    final bindingChanged = _activeAccountPubkey != pubkey;
    if (bindingChanged) _dmHiddenRevision++;
    _activeAccountPubkey = pubkey;
    unawaited(_saveActiveAccountPubkey(pubkey));

    if (isSwitch || storedAccountDiffers) {
      _loadBlockedUsers();
      _loadMutedUsers();
      _loadPendingBlocks();
      _loadPendingUnblocks();
      _loadSyncState();
      _reconcileLoadedPendingIntents();
      _restorePendingBlocks(pubkey);
      Log.info(
        'Adopted new identity; blocklist state reset and reloaded '
        '(${_runtimeBlocklist.length} persisted blocks)',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
    if (bindingChanged) _restoreDmHides(pubkey);
    // A first identity also makes previously unbound DM audience reads ready,
    // even when no mute-list event follows the subscription.
    _notifyChanged(listsChanged: isSwitch || storedAccountDiffers);
  }

  /// Persists which account the per-account sets belong to.
  ///
  /// Failures are logged and swallowed — persistence must never break
  /// the in-memory blocklist, matching the other save methods.
  Future<void> _saveActiveAccountPubkey(String pubkey) async {
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await prefs.setString(_activePubkeyPrefsKey, pubkey);
    } on Object catch (e) {
      Log.error(
        'Failed to persist active blocklist account: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Moves legacy un-namespaced persisted sets to [pubkey]'s scoped keys.
  ///
  /// Runs while no account was ever adopted on this install, or while
  /// [pubkey] is the recorded account — so a move that failed on a
  /// previous launch is retried instead of orphaning the legacy data.
  /// Legacy values merge into the in-memory sets synchronously (a no-op
  /// when construction already hydrated them) and persist via full-set
  /// writes; a legacy key is removed only once its data is confirmed
  /// under the scoped key, so a partial failure never destroys data.
  Future<void> _migrateLegacyKeys(String pubkey) async {
    final prefs = _prefs;
    if (prefs == null) return;
    if (_activeAccountPubkey != null && _activeAccountPubkey != pubkey) {
      return;
    }

    // Decide and merge synchronously so no concurrent write can land
    // between reading a legacy value and folding it into memory.
    final pendingMoves = <String, Set<String>>{};
    final staleBases = <String>[];
    var recovered = false;
    final recoveredHides = <String>{};
    for (final entry in _legacySetsByBase.entries) {
      final base = entry.key;
      final legacy = prefs.getString(base);
      if (legacy == null || legacy.isEmpty) continue;
      final scopedExists = prefs.getString('$base.$pubkey') != null;
      if (scopedExists &&
          (_scopedBasesPresentAtConstruction.contains(base) ||
              _activeAccountPubkey == null)) {
        // A scoped value that predates this adoption is authoritative:
        // merging the stale legacy snapshot could resurrect entries
        // deleted since the original copy. (Before first adoption,
        // saves write the legacy key itself, so a scoped value can
        // only be a leftover from an earlier partially-failed
        // migration — while for the recorded account, one that was
        // absent at construction was written by a save racing this
        // migration and is merged below instead.)
        staleBases.add(base);
        continue;
      }
      try {
        final decoded = (jsonDecode(legacy) as List<dynamic>).cast<String>();
        final target = entry.value;
        final sizeBefore = target.length;
        for (final pubkey in decoded) {
          _addOwnedHide(target, pubkey, recoveredHides);
        }
        recovered = recovered || target.length != sizeBefore;
        pendingMoves[base] = target;
      } on Object catch (e) {
        Log.error(
          'Skipping corrupt legacy blocklist key $base: $e',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }
    final pendingBlocksMigration = _migrateLegacyIntentMap(
      base: _pendingBlocksPrefsKey,
      target: _pendingBlocks,
      revisions: _pendingBlockRevisions,
      pubkey: pubkey,
    );
    final pendingUnblocksMigration = _migrateLegacyIntentMap(
      base: _pendingUnblocksPrefsKey,
      target: _pendingUnblocks,
      revisions: _pendingUnblockRevisions,
      pubkey: pubkey,
    );

    _discardRecoveredLegacyIntents();
    _reconcileLoadedPendingIntents();
    recoveredHides.retainWhere(shouldFilterFromDms);
    _captureDmHides(pubkey, recoveredHides);
    if (recovered) _notifyChanged();
    while (_dmHideWrites.containsKey(pubkey)) {
      if (!await _commitPendingDmHides(pubkey)) return;
    }
    if (_ourPubkey != pubkey) return;

    for (final base in staleBases) {
      try {
        await prefs.remove(base);
      } on Object catch (e) {
        Log.error(
          'Failed to drop stale legacy blocklist key $base: $e',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }

    for (final entry in pendingMoves.entries) {
      // Re-checked before every write: after a mid-flight account
      // switch the live sets belong to the new identity and must not
      // be serialized under [pubkey]'s keys.
      if (_activeAccountPubkey != null && _activeAccountPubkey != pubkey) {
        return;
      }
      try {
        final written = await prefs.setString(
          '${entry.key}.$pubkey',
          jsonEncode(
            entry.key == _mutedUsersPrefsKey
                ? _persistableMutedPubkeys.toList()
                : entry.value.toList(),
          ),
        );
        if (!written) continue;
        await prefs.remove(entry.key);
      } on Object catch (e) {
        Log.error(
          'Failed to migrate legacy blocklist key ${entry.key}: $e',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }

    await pendingBlocksMigration;
    await pendingUnblocksMigration;
    if (_activeAccountPubkey == null || _activeAccountPubkey == pubkey) {
      _discardRecoveredLegacyIntents();
      _reconcileLoadedPendingIntents();
    }
  }

  Future<void> _migrateLegacyIntentMap({
    required String base,
    required Map<String, int> target,
    required Map<String, int> revisions,
    required String pubkey,
  }) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final legacy = prefs.getString(base);
    if (legacy == null || legacy.isEmpty) return;

    final scopedKey = '$base.$pubkey';
    final scoped = prefs.getString(scopedKey);
    if (scoped != null &&
        (_scopedBasesPresentAtConstruction.contains(base) ||
            _activeAccountPubkey == null)) {
      try {
        final decoded = jsonDecode(scoped) as Map<String, dynamic>;
        target.clear();
        revisions.clear();
        for (final entry in decoded.entries) {
          final timestamp = entry.value;
          if (timestamp is int) {
            target[entry.key] = timestamp;
            revisions[entry.key] = ++_intentRevision;
          }
        }
        if (target.isNotEmpty) _muteListPublishPending = true;
        await prefs.remove(base);
        return;
      } on Object catch (e) {
        Log.error(
          'Failed to adopt scoped blocklist key $scopedKey: $e',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }

    try {
      final decoded = jsonDecode(legacy) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final timestamp = entry.value;
        if (timestamp is! int) continue;
        final current = target[entry.key];
        if (current == null || timestamp > current) {
          target[entry.key] = timestamp;
          revisions[entry.key] = ++_intentRevision;
        }
      }
      if (target.isNotEmpty) _muteListPublishPending = true;
      final written = await prefs.setString(
        scopedKey,
        jsonEncode(target),
      );
      if (written) await prefs.remove(base);
    } on Object catch (e) {
      Log.error(
        'Failed to migrate legacy blocklist key $base: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Deletes [pubkey]'s copy of the retired [_retiredSeveredFollowersPrefsKey]
  /// list, and the un-namespaced copy from before per-account keys, whichever
  /// account wrote it.
  ///
  /// Failures are logged and swallowed: nothing consults the value any more,
  /// so a copy left behind changes no behaviour.
  Future<void> _dropRetiredSeveredFollowers(String pubkey) async {
    final prefs = _prefs;
    if (prefs == null) return;
    for (final key in [
      _retiredSeveredFollowersPrefsKey,
      '$_retiredSeveredFollowersPrefsKey.$pubkey',
    ]) {
      try {
        if (prefs.getString(key) == null) continue;
        await prefs.remove(key);
      } on Object catch (e) {
        Log.error(
          'Failed to drop retired blocklist key $key: $e',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }
  }

  /// Load persisted blocked users from SharedPreferences
  void _loadBlockedUsers() {
    final prefs = _prefs;
    if (prefs == null) return;

    final stored = prefs.getString(_scopedKey(_blockedUsersPrefsKey));
    if (stored == null || stored.isEmpty) return;

    try {
      final list = (jsonDecode(stored) as List<dynamic>).cast<String>();
      for (final pubkey in list) {
        _addOwnedHide(_runtimeBlocklist, pubkey);
      }
      Log.info(
        'Loaded ${list.length} blocked users from persistence',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to load persisted blocked users: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Save blocked users to SharedPreferences
  ///
  /// Returns the queued platform write; await it so the block survives an
  /// immediate app kill.
  Future<void> _saveBlockedUsers() =>
      _saveListState(_blockedUsersPrefsKey, _runtimeBlocklist.toList());

  void _loadSyncState() {
    try {
      final encoded = _prefs?.getString(_scopedKey(_syncStatePrefsKey));
      _syncState = encoded == null
          ? BlocklistSyncState()
          : BlocklistSyncState.decode(encoded);
      _syncStateValid = true;
      _recoveredBlockIntents = Map.of(_syncState.accountedBlocks);
      _recoveredUnblockIntents = Map.of(_syncState.accountedUnblocks);
      _applySyncStateRecovery();
    } on Object catch (error) {
      // Unknown/corrupt metadata cannot establish migration ownership or
      // authorize removal/republication of cached protections.
      _syncStateValid = false;
      Log.error(
        'Invalid blocklist sync state; withholding reconciliation',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
        error: error,
      );
    }
  }

  void _applySyncStateRecovery() {
    if (!_syncStateValid) return;
    _legacyMigrationTargets = _syncState.remaining == null
        ? null
        : Set.of(_syncState.remaining!);
    // Exact durable acknowledgments may outlive the separate journal write.
    // Newer edits use the persisted floor and cannot alias an acknowledgment.
    for (final entry in _syncState.accountedBlocks.entries) {
      if (_pendingBlocks[entry.key] == entry.value) {
        _pendingBlocks.remove(entry.key);
        _pendingBlockRevisions.remove(entry.key);
      }
    }
    for (final entry in _syncState.accountedUnblocks.entries) {
      if (_pendingUnblocks[entry.key] == entry.value) {
        _pendingUnblocks.remove(entry.key);
        _pendingUnblockRevisions.remove(entry.key);
      }
      if (!_pendingBlocks.containsKey(entry.key) &&
          !(_syncState.relaySnapshot?.contains(entry.key) ?? false) &&
          entry.value > (_syncState.accountedBlocks[entry.key] ?? -1)) {
        _removeOwnedHide(_runtimeBlocklist, entry.key);
        _removeOwnedHide(_mutedPubkeys, entry.key);
      }
    }
    _muteListPublishPending =
        _pendingBlocks.isNotEmpty || _pendingUnblocks.isNotEmpty;
    for (final entry in _syncState.localDecisions.entries) {
      if (entry.value) {
        if (!_pendingUnblocks.containsKey(entry.key)) {
          _addOwnedHide(_runtimeBlocklist, entry.key);
        }
      } else if (!_pendingBlocks.containsKey(entry.key)) {
        _removeOwnedHide(_runtimeBlocklist, entry.key);
      }
    }
    final snapshot = _syncState.relaySnapshot;
    if (snapshot != null) {
      final desired = snapshot
          .where(
            (key) =>
                !_runtimeBlocklist.contains(key) &&
                !_pendingBlocks.containsKey(key) &&
                !_pendingUnblocks.containsKey(key),
          )
          .toSet();
      for (final pubkey in desired) {
        _addOwnedHide(_mutedPubkeys, pubkey);
      }
      for (final pubkey in _mutedPubkeys.difference(desired)) {
        _removeOwnedHide(_mutedPubkeys, pubkey);
      }
    }
    _provisionalMutedPubkeys.addAll(_syncState.provisionalMutes);
    for (final pubkey in _provisionalMutedPubkeys) {
      if (!_runtimeBlocklist.contains(pubkey) &&
          !_pendingBlocks.containsKey(pubkey) &&
          !_pendingUnblocks.containsKey(pubkey)) {
        _addOwnedHide(_mutedPubkeys, pubkey);
      }
    }
  }

  void _discardRecoveredLegacyIntents() {
    if (!_syncStateValid) return;
    var discarded = false;
    // Legacy-key loading may replay journals already accounted at hydration.
    // Only that durable startup record may discard them during this merge.
    for (final entry in _recoveredBlockIntents.entries) {
      if (_pendingBlocks[entry.key] == entry.value) {
        _pendingBlocks.remove(entry.key);
        _pendingBlockRevisions.remove(entry.key);
        discarded = true;
      }
    }
    for (final entry in _recoveredUnblockIntents.entries) {
      if (_pendingUnblocks[entry.key] == entry.value) {
        _pendingUnblocks.remove(entry.key);
        _pendingUnblockRevisions.remove(entry.key);
        discarded = true;
      }
    }
    if (discarded) {
      _muteListPublishPending =
          _pendingBlocks.isNotEmpty || _pendingUnblocks.isNotEmpty;
    }
    for (final entry in _syncState.localDecisions.entries) {
      if (!entry.value && !_pendingBlocks.containsKey(entry.key)) {
        _removeOwnedHide(_runtimeBlocklist, entry.key);
      }
    }
  }

  Future<bool> _updateSyncState(
    void Function(BlocklistSyncState next) mutate, {
    bool Function()? isCurrent,
  }) {
    final prefs = _prefs;
    final key = _scopedKey(_syncStatePrefsKey);
    final account = _activeAccountPubkey;
    final generation = _accountStateGeneration;
    bool sameAccount() =>
        _activeAccountPubkey == account &&
        _accountStateGeneration == generation;

    // Mutation, snapshot, write and commit share the local persistence queue.
    // A refused delta never enters the base used by the next transaction.
    final write = _listStateWrites.then((_) async {
      if (!sameAccount() || !_syncStateValid || !(isCurrent?.call() ?? true)) {
        return false;
      }
      String? rollback;
      try {
        final next = _syncState.copy();
        mutate(next);
        if (prefs != null) rollback = _syncState.encode();
        final saved =
            prefs == null || await prefs.setString(key, next.encode());
        if (!saved) {
          await _restoreCommittedSyncState(prefs, key, rollback!);
          Log.error(
            'Blocklist sync state write refused; keeping edits pending',
            name: 'ContentBlocklistRepository',
            category: LogCategory.system,
          );
          return false;
        }
        rollback = null;
        if (!sameAccount()) return false;
        _syncState = next;
        return isCurrent?.call() ?? true;
      } on Object catch (error, stackTrace) {
        if (rollback != null) {
          await _restoreCommittedSyncState(prefs!, key, rollback);
        }
        Log.error(
          'Failed to persist blocklist sync state; keeping edits pending',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        return false;
      }
    });
    _listStateWrites = write.then((_) {});
    return write;
  }

  Future<void> _restoreCommittedSyncState(
    SharedPreferences prefs,
    String key,
    String committed,
  ) async {
    // Restore SharedPreferences' optimistic cache before the transaction ends.
    try {
      if (!await prefs.setString(key, committed)) {
        Log.error(
          'Platform refused restoring committed blocklist sync state',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    } on Object catch (error, stackTrace) {
      Log.error(
        'Failed to restore committed blocklist sync state after a write error',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  int _nextIntentTimestamp(String pubkey) => [
    DateTime.now().millisecondsSinceEpoch ~/ 1000,
    (_pendingBlocks[pubkey] ?? 0) + 1,
    (_pendingUnblocks[pubkey] ?? 0) + 1,
    (_syncState.accountedBlocks[pubkey] ?? 0) + 1,
    (_syncState.accountedUnblocks[pubkey] ?? 0) + 1,
  ].reduce(math.max);

  Future<void> _saveListState(String base, Object state) {
    final prefs = _prefs;
    if (prefs == null) return Future<void>.value();

    final key = _scopedKey(base);
    final encoded = jsonEncode(state);
    final write = _listStateWrites.then((_) async {
      try {
        if (!await prefs.setString(key, encoded)) {
          Log.error(
            'Failed to persist blocklist key $base: the platform refused '
            'the write',
            name: 'ContentBlocklistRepository',
            category: LogCategory.system,
          );
        }
      } on Object catch (e, stackTrace) {
        Log.error(
          'Failed to persist blocklist key $base',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
      }
    });
    _listStateWrites = write;
    return write;
  }

  /// Load blocks whose kind 10000 publish was never confirmed (#10812).
  void _loadPendingBlocks() {
    final prefs = _prefs;
    if (prefs == null) return;

    final stored = prefs.getString(_scopedKey(_pendingBlocksPrefsKey));
    if (stored == null || stored.isEmpty) return;

    try {
      final decoded = jsonDecode(stored) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final blockedAt = entry.value;
        if (blockedAt is int) {
          _pendingBlocks[entry.key] = blockedAt;
          _pendingBlockRevisions[entry.key] = ++_intentRevision;
        }
      }
      if (_pendingBlocks.isNotEmpty) _muteListPublishPending = true;
    } on Object catch (e) {
      Log.error(
        'Failed to load pending blocks: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _savePendingBlocks() =>
      _saveListState(_pendingBlocksPrefsKey, _pendingBlocks);

  /// Load unblocks whose kind 10000 publish was never confirmed (#8263).
  void _loadPendingUnblocks() {
    final prefs = _prefs;
    if (prefs == null) return;

    final stored = prefs.getString(_scopedKey(_pendingUnblocksPrefsKey));
    if (stored == null || stored.isEmpty) return;

    try {
      final decoded = jsonDecode(stored) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final unblockedAt = entry.value;
        if (unblockedAt is int) {
          _pendingUnblocks[entry.key] = unblockedAt;
          _pendingUnblockRevisions[entry.key] = ++_intentRevision;
        }
      }
      if (_pendingUnblocks.isNotEmpty) _muteListPublishPending = true;
    } on Object catch (e) {
      Log.error(
        'Failed to load pending unblocks: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Applies the journal over the cache after a partially persisted edit.
  void _reconcileLoadedPendingIntents() {
    var pendingBlocksChanged = false;
    var pendingUnblocksChanged = false;
    var blocksChanged = false;
    var mutesChanged = false;
    for (final pubkey in _pendingUnblocks.keys.toList()) {
      final blockedAt = _pendingBlocks[pubkey];
      if (blockedAt != null && blockedAt >= _pendingUnblocks[pubkey]!) {
        _pendingUnblocks.remove(pubkey);
        _pendingUnblockRevisions.remove(pubkey);
        pendingUnblocksChanged = true;
      } else {
        pendingBlocksChanged =
            _pendingBlocks.remove(pubkey) != null || pendingBlocksChanged;
        _pendingBlockRevisions.remove(pubkey);
        blocksChanged =
            _removeOwnedHide(_runtimeBlocklist, pubkey) || blocksChanged;
        mutesChanged = _removeOwnedHide(_mutedPubkeys, pubkey) || mutesChanged;
      }
    }
    final newlyHidden = <String>{};
    for (final pubkey in _pendingBlocks.keys) {
      blocksChanged =
          _addOwnedHide(_runtimeBlocklist, pubkey, newlyHidden) ||
          blocksChanged;
    }
    _captureDmHides(_activeAccountPubkey, newlyHidden);

    if (pendingBlocksChanged) unawaited(_savePendingBlocks());
    if (pendingUnblocksChanged) unawaited(_savePendingUnblocks());
    if (blocksChanged) unawaited(_saveBlockedUsers());
    if (mutesChanged) unawaited(_saveMutedUsers());
  }

  Future<void> _savePendingUnblocks() =>
      _saveListState(_pendingUnblocksPrefsKey, _pendingUnblocks);

  /// Load persisted muted authors from SharedPreferences.
  ///
  /// This is the hydration cache that covers the window between app start
  /// and relay delivery of our own kind 10000 event.
  void _loadMutedUsers() {
    final prefs = _prefs;
    if (prefs == null) return;

    final stored = prefs.getString(_scopedKey(_mutedUsersPrefsKey));
    if (stored == null || stored.isEmpty) return;

    try {
      final list = (jsonDecode(stored) as List<dynamic>).cast<String>();
      for (final pubkey in list) {
        _addOwnedHide(_mutedPubkeys, pubkey);
      }
      Log.info(
        'Loaded ${list.length} muted authors from persistence',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to load persisted muted authors: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Save muted authors to SharedPreferences
  ///
  /// Returns the queued platform write; await it so the data survives an
  /// immediate app kill.
  Future<void> _saveMutedUsers() =>
      _saveListState(_mutedUsersPrefsKey, _persistableMutedPubkeys.toList());

  // This legacy cache carries no provenance of its own. Persisting a
  // provisional addition here could promote it after its canonical write
  // was refused, so every cache writer must use the confirmed projection.
  Set<String> get _persistableMutedPubkeys =>
      _mutedPubkeys.difference(_provisionalMutedPubkeys);

  /// Returns `true` when [candidate] supersedes [current] under NIP-01
  /// replaceable event ordering: higher `created_at` wins; on equal
  /// `created_at`, lexicographically lowest `id` wins; duplicate `id` does
  /// not replace.
  static bool _isNewerReplaceableEvent(Event candidate, Event? current) {
    if (current == null) return true;
    if (candidate.createdAt != current.createdAt) {
      return candidate.createdAt > current.createdAt;
    }
    if (candidate.id == current.id) return false;
    if (candidate.id.isEmpty || current.id.isEmpty) return true;
    return candidate.id.compareTo(current.id) < 0;
  }

  bool _hasNewerReplayedOwnMuteListThan(Event? event) {
    final replayed = _newestReplayedOwnMuteList;
    return replayed != null && _isNewerReplaceableEvent(replayed, event);
  }

  static Set<String> _extractPubkeyTags(Event event, String ownerPubkey) {
    final result = <String>{};
    for (final tag in event.tags) {
      if (tag.isNotEmpty &&
          tag[0] == 'p' &&
          tag.length >= 2 &&
          tag[1] != ownerPubkey) {
        result.add(tag[1]);
      }
    }
    return result;
  }

  /// Serializes read–merge–publish and explicit refresh work so concurrent
  /// edits and retries cannot interleave across relay awaits.
  Future<T> _enqueueSyncWork<T>(Future<T> Function() work) {
    final next = _publishQueue.then((_) => work());
    // The caller receives the failure; the queue must not, or every later
    // refresh and publish would complete with it without running.
    _publishQueue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Publish our mute list to Nostr as a NIP-51 kind 10000 event.
  ///
  /// Blocking a user adds them to the user's standard Nostr mute list so
  /// the block interoperates with other clients (Amethyst, Damus, etc.)
  /// and the Divine backend, all of which key off kind 10000 (#4037).
  ///
  /// Kind 10000 is replaceable, so the event must carry the *entire* list.
  /// We apply pending local edits to the latest own kind 10000 event,
  /// preserving its other public NIP-51 tags and encrypted private content.
  ///
  /// Returns `true` when the event was accepted by at least one relay.
  Future<bool> _publishMuteListToNostr() async {
    // Keep every unsuccessful attempt retryable. This is set before the
    // dependency guards too, because block/unblock actions can race startup.
    _muteListPublishPending = true;
    final owner = _ourPubkey;
    final signer = _signer;
    final nostrClient = _nostrClient;

    if (signer == null || nostrClient == null || owner == null) {
      Log.debug(
        'Cannot publish mute list - Nostr services not yet injected',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return false;
    }

    return _enqueueSyncWork<bool>(
      () => _publishMuteListToNostrLocked(
        owner: owner,
        signer: signer,
        nostrClient: nostrClient,
      ),
    );
  }

  Future<bool> _publishMuteListToNostrLocked({
    required String owner,
    required BlockListSigner signer,
    required NostrClient nostrClient,
    bool alreadyRefreshed = false,
  }) async {
    if (!_isStillActiveAccount(owner) ||
        !identical(_signer, signer) ||
        !identical(_nostrClient, nostrClient)) {
      return false;
    }

    if (!signer.isAuthenticated) {
      Log.warning(
        'Cannot publish mute list - user not authenticated',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return false;
    }

    try {
      if (!alreadyRefreshed) {
        final settled = await _refreshLatestOwnMuteList(
          nostrClient,
          ownerPubkey: owner,
        );
        if (!_isStillActiveAccount(owner) ||
            !identical(_nostrClient, nostrClient) ||
            !identical(_signer, signer)) {
          return false;
        }
        if (!settled) {
          // Kind 10000 is replaceable: publishing now would replace a list we
          // could not read. Everything only the unread event holds would go
          // with it -- the encrypted private section, every t/word/e mute, and
          // any p mute authored on another client (#6750). The block is already
          // persisted locally, so withholding costs propagation, not safety.
          Log.warning(
            'Withholding mute list publish - could not confirm the current '
            'kind 10000. Blocks stay local until a read succeeds.',
            name: 'ContentBlocklistRepository',
            category: LogCategory.system,
          );
          return false;
        }
      }
      while (_dmHideWrites.containsKey(owner)) {
        if (!await _commitPendingDmHides(owner)) return false;
      }
      if (owner != _activeAccountPubkey) return false;

      // Snapshot the exact pending revisions included in this publish so an
      // acknowledgement only retires the edits it actually carried.
      final capturedPendingBlocks = Set<String>.of(_pendingBlocks.keys);
      final capturedBlockRevisions = Map<String, int>.of(
        _pendingBlockRevisions,
      );
      final capturedPendingUnblocks = Set<String>.of(_pendingUnblocks.keys);
      final capturedUnblockRevisions = Map<String, int>.of(
        _pendingUnblockRevisions,
      );

      final source = _latestOwnMuteListEvent;
      final publishShape = _buildMuteListPublishShape();
      final defaultCreatedAt = NostrTimestamp.now(
        driftTolerance: NostrTimestamp.getDriftToleranceForKind(10000),
      );
      final latestCreatedAt = _latestOwnMuteListEvent?.createdAt;
      final replacementCreatedAt =
          latestCreatedAt != null && latestCreatedAt >= defaultCreatedAt
          ? latestCreatedAt + 1
          : null;
      if (replacementCreatedAt != null &&
          !NostrTimestamp.isValid(replacementCreatedAt)) {
        Log.warning(
          'Withholding mute list publish - latest own kind 10000 timestamp '
          'is outside the accepted clock window '
          '(latestCreatedAt=$latestCreatedAt, '
          'defaultCreatedAt=$defaultCreatedAt)',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return false;
      }

      final event = replacementCreatedAt == null
          ? await signer.createAndSignEvent(
              kind: 10000,
              content: publishShape.content,
              tags: publishShape.tags,
            )
          : await signer.createAndSignEvent(
              kind: 10000,
              content: publishShape.content,
              tags: publishShape.tags,
              createdAt: replacementCreatedAt,
            );

      if (event == null || event.pubkey != owner) {
        Log.warning(
          'Withholding mute list publish - the signer returned no event '
          'for this account',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return false;
      }
      if (_hasNewerReplayedOwnMuteListThan(source) ||
          !identical(source, _latestOwnMuteListEvent)) {
        Log.info(
          'Withholding mute list publish ${event.id} - a newer own list '
          'arrived while signing; local edits stay pending',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return false;
      }
      if (!_isStillActiveAccount(owner) ||
          !identical(_signer, signer) ||
          !identical(_nostrClient, nostrClient)) {
        return false;
      }

      final outcome = await nostrClient.publishEventAwaitOk(event);
      if (!_isStillActiveAccount(owner) ||
          !identical(_signer, signer) ||
          !identical(_nostrClient, nostrClient)) {
        return false;
      }

      final latest = _latestOwnMuteListEvent;
      final stillLatest =
          latest?.id == event.id || _isNewerReplaceableEvent(event, latest);
      if (outcome.acceptedByAny && stillLatest) {
        final publishedPubkeys = _extractPubkeyTags(event, owner);
        final migrationRecorded = await _confirmLegacyMigration(
          owner,
          publishedPubkeys,
          capturedUnblockRevisions,
          capturedBlockRevisions,
        );
        if (!migrationRecorded ||
            !_isStillActiveAccount(owner) ||
            !identical(_nostrClient, nostrClient) ||
            !identical(_signer, signer) ||
            _hasNewerReplayedOwnMuteListThan(event)) {
          return false;
        }
        var pendingBlocksChanged = false;
        for (final pubkey in capturedPendingBlocks) {
          if (_pendingBlockRevisions[pubkey] ==
                  capturedBlockRevisions[pubkey] &&
              publishedPubkeys.contains(pubkey)) {
            if (_pendingBlocks.remove(pubkey) != null) {
              pendingBlocksChanged = true;
            }
            _pendingBlockRevisions.remove(pubkey);
          }
        }
        var pendingUnblocksChanged = false;
        for (final pubkey in capturedPendingUnblocks) {
          if (_pendingUnblockRevisions[pubkey] ==
                  capturedUnblockRevisions[pubkey] &&
              !publishedPubkeys.contains(pubkey)) {
            if (_pendingUnblocks.remove(pubkey) != null) {
              pendingUnblocksChanged = true;
            }
            _pendingUnblockRevisions.remove(pubkey);
          }
        }
        final saveBlocks = pendingBlocksChanged ? _savePendingBlocks() : null;
        final saveUnblocks = pendingUnblocksChanged
            ? _savePendingUnblocks()
            : null;
        // Apply the acknowledged snapshot before yielding to persistence.
        // The captured revisions above are the only intents it can confirm.
        _muteListPublishPending =
            _pendingBlocks.isNotEmpty || _pendingUnblocks.isNotEmpty;
        _applyOwnMuteListEvent(
          event,
          pruneLocalBlocks: false,
        );
        await saveBlocks;
        await saveUnblocks;
        while (_dmHideWrites.containsKey(owner)) {
          if (!await _commitPendingDmHides(owner)) return false;
        }
        if (!_isStillActiveAccount(owner)) return false;
        await _forgetPendingBlocks(
          owner,
          capturedPendingBlocks.where(
            (key) => !_pendingBlocks.containsKey(key),
          ),
        );
        if (!_isStillActiveAccount(owner)) return false;
        Log.info(
          'Published mute list to Nostr with '
          '${_runtimeBlocklist.length + _mutedPubkeys.length} pubkey entries',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return true;
      }

      if (outcome.acceptedByAny) {
        Log.info(
          'Mute list ${event.id} was accepted, but a newer own list '
          'superseded it; local edits stay pending',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return false;
      }

      Log.warning(
        'Failed to publish mute list ${event.id}: ${outcome.summary}',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return false;
    } on Object catch (e, stackTrace) {
      Log.error(
        'Error publishing mute list to Nostr',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Re-read our own latest kind 10000, and report whether the answer was
  /// conclusive.
  ///
  /// Every configured relay must answer before pruning or publishing. The
  /// current-version reader retries missing relays over fresh connections,
  /// verifies signatures and applies the NIP-01 replaceable-event ordering.
  /// A failed read keeps local protection and explicit edits pending; an
  /// absent list still permits the first block to publish.
  Future<bool> _refreshLatestOwnMuteList(
    NostrClient nostrClient, {
    required String ownerPubkey,
  }) async {
    final ourPubkey = ownerPubkey;
    if (!await _ensureLegacyMigrationOwnership(nostrClient, ourPubkey)) {
      return false;
    }
    final readBlockRevisions = Map<String, int>.of(_pendingBlockRevisions);
    final readUnblockRevisions = Map<String, int>.of(_pendingUnblockRevisions);

    final result = await nostrClient.readCurrentVersion(
      kind: 10000,
      pubkey: ourPubkey,
    );
    if (result is CurrentVersionFailed ||
        !_isStillActiveAccount(ourPubkey) ||
        !identical(_nostrClient, nostrClient)) {
      return false;
    }

    var newest = _latestOwnMuteListEvent;
    if (result case CurrentVersionFound(:final event)) {
      if (_isNewerReplaceableEvent(event, newest)) {
        newest = event;
      }
    }

    // A relay can finish this one-shot read, then deliver a newer version
    // on its live subscription while another relay is still settling.
    if (_hasNewerReplayedOwnMuteListThan(newest)) {
      Log.warning(
        'Own mute list read is older than a version a relay replayed; '
        'treating it as unconfirmed until a read reaches that version',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return false;
    }

    if (newest == null) {
      if (!await _confirmLegacyMigration(
        ourPubkey,
        const {},
        readUnblockRevisions,
        readBlockRevisions,
        preserveConfirmedSnapshot: true,
      )) {
        return false;
      }
      if (!_isStillActiveAccount(ourPubkey) ||
          !identical(_nostrClient, nostrClient) ||
          _hasNewerReplayedOwnMuteListThan(null)) {
        return false;
      }
      // An exhaustive absence removes only provisional additions. Cached
      // confirmed blocks and imported mutes remain the no-list publish base.
      final removed = _provisionalMutedPubkeys.intersection(_mutedPubkeys);
      _provisionalMutedPubkeys.clear();
      if (removed.isNotEmpty) {
        for (final pubkey in removed) {
          _removeOwnedHide(_mutedPubkeys, pubkey);
        }
        unawaited(_persistOwnMutes(ourPubkey));
        for (final pubkey in removed) {
          _emitChange(
            BlocklistChange(pubkey: pubkey, op: BlocklistOp.unmutedByUs),
          );
        }
        _notifyChanged();
      }
      return true;
    }
    if (newest != _latestOwnMuteListEvent) {
      if (!await _confirmLegacyMigration(
        ourPubkey,
        _extractPubkeyTags(newest, ourPubkey),
        readUnblockRevisions,
        readBlockRevisions,
      )) {
        return false;
      }
      if (!_isStillActiveAccount(ourPubkey) ||
          !identical(_nostrClient, nostrClient) ||
          _hasNewerReplayedOwnMuteListThan(newest)) {
        return false;
      }
      _applyOwnMuteListEvent(
        newest,
        confirmedBlockRevisions: readBlockRevisions,
        confirmedUnblockRevisions: readUnblockRevisions,
      );
    }

    return true;
  }

  Future<bool> _ensureLegacyMigrationOwnership(
    NostrClient nostrClient,
    String owner,
  ) async {
    if (!_syncStateValid) return false;
    final prefs = _prefs;
    if (prefs == null ||
        (prefs.getBool('$_blockListMigratedPrefsKeyBase.$owner') ?? false)) {
      return true;
    }
    if (_legacyMigrationTargets == null) {
      // A restart retains the intents but loses their source. Reconstruct
      // ownership before a normal refresh/ACK can retire those intents.
      final result = await _readLegacyCurrentVersion(nostrClient, owner);
      if (result is CurrentVersionFailed ||
          !_isStillActiveAccount(owner) ||
          !identical(_nostrClient, nostrClient)) {
        return false;
      }
    }
    if (_legacyMigrationTargets == null) return false;
    if (_syncState.remaining != null || _legacyMigrationTargets!.isNotEmpty) {
      final targets = Set.of(_legacyMigrationTargets!);
      if (!await _updateSyncState(
        (next) => next.remaining ??= targets,
        isCurrent: () =>
            _isStillActiveAccount(owner) &&
            identical(_nostrClient, nostrClient),
      )) {
        return false;
      }
    }
    return _isStillActiveAccount(owner) && identical(_nostrClient, nostrClient);
  }

  Set<String> _currentUnblockIntents(Map<String, int> revisions) => {
    for (final entry in revisions.entries)
      if (_pendingUnblockRevisions[entry.key] == entry.value) entry.key,
  };

  Future<bool> _confirmLegacyMigration(
    String owner,
    Set<String> published,
    Map<String, int> unblockRevisions,
    Map<String, int> blockRevisions, {
    bool preserveConfirmedSnapshot = false,
  }) async {
    if (!_syncStateValid) return false;
    final client = _nostrClient;
    final signer = _signer;
    final prefs = _prefs;
    final targets = _legacyMigrationTargets;
    if (prefs != null &&
        !(prefs.getBool('$_blockListMigratedPrefsKeyBase.$owner') ?? false) &&
        targets == null) {
      return false;
    }
    bool isCurrent() =>
        _isStillActiveAccount(owner) &&
        identical(client, _nostrClient) &&
        identical(signer, _signer);
    if (!await _updateSyncState((next) {
      final unblocked = _currentUnblockIntents(unblockRevisions);
      // Record provenance before cache pruning or retiring any journal entry.
      // A local-only hold stays local even if a later relay list also names it.
      // Absence is not an empty replacement. Retain the confirmed base for
      // recovery, but never restore a hide removed by a current local edit.
      // [published] stays empty so absence cannot acknowledge block intents.
      next.relaySnapshot = preserveConfirmedSnapshot
          ? ({
              ...?next.relaySnapshot,
              ..._persistableMutedPubkeys,
            }..removeAll(_pendingUnblocks.keys))
          : Set.of(published);
      next.provisionalMutes.clear();
      next.relayEstablished
        ..addAll(published)
        ..addAll(_persistableMutedPubkeys);
      for (final key in _runtimeBlocklist) {
        if (!published.contains(key) &&
            !_pendingBlocks.containsKey(key) &&
            !_pendingUnblocks.containsKey(key) &&
            !(targets?.contains(key) ?? false) &&
            !next.relayEstablished.contains(key)) {
          next.localDecisions.putIfAbsent(key, () => true);
        }
      }
      if (targets != null) {
        final remaining = Set<String>.of(targets)
          ..removeWhere(
            (key) => published.contains(key) || unblocked.contains(key),
          );
        // Once discovered, the remaining cohort only shrinks across restarts.
        if (next.remaining != null || targets.isNotEmpty) {
          next.remaining = remaining;
        }
      }
      for (final key in published) {
        final timestamp = _pendingBlocks[key];
        if (timestamp != null &&
            _pendingBlockRevisions[key] == blockRevisions[key] &&
            blockRevisions.containsKey(key)) {
          next.accountedBlocks[key] = timestamp;
          next.localDecisions.remove(key);
        }
      }
      for (final key in unblocked.difference(published)) {
        final timestamp = _pendingUnblocks[key];
        if (timestamp != null) {
          next.accountedUnblocks[key] = timestamp;
          next.localDecisions[key] = false;
        }
      }
    }, isCurrent: isCurrent)) {
      return false;
    }
    if (!isCurrent()) return false;
    final remaining = _syncState.remaining;
    if (remaining != null) _legacyMigrationTargets = Set.of(remaining);
    if (_syncState.remaining?.isEmpty ?? false) {
      try {
        if (prefs != null &&
            !(prefs.getBool('$_blockListMigratedPrefsKeyBase.$owner') ??
                false) &&
            !await prefs.setBool(
              '$_blockListMigratedPrefsKeyBase.$owner',
              true,
            )) {
          return false;
        }
      } on Object {
        return false;
      }
    }
    return true;
  }

  /// Refreshes this account's own kind-10000 mute list from relays, applies
  /// any remote additions or unblocks, and flushes pending local edits.
  ///
  /// Returns `true` when the relay read settled conclusively.
  Future<bool> refreshOwnMuteList() async {
    final owner = _ourPubkey;
    final nostrClient = _nostrClient;
    if (owner == null || nostrClient == null) return false;

    return _enqueueSyncWork<bool>(() async {
      if (!_isStillActiveAccount(owner) ||
          !identical(_nostrClient, nostrClient)) {
        return false;
      }
      try {
        final settled = await _refreshLatestOwnMuteList(
          nostrClient,
          ownerPubkey: owner,
        );
        if (!_isStillActiveAccount(owner) ||
            !identical(_nostrClient, nostrClient)) {
          return false;
        }
        final signer = _signer;
        if (settled &&
            signer != null &&
            (_muteListPublishPending ||
                _pendingBlocks.isNotEmpty ||
                _pendingUnblocks.isNotEmpty)) {
          await _publishMuteListToNostrLocked(
            owner: owner,
            signer: signer,
            nostrClient: nostrClient,
            alreadyRefreshed: true,
          );
        }
        return settled;
      } on Object catch (e, stackTrace) {
        Log.warning(
          'Failed to refresh own mute list',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        return false;
      }
    });
  }

  /// Publishes the mute list when a local edit is still pending.
  ///
  /// A no-op when nothing is pending. Returns whether a publish reached a
  /// relay.
  Future<bool> retryPendingMuteListPublish() async {
    if (!_muteListPublishPending &&
        _pendingBlocks.isEmpty &&
        _pendingUnblocks.isEmpty) {
      return false;
    }
    return _publishMuteListToNostr();
  }

  _MuteListPublishShape _buildMuteListPublishShape() {
    final source = _latestOwnMuteListEvent;
    final tags = <List<String>>[];
    final includedPubkeys = <String>{};
    if (source != null) {
      for (final tag in source.tags) {
        if (tag.isEmpty || tag[0] != 'p') {
          tags.add(List<String>.of(tag));
          continue;
        }

        if (tag.length < 2) continue;
        final pubkey = tag[1];
        if (pubkey != _ourPubkey &&
            !_pendingUnblocks.containsKey(pubkey) &&
            includedPubkeys.add(pubkey)) {
          tags.add(List<String>.of(tag));
        }
      }
    }

    // An absent relay list is not an unblock. Preserve confirmed cached
    // blocks and imported mutes, excluding upgrade holds and provisional
    // additions that never established a publishable relay base.
    if (source == null) {
      for (final pubkey in {
        ..._persistableMutedPubkeys,
        for (final key in _runtimeBlocklist)
          if (_syncState.relayEstablished.contains(key) &&
              _syncState.localDecisions[key] != true)
            key,
      }) {
        if (!_pendingUnblocks.containsKey(pubkey) &&
            includedPubkeys.add(pubkey)) {
          tags.add(['p', pubkey]);
        }
      }
    }
    for (final pubkey in _pendingBlocks.keys) {
      if (!_pendingUnblocks.containsKey(pubkey) &&
          includedPubkeys.add(pubkey)) {
        tags.add(['p', pubkey]);
      }
    }

    return _MuteListPublishShape(tags: tags, content: source?.content ?? '');
  }

  bool _latestOwnMuteListCarries(String pubkey) {
    final source = _latestOwnMuteListEvent;
    // A self `p` tag is malformed and is filtered out of the mute set in
    // [_applyOwnMuteListEvent], so it must not make us look muted here
    // either -- an intent keyed on our own pubkey could never be satisfied
    // and would re-arm the publish on every launch (#2192).
    if (source == null || pubkey == _ourPubkey) return false;
    return source.tags.any(
      (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == pubkey,
    );
  }

  /// Whether [pubkey] is still the session identity.
  ///
  /// The startup migration and retirement run fire-and-forget across several
  /// awaits while mutating instance state and publishing through `_signer`.
  /// An account switch mid-sequence would otherwise splice one account's
  /// blocks into the next account's mute list, or erase the incoming
  /// account's legacy list before it has been migrated.
  bool _isStillActiveAccount(String pubkey) => _ourPubkey == pubkey;

  /// Read the pubkeys on our own legacy kind 30000 (d=block) list.
  ///
  /// Only an exhaustive, signature-checked answer for the exact `d=block`
  /// address supplies entries. A failed or absent read returns `null`; an
  /// existing empty list returns an empty set so retirement can finish.
  Future<Set<String>?> _readOwnLegacyBlockPubkeys(
    NostrClient nostrClient,
    String ourPubkey,
  ) async {
    final result = await _readLegacyCurrentVersion(nostrClient, ourPubkey);
    return switch (result) {
      CurrentVersionFound(:final event) => _extractPubkeyTags(event, ourPubkey),
      CurrentVersionAbsent() || CurrentVersionFailed() => null,
    };
  }

  Future<CurrentVersionRead> _readLegacyCurrentVersion(
    NostrClient nostrClient,
    String owner,
  ) {
    // This shared discovery only reads, so sync-queue callers can await it
    // without waiting on the migration's later queued publish.
    final existing = _legacyMigrationRead;
    if (existing?.owner == owner && identical(existing?.client, nostrClient)) {
      return existing!.result;
    }
    final result = _discoverLegacyMigrationTargets(nostrClient, owner);
    _legacyMigrationRead = (owner: owner, client: nostrClient, result: result);
    void retryLater() {
      if (identical(_legacyMigrationRead?.result, result)) {
        _legacyMigrationRead = null;
      }
    }

    unawaited(
      result.then<void>((value) {
        if (value is CurrentVersionFailed) retryLater();
      }, onError: (Object error, StackTrace stackTrace) => retryLater()),
    );
    return result;
  }

  Future<CurrentVersionRead> _discoverLegacyMigrationTargets(
    NostrClient nostrClient,
    String owner,
  ) async {
    final result = await nostrClient.readCurrentVersion(
      kind: 30000,
      pubkey: owner,
      dTag: 'block',
    );
    final targets = switch (result) {
      CurrentVersionFound(:final event) => _extractPubkeyTags(event, owner),
      CurrentVersionAbsent() => <String>{},
      CurrentVersionFailed() => null,
    };
    if (targets != null &&
        _isStillActiveAccount(owner) &&
        identical(_nostrClient, nostrClient)) {
      _legacyMigrationTargets ??= targets;
    }
    return result;
  }

  /// Retire this account's legacy kind 30000 (d=block) list (#5462).
  ///
  /// Blocks are authored on the standard kind 10000 mute list only. Leaving
  /// the legacy list populated but frozen would be worse than removing it:
  /// clients that still read it (divine-web, pre-1.0.16 Divine) would keep
  /// enforcing a block this app can no longer lift. So the list is replaced
  /// once with an empty one and never written again.
  ///
  /// The empty replacement is published rather than an NIP-09 deletion:
  /// tombstoning a replaceable event by id resurrects the version before it.
  ///
  /// Nothing is erased before it reaches the mute list. The gate is the
  /// migration's own per-account flag, set by an accepted replacement or an
  /// exhaustive read confirming the migration's entries. In-memory membership
  /// alone is not evidence that the entries ever left the device.
  ///
  /// A legacy pubkey missing from the runtime blocklist is likewise *not*
  /// treated as a straggler to carry back over. After a confirmed migration
  /// it means the user deliberately unblocked them, and re-publishing it
  /// would resurrect a lifted block — the exact failure #7027 describes.
  ///
  /// The retired flag is set once a relay accepts the empty replacement, or
  /// immediately when the legacy list is already empty and there is nothing
  /// to replace. Any failure retries on the next launch.
  Future<void> _retireLegacyBlockList(
    NostrClient nostrClient,
    BlockListSigner signer,
    String ourPubkey,
  ) async {
    final prefs = _prefs;
    if (prefs == null) return;
    bool isCurrent() =>
        _isStillActiveAccount(ourPubkey) &&
        identical(_nostrClient, nostrClient) &&
        identical(_signer, signer);
    final retiredKey = '$_blockListRetiredPrefsKeyBase.$ourPubkey';
    if (prefs.getBool(retiredKey) ?? false) return;
    if (!signer.isAuthenticated) return;

    await _migrateLegacyBlockListToMuteList(nostrClient, signer, ourPubkey);
    if (!isCurrent()) return;

    try {
      final legacyBlocks = await _readOwnLegacyBlockPubkeys(
        nostrClient,
        ourPubkey,
      );
      if (!isCurrent()) return;

      // No legacy list was seen. Either this account never had one or the
      // relays did not answer; both mean there is nothing to replace, and
      // publishing an empty list anyway would author the very kind this
      // change retires.
      if (legacyBlocks == null) return;
      if (legacyBlocks.isEmpty) {
        await prefs.setBool(retiredKey, true);
        return;
      }

      // The list still carries entries, so erasing it is only safe once the
      // migration has been confirmed accepted by a relay.
      if (!(prefs.getBool('$_blockListMigratedPrefsKeyBase.$ourPubkey') ??
          false)) {
        Log.warning(
          'Legacy block-list retirement deferred: migration onto the mute '
          'list is not yet confirmed',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return;
      }

      final event = await signer.createAndSignEvent(
        kind: 30000,
        content: '',
        tags: const [
          ['d', 'block'],
        ],
      );
      if (event == null || event.pubkey != ourPubkey) return;
      if (!isCurrent()) return;

      final sentEvent = await nostrClient.publishEvent(event);
      if (sentEvent is! PublishSuccess) {
        Log.warning(
          'Failed to publish the empty legacy block list; retrying next '
          'launch',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return;
      }

      await prefs.setBool(retiredKey, true);

      Log.info(
        'Retired the legacy kind 30000 block list',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to retire the legacy block list: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Check if a public key is blocked
  bool isBlocked(String pubkey) {
    // Check both internal and runtime blocklists
    return _internalBlocklist.contains(pubkey) ||
        _runtimeBlocklist.contains(pubkey);
  }

  /// Whether this account can stop hiding [pubkey] through its own list.
  ///
  /// Unlike [isBlocked], this includes mutes imported from another Nostr
  /// client. Internal moderation blocks remain intentionally non-removable.
  bool canUnblock(String pubkey) =>
      _runtimeBlocklist.contains(pubkey) || _mutedPubkeys.contains(pubkey);

  /// The buckets recording a hide **this account chose**: the operator list,
  /// our own blocks, and the mutes we authored on our own kind 10000 list
  /// (possibly from another client).
  ///
  /// DM surfaces filter on these alone. A direct message already received is
  /// the viewer's own copy, and a third party must not be able to remove it
  /// by publishing a list — see [_hideBuckets] and #7345.
  late final List<Set<String>> _viewerHideBuckets = [
    _internalBlocklist,
    _runtimeBlocklist,
    _mutedPubkeys,
  ];

  /// The buckets whose union is hidden from feeds, held as live references
  /// to the underlying sets. Every instance is stable for the repository's
  /// lifetime — the `const` internal list plus four `final` sets that are
  /// only ever mutated in place — so both [feedHiddenPubkeys] and
  /// [shouldFilterFromFeeds] derive from this one list and cannot drift.
  ///
  /// This is a strict superset of [_viewerHideBuckets]: it adds the two
  /// buckets fed by *other people's* lists, which suppress our content in
  /// feeds but must never reach a DM surface. A new bucket is added in
  /// exactly one place — [_viewerHideBuckets] when the viewer chose the hide
  /// and it should apply everywhere, here when it is feeds-only.
  late final List<Set<String>> _hideBuckets = [
    ..._viewerHideBuckets,
    _mutualMuteBlocklist,
    _blockedByOthers,
  ];

  /// The union of every pubkey hidden from feeds:
  /// - Users we blocked (internal + runtime blocklist)
  /// - Users we muted via our own kind 10000 mute list
  /// - Users who mutually muted us (kind 10000)
  /// - Users who blocked us (kind 30000, d=block) — hides our content
  ///   from their feeds and their content from ours
  ///
  /// This is the canonical feed-hide set. Feed surfaces that need the
  /// materialized set read this rather than re-deriving the union by hand,
  /// so they stay in lockstep with [shouldFilterFromFeeds]. DM surfaces read
  /// [dmHiddenPubkeys] instead.
  Set<String> get feedHiddenPubkeys => {
    for (final bucket in _hideBuckets) ...bucket,
  };

  /// Whether [pubkey] is in [feedHiddenPubkeys] and so should be filtered
  /// from feeds.
  ///
  /// Implemented as a short-circuiting, allocation-free membership scan
  /// rather than `feedHiddenPubkeys.contains(...)` because this is a hot
  /// path — called per item across ~15 feed surfaces — and materializing
  /// the union on every call would be wasteful.
  bool shouldFilterFromFeeds(String pubkey) {
    for (var i = 0; i < _hideBuckets.length; i++) {
      if (_hideBuckets[i].contains(pubkey)) return true;
    }
    return false;
  }

  /// The union of every pubkey hidden from **DM surfaces**:
  /// - Users we blocked (internal + runtime blocklist)
  /// - Users we muted on our own kind 10000 mute list
  ///
  /// Deliberately excludes the two buckets fed by other people's lists
  /// (`_mutualMuteBlocklist`, `_blockedByOthers`). Publishing a kind 10000
  /// mute or a kind 30000 `d=block` naming the viewer used to remove the
  /// viewer's own copy of a thread from every DM surface at once, including
  /// messages already received and stored on the device (#7345).
  ///
  /// Counterpart to [feedHiddenPubkeys]; both derive from [_hideBuckets] /
  /// [_viewerHideBuckets] so the DM set stays a strict subset of the feed set.
  Set<String> get dmHiddenPubkeys => {
    for (final bucket in _viewerHideBuckets) ...bucket,
  };

  /// Advances synchronously when DM visibility or its bound account changes.
  /// Compare a captured revision on this instance to detect a hide followed
  /// by an unhide even when the final set matches the original.
  int get dmHiddenRevision => _dmHiddenRevision;
  int _dmHiddenRevision = 0;

  bool _addOwnedHide(
    Set<String> bucket,
    String pubkey, [
    Set<String>? newlyHidden,
  ]) {
    final wasHidden = shouldFilterFromDms(pubkey);
    final added = bucket.add(pubkey);
    if (!wasHidden && added) {
      newlyHidden?.add(pubkey);
      _dmHiddenRevision++;
    }
    return added;
  }

  bool _removeOwnedHide(Set<String> bucket, String pubkey) {
    final removed = bucket.remove(pubkey);
    if (removed && !shouldFilterFromDms(pubkey)) _dmHiddenRevision++;
    return removed;
  }

  void _restoreDmHides(String? owner) {
    if (owner == null) return;
    final saved = _journalEdges(owner);
    for (final entry in saved.entries) {
      final edge = entry.value;
      if (edge['done'] != true) _startEdge(owner, entry.key, edge);
    }
    _captureDmHides(owner, dmHiddenPubkeys);
  }

  void _startEdge(
    String owner,
    String id,
    Map<String, dynamic> edge, {
    bool freshLocal = false,
  }) {
    final writes = _dmHideWrites.putIfAbsent(owner, () => {});
    if (writes.any((write) => write.id == id)) return;
    final batch = _DmHideWrite(
      Set.unmodifiable({edge['peer'] as String}),
      edge['at'] as int?,
      id: id,
      edge: edge,
      freshLocal: freshLocal,
    );
    writes.add(batch);
    unawaited(_writeDmHides(owner, batch));
  }

  Map<String, Map<String, dynamic>> _journalEdges(String owner) =>
      _knownIssuedHashes == null
      ? {}
      : (_journal(owner)['edges'] as Map<String, dynamic>? ?? {})
            .cast<String, Map<String, dynamic>>();

  Future<void> _writeEdge(String owner, String id, Map<String, dynamic> edge) {
    final journal = _journal(owner);
    final edges = (journal['edges'] as Map<String, dynamic>? ?? {})
        .cast<String, Map<String, dynamic>>();
    if (edge['done'] == true) {
      // SQLite retains all committed cutoffs. One completed marker for an
      // active peer prevents startup from re-adopting it as undated.
      edges.removeWhere(
        (_, previous) =>
            previous['done'] == true && previous['peer'] == edge['peer'],
      );
    }
    journal['edges'] = edges..[id] = edge;
    return _saveJournal(owner, journal);
  }

  Future<void> _forgetInactiveEdges(String? owner) async {
    if (owner == null ||
        owner != _activeAccountPubkey ||
        _knownIssuedHashes == null) {
      return;
    }
    final journal = _journal(owner);
    final edges = (journal['edges'] as Map<String, dynamic>?)
        ?.cast<String, Map<String, dynamic>>();
    if (edges == null) return;
    final before = edges.length;
    edges.removeWhere(
      (_, edge) =>
          edge['done'] == true && !shouldFilterFromDms(edge['peer'] as String),
    );
    if (edges.length == before) return;
    if (edges.isEmpty) journal.remove('edges');
    await _saveJournal(owner, journal);
  }

  void _captureDmHides(
    String? owner,
    Set<String> peers, {
    int? through,
    bool local = false,
  }) {
    if (_onDmPeersHidden == null ||
        owner == null ||
        owner.isEmpty ||
        peers.isEmpty) {
      return;
    }
    if (_knownIssuedHashes == null) {
      final writes = _dmHideWrites.putIfAbsent(owner, () => {});
      final uncovered = {...peers};
      for (final write in writes) {
        if (through == null || write.through == through) {
          uncovered.removeAll(write.peers);
        }
      }
      if (uncovered.isEmpty) return;
      final batch = _DmHideWrite(Set.unmodifiable(uncovered), through);
      writes.add(batch);
      unawaited(_writeDmHides(owner, batch));
      return;
    }

    final saved = _journalEdges(owner);
    for (final peer in peers) {
      final previous = saved.values.where((edge) => edge['peer'] == peer);
      if (through == null && previous.isNotEmpty) continue;
      // Each transition remains retryable even when two signed replacements
      // hide, unhide and hide again before the first SQLite commit.
      var serial = 0;
      while (saved.containsKey('$peer:$serial')) {
        serial++;
      }
      final id = '$peer:$serial';
      final edge = <String, dynamic>{
        'peer': peer,
        'source': local
            ? 'local'
            : through == null
            ? 'legacy'
            : 'signed',
        'at': ?through,
      };
      _startEdge(owner, id, edge, freshLocal: local);
    }
  }

  Future<void> _commitHide(String owner, _DmHideWrite batch) async {
    final edge = batch.edge;
    if (edge == null) {
      await _onDmPeersHidden!(owner, batch.peers, batch.through, {});
      return;
    }
    final peer = batch.peers.single;
    // Persist the original evidence before asking SQLite to apply it. A
    // restart resumes this same edge, including an explicitly undated hide.
    final persisted = _writeEdge(owner, batch.id!, edge);
    final captureKnown = batch.freshLocal || batch.through == null;
    if (captureKnown && !edge.containsKey('known')) {
      // Start the snapshot in the same turn as the hide, before a later
      // self-copy can enter the store during a preference write.
      await Future.wait([
        persisted,
        Future.sync(() => _knownIssuedHashes!(owner, peer)).then((known) {
          edge['known'] = known.toList();
        }),
      ]);
      await _writeEdge(owner, batch.id!, edge);
    } else {
      await persisted;
    }
    final known = (edge['known'] as List<dynamic>? ?? [])
        .cast<String>()
        .toSet();
    await _onDmPeersHidden!(owner, batch.peers, batch.through, known);
    // A repeat after a process stop between the SQLite commit and this write
    // uses the original hashes. It never takes a new undated snapshot.
    final completed = {...edge, 'done': true}..remove('known');
    await _writeEdge(owner, batch.id!, completed);
  }

  Future<bool> _writeDmHides(String owner, _DmHideWrite batch) {
    final existing = batch.inFlight;
    if (existing != null) return existing;
    final completion = Completer<bool>();
    batch.inFlight = completion.future;
    // Install the barrier before invoking the callback, including a callback
    // that throws synchronously or immediately reads the account's policy.
    unawaited(
      _commitHide(owner, batch).then(
        (_) {
          final writes = _dmHideWrites[owner]!..remove(batch);
          if (writes.isEmpty) {
            _dmHideWrites.remove(owner);
            if (owner == _activeAccountPubkey) {
              _notifyChanged(listsChanged: false);
            }
          }
          completion.complete(true);
        },
        onError: (Object error, StackTrace stack) {
          batch.inFlight = null;
          Log.warning(
            'Could not commit DM peer revocation; holding account eligibility',
            name: 'ContentBlocklistRepository',
            category: LogCategory.system,
          );
          completion.complete(false);
        },
      ),
    );
    return completion.future;
  }

  // The caller checks for additional writes again in the same synchronous
  // turn in which it will mutate or persist the policy.
  Future<bool> _commitPendingDmHides(String owner) async {
    final writes = _dmHideWrites[owner]!.toList();
    final committed = await Future.wait(
      writes.map((write) => _writeDmHides(owner, write)),
    );
    return !committed.contains(false);
  }

  /// Null while the account's lists or their durable DM revocations are
  /// unavailable.
  Set<String>? dmHiddenPubkeysForAccount(String ownerPubkey) =>
      ownerPubkey.isNotEmpty &&
          ownerPubkey == _activeAccountPubkey &&
          !_dmHideWrites.containsKey(ownerPubkey)
      ? dmHiddenPubkeys
      : null;

  /// Whether [pubkey] is in [dmHiddenPubkeys] and so should be filtered from
  /// DM surfaces.
  ///
  /// Same short-circuiting scan as [shouldFilterFromFeeds], over the narrower
  /// bucket list.
  bool shouldFilterFromDms(String pubkey) {
    for (var i = 0; i < _viewerHideBuckets.length; i++) {
      if (_viewerHideBuckets[i].contains(pubkey)) return true;
    }
    return false;
  }

  /// Whether [pubkey] is in [dmHiddenPubkeys] for [accountPubkey], or `null`
  /// when [accountPubkey]'s DM hide state is not ready yet (either the
  /// repository is still bound to another account during a switch, or a
  /// persisted DM-hide write for [accountPubkey] is still committing).
  ///
  /// Matches [dmHiddenPubkeysForAccount]'s readiness contract and compares
  /// pubkeys case-insensitively.
  bool? isHiddenFromDmsForAccount(String accountPubkey, String pubkey) {
    if (accountPubkey.isEmpty ||
        _activeAccountPubkey == null ||
        _activeAccountPubkey!.toLowerCase() != accountPubkey.toLowerCase()) {
      return null;
    }
    final normalized = pubkey.toLowerCase();
    for (var i = 0; i < _viewerHideBuckets.length; i++) {
      final bucket = _viewerHideBuckets[i];
      if (bucket.contains(pubkey) ||
          bucket.contains(normalized) ||
          bucket.any((entry) => entry.toLowerCase() == normalized)) {
        return true;
      }
    }
    if (_dmHideWrites.containsKey(accountPubkey) ||
        _dmHideWrites.containsKey(_activeAccountPubkey)) {
      return null;
    }
    return false;
  }

  /// Check if we muted another user via our own kind 10000 mute list.
  ///
  /// Mutes are authored from other Nostr clients (this app has no mute
  /// action); this reflects the latest own kind 10000 event seen on relays.
  bool isMutedByUs(String pubkey) => _mutedPubkeys.contains(pubkey);

  /// Check if another user has muted us (mutual mute blocking)
  ///
  /// This is different from [isBlocked] which checks users WE blocked.
  /// Use this for profile viewing - users can view profiles they blocked,
  /// but cannot view profiles of users who muted them.
  bool hasMutedUs(String pubkey) => _mutualMuteBlocklist.contains(pubkey);

  /// Check if another user has blocked us via kind 30000 (d=block)
  ///
  /// Use this for blockee-side enforcement - prevent viewing profiles of
  /// users who have blocked us, and prevent following them.
  bool hasBlockedUs(String pubkey) => _blockedByOthers.contains(pubkey);

  /// Add a public key to the runtime blocklist
  ///
  /// Persists to SharedPreferences and publishes the user's kind 10000 mute
  /// list. Awaits the local write so the block survives an immediate app kill.
  /// If [ourPubkey] is provided, it will be used to prevent self-blocking.
  /// Otherwise falls back to [_ourPubkey] set during
  /// [syncMuteListsInBackground].
  ///
  /// Returns whether the kind 10000 mute-list publish was confirmed: `true`
  /// when it landed or nothing needed publishing, `false` when it is
  /// unconfirmed. An unconfirmed publish is reconciled on its own later (the
  /// pending-publish retry and the reconcile-on-read), so callers may ignore
  /// this; it lets a surface distinguish confirmed from pending and does not by
  /// itself drive any user-facing message.
  Future<bool> blockUser(String pubkey, {String? ourPubkey}) {
    return blockUsers([pubkey], ourPubkey: ourPubkey);
  }

  /// Add public keys to the runtime blocklist in one persisted write.
  ///
  /// Persists to SharedPreferences and publishes the user's kind 10000 mute
  /// list once no matter how many new pubkeys are added. Emits one
  /// [BlocklistChange] per newly-blocked pubkey because downstream feed
  /// cleanup reacts per author. An idempotent re-block also flushes a pending
  /// mute-list publish without producing another local change event.
  ///
  /// Returns whether the publish was confirmed (see [blockUser]); a batch with
  /// nothing new to block returns the current publish status.
  Future<bool> blockUsers(Iterable<String> pubkeys, {String? ourPubkey}) async {
    final owner = _activeAccountPubkey;
    final selfPubkey = ourPubkey ?? _ourPubkey;
    var skippedSelf = false;
    var hasEligibleTarget = false;
    final newlyBlocked = <String>[];
    final newlyHidden = <String>{};
    var retiredPendingUnblock = false;
    var recordedPendingBlock = false;
    final capturedBlockIntents = <String, int>{};
    // Confirmed unless a publish is attempted and comes back unconfirmed.
    var published = true;
    for (final pubkey in pubkeys) {
      if (pubkey.isEmpty) continue;
      if (selfPubkey != null && pubkey == selfPubkey) {
        skippedSelf = true;
        continue;
      }
      hasEligibleTarget = true;
      final addedBlock = _addOwnedHide(
        _runtimeBlocklist,
        pubkey,
        newlyHidden,
      );
      if (addedBlock) {
        newlyBlocked.add(pubkey);
      }
      final nextTimestamp = _nextIntentTimestamp(pubkey);
      final unblockedAt = _pendingUnblocks.remove(pubkey);
      if (unblockedAt != null) {
        _pendingUnblockRevisions.remove(pubkey);
        retiredPendingUnblock = true;
      }
      if (addedBlock || unblockedAt != null) {
        // Make opposite toggles sortable on disk even in the same second.
        _pendingBlocks[pubkey] = nextTimestamp;
        _pendingBlockRevisions[pubkey] = ++_intentRevision;
        capturedBlockIntents[pubkey] = nextTimestamp;
        recordedPendingBlock = true;
      }
    }

    _captureDmHides(
      owner,
      newlyHidden,
      through: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      local: true,
    );
    final firstCommit = _dmHideWrites.containsKey(owner)
        ? _commitPendingDmHides(owner!)
        : null;
    if (skippedSelf) {
      Log.warning(
        'Attempted to block self - ignoring',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }

    // Queue every account-scoped write before a relay event can retire
    // the new intent or an account switch can change the storage key.
    if (recordedPendingBlock) unawaited(_savePendingBlocks());
    final saveDmBlockJournal = capturedBlockIntents.isEmpty
        ? null
        : _markPendingBlocks(owner, capturedBlockIntents);
    final announceBlocks = newlyBlocked.isEmpty
        ? null
        : _saveBlockedUsers().then((_) {
            if (owner != _activeAccountPubkey) return;
            for (final pubkey in newlyBlocked) {
              _emitChange(
                BlocklistChange(pubkey: pubkey, op: BlocklistOp.blocked),
              );
            }
            _notifyChanged();
          });
    // Keep the opposite intent on disk until the new intent and cache
    // are durable. Hydration can then recover either side of an app kill.
    final saveUnblocks = retiredPendingUnblock ? _savePendingUnblocks() : null;
    await Future.wait([
      ?announceBlocks,
      ?saveDmBlockJournal,
      ?saveUnblocks,
    ]);
    if (owner != _activeAccountPubkey) return false;
    if (firstCommit != null && !await firstCommit) return false;
    while (_dmHideWrites.containsKey(owner)) {
      if (!await _commitPendingDmHides(owner!)) return false;
    }
    if (owner != _activeAccountPubkey) return false;
    if (newlyBlocked.isNotEmpty || retiredPendingUnblock) {
      published = await _publishMuteListToNostr();

      if (newlyBlocked.isNotEmpty) {
        Log.debug(
          'Added ${newlyBlocked.length} users to blocklist',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }
    if (newlyBlocked.isEmpty &&
        !retiredPendingUnblock &&
        hasEligibleTarget &&
        (_muteListPublishPending ||
            _pendingBlocks.isNotEmpty ||
            _pendingUnblocks.isNotEmpty)) {
      published = await retryPendingMuteListPublish();
    }

    return published;
  }

  /// Stop hiding a public key through this account's own mute list.
  ///
  /// Removes both Divine-authored blocks and mutes imported from another
  /// client, then republishes the updated kind 10000 mute list to Nostr.
  /// Awaits the local write so the change survives an immediate app kill.
  /// Note: Cannot remove users from internal blocklist.
  ///
  /// Returns whether the publish was confirmed (see [blockUser]); a no-op
  /// returns the current publish status.
  Future<bool> unblockUser(String pubkey) async {
    // DM surfaces fall back to an empty counterparty when a conversation
    // carries no participants; [blockUsers] already skips it.
    if (pubkey.isEmpty) return !_muteListPublishPending;
    // coverage:ignore-start
    if (_internalBlocklist.contains(pubkey)) {
      // Internal blocklist is intentionally empty; this branch is
      // unreachable in production. Retained as a guard in case hardcoded
      // moderation blocks are re-introduced.
      Log.warning(
        'Cannot unblock user from internal blocklist: ${pubkeyForLogs(pubkey)}',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return false;
    }
    // coverage:ignore-end

    final owner = _activeAccountPubkey;
    while (_dmHideWrites.containsKey(owner)) {
      if (!await _commitPendingDmHides(owner!)) return false;
    }
    if (owner != _activeAccountPubkey) return false;

    if (_syncState.localDecisions[pubkey] == true) {
      if (!_syncStateValid) return false;
      final localOnly =
          !_latestOwnMuteListCarries(pubkey) &&
          !(_syncState.relaySnapshot?.contains(pubkey) ?? false) &&
          !_pendingBlocks.containsKey(pubkey) &&
          !_mutedPubkeys.contains(pubkey);
      if (localOnly) {
        final revision = ++_intentRevision;
        _localUnblockRevisions[pubkey] = revision;
        _removeOwnedHide(_runtimeBlocklist, pubkey);
        final saved = await _updateSyncState(
          (next) => next.localDecisions[pubkey] = false,
        );
        final stillThisEdit = _localUnblockRevisions[pubkey] == revision;
        if (stillThisEdit) _localUnblockRevisions.remove(pubkey);
        if (!saved) {
          if (owner == _activeAccountPubkey &&
              stillThisEdit &&
              _syncState.localDecisions[pubkey] == true &&
              !_pendingBlocks.containsKey(pubkey) &&
              !_pendingUnblocks.containsKey(pubkey)) {
            final newlyHidden = <String>{};
            _addOwnedHide(_runtimeBlocklist, pubkey, newlyHidden);
            _captureDmHides(
              owner,
              newlyHidden,
              through: DateTime.now().millisecondsSinceEpoch ~/ 1000,
              local: true,
            );
          }
          return false;
        }
        if (owner != _activeAccountPubkey) return false;
        await _saveBlockedUsers();
        await _forgetInactiveEdges(owner);
        if (owner != _activeAccountPubkey) return false;
        if (!isBlocked(pubkey)) {
          _emitChange(
            BlocklistChange(pubkey: pubkey, op: BlocklistOp.unblocked),
          );
        }
        _notifyChanged();
        return true;
      }
      unawaited(
        _updateSyncState(
          (next) => next.localDecisions[pubkey] = false,
        ),
      );
    }
    final nextTimestamp = _nextIntentTimestamp(pubkey);
    final removedBlock = _removeOwnedHide(_runtimeBlocklist, pubkey);
    final removedMute = _removeOwnedHide(_mutedPubkeys, pubkey);
    final blockedAt = _pendingBlocks.remove(pubkey);
    _pendingBlockRevisions.remove(pubkey);
    final hadPendingUnblock = _pendingUnblocks.containsKey(pubkey);
    final publishedListCarries = _latestOwnMuteListCarries(pubkey);
    final hasExplicitUnblock =
        removedBlock ||
        removedMute ||
        blockedAt != null ||
        hadPendingUnblock ||
        publishedListCarries;

    if (!hasExplicitUnblock) {
      if (!_muteListPublishPending &&
          _pendingBlocks.isEmpty &&
          _pendingUnblocks.isEmpty) {
        return true;
      }
      return retryPendingMuteListPublish();
    }

    // Recorded BEFORE the local removals are persisted, and so before the
    // publish. A kill anywhere after this leaves an account that is still
    // hidden plus the intent to unhide it, which the next launch acts on; in
    // the other order a kill between the two writes left it unhidden locally
    // with nothing to stop the relay's surviving `p` tag from being
    // re-adopted as a mute (#8263).
    //
    // The recorded second no longer decides retirement -- whether the own
    // list still carries the `p` tag does. It orders this unblock against a
    // pending block on reload and breaks ties in the legacy-key merge, so
    // keep it monotonic.
    _pendingUnblocks[pubkey] = nextTimestamp;
    _pendingUnblockRevisions[pubkey] = ++_intentRevision;
    // Queue the whole edit before yielding, including the cache and any
    // superseded block. Live confirmation must retire it only after both.
    final saveUnblocks = _savePendingUnblocks();
    final saveBlocks = blockedAt != null ? _savePendingBlocks() : null;
    final saveBlockCache = removedBlock ? _saveBlockedUsers() : null;
    final saveMuteCache = removedMute ? _saveMutedUsers() : null;
    await _forgetPendingBlocks(owner, [pubkey]);
    await _forgetInactiveEdges(owner);
    await saveUnblocks;
    await saveBlocks;
    await saveBlockCache;
    await saveMuteCache;
    if (owner != _activeAccountPubkey) return false;

    if (removedBlock) {
      _emitChange(BlocklistChange(pubkey: pubkey, op: BlocklistOp.unblocked));
    }
    if (removedMute) {
      _emitChange(BlocklistChange(pubkey: pubkey, op: BlocklistOp.unmutedByUs));
    }
    if (removedBlock || removedMute) {
      _notifyChanged();
    }

    final published = await _publishMuteListToNostr();

    Log.info(
      'Stopped hiding user: ${pubkeyForLogs(pubkey)}',
      name: 'ContentBlocklistRepository',
      category: LogCategory.system,
    );
    return published;
  }

  /// Get all blocked public keys (for debugging)
  Set<String> get blockedPubkeys => {
    ..._internalBlocklist,
    ..._runtimeBlocklist,
  };

  /// The accounts [accountPubkey] has explicitly blocked, for filtering and
  /// display on that account's behalf.
  ///
  /// Returns an empty set unless the persisted sets currently loaded belong
  /// to [accountPubkey]. A keepAlive repository can still hold account A's
  /// blocks while a session signs as account B — after a switch, until
  /// [_adoptIdentity] runs.
  ///
  /// Callers that **write** a Nostr event must use
  /// [publishableBlockedPubkeysForAccount] instead: this set includes cached
  /// blocks another device may have lifted (#10812). Neither may be replaced
  /// by [feedHiddenPubkeys] or [shouldFilterFromFeeds], whose unions also
  /// carry `_blockedByOthers`, so a third party could mutate the current
  /// user's published data simply by blocking them.
  Set<String> blockedPubkeysForAccount(String accountPubkey) =>
      accountPubkey.isNotEmpty && _activeAccountPubkey == accountPubkey
      ? blockedPubkeys
      : const <String>{};

  /// Whether an own kind-10000 event of [accountPubkey] has been applied this
  /// session (#10812). A settled read that finds no list leaves it `false`.
  bool hasReconciledOwnListForAccount(String accountPubkey) =>
      accountPubkey.isNotEmpty &&
      _ourPubkey == accountPubkey &&
      _ownMuteListReconciled;

  /// The accounts safe for downstream Nostr publishers (follow list,
  /// auto-hidden commenters) to publish side effects for [accountPubkey].
  ///
  /// Before the account's own kind-10000 list has been reconciled with relays
  /// this session, only explicit pending blocks authored locally are returned
  /// so stale cached blocks that were unblocked on another device cannot be
  /// published onto kind-3 or NIP-78 lists at startup (#10812). Cached
  /// relay-backed blocks qualify when the latest mute list carries them.
  /// Local-only holds qualify only through a new explicit pending block.
  Set<String> publishableBlockedPubkeysForAccount(String accountPubkey) {
    if (accountPubkey.isEmpty || _activeAccountPubkey != accountPubkey) {
      return const <String>{};
    }
    final latest = _latestOwnMuteListEvent;
    final confirmed = latest == null
        ? const <String>{}
        : _extractPubkeyTags(latest, accountPubkey);
    return Set.unmodifiable({
      ..._internalBlocklist,
      for (final pubkey in _runtimeBlocklist)
        if (_pendingBlocks.containsKey(pubkey) ||
            (_syncState.localDecisions[pubkey] != true &&
                confirmed.contains(pubkey)))
          pubkey,
    });
  }

  /// Get count of blocked accounts
  int get totalBlockedCount =>
      _internalBlocklist.length + _runtimeBlocklist.length;

  /// Filter a list of content by removing blocked authors
  List<T> filterContent<T>(List<T> content, String Function(T) getPubkey) =>
      content.where((item) => !shouldFilterFromFeeds(getPubkey(item))).toList();

  /// Filters [conversations] down to those that belong in the accepted inbox.
  ///
  /// A conversation stays unless **every** participant other than
  /// [userPubkey] is hidden by the viewer. A group the viewer already joined
  /// stays theirs while anyone in it is still visible, so hiding one member
  /// does not take the room away (#10150). Message requests use
  /// [filterBlockedRequests], which is stricter. One-to-ones have a single
  /// other participant, so both rules agree on them.
  ///
  /// A note to yourself, whose participants are all the viewer, has nobody in
  /// it to hide and stays. A conversation with no participants is dropped.
  ///
  /// Filters on [shouldFilterFromDms], not [shouldFilterFromFeeds]: a thread
  /// the viewer already received stays reachable even when the counterparty
  /// mutes or blocks them (#7345).
  List<DmConversation> filterBlockedConversations(
    List<DmConversation> conversations, {
    required String userPubkey,
  }) => _filterByHiddenParticipants(
    conversations,
    userPubkey: userPubkey,
    hideWhenAnyParticipantHidden: false,
  );

  /// Filters [conversations] down to the message requests worth showing.
  ///
  /// A request is dropped when **any** participant other than [userPubkey] is
  /// hidden by the viewer. The viewer has not joined it yet, so a person they
  /// hid must not be able to reach them by adding them to a room with other
  /// people (#10150). Once the viewer accepts, the thread follows
  /// [filterBlockedConversations] instead.
  ///
  /// A note to yourself, whose participants are all the viewer, has nobody in
  /// it to hide and stays. A conversation with no participants is dropped.
  ///
  /// Filters on [shouldFilterFromDms], not [shouldFilterFromFeeds]: only the
  /// viewer's own lists hide anything, never lists other people publish
  /// (#7345).
  List<DmConversation> filterBlockedRequests(
    List<DmConversation> conversations, {
    required String userPubkey,
  }) => _filterByHiddenParticipants(
    conversations,
    userPubkey: userPubkey,
    hideWhenAnyParticipantHidden: true,
  );

  List<DmConversation> _filterByHiddenParticipants(
    List<DmConversation> conversations, {
    required String userPubkey,
    required bool hideWhenAnyParticipantHidden,
  }) {
    return conversations.where((conversation) {
      final others = conversation.participantPubkeys.where(
        (pubkey) => !pubkeysEqual(pubkey, userPubkey),
      );
      if (others.isEmpty) return conversation.participantPubkeys.isNotEmpty;
      final hidden = hideWhenAnyParticipantHidden
          ? others.any(shouldFilterFromDms)
          : others.every(shouldFilterFromDms);
      return !hidden;
    }).toList();
  }

  /// Check if user is in internal (permanent) blocklist
  bool isInternallyBlocked(String pubkey) =>
      _internalBlocklist.contains(pubkey);

  /// Get runtime blocked users (can be modified)
  Set<String> get runtimeBlockedUsers => Set.unmodifiable(_runtimeBlocklist);

  /// Clears runtime blocks while retaining durable local-only upgrade holds.
  /// Only [unblockUser] retires those holds as an explicit user decision.
  Future<void> clearRuntimeBlocks() async {
    final owner = _activeAccountPubkey;
    final revision = _intentRevision;
    while (_dmHideWrites.containsKey(owner)) {
      if (!await _commitPendingDmHides(owner!)) return;
    }
    if (owner != _activeAccountPubkey || revision != _intentRevision) return;
    if (_runtimeBlocklist.isNotEmpty) {
      final cleared = _runtimeBlocklist
          .where((key) => _syncState.localDecisions[key] != true)
          .toList();
      if (cleared.isEmpty) return;
      await _forgetPendingBlocks(owner, cleared);
      if (owner != _activeAccountPubkey || revision != _intentRevision) return;
      // The journal wait may have admitted a newer local edit. Once fenced,
      // clear its matching intent and membership together before yielding.
      for (final pubkey in cleared) {
        _pendingBlocks.remove(pubkey);
        _pendingBlockRevisions.remove(pubkey);
        _removeOwnedHide(_runtimeBlocklist, pubkey);
      }
      await Future.wait([_savePendingBlocks(), _saveBlockedUsers()]);
      await _forgetInactiveEdges(owner);

      Log.debug(
        'Cleared runtime blocks',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Get stats about blocking
  Map<String, dynamic> get blockingStats => {
    'internal_blocks': _internalBlocklist.length,
    'runtime_blocks': _runtimeBlocklist.length,
    'total_blocks': totalBlockedCount,
  };

  /// Start background sync of mute lists (NIP-51 kind 10000).
  ///
  /// Subscribes to two filter sets in a single subscription:
  /// 1. Kind 10000 events WHERE our pubkey appears in 'p' tags — detects
  ///    when other users mute us (mutual mute).
  /// 2. Our own kind 10000 event — mutes the user authored from other
  ///    Nostr clients (this app has no mute action), and relay-based
  ///    restoration after reinstall. Since #5462 this is the only list
  ///    that carries our own entries back from relays.
  Future<void> syncMuteListsInBackground(
    NostrClient nostrService,
    String ourPubkey,
  ) async {
    // Reset per-account state (and the started flags) if the identity
    // changed, so the subscription below filters on the new pubkey (#4969).
    _adoptIdentity(ourPubkey);

    // If the NostrClient changed (e.g., account switch), the old subscription
    // was on a disposed client. Reset so we create a fresh subscription.
    if (_mutualMuteSyncStarted && _mutualMuteSyncClient != nostrService) {
      _mutualMuteSyncStarted = false;
    }

    if (_mutualMuteSyncStarted) {
      Log.debug(
        'Mutual mute sync already started, skipping',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return;
    }

    // Store references for Nostr publishing
    _nostrClient = nostrService;

    // Any existing by-author watch was opened on the previous client.
    _muteAuthorWatch.rebind(
      client: nostrService,
      onEvent: _handleMuteListEvent,
    );

    Log.info(
      'Starting mutual mute list sync for pubkey: ${pubkeyForLogs(ourPubkey)}',
      name: 'ContentBlocklistRepository',
      category: LogCategory.system,
    );

    try {
      // Filter 1: others' mute lists that include our pubkey (mutual mute)
      final mutualFilter = Filter(kinds: const [10000])..p = [ourPubkey];

      // Filter 2: our own mute list (mutes authored from other clients +
      // relay-based restoration after reinstall)
      final ownFilter = Filter(authors: [ourPubkey], kinds: const [10000]);

      // A reconnect can replay older own-list versions from several relays.
      // Wait for the batch to end before requesting the latest own list.
      // A stored replay can end after a relay refuses the request, so it
      // does not confirm cached blocks for publishing.
      var replayingStoredEvents = true;
      var receivedEvents = 0;
      int? storedEventCount;
      Event? newestStoredOwnList;

      void finishStoredEvents() {
        final count = storedEventCount;
        if (count == null || receivedEvents < count) return;
        replayingStoredEvents = false;
        storedEventCount = null;
        final newest = newestStoredOwnList;
        newestStoredOwnList = null;
        if (newest != null &&
            _isStillActiveAccount(ourPubkey) &&
            identical(_nostrClient, nostrService) &&
            _isNewerReplaceableEvent(newest, _latestOwnMuteListEvent)) {
          unawaited(refreshOwnMuteList());
        }
      }

      final subscription = nostrService.subscribe(
        [mutualFilter, ownFilter],
        relayTypes: RelayType.network,
        onStoredEventsStart: () {
          replayingStoredEvents = true;
          storedEventCount = null;
        },
        onStoredEventsEnd: (end) {
          // The SDK's callback can precede delivery on the Dart stream.
          storedEventCount = end.deliveredEventCount;
          finishStoredEvents();
        },
      );

      _mutualMuteSyncStarted = true;
      _mutualMuteSyncClient = nostrService;
      _mutualMuteSubscriptionId =
          'mutual-mute-${DateTime.now().millisecondsSinceEpoch}';

      // Listen to the stream. A relay that refuses the REQ surfaces a stream
      // error; without onError it would escape to the zone as an uncaught
      // async error, because the try/catch here only covers the setup.
      subscription.listen(
        (event) {
          if (!_isStillActiveAccount(ourPubkey) ||
              !identical(_nostrClient, nostrService)) {
            return;
          }
          receivedEvents++;
          if (replayingStoredEvents &&
              event.pubkey == ourPubkey &&
              event.kind == 10000) {
            if (_isNewerReplaceableEvent(event, newestStoredOwnList)) {
              newestStoredOwnList = event;
              if (_isNewerReplaceableEvent(event, _newestReplayedOwnMuteList)) {
                _newestReplayedOwnMuteList = event;
              }
              if (_isNewerReplaceableEvent(event, _latestOwnMuteListEvent) &&
                  !_hasNewerReplayedOwnMuteListThan(event)) {
                _hideUnconfirmedAdditions(event);
              }
            }
          } else {
            _handleMuteListEvent(event);
          }
          finishStoredEvents();
        },
        onError: (Object error) {
          Log.warning(
            'Mutual mute subscription ended: $error',
            name: 'ContentBlocklistRepository',
            category: LogCategory.system,
          );
        },
      );

      Log.info(
        'Mutual mute subscription created: $_mutualMuteSubscriptionId',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to start mutual mute sync: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Start background sync of other users' block lists (kind 30000, d=block).
  ///
  /// Subscribes to kind 30000 events where our pubkey is in 'p' tags, which
  /// detects when other users block us. Clients that have not upgraded to
  /// kind 10000 blocks yet still publish here, so this read stays.
  ///
  /// Our *own* kind 30000 list is deliberately not subscribed to. It is no
  /// longer authored (#5462) and [_retireLegacyBlockList] empties it, so a
  /// superseded copy re-served by a relay could only resurrect blocks the
  /// user has since lifted. Our blocks now round-trip through the kind 10000
  /// mute list handled by [syncMuteListsInBackground].
  ///
  /// Using `subscribe` (persistent stream) instead of `queryEvents`
  /// (one-shot) ensures events arrive even if relays connect after this
  /// method is called.
  Future<void> syncBlockListsInBackground(
    NostrClient nostrService,
    BlockListSigner signer,
    String ourPubkey,
  ) async {
    // Reset per-account state (and the started flags) if the identity
    // changed, so the subscription below filters on the new pubkey (#4969).
    _adoptIdentity(ourPubkey);

    // If the NostrClient changed (e.g., account switch), the old subscription
    // was on a disposed client. Reset so we create a fresh subscription.
    if (_blockListSyncStarted && _blockListSyncClient != nostrService) {
      _blockListSyncStarted = false;
    }

    if (_blockListSyncStarted) {
      Log.debug(
        'Block list sync already started, skipping',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return;
    }

    _signer = signer;
    _nostrClient = nostrService;

    // Any existing by-author watch was opened on the previous client.
    _blockAuthorWatch.rebind(
      client: nostrService,
      onEvent: _handleBlockListEvent,
    );

    Log.info(
      'Starting block list sync for pubkey: ${pubkeyForLogs(ourPubkey)}',
      name: 'ContentBlocklistRepository',
      category: LogCategory.system,
    );

    try {
      // Others' block lists that include our pubkey.
      final othersFilter = Filter(kinds: const [30000])..p = [ourPubkey];

      nostrService
          .subscribe([othersFilter])
          .listen(
            _handleBlockListEvent,
            onError: (Object error) {
              Log.warning(
                'Block list subscription ended: $error',
                name: 'ContentBlocklistRepository',
                category: LogCategory.system,
              );
            },
          );

      _blockListSyncStarted = true;
      _blockListSyncClient = nostrService;

      // One-time cutover (#4037, #5462): fold any legacy kind 30000 block
      // list into the standard kind 10000 mute list, then replace the legacy
      // list with an empty one. Fire-and-forget so it never blocks startup;
      // guarded by per-account persisted flags.
      unawaited(_retireLegacyBlockList(nostrService, signer, ourPubkey));

      Log.info(
        'Block list subscription created (blocked-by detection)',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to start block list sync: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  /// One-time migration of a legacy kind 30000 (d=block) block list into the
  /// standard NIP-51 kind 10000 mute list (#4037).
  ///
  /// Older app versions only published blocks to a non-standard kind 30000
  /// list that no other client honoured. This appends those entries to the
  /// user's existing kind 10000 mute list and republishes it once, so
  /// pre-existing blocks finally propagate — without dropping any mutes set
  /// on other clients (the existing list is fetched and merged, never
  /// replaced blindly).
  ///
  /// Guarded by a per-account SharedPreferences flag so it runs at most once
  /// per account. Any later ACK or exhaustive read covering the migration's
  /// entries records completion before retiring the journal; a failed direct
  /// publish can therefore recover through the normal retry path. Requires
  /// persistence; it is a no-op without prefs.
  Future<void> _migrateLegacyBlockListToMuteList(
    NostrClient nostrClient,
    BlockListSigner signer,
    String ourPubkey,
  ) => _enqueueSyncWork<void>(() async {
    final prefs = _prefs;
    if (prefs == null) return;
    bool isCurrent() =>
        _isStillActiveAccount(ourPubkey) &&
        identical(_nostrClient, nostrClient) &&
        identical(_signer, signer);
    final flagKey = '$_blockListMigratedPrefsKeyBase.$ourPubkey';
    if (prefs.getBool(flagKey) ?? false) return;
    if (!signer.isAuthenticated) return;

    try {
      // 1. Establish the current legacy kind 30000 d=block ownership cohort.
      final legacyRead = await _readLegacyCurrentVersion(
        nostrClient,
        ourPubkey,
      );
      final relayBlocks = switch (legacyRead) {
        CurrentVersionFound(:final event) => _extractPubkeyTags(
          event,
          ourPubkey,
        ),
        CurrentVersionAbsent() || CurrentVersionFailed() => const <String>{},
      };
      final legacyCreatedAt = switch (legacyRead) {
        CurrentVersionFound(:final event) => event.createdAt,
        CurrentVersionAbsent() || CurrentVersionFailed() => null,
      };

      // Nothing to import. Failed discovery remains unknown to confirmation;
      // an exhaustive absent answer establishes that there are no targets.
      if (relayBlocks.isEmpty) {
        return;
      }

      if (!isCurrent()) return;

      // 2. Read the existing kind 10000 mute list (newest replaceable wins)
      //    so the merge never drops mutes authored on other clients. An
      //    inconclusive read aborts the migration rather than merging into a
      //    list we could not see -- step 4 republishes the whole event, and
      //    the completion flag below stays unset so the next launch retries
      //    (#6750).
      final readBlockRevisions = Map<String, int>.of(_pendingBlockRevisions);
      final readUnblockRevisions = Map<String, int>.of(
        _pendingUnblockRevisions,
      );
      final muteRead = await nostrClient.readCurrentVersion(
        kind: 10000,
        pubkey: ourPubkey,
      );
      final Event? newestMuteList;
      switch (muteRead) {
        case CurrentVersionFound(:final event):
          newestMuteList = event;
        case CurrentVersionAbsent():
          newestMuteList = null;
        case CurrentVersionFailed():
          Log.warning(
            'Deferring legacy block-list migration - could not confirm the '
            'current kind 10000 mute list; retrying next launch',
            name: 'ContentBlocklistRepository',
            category: LogCategory.system,
          );
          return;
      }

      if (!isCurrent()) return;

      if (prefs.getBool(flagKey) ?? false) return;

      // 3. Journal remaining legacy entries before applying the mute list.
      if (!await _ensureLegacyMigrationOwnership(nostrClient, ourPubkey)) {
        return;
      }
      if (!isCurrent()) return;
      final legacyBlocks = (_legacyMigrationTargets ?? const <String>{})
          .difference(_pendingUnblocks.keys.toSet());
      final newlyBlocked = legacyBlocks.difference(_runtimeBlocklist);
      final newlyHidden = <String>{};
      for (final pubkey in legacyBlocks) {
        _addOwnedHide(_runtimeBlocklist, pubkey, newlyHidden);
      }
      _captureDmHides(ourPubkey, newlyHidden, through: legacyCreatedAt);
      final firstCommit = _dmHideWrites.containsKey(ourPubkey)
          ? _commitPendingDmHides(ourPubkey)
          : null;
      for (final pubkey in legacyBlocks) {
        if (_pendingBlocks.containsKey(pubkey)) continue;
        _pendingBlocks[pubkey] = _nextIntentTimestamp(pubkey);
        _pendingBlockRevisions[pubkey] = ++_intentRevision;
        readBlockRevisions[pubkey] = _intentRevision;
      }
      await _savePendingBlocks();
      if (!isCurrent()) return;
      if (newestMuteList != null &&
          !_hasNewerReplayedOwnMuteListThan(newestMuteList)) {
        if (!await _confirmLegacyMigration(
          ourPubkey,
          _extractPubkeyTags(newestMuteList, ourPubkey),
          readUnblockRevisions,
          readBlockRevisions,
        )) {
          return;
        }
        if (!_isStillActiveAccount(ourPubkey) ||
            !identical(_nostrClient, nostrClient) ||
            !identical(_signer, signer) ||
            _hasNewerReplayedOwnMuteListThan(newestMuteList)) {
          return;
        }
        _applyOwnMuteListEvent(
          newestMuteList,
          persist: false,
          confirmedBlockRevisions: readBlockRevisions,
          confirmedUnblockRevisions: readUnblockRevisions,
        );
      }
      await Future.wait([_saveBlockedUsers(), _saveMutedUsers()]);
      if (!isCurrent()) return;
      if (firstCommit != null && !await firstCommit) return;
      while (_dmHideWrites.containsKey(ourPubkey)) {
        if (!await _commitPendingDmHides(ourPubkey)) return;
      }
      if (!isCurrent()) return;

      // 4. Republish the unified kind 10000 mute list. Only record the
      //    migration as done once the relay accepts it, so a failure retries.
      final published = await _publishMuteListToNostrLocked(
        owner: ourPubkey,
        signer: signer,
        nostrClient: nostrClient,
        alreadyRefreshed: true,
      );
      if (!published) {
        Log.warning(
          'Legacy block-list migration publish failed; retrying next launch',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
        return;
      }

      for (final pubkey in newlyBlocked) {
        _emitChange(BlocklistChange(pubkey: pubkey, op: BlocklistOp.blocked));
      }
      if (newlyBlocked.isNotEmpty) {
        _notifyChanged();
      }

      Log.info(
        'Migrated legacy block list into the kind 10000 mute list '
        '(${_runtimeBlocklist.length} blocks, ${_mutedPubkeys.length} mutes)',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to migrate legacy block list to mute list: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  });

  /// Handle incoming kind 10000 mute list events.
  ///
  /// Routes our own mute list to [_handleOwnMuteListEvent]; for other
  /// authors, adds/removes the muter based on whether our pubkey is in
  /// their 'p' tags (mutual mute).
  void _handleMuteListEvent(Event event) {
    if (event.kind != 10000) {
      Log.warning(
        'Received non-10000 event in mute list handler: ${event.kind}',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return;
    }

    if (event.pubkey == _ourPubkey) {
      _handleOwnMuteListEvent(event);
      return;
    }

    final muterPubkey = event.pubkey;
    final createdAt = event.createdAt;
    final latestSeen = _latestMuteListEventCreatedAtByAuthor[muterPubkey];

    if (latestSeen != null && createdAt < latestSeen) {
      Log.debug(
        'Ignoring stale mute list event from ${pubkeyForLogs(muterPubkey)} '
        '(createdAt=$createdAt < latestSeen=$latestSeen)',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return;
    }

    _latestMuteListEventCreatedAtByAuthor[muterPubkey] = createdAt;

    // Check if our pubkey is in this user's mute list
    final stillMuted = event.tags.any(
      (tag) =>
          tag.isNotEmpty &&
          tag[0] == 'p' &&
          tag.length >= 2 &&
          tag[1] == _ourPubkey,
    );

    if (stillMuted) {
      // They muted us - add to blocklist
      if (!_mutualMuteBlocklist.contains(muterPubkey)) {
        _mutualMuteBlocklist.add(muterPubkey);
        // Watch this author directly; the #p filter that just delivered
        // this event can never deliver the unmute that follows it.
        _muteAuthorWatch.add(
          muterPubkey,
          client: _nostrClient,
          onEvent: _handleMuteListEvent,
        );
        _emitChange(
          BlocklistChange(pubkey: muterPubkey, op: BlocklistOp.muted),
        );
        _notifyChanged();
        Log.info(
          'Added mutual mute: ${pubkeyForLogs(muterPubkey)}',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    } else {
      // They removed us from mute list - remove from blocklist
      if (_mutualMuteBlocklist.contains(muterPubkey)) {
        _mutualMuteBlocklist.remove(muterPubkey);
        _emitChange(
          BlocklistChange(pubkey: muterPubkey, op: BlocklistOp.unmuted),
        );
        _notifyChanged();
        Log.info(
          'Removed mutual mute (unmuted): ${pubkeyForLogs(muterPubkey)}',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }
  }

  /// Hide additions from an own kind 10000 delivery immediately, then
  /// exhaustively confirm the complete list before lifting or publishing.
  ///
  /// Kind 10000 is replaceable. A fully confirmed newest event replaces
  /// [_mutedPubkeys] and can prune relay-established cached blocks. Ordering
  /// prevents a superseded delivery from becoming the confirmed publish base.
  ///
  /// Our own in-app blocks ([_runtimeBlocklist]) are excluded: this app now
  /// publishes them onto the same kind 10000 list, so an entry that we
  /// blocked must be tracked as a block (not duplicated into the mute set),
  /// otherwise unblocking could never drop it from the republished list.
  /// Our own pubkey is excluded so a malformed self-referential mute list
  /// can never filter the user's own content (#2192).
  void _handleOwnMuteListEvent(Event event) {
    if (!_isNewerReplaceableEvent(event, _latestOwnMuteListEvent) ||
        _hasNewerReplayedOwnMuteListThan(event)) {
      if (_dmHideWrites.containsKey(event.pubkey)) {
        unawaited(_persistOwnMutes(event.pubkey));
      }
      return;
    }
    // A live delivery is a version floor, not proof that every configured
    // relay answered. Confirm it before removing local protection or allowing
    // secondary reconcilers to publish changes.
    if (_isNewerReplaceableEvent(event, _newestReplayedOwnMuteList)) {
      _newestReplayedOwnMuteList = event;
    }
    _hideUnconfirmedAdditions(event);
    unawaited(refreshOwnMuteList());
  }

  void _hideUnconfirmedAdditions(Event event) {
    final added = _extractPubkeyTags(event, event.pubkey)
        .difference(_runtimeBlocklist)
        .difference(_mutedPubkeys)
        .difference(_pendingUnblocks.keys.toSet());
    if (added.isEmpty) return;
    _provisionalMutedPubkeys.addAll(added);
    final newlyHidden = <String>{};
    for (final pubkey in added) {
      _addOwnedHide(_mutedPubkeys, pubkey, newlyHidden);
    }
    _captureDmHides(event.pubkey, newlyHidden, through: event.createdAt);
    // Keep the overlay in the canonical recovery transaction, rather than
    // allowing a cache write to overwrite a confirmed snapshot on restart.
    unawaited(_updateSyncState((next) => next.provisionalMutes.addAll(added)));
    for (final pubkey in added) {
      _emitChange(BlocklistChange(pubkey: pubkey, op: BlocklistOp.mutedByUs));
    }
    _notifyChanged();
  }

  void _applyOwnMuteListEvent(
    Event event, {
    bool pruneLocalBlocks = true,
    bool persist = true,
    Map<String, int> confirmedBlockRevisions = const {},
    Map<String, int> confirmedUnblockRevisions = const {},
  }) {
    final ourPubkey = event.pubkey;
    if (!_isStillActiveAccount(ourPubkey)) return;
    final createdAt = event.createdAt;
    final latest = _latestOwnMuteListEvent;
    if (latest?.id != event.id && !_isNewerReplaceableEvent(event, latest)) {
      return;
    }

    _latestMuteListEventCreatedAtByAuthor[ourPubkey] = createdAt;
    _provisionalMutedPubkeys.clear();
    _latestOwnMuteListEvent = event;
    final becameReconciled = !_ownMuteListReconciled;
    _ownMuteListReconciled = true;

    final relayMuted = _extractPubkeyTags(event, ourPubkey);
    // Pending unblocks are durable user intent. Until an own list arrives
    // without the tag, no relay echo may re-adopt it as a mute. Deriving the
    // protection here covers refreshes, retries, live subscriptions,
    // migrations, and our own successful publish uniformly.
    if (_pendingUnblocks.isNotEmpty) {
      final retired = <String>[];
      for (final entry in _pendingUnblocks.entries) {
        if (relayMuted.contains(entry.key)) {
          relayMuted.remove(entry.key);
          continue;
        }
        // The tag is gone, so the unblock landed.
        if (confirmedUnblockRevisions.containsKey(entry.key) &&
            _pendingUnblockRevisions[entry.key] ==
                confirmedUnblockRevisions[entry.key]) {
          retired.add(entry.key);
        }
      }
      if (retired.isNotEmpty) {
        for (final pubkey in retired) {
          _pendingUnblocks.remove(pubkey);
          _pendingUnblockRevisions.remove(pubkey);
        }
        unawaited(_savePendingUnblocks());
      }
    }

    // Explicit pending blocks are durable local user intent (#10812). Retire
    // any entry already confirmed on the relay list; republish only when
    // explicit pending blocks are still missing from it.
    if (_pendingBlocks.isNotEmpty) {
      final confirmed = <String>[];
      for (final pubkey in _pendingBlocks.keys) {
        if (relayMuted.contains(pubkey) &&
            confirmedBlockRevisions.containsKey(pubkey) &&
            _pendingBlockRevisions[pubkey] == confirmedBlockRevisions[pubkey]) {
          confirmed.add(pubkey);
        }
      }
      if (confirmed.isNotEmpty) {
        for (final pubkey in confirmed) {
          _pendingBlocks.remove(pubkey);
          _pendingBlockRevisions.remove(pubkey);
        }
        unawaited(_savePendingBlocks());
      }
    }

    // Cached local blocks that are absent from the authoritative own kind
    // 10000 event and are neither pending edits nor old local-only holds
    // were unblocked on another device. Remove the relay-established cache
    // without republishing it onto the account (#10812).
    final remotelyUnblocked = pruneLocalBlocks
        ? _runtimeBlocklist
              .where(
                (pubkey) =>
                    !relayMuted.contains(pubkey) &&
                    !_pendingBlocks.containsKey(pubkey) &&
                    !(_legacyMigrationTargets?.contains(pubkey) ?? false) &&
                    _syncState.localDecisions[pubkey] != true,
              )
              .toList(growable: false)
        : const <String>[];
    if (remotelyUnblocked.isNotEmpty) {
      for (final pubkey in remotelyUnblocked) {
        _removeOwnedHide(_runtimeBlocklist, pubkey);
      }
      unawaited(_saveBlockedUsers());
      Log.info(
        'Removed ${remotelyUnblocked.length} remotely unblocked account(s) '
        'from local blocklist',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }

    // Entries we blocked in-app are republished onto this same list; keep
    // them out of the mute set so they stay tracked as blocks only.
    relayMuted.removeAll(_runtimeBlocklist);

    final added = relayMuted.difference(_mutedPubkeys);
    final removed = _mutedPubkeys.difference(relayMuted);
    for (final pubkey in removed) {
      _removeOwnedHide(_mutedPubkeys, pubkey);
    }
    final newlyHidden = <String>{};
    for (final pubkey in added) {
      _addOwnedHide(_mutedPubkeys, pubkey, newlyHidden);
    }
    _captureDmHides(ourPubkey, newlyHidden, through: event.createdAt);
    if (persist &&
        (added.isNotEmpty ||
            removed.isNotEmpty ||
            remotelyUnblocked.isNotEmpty ||
            _dmHideWrites.containsKey(ourPubkey))) {
      unawaited(_persistOwnMutes(ourPubkey));
    }

    final anyListDiff =
        remotelyUnblocked.isNotEmpty || added.isNotEmpty || removed.isNotEmpty;
    if (anyListDiff) {
      for (final pubkey in remotelyUnblocked) {
        _emitChange(
          BlocklistChange(pubkey: pubkey, op: BlocklistOp.unblocked),
        );
      }
      for (final pubkey in added) {
        _emitChange(
          BlocklistChange(pubkey: pubkey, op: BlocklistOp.mutedByUs),
        );
      }
      for (final pubkey in removed) {
        _emitChange(
          BlocklistChange(pubkey: pubkey, op: BlocklistOp.unmutedByUs),
        );
      }
      _notifyChanged();
    } else if (becameReconciled) {
      _notifyChanged(listsChanged: false);
    }

    if (added.isNotEmpty || removed.isNotEmpty) {
      Log.info(
        'Synced own mute list: +${added.length} -${removed.length} '
        '(total: ${_mutedPubkeys.length})',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _persistOwnMutes(String owner) async {
    // This signed list remains the offline policy while its ticket write
    // awaits recovery. Capture the current account's list before yielding.
    final saved = _saveMutedUsers();
    final firstCommit = _dmHideWrites.containsKey(owner)
        ? _commitPendingDmHides(owner)
        : null;
    await saved;
    if (firstCommit != null && !await firstCommit) return;
    await _forgetInactiveEdges(owner);
  }

  /// Handle incoming kind 30000 block list events (d=block).
  ///
  /// Only other authors' lists are interpreted, to answer [hasBlockedUs].
  /// Our own legacy list stopped being a source of truth for our blocks in
  /// #5462: it is no longer authored, [_retireLegacyBlockList] empties it,
  /// and merging a superseded copy back in used to resurrect blocks the user
  /// had already lifted (#7027).
  void _handleBlockListEvent(Event event) {
    if (event.kind != 30000) return;
    if (event.pubkey == _ourPubkey) return;

    // Only process events with d=block tag. Kind 30000 is shared with
    // unrelated people lists (e.g. divine-space's d=top8 follow set).
    final hasBlockDTag = event.tags.any(
      (tag) =>
          tag.isNotEmpty &&
          tag[0] == 'd' &&
          tag.length >= 2 &&
          tag[1] == 'block',
    );
    if (!hasBlockDTag) return;

    _handleOthersBlockListEvent(event);
  }

  /// Handle another user's block list event.
  ///
  /// Checks if our pubkey is in their 'p' tags, then adds/removes
  /// the blocker from [_blockedByOthers].
  void _handleOthersBlockListEvent(Event event) {
    final blockerPubkey = event.pubkey;
    final createdAt = event.createdAt;
    final latestSeen = _latestBlockListEventCreatedAtByAuthor[blockerPubkey];

    if (latestSeen != null && createdAt < latestSeen) {
      Log.debug(
        'Ignoring stale block list event from ${pubkeyForLogs(blockerPubkey)} '
        '(createdAt=$createdAt < latestSeen=$latestSeen)',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
      return;
    }

    _latestBlockListEventCreatedAtByAuthor[blockerPubkey] = createdAt;

    // Check if our pubkey is in this user's block list
    final stillBlocked = event.tags.any(
      (tag) =>
          tag.isNotEmpty &&
          tag[0] == 'p' &&
          tag.length >= 2 &&
          tag[1] == _ourPubkey,
    );

    if (stillBlocked) {
      if (!_blockedByOthers.contains(blockerPubkey)) {
        _blockedByOthers.add(blockerPubkey);
        // Watch this author directly; the #p filter that just delivered
        // this event can never deliver the unblock that follows it.
        _blockAuthorWatch.add(
          blockerPubkey,
          client: _nostrClient,
          onEvent: _handleBlockListEvent,
        );
        _emitChange(
          BlocklistChange(pubkey: blockerPubkey, op: BlocklistOp.blockedUs),
        );
        _notifyChanged();
        Log.info(
          'Detected block from user: ${pubkeyForLogs(blockerPubkey)}',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    } else {
      if (_blockedByOthers.contains(blockerPubkey)) {
        _blockedByOthers.remove(blockerPubkey);
        _emitChange(
          BlocklistChange(pubkey: blockerPubkey, op: BlocklistOp.unblockedUs),
        );
        _notifyChanged();
        Log.info(
          'Detected unblock from user: ${pubkeyForLogs(blockerPubkey)}',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        );
      }
    }
  }

  /// Dispose resources (cancel subscriptions)
  void dispose() {
    // Subscription cleanup would go here if NostrService had unsubscribe method
    _mutualMuteSyncStarted = false;
    _mutualMuteSubscriptionId = null;
    _blockListSyncStarted = false;
    _blockAuthorWatch.clear();
    _muteAuthorWatch.clear();
    unawaited(_stateController.close());
    unawaited(_changesController.close());
  }
}

class _DmHideWrite {
  _DmHideWrite(
    this.peers,
    this.through, {
    this.id,
    this.edge,
    this.freshLocal = false,
  });
  final int? through;
  final String? id;
  final Map<String, dynamic>? edge;
  final bool freshLocal;

  final Set<String> peers;
  Future<bool>? inFlight;
}

/// Watches specific authors' replaceable list events *by author id*.
///
/// The repository discovers that someone blocked or muted us with a
/// `#p = <us>` filter. That filter can only ever match a list that still
/// tags us, so it sees the entry being added but never the replacement that
/// removes it — a lifted block simply stops matching, and no event is
/// delivered. The "they unblocked us" branches in
/// [ContentBlocklistRepository._handleOthersBlockListEvent] and
/// [ContentBlocklistRepository._handleMuteListEvent] were therefore
/// unreachable in production: the blockee kept hiding the other party's DM
/// conversation and profile forever.
///
/// Once an author is known to block or mute us we additionally watch their
/// list by author, which is the only filter their removal event can still
/// match. Authors are kept watched after a lift so later list changes from a
/// known author do not require tearing down and rebuilding the watch again.
class _AuthorListWatch {
  _AuthorListWatch({required int kind, required String label})
    : _kind = kind,
      _label = label;

  final int _kind;
  final String _label;
  final Set<String> _authors = <String>{};

  NostrClient? _boundClient;
  RefusalRetryingSubscription? _subscription;
  String? _subscriptionId;
  int _generation = 0;
  bool _openScheduled = false;

  /// Starts watching [author]'s list. A no-op when already watched.
  void add(
    String author, {
    required NostrClient? client,
    required void Function(Event) onEvent,
  }) {
    if (!_authors.add(author)) return;
    _scheduleOpen(client: client, onEvent: onEvent);
  }

  /// Re-opens the watch against [client].
  ///
  /// Needed when the [NostrClient] is recreated (the old subscription lives
  /// on a disposed client), and when the client only became available after
  /// the first author was already watched.
  void rebind({
    required NostrClient? client,
    required void Function(Event) onEvent,
  }) {
    if (_authors.isEmpty) return;
    _open(client: client, onEvent: onEvent);
  }

  /// Drops every watched author — e.g. on identity change, where "who
  /// blocks us" is meaningless for the new account.
  void clear() {
    _authors.clear();
    _close();
  }

  /// Coalesces a burst of [add] calls into a single subscription.
  ///
  /// The initial relay replay hands us every author who blocks us in quick
  /// succession; opening per author would cost a REQ/CLOSE pair each and
  /// re-deliver the already-watched authors every time. Deferred by a full
  /// event-loop turn rather than a microtask because stream events reach us
  /// one microtask apart, which is exactly what needs collapsing.
  void _scheduleOpen({
    required NostrClient? client,
    required void Function(Event) onEvent,
  }) {
    if (client == null || _openScheduled) return;
    _openScheduled = true;
    Timer.run(() {
      // Cleared by a rebind or clear() that ran before this fired.
      if (!_openScheduled) return;
      _open(client: client, onEvent: onEvent);
    });
  }

  void _open({
    required NostrClient? client,
    required void Function(Event) onEvent,
  }) {
    if (client == null) return;
    _close();

    final id = '$_label-author-watch-${++_generation}';
    try {
      _boundClient = client;
      _subscriptionId = id;
      // A refusal from every relay is retried; any other error is logged
      // rather than escaping to the zone, and the watch is not reopened.
      _subscription = RefusalRetryingSubscription(
        open: () => client.subscribe([
          Filter(authors: _authors.toList(), kinds: [_kind]),
        ], subscriptionId: id),
        onEvent: onEvent,
        onRefused: (reasonCategory, retryIn) => Log.warning(
          'Every relay refused the $_label author watch '
          '(reason=$reasonCategory); retrying in ${retryIn.inSeconds}s',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        ),
        onError: (error) => Log.warning(
          '$_label author watch ended: $error',
          name: 'ContentBlocklistRepository',
          category: LogCategory.system,
        ),
      )..start();

      Log.info(
        'Watching ${_authors.length} $_label author(s) by author id',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    } on Object catch (e) {
      _boundClient = null;
      _subscriptionId = null;
      Log.error(
        'Failed to open $_label author watch: $e',
        name: 'ContentBlocklistRepository',
        category: LogCategory.system,
      );
    }
  }

  void _close() {
    _openScheduled = false;
    unawaited(_subscription?.cancel());
    _subscription = null;

    final id = _subscriptionId;
    final client = _boundClient;
    _subscriptionId = null;
    _boundClient = null;

    if (id != null && client != null) {
      unawaited(client.unsubscribe(id));
    }
  }
}
