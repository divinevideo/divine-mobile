// ABOUTME: Manages relay configuration, connections, and status for the app.
// ABOUTME: Wraps RelayPool to provide persistence, status streams, clean API.

import 'dart:async';
import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:meta/meta.dart';
import 'package:nostr_client/src/models/relay_add_source.dart';
import 'package:nostr_client/src/models/relay_connection_status.dart';
import 'package:nostr_client/src/models/relay_manager_config.dart';
import 'package:nostr_client/src/models/relay_remove_source.dart';
import 'package:nostr_client/src/relay_redialer.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

/// Normalizes a relay URL into the canonical form used by [RelayManager].
///
/// Accepts explicit `ws://` / `wss://` relay URLs and bare
/// host[:port][/path] values, which are upgraded to `wss://`. Returns `null`
/// for unsupported schemes, malformed URLs, empty hosts, or cleartext
/// non-loopback relays.
String? normalizeRelayUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return null;

  // Validate any explicit scheme BEFORE the bare-host upgrade. Without this
  // gate, `http://attacker.example.com` would slip past the prefix check below
  // and be string-prefixed into `wss://http://attacker.example.com` (a URL
  // whose authority parses as host=`http`, path=`//attacker...` - routed to
  // the wrong host rather than rejected).
  String normalized;
  final initial = Uri.tryParse(trimmed);
  if (initial != null && initial.hasAuthority) {
    final scheme = initial.scheme.toLowerCase();
    if (scheme != 'wss' && scheme != 'ws') return null;
    if (initial.path.startsWith('//')) return null;
    normalized = initial.toString();
  } else {
    if (trimmed.contains('://')) return null;
    normalized = 'wss://$trimmed';
  }

  if (normalized.endsWith('/')) {
    normalized = normalized.substring(0, normalized.length - 1);
  }

  final uri = Uri.tryParse(normalized);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme == 'ws' && !isLoopbackHost(uri.host)) return null;
  return normalized;
}

/// Whether a force-reconnect cycle finished, or was still dialling when the
/// caller stopped waiting.
///
/// The shared cycle keeps running after the deadline, so `stillDialling` is
/// "no answer yet", not "failed".
enum ForceReconnectOutcome {
  /// The cycle finished inside its budget.
  completed,

  /// The caller stopped waiting at the shared deadline while dials were still
  /// open. The cycle keeps running and keeps writing relay status.
  stillDialling,
}

/// {@template relay_manager}
/// Manages relay configuration and connection status.
///
/// Provides:
/// - Configured vs connected relay distinction
/// - Persistence of relay configuration
/// - Reactive status streams for UI binding
/// - Default relay handling
/// - Redials, at growing intervals, for a relay that stays down
///
/// This class wraps [RelayPool] from nostr_sdk and adds app-level
/// functionality like persistence and reactive status updates.
/// {@endtemplate}
class RelayManager {
  /// {@macro relay_manager}
  RelayManager({
    required RelayManagerConfig config,
    required RelayPool relayPool,
    @visibleForTesting Relay Function(String url)? relayFactory,
    RelayDiagnosticsSink? diagnosticsSink,
  }) : _config = config,
       _relayPool = relayPool,
       _relayFactory = relayFactory,
       _diagnosticsSink = diagnosticsSink;

  /// Known-dead relays that should never be added.
  ///
  /// These relays have DNS failures or are permanently offline.
  /// Adding them causes connection errors and degrades UX.
  /// Users may have these in their NIP-65 relay lists, so we filter them out.
  static const Set<String> _blockedRelayHosts = {
    'index.coracle.social', // DNS dead since ~2024
  };

  /// Check if a relay URL is blocked
  static bool _isBlockedRelay(String url) {
    try {
      final uri = Uri.parse(url);
      return _blockedRelayHosts.contains(uri.host);
    } on FormatException {
      return false;
    }
  }

  /// Whether [url] is admissible under the configured environment lock.
  ///
  /// Returns false for malformed URLs. When `config.allowedRelayHost` is set,
  /// only relays whose host equals it are admitted (non-production lock);
  /// when null, any valid relay is admitted (production). This is the single
  /// source of truth for the rule — callers that bypass [addRelay] (e.g.
  /// one-off `tempRelays` in `NostrClient`) consult it directly.
  bool isRelayAllowed(String url) {
    final normalized = normalizeRelayUrl(url);
    if (normalized == null) return false;
    final allowedHost = _config.allowedRelayHost;
    if (allowedHost == null) return true;
    return Uri.parse(normalized).host == allowedHost;
  }

  final RelayManagerConfig _config;
  final RelayPool _relayPool;
  final Relay Function(String url)? _relayFactory;
  final RelayDiagnosticsSink? _diagnosticsSink;

  /// The sink relay diagnostics are filed through, or null when none was
  /// injected.
  ///
  /// Exposed so `NostrClient` can file the one line a read owes when the
  /// relay pool never saw it — the client and this manager are handed the
  /// same sink, so routing the client's line elsewhere would split one
  /// diagnostic channel into two.
  RelayDiagnosticsSink? get diagnosticsSink => _diagnosticsSink;

  /// Configured relay URLs (user's list, persisted)
  final List<String> _configuredRelays = [];

  /// Relay URLs the user explicitly removed.
  final Set<String> _userRemovedRelays = {};

  /// Status for each relay
  final Map<String, RelayConnectionStatus> _relayStatuses = {};

  /// The connection attempt in flight for each relay, shared by every caller
  /// that asks for that relay while it runs (#8991).
  final Map<String, _RelayDial> _dials = {};

