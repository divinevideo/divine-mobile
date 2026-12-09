// ABOUTME: Service for consuming Kind 1985 label events from labeler pubkeys
// ABOUTME: Caches labels in memory and checks content warnings for events

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/nostr_event_kinds.dart';
import 'package:openvine/models/moderation_label.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/moderation_account_preferences.dart';
import 'package:openvine/services/moderation_label_history_reader.dart';
import 'package:openvine/services/moderation_label_history_recovery.dart';
import 'package:openvine/services/moderation_label_replay_window.dart';
import 'package:openvine/services/moderation_label_tail_history_proof.dart';
import 'package:openvine/services/moderation_pubkey_resolver.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

export 'package:openvine/models/moderation_label.dart'
    show AIDetectionResult, ModerationLabel;

typedef _LabelerLoad = ({int generation, Future<void> future});

/// Service for subscribing to Kind 1985 label events from labeler pubkeys.
///
/// Maintains an in-memory cache of labels keyed by target (event ID or pubkey).
/// Auto-subscribes to the Divine official labeler on init.
class ModerationLabelService {
  ModerationLabelService({
    required NostrClient nostrClient,
    required AuthService authService,
    required SharedPreferences sharedPreferences,
    AccountPreferenceStore? accountPreferences,
    bool Function()? canQueryRelays,
    ModerationPubkeyResolver? pubkeyResolver,
    int labelerHistoryPageSize = defaultLabelerHistoryPageSize,
    int maxLabelerHistoryPages = defaultMaxLabelerHistoryPages,
    Duration labelerHistoryBudget = defaultLabelerHistoryBudget,
    Duration tailReconnectDelay = defaultTailReconnectDelay,
    Duration tailMaxReconnectDelay = defaultTailMaxReconnectDelay,
  }) : _nostrClient = nostrClient,
       _authService = authService,
       _prefs = sharedPreferences,
       _canQueryRelays = canQueryRelays ?? (() => true),
       _pubkeyResolver = pubkeyResolver ?? ModerationPubkeyResolver(),
       _labelerHistoryPageSize = labelerHistoryPageSize,
       _maxLabelerHistoryPages = maxLabelerHistoryPages,
       _labelerHistoryBudget = labelerHistoryBudget,
       _tailReconnectDelay = tailReconnectDelay,
       _tailMaxReconnectDelay = tailMaxReconnectDelay,
       _accountPreferences = accountPreferences {
    if (accountPreferences != null) {
      _accountBinding = ModerationAccountPreferences(
        preferences: accountPreferences,
        labelersStorageKey: subscribedLabelersStorageKey,
        followingEnabledStorageKey: followingModerationEnabledStorageKey,
        reconcile: _reconcileAccountPreferences,
      );
    }
  }

  final _previewChanges = StreamController<int>.broadcast(sync: true);
  var _previewRevision = 0;
  bool _tailCaughtUp = false;
  bool _tailActive = false;
  final _previewIncompleteHistories = <String>{};
  final _previewHistoryRelays = <String, Set<String>>{};
  final _recoveringHistories = <String>{};
  late final _historyRecovery = ModerationLabelHistoryRecovery(
    reload: _reloadPreviewHistories,
  );
  StreamSubscription<Map<String, RelayConnectionStatus>>?
  _previewRelaySubscription;
  final _previewRequiredRelays = <String>{};
  bool _previewDisconnected = true;
  int _tailAppliedCount = 0;
  int? _tailExpectedCount;
  SubscriptionCoverage? _tailCoverage;
  final _tailHistoryProof = ModerationLabelTailHistoryProof();
  late final _tailReplay = ModerationLabelReplayWindow(
    tolerance: defaultTailReplayTolerance,
    maxDuration: defaultTailReplayMaxDuration,
    onExpired: _onTailReplayExpired,
  );

  void _watchPreviewRelays() {
    if (_disposed || _previewRelaySubscription != null) return;
    void update(Map<String, RelayConnectionStatus> statuses) {
      final wanted = statuses.values
          .where((s) => s.isConfigured)
          .map((s) => s.url)
          .toSet();
      final changed =
          wanted.length != _previewRequiredRelays.length ||
          !wanted.containsAll(_previewRequiredRelays);
      _previewRequiredRelays
        ..clear()
        ..addAll(wanted);
      final disconnected =
          wanted.isEmpty ||
          wanted.any((url) => statuses[url]?.isConnected != true);
      final wasReady = _tailCaughtUp;
      final wasDisconnected = _previewDisconnected;
      _previewDisconnected = disconnected;
      // The SDK invalidates request coverage before a socket replays. A
      // delayed connected-status notification must not erase a new EOSE.
      _updateTailCoverage(_tailGeneration);
      if (changed ||
          wasReady != _tailCaughtUp ||
          disconnected != wasDisconnected) {
        _publishPreviewChange();
      }
    }

    // Read the current coverage without retiring a completed phase merely
    // because its first observer arrived after the stored batch.
    final initial = _nostrClient.relayStatuses;
    _previewRequiredRelays.addAll(
      initial.values.where((s) => s.isConfigured).map((s) => s.url),
    );
    _previewDisconnected =
        _previewRequiredRelays.isEmpty ||
        _previewRequiredRelays.any((url) => initial[url]?.isConnected != true);
    _updateTailCoverage(_tailGeneration);
    _previewRelaySubscription = _nostrClient.relayStatusStream.listen(update);
  }

  // The proof owns required-relay connectivity and request-epoch checks.
  bool get _tailHasCoverage =>
      _tailActive &&
      _tailCoverage != null &&
      _tailHistoryProof.covers(_tailAuthors) &&
      _tailAppliedCount >= _tailCoverage!.deliveredEventCount;

  void _updateTailCoverage(int generation) {
    if (_disposed || generation != _tailGeneration || !_tailActive) return;
    _tailHistoryProof.observe(
      _tailCoverage,
      requiredRelays: _previewRequiredRelays,
      connected: !_previewDisconnected,
    );
    // limit:0 deliberately omitted stored rows. Even an empty/finish EOSE
    // only establishes the live request; each author needs a complete history
    // begun afterward, with that exact request retained throughout the walk.
    if (_tailHistoryProof.beginHistory() != null &&
        _tailHistoryProof.beginRecovery()) {
      _requireFreshHistories(
        _tailAuthors.where(_tailHistoryProof.needsHistory),
        immediately: true,
      );
    }
    final ready = _tailHasCoverage;
    if (ready) {
      _tailReplay.endIfApplied(
        applied: _tailAppliedCount,
        expected: _tailCoverage!.deliveredEventCount,
      );
      _tailReconnectTimer?.cancel();
      _tailReconnectTimer = null;
      _tailReconnectAttempt = 0;
    } else if (_tailCoverage case final coverage?) {
      // Bound pending and uncertified stored answers without extending a window.
      // A pure disconnect is not a new request and must not arm its deadline.
      if (coverage.relays.values.any(
            (relay) =>
                relay.state == SubscriptionRelayCoverageState.pending ||
                relay.state == SubscriptionRelayCoverageState.possiblyCapped ||
                (relay.state == SubscriptionRelayCoverageState.complete &&
                    !relay.storedEventsComplete),
          ) ||
          _tailAppliedCount < coverage.deliveredEventCount) {
        _snapshotTailReplayFloors();
      }
    }
    if (_tailCaughtUp == ready) return;
    _tailCaughtUp = ready;
    _publishPreviewChange();
  }