  /// Redials relays that stay down while nothing else asks for them.
  late final _redialer = RelayRedialer(
    dial: _redialDroppedRelay,
    canDial: _config.canRedial,
  );

  /// Stream controller for status updates
  final _statusController =
      StreamController<Map<String, RelayConnectionStatus>>.broadcast();

  StreamSubscription<String>? _relayStatusSubscription;

  /// Whether the manager has been initialized
  bool _initialized = false;

  bool _relaysLoaded = false;
  bool _pendingConfigurationSave = false;

  /// Whether [dispose] has run.
  bool _disposed = false;

  /// Whether persisted user-removal intent has been loaded.
  bool _userRemovedRelaysLoaded = false;

  /// In-flight load of persisted user-removal intent.
  Future<void>? _userRemovedRelaysLoadFuture;

  // ---------------------------------------------------------------------------
  // Public Getters
  // ---------------------------------------------------------------------------

  /// The environment default relay URL.
  String get defaultRelayUrl => _config.defaultRelayUrl;

  /// List of relay URLs the user has configured.
  List<String> get configuredRelays => List.unmodifiable(_configuredRelays);

  /// List of relay URLs currently connected
  ///
  /// Uses the internal status tracking which is updated synchronously after
  /// successful connection
  List<String> get connectedRelays {
    return _configuredRelays.where((url) {
      final status = _relayStatuses[url];
      return status != null && status.isConnected;
    }).toList();
  }

  /// Number of configured relays
  int get configuredRelayCount => _configuredRelays.length;

  /// Number of connected relays
  int get connectedRelayCount => connectedRelays.length;

  /// Whether at least one relay is connected
  bool get hasConnectedRelay => connectedRelayCount > 0;

  /// Whether an active publish needs to recover a dormant writer.
  bool get needsBackgroundPublishRecovery =>
      (_publishSpareDials.isNotEmpty ||
          _configuredRelays.any(_isSuspendedWriter)) &&
      !_hasConnectedWriter;

  /// Whether an eligible writable socket already has a handshake underway.
  bool get hasWritableRelayConnecting => _configuredRelays.any((url) {
    if (_relayPool.isConnectionSuspended(url)) return false;
    final relay = _relayPool.getRelay(url);
    return relay != null &&
        relay.relayStatus.writeAccess &&
        relay.isSocketConnecting;
  });

  /// Stream of relay status updates for UI binding
  Stream<Map<String, RelayConnectionStatus>> get statusStream =>
      _statusController.stream;

  /// Current status map (snapshot)
  Map<String, RelayConnectionStatus> get currentStatuses =>
      Map.unmodifiable(_relayStatuses);

  /// Whether the manager has been initialized
  bool get isInitialized => _initialized;

  /// Whether [configuredRelays] holds the relays saved on this device.
  ///
  /// True before [isInitialized], which also waits for their connections.
  bool get hasLoadedRelays => _relaysLoaded;

  /// Ensure the user-removal intent ledger has been loaded from storage.
  ///
  /// Idempotent: concurrent callers share a single storage read, and later
  /// calls return immediately once the ledger is loaded.
  ///
  /// [addRelay], [removeRelay], [isUserRemovedRelay] and [initialize] already
  /// await this internally, so suppression is correct without it. Use it only
  /// to warm the ledger ahead of those calls, or to surface a storage read
  /// failure at a point the caller chooses.
  Future<void> ensureUserRemovedRelaysLoaded() =>
      _ensureUserRemovedRelaysLoaded();

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Initialize the relay manager
  ///
  /// Loads persisted relay configuration and connects to all configured relays.
  /// If no relays are persisted, uses the default relay.
  Future<void> initialize() async {
    if (_initialized) {
      _log('Already initialized');
      return;
    }

    _log('Initializing RelayManager');

    final storage = _config.storage;
    if (storage != null) {
      await _ensureUserRemovedRelaysLoaded();

      final savedRelays = await storage.loadRelays();
      // Normalize loaded relays and filter out blocked, duplicate, invalid,
      // disallowed, or user-suppressed relays.
      var blockedCount = 0;
      var droppedCount = 0;
      var userRemovedCount = 0;
      for (final url in savedRelays) {
        final normalized = normalizeRelayUrl(url);
        if (normalized == null) {
          // URL is malformed or now disallowed by the loopback gate
          // (#3362). Drop it from the in-memory list and re-save below so
          // the entry doesn't linger in storage forever.
          droppedCount++;
          continue;
        }
        if (_isBlockedRelay(normalized)) {
          blockedCount++;
          continue;
        }
        if (!isRelayAllowed(normalized)) {
          // Persisted from another environment (e.g. a production relay
          // saved before switching to staging). Drop and re-save below.
          droppedCount++;
          continue;
        }
        if (_userRemovedRelays.contains(normalized)) {
          userRemovedCount++;
          continue;
        }
        if (!_configuredRelays.contains(normalized)) {
          _configuredRelays.add(normalized);
        }
      }
      if (blockedCount > 0) {
        _log('Filtered $blockedCount blocked relays from storage');
      }
      if (droppedCount > 0) {
        _log('Filtered $droppedCount invalid relay URLs from storage');
      }
      if (userRemovedCount > 0) {
        _log('Filtered $userRemovedCount user-removed relays from storage');
      }
      if (blockedCount > 0 || droppedCount > 0 || userRemovedCount > 0) {
        _pendingConfigurationSave = true;
      }
      // Include additions before startup and any that finish during the save.
      while (_pendingConfigurationSave) {
        _pendingConfigurationSave = false;
        await storage.saveRelays(_configuredRelays);
        _log('Saved merged relay list to storage');
      }
      _log('Loaded ${_configuredRelays.length} relays from storage');
    }

    // Add the environment default unless the user explicitly removed it.
    final normalizedDefault = normalizeRelayUrl(_config.defaultRelayUrl);
    if (normalizedDefault != null &&
        isRelayAllowed(normalizedDefault) &&
        !_userRemovedRelays.contains(normalizedDefault) &&
        !_configuredRelays.contains(normalizedDefault)) {
      _configuredRelays.insert(0, normalizedDefault);
      _log('Added default relay: $normalizedDefault');
    }

    _relaysLoaded = true;

    // Initialize status for all configured relays
    for (final url in _configuredRelays) {
      _relayStatuses[url] = RelayConnectionStatus.disconnected(
        url,
        isDefault: url == normalizedDefault,
      );
    }

    _relayStatusSubscription ??= _relayPool.connectionStatusChanges.listen(
      _syncStatusFromRelayPool,
    );
    await _connectToConfiguredRelays();

    _initialized = true;
    _notifyStatusChange();
    _log('RelayManager initialized with ${_configuredRelays.length} relays');
  }

  // ---------------------------------------------------------------------------
  // Relay Management
  // ---------------------------------------------------------------------------

  /// Add a relay to the configuration and connect to it
  ///
  /// Returns true if the relay was added and connected successfully.
  /// Returns false if the relay URL is invalid, blocked, or already configured.
  Future<bool> addRelay(
    String url, {
    RelayAddSource source = RelayAddSource.automatic,
  }) async {
    await _ensureUserRemovedRelaysLoaded();

    final normalizedUrl = normalizeRelayUrl(url);

    if (normalizedUrl == null) {
      _log('Invalid relay URL: $url', level: RelayDiagnosticLevel.warning);
      return false;
    }

    // Block known-dead relays
    if (_isBlockedRelay(normalizedUrl)) {
      _log(
        'Blocked dead relay: $normalizedUrl',
        relayUrl: normalizedUrl,
        level: RelayDiagnosticLevel.warning,
      );
      return false;
    }

    // Reject relays outside the configured environment host.
    if (!isRelayAllowed(normalizedUrl)) {
      _log(
        'Relay not allowed in this environment: $normalizedUrl',
        relayUrl: normalizedUrl,
        level: RelayDiagnosticLevel.warning,
      );
      return false;
    }

    if (source == RelayAddSource.automatic &&
        _userRemovedRelays.contains(normalizedUrl)) {
      _log(
        'Skipping user-removed automatic relay: $normalizedUrl',
        relayUrl: normalizedUrl,
      );
      return false;
    }

    if (source == RelayAddSource.user) {
      await _clearUserRemovedRelay(normalizedUrl);
    }

    if (_configuredRelays.contains(normalizedUrl)) {
      _log(
        'Relay already configured: $normalizedUrl',
        relayUrl: normalizedUrl,
      );
      return false;
    }

    _log('Adding relay: $normalizedUrl', relayUrl: normalizedUrl);

    // Add to configured list
    _configuredRelays.add(normalizedUrl);

    // Initialize status
    _relayStatuses[normalizedUrl] = RelayConnectionStatus.connecting(
      normalizedUrl,
    );
    _notifyStatusChange();

    final success = await _dial(
      normalizedUrl,
      failureMessage: 'Failed to connect',
    );
    _notifyStatusChange();

    // Persist configuration
    await _saveConfiguration();

    return success;
  }

  /// Remove a relay from the configuration
  ///
  /// Returns true if the relay was removed.
  /// Returns false if the relay URL is invalid or not configured.
  Future<bool> removeRelay(
    String url, {
    required RelayRemoveSource source,
  }) async {
    await _ensureUserRemovedRelaysLoaded();

    final normalizedUrl = normalizeRelayUrl(url);

    if (normalizedUrl == null) {
      _log('Invalid relay URL: $url', level: RelayDiagnosticLevel.warning);
      return false;
    }

    if (!_configuredRelays.contains(normalizedUrl)) {
      _log(
        'Relay not configured: $normalizedUrl',
        relayUrl: normalizedUrl,
        level: RelayDiagnosticLevel.warning,
      );
      return false;
    }

    _log('Removing relay: $normalizedUrl', relayUrl: normalizedUrl);

    // Release anyone waiting on its dial, then tear the relay down.
    _releaseDial(normalizedUrl);
    _redialer.forget(normalizedUrl);
    _relayPool.remove(normalizedUrl);

    // Remove from configured list and statuses
    _configuredRelays.remove(normalizedUrl);
    _relayStatuses.remove(normalizedUrl);

    // Before the first wait, or an automatic add could bring the relay back.
    final removedByUser = source == RelayRemoveSource.user;
    if (removedByUser) _userRemovedRelays.add(normalizedUrl);

    // Persist configuration
    await _saveConfiguration();
    if (removedByUser) await _saveUserRemovedRelays();

    _notifyStatusChange();
    return true;
  }

  /// Check if a relay URL is configured
  bool isRelayConfigured(String url) {
    final normalizedUrl = normalizeRelayUrl(url);
    return normalizedUrl != null && _configuredRelays.contains(normalizedUrl);
  }

  /// Check if a relay URL is currently suppressed by user-removal intent.
  Future<bool> isUserRemovedRelay(String url) async {
    await _ensureUserRemovedRelaysLoaded();
    final normalizedUrl = normalizeRelayUrl(url);
    return normalizedUrl != null && _userRemovedRelays.contains(normalizedUrl);
  }