  Stream<int> get previewChanges => _previewChanges.stream;

  /// Absence of a warning is usable only after all intended histories and
  /// their matching live tail have caught up for this account.
  bool previewLabelsReady({Set<String>? confirmedFollowedPubkeys}) {
    _watchPreviewRelays();
    if (_disposed ||
        _suspended ||
        !_canQueryRelays() ||
        _previewDisconnected ||
        !_loadedPersistedState ||
        !_tailCaughtUp ||
        !_tailActive) {
      return false;
    }
    if (_isFollowingModerationEnabled &&
        (confirmedFollowedPubkeys == null ||
            confirmedFollowedPubkeys.length != _lastFollowedPubkeys.length ||
            !confirmedFollowedPubkeys.containsAll(_lastFollowedPubkeys))) {
      return false;
    }
    final wanted = {
      ..._subscribedLabelers,
      if (_isFollowingModerationEnabled) ..._lastFollowedPubkeys,
    };
    final missing = wanted.where(
      (key) =>
          _loadedLabelers.contains(key) &&
          !(_previewHistoryRelays[key]?.containsAll(_previewRequiredRelays) ??
              false),
    );
    _requireFreshHistories(missing);
    return wanted.every((key) => RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) &&
        wanted.isNotEmpty &&
        _loadedLabelers.containsAll(wanted) &&
        !_previewIncompleteHistories.any(wanted.contains) &&
        _tailAuthors.length == wanted.length &&
        _tailAuthors.containsAll(wanted);
  }

  void _publishPreviewChange() {
    if (!_previewChanges.isClosed) _previewChanges.add(++_previewRevision);
  }

  final AccountPreferenceStore? _accountPreferences;

  /// Set by [suspend] for the length of an account switch.
  bool _suspended = false;
  ModerationAccountPreferences? _accountBinding;
  Stream<void>? get changes => _accountPreferences?.changes;
  Set<String> _lastFollowedPubkeys = {};
  final _followedReconciliation = FollowedLabelerReconciliation();

  Future<void> _reconcileAccountPreferences(
    ModerationAccountPreferenceSnapshot snapshot,
    bool Function() isCurrent,
  ) async {
    if (_disposed || !isCurrent()) return;
    final previous = Set<String>.of(_subscribedLabelers);
    _subscribedLabelers
      ..clear()
      ..addAll(snapshot.labelers)
      ..add(_divineModerationPubkey);
    _isFollowingModerationEnabled = snapshot.followingEnabled;
    _publishPreviewChange();
    for (final removed in previous.difference(_subscribedLabelers)) {
      if (_disposed || !isCurrent()) return;
      if (!_followedLabelers.contains(removed)) await _unloadLabeler(removed);
    }
    if (_disposed || !isCurrent()) return;
    await _syncFollowedLabelersInternal(
      _isFollowingModerationEnabled ? _lastFollowedPubkeys : const <String>[],
      isCurrent: isCurrent,
    );
    if (_disposed || !isCurrent()) return;
    await _syncSubscribedLabelersWithRelays(isCurrent: isCurrent);
  }

  final NostrClient _nostrClient;
  // Retained to preserve constructor compatibility for generated-provider
  // and direct-construction callers while the service does not read auth.
  // ignore: unused_field
  final AuthService _authService;
  final SharedPreferences _prefs;
  final bool Function() _canQueryRelays;
  final ModerationPubkeyResolver _pubkeyResolver;

  /// Page size for the paged labeler-history query.
  ///
  /// The Divine relay advertises `max_limit: 5000`, so an unbounded labeler
  /// query is a full scan that silently truncates past that cap and grows
  /// without limit. Bounding each round-trip and paging backward keeps every
  /// query small enough to settle inside the load timeout — a single query's
  /// breadth is a contributing cause of #8214's timeouts — and removes the
  /// silent truncation, save for the un-pageable remainder of a single second
  /// that alone holds more than a page of labels. #8252.
  static const int defaultLabelerHistoryPageSize = 500;

  final int _labelerHistoryPageSize;

  /// Hard ceiling on labeler-history pages per load.
  ///
  /// A well-behaved relay always ends the walk with a short page or an
  /// unadvanceable cursor, so this never fires in practice. It is a defensive
  /// stop against an untrusted relay that never signals the end — e.g. one that
  /// fabricates events at the requested `until` on every response, which would
  /// otherwise step the cursor backward forever. At the default page size this
  /// still allows 500k events per relay (1000 pages of 500) before
  /// capping. If it is ever hit for a real labeler, that is the signal to move
  /// to persisted labels or per-target queries rather than a cold-start full
  /// scan. #8252.
  static const int defaultMaxLabelerHistoryPages = 1000;

  final int _maxLabelerHistoryPages;

  /// Wall-clock ceiling on one labeler-history walk.
  ///
  /// The page cap bounds pages, not time. Each page carries
  /// `queryEventsDetailed`'s own five-second timeout and the sync loops await
  /// labelers one at a time, so against a connected-but-silent relay a
  /// cap-length walk would hold the shared query path for over an hour while
  /// every later labeler waits behind it. This stops the walk while the app is
  /// still starting up; what arrived is applied and the labeler stays
  /// retryable. It is the stop that fires first in practice — the page cap is
  /// the backstop for a relay that answers quickly and endlessly. #8252.
  static const Duration defaultLabelerHistoryBudget = Duration(seconds: 30);

  final Duration _labelerHistoryBudget;

  /// Delay before re-opening a live tail that dropped, mirroring
  /// `DmRepository`'s gift-wrap reconnect. #8255.
  static const Duration defaultTailReconnectDelay = Duration(seconds: 2);

  /// Maximum delay between attempts to restore the shared labeler tail.
  static const Duration defaultTailMaxReconnectDelay = Duration(minutes: 1);

  /// How far behind an author's newest label the live tail accepts unseen
  /// events. Relays deliver independently, so arrival order is not timestamp
  /// order; this window prevents a faster relay from suppressing a distinct
  /// label delivered later by another relay while keeping replay dedup bounded.
  static const Duration defaultTailReplayTolerance = Duration(minutes: 5);