  /// Check if a relay is currently connected
  bool isRelayConnected(String url) {
    final normalizedUrl = normalizeRelayUrl(url);
    if (normalizedUrl == null) return false;

    final status = _relayStatuses[normalizedUrl];
    return status?.isConnected ?? false;
  }

  /// Get the status of a specific relay
  RelayConnectionStatus? getRelayStatus(String url) {
    final normalizedUrl = normalizeRelayUrl(url);
    if (normalizedUrl == null) return null;
    return _relayStatuses[normalizedUrl];
  }

  // ---------------------------------------------------------------------------
  // Per-Relay SDK Counters
  // ---------------------------------------------------------------------------

  /// Returns per-relay counters from the SDK's [RelayStatus].
  ///
  /// These are the actual per-relay statistics tracked by the SDK:
  /// - `eventsReceived`: events received from this specific relay
  /// - `queriesSent`: queries/subscriptions sent to this specific relay
  /// - `errors`: error count for this specific relay
  Map<String, ({int eventsReceived, int queriesSent, int errors})>
  getRelayPoolCounters() {
    final result =
        <String, ({int eventsReceived, int queriesSent, int errors})>{};
    for (final url in _configuredRelays) {
      final relay = _relayPool.getRelay(url);
      if (relay != null) {
        result[url] = (
          eventsReceived: relay.relayStatus.noteReceived,
          queriesSent: relay.relayStatus.queryNum,
          errors: relay.relayStatus.error,
        );
      }
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Reconnection
  // ---------------------------------------------------------------------------

  /// Aggregate bound on how long a caller waits for one reconnect sweep or
  /// [forceReconnectAll] cycle.
  ///
  /// Parallelising already bounds a healthy sweep at roughly one connect
  /// (a 10s handshake timeout plus a 2s orphan close), but nothing below here
  /// bounds an unhealthy one: this sweep dials through `relay.connect()`,
  /// which passes no deadline and so never reaches the send-path reconnect
  /// budget. This is the outer stop, so a wedged host cannot hold a DM send's
  /// inbox lookup open indefinitely (#7091) — it releases the waiter only,
  /// and late dials keep running.
  @visibleForTesting
  static Duration reconnectSweepBudget = const Duration(seconds: 15);

  /// Reconnects disconnected relays and checks connected relays for health.
  ///
  /// Concurrent callers share the underlying sweep for the full lifetime of
  /// its dials. Each caller stops waiting at the sweep's original aggregate
  /// deadline, while late dial results continue updating their own relay
  /// status (#7091). A relay that is already being dialled is joined rather
  /// than redialled, so no sweep opens a second socket to it (#8991).
  Future<void> retryDisconnectedRelays({
    bool forPublish = false,
    Duration? publishBudget,
  }) async {
    final retry = _retryUnsuspendedRelays();
    if (!forPublish || !needsBackgroundPublishRecovery) return retry;

    final budget = publishBudget != null && publishBudget < reconnectSweepBudget
        ? publishBudget
        : reconnectSweepBudget;
    final deadline = clock.now().add(budget);
    final recovery = _recoverSuspendedWriter(deadline);
    // Either path may provide the first writer. An unsuccessful sweep must
    // leave the other path the rest of the caller's reconnect budget.
    await _waitUntil(
      Future.any([
        retry.then((_) async {
          if (!_hasConnectedWriter) await recovery;
        }),
        recovery.then((connected) async {
          if (!connected) await retry;
        }),
      ]),
      deadline,
      'Publish reconnect',
    );
  }

  final _publishSpareDials = <String, Future<bool>>{};
  int _suspensionGeneration = 0;

  bool get _hasConnectedWriter => _relayPool.activeRelays().any(
    (relay) =>
        _configuredRelays.contains(relay.url) && relay.relayStatus.writeAccess,
  );

  bool _isSuspendedWriter(String url) =>
      _relayPool.isConnectionSuspended(url) &&
      _relayPool.getRelay(url)?.relayStatus.writeAccess == true;

  /// Wakes the configured sockets named by an ordinary publish.
  ///
  /// Returns the targets owned by this recovery so the caller does not open
  /// a temporary socket for the same URL while the configured dial is active.
  Future<Set<String>> recoverSuspendedPublishTargets(
    Iterable<String> targets,
  ) async {
    final handled = <String>{};
    final dials = <Future<bool>>[];
    final deadline = clock.now().add(reconnectSweepBudget);
    for (final target in targets) {
      final url = normalizeRelayUrl(target);
      if (url == null || !_configuredRelays.contains(url)) continue;
      final suspended = _relayPool.isConnectionSuspended(url);
      final dial = _publishSpareDials[url];
      if (!suspended && dial == null) continue;
      handled.add(target);
      if (dial != null || _isSuspendedWriter(url)) {
        dials.add(
          _publishSpareDials.putIfAbsent(
            url,
            () => _dialSuspendedWriter(url),
          ),
        );
      }
    }
    if (dials.isNotEmpty) {
      await _waitUntil(
        Future.wait(dials),
        deadline,
        'Targeted publish reconnect',
      );
    }
    return handled;
  }

  Future<bool> _recoverSuspendedWriter(DateTime deadline) async {
    // A promoted writer is no longer suspended. Concurrent publishes still
    // join its dial before opening another spare.
    final candidates = [
      ..._publishSpareDials.keys,
      ..._configuredRelays.where(_isSuspendedWriter),
    ];
    for (var index = 0; index < candidates.length; index++) {
      if (_hasConnectedWriter) return true;
      final remaining = deadline.difference(clock.now());
      if (_disposed || remaining <= Duration.zero) break;
      final url = candidates[index];
      var dial = _publishSpareDials[url];
      if (dial == null) {
        if (!_isSuspendedWriter(url)) continue;
        dial = _dialSuspendedWriter(url);
        _publishSpareDials[url] = dial;
      }
      // Give each remaining candidate a chance within the one deadline. A
      // late dial still owns its socket and is shared by subsequent callers.
      if (await dial.timeout(
        remaining ~/ (candidates.length - index),
        onTimeout: () => false,
      )) {
        return true;
      }
    }
    return _hasConnectedWriter;
  }

  Future<bool> _dialSuspendedWriter(String url) async {
    final generation = _suspensionGeneration;
    final dial = _dial(
      url,
      failureMessage: 'Publish relay reconnection failed',
    );
    final replacement = _relayPool.getRelay(url);
    try {
      final connected = await dial;
      // Replacing the socket released its suspension. If it refused the
      // active write, leave it dormant for ordinary background retries.
      if (!connected &&
          generation == _suspensionGeneration &&
          !_disposed &&
          replacement != null) {
        _relayPool.suspendIdleConnection(replacement);
      }
      return connected;
    } finally {
      final _ = _publishSpareDials.remove(url);
      _notifyStatusChange();
    }
  }

  Future<void> _retryUnsuspendedRelays() {
    final inFlight = _retryInFlight;
    if (inFlight != null) return _waitForRetrySweep(inFlight);
    _retryDeadline = clock.now().add(reconnectSweepBudget);
    final sweep = _runRetrySweep();
    late final Future<void> tracked;
    tracked = sweep.whenComplete(() {
      if (identical(_retryInFlight, tracked)) {
        _retryInFlight = null;
        _retryDeadline = null;
      }
    });
    _retryInFlight = tracked;
    return _waitForRetrySweep(tracked);
  }

  Future<void>? _retryInFlight;
  DateTime? _retryDeadline;

  Future<void> _waitForRetrySweep(Future<void> sweep) async {
    final deadline = _retryDeadline;
    if (deadline == null) return sweep;
    // The retry sweep has no caller that reports an outcome, so its result is
    // deliberately dropped here rather than widened through that path too.
    await _waitUntil(sweep, deadline, 'Reconnect sweep');
  }

  /// Waits for [work] until [deadline]. Work still running afterwards keeps
  /// going and keeps writing its relays' status.
  ///
  /// Returns whether [work] finished inside the deadline. Callers that report
  /// an outcome need that: an expired deadline and a finished cycle both leave
  /// this future completing normally, and treating the first as the second
  /// tells the user the reconnect failed while it is still succeeding.
  Future<ForceReconnectOutcome> _waitUntil(
    Future<void> work,
    DateTime deadline,
    String label,
  ) async {
    final remaining = deadline.difference(clock.now());
    try {
      await work.timeout(remaining.isNegative ? Duration.zero : remaining);
      return ForceReconnectOutcome.completed;
    } on TimeoutException {
      _log(
        '$label exceeded ${reconnectSweepBudget.inSeconds}s; '
        'hosts still dialling remain in flight',
      );
      return ForceReconnectOutcome.stillDialling;
    }
  }

  Future<void> _runRetrySweep() async {
    _log('Retrying disconnected relays');

    // First, check health of all "connected" relays to detect dead connections
    _checkRelayHealth();

    // A relay with a dial in flight is joined and one the SDK is reconnecting
    // is left alone: redialling either tears its socket down mid-handshake
    // and opens a second one (#8991).
    final attempts = <Future<bool>>[];
    for (final url in List<String>.from(_configuredRelays)) {
      if (_relayPool.isConnectionSuspended(url)) continue;
      final running = _dials[url];
      if (running != null) {
        attempts.add(running.result.future);
        continue;
      }
      final status = _relayStatuses[url];
      if (status == null || status.isConnected || _isSocketConnecting(url)) {
        continue;
      }
      attempts.add(_dial(url, failureMessage: 'Reconnection failed'));
    }
    _notifyStatusChange();

    // Connect in PARALLEL, as _connectToConfiguredRelays already does for the
    // startup path. Each result owns only its relay's status: the aggregate
    // caller deadline must not turn unresolved dials into failures, and a dial
    // that succeeds after that deadline is still the live pooled connection.
    await Future.wait(
      attempts.map((attempt) async {
        await attempt;
        _notifyStatusChange();
      }),
    );
  }

  /// Marks relays the SDK reports unhealthy as disconnected.
  ///
  /// With the default `WebSocketConfig` this only catches a socket that is no
  /// longer connected: native sockets close themselves on a missed pong, and
  /// the idle check that also failed silently dead ("zombie") connections
  /// runs only when `WebSocketConfig.idleTimeout` is set.
  void _checkRelayHealth() {
    for (final url in _configuredRelays) {
      // A socket still being dialled fails its health check by definition, and
      // demoting it gets the socket torn down mid-handshake (#8991).
      if (_dials.containsKey(url) || _isSocketConnecting(url)) continue;
      final relay = _relayPool.getRelay(url);
      if (relay == null) continue;

      // Check if the relay supports health checks (RelayBase)
      if (relay is RelayBase) {
        final healthy = relay.checkHealth();
        if (!healthy) {
          _log(
            'Relay failed health check, marking as disconnected',
            relayUrl: url,
            level: RelayDiagnosticLevel.warning,
          );
          _updateRelayStatus(url, RelayState.disconnected);
        }
      }
    }
  }

  /// Dials [url] for [_redialer]; false when it is already being dialled.
  bool _redialDroppedRelay(String url) {
    if (_dials.containsKey(url) || _isSocketConnecting(url)) return false;
    _log('Redialling a relay that stayed down', relayUrl: url);
    final attempt = _dial(url, failureMessage: 'Reconnection failed');
    _notifyStatusChange();
    unawaited(
      attempt.then(
        (_) => _notifyStatusChange(),
        onError: (Object error, StackTrace stackTrace) => _diagnose(
          message: 'Relay redial threw',
          relayUrl: url,
          level: RelayDiagnosticLevel.error,
          error: error,
          stackTrace: stackTrace,
        ),
      ),
    );
    return true;
  }

  /// Whether the pooled socket for [url] is mid-handshake, as it is while the
  /// SDK reconnects it on its own.
  bool _isSocketConnecting(String url) {
    final relay = _relayPool.getRelay(url);
    return relay is RelayBase &&
        relay.relayStatus.connected == ClientConnected.connecting;
  }

  /// Suspends spare relay sockets after the app has been backgrounded, and
  /// stops redialling relays that are down.
  void suspendIdleRelayConnections() {
    if (_disposed) return;
    _suspensionGeneration++;
    _redialer.pause();
    final defaultUrl = normalizeRelayUrl(_config.defaultRelayUrl);
    final writableRelay = _relayPool
        .activeRelays()
        .where(
          (relay) =>
              _configuredRelays.contains(relay.url) &&
              relay.relayStatus.writeAccess,
        )
        .firstOrNull;
    // All sockets may be down during a network handover. Keep one
    // configured writable relay eligible to recover without a foreground.
    final writableUrl =
        writableRelay?.url ??
        _configuredRelays.where((url) {
          return _relayPool.getRelay(url)?.relayStatus.writeAccess ?? true;
        }).firstOrNull;
    _relayPool.suspendIdleConnections(retainUrls: {?defaultUrl, ?writableUrl});
  }

  /// Releases background suspension before the normal foreground reconnect.
  void resumeIdleRelayConnections() {
    _suspensionGeneration++;
    if (_disposed) return;
    _redialer.resume();
    if (!_relayPool.resumeConnections()) return;
    // A running background sweep excluded the suspended relays. Its result
    // cannot satisfy the next foreground redial.
    _forceCycleDeadline = null;
  }

  /// Redials every configured relay on a fresh socket, replacing any dial in
  /// flight.
  ///
  /// Use this when WebSocket connections may have been silently dropped
  /// (e.g., after app backgrounding). Concurrent callers share one cycle and
  /// stop waiting at its [reconnectSweepBudget] deadline; a call after that
  /// deadline starts a new cycle, which replaces any dial still hanging.
  ///
  /// Returns [ForceReconnectOutcome.completed] only when the cycle actually
  /// finished. A caller joining shortly before the shared deadline gets
  /// [ForceReconnectOutcome.stillDialling] instead of a normal completion it
  /// would otherwise read as "the reconnect is done and nothing connected".
  Future<ForceReconnectOutcome> forceReconnectAll() {
    final running = _forceCycle;
    final runningDeadline = _forceCycleDeadline;
    if (running != null &&
        runningDeadline != null &&
        clock.now().isBefore(runningDeadline)) {
      return _waitUntil(running, runningDeadline, 'Force reconnect');
    }
    final deadline = clock.now().add(reconnectSweepBudget);
    late final Future<void> cycle;
    cycle = _runForceReconnect().whenComplete(() {
      if (identical(_forceCycle, cycle)) {
        _forceCycle = null;
        _forceCycleDeadline = null;
      }
    });
    _forceCycle = cycle;
    _forceCycleDeadline = deadline;
    return _waitUntil(cycle, deadline, 'Force reconnect');
  }

  Future<void>? _forceCycle;
  DateTime? _forceCycleDeadline;
  int _forceCycleCount = 0;

  Future<void> _runForceReconnect() async {
    _log('Force reconnecting all relays');
    final cycle = ++_forceCycleCount;
    _configuredRelays.forEach(_redialer.restart);
    final attempts = [
      for (final url in List<String>.from(_configuredRelays))
        if (!_relayPool.isConnectionSuspended(url))
          _dial(
            url,
            supersede: true,
            failureMessage: 'Force reconnection failed',
          ).then(
            (success) =>
                _logForceReconnect(url, connected: success, cycle: cycle),
          ),
    ];
    _notifyStatusChange();
    await Future.wait(attempts);
    _notifyStatusChange();
  }

  void _logForceReconnect(
    String url, {
    required bool connected,
    required int cycle,
  }) {
    // A relay released by removal or dispose did not fail, and a cycle that a
    // later one replaced leaves the report to that one.
    if (_disposed ||
        cycle != _forceCycleCount ||
        !_configuredRelays.contains(url)) {
      return;
    }
    if (connected) {
      _log('Force reconnected', relayUrl: url);
    } else {
      _log(
        'Force reconnection failed',
        relayUrl: url,
        level: RelayDiagnosticLevel.warning,
      );
    }
  }

  /// Reconnect to a specific relay
  Future<bool> reconnectRelay(String url) async {
    final normalizedUrl = normalizeRelayUrl(url);
    if (normalizedUrl == null || !_configuredRelays.contains(normalizedUrl)) {
      return false;
    }

    _log('Reconnecting to relay', relayUrl: normalizedUrl);

    _redialer.restart(normalizedUrl);
    // The caller asked for a new socket, so a dial in flight is replaced.
    final attempt = _dial(
      normalizedUrl,
      supersede: true,
      failureMessage: 'Reconnection failed',
    );
    _notifyStatusChange();
    final success = await attempt;
    _notifyStatusChange();
    return success;
  }

  // ---------------------------------------------------------------------------
  // Disposal
  // ---------------------------------------------------------------------------

  /// Dispose of resources
  Future<void> dispose() async {
    _log('Disposing RelayManager');
    _disposed = true;
    _redialer.pause();
    List<String>.from(_dials.keys).forEach(_releaseDial);
    await _relayStatusSubscription?.cancel();
    _relayStatusSubscription = null;
    await _statusController.close();
    _initialized = false;
  }

  // ---------------------------------------------------------------------------
  // Private Methods
  // ---------------------------------------------------------------------------

  Future<void> _connectToConfiguredRelays() async {
    // Create a copy to avoid concurrent modification during async iteration
    final relaysToConnect = List<String>.from(_configuredRelays);

    // Connect to all relays in PARALLEL instead of sequential.
    // This reduces startup from O(n * timeout) to O(max timeout).
    final attempts = [
      for (final url in relaysToConnect)
        _dial(url, failureMessage: 'Failed to connect'),
    ];
    _notifyStatusChange();
    await Future.wait(attempts);
    _notifyStatusChange();
  }

  /// Completes when every connection attempt running now has ended.
  Future<void> runningConnectionAttempts() => Future.wait([
    for (final dial in _dials.values)
      // Whoever dialled gets the error; here the attempt has just ended.
      dial.result.future.then((_) {}, onError: (_) {}),
  ]);

  /// Connects [url], or joins the connection attempt already running for it.
  ///
  /// With [supersede], a running attempt is replaced instead of joined: the
  /// relay is redialled, and callers of the replaced attempt receive the
  /// replacement's result. Only the latest attempt writes the relay's status,
  /// an attempt whose dial was released writes nothing, and callers emit on
  /// [statusStream] on their own schedule.
  Future<bool> _dial(
    String url, {
    required String failureMessage,
    bool supersede = false,
  }) {
    final running = _dials[url];
    if (running != null && !supersede) return running.result.future;
    final dial = running ?? (_dials[url] = _RelayDial());
    final generation = ++dial.generation;
    _updateRelayStatus(url, RelayState.connecting);
    unawaited(
      _connectToRelay(url).then(
        (success) {
          if (!_isLatestDial(url, dial, generation)) return;
          _dials.remove(url);
          if (success) {
            final authed =
                _relayPool.getRelay(url)?.relayStatus.authed ?? false;
            _updateRelayStatus(
              url,
              authed ? RelayState.authenticated : RelayState.connected,
            );
          } else {
            _updateRelayStatus(
              url,
              RelayState.error,
              errorMessage: failureMessage,
            );
          }
          dial.result.complete(success);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!_isLatestDial(url, dial, generation)) {
            // Nobody waits on a replaced or released attempt any more, but a
            // programming error in it still has to be seen.
            _diagnose(
              message: 'Relay connection threw after it was replaced',
              relayUrl: url,
              level: RelayDiagnosticLevel.error,
              error: error,
              stackTrace: stackTrace,
            );
            return;
          }
          _dials.remove(url);
          dial.result.completeError(error, stackTrace);
        },
      ),
    );
    return dial.result.future;
  }

  bool _isLatestDial(String url, _RelayDial dial, int generation) =>
      identical(_dials[url], dial) && dial.generation == generation;

  /// Answers everyone waiting on [url]'s dial with `false`; the attempt then
  /// writes nothing when it settles.
  void _releaseDial(String url) {
    _dials.remove(url)?.result.complete(false);
  }

  Future<bool> _connectToRelay(String url) async {
    try {
      final previous = _relayPool.getRelay(url);
      Relay relay;
      if (_relayFactory != null) {
        relay = _relayFactory(url);
      } else {
        // AUTH is learned per socket. The replacement may need a first
        // EVENT to elicit its own challenge.
        relay = RelayBase(
          url,
          RelayStatus(
            url,
            readAccess: previous?.relayStatus.readAccess ?? true,
            writeAccess: previous?.relayStatus.writeAccess ?? true,
          ),
          channelFactory: _config.webSocketChannelFactory,
          diagnosticsSink: _diagnosticsSink,
        );
      }

      // Transfer queued EVENTs before removing the old socket. add() would
      // otherwise keep the old object for this URL and skip the new dial.
      _relayPool
        ..transferQueuedPublishesTo(relay)
        ..remove(url);

      // Add to pool and connect – autoSubscribe resends the live
      // subscriptions, and the pool hands the new relay the one-shot reads,
      // COUNTs and awaited publishes the old one was still answering, so its
      // socket asks for them again instead of leaving them to their callers'
      // timeouts.
      final success = await _relayPool.add(relay, autoSubscribe: true);
      _log(
        'Connect ${success ? 'succeeded' : 'failed'}',
        relayUrl: url,
        level: success
            ? RelayDiagnosticLevel.info
            : RelayDiagnosticLevel.warning,
      );
      return success;
    } on Exception catch (e, stackTrace) {
      developer.log(
        '[RelayManager] Error connecting to $url',
        error: e,
        stackTrace: stackTrace,
      );
      _diagnose(
        message: 'Relay connection threw',
        relayUrl: url,
        level: RelayDiagnosticLevel.error,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  void _updateRelayStatus(
    String url,
    RelayState state, {
    String? errorMessage,
  }) {
    final current = _relayStatuses[url];
    if (current == null) return;

    switch (state) {
      case RelayState.connected || RelayState.authenticated:
        _redialer.relayUp(url);
      case RelayState.disconnected || RelayState.error:
        _redialer.relayDown(url);
      case RelayState.connecting:
        break;
    }

    final isError = state == RelayState.error;
    final newErrorCount = isError ? current.errorCount + 1 : 0;

    final lastConnected =
        state == RelayState.connected || state == RelayState.authenticated
        ? DateTime.now()
        : current.lastConnectedAt;

    _relayStatuses[url] = current.copyWith(
      state: state,
      errorCount: newErrorCount,
      errorMessage: errorMessage,
      lastConnectedAt: lastConnected,
      lastErrorAt: isError ? DateTime.now() : current.lastErrorAt,
    );
  }

  void _syncStatusFromRelayPool(String url) {
    // The manager's dial owns the status while handing off the old socket.
    // Its result publishes either the new connection or a useful dial error.
    if (_disposed || _dials.containsKey(url)) return;
    final current = _relayStatuses[url];
    if (current == null) return;

    final status = _relayPool.getRelay(url)?.relayStatus;
    final newState = switch (status?.connected) {
      final state when state == ClientConnected.connected =>
        status!.authed ? RelayState.authenticated : RelayState.connected,
      final state when state == ClientConnected.connecting =>
        RelayState.connecting,
      _ => RelayState.disconnected,
    };
    if (current.state == newState) return;
    _updateRelayStatus(url, newState);
    _notifyStatusChange();
  }

  void _notifyStatusChange() {
    if (!_statusController.isClosed) {
      _statusController.add(Map.from(_relayStatuses));
    }
  }

  Future<void> _saveConfiguration() async {
    // The saved relays may belong to the next account by now.
    if (_disposed) return;
    final storage = _config.storage;
    if (storage != null) {
      // Discovery can add relays before initialize(). Writing that partial
      // list now would erase the saved relays before we could read them.
      if (!_relaysLoaded) {
        _pendingConfigurationSave = true;
        return;
      }
      await storage.saveRelays(_configuredRelays);
      _log('Saved ${_configuredRelays.length} relays to storage');
    }
  }

  Future<void> _saveUserRemovedRelays() async {
    final storage = _config.storage;
    if (storage != null) {
      await storage.saveRemovedRelays(_userRemovedRelays.toList());
      _log('Saved ${_userRemovedRelays.length} user-removed relays to storage');
    }
  }

  Future<void> _ensureUserRemovedRelaysLoaded() async {
    if (_userRemovedRelaysLoaded) return;
    final existingLoad = _userRemovedRelaysLoadFuture;
    if (existingLoad != null) return existingLoad;

    final loadFuture = _loadUserRemovedRelays();
    _userRemovedRelaysLoadFuture = loadFuture;
    try {
      await loadFuture;
    } catch (_) {
      _userRemovedRelaysLoadFuture = null;
      rethrow;
    }
  }

  Future<void> _loadUserRemovedRelays() async {
    final storage = _config.storage;
    if (storage == null) {
      _userRemovedRelaysLoaded = true;
      return;
    }

    final savedRemovedRelays = await storage.loadRemovedRelays();
    final normalizedRelays = <String>{};
    for (final url in savedRemovedRelays) {
      final normalized = normalizeRelayUrl(url);
      if (normalized != null && isRelayAllowed(normalized)) {
        normalizedRelays.add(normalized);
      }
    }

    _userRemovedRelays
      ..clear()
      ..addAll(normalizedRelays);

    if (savedRemovedRelays.length != normalizedRelays.length ||
        !_setsEqual(normalizedRelays, savedRemovedRelays.toSet())) {
      await storage.saveRemovedRelays(_userRemovedRelays.toList());
      _log('Saved filtered user-removed relay list to storage');
    }
    _userRemovedRelaysLoaded = true;
  }

  bool _setsEqual<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);

  Future<void> _clearUserRemovedRelay(String normalizedUrl) async {
    if (_userRemovedRelays.remove(normalizedUrl)) {
      await _saveUserRemovedRelays();
    }
  }

  void _log(
    String message, {
    String relayUrl = 'relay-manager',
    RelayDiagnosticSite site = RelayDiagnosticSite.connectionLifecycle,
    RelayDiagnosticLevel level = RelayDiagnosticLevel.info,
  }) {
    final relayContext = relayUrl == 'relay-manager' ? '' : ' [$relayUrl]';
    developer.log('[RelayManager]$relayContext $message');
    _diagnose(
      message: message,
      relayUrl: relayUrl,
      site: site,
      level: level,
    );
  }

  void _diagnose({
    required String message,
    String relayUrl = 'relay-manager',
    RelayDiagnosticSite site = RelayDiagnosticSite.connectionLifecycle,
    RelayDiagnosticLevel level = RelayDiagnosticLevel.info,
    Object? error,
    StackTrace? stackTrace,
  }) {
    emitRelayDiagnostic(
      _diagnosticsSink,
      RelayDiagnostic(
        site: site,
        level: level,
        relayUrl: relayUrl,
        message: message,
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }
}

/// One connection attempt for a relay, shared by every caller that asks for
/// that relay while it runs.
///
/// Superseding reuses the slot and bumps [generation], so callers that joined
/// the replaced attempt receive the replacement's result.
class _RelayDial {
  int generation = 0;
  final Completer<bool> result = Completer<bool>();
}