  /// Longest a stored replay keeps its fixed floors and seen ids. A silent
  /// relay can keep the pool's stored phase open indefinitely.
  static const Duration defaultTailReplayMaxDuration = Duration(minutes: 2);

  final Duration _tailReconnectDelay;
  final Duration _tailMaxReconnectDelay;

  /// SharedPreferences key for subscribed labeler pubkeys.
  ///
  /// Public so `UserDataCleanupService` can clear it by reference rather than
  /// by a copied literal. The literal it copied drifted from this one when the
  /// service was re-created under a new key name, and the account-switch sweep
  /// silently stopped clearing it (#6985).
  static const String subscribedLabelersStorageKey =
      'subscribed_labeler_pubkeys';

  /// SharedPreferences key for using followed accounts as trusted labelers.
  ///
  /// Public for the same reason as [subscribedLabelersStorageKey].
  static const String followingModerationEnabledStorageKey =
      'following_moderation_enabled';

  /// NIP-05 address for the Divine moderation identity.
  static const String divineModerationNip05 = kModerationNip05;

  /// Fallback pubkey when NIP-05 resolution fails — the key pinned in this
  /// build, which is also what the protected-minor gate anchors on.
  static const String fallbackModerationPubkeyHex = kModerationPubkeyHex;

  /// Resolved Divine moderation pubkey (cache → NIP-05 → fallback).
  String _divineModerationPubkey = fallbackModerationPubkeyHex;

  /// The current Divine moderation pubkey (resolved via NIP-05 or fallback).
  String get divineModerationPubkeyHex => _divineModerationPubkey;

  /// Whether the Divine official labeler is currently subscribed.
  bool get isDivineLabelerSubscribed =>
      _subscribedLabelers.contains(_divineModerationPubkey);

  /// Subscribed labelers excluding the built-in Divine labeler.
  Set<String> get customLabelers =>
      _subscribedLabelers.difference({_divineModerationPubkey});

  /// Labels keyed by target event ID.
  final Map<String, List<ModerationLabel>> _labelsByEventId = {};

  /// Labels keyed by target addressable id (`a` tag).
  final Map<String, List<ModerationLabel>> _labelsByAddressableId = {};

  /// Labels keyed by target pubkey.
  final Map<String, List<ModerationLabel>> _labelsByPubkey = {};

  /// Labels keyed by content hash (from `x` tags).
  final Map<String, List<ModerationLabel>> _labelsByHash = {};

  /// Currently subscribed labeler pubkeys.
  final Set<String> _subscribedLabelers = {};

  /// Followed pubkeys currently acting as trusted labelers.
  final Set<String> _followedLabelers = {};

  /// Labelers whose historical labels have already been loaded.
  final Set<String> _loadedLabelers = {};

  /// Labelers currently being loaded from relays.
  final Map<String, _LabelerLoad> _loadingLabelers = {};

  /// Labelers whose load was abandoned because no relay answered.
  ///
  /// Retried when a relay reconnects; see [_scheduleRetryWhenRelayReady].
  final Set<String> _labelersAwaitingRelay = {};

  /// Live while at least one labeler is waiting for a relay to come back.
  StreamSubscription<Map<String, RelayConnectionStatus>>?
  _relayReadyRetrySubscription;

  /// Whether a relay was connected when the latest status was observed.
  ///
  /// A retry is driven only by a disconnected-to-connected transition. Without
  /// this edge detector, any unrelated status update while another relay stayed
  /// connected could re-run every pending labeler's full-history query.
  bool _hadConnectedRelayWhileWaiting = false;

  /// Set by [dispose]; stops an in-flight load from arming a new retry.
  bool _disposed = false;

  /// Bumped whenever a labeler's rows are dropped because the labeler itself
  /// is going away.
  ///
  /// Nothing cancels an awaited page, so an unfollow or a pubkey rotation part
  /// way through a multi-page walk would otherwise be undone by that walk
  /// reapplying its rows and latching the labeler once it finished. A walk
  /// carries the generation it started with and abandons itself when it no
  /// longer matches.
  final Map<String, int> _labelerLoadGenerations = {};

  int _labelerLoadGeneration(String pubkey) =>
      _labelerLoadGenerations[pubkey] ?? 0;

  void _invalidateLabelerLoad(String pubkey) =>
      _labelerLoadGenerations[pubkey] = _labelerLoadGeneration(pubkey) + 1;

  /// Whether a walk started at [generation] may still act on its result.
  bool _isLabelerLoadCurrent(String pubkey, int generation) =>
      !_disposed && _labelerLoadGeneration(pubkey) == generation;

  /// One multiplexed live tail for every loaded trusted labeler.
  StreamSubscription<Event>? _tailSubscription;

  /// Cancels the old stream before opening its replacement.
  Future<void> _tailUpdate = Future<void>.value();

  /// Stable identity of the author set currently carried by the live tail.
  Set<String> _tailAuthors = {};

  /// Invalidates callbacks from a tail intentionally replaced or disposed.
  int _tailGeneration = 0;

  /// Coalesces the many per-labeler loads in one follow-list sync into one REQ.
  int _tailRebuildDeferrals = 0;
  bool _tailRebuildPending = false;

  /// Recent ids retained for deduplication. Older warnings are coalesced by
  /// value instead, so timestamps never reject a newly received warning.
  final Map<String, Map<String, int>> _appliedLabelEventIds = {};

  /// Receipt-bounded timestamps for pruning deduplication ids, never for
  /// restricting the live request or its admission of backdated events.
  final Map<String, int> _tailWatermark = {};

  /// Pending reconnect for the one shared tail. #8255.
  Timer? _tailReconnectTimer;
  int _tailReconnectAttempt = 0;

  /// Whether persisted settings have been loaded.
  bool _loadedPersistedState = false;
  Future<void>? _loadPersistedStateFuture;

  /// Whether followed accounts should act as trusted labelers.
  bool _isFollowingModerationEnabled = false;

  /// Get all subscribed labeler pubkeys.
  Set<String> get subscribedLabelers => Set.unmodifiable(_subscribedLabelers);

  /// Whether followed accounts are enabled as trusted labelers.
  bool get isFollowingModerationEnabled => _isFollowingModerationEnabled;

  /// Initialize by loading persisted labeler subscriptions and subscribing.
  Future<void> initialize() async {
    await ensureLoaded();
    if (_canQueryRelays()) {
      await _refreshModerationPubkey();
    }
    await _syncSubscribedLabelersWithRelays();
  }

  /// Load persisted moderation settings without touching relays or NIP-05.
  Future<void> ensureLoaded() => _ensurePersistedStateLoaded();

  Future<void> _ensurePersistedStateLoaded() {
    if (_loadedPersistedState) return Future<void>.value();
    return _loadPersistedStateFuture ??= _loadPersistedState();
  }

  Future<void> _loadPersistedState() async {
    try {
      // Use cache or fallback only. Remote NIP-05 refresh happens from
      // initialize(), which is called only from relay-ready paths.
      _adoptModerationPubkey(_pubkeyResolver.cached(_prefs));

      final choices = _accountBinding?.current;
      _subscribedLabelers.addAll(
        choices?.labelers ??
            _prefs.getStringList(subscribedLabelersStorageKey) ??
            const <String>[],
      );
      _isFollowingModerationEnabled =
          choices?.followingEnabled ??
          _prefs.getBool(followingModerationEnabledStorageKey) ??
          false;

      // Migrate retired pubkeys if present in stored subscriptions
      await _migrateLegacyPubkey();

      // Always subscribe to Divine labeler
      if (!_subscribedLabelers.contains(_divineModerationPubkey)) {
        _subscribedLabelers.add(_divineModerationPubkey);
      }

      _loadedPersistedState = true;
      _publishPreviewChange();

      Log.info(
        'ModerationLabelService loaded '
        '${_subscribedLabelers.length} labelers '
        '(moderation pubkey: ${pubkeyForLogs(_divineModerationPubkey)})',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    } catch (e) {
      Log.error(
        'Error initializing ModerationLabelService: $e',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    } finally {
      _loadPersistedStateFuture = null;
    }
  }

  Future<void> _syncSubscribedLabelersWithRelays({
    bool Function()? isCurrent,
  }) async {
    await _withDeferredTailRebuild(() async {
      for (final pubkey in _subscribedLabelers.toList()) {
        if (_disposed || (isCurrent != null && !isCurrent())) return;
        if (!_subscribedLabelers.contains(pubkey)) continue;
        await subscribeToLabeler(pubkey);
      }
    });
  }

  /// Subscribe to Kind 1985 events from a labeler pubkey.
  Future<void> subscribeToLabeler(String pubkey) =>
      _ensureLabelerLoaded(pubkey);

  Future<void> _ensureLabelerLoaded(
    String pubkey, {
    bool refresh = false,
  }) async {
    while (refresh || !_loadedLabelers.contains(pubkey)) {
      final generation = _labelerLoadGeneration(pubkey);
      final inFlight = _loadingLabelers[pubkey];
      if (inFlight != null) {
        await inFlight.future;
        final generationChanged =
            inFlight.generation != _labelerLoadGeneration(pubkey);
        final isStillWanted =
            _subscribedLabelers.contains(pubkey) ||
            _followedLabelers.contains(pubkey);
        if (generationChanged && isStillWanted) continue;
        return;
      }

      final future = _subscribeToLabelerInternal(pubkey, generation);
      final load = (generation: generation, future: future);
      _loadingLabelers[pubkey] = load;
      try {
        await future;
      } finally {
        if (_loadingLabelers[pubkey] == load) {
          _loadingLabelers.remove(pubkey);
        }
      }
      return;
    }
  }

  void _requireFreshHistories(
    Iterable<String> pubkeys, {
    bool immediately = false,
  }) {
    final fresh = <String>{};
    for (final pubkey in pubkeys) {
      _previewIncompleteHistories.add(pubkey);
      if (_recoveringHistories.add(pubkey)) {
        _tailHistoryProof.forget(pubkey);
        _invalidateLabelerLoad(pubkey);
        fresh.add(pubkey);
      }
    }
    if (fresh.isNotEmpty) {
      _historyRecovery.request(fresh, immediately: immediately);
    }
  }

  Future<Set<String>> _reloadPreviewHistories(Set<String> pubkeys) async {
    bool wanted(String key) =>
        _subscribedLabelers.contains(key) || _followedLabelers.contains(key);
    if (_disposed) return {};
    if (_suspended || !_canQueryRelays()) return pubkeys.where(wanted).toSet();
    await _withDeferredTailRebuild(() async {
      for (final key in pubkeys) {
        if (_disposed) return;
        if (wanted(key)) await _ensureLabelerLoaded(key, refresh: true);
      }
    });
    return pubkeys.where(wanted).where(_recoveringHistories.contains).toSet();
  }

  Future<LabelerHistoryResult> _loadLabelerHistory(
    String pubkey,
    int generation,
  ) => ModerationLabelHistoryReader(
    readPage: (filters) => _nostrClient.readEvents(
      filters,
      requireAllRelaysSettled: true,
      preserveAllPageEvents: true,
    ),
    pageSize: _labelerHistoryPageSize,
    maxPages: _maxLabelerHistoryPages,
    budget: _labelerHistoryBudget,
  ).read(pubkey, isCurrent: () => _isLabelerLoadCurrent(pubkey, generation));

  Future<void> _subscribeToLabelerInternal(
    String pubkey,
    int generation,
  ) async {
    if (!_canQueryRelays()) {
      Log.debug(
        'Deferring labeler subscription until Nostr session is ready: ${pubkeyForLogs(pubkey)}',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
      return;
    }

    final tailStart = clock.now().millisecondsSinceEpoch ~/ 1000;
    final refreshing = _loadedLabelers.contains(pubkey);
    final historyProof = _tailHistoryProof.beginHistory();
    try {
      final result = await _loadLabelerHistory(pubkey, generation);

      // A final awaited page cannot restore a removed or disposed labeler.
      if (result.stop == LabelerHistoryStop.cancelled ||
          !_isLabelerLoadCurrent(pubkey, generation)) {
        Log.debug(
          'Discarding labeler load for ${pubkeyForLogs(pubkey)}: it was '
          'unloaded or the service was disposed while loading',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
        return;
      }

      final events = result.events;
      final isIncomplete = result.stop == LabelerHistoryStop.incomplete;

      // Recovery augments the existing mirror: an incomplete read cannot
      // erase a known warning, including one delivered while reading history.
      if (!isIncomplete) {
        final previous = _tailWatermark[pubkey] ?? 0;
        _tailWatermark[pubkey] = previous > tailStart ? previous : tailStart;
        _previewHistoryRelays[pubkey] = result.coveredRelays;
      }
      if (refreshing) {
        for (final event in events) {
          _processLabelEvent(event, deduplicateValues: true);
        }
      } else if (events.isNotEmpty || !isIncomplete) {
        _removeLabelsForLabeler(pubkey);
        events.forEach(_processLabelEvent);
      }

      if (isIncomplete) {
        _tailHistoryProof.forget(pubkey);
        // Neither relay flag is set when the walk stopped on its own budget
        // rather than on an unanswered page; that stop logs its own warning.
        final reason = result.noRelays || result.timedOut
            ? 'noRelays: ${result.noRelays}, timedOut: ${result.timedOut}'
            : 'history walk stopped before the relay reported completion, '
                  'see the warning above';
        Log.warning(
          'Labeler load incomplete for ${pubkeyForLogs(pubkey)} '
          '($reason, applied ${events.length} label event(s)); '
          'leaving it unloaded so a later attempt retries',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
        _scheduleRetryWhenRelayReady(pubkey);
        return;
      }

      if (result.completeForPreview &&
          result.coveredRelays.containsAll(_previewRequiredRelays)) {
        _previewIncompleteHistories.remove(pubkey);
      } else {
        _previewIncompleteHistories.add(pubkey);
      }
      // Uncertifiable boundaries keep previews held after a completed walk,
      // without retrying that same successful read forever.
      _recoveringHistories.remove(pubkey);
      _loadedLabelers.add(pubkey);
      final retainedRequest = refreshing && historyProof != null;
      if (retainedRequest && result.completeForPreview) {
        _tailHistoryProof.confirmHistory(
          pubkey,
          historyProof,
          result.coveredRelays,
        );
      }
      // Only a new epoch or cohort needs another completed history walk.
      final changedRequest =
          retainedRequest &&
          (historyProof != _tailHistoryProof.beginHistory() ||
              !result.coveredRelays.containsAll(_previewRequiredRelays));
      if (changedRequest) {
        _previewIncompleteHistories.add(pubkey);
        _recoveringHistories.add(pubkey);
      }
      if (retainedRequest) {
        _updateTailCoverage(_tailGeneration);
        _publishPreviewChange();
      } else {
        await _requestTailRebuild();
      }

      Log.debug(
        'Subscribed to labeler ${pubkeyForLogs(pubkey)}, '
        'loaded ${events.length} label events',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    } catch (e) {
      Log.error(
        'Error subscribing to labeler ${pubkeyForLogs(pubkey)}: $e',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    }
  }

  Set<String> get _wantedLoadedLabelers => Set<String>.of(_loadedLabelers);

  Future<void> _requestTailRebuild({bool urgent = false}) {
    _tailRebuildPending = true;
    if (_tailRebuildDeferrals > 0 && !urgent) return Future<void>.value();

    final next = _tailUpdate.then((_) => _flushTailRebuild());
    _tailUpdate = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        Log.error(
          'Failed to rebuild moderation label tail: $error',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
      },
    );
    return next;
  }

  Future<void> _flushTailRebuild() async {
    while (_tailRebuildPending && !_disposed) {
      _tailRebuildPending = false;
      await _replaceLiveTail();
    }
  }

  Future<void> _withDeferredTailRebuild(Future<void> Function() action) async {
    _tailRebuildDeferrals++;
    try {
      await action();
    } finally {
      _tailRebuildDeferrals--;
      if (_tailRebuildDeferrals == 0 && _tailRebuildPending) {
        await _requestTailRebuild();
      }
    }
  }

  Future<void> _replaceLiveTail() async {
    final generation = ++_tailGeneration;
    _tailHistoryProof.reset();
    _tailReplay.finish();
    _tailCaughtUp = false;
    _tailActive = false;
    _tailAppliedCount = 0;
    _tailExpectedCount = null;
    _tailCoverage = null;
    _publishPreviewChange();
    _tailReconnectTimer?.cancel();
    _tailReconnectTimer = null;
    final previous = _tailSubscription;
    _tailSubscription = null;
    await previous?.cancel();
    if (_disposed || generation != _tailGeneration) return;

    final authors = _wantedLoadedLabelers;
    _tailAuthors = authors;
    if (authors.isEmpty) return;

    _snapshotTailReplayFloors();
    _tailActive = true;
    // Completion must retire the deadline even before a UI asks for readiness.
    _watchPreviewRelays();
    final stream = _nostrClient.subscribe(
      [
        Filter(
          authors: authors.toList(),
          kinds: [NostrEventKinds.label],
          // NIP-01: skip stored replay while retaining every newly received
          // matching event, regardless of its signed creation timestamp.
          limit: 0,
        ),
      ],
      onEose: () => _updateTailCoverage(generation),
      onStoredEventsStart: () {
        if (_disposed || generation != _tailGeneration || !_tailActive) return;
        _snapshotTailReplayFloors();
        _tailCaughtUp = false;
        _tailExpectedCount = null;
        _publishPreviewChange();
      },
      onStoredEventsEnd: (end) {
        if (_disposed || generation != _tailGeneration || !_tailActive) return;
        _tailExpectedCount = end.deliveredEventCount;
        _maybeEndTailReplay();
        _updateTailCoverage(generation);
      },
      onCoverageChanged: (coverage) {
        if (_disposed || generation != _tailGeneration || !_tailActive) return;
        _tailCoverage = coverage;
        _updateTailCoverage(generation);
        if (coverage.relays.values.any(
          (relay) =>
              relay.state == SubscriptionRelayCoverageState.closed ||
              relay.state == SubscriptionRelayCoverageState.authBlocked,
        )) {
          _queueTailReconnect(generation);
        }
      },
    );
    _tailSubscription = stream.listen(
      (event) {
        if (!_disposed && generation == _tailGeneration && _tailActive) {
          _onTailEvent(event);
          _tailAppliedCount++;
          _maybeEndTailReplay();
          _updateTailCoverage(generation);
        }
      },
      onError: (Object error) => _scheduleTailReconnect(generation, error),
      onDone: () => _scheduleTailReconnect(generation),
    );
  }

  void _onTailEvent(Event event) {
    final watermark = _tailWatermark[event.pubkey];
    if (watermark == null || !_tailAuthors.contains(event.pubkey)) return;
    _tailReplay.expireIfNeeded();
    final floor = _tailDedupFloor(event.pubkey, watermark);
    final observedAt = _tailReplay.observedWatermark(event.createdAt);
    if (observedAt > watermark) {
      _tailWatermark[event.pubkey] = observedAt;
      // Retain recent ids; older arrivals still coalesce by warning value.
      final floor = _tailDedupFloor(event.pubkey, observedAt);
      _appliedLabelEventIds[event.pubkey]?.removeWhere((_, createdAt) {
        return createdAt < floor;
      });
    }
    _processLabelEvent(event, deduplicateValues: event.createdAt < floor);
  }

  void _maybeEndTailReplay() {
    // Applying a stored batch does not prove all current requests complete.
    // Only complete current coverage may retire its recovery deadline.
    if (!_tailHasCoverage) return;
    _tailReplay.endIfApplied(
      applied: _tailAppliedCount,
      expected: _tailExpectedCount,
    );
  }

  void _onTailReplayExpired() {
    if (_disposed || !_tailActive) return;
    if (!_tailHistoryProof.beginRecovery()) return;
    _requireFreshHistories(
      _tailAuthors.where(_tailHistoryProof.needsHistory),
    );
    _publishPreviewChange();
  }

  void _snapshotTailReplayFloors() {
    if (!_tailHistoryProof.needsReplayDeadline) return;
    _tailReplay.start({
      for (final key in _tailAuthors)
        if (_tailWatermark[key] != null) key: _tailWatermark[key]!,
    });
  }

  int _tailDedupFloor(String pubkey, int watermark) =>
      _tailReplay.floor(pubkey, watermark);

  void _scheduleTailReconnect(int generation, [Object? error]) {
    if (_disposed || generation != _tailGeneration) return;
    _tailHistoryProof.reset();
    _tailCaughtUp = false;
    _tailActive = false;
    _publishPreviewChange();
    if (_tailReconnectTimer != null || _wantedLoadedLabelers.isEmpty) return;

    final delay = _nextTailReconnectDelay();
    final reason = error == null
        ? 'stream closed'
        : 'subscription error: $error';
    Log.warning(
      'Moderation label tail dropped ($reason)',
      name: 'ModerationLabelService',
      category: LogCategory.system,
    );
    Log.info(
      'Re-subscribing to moderation labels in ${delay.inSeconds}s',
      name: 'ModerationLabelService',
      category: LogCategory.system,
    );

    _queueTailReconnect(generation);
    unawaited(_tailSubscription?.cancel());
    _tailSubscription = null;
  }

  void _queueTailReconnect(int generation) {
    if (_disposed ||
        generation != _tailGeneration ||
        _tailReconnectTimer != null ||
        _wantedLoadedLabelers.isEmpty) {
      return;
    }
    _tailReconnectTimer = Timer(_nextTailReconnectDelay(), () {
      _tailReconnectTimer = null;
      if (_disposed || generation != _tailGeneration) return;
      unawaited(_requestTailRebuild(urgent: true));
    });
    _tailReconnectAttempt++;
  }

  Duration _nextTailReconnectDelay() => boundedLabelRecoveryDelay(
    baseDelay: _tailReconnectDelay,
    maxDelay: _tailMaxReconnectDelay,
    attempt: _tailReconnectAttempt,
  );

  /// Retries unloaded labelers on a disconnected-to-connected transition.
  /// A connected but silent relay waits for that edge rather than retrying in
  /// a tight loop. Preview history recovery has its own bounded retry queue.
  ///
  /// [NostrClient.retryDisconnectedRelays] below dials only relays that are
  /// *not* connected, so it does not re-drive the connected-but-silent case
  /// directly. Its sweep does health-check the connected relays first, though,
  /// and can force an idle one down; with the connection manager's self-heal
  /// that relay comes back, and the status change can re-drive the labeler
  /// above. That path is bounded by the relay's idle timeout, so it cannot
  /// spin the way an inline retry would (#8992).
  void _scheduleRetryWhenRelayReady(String pubkey) {
    // A load already in flight when dispose() ran still completes, and would
    // otherwise arm a subscription nothing is left to cancel.
    if (_disposed) return;
    _labelersAwaitingRelay.add(pubkey);

    if (_relayReadyRetrySubscription != null) return;

    _hadConnectedRelayWhileWaiting = _nostrClient.connectedRelayCount > 0;

    _relayReadyRetrySubscription = _nostrClient.relayStatusStream.listen((
      statuses,
    ) {
      final hasConnectedRelay = statuses.values.any(
        (status) => status.isConnected,
      );
      if (hasConnectedRelay && !_hadConnectedRelayWhileWaiting) {
        _retryLabelersAwaitingRelay();
      } else {
        _hadConnectedRelayWhileWaiting = hasConnectedRelay;
      }
    });

    unawaited(_nostrClient.retryDisconnectedRelays());
  }

  void _retryLabelersAwaitingRelay() {
    final pending = Set<String>.of(_labelersAwaitingRelay);
    _labelersAwaitingRelay.clear();
    unawaited(_relayReadyRetrySubscription?.cancel());
    _relayReadyRetrySubscription = null;
    _hadConnectedRelayWhileWaiting = false;

    if (pending.isEmpty) return;

    Log.info(
      'Retrying ${pending.length} labeler load(s) after a relay connected',
      name: 'ModerationLabelService',
      category: LogCategory.system,
    );

    for (final pubkey in pending) {
      // Back through the public entry point so the loaded gate and the
      // in-flight coalescer both apply, and a retry racing a normal call
      // cannot double-query.
      unawaited(subscribeToLabeler(pubkey));
    }
  }

  /// Add a new labeler and persist.
  Future<void> addLabeler(String pubkey) async {
    final write = _accountPreferences?.captureWrite();
    await _ensurePersistedStateLoaded();
    if (_accountPreferences != null) {
      await write!.write('trusted_labeler/$pubkey', true);
      return;
    }
    _subscribedLabelers.add(pubkey);
    _publishPreviewChange();
    await _saveSubscribedLabelers();
    await subscribeToLabeler(pubkey);
  }

  /// Remove a labeler and clean up.
  Future<void> removeLabeler(String pubkey) async {
    final write = _accountPreferences?.captureWrite();
    await _ensurePersistedStateLoaded();
    // Don't allow removing the built-in Divine labeler
    if (pubkey == _divineModerationPubkey) return;
    if (_accountPreferences != null) {
      await write!.write('trusted_labeler/$pubkey', false);
      return;
    }

    _subscribedLabelers.remove(pubkey);
    _publishPreviewChange();
    await _saveSubscribedLabelers();
    if (!_followedLabelers.contains(pubkey)) {
      await _unloadLabeler(pubkey);
    }
  }

  /// Enable or disable followed accounts as trusted moderation labelers.
  Future<void> setFollowingModerationEnabled(
    bool enabled, {
    Iterable<String> followedPubkeys = const [],
  }) async {
    final write = _accountPreferences?.captureWrite();
    await _ensurePersistedStateLoaded();
    write?.ensureCurrent();
    _lastFollowedPubkeys = followedPubkeys.toSet();
    if (_accountPreferences != null) {
      await write!.write(
        followingModerationEnabledStorageKey,
        enabled,
      );
      return;
    }
    _isFollowingModerationEnabled = enabled;
    _publishPreviewChange();
    await _saveFollowingModerationEnabled();
    await _syncFollowedLabelersInternal(
      enabled ? followedPubkeys : const <String>[],
    );
  }

  /// Sync the currently followed pubkeys that should act as trusted labelers.
  Future<void> syncFollowedLabelers(Iterable<String> followedPubkeys) async {
    _lastFollowedPubkeys = followedPubkeys.toSet();
    _publishPreviewChange();
    await _ensurePersistedStateLoaded();
    if (!_isFollowingModerationEnabled) return;
    await _syncFollowedLabelersInternal(followedPubkeys);
  }

  /// Get content-warning labels for a specific event ID.
  List<ModerationLabel> getContentWarnings(String eventId) {
    return _labelsByEventId[eventId] ?? const [];
  }

  /// Get content-warning labels for a specific addressable id (`a` tag).
  List<ModerationLabel> getContentWarningsByAddressableId(
    String addressableId,
  ) {
    return _labelsByAddressableId[addressableId] ?? const [];
  }

  /// Get content-warning labels for a specific content hash (`x` tag).
  List<ModerationLabel> getContentWarningsByHash(String sha256) {
    return _labelsByHash[sha256] ?? const [];
  }

  /// Get content-warning labels for a specific pubkey (account-level labels).
  List<ModerationLabel> getLabelsForPubkey(String pubkey) {
    return _labelsByPubkey[pubkey] ?? const [];
  }

  /// Get AI detection result for a specific event ID, if available.
  ///
  /// Looks for `ai-generated` labels from subscribed labelers.
  AIDetectionResult? getAIDetectionResult(String eventId) {
    final labels = _labelsByEventId[eventId];
    if (labels == null) return null;

    for (final label in labels) {
      if (label.labelValue == 'ai-generated' && label.confidence != null) {
        return AIDetectionResult(
          score: label.confidence!,
          source: label.source,
          isVerified: label.isVerified,
        );
      }
    }
    return null;
  }

  /// Get AI detection result by content hash (sha256).
  ///
  /// Useful when matching moderation results to videos via their content hash.
  AIDetectionResult? getAIDetectionByHash(String sha256) {
    final labels = _labelsByHash[sha256];
    if (labels == null) return null;

    for (final label in labels) {
      if (label.labelValue == 'ai-generated' && label.confidence != null) {
        return AIDetectionResult(
          score: label.confidence!,
          source: label.source,
          isVerified: label.isVerified,
        );
      }
    }
    return null;
  }

  /// Check if an event has any content-warning labels from subscribed labelers.
  bool hasContentWarning(String eventId) {
    return _labelsByEventId.containsKey(eventId) &&
        _labelsByEventId[eventId]!.isNotEmpty;
  }

  /// Process a Kind 1985 label event and cache its labels.
  void _processLabelEvent(Event event, {bool deduplicateValues = false}) {
    try {
      final tags = event.tags;
      final labelerPubkey = event.pubkey;
      final eventId = event.id;

      if (eventId.isEmpty) {
        Log.warning(
          'Ignoring moderation label without a Nostr event id from '
          '${pubkeyForLogs(labelerPubkey)}',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
        return;
      }

      final watermark = _tailWatermark[labelerPubkey];
      if (watermark != null &&
          event.createdAt >= _tailDedupFloor(labelerPubkey, watermark)) {
        final applied = _appliedLabelEventIds.putIfAbsent(
          labelerPubkey,
          () => <String, int>{},
        );
        if (applied.containsKey(eventId)) return;
        applied[eventId] = event.createdAt;
      }

      final namespaces = <String>{};
      final labels = <PendingModerationLabel>[];
      final eventIds = <String>[];
      final addressableIds = <String>[];
      final pubkeys = <String>[];
      final hashes = <String>[];

      for (final tag in tags) {
        if (tag.length < 2) continue;
        final tagName = tag[0];
        final tagValue = tag[1];

        switch (tagName) {
          case 'L':
            final namespace = PendingModerationLabel.normalizeNamespace(
              tagValue,
            );
            if (namespace != null) {
              namespaces.add(namespace);
            }
          case 'l':
            final metadata = tag.length > 3
                ? ModerationLabelMetadata.tryParse(tag[3])
                : null;
            labels.add(
              PendingModerationLabel(
                value: tagValue,
                namespace: tag.length > 2
                    ? PendingModerationLabel.normalizeNamespace(tag[2])
                    : null,
                metadata: metadata,
              ),
            );
          case 'e':
            eventIds.add(tagValue);
          case 'a':
            addressableIds.add(tagValue);
          case 'p':
            pubkeys.add(tagValue);
          case 'x':
            hashes.add(tagValue);
        }
      }

      for (final pending in labels) {
        if (!pending.isContentWarning(namespaces)) continue;

        for (final eventId in eventIds) {
          _cacheLabel(
            _labelsByEventId,
            eventId,
            pending.toModerationLabel(
              labelerPubkey: labelerPubkey,
              targetEventId: eventId,
            ),
            deduplicate: deduplicateValues,
          );
        }
        for (final addressableId in addressableIds) {
          _cacheLabel(
            _labelsByAddressableId,
            addressableId,
            pending.toModerationLabel(
              labelerPubkey: labelerPubkey,
              targetAddressableId: addressableId,
            ),
            deduplicate: deduplicateValues,
          );
        }
        for (final pubkey in pubkeys) {
          _cacheLabel(
            _labelsByPubkey,
            pubkey,
            pending.toModerationLabel(
              labelerPubkey: labelerPubkey,
              targetPubkey: pubkey,
            ),
            deduplicate: deduplicateValues,
          );
        }
        for (final hash in hashes) {
          _cacheLabel(
            _labelsByHash,
            hash,
            pending.toModerationLabel(labelerPubkey: labelerPubkey),
            deduplicate: deduplicateValues,
          );
        }
      }
      _publishPreviewChange();
    } catch (e) {
      Log.error(
        'Error processing label event: $e',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    }
  }

  void _cacheLabel(
    Map<String, List<ModerationLabel>> cache,
    String target,
    ModerationLabel label, {
    required bool deduplicate,
  }) {
    final labels = cache.putIfAbsent(target, () => []);
    if (!deduplicate || !labels.any(label.hasSameWarningAs)) labels.add(label);
  }

  /// Stops saving labeler subscriptions to the device until [resume]. An
  /// account switch calls this on the outgoing account, whose key refresh
  /// could otherwise save into the keys the next account reads (#8313).
  void suspend() {
    _suspended = true;
    _publishPreviewChange();
  }

  /// Undoes [suspend] after a switch that rolled back.
  void resume() {
    _suspended = false;
    _publishPreviewChange();
  }

  /// Persist subscribed labeler pubkeys.
  Future<void> _saveSubscribedLabelers() async {
    if (_suspended) return;
    try {
      await _prefs.setStringList(
        subscribedLabelersStorageKey,
        _subscribedLabelers.toList(),
      );
    } catch (e) {
      Log.error(
        'Error saving subscribed labelers: $e',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    }
  }

  /// Persist whether followed accounts are trusted moderation sources.
  Future<void> _saveFollowingModerationEnabled() async {
    try {
      await _prefs.setBool(
        followingModerationEnabledStorageKey,
        _isFollowingModerationEnabled,
      );
    } catch (e) {
      Log.error(
        'Error saving following moderation setting: $e',
        name: 'ModerationLabelService',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _syncFollowedLabelersInternal(
    Iterable<String> followedPubkeys, {
    bool Function()? isCurrent,
  }) => _followedReconciliation.reconcile(
    next: followedPubkeys,
    followed: _followedLabelers,
    subscribed: _subscribedLabelers,
    loaded: _loadedLabelers,
    unload: _unloadLabeler,
    subscribe: subscribeToLabeler,
    deferTail: _withDeferredTailRebuild,
    isCurrent: () => !_disposed && (isCurrent?.call() ?? true),
  );

  Future<void> _unloadLabeler(String pubkey) async {
    _tailHistoryProof.forget(pubkey);
    _historyRecovery.remove(pubkey);
    _recoveringHistories.remove(pubkey);
    _previewHistoryRelays.remove(pubkey);
    // Synchronously, before the first await: a walk in flight has to see this
    // the moment the caller decides the labeler is going away.
    _invalidateLabelerLoad(pubkey);
    _tailWatermark.remove(pubkey);
    _removePendingLabelerRetry(pubkey);
    _loadedLabelers.remove(pubkey);
    _previewIncompleteHistories.remove(pubkey);
    _publishPreviewChange();
    _removeLabelsForLabeler(pubkey);
    await _requestTailRebuild();
  }

  void _removePendingLabelerRetry(String pubkey) {
    _labelersAwaitingRelay.remove(pubkey);
    if (_labelersAwaitingRelay.isNotEmpty) return;

    unawaited(_relayReadyRetrySubscription?.cancel());
    _relayReadyRetrySubscription = null;
    _hadConnectedRelayWhileWaiting = false;
  }

  void _removeLabelsForLabeler(String pubkey) {
    // Drop event dedup only with the rows themselves. Recovery merges into
    // the active mirror and retains its current replay window.
    _appliedLabelEventIds.remove(pubkey);
    _labelsByEventId.forEach((_, labels) {
      labels.removeWhere((l) => l.labelerPubkey == pubkey);
    });
    _labelsByPubkey.forEach((_, labels) {
      labels.removeWhere((l) => l.labelerPubkey == pubkey);
    });
    _labelsByHash.forEach((_, labels) {
      labels.removeWhere((l) => l.labelerPubkey == pubkey);
    });
    _labelsByAddressableId.forEach((_, labels) {
      labels.removeWhere((l) => l.labelerPubkey == pubkey);
    });
  }

  /// Adopt [pubkey] as the moderation labeler identity.
  ///
  /// Every path that settles on an identity funnels through here so the pin
  /// check cannot be bypassed by adding a new resolution source. [pubkey] is
  /// expected canonical — both producers ([ModerationPubkeyResolver.cached]
  /// and [ModerationPubkeyResolver.resolve]) return a normalized pubkey.
  void _adoptModerationPubkey(String pubkey) {
    _divineModerationPubkey = pubkey;
    _warnIfPinMismatch(pubkey);
  }

  /// Advisory only: NIP-05 stays authoritative for the labeler identity
  /// (#4948 tier 1), so a divergence from the shipped pin is logged, never
  /// overridden. Without this, a hostile repoint of [divineModerationNip05] is
  /// indistinguishable from an intended rotation in the logs. Fires once per
  /// adoption, so a steady divergence costs one line per session rather than
  /// one per read.
  ///
  /// Both sides are canonical here — [adoptedPubkey] normalized by
  /// [ModerationPubkeyResolver] and the pin as a lowercase constant — so a
  /// case-only variant of the pin stays silent rather than crying wolf.
  void _warnIfPinMismatch(String adoptedPubkey) {
    if (adoptedPubkey == fallbackModerationPubkeyHex) {
      return;
    }
    Log.warning(
      'Moderation pubkey diverges from the key pinned in this build: '
      'adopted ${pubkeyForLogs(adoptedPubkey)}, pinned ${pubkeyForLogs(fallbackModerationPubkeyHex)}. '
      'Expected after an intended rotation; otherwise investigate '
      '$divineModerationNip05 for an unauthorized repoint.',
      name: 'ModerationLabelService',
      category: LogCategory.system,
    );
  }

  Future<void> _refreshModerationPubkey() async {
    final previousPubkey = _divineModerationPubkey;
    final resolvedPubkey = await _pubkeyResolver.resolve(_prefs);
    if (resolvedPubkey == previousPubkey) return;

    _adoptModerationPubkey(resolvedPubkey);
    _subscribedLabelers.remove(previousPubkey);
    _subscribedLabelers.add(resolvedPubkey);
    _publishPreviewChange();
    await _saveSubscribedLabelers();
    await _unloadLabeler(previousPubkey);

    Log.info(
      'Updated moderation labeler from ${pubkeyForLogs(previousPubkey)} to ${pubkeyForLogs(resolvedPubkey)}',
      name: 'ModerationLabelService',
      category: LogCategory.system,
    );
  }

  /// Migrate retired moderation pubkeys out of stored subscriptions.
  ///
  /// Existing users may have a pre-rotation pubkey persisted. Swaps every one
  /// still subscribed for the current resolved pubkey so they follow the right
  /// labeler. Idempotent — runs on every init.
  Future<void> _migrateLegacyPubkey() async {
    final retired = kLegacyModerationPubkeys
        .where(_subscribedLabelers.contains)
        .toList();
    if (retired.isEmpty) return;

    _subscribedLabelers.removeAll(retired);
    _subscribedLabelers.add(_divineModerationPubkey);
    await _saveSubscribedLabelers();

    for (final pubkey in retired) {
      await _unloadLabeler(pubkey);
    }

    Log.info(
      'Migrated moderation labeler from retired pubkey(s) '
      '${retired.map(pubkeyForLogs).join(', ')} to '
      '${pubkeyForLogs(_divineModerationPubkey)}',
      name: 'ModerationLabelService',
      category: LogCategory.system,
    );
  }

  /// Clean up subscriptions.
  void dispose() {
    if (_disposed) return;
    _accountBinding?.close();
    _disposed = true;
    _tailReplay.dispose();
    _historyRecovery.dispose();
    unawaited(_previewRelaySubscription?.cancel());
    _previewRelaySubscription = null;
    _publishPreviewChange();
    unawaited(_previewChanges.close());
    _tailGeneration++;
    unawaited(_relayReadyRetrySubscription?.cancel());
    _relayReadyRetrySubscription = null;
    _labelersAwaitingRelay.clear();
    _hadConnectedRelayWhileWaiting = false;
    _tailReconnectTimer?.cancel();
    _tailReconnectTimer = null;
    unawaited(_tailSubscription?.cancel());
    _tailSubscription = null;
    _tailAuthors = {};
  }
}
