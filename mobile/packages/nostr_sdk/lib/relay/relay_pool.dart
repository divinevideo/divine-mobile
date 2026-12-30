// ABOUTME: Manages pool of Nostr relay connections for subscribing and querying events.
// ABOUTME: Handles relay lifecycle, message routing, authentication, and event filtering.

import 'dart:async';
import 'dart:collection';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:meta/meta.dart';
import 'package:nostr_sdk/utils/relay_addr_util.dart';

import '../count_response.dart';
import '../event.dart';
import '../event_kind.dart';
import '../filter.dart';
import '../nostr.dart';
import '../src/relay/query_outcome_tracker.dart';
import '../src/relay/relay_answer_tally.dart';
import '../subscription.dart';
import '../utils/string_util.dart';
import 'client_connected.dart';
import 'event_filter.dart';
import 'event_verify_isolate.dart';
import 'publish_outcome.dart';
import 'query_outcome.dart';
import 'read_scope.dart';
import 'relay.dart';
import 'relay_base.dart';
import 'relay_diagnostics.dart';
import 'relay_type.dart';
import 'signature_verification_policy.dart';

class _AuthRequiredPublishRetry {
  _AuthRequiredPublishRetry({
    required this.message,
    required this.tracker,
    required this.reason,
    required this.deadline,
  });

  final List<dynamic> message;
  final PublishTracker tracker;
  final String reason;
  final DateTime deadline;

  /// The connection re-sending the EVENT after AUTH. Keep this marker until
  /// its socket goes away or the relay answers OK, so another connection's
  /// reconnect or AUTH result cannot cause a duplicate send or false refusal.
  Relay? resentOn;
}

/// The one-shot queries, COUNT requests and awaited publishes a relay object
/// still owed an answer to when it left the pool.
class _OrphanedRequests {
  _OrphanedRequests(this.queries, this.counts, this.publishes);

  final List<Subscription> queries;
  final List<
    ({String id, Completer<CountResponse> completer, List<dynamic>? request})
  >
  counts;

  /// Awaited publishes written to the removed object that it never answered,
  /// by event id (#11446).
  final SavedPublishes publishes;
}

class RelayPool {
  // avoid to send these events to cache relay
  static List<int> cacheAvoidEvents = [
    EventKind.nostrRemoteSigning,
    EventKind.groupMetadata,
    EventKind.groupAdmins,
    EventKind.groupMembers,
    EventKind.groupChatMessage,
    EventKind.groupNote,
    EventKind.comment,
    // A typing signal is ephemeral and must not be kept anywhere.
    EventKind.ephemeralGiftWrap,
  ];

  /// Per-relay cap inside [_sendCollect]'s sequential fan-out.
  ///
  /// Exposed as part of the public API so callers that wrap publish calls
  /// in their own outer guard can size that guard against the worst-case
  /// fan-out duration (`perRelaySendTimeout * configuredRelays.length`)
  /// rather than duplicating the literal. See
  /// `mobile/lib/services/video_publish/signed_event_relay_publisher.dart`
  /// for the canonical caller-side derivation.
  static const Duration perRelaySendTimeout = Duration(seconds: 5);

  Nostr localNostr;

  final Map<String, Relay> _tempRelays = {};

  final Map<String, Relay> _relays = {};

  final Map<String, Relay> _cacheRelays = {};

  /// Optional off-main signature-verify worker (#5863). When set, the fresh
  /// Schnorr verify for a not-yet-trusted inbound event runs on a background
  /// isolate instead of the main/UI isolate. When null, verify runs inline on
  /// the main isolate exactly as before (the default, and every existing test).
  /// Wired by the app to an [EventVerifyIsolate]; injectable for tests.
  EventVerifyWorker? _verifyWorker;

  set eventVerifyWorker(EventVerifyWorker? worker) => _verifyWorker = worker;

  /// Serial tails that keep a subscription's EVENT/EOSE/CLOSED frames in
  /// order once verify becomes asynchronous (an EOSE must not complete a query
  /// before its preceding events finish verifying).
  ///
  /// One entry per (relay, subscription id), not per relay: only frames of the
  /// same subscription need ordering, and a shared per-relay chain made a live
  /// feed wait behind every other subscription's stored replay on that socket
  /// (#7301). Entries are removed once their chain drains, so the map stays
  /// bounded by the subscriptions that are mid-delivery. Only used when
  /// [_verifyWorker] is set.
  final Map<(String, String), Future<void>> _orderedFrameTails = {};

  // subscription
  final Map<String, Subscription> _subscriptions = {};

  /// Relays added with `autoSubscribe` whose connect and replay of
  /// [_subscriptions] have not finished. Each will still send every live
  /// subscription, so one that no relay holds yet is not orphaned (#9006).
  final Set<Relay> _relaysStillReplaying = {};

  /// Saved requests that a completed pool add could not send. A null set
  /// means its dial failed. The next socket can reissue them as usual.
  final _failedReplays = Expando<({int generation, Set<String>? unsentIds})>();

  /// Live subscriptions whose serving relays all refused while a relay in
  /// [_relaysStillReplaying] could still take them, with the last reason.
  final Map<String, String> _refusedAwaitingReplay = {};

  /// What a relay object removed from the pool still owed an answer to, by
  /// url, until the object that replaces it takes it over in [add] or the
  /// removal's follow-up ends it (#11343).
  ///
  /// `RelayManager` reconnects a relay by removing its object and adding a
  /// new one for the same url. A subscription id names a request on one
  /// socket only (NIP-01), so whatever the old socket was still answering
  /// has to be asked again on the new one.
  final Map<String, _OrphanedRequests> _orphanedRequests = {};

  /// Replacement relays still dialling after taking over another object's
  /// requests. Each sends them as it connects, so it still counts as able to
  /// answer them; see [_canStillSettleQuery].
  final Set<Relay> _relaysTakingOver = {};

  // init query
  final Map<String, Subscription> _initQuery = {};

  final Map<String, Function> _queryCompleteCallbacks = {};

  /// How each one-shot query is being answered, relay by relay, keyed by
  /// subscription id, for every query that asked to hear when it completes.
  /// Dropped with the rest of the query's state, in [_completeQuery] and
  /// [unsubscribe].
  final Map<String, QueryOutcomeTracker> _queryOutcomes = {};

  final Set<String> _queryFanoutInProgress = {};

  /// Which REQs have drawn EOSE for each live subscription since its
  /// [Subscription.onEose] last fired.
  final Map<String, Map<String, (int, int)>> _subscriptionEoseRelays = {};

  /// REQ resends after AUTH, keyed by subscription id and relay URL.
  final Map<String, Map<String, int>> _liveRequestResends = {};

  /// Armed [subscriptionEoseSettleWindow] timers, keyed by subscription id.
  final Map<String, Timer> _subscriptionEoseSettleTimers = {};

  /// Live subscriptions whose [Subscription.onEose] has fired at least once.
  final Set<String> _subscriptionEoseFired = {};

  /// Subscription ids the pool released most recently, so a late `EOSE` or
  /// `CLOSED` for one still logs which request it answered.
  final LinkedHashSet<String> _recentlyReleasedSubIds = LinkedHashSet<String>();
  static const int _recentlyReleasedSubIdLimit = 64;

  /// Ids of the ordinary events (any kind but the ephemeral gift wrap) this
  /// pool wrote, newest last. The `OK` and replay lines name an event only
  /// when its id is here: a kind 21059 wrap carries a typing signal (#11819),
  /// and its id is what would tie a support log to the moment someone typed.
  /// Listing what is safe to name, rather than what is not, means an id that
  /// was evicted or never sent loses detail instead of gaining it.
  final LinkedHashSet<String> _ordinaryEventIds = LinkedHashSet<String>();

  /// How many ids [_ordinaryEventIds] keeps before dropping the oldest.
  @visibleForTesting
  static const int ordinaryEventIdLimit = 1024;

  static const String _unknownEventId = '<unknown event id>';
  static const String _malformedEventId = '<malformed event id>';

  /// The id of [message] when it is an ephemeral gift wrap EVENT.
  String? _ephemeralWrapId(List<dynamic> message) {
    if (message.length < 2 || message[0] != 'EVENT') return null;
    final event = message[1];
    if (event is! Map || event['kind'] != EventKind.ephemeralGiftWrap) {
      return null;
    }
    final id = event['id'];
    return id is String ? id : null;
  }

  /// Remembers the id of [message] when it is an EVENT of a known kind other
  /// than the ephemeral gift wrap. A frame that cannot be classified is not
  /// remembered.
  void _rememberOrdinaryEvent(List<dynamic> message) {
    if (message.length < 2 || message[0] != 'EVENT') return;
    final event = message[1];
    if (event is! Map) return;
    final kind = event['kind'];
    final id = event['id'];
    if (kind is! int || kind == EventKind.ephemeralGiftWrap || id is! String) {
      return;
    }
    _ordinaryEventIds
      ..remove(id)
      ..add(id);
    if (_ordinaryEventIds.length > ordinaryEventIdLimit) {
      _ordinaryEventIds.remove(_ordinaryEventIds.first);
    }
  }

  /// Whether [id] may be named in a log: the 64-hex id of an ordinary event
  /// this pool wrote, or of the AUTH answer it is still waiting on an `OK` for.
  bool _isNameableEventId(Object? id) =>
      id is String &&
      _hexEventId.hasMatch(id) &&
      (_ordinaryEventIds.contains(id) ||
          [
            ..._relaysSnapshot(),
            ..._tempRelaysSnapshot(),
            ..._cacheRelaysSnapshot(),
          ].any((r) => _pendingAuthEvents[r]?.containsKey(id) ?? false));

  /// [eventId] for a log line when it is [_isNameableEventId], else a
  /// placeholder: unknown for a well-formed id, malformed for anything that
  /// cannot be an event id (the `OK` id slot is relay text until checked, and a
  /// non-hex id cannot be a wrap id).
  String _sentEventIdForLog(Object? eventId) {
    if (_isNameableEventId(eventId)) return eventId as String;
    return eventId is String && _hexEventId.hasMatch(eventId)
        ? _unknownEventId
        : _malformedEventId;
  }

  /// The developer log omits an id that is not [_isNameableEventId], and the
  /// relay's free-text reply with it: the reply can quote the event or its
  /// identifiers.
  List<dynamic> _okFrameForLog(List<dynamic> frame) {
    if (frame.length < 2 || _isNameableEventId(frame[1])) return frame;
    return [
      'OK',
      _sentEventIdForLog(frame[1]),
      if (frame.length > 2 && frame[2] is bool) frame[2],
    ];
  }

  /// The developer log line for an `OK` [frame] from [relay].
  @visibleForTesting
  String okResponseLine(Relay relay, List<dynamic> frame) =>
      '📡 OK response from ${relay.url}: ${_okFrameForLog(frame)}';

  List<EventFilter> eventFilters;

  Function(String, String)? onNotice;

  // What a socket said about NIP-42 is kept per [Relay], not per url: the pool
  // can hold its own connection to a relay and a temporary one beside it, and
  // each signs in on its own (#12357). What can still be written for a relay
  // the pool has dropped is held weakly, so as not to retain it. Only
  // [_authRequiredPublishRetries] is per url, since either can deliver those.

  /// The AUTH events sent on each relay that wait for its `OK`: event id ->
  /// the [_authEpoch] of the challenge it answered. Only a verdict on the
  /// current challenge's AUTH says anything about the gate. Two connections
  /// given one challenge in the same second send the same event id.
  final _pendingAuthEvents = Expando<Map<String, int>>('relayPendingAuth');

  /// When each relay's outstanding NIP-42 handshake started.
  ///
  /// Entered when the relay's AUTH challenge starts being answered and left
  /// when the relay resolves it (`OK`) or answering it fails. A one-shot query
  /// parked behind an auth gate is only worth waiting for while this holds —
  /// see [_canStillSettleQuery].
  ///
  /// Distinct from [_pendingAuthEvents], which is only populated once signing
  /// has finished; this is set first so the async signing gap does not read as
  /// "no handshake".
  ///
  /// Cleared on every connection-state transition: a handshake belongs to the
  /// socket it started on, and a relay that takes our AUTH event and never
  /// answers it would otherwise stay marked outstanding forever.
  final Map<Relay, DateTime> _authHandshakeStartedAt = {};

  /// Relay -> one-shot queries it refused with `auth-required` that wait for
  /// the post-AUTH replay. Belongs to one socket, like the handshake.
  final Map<Relay, Set<String>> _queriesParkedForAuth = {};

  /// Relays that rejected our AUTH on their current socket. Their refusals
  /// for missing AUTH are final until a different challenge or a new socket.
  final Set<Relay> _authRejected = {};

  /// Relay -> the challenge its current socket last sent, read only beside
  /// [_authRejected] and [_authHandshakeStartedAt]. strfry sends one challenge
  /// per connection and repeats it with every refused REQ, so a repeat is
  /// signed only when no AUTH for it is pending within [authHandshakeWindow]
  /// or finally rejected (#9467).
  final Map<Relay, String> _authChallenge = {};

  /// Refusal categories of an AUTH rejection that do not land a relay in
  /// [_authRejected]: being throttled, or having the event's stamp disputed,
  /// says nothing about whether the key may read.
  static const _inconclusiveAuthRejections = {'rate-limited', 'invalid'};

  /// What strfry before 1.1 says, in a NOTICE, when it gets a COUNT.
  static const _unknownCommandNotice = 'ERROR: bad msg: unknown cmd';

  /// What memlay says when it gets a COUNT.
  static const _unknownCountCommandNotice = 'Unknown message type: COUNT';

  /// Relay -> queries in [_queriesParkedForAuth] that the relay ended with
  /// an `auth`-hinted `EOSE` rather than `CLOSED`, so their subscription is
  /// still open on the relay and needs a `CLOSE` if they are ended.
  final Map<Relay, Set<String>> _queriesHeldAfterEose = {};

  /// The NIP-42 challenge each relay's socket is on, counted per relay. Moves
  /// on with every challenge and every connection transition.
  final _authEpoch = Expando<int>('relayAuthEpoch');

  /// How long an outstanding NIP-42 handshake may hold a one-shot query open
  /// past [querySettleWindow].
  ///
  /// A relay mid-handshake is not silent — it challenged us, and its `OK` is
  /// the thing that runs the post-AUTH replay — so the silence bound does not
  /// apply to it. But the handshake still has to be bounded on its own: a
  /// relay that takes our AUTH event and never answers it looks identical to
  /// one that is about to. Wide enough for a NIP-46 remote signer round trip,
  /// which is a network call rather than a local signature.
  static const authHandshakeWindow = Duration(seconds: 3);

  /// Relays whose NIP-42 gate is demonstrably shut on the current connection.
  ///
  /// Entered only on evidence the relay produced: it refused a REQ with
  /// `auth-required`, rejected our AUTH event, or we could not answer its
  /// challenge at all. Absence is not evidence — a freshly connected relay
  /// that has not sent its challenge yet still has a handshake coming, so it
  /// keeps holding the query. Cleared on every challenge we answer and on
  /// every connection-state transition.
  final _authGateClosed = Expando<bool>('relayAuthGateClosed');

  /// Relays whose status callback this pool has already chained onto. Weak, so
  /// a removed or replaced relay is not retained by the bookkeeping.
  final Expando<bool> _statusObserved = Expando<bool>('relayStatusObserved');

  final _connectionStatusChanges = StreamController<String>.broadcast();
  final _suspendedRelayUrls = <String>{};
  final _backgroundDraining = <Relay>{};
  final _backgroundAuthDrains = <Relay, Timer>{};
  final _backgroundPendingAuthDeadlines = <Relay, DateTime>{};
  final _authDispatches = <Relay, int>{};
  final _authProbeSendsInFlight = <Relay>{};
  final _authProbeTimers = <Relay, ({Timer timer, int generation})>{};

  /// How long a carried-publish AUTH probe waits for an `AUTH` or `OK` frame
  /// before releasing remaining carried frames and allowing background drains
  /// to settle.
  @visibleForTesting
  Duration authProbeWindow = authHandshakeWindow;

  /// URLs of configured relay sockets whose connection or AUTH changed.
  Stream<String> get connectionStatusChanges => _connectionStatusChanges.stream;

  void _notifyConnectionStatusChange(String url) {
    if (!_closed) _connectionStatusChanges.add(url);
  }

  /// Grace period granted to the remaining relays after the first terminal
  /// frame for a one-shot query.
  ///
  /// Mirrors [PublishTracker.settleWindow] and exists for the same reason: a
  /// healthy relay answers a REQ within a few hundred milliseconds, so making
  /// every caller wait the full query timeout for one silent sibling stalls
  /// the whole app behind the slowest connection. Unlike a dropped socket or a
  /// closed auth gate, a relay that stays connected and simply never sends
  /// `EOSE` gives off no signal at all — the only bound available is time.
  static const querySettleWindow = Duration(seconds: 1);

  /// Armed settle windows, keyed by subscription id.
  final Map<String, Timer> _querySettleTimers = {};

  /// When each relay object last showed it is alive, on [_monotonic]: its
  /// last frame of any kind, or the moment its socket (re)connected.
  ///
  /// Stamped for every frame, whichever request it belongs to, because a relay
  /// busy answering the reads queued ahead of one on the same socket is still
  /// answering, and on connect, because a fresh socket has had no chance to
  /// send anything yet. Per object rather than per url: a replacement object
  /// for the url is a different socket. Read by [relaySilentOnQuery].
  final Expando<Duration> _lastHeardAt = Expando<Duration>('relayLastHeardAt');

  /// The clock [_lastHeardAt] is kept on, immune to wall-clock jumps.
  final Stopwatch _monotonic = clock.stopwatch()..start();

  /// One-shot queries that opted out of [querySettleWindow].
  ///
  /// The window trades completeness for latency: it releases the caller on the
  /// relays that answered and reports the result as if every relay had. That
  /// is the right default for reads that only display what they find, but it
  /// is unusable for a caller that is about to *replace* what it read — a
  /// replaceable event republished from a partial answer deletes whatever only
  /// the silent relay held. Those callers ask for full settlement instead and
  /// take a timeout as the answer when a relay will not give one.
  ///
  /// The same reasoning bounds the other end: a query these callers made must
  /// have been answered by at least one relay before it can complete, so a
  /// fan-out no relay even accepted is a timeout rather than an empty answer.
  final Set<String> _queriesRequiringFullSettlement = {};

  /// When each one-shot query's REQ fan-out started, so an abandoned query can
  /// ask [Relay.isSilentSince] whether a relay that never answered had gone
  /// quiet altogether. Dropped when the query settles or is unsubscribed.
  final Map<String, DateTime> _querySentAt = {};

  /// The [_querySentAt] equivalent for live subscriptions, so a subscription
  /// its caller tore down without ever being served can ask the same question.
  /// Dropped when the subscription is unsubscribed.
  final Map<String, DateTime> _subscriptionSentAt = {};

  /// Armed silence probes, keyed by subscription id.
  final Map<String, Timer> _subscriptionSilenceProbes = {};

  /// Stored-events phase of each live subscription that asked for
  /// [Subscription.onStoredEventsEnd] or [Subscription.onStoredEventsStart].
  final Map<String, _StoredEventsPhase> _storedEventsPhases = {};
  final Map<String, _SubscriptionCoverageTracker> _subscriptionCoverage = {};

  /// Whether teardown has begun. See [beginClose].
  bool _closed = false;

  /// One-shot queries at least one relay has already answered.
  ///
  /// Sticky for the query's lifetime rather than a property of the call that
  /// observed the frame: a terminal frame that lands while the REQ fan-out is
  /// still running is swallowed by the fan-out guard in
  /// [_fireQueryCompleteIfSettled], and the post-fan-out sweep would otherwise
  /// have no way to know the fan-out is being served — leaving the caller to
  /// pay its full timeout, which is the stall this whole path exists to stop.
  final Set<String> _queryAnswered = {};

  /// One-shot queries where a relay refused or abandoned the REQ with `CLOSED`.
  ///
  /// A `CLOSED` frame is useful evidence for default display reads: the relay is
  /// alive and the caller should not burn its full timeout once every relay has
  /// either answered or refused. But for [requireAllRelaysSettled], a refusal is
  /// not evidence that the relay had no events. A caller about to replace a
  /// replaceable event must treat that as inconclusive, the same as silence.
  final Set<String> _queryClosedWithoutAnswer = {};

  /// One-shot queries no relay took at all, so nothing can ever answer them.
  ///
  /// No relay ran `saveQuery`, so there is no terminal frame still owed and no
  /// post-AUTH replay. A failed send is not queued for the next socket either:
  /// a query that was never saved has no [Subscription] to admit the results,
  /// and nothing would ever `CLOSE` it. Waiting is therefore
  /// pointless: the caller's answer cannot change between here and its
  /// deadline. [requireAllRelaysSettled] used to wait anyway because
  /// completing looked identical to "every relay says there is nothing";
  /// `sentTo` from [query] is what tells those apart now.
  ///
  /// Recorded only while the query still has a live completion callback, so a
  /// fan-out that resolves after its caller gave up cannot strand an entry
  /// here — which would both grow unbounded and, if the id were ever reused,
  /// let a later full-settlement query skip its hold.
  final Set<String> _queryReachedNoRelay = {};

  /// One-shot queries a relay took and can no longer answer: it left the pool
  /// with nothing replacing it, or its replacement could not reconnect to ask
  /// again (#11343).
  ///
  /// Unlike [_queryAnswered] this proves nothing about the fan-out being
  /// served, so it never arms [querySettleWindow] against the relays still
  /// answering. It only lets a [requireAllRelaysSettled] read end once no
  /// relay holds the query, instead of waiting for an answer that cannot
  /// come; the outcome reports the lost relay as dropped.
  final Set<String> _queryLostRelay = {};

  /// Track publishes awaiting OK confirmations (per event id).
  final Map<String, PublishTracker> _pendingPublishes = {};

  /// Callers watching one relay's `OK` for an event; see [watchAcceptance].
  final Map<String, List<_AcceptanceWatch>> _acceptanceWatches = {};

  /// Awaited publishes that were rejected before the relay completed NIP-42.
  ///
  /// Keyed by event id, then relay url. These are retried once after the
  /// corresponding relay confirms AUTH, bounded by the publish's original
  /// deadline.
  final Map<String, Map<String, _AuthRequiredPublishRetry>>
  _authRequiredPublishRetries = {};

  Relay Function(String) tempRelayGener;

  RelayPool(
    this.localNostr,
    this.eventFilters,
    this.tempRelayGener, {
    this.onNotice,
    this.diagnosticsSink,
    this.signatureVerificationPolicy = SignatureVerificationPolicy.all,
    this.silentRepairCooldown = const Duration(seconds: 60),
    this.minSubscriptionAgeBeforeRepair = const Duration(seconds: 10),
    this.minQueryAgeBeforeRepair = const Duration(seconds: 4),
    this.subscriptionSilenceProbe = const Duration(seconds: 8),
    this.subscriptionEoseSettleWindow = const Duration(seconds: 15),
    this.tempRelayIdleTimeout = const Duration(seconds: 120),
    this.tempRelaySweepInterval = const Duration(seconds: 60),
  });

  final RelayDiagnosticsSink? diagnosticsSink;

  void _diagnose(
    RelayDiagnosticSite site,
    RelayDiagnosticLevel level,
    String relayUrl,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => emitRelayDiagnostic(
    diagnosticsSink,
    RelayDiagnostic(
      site: site,
      level: level,
      relayUrl: relayUrl,
      message: message,
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// Reduces a `CLOSED` reason to its NIP-01 prefix, or `other`.
  ///
  /// Shares `relayRefusalPrefixes` with the `OK` refusal diagnostics, AUTH
  /// included, so they cannot disagree about what counts as a known refusal.
  /// Matches the prefix rather than searching the whole reason;
  /// [_isExplicitAuthRequiredReason] and [_isRestrictedReason] read it too.
  String _closedReasonCategory(String reason) =>
      relayRefusalCategoryForDiagnostics(reason);

  static final RegExp _hexEventId = RegExp(r'^[0-9a-f]{64}$');

  /// [subId] when [relay] holds it or the pool released it recently, or a
  /// placeholder, so a relay cannot pass its own text off as an id.
  String _subscriptionIdForDiagnostics(Relay relay, String subId) =>
      relay.hasSubscriptionById(subId) ||
          relay.checkQuery(subId) ||
          relay.hasCountQuery(subId) ||
          _recentlyReleasedSubIds.contains(subId)
      ? subId
      : '<unknown subscription id>';

  void _rememberReleasedSubId(String subId) {
    _recentlyReleasedSubIds
      ..remove(subId)
      ..add(subId);
    if (_recentlyReleasedSubIds.length > _recentlyReleasedSubIdLimit) {
      _recentlyReleasedSubIds.remove(_recentlyReleasedSubIds.first);
    }
  }

  /// Records that [relay] refused one-shot query [subId] with `CLOSED`,
  /// keeping only the reason's NIP-01 prefix.
  void _recordQueryClosed(Relay relay, String subId, String reason) =>
      _queryOutcomes[subId]?.recordClosed(relay, _closedReasonCategory(reason));

  /// How long a temp relay may sit with no inbound traffic before the sweep
  /// closes it. Injectable so tests need no wall-clock wait.
  ///
  /// A temp relay is created per entry in a caller's `tempRelays` list, and
  /// before #6585 nothing ever closed one: [_sendCollect] only tore a temp
  /// relay down when the publish deadline had *already* expired, so any
  /// address that answered in time kept its socket for the life of the
  /// process. That matters most where the addresses are not ours to choose —
  /// a NIP-17 gift wrap goes to the relays the *recipient* advertised, so an
  /// unbounded, immortal set of connections was reachable from a counterparty
  /// simply by listing hosts in their kind-10050.
  ///
  /// NIP-17's kind-10050 description says as much directly: "After sending,
  /// disconnect from these relays unless further messages are expected."
  final Duration tempRelayIdleTimeout;

  /// How often the idle sweep runs while any temp relay exists.
  final Duration tempRelaySweepInterval;

  /// Periodic idle sweep over [_tempRelays]; null while none exist.
  Timer? _tempRelaySweepTimer;

  /// Minimum gap between two silent-socket repairs of the *same* relay.
  ///
  /// A brownout relay — alive but answering slower than the OK window — lands
  /// in [PublishOutcome.noResponseFrom] on every timed-out publish and reads
  /// as silent each time (a fresh forced socket has no inbound since the next
  /// publish). Without this floor it would be force-cycled on every send,
  /// tearing down subscriptions and re-AUTHing on a connection that is merely
  /// slow. The default is well above the largest OK window so two consecutive
  /// timed-out publishes on one relay cannot double-cycle it. Injectable for
  /// tests that need to exercise the post-cooldown re-repair without a
  /// wall-clock wait.
  Duration silentRepairCooldown;

  /// How long a live subscription must have gone unanswered before its
  /// teardown is treated as evidence against the socket.
  ///
  /// Unlike a one-shot query, which is only released once its caller gave up
  /// waiting, [unsubscribe] is the ordinary teardown every screen runs — so
  /// without a floor, a feed the user left inside the relay's round-trip time
  /// would force-cycle a perfectly healthy connection and make it replay its
  /// stored window for every other subscription it carries. The default sits
  /// far above navigation-speed teardowns and well below the app's own feed
  /// deadline, so a caller that actually waited still gets the repair.
  /// Injectable so tests need no wall-clock wait.
  Duration minSubscriptionAgeBeforeRepair;

  /// How long a one-shot query must have gone unanswered before its release
  /// is treated as evidence against the socket.
  ///
  /// [_repairRelaysThatNeverAnswered] assumed a query is only released once
  /// its caller gave up waiting. Two release paths never waited at all: a read
  /// whose deadline had already passed when its query-pool slot arrived, and a
  /// query the settle window completed on the first relay's EOSE. Neither says
  /// anything about the socket, yet both pass the silence test trivially, so
  /// every otherwise-idle relay got force-cycled and replayed its whole stored
  /// window for every subscription it carried (#7301).
  ///
  /// The default is below the SDK's 5 s default read timeout, so a caller that
  /// waited its whole budget still gets the repair, and above
  /// [querySettleWindow]. Injectable so tests need no wall-clock wait.
  Duration minQueryAgeBeforeRepair;

  /// How long after a subscription's REQ fan-out the pool checks whether any
  /// relay has answered, and repairs the ones that have not.
  ///
  /// Until #7301 the same check only ran from [unsubscribe], which meant a
  /// relay that swallowed the REQ was found *after* the caller had already
  /// given up. Nothing else could catch it inside that window either: the REQ
  /// is sent with `skipReconnect`, so a dropped socket queues it silently; a
  /// half-open socket accepts it into a dead connection and answers nothing;
  /// and the native ping needs up to two intervals (about 60s by default) to
  /// notice a dead socket, while web has no liveness probe at all. A feed load
  /// that started on a bad socket was therefore guaranteed to burn its
  /// caller's full deadline and show an empty screen, which is what made
  /// Android — where radio transitions produce those sockets far more often —
  /// time out ~8x more than iOS on the same code.
  ///
  /// The default sits far above a healthy relay's round-trip (a few hundred ms)
  /// and well below the app's 30s feed deadline, so a repair still leaves the
  /// re-issued REQ most of the window to be answered. Injectable so tests need
  /// no wall-clock wait.
  ///
  /// [minSubscriptionAgeBeforeRepair] has no counterpart here: teardown cancels
  /// the probe, so a feed the user left inside the relay's round-trip time is
  /// never judged at all rather than being judged and then excused.
  Duration subscriptionSilenceProbe;

  /// How long the relays that owe a live subscription its first EOSE can hold
  /// [Subscription.onEose] back after another relay sent one, while none of
  /// them sends the subscription anything.
  ///
  /// Each event one of them sends restarts it, as for [querySettleWindow]. The
  /// default outlasts [subscriptionSilenceProbe], so a relay the probe
  /// reconnects can still answer the REQ it re-sends. Counted from the first
  /// EOSE, it also outlasts any subscriber timeout of 15s or less counted from
  /// the subscribe, so such a subscriber gives up before it ends. It starts
  /// only once some relay has sent EOSE: while none has, onEose waits as it
  /// always has.
  Duration subscriptionEoseSettleWindow;

  /// Controls whether [_dispatchTypedFrame] performs expensive Schnorr
  /// verification. The event id is always recomputed first; policy skips only
  /// bypass the signature check for relay origins the app is configured to
  /// trust.
  SignatureVerificationPolicy signatureVerificationPolicy;

  List<Subscription> _subscriptionsSnapshot() =>
      _subscriptions.values.toList(growable: false);

  List<Subscription> _initQueriesSnapshot() =>
      _initQuery.values.toList(growable: false);

  List<Relay> _relaysSnapshot() => _relays.values.toList(growable: false);

  List<Relay> _tempRelaysSnapshot() =>
      _tempRelays.values.toList(growable: false);

  List<Relay> _cacheRelaysSnapshot() =>
      _cacheRelays.values.toList(growable: false);

  List<String> _relayKeysSnapshot() => _relays.keys.toList(growable: false);

  List<MapEntry<String, Relay>> _relayEntriesSnapshot() =>
      _relays.entries.toList(growable: false);

  List<MapEntry<String, Relay>> _tempRelayEntriesSnapshot() =>
      _tempRelays.entries.toList(growable: false);

  List<MapEntry<String, Relay>> _cacheRelayEntriesSnapshot() =>
      _cacheRelays.entries.toList(growable: false);

  /// RelayManager stores pooled URLs without a trailing slash, while
  /// [RelayAddrUtil.handle] adds one for temporary relay addresses. Keep the
  /// wire address unchanged, but use one identity for pool/temp comparisons.
  String _relayIdentity(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  Relay? _pooledRelayForTempAddr(String addr) =>
      _relays[addr] ?? _relays[_relayIdentity(addr)];

  /// Whether [addrs] names [url], comparing on [_relayIdentity] rather than
  /// raw strings. `subscribe`/`query` run their `targetRelays` through
  /// [handleAddrList] (which ADDS a trailing slash) but compare against pool
  /// keys from `normalizeRelayUrl` (which STRIPS one), so a raw `contains`
  /// matched no pooled relay and turned the filter into a universal
  /// exclusion. #8377.
  ///
  /// The publish path reaches the same trap by a different route. [_sendCollect]
  /// does NOT run its `targetRelays` through [handleAddrList], so the strings it
  /// compares are whatever the caller passed — for a DM those are `relay` tag
  /// values lifted verbatim off a kind-10050 event, written by another client and
  /// carrying a trailing slash or not at its author's whim. A raw `contains` there
  /// silently drops the pooled socket for a relay the caller explicitly named, and
  /// the event reaches it only if the temp-relay arm happens to redial it. Both the
  /// fan-out and [_intendedPublishTargets] — which must agree, or the reachable
  /// denominator diverges from what was actually written — compare through here.
  bool _namesRelay(List<String> addrs, String url) {
    final wanted = _relayIdentity(url);
    for (final addr in addrs) {
      if (_relayIdentity(addr) == wanted) return true;
    }
    return false;
  }

  /// Reads the reason through [relayRefusalCategoryForDiagnostics], so a
  /// refusal strfry wraps in `ERROR: ` is replayed after AUTH too (#9467).
  bool _isExplicitAuthRequiredReason(String message) =>
      relayRefusalCategoryForDiagnostics(message) == 'auth-required';

  bool _isRestrictedReason(String message) =>
      relayRefusalCategoryForDiagnostics(message) == 'restricted';

  bool _shouldRetryPublishAfterAuth({
    required Relay relay,
    required String eventId,
    required String message,
  }) {
    final retriesForEvent = _authRequiredPublishRetries[eventId];
    if (retriesForEvent != null && retriesForEvent.containsKey(relay.url)) {
      return false;
    }
    // This socket rejected our AUTH, so only another one's can replay the
    // publish.
    if (_authRejected.contains(relay) && !_otherConnectionMayDeliver(relay)) {
      return false;
    }
    if (_isExplicitAuthRequiredReason(message)) return true;
    // A bare "restricted" reason is NIP-01's generic members-only rejection
    // and is only auth-retryable when the relay actually speaks NIP-42 (it
    // sent an AUTH challenge, so alwaysAuth is set) and has not authed yet.
    // Without that guard a permanent allow-list rejection would be tracked
    // and hang until the publish deadline instead of failing fast.
    return _isRestrictedReason(message) &&
        relay.relayStatus.alwaysAuth &&
        !relay.relayStatus.authed;
  }

  bool _shouldReplayQueryAfterAuth(Relay relay, String reason) {
    if (_isExplicitAuthRequiredReason(reason)) return true;
    return _isRestrictedReason(reason) &&
        relay.relayStatus.alwaysAuth &&
        !relay.relayStatus.authed;
  }

  void _trackAuthRequiredPublish({
    required Relay relay,
    required List<dynamic> message,
    required PublishTracker tracker,
    required String reason,
    required DateTime deadline,
  }) {
    relay.relayStatus.alwaysAuth = true;
    tracker.deferRejection(relay.url, reason);
    final retry = _AuthRequiredPublishRetry(
      message: message,
      tracker: tracker,
      reason: reason,
      deadline: deadline,
    );
    _authRequiredPublishRetries.putIfAbsent(
      tracker.eventId,
      () => <String, _AuthRequiredPublishRetry>{},
    )[relay.url] = retry;
  }

  /// Ends retries whose relay no longer has a writable connection.
  void _endAuthRetriesWithoutWriteAccess(Relay relay) {
    if (relay.relayStatus.writeAccess) return;
    for (final entry in _retryEntriesForRelay(relay)) {
      _endAuthRetryWithoutWriteAccess(entry.key, relay.url);
    }
  }

  void _endAuthRetryWithoutWriteAccess(String eventId, String relayUrl) {
    // AUTH retry entries are keyed on URL. A read-only connection must not
    // discard a retry the writable normal or temp connection can still send.
    if (_relays[relayUrl]?.relayStatus.writeAccess == true ||
        _tempRelays[relayUrl]?.relayStatus.writeAccess == true) {
      return;
    }
    _endPublishWithoutWriteAccess(eventId, relayUrl);
  }

  void _endPublishWithoutWriteAccess(String eventId, String relayUrl) {
    _removeAuthRequiredPublish(eventId, relayUrl);
    final tracker = _pendingPublishes[eventId];
    tracker?.clearDeferredRejection(relayUrl);
    tracker?.onRelayLost(relayUrl);
  }

  void _removeAuthRequiredPublish(String eventId, String relayUrl) {
    final retriesForEvent = _authRequiredPublishRetries[eventId];
    if (retriesForEvent == null) return;
    retriesForEvent.remove(relayUrl);
    if (retriesForEvent.isEmpty) {
      _authRequiredPublishRetries.remove(eventId);
    }
  }

  List<MapEntry<String, _AuthRequiredPublishRetry>> _retryEntriesForRelay(
    Relay relay,
  ) {
    final retryEntries = <MapEntry<String, _AuthRequiredPublishRetry>>[];
    for (final entry in _authRequiredPublishRetries.entries) {
      final retry = entry.value[relay.url];
      if (retry != null) {
        retryEntries.add(MapEntry(entry.key, retry));
      }
    }
    return retryEntries;
  }

  Future<void> _retryAuthRequiredPublishesForRelay(Relay relay) async {
    for (final entry in _retryEntriesForRelay(relay)) {
      if (!_holdsRelay(relay)) return;
      final eventId = entry.key;
      final retry = entry.value;
      if (!relay.relayStatus.writeAccess) {
        _endAuthRetryWithoutWriteAccess(eventId, relay.url);
        continue;
      }
      // A resent entry lingers only as the dedup marker; do not push it again
      // on a later AUTH/OK trigger for this relay.
      if (retry.resentOn != null) continue;

      final timeout = retry.deadline.difference(DateTime.now());
      if (timeout <= Duration.zero) {
        retry.tracker.onRejected(relay.url, retry.reason);
        _removeAuthRequiredPublish(eventId, relay.url);
        continue;
      }

      // Mark before the await: onMessage delivery is fire-and-forget, so a
      // re-entrant OK/AUTH frame must not resend this in-flight EVENT.
      retry.resentOn = relay;
      final generation = relay.connectionGeneration;
      log(
        '🔐 Re-publishing auth-required EVENT after AUTH '
        'eventId=${_sentEventIdForLog(eventId)} relay=${relay.url}',
      );
      // Until another write succeeds, the original refusal is the last
      // answer we have, even if the resend itself disconnects the socket.
      retry.tracker.deferRejection(relay.url, retry.reason);
      final sent = await relay
          .sendFrame(
            retry.message,
            skipReconnect: true,
            queueIfFailed: false,
            deadline: retry.deadline,
          )
          .timeout(timeout, onTimeout: () => false);
      if (!_holdsRelay(relay) ||
          !identical(retry.resentOn, relay) ||
          relay.connectionGeneration != generation) {
        continue;
      }
      if (sent) {
        retry.tracker.clearDeferredRejection(relay.url);
      } else {
        // The relay answered — `auth-required` is why we are here — so it is
        // not an unreachable target, whatever happened to the resend. Report
        // what it said, the same as the expired-deadline branch above; a
        // caller told "could not reach this relay" would retry the network
        // instead of the authentication.
        retry.tracker.onRejected(relay.url, retry.reason);
        _removeAuthRequiredPublish(eventId, relay.url);
      }
    }
  }

  /// The other connections to [relay]'s url that a publish can go over.
  Iterable<Relay> _otherWritableConnections(Relay relay) => [
    _relays[relay.url],
    _tempRelays[relay.url],
  ].nonNulls.where((r) => !identical(r, relay) && r.relayStatus.writeAccess);

  /// Whether another connection to [relay]'s url has signed in or is signing
  /// in, and so may still deliver what this one refused. No age limit: a remote
  /// signer can take long, and the publish has its own deadline.
  bool _otherConnectionMayDeliver(Relay relay) => _otherWritableConnections(
    relay,
  ).any((r) => r.relayStatus.authed || _authHandshakeStartedAt.containsKey(r));

  /// Re-sends what waits for [relay]'s url over a connection that has already
  /// signed in, if there is one: no later sign-in would trigger it there.
  Future<void> _retryOverSignedInConnection(Relay relay) async {
    final signedIn = [
      relay,
      ..._otherWritableConnections(relay),
    ].where((r) => r.relayStatus.authed).firstOrNull;
    if (signedIn != null) await _retryAuthRequiredPublishesForRelay(signedIn);
  }

  /// Fails everything that was waiting on [relay]'s NIP-42 handshake, after
  /// that handshake has definitively concluded without authenticating.
  ///
  /// A publish another connection to the same url may still deliver, or has
  /// already sent again, is left to that one.
  ///
  /// Fire-and-forget publishes are dropped rather than held. Nothing will flush
  /// them now, and a temp relay is reaped only once
  /// [Relay.pendingAuthedMessages] is empty (see [_isTempRelayReapable]) — so
  /// holding them would pin the socket open for the life of the pool and grow
  /// the queue on every later publish. A fresh challenge on this connection
  /// reopens the gate and re-parks whatever is published after it, so the loss
  /// is bounded to frames no caller is awaiting.
  void _rejectAuthRequiredPublishesForRelay(Relay relay, String authMessage) {
    if (!_otherConnectionMayDeliver(relay)) {
      for (final entry in _retryEntriesForRelay(relay)) {
        entry.value.tracker.onRejected(
          relay.url,
          authMessage.isEmpty ? entry.value.reason : authMessage,
        );
        _removeAuthRequiredPublish(entry.key, relay.url);
      }
    }
    if (relay.pendingAuthedMessages.isNotEmpty) {
      log(
        '🔐 Dropping ${relay.pendingAuthedMessages.length} message(s) parked '
        'behind the failed auth handshake for ${relay.url}',
      );
      relay.pendingAuthedMessages.clear();
    }
    relay.drainSentFramesForAuthRetry();
  }

  /// Keeps a copy of a just-written fire-and-forget EVENT in case [relay]
  /// answers it with a NIP-42 challenge.
  ///
  /// Only the first publish on a connection needs this. Once a challenge has
  /// landed, [RelayStatus.alwaysAuth] is set and [_sendCollect] parks
  /// subsequent frames in [Relay.pendingAuthedMessages] instead — and once the
  /// handshake succeeds, `authed` is set and nothing needs replaying at all.
  /// Deadline-bound publishes are excluded because [PublishTracker] already
  /// carries their message through [_trackAuthRequiredPublish]; retaining them
  /// here as well would republish the same event twice after AUTH. Ephemeral
  /// gift wraps are dropped if the first write does not deliver them.
  void _retainForAuthRetry(
    Relay relay,
    List<dynamic> message,
    DateTime? deadline,
  ) {
    if (deadline != null ||
        relay.relayStatus.authed ||
        _ephemeralWrapId(message) != null) {
      return;
    }
    relay.recordSentFrame(message);
  }

  /// Keeps a just-written awaited EVENT on [relay] until the relay answers it
  /// or the publish settles, so it is sent again if the socket it went out on
  /// is replaced or reconnects before the `OK` arrives (#11446).
  ///
  /// Only a publish with a [PublishTracker] still waiting for [relay] is kept:
  /// a fire-and-forget frame has nobody to report an answer to.
  void _retainUntilAnswered(
    Relay relay,
    List<dynamic> message,
    DateTime? deadline,
  ) {
    if (deadline == null || message.length < 2 || message[0] != 'EVENT') {
      return;
    }
    final event = message[1];
    if (event is! Map) return;
    final eventId = event['id'];
    if (eventId is! String) return;
    if (!(_pendingPublishes[eventId]?.isAwaiting(relay.url) ?? false)) return;
    relay.savePublish(eventId, message, deadline);
  }

  /// Stops every relay object holding the publish of [eventId], once it has
  /// settled and nothing waits for another answer.
  void _forgetSavedPublish(String eventId) {
    for (final relay in [
      ..._relaysSnapshot(),
      ..._cacheRelaysSnapshot(),
      ..._tempRelaysSnapshot(),
    ]) {
      relay.forgetPublish(eventId);
      _finishBackgroundDrain(relay);
    }
  }

  Future<bool> add(
    Relay relay, {
    bool autoSubscribe = false,
    bool init = false,
    int relayType = RelayType.normal,
  }) async {
    if (_closed) return false;
    if (relayType == RelayType.normal) {
      if (_relays.containsKey(relay.url)) {
        return true;
      } else {
        _relays[relay.url] = relay;
      }
    } else if (relayType == RelayType.cache) {
      if (_cacheRelays.containsKey(relay.url)) {
        return true;
      } else {
        _cacheRelays[relay.url] = relay;
      }
    }

    relay.onMessage = _onEvent;
    _observeRelayStatus(relay);
    final takenOver = _takeOverOrphanedRequests(relay);

    if (!autoSubscribe) {
      var connected = false;
      try {
        connected = await _connectAdded(relay, init: init);
        return connected;
      } finally {
        _finishTakeover(relay, takenOver, connected: connected);
        _finishBackgroundDrain(relay);
      }
    }
    _relaysStillReplaying.add(relay);
    var replaySucceeded = false;
    try {
      replaySucceeded = await _connectAdded(
        relay,
        autoSubscribe: true,
        init: init,
      );
      return replaySucceeded;
    } finally {
      _relaysStillReplaying.remove(relay);
      if (!replaySucceeded) {
        // A later connect of this object bypasses the replay above, and sends
        // only what the object holds.
        _subscriptionsSnapshot().forEach(relay.saveSubscription);
        _failedReplays[relay] = (
          generation: relay.connectionGeneration,
          unsentIds: null,
        );
      }
      _finishTakeover(relay, takenOver, connected: replaySucceeded);
      _settleRefusedAwaitingReplay();
      _finishBackgroundDrain(relay);
    }
  }

  /// Hands [relay] what the previous object for its url still owed an answer
  /// to, before [relay] connects, so its socket asks for it again (#11343).
  ///
  /// A one-shot query is saved on [relay], which re-issues saved requests on
  /// a fresh socket, and the query's outcome judges [relay] on its own answer
  /// in place of the object it replaces. A COUNT is queued to go out the same
  /// way, and so is an awaited publish the old socket never answered
  /// (#11446). Until the dial ends, [relay] counts as able to answer the
  /// queries and is not judged silent; a publish keeps its settle window, so a
  /// sibling relay that answered can still settle it first.
  _OrphanedRequests? _takeOverOrphanedRequests(Relay relay) {
    final orphans = _orphanedRequests.remove(relay.url);
    if (orphans == null) return null;
    for (final query in orphans.queries) {
      relay.saveQuery(query);
      _queryOutcomes[query.id]?.recordTakeover(relay);
    }
    orphans.publishes.forEach(relay.adoptPublish);
    for (final count in orphans.counts) {
      final request = count.request;
      if (request == null) {
        _failOrphanedCount(count.completer, relay.url, count.id);
      } else {
        relay.adoptCountQuery(count.id, count.completer, request);
      }
    }
    _relaysTakingOver.add(relay);
    return orphans;
  }

  /// Ends [relay]'s takeover of [takenOver] once its dial is over.
  ///
  /// Once connected, its socket asks for them again as it replays its saved
  /// requests. Otherwise nothing will, so they end now as unanswered by it, as
  /// on a removal with no replacement. A relay replaced again meanwhile handed
  /// them on already.
  void _finishTakeover(
    Relay relay,
    _OrphanedRequests? takenOver, {
    required bool connected,
  }) {
    if (takenOver == null) return;
    _relaysTakingOver.remove(relay);
    if (connected || !_holdsRelay(relay)) return;
    for (final count in takenOver.counts) {
      relay.failCountQuery(
        count.id,
        '${relay.url} could not reconnect to answer it',
      );
    }
    for (final query in takenOver.queries) {
      if (relay.discardQuery(query.id)) {
        _fireQueryCompleteIfSettled(query.id, afterRelayLost: true);
      }
    }
    for (final eventId in takenOver.publishes.keys) {
      if (relay.forgetPublish(eventId)) {
        _pendingPublishes[eventId]?.onRelayLost(relay.url);
      }
    }
  }

  Future<bool> _connectAdded(
    Relay relay, {
    bool autoSubscribe = false,
    bool init = false,
  }) async {
    if (await relay.connect()) {
      log('Relay connection succeeded: ${relay.url}');
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.info,
        relay.url,
        'Relay connection succeeded',
      );
      if (autoSubscribe) {
        final generation = relay.connectionGeneration;
        final unsentIds = <String>{};
        final msg =
            '🔄 autoSubscribe: re-sending ${_subscriptions.length} '
            'subscriptions to ${relay.url}';
        log(msg);
        _diagnose(
          RelayDiagnosticSite.subscriptionReplay,
          RelayDiagnosticLevel.info,
          relay.url,
          'Re-sending ${_subscriptions.length} saved subscriptions',
        );
        for (final subscription in _subscriptionsSnapshot()) {
          // Save the subscription to the relay so that after AUTH completes
          // the relay can re-send it. Without this, autoSubscribe sends the
          // subscription once but it dies if the relay requires AUTH —
          // relay.getSubscriptions() would return empty after AUTH success.
          relay.saveSubscription(subscription);
          _beginCoverageRequest(relay, subscription);
          log('🔄 autoSubscribe: sending ${subscription.id} to ${relay.url}');
          final sent = await relay.send(
            subscription.toJson(),
            skipReconnect: true,
          );
          if (!sent) unsentIds.add(subscription.id);
        }
        if (unsentIds.isNotEmpty) {
          _diagnose(
            RelayDiagnosticSite.subscriptionReplay,
            RelayDiagnosticLevel.warning,
            relay.url,
            'Saved-subscription replay failed; reconnecting once',
          );
          relay.relayStatus.onError();
          log(
            'autoSubscribe replay failed for ${relay.url}; '
            'reconnecting once for saved-request replay',
          );
          final retryUnsentIds = <String>{};
          if (!await relay.connect(onReplayFailure: retryUnsentIds.add)) {
            return false;
          }
          final retryGeneration = relay.connectionGeneration;
          _failedReplays[relay] = (
            generation: retryGeneration,
            // A reused socket doesn't reissue its saved requests.
            unsentIds: retryGeneration == generation
                ? unsentIds
                : retryUnsentIds,
          );
        }
      }
      if (init) {
        for (final subscription in _initQueriesSnapshot()) {
          relayDoQuery(relay, subscription, false);
        }
      }
      if (relay.pendingAuthedMessages.isNotEmpty) {
        unawaited(_probePendingAuthedPublish(relay));
      }

      return true;
    } else {
      log("relay connect fail! ${relay.url}");
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.warning,
        relay.url,
        'Relay connection failed',
      );
    }

    relay.relayStatus.onError();
    return false;
  }

  String? _eventIdFromFrame(List<dynamic> frame) {
    if (frame.length != 2 || frame[0] != 'EVENT') return null;
    final event = frame[1];
    if (event is! Map) return null;
    final id = event['id'];
    return id is String && id.isNotEmpty ? id : null;
  }

  void _prependRetainedAuthFrames(Relay relay) {
    if (!identical(_relays[relay.url], relay) ||
        isConnectionSuspended(relay.url) ||
        !relay.relayStatus.writeAccess ||
        relay.relayStatus.authed ||
        _authRejected.contains(relay) ||
        !relay.hasSentFramesForAuthRetry) {
      return;
    }
    final retained = relay.drainSentFramesForAuthRetry();
    if (retained.isEmpty) return;
    final existingIds = <String>{
      for (final frame in relay.pendingAuthedMessages)
        if (_eventIdFromFrame(frame) case final id?) id,
    };
    final toPrepend = <List<dynamic>>[];
    for (final frame in retained) {
      final id = _eventIdFromFrame(frame);
      if (id != null && !existingIds.add(id)) continue;
      toPrepend.add(frame);
    }
    if (toPrepend.isNotEmpty) {
      relay.pendingAuthedMessages.insertAll(0, toPrepend);
    }
    if (relay.pendingAuthedMessages.isNotEmpty &&
        relay.pendingMessages.isNotEmpty) {
      relay.pendingMessages.removeWhere((frame) {
        if (frame.firstOrNull != 'EVENT') return false;
        final id = _eventIdFromFrame(frame);
        if (id == null || existingIds.add(id)) {
          relay.pendingAuthedMessages.add(frame);
        }
        return true;
      });
    }
  }

  void _armAuthProbeTimer(Relay relay) {
    _cancelAuthProbeTimer(relay);
    if (_closed || !identical(_relays[relay.url], relay)) return;
    final generation = relay.connectionGeneration;
    _authProbeTimers[relay] = (
      timer: Timer(authProbeWindow, () {
        if (_authProbeTimers[relay]?.generation != generation) return;
        _authProbeTimers.remove(relay);
        unawaited(_onAuthProbeTimeout(relay));
      }),
      generation: generation,
    );
  }

  void _cancelAuthProbeTimer(Relay relay) {
    _authProbeTimers.remove(relay)?.timer.cancel();
  }

  void _clearAuthProbeTimers() {
    for (final entry in _authProbeTimers.values) {
      entry.timer.cancel();
    }
    _authProbeTimers.clear();
  }

  Future<void> _onAuthProbeTimeout(Relay relay) async {
    if (_closed || !identical(_relays[relay.url], relay)) return;
    if (relay.relayStatus.connected == ClientConnected.connected &&
        relay.relayStatus.writeAccess &&
        !relay.relayStatus.authed &&
        !relay.relayStatus.alwaysAuth &&
        !_hasLiveAuthHandshake(relay) &&
        !_authRejected.contains(relay)) {
      // The timed-out probe received neither AUTH nor OK within
      // [authProbeWindow] (for example an ephemeral event or a relay that does
      // not send OK). Clear stale retained frames so a failed follow-up send
      // is not blocked by hasSentFramesForAuthRetry, then release any
      // remaining carried EVENTs in order.
      relay.drainSentFramesForAuthRetry();
      if (relay.pendingAuthedMessages.isNotEmpty) {
        final remaining = <List<dynamic>>[];
        relay.pendingAuthedMessages.removeWhere((frame) {
          if (frame.firstOrNull != 'EVENT') return false;
          remaining.add(frame);
          return true;
        });
        final priorSentIds = <String>{};
        void restoreTail(List<List<dynamic>> tail) {
          if (!identical(_relays[relay.url], relay) ||
              _authRejected.contains(relay)) {
            return;
          }
          if (relay.relayStatus.authed) {
            final existingPendingIds = <String>{
              for (final frame in relay.pendingMessages)
                if (_eventIdFromFrame(frame) case final id?) id,
            };
            for (final frame in tail) {
              final id = _eventIdFromFrame(frame);
              if (id != null && !existingPendingIds.add(id)) continue;
              relay.pendingMessages.add(frame);
            }
            return;
          }
          final existingIds = <String>{
            for (final frame in relay.pendingAuthedMessages)
              if (_eventIdFromFrame(frame) case final id?) id,
          };
          final toRestore = <List<dynamic>>[];
          for (final frame in tail) {
            final id = _eventIdFromFrame(frame);
            if (id != null && !existingIds.add(id)) continue;
            toRestore.add(frame);
          }
          if (toRestore.isEmpty) return;
          var insertAt = 0;
          while (insertAt < relay.pendingAuthedMessages.length) {
            final id = _eventIdFromFrame(relay.pendingAuthedMessages[insertAt]);
            if (id == null || !priorSentIds.contains(id)) break;
            insertAt++;
          }
          relay.pendingAuthedMessages.insertAll(insertAt, toRestore);
        }

        _authProbeSendsInFlight.add(relay);
        try {
          for (var i = 0; i < remaining.length; i++) {
            final frame = remaining[i];
            if (frame is GuardedPublishFrame && !frame.canPublish()) continue;
            if (_closed ||
                !identical(_relays[relay.url], relay) ||
                relay.relayStatus.connected != ClientConnected.connected) {
              restoreTail(remaining.sublist(i));
              break;
            }
            if (relay.relayStatus.alwaysAuth && !relay.relayStatus.authed) {
              restoreTail(remaining.sublist(i));
              break;
            }
            final eventId = _eventIdFromFrame(frame);
            final recorded = !relay.relayStatus.authed && eventId != null;
            if (recorded) {
              relay.recordSentFrame(frame);
            }
            var sent = false;
            try {
              sent = await relay.sendFrame(
                frame,
                skipReconnect: true,
                queueIfFailed: false,
              );
            } catch (e, stackTrace) {
              _diagnose(
                RelayDiagnosticSite.authentication,
                RelayDiagnosticLevel.warning,
                relay.url,
                'AUTH probe timeout flush threw',
                error: e,
                stackTrace: stackTrace,
              );
            }
            if (!sent) {
              final reclaimed =
                  !recorded || relay.takeSentFrame(eventId) != null;
              if (!reclaimed) {
                priorSentIds.add(eventId);
              }
              restoreTail(remaining.sublist(reclaimed ? i : i + 1));
              break;
            }
            if (eventId != null) priorSentIds.add(eventId);
          }
        } finally {
          _authProbeSendsInFlight.remove(relay);
        }
        if (identical(_relays[relay.url], relay) &&
            relay.relayStatus.writeAccess &&
            relay.relayStatus.connected == ClientConnected.connected &&
            !relay.relayStatus.alwaysAuth &&
            !relay.relayStatus.authed &&
            !_authRejected.contains(relay) &&
            relay.pendingAuthedMessages.any(
              (frame) => frame.firstOrNull == 'EVENT',
            )) {
          unawaited(_probePendingAuthedPublish(relay));
          return;
        }
      }
    }
    _finishBackgroundDrain(relay);
  }

  /// Sends one held AUTH-gated EVENT on an unauthenticated fresh socket so a
  /// challenge-on-write relay can issue its AUTH challenge for this connection.
  ///
  /// The remaining frames stay queued in [Relay.pendingAuthedMessages] behind
  /// it: if the relay challenges, the post-AUTH flush replays the probe ahead
  /// of the rest; if the relay accepts without challenging, each `OK` advances
  /// the next frame so nothing is stranded; if neither `AUTH` nor `OK` arrives
  /// within [authProbeWindow], remaining frames are flushed and background
  /// drains can settle.
  Future<void> _probePendingAuthedPublish(Relay relay) async {
    if (_closed ||
        !identical(_relays[relay.url], relay) ||
        relay.hasConnectionWork ||
        relay.relayStatus.connected != ClientConnected.connected ||
        !relay.relayStatus.writeAccess ||
        relay.relayStatus.authed ||
        relay.relayStatus.alwaysAuth ||
        _hasLiveAuthHandshake(relay) ||
        _authRejected.contains(relay) ||
        _authProbeSendsInFlight.contains(relay) ||
        _authProbeTimers.containsKey(relay) ||
        relay.pendingMessages.any((frame) => frame.firstOrNull == 'EVENT')) {
      return;
    }
    if (relay.hasSentFramesForAuthRetry) {
      if (relay.pendingAuthedMessages.any(
        (frame) => frame.firstOrNull == 'EVENT',
      )) {
        _armAuthProbeTimer(relay);
      }
      return;
    }
    final probeIndex = relay.pendingAuthedMessages.indexWhere(
      (frame) => frame.firstOrNull == 'EVENT',
    );
    if (probeIndex == -1) return;
    final probe = relay.pendingAuthedMessages.removeAt(probeIndex);
    final probeId = _eventIdFromFrame(probe);
    relay.recordSentFrame(probe);
    _authProbeSendsInFlight.add(relay);
    var sent = false;
    var advanceNext = false;
    try {
      sent = await relay.sendFrame(
        probe,
        skipReconnect: true,
        queueIfFailed: false,
      );
    } catch (e, stackTrace) {
      _diagnose(
        RelayDiagnosticSite.authentication,
        RelayDiagnosticLevel.warning,
        relay.url,
        'AUTH probe publish threw',
        error: e,
        stackTrace: stackTrace,
      );
    } finally {
      if (sent &&
          identical(_relays[relay.url], relay) &&
          relay.relayStatus.writeAccess &&
          relay.relayStatus.connected == ClientConnected.connected &&
          !relay.relayStatus.authed &&
          !relay.relayStatus.alwaysAuth &&
          !_hasLiveAuthHandshake(relay) &&
          !_authRejected.contains(relay)) {
        if (relay.hasSentFramesForAuthRetry) {
          _armAuthProbeTimer(relay);
        } else if (relay.pendingAuthedMessages.any(
          (frame) => frame.firstOrNull == 'EVENT',
        )) {
          // A fast OK already settled this probe before send() returned;
          // advance the next carried frame once we leave _authProbeSendsInFlight.
          advanceNext = true;
        }
      } else if (!sent) {
        final reclaimed =
            probeId == null || relay.takeSentFrame(probeId) != null;
        final alreadyQueued =
            probeId != null &&
            relay.pendingAuthedMessages.any(
              (frame) => _eventIdFromFrame(frame) == probeId,
            );
        if (reclaimed &&
            (probe is! GuardedPublishFrame || probe.canPublish()) &&
            !alreadyQueued &&
            identical(_relays[relay.url], relay) &&
            !relay.relayStatus.authed &&
            !_authRejected.contains(relay)) {
          final restoreIndex = probeIndex <= relay.pendingAuthedMessages.length
              ? probeIndex
              : relay.pendingAuthedMessages.length;
          relay.pendingAuthedMessages.insert(restoreIndex, probe);
        }
      }
      _authProbeSendsInFlight.remove(relay);
      if (advanceNext) {
        unawaited(_probePendingAuthedPublish(relay));
      } else {
        _finishBackgroundDrain(relay);
      }
    }
  }

  List<Relay> activeRelays() {
    List<Relay> list = [];
    final it = _relaysSnapshot();
    for (var relay in it) {
      if (relay.relayStatus.connected == ClientConnected.connected) {
        list.add(relay);
      }
    }
    return list;
  }

  /// Whether the pool is closing or closed, and therefore must not open any
  /// further sockets.
  @visibleForTesting
  bool get isClosed => _closed;

  /// Marks the pool as closing without tearing anything down yet.
  ///
  /// [removeAll] is what actually disposes the relays, but an owner reaches it
  /// only after a sequence of awaits (see `NostrClient.dispose`). Every one of
  /// those awaits is a window in which an armed repair can fire and call
  /// `connect()`; the socket and heartbeat timer it opens then outlive the
  /// [removeAll] that was supposed to close them, because the relay holding
  /// them is disposed a moment later and nothing can reach them again (#7367).
  /// Calling this first closes that window: the probes and EOSE settle windows
  /// are disarmed and every path that could start a connection turns into a
  /// no-op.
  void beginClose() {
    if (_closed) return;
    _closed = true;
    _clearBackgroundDrains();
    _clearAuthProbeTimers();
    _endAcceptanceWatches();
    unawaited(_connectionStatusChanges.close());
    _cancelSubscriptionTimers();
  }

  void _cancelSubscriptionTimers() {
    for (final probe in _subscriptionSilenceProbes.values) {
      probe.cancel();
    }
    _subscriptionSilenceProbes.clear();
    for (final timer in _subscriptionEoseSettleTimers.values) {
      timer.cancel();
    }
    _subscriptionEoseSettleTimers.clear();
  }

  /// Removes every relay from the pool.
  ///
  /// This on its own does not mark the pool closed, so a direct caller can
  /// use it to start over with a different relay set. Reaching it through
  /// [Nostr.close] is terminal instead, because that calls [beginClose]
  /// first and nothing reopens a closed pool.
  void removeAll() {
    final keys = _relayKeysSnapshot();
    for (var url in keys) {
      final relay = _relays[url];
      if (relay != null) {
        relay.disconnect();
        relay.dispose();
        _forgetAuthState(relay);
      }
      _forgetRelayBookkeeping(url);
    }
    _relays.clear();
    _suspendedRelayUrls.clear();
    _clearBackgroundDrains();
    _clearAuthProbeTimers();
    _authProbeSendsInFlight.clear();
    for (final url in keys) {
      _notifyConnectionStatusChange(url);
    }
    for (final url in _tempRelays.keys.toList(growable: false)) {
      removeTempRelay(url);
    }
    _tempRelaySweepTimer?.cancel();
    _tempRelaySweepTimer = null;
    // Nothing left to repair, and a probe outliving the pool would fire into
    // an empty relay set on every armed subscription.
    _cancelSubscriptionTimers();
    // As in [remove]: a caller starting over re-adds relays synchronously.
    scheduleMicrotask(_settleRefusedAwaitingReplay);
  }

  /// Drops the pool-side state keyed by [url] so a relay that comes back is
  /// not judged on the previous instance's connection. NIP-42 state is keyed
  /// by [Relay] instead: see [_forgetAuthState].
  void _forgetRelayBookkeeping(String url) {
    for (final entry in _subscriptionCoverage.entries.toList()) {
      final round = entry.value.relays[url];
      if (round == null) continue;
      round.state = SubscriptionRelayCoverageState.disconnected;
      round.revision++;
      _emitCoverage(entry.key);
    }
    for (final subId in _subscriptionEoseRelays.keys.toList()) {
      _withdrawLiveEose(subId, url);
    }
    _lastSilentRepairAt.remove(url);
  }

  /// Forgets what [relay]'s socket said about NIP-42, for its next socket or
  /// for its removal, and leaves any other connection to the same url alone.
  ///
  /// The AUTH events sent on the old socket go too: a verdict on one says
  /// nothing about a socket it was never sent on, and one that never arrives
  /// would otherwise be kept for the session. The epoch moves on rather than
  /// being dropped, because an AUTH still being signed is recorded afterwards,
  /// under the epoch it answered.
  void _forgetAuthState(Relay relay) {
    _authHandshakeStartedAt.remove(relay);
    _authChallenge.remove(relay);
    _authGateClosed[relay] = null;
    _authRejected.remove(relay);
    _queriesParkedForAuth.remove(relay);
    _queriesHeldAfterEose.remove(relay);
    _pendingAuthEvents[relay] = null;
    _authEpoch[relay] = (_authEpoch[relay] ?? 0) + 1;
    // Only the socket that sent a retry can take its OK with it (#11446).
    for (final entry in _retryEntriesForRelay(relay)) {
      if (identical(entry.value.resentOn, relay)) entry.value.resentOn = null;
    }
  }

  void remove(String url, {int relayType = RelayType.normal}) {
    log('Removing $url');
    final removed = switch (relayType) {
      RelayType.normal => _relays.remove(url),
      RelayType.cache => _cacheRelays.remove(url),
      _ => null,
    };
    if (removed != null) {
      _removeBackgroundDrain(removed);
      _cancelAuthProbeTimer(removed);
      _authProbeSendsInFlight.remove(removed);
      _orphanRequestsOf(removed);
      removed.disconnect();
      removed.dispose();
      _forgetAuthState(removed);
      if (relayType == RelayType.normal) {
        _suspendedRelayUrls.remove(url);
        _notifyConnectionStatusChange(url);
      }
    }
    _forgetRelayBookkeeping(url);
    // After the caller's synchronous follow-up, so a reconnect that re-adds
    // the same URL is judged on the replacement rather than on its absence.
    scheduleMicrotask(() {
      _endOrphanedRequests(url);
      _recheckStoredEventsPhasesFor(url);
      _settleRefusedAwaitingReplay();
    });
  }

  /// Keeps what [relay] still owed an answer to as it leaves the pool, for
  /// the object that replaces it under the same url; see [_orphanedRequests].
  ///
  /// The queries stay on [relay] as well, so an event its socket delivered
  /// before closing, still being verified off the main isolate, reaches the
  /// caller. The query's outcome ignores what [relay] reports once a
  /// replacement has taken the query over.
  void _orphanRequestsOf(Relay relay) {
    final queries = relay.getQueries();
    final counts = relay.takePendingCountQueries();
    final publishes = relay.takeSavedPublishes();
    if (queries.isEmpty && counts.isEmpty && publishes.isEmpty) return;
    final earlier = _orphanedRequests[relay.url];
    _orphanedRequests[relay.url] = _OrphanedRequests(
      [...?earlier?.queries, ...queries],
      [...?earlier?.counts, ...counts],
      {...?earlier?.publishes, ...publishes},
    );
  }

  /// Ends what a removed relay still owed when no replacement for its url
  /// took it over: no socket is left to answer it.
  void _endOrphanedRequests(String url) {
    final orphans = _orphanedRequests.remove(url);
    if (orphans == null) return;
    for (final count in orphans.counts) {
      _failOrphanedCount(count.completer, url, count.id);
    }
    for (final query in orphans.queries) {
      _fireQueryCompleteIfSettled(query.id, afterRelayLost: true);
    }
    for (final eventId in orphans.publishes.keys) {
      _pendingPublishes[eventId]?.onRelayLost(url);
    }
  }

  void _failOrphanedCount(
    Completer<CountResponse> completer,
    String url,
    String id,
  ) {
    if (completer.isCompleted) return;
    completer.completeError(
      CountNotSupportedException(
        '$url left the relay pool before answering COUNT $id',
      ),
    );
  }

  /// Whether a pooled relay is still connecting or replaying [_subscriptions],
  /// and so may yet take a subscription no relay holds.
  bool get _aRelayIsStillReplaying => _relaysStillReplaying.any(
    (relay) =>
        identical(_relays[relay.url], relay) ||
        identical(_cacheRelays[relay.url], relay),
  );

  /// Releases each refused subscription a relay has since taken, and ends
  /// each one no relay holds or can still take.
  void _settleRefusedAwaitingReplay() {
    if (_closed || _refusedAwaitingReplay.isEmpty) return;
    for (final entry in _refusedAwaitingReplay.entries.toList()) {
      if (_getRelaysWithSubscription(
        entry.key,
        forRefusalSettlement: true,
      ).isNotEmpty) {
        _refusedAwaitingReplay.remove(entry.key);
      } else if (!_aRelayIsStillReplaying) {
        _endRefusedSubscription(entry.key, entry.value);
      }
    }
  }

  /// Forgets live subscription [subId], which every relay refused, and tells
  /// its subscriber why.
  void _endRefusedSubscription(String subId, String reason) {
    _subscriptionSilenceProbes.remove(subId)?.cancel();
    _clearLiveEoseWindow(subId);
    _subscriptionEoseFired.remove(subId);
    _liveRequestResends.remove(subId);
    _refusedAwaitingReplay.remove(subId);
    final subscription = _subscriptions.remove(subId);
    _storedEventsPhases.remove(subId);
    _subscriptionCoverage.remove(subId);
    _subscriptionSentAt.remove(subId);
    if (subscription != null) {
      _releaseSubscription(subId);
      subscription.onClosed?.call(reason);
    }
  }

  Relay? getRelay(String url) {
    return _relays[url];
  }

  Future<bool> relayDoQuery(
    Relay relay,
    Subscription subscription,
    bool sendAfterAuth, {
    bool runBeforeConnected = false,
  }) async {
    final scope = subscription.readScope;
    if (!relay.relayStatus.readAccess || scope?.canRead == false) {
      return false;
    }

    relay.relayStatus.onQuery();

    try {
      final message = subscription.toJson();
      log(
        'Dispatching one-shot query ${subscription.id} to ${relay.url} '
        '(filters=${subscription.filters.length})',
      );
      _diagnose(
        RelayDiagnosticSite.queryDispatch,
        RelayDiagnosticLevel.info,
        relay.url,
        'Dispatching one-shot query ${subscription.id} '
        '(filters=${subscription.filters.length})',
      );
      if ((sendAfterAuth || relay.relayStatus.alwaysAuth) &&
          !relay.relayStatus.authed) {
        log('🔐 Auth-required query - sending to trigger AUTH challenge');
        relay.saveQuery(subscription);
        final deadline = DateTime.now().add(perRelaySendTimeout);
        final result = await relay
            .send(message, queueIfFailed: false, deadline: deadline)
            .timeout(perRelaySendTimeout, onTimeout: () => false);
        if (scope?.canRead == false) {
          relay.discardQuery(subscription.id);
          if (result) {
            await relay.send(
              ['CLOSE', subscription.id],
              skipReconnect: true,
              queueIfFailed: false,
            );
          }
          return false;
        }
        if (!result) {
          log(
            '🔐 Auth-required query trigger send failed; query remains saved '
            'for replay after reconnect/auth: ${subscription.id} ${relay.url}',
          );
        }
        _diagnose(
          RelayDiagnosticSite.queryDispatch,
          result ? RelayDiagnosticLevel.info : RelayDiagnosticLevel.warning,
          relay.url,
          'One-shot query ${subscription.id} trigger sent=$result',
        );
        if (result) {
          log('One-shot query ${subscription.id} trigger sent to ${relay.url}');
        }
        return true;
      } else {
        // Skip reconnect during query fan-out to avoid blocking
        // other relays while one dead relay tries exponential backoff.
        // Never queue the REQ, and give the send the same deadline as the
        // timeout: an unsaved query cannot take results, and a REQ written
        // after this returns false would never be closed.
        final result = await relay
            .send(
              message,
              skipReconnect: true,
              queueIfFailed: false,
              deadline: clock.now().add(perRelaySendTimeout),
            )
            .timeout(perRelaySendTimeout, onTimeout: () => false);
        if (result && scope?.canRead == false) {
          await relay.send(
            ['CLOSE', subscription.id],
            skipReconnect: true,
            queueIfFailed: false,
          );
          return false;
        }
        if (result) {
          relay.saveQuery(subscription);
        }
        log(
          'One-shot query ${subscription.id} dispatch to ${relay.url} '
          'succeeded=$result',
        );
        _diagnose(
          RelayDiagnosticSite.queryDispatch,
          result ? RelayDiagnosticLevel.info : RelayDiagnosticLevel.warning,
          relay.url,
          'One-shot query ${subscription.id} dispatch succeeded=$result',
        );
        return result;
      }
    } catch (err, stackTrace) {
      if (scope?.canRead == false) {
        relay.discardQuery(subscription.id);
      }
      _diagnose(
        RelayDiagnosticSite.queryDispatch,
        RelayDiagnosticLevel.error,
        relay.url,
        'One-shot query ${subscription.id} dispatch threw',
        error: err,
        stackTrace: stackTrace,
      );
      log(err.toString());
      relay.relayStatus.onError();
    }

    return false;
  }

  void _broadcaseToCache(Map<String, dynamic> event) {
    // Not remembered in [_ordinaryEventIds]: this runs for every received
    // event, and that volume would evict the ids of in-flight publishes.
    for (final relay in _cacheRelaysSnapshot()) {
      relay.send(["EVENT", event]);
    }
  }

  /// The developer log text for a [frame] from [relay] whose field at [index]
  /// should have been a [type] named [field].
  @visibleForTesting
  String malformedFrameLine(
    Relay relay,
    String field,
    String type,
    int index,
    List<dynamic> frame,
  ) =>
      'Malformed relay frame from ${relay.url}: expected $field '
      'as $type at index $index: $frame';

  /// [frameForLog] stands in for [frame] in the malformed-frame log, for a
  /// frame that names an id which must not be logged.
  String? _stringAt(
    Relay relay,
    List<dynamic> frame,
    int index,
    String field, {
    List<dynamic>? frameForLog,
  }) {
    if (frame.length <= index || frame[index] is! String) {
      log(
        malformedFrameLine(relay, field, 'String', index, frameForLog ?? frame),
      );
      return null;
    }
    return frame[index] as String;
  }

  String? _optionalStringAt(
    Relay relay,
    List<dynamic> frame,
    int index,
    String field, {
    required String defaultValue,
    List<dynamic>? frameForLog,
  }) {
    if (frame.length <= index) {
      return defaultValue;
    }
    return _stringAt(relay, frame, index, field, frameForLog: frameForLog);
  }

  bool? _boolAt(
    Relay relay,
    List<dynamic> frame,
    int index,
    String field, {
    List<dynamic>? frameForLog,
  }) {
    if (frame.length <= index || frame[index] is! bool) {
      log(
        malformedFrameLine(relay, field, 'bool', index, frameForLog ?? frame),
      );
      return null;
    }
    return frame[index] as bool;
  }

  Map<String, dynamic>? _mapAt(
    Relay relay,
    List<dynamic> frame,
    int index,
    String field,
  ) {
    if (frame.length <= index) {
      log(
        'Malformed relay frame from ${relay.url}: missing $field '
        'at index $index: $frame',
      );
      return null;
    }

    final value = frame[index];
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      try {
        return Map<String, dynamic>.from(value);
      } catch (_) {
        // Fall through to the malformed-frame log below.
      }
    }

    log(
      'Malformed relay frame from ${relay.url}: expected $field '
      'as object at index $index: $frame',
    );
    return null;
  }

  int? _intPayloadField(
    Relay relay,
    List<dynamic> frame,
    Map<String, dynamic> payload,
    String field,
  ) {
    final value = payload[field];
    if (value is int) {
      return value;
    }

    log(
      'Malformed relay frame from ${relay.url}: expected payload.$field '
      'as int: $frame',
    );
    return null;
  }

  bool? _optionalBoolPayloadField(
    Relay relay,
    List<dynamic> frame,
    Map<String, dynamic> payload,
    String field, {
    required bool defaultValue,
  }) {
    final value = payload[field];
    if (value == null) {
      return defaultValue;
    }
    if (value is bool) {
      return value;
    }

    log(
      'Malformed relay frame from ${relay.url}: expected payload.$field '
      'as bool: $frame',
    );
    return null;
  }

  /// Session-scoped, insertion-ordered set of `"id:sig"` keys whose Schnorr
  /// signature has already been verified on this isolate. The same event
  /// arriving again from another relay skips the ~0.3ms secp256k1 verify that
  /// otherwise dominates cold start (signature verification was ~42% of
  /// startup CPU in profiling). Eviction is oldest-inserted-first (FIFO); a
  /// duplicate hit is not moved to most-recent, so it is not a true LRU — for
  /// a bounded seen-set that distinction is immaterial.
  ///
  /// The signature is part of the key because a Nostr event id commits to
  /// the event body only, *not* to `sig` — a relay can replay a known id
  /// carrying a different, invalid signature. Keying by id alone would let
  /// that copy skip verification; keying by `(id, sig)` forces a re-verify
  /// whenever the signature differs. Only fresh network verifications are
  /// recorded here, so a known/duplicate hit never masks an unverified copy.
  static const int _verifiedEventKeysCap = 20000;
  final LinkedHashSet<String> _verifiedEventKeys = LinkedHashSet<String>();

  /// Optional lookup for `(event id, signature)` pairs already verified in a
  /// *previous* session.
  ///
  /// Relays re-send events the app already downloaded and persisted, so on
  /// every cold start those events arrive again and would be re-verified. The
  /// app injects a lookup of pairs explicitly recorded as verified in its
  /// local event store. The incoming signature must match the one that was
  /// checked because the id does not commit to `sig`. Must be a cheap,
  /// synchronous, side-effect-free test.
  bool Function(String eventId, String signature)? isKnownVerifiedEvent;

  /// Diagnostic counters for how [_onEvent] treated each incoming event's
  /// signature. Read-only; read by the dedup tests to assert that the skip
  /// branches actually fire. There is no production reader by design — the
  /// periodic verify-stats log was removed to keep the hot path quiet; wire
  /// these into a diagnostics surface if on-device skip-rate visibility is
  /// ever needed.
  int get verifiesPerformed => _verifiesPerformed;
  int get verifiesSkippedKnown => _verifiesSkippedKnown;
  int get verifiesSkippedSessionDup => _verifiesSkippedSessionDup;
  int get verifiesSkippedByPolicy => _verifiesSkippedByPolicy;
  int _verifiesPerformed = 0;
  int _verifiesSkippedKnown = 0;
  int _verifiesSkippedSessionDup = 0;
  int _verifiesSkippedByPolicy = 0;

  /// Records [key] (an `"id:sig"` pair) as verified, evicting the oldest once
  /// the cap is hit.
  void _markEventVerified(String key) {
    _verifiedEventKeys
      ..remove(key)
      ..add(key);
    if (_verifiedEventKeys.length > _verifiedEventKeysCap) {
      _verifiedEventKeys.remove(_verifiedEventKeys.first);
    }
  }

  /// Verifies [event]'s Schnorr signature, off the main isolate when a verify
  /// worker is wired (#5863), else inline via [Event.isSigned]. The caller has
  /// already run [Event.isValid] (id recompute), so only the signature is
  /// checked here. On any worker failure (isolate closed / died) it degrades
  /// to the inline check so a verify never hangs and correctness is preserved.
  Future<bool> _verifySignatureOffMain(
    Event event,
    Map<String, dynamic> eventJson,
  ) async {
    final worker = _verifyWorker;
    if (worker == null) return event.isSigned;
    try {
      return await worker.verify(eventJson);
    } catch (_) {
      return event.isSigned;
    }
  }

  /// Runs [work] after the previous EVENT/EOSE/CLOSED frame that [relay] sent
  /// for [subId], preserving per-subscription in-order delivery once verify is
  /// asynchronous. Errors are swallowed on the retained tail so one bad frame
  /// can't wedge the chain; the returned future still surfaces them to the
  /// immediate caller.
  Future<void> _enqueueOrdered(
    Relay relay,
    String subId,
    Future<void> Function() work,
  ) {
    final key = (relay.url, subId);
    final prev = _orderedFrameTails[key] ?? Future<void>.value();
    final next = prev.then((_) => work());
    final tail = next.catchError((Object _) {});
    _orderedFrameTails[key] = tail;
    // Only the chain's last link removes the entry; a link that finished
    // while a later frame was already queued behind it leaves that frame's
    // tail in place.
    tail.whenComplete(() {
      if (identical(_orderedFrameTails[key], tail)) {
        _orderedFrameTails.remove(key);
      }
    });
    return next;
  }

  /// Fires the one-shot query callback for [subId] once no relay still has it
  /// pending, then forgets the callback.
  ///
  /// Both terminal frames route here: `EOSE` (the relay finished sending
  /// stored events) and `CLOSED` (the relay ended the subscription without
  /// finishing). Either way a default caller must be released rather than left
  /// to burn its whole timeout budget.
  /// Set [afterTerminalFrame] when the call is driven by a relay's own `EOSE`
  /// or `CLOSED`. That is the proof at least one relay is answering, and it is
  /// what arms [querySettleWindow] for whichever relays are still silent.
  /// Set [afterClosedWithoutAnswer] for `CLOSED` frames that cannot prove
  /// absence for callers that require full settlement.
  /// Set [afterFanoutReachedNoRelay] when the REQ fan-out ended with no relay
  /// having taken the query.
  /// Set [afterRelayLost] when a relay that took the query can no longer
  /// answer it; see [_queryLostRelay].
  ///
  /// A fourth fact takes no flag because it is read from the relays
  /// themselves: whether any relay still holds this query while being unable
  /// to answer it. That one is recomputed on every call rather than recorded,
  /// because it can both appear without a status change and disappear again on
  /// a reconnect.
  ///
  /// Every set this records into is written *after* the `callback == null`
  /// return, so a query the caller already abandoned cannot re-enter the
  /// bookkeeping that [_completeQuery] and [unsubscribe] have swept.
  void _fireQueryCompleteIfSettled(
    String subId, {
    bool afterTerminalFrame = false,
    bool afterClosedWithoutAnswer = false,
    bool afterFanoutReachedNoRelay = false,
    bool afterRelayLost = false,
  }) {
    final callback = _queryCompleteCallbacks[subId];
    if (callback == null) return;
    if (afterTerminalFrame) _queryAnswered.add(subId);
    if (afterClosedWithoutAnswer) _queryClosedWithoutAnswer.add(subId);
    if (afterFanoutReachedNoRelay) _queryReachedNoRelay.add(subId);
    if (afterRelayLost) _queryLostRelay.add(subId);
    if (_queryFanoutInProgress.contains(subId)) return;

    final list = [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ];
    // Split what the old single condition collapsed. A relay that owes nothing
    // and a relay that took the REQ and can no longer answer it are very
    // different facts, and only the first means "settled".
    //
    // The second is the hole: a dropped socket, a zombie repair mid-cycle, or
    // a NIP-42 gate the relay has shown is shut. Such a relay is deliberately
    // not waited on — that is what [_canStillSettleQuery] exists to stop — but
    // it leaves exactly the gap a silent relay leaves, and a caller that
    // demanded full settlement must not read the relays that did answer as
    // "every relay says there is nothing".
    //
    // Derived here rather than recorded when the relay goes dark, for two
    // reasons. A silent-relay repair marks the relay unable to settle *before*
    // it fires any status change, so a recorded flag would still be empty in
    // that window. And the state is not permanent: a reconnect re-issues the
    // saved REQ under the same subscription id and its events reach the
    // original caller, so a relay that comes back and answers must stop
    // counting — a sticky flag would report a repaired flap as an inconclusive
    // read and roll back a write that had in fact succeeded.
    var strandedOnBlockedRelay = false;
    for (final r in list) {
      if (!r.checkQuery(subId)) continue;
      // Some relay still owes us a terminal frame for this query.
      if (_canStillSettleQuery(r)) {
        if (_queryAnswered.contains(subId) &&
            !_queriesRequiringFullSettlement.contains(subId)) {
          _armQuerySettleWindow(subId);
        }
        return;
      }
      strandedOnBlockedRelay = true;
    }

    // Nothing is pending — but for a full-settlement caller that only means
    // the query is complete if some relay actually answered it and no relay
    // became stranded. A relay that `CLOSED` the REQ has made no data claim,
    // but it has terminated its copy of the request: waiting cannot turn that
    // refusal into an answer. Complete the transport promptly and let the
    // query outcome report `relayClosed`, which strict compatibility callers
    // map back to an inconclusive result.
    //
    // A fan-out no relay took is the one shape that cannot improve by waiting
    // — see [_queryReachedNoRelay] — and `sentTo` already tells the caller the
    // answer is not authoritative, so it completes now instead of costing the
    // caller its whole deadline.
    // [strandedOnBlockedRelay] joins the two existing reasons to keep waiting.
    // It cannot coincide with [_queryReachedNoRelay]: a fan-out no relay took
    // leaves no relay holding the query, so nothing can be stranded on one.
    // A lost relay ([_queryLostRelay]) cannot answer either, so once nothing
    // else holds the query, waiting on it is as pointless as on no relay.
    if (_queriesRequiringFullSettlement.contains(subId) &&
        !_queryReachedNoRelay.contains(subId) &&
        (strandedOnBlockedRelay ||
            !(_queryAnswered.contains(subId) ||
                _queryLostRelay.contains(subId)))) {
      return;
    }

    _completeQuery(subId, callback);
  }

  /// Bounds how long the relays that have not answered [subId] can hold the
  /// caller, once some other relay has proven the fan-out is being served.
  ///
  /// Only a timer can bound this: a connected relay that never sends `EOSE`
  /// looks identical to one that is about to.
  void _armQuerySettleWindow(String subId) {
    if (_querySettleTimers.containsKey(subId)) return;
    _querySettleTimers[subId] = Timer(querySettleWindow, () {
      _querySettleTimers.remove(subId);
      final callback = _queryCompleteCallbacks[subId];
      if (callback == null) return;
      // A relay mid-NIP-42 is not silent, so the silence bound does not apply
      // to it: it challenged us, and its `OK` is what runs the post-AUTH
      // replay that this query is parked for. Completing here would send
      // `CLOSE` and drop the parked query, and the replay would find nothing.
      // [authHandshakeWindow] is what keeps the re-arming finite.
      if (_queryHasRelayMidHandshake(subId)) {
        _armQuerySettleWindow(subId);
        return;
      }
      // Nor is a relay whose frames for this query are still queued behind a
      // signature check: it answered in time, and its EOSE waits behind those
      // frames, so completing here would drop events it sent while the window
      // was open (#11048). The caller's deadline still ends the query.
      if (_queryHasFramesInFlight(subId)) {
        _armQuerySettleWindow(subId);
        return;
      }
      log(
        'Query $subId settled without ${_queryStragglers(subId)} — '
        'completing on the relays that answered',
      );
      _completeQuery(subId, callback);
    });
  }

  /// Whether any relay still holding [subId] is inside its NIP-42 handshake.
  bool _queryHasRelayMidHandshake(String subId) => [
    ..._relaysSnapshot(),
    ..._tempRelaysSnapshot(),
    ..._cacheRelaysSnapshot(),
  ].any((r) => r.checkQuery(subId) && _hasLiveAuthHandshake(r));

  /// Whether a relay's frames for [subId] are still waiting in, or being
  /// handled by, its [_orderedFrameTails] chain.
  bool _queryHasFramesInFlight(String subId) =>
      _orderedFrameTails.keys.any((key) => key.$2 == subId);

  /// Restarts an armed settle window for [subId] because a relay is still
  /// streaming its result set.
  ///
  /// The window bounds *silence* — a relay that never terminates a REQ gives
  /// off no other signal. A relay part-way through answering is not that: it
  /// is being served, just not finished. Expiring the window under it closes
  /// the REQ mid-stream, and the caller is told the query completed normally,
  /// so a truncated result set is indistinguishable from a complete one.
  ///
  /// No-op unless a window is already armed, so a query nobody has answered
  /// yet still gets the caller's full timeout.
  void _restartQuerySettleWindow(String subId) {
    final armed = _querySettleTimers.remove(subId);
    if (armed == null) return;
    armed.cancel();
    _armQuerySettleWindow(subId);
  }

  /// A relay that owes [subId] its answer and has shown no sign of life for
  /// [quietFor], or null while every such relay is still heard from.
  ///
  /// A relay owes the answer from taking the REQ until it sends `EOSE` or
  /// `CLOSED`, and while a `CLOSED auth-required` leaves the REQ parked for the
  /// replay after NIP-42. One part-way through its answer, or still answering
  /// the requests queued ahead of this one on the same socket, keeps sending
  /// frames; only one that has gone quiet stops, and only time tells the two
  /// apart. A relay mid-handshake is not silent, and neither is one still
  /// dialling to take over a request from the object it replaced, which has
  /// had no socket to send on yet. A relay the pool no longer holds can never
  /// answer, so it counts as silent at once. One replaced by a fresh object
  /// for its url is not that: the replacement takes the REQ over and is
  /// judged in its place (#11343).
  ({String relayUrl, bool leftPool})? relaySilentOnQuery(
    String subId, {
    required Duration quietFor,
  }) {
    final owing = <Relay>{
      ...?_queryOutcomes[subId]?.relaysOwingAnswer,
      for (final relay in [..._relaysSnapshot(), ..._tempRelaysSnapshot()])
        if ((_queriesParkedForAuth[relay]?.contains(subId) ?? false) &&
            relay.checkQuery(subId))
          relay,
    };
    final now = _monotonic.elapsed;
    for (final relay in owing) {
      if (!_holdsRelay(relay)) return (relayUrl: relay.url, leftPool: true);
      if (_hasLiveAuthHandshake(relay) || _relaysTakingOver.contains(relay)) {
        continue;
      }
      final heard = _lastHeardAt[relay];
      if (heard == null || now - heard >= quietFor) {
        return (relayUrl: relay.url, leftPool: false);
      }
    }
    return null;
  }

  /// Whether [relay] is the object the pool holds for its url.
  bool _holdsRelay(Relay relay) =>
      identical(_relays[relay.url], relay) ||
      identical(_tempRelays[relay.url], relay) ||
      identical(_cacheRelays[relay.url], relay);

  /// Relay urls that never answered [subId]; diagnostic only.
  List<String> _queryStragglers(String subId) => [
    for (final r in [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ])
      if (r.checkQuery(subId)) r.url,
  ];

  void _completeQuery(String subId, Function callback) {
    _diagnoseInconclusiveFullSettlementQuery(subId);
    // Judged before [_releaseQuery] takes the query off every relay, which
    // would erase which of them never answered.
    final tracker = _queryOutcomes.remove(subId);
    final outcome = tracker == null
        ? null
        : _concludeQueryOutcome(subId, tracker, atDeadline: false);
    _queryCompleteCallbacks.remove(subId);
    _queryAnswered.remove(subId);
    _queryClosedWithoutAnswer.remove(subId);
    _queryReachedNoRelay.remove(subId);
    _queryLostRelay.remove(subId);
    _queriesRequiringFullSettlement.remove(subId);
    _querySettleTimers.remove(subId)?.cancel();
    _releaseQuery(subId);
    callback();
    if (outcome != null) tracker?.onOutcome?.call(outcome);
  }

  /// Tears down [subId] on every relay that still has it saved.
  ///
  /// The caller is done, so a relay that never produced its terminal frame is
  /// holding a REQ nobody is listening to. Left alone it stays open for the
  /// life of the socket — relays cap concurrent subscriptions, the saved
  /// [Subscription] pins the caller's event box, and both the post-AUTH replay
  /// and the zombie reconnect re-issue it on every future cycle. That matters
  /// most for exactly the relay this path exists for: one that never sends a
  /// terminal frame leaks a subscription per query for the whole session.
  ///
  /// A relay that never answered is also the zombie-socket candidate, so it is
  /// offered to [_repairSilentRelays] first — while [_querySentAt] still holds
  /// the fan-out timestamp that check needs.
  void _releaseQuery(String subId) {
    _rememberReleasedSubId(subId);
    // Query ids repeat, a DM drain's page ids across drains among them, so a
    // finished query must not stay parked for a later rejection to end.
    for (final parked in _queriesParkedForAuth.values) {
      parked.remove(subId);
    }
    for (final held in _queriesHeldAfterEose.values) {
      held.remove(subId);
    }
    _repairRelaysThatNeverAnswered(subId);
    for (final relay in [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ]) {
      if (!relay.checkQuery(subId)) continue;
      if (relay.relayStatus.connected == ClientConnected.connected) {
        unawaited(_afterRelayWork(relay, relay.checkAndCompleteQuery(subId)));
      } else {
        // No socket to send `CLOSE` on; queueing it would only replay a
        // subscription the caller has already abandoned.
        relay.discardQuery(subId);
        _finishBackgroundDrain(relay);
      }
    }
  }

  /// Tears down the live subscription [subId] on every relay holding it.
  ///
  /// The subscription half of [_releaseQuery], and it makes the same
  /// connected-state decision for the same reason. `CLOSE` is a statement
  /// about the current socket: sending it on a disconnected relay drives a
  /// reconnect purely to deliver a teardown frame, and when that fails the
  /// frame is queued into `pendingMessages` — where it names a subscription
  /// that only ever existed on the connection that already died.
  void _releaseSubscription(String subId) {
    _rememberReleasedSubId(subId);
    for (final relay in [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ]) {
      if (relay.relayStatus.connected == ClientConnected.connected) {
        relay.checkAndCompleteSubscription(subId);
      } else {
        relay.discardSubscription(subId);
      }
    }
  }

  /// Whether a query saved on [relay] can still produce a terminal frame, and
  /// therefore deserves to hold [_fireQueryCompleteIfSettled] back.
  ///
  /// A saved query means one of two different things, and only the first is
  /// worth waiting for:
  ///
  /// * the REQ is live on the current socket and its `EOSE`/`CLOSED` is still
  ///   coming, or
  /// * the REQ is parked for replay — the relay refused it with
  ///   `auth-required`, or the socket died under it.
  ///
  /// A parked query is replayed after NIP-42 succeeds or after a reconnect,
  /// both of which land far outside the caller's timeout. Counting it as
  /// outstanding makes *every* query in the app pay its full timeout for as
  /// long as one relay sits behind a closed auth gate, even when the healthy
  /// relays already answered.
  bool _canStillSettleQuery(Relay relay) {
    // A dropped socket cannot deliver the terminal frame for a REQ that was
    // written to it; the reconnect path re-issues the REQ on a fresh socket.
    // A replacement still dialling is the exception: it sends the requests it
    // took over as it connects, and reports `connecting` meanwhile (#11343).
    if (relay.relayStatus.connected != ClientConnected.connected) {
      return _relaysTakingOver.contains(relay);
    }

    // A connection being force-cycled as a zombie reports `connected`
    // throughout, so it would otherwise keep charging concurrent queries the
    // full timeout for the whole repair.
    if (_silentRelayRepairsInFlight.contains(relay.url)) return false;

    // Behind an auth gate the replay only happens if NIP-42 completes. Wait
    // while a handshake is outstanding, and stop waiting once the relay has
    // shown the gate is shut — it refused the REQ with auth-required, refused
    // our AUTH event, or we could never answer its challenge.
    //
    // "No handshake" on its own is not that evidence: a socket is known to
    // gate before a handshake is under way when it refused a write with
    // `auth-required`, and a handshake stops counting as live once it
    // outlives [authHandshakeWindow]. Treating either as settled would drop
    // the results of a read-gated relay that has not refused this read.
    if (relay.relayStatus.alwaysAuth && !relay.relayStatus.authed) {
      if (_hasLiveAuthHandshake(relay)) return true;
      return !(_authGateClosed[relay] ?? false);
    }

    return true;
  }

  /// Whether [relay]'s NIP-42 handshake is outstanding and still inside
  /// [authHandshakeWindow].
  ///
  /// The age check is what stops a relay that accepts our AUTH event and never
  /// answers it from holding queries open for the life of the connection —
  /// nothing else about that relay distinguishes it from one still working.
  bool _hasLiveAuthHandshake(Relay relay) {
    final startedAt = _authHandshakeStartedAt[relay];
    if (startedAt == null) return false;
    return DateTime.now().difference(startedAt) < authHandshakeWindow;
  }

  /// Records that [relay]'s NIP-42 gate is shut and releases whatever was
  /// parked behind it.
  void _closeAuthGate(Relay relay) {
    _authHandshakeStartedAt.remove(relay);
    _authGateClosed[relay] = true;
    _invalidateRelayCoverage(relay, SubscriptionRelayCoverageState.authBlocked);
    _recheckStoredEventsPhasesOf(relay);
    _settleQueriesBlockedBy(relay);
  }

  /// Ends the one-shot queries [relay] refused with `auth-required` and that
  /// wait for the post-AUTH replay, now that it rejected our AUTH on this
  /// connection: nothing will replay them, and a caller demanding full
  /// settlement would otherwise wait out its deadline for a relay that has
  /// already answered (#9468).
  ///
  /// Recorded as `restricted`, NIP-42's "performed AUTH but the key is not
  /// allowed": a final refusal, not one a later AUTH may overturn. A
  /// rejection that is not [rejectionIsFinal], one of
  /// [_inconclusiveAuthRejections], records `auth-required` instead, so a
  /// caller asks again rather than settling. A gate shut only because no AUTH
  /// could be signed is not this case, since the signer may produce one
  /// later, so [_closeAuthGate] alone does not do it.
  void _endQueriesParkedForAuth(Relay relay, {bool rejectionIsFinal = true}) {
    final parked = _queriesParkedForAuth.remove(relay);
    final heldAfterEose = _queriesHeldAfterEose.remove(relay) ?? const {};
    if (parked == null) return;
    for (final subId in parked) {
      if (!relay.checkQuery(subId)) continue;
      // A `CLOSED` refusal ended the relay's subscription; an `EOSE` did not.
      if (heldAfterEose.contains(subId)) {
        unawaited(relay.send(['CLOSE', subId], queueIfFailed: false));
      }
      relay.discardQuery(subId);
      _recordQueryClosed(
        relay,
        subId,
        rejectionIsFinal ? 'restricted' : 'auth-required',
      );
      _fireQueryCompleteIfSettled(
        subId,
        afterTerminalFrame: true,
        afterClosedWithoutAnswer: true,
      );
    }
  }

  /// Whether [frame] is an `EOSE` carrying NIP-42's `auth` hint (42.md:89,
  /// NIP-67) from a relay this socket has not authenticated to, after the
  /// challenge the hint requires: the relay may hold more for an
  /// authenticated reader, so its answer is not complete. Without a challenge
  /// nothing can authenticate, and the hint only marks the answer as not
  /// exhaustive.
  bool _eoseAsksForAuth(Relay relay, List<dynamic> frame) {
    if (relay.relayStatus.authed) return false;
    final hints = frame.length > 2 ? frame[2] : null;
    if (hints is! List || !hints.contains('auth')) return false;
    return _hasLiveAuthHandshake(relay) ||
        _authRejected.contains(relay) ||
        (_authGateClosed[relay] ?? false);
  }

  /// Holds one-shot query [subId] on [relay] for the post-AUTH replay, as an
  /// `auth-required` refusal is held, after an `EOSE` that asked for AUTH.
  void _holdQueryForAuth(Relay relay, String subId) {
    _recordQueryClosed(relay, subId, 'auth-required');
    (_queriesParkedForAuth[relay] ??= {}).add(subId);
    (_queriesHeldAfterEose[relay] ??= {}).add(subId);
    if (!_hasLiveAuthHandshake(relay)) _closeAuthGate(relay);
    if (_authRejected.contains(relay)) _endQueriesParkedForAuth(relay);
  }

  /// Watches [relay]'s connection state so a dropped socket releases the
  /// one-shot queries that were still riding on it.
  ///
  /// [Relay.relayStatusCallback] is a single slot that NIP-46 also uses on its
  /// own (non-pool) relays, so any existing callback is chained rather than
  /// replaced. Wiring is idempotent: `add` is public and re-entrant for relay
  /// types it does not de-duplicate, and a chain that grew per call would
  /// re-run the settle sweep once per `add`.
  void _observeRelayStatus(Relay relay) {
    if (_statusObserved[relay] ?? false) return;
    _statusObserved[relay] = true;
    relay.onPublishReplayDisabled = (eventId) {
      if (_holdsRelay(relay)) {
        _endPublishWithoutWriteAccess(eventId, relay.url);
      }
    };
    relay.onConnectionWorkSettled = () {
      if (relay.relayStatus.connected == ClientConnected.connected &&
          relay.pendingAuthedMessages.isNotEmpty) {
        unawaited(_probePendingAuthedPublish(relay));
      }
      _finishBackgroundDrain(relay);
    };
    relay.onSubscriptionReplayStart = () {
      if (!_holdsRelay(relay)) return;
      for (final subscription in relay.getSubscriptions()) {
        _beginCoverageRequest(relay, subscription);
      }
    };
    final previous = relay.relayStatusCallback;
    relay.relayStatusCallback = () {
      previous?.call();
      if (!_holdsRelay(relay)) return;
      if (relay.relayStatus.connected != ClientConnected.connected) {
        _invalidateRelayCoverage(
          relay,
          SubscriptionRelayCoverageState.disconnected,
        );
      }
      if (identical(_relays[relay.url], relay)) {
        _notifyConnectionStatusChange(relay.url);
      }
      if (relay.relayStatus.connected == ClientConnected.connected) {
        _lastHeardAt[relay] = _monotonic.elapsed;
        if (_authProbeTimers[relay]?.generation != relay.connectionGeneration) {
          _cancelAuthProbeTimer(relay);
        }
      } else {
        _cancelAuthProbeTimer(relay);
        // A socket drop ends any in-flight unauthenticated write on the old
        // connection. Move retained frames back to the head of
        // pendingAuthedMessages so an in-place reconnect re-probes them first
        // instead of stalling on stale hasSentFramesForAuthRetry.
        _prependRetainedAuthFrames(relay);
      }
      // NIP-42 state belongs to one socket: `authed` and `alwaysAuth` are
      // reset with the socket, and a fresh connection is challenged from
      // scratch, if at all. Carrying the handshake markers below across a
      // transition would let a relay that swallowed our AUTH event read as
      // "handshake outstanding" for the rest of the session.
      _backgroundPendingAuthDeadlines.remove(relay);
      _backgroundAuthDrains.remove(relay)?.cancel();
      _forgetAuthState(relay);
      _endAuthRetriesWithoutWriteAccess(relay);
      unawaited(_retryOverSignedInConnection(relay));
      _settleQueriesBlockedBy(relay);
      _recheckStoredEventsPhasesOf(relay);
      if (relay.relayStatus.connected == ClientConnected.connected &&
          relay.pendingAuthedMessages.isNotEmpty) {
        unawaited(_probePendingAuthedPublish(relay));
      }
      if (relay.relayStatus.connected == ClientConnected.disconnect ||
          (relay.relayStatus.connected == ClientConnected.connected &&
              !relay.hasConnectionWork)) {
        _finishBackgroundDrain(relay);
      }
    };
  }

  /// Force-cycles the relays that never produced a terminal frame for the
  /// abandoned query [subId].
  ///
  /// A caller that abandons a query after waiting at least
  /// [minQueryAgeBeforeRepair] has given every relay still holding it a fair
  /// chance to answer, so those relays demonstrably did not. When such a
  /// connection also received no inbound frame of any kind since the REQ was
  /// written, it is the half-open
  /// zombie [_repairSilentRelays] already remediates on the publish side — a
  /// socket that still reports `connected` to every health gate while silently
  /// swallowing everything written to it. Without this, queries never trigger
  /// that repair, so a zombie keeps charging every subsequent query the full
  /// timeout until something else happens to cycle the connection.
  void _repairRelaysThatNeverAnswered(String subId) {
    final sentAt = _querySentAt.remove(subId);
    if (sentAt == null) return;
    // A query released before [minQueryAgeBeforeRepair] proves nothing about
    // the socket; see that field for the two paths that release one early.
    if (DateTime.now().difference(sentAt) < minQueryAgeBeforeRepair) {
      return;
    }
    final silent = [
      for (final relay in [
        ..._relaysSnapshot(),
        ..._tempRelaysSnapshot(),
        ..._cacheRelaysSnapshot(),
      ])
        if (relay.checkQuery(subId)) relay.url,
    ];
    if (silent.isEmpty) return;
    _repairSilentRelays(silent, sentAt);
  }

  /// [_repairRelaysThatNeverAnswered] for live subscriptions.
  ///
  /// A live subscription has no terminal frame, so "the relay still holds it"
  /// is true right up to the CLOSE — silence since the REQ is the whole signal,
  /// and [_repairSilentRelays] is what applies it. A relay that streamed events
  /// or EOSE'd stamped its activity clock and is therefore left alone; one that
  /// swallowed the REQ into a half-open socket is not, which is the case the
  /// feed loads hit. Without this a zombie charges every subsequent feed load
  /// the caller's full timeout until something else happens to cycle it.
  ///
  /// A subscription torn down before [minSubscriptionAgeBeforeRepair] proves
  /// nothing about the socket — the relay may simply not have answered yet —
  /// so it is ignored rather than charged against the connection.
  void _repairRelaysThatNeverServedSubscription(String subId) {
    final sentAt = _subscriptionSentAt.remove(subId);
    if (sentAt == null) return;
    if (DateTime.now().difference(sentAt) < minSubscriptionAgeBeforeRepair) {
      return;
    }
    final silent = [
      for (final relay in [
        ..._relaysSnapshot(),
        ..._tempRelaysSnapshot(),
        ..._cacheRelaysSnapshot(),
      ])
        if (relay.hasSubscriptionById(subId)) relay.url,
    ];
    if (silent.isEmpty) return;
    _repairSilentRelays(silent, sentAt);
  }

  /// [_repairRelaysThatNeverServedSubscription], run *while* the subscription
  /// is still live instead of at its teardown.
  ///
  /// Teardown-time repair only helps the next load; the one the user is
  /// watching has already failed by then. Probing at
  /// [subscriptionSilenceProbe] applies the same evidence — this relay was
  /// sent the REQ and has sent nothing back since — early enough that the
  /// re-issued REQ can still land inside the caller's deadline.
  ///
  /// Two shapes of "sent nothing back" are repaired, because from the caller's
  /// side they are the same failure:
  ///
  /// - **Connected but silent**: the half-open zombie [_repairSilentRelays]
  ///   already handles. Its own filters apply here unchanged, so a relay that
  ///   streamed events or EOSE'd is left alone and [silentRepairCooldown]
  ///   still rate-limits per relay.
  /// - **Not connected**: the REQ was queued rather than written, because
  ///   [relayDoSubscribe] sends with `skipReconnect`. The pool's owner may
  ///   leave minutes between redials of a relay that stays down, so without
  ///   this the frame could sit in `pendingMessages` that long. This branch
  ///   is not gated by [silentRepairCooldown]; it is bounded instead by the
  ///   probe being one-shot per subscription and by [Relay.connect] no-opping a
  ///   relay that is already connected or connecting.
  void _probeSubscriptionSilence(String subId) {
    _subscriptionSilenceProbes.remove(subId);
    if (_closed) return;
    if (!_subscriptions.containsKey(subId)) return;
    final sentAt = _subscriptionSentAt[subId];
    if (sentAt == null) return;

    final silent = <String>[];
    final dropped = <Relay>[];
    for (final relay in [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ]) {
      if (!relay.hasSubscriptionById(subId) ||
          (identical(_relays[relay.url], relay) &&
              isConnectionSuspended(relay.url))) {
        continue;
      }
      if (relay.relayStatus.connected == ClientConnected.connected) {
        silent.add(relay.url);
      } else {
        dropped.add(relay);
      }
    }

    if (silent.isNotEmpty) _repairSilentRelays(silent, sentAt);
    for (final relay in dropped) {
      log(
        '📡 ${relay.url} was sent subscription $subId while disconnected and '
        'has not reconnected; connecting so the queued REQ is written',
      );
      unawaited(_reconnectDroppedRelay(relay));
    }
  }

  /// Connects [relay] so a REQ queued while it was down is actually written.
  ///
  /// As with [_reconnectSilentRelay], the closed-check cannot be reached on
  /// its own — [_probeSubscriptionSilence] is the only caller and it already
  /// refuses on a closed pool — and is kept for a future caller's benefit.
  Future<void> _reconnectDroppedRelay(Relay relay) async {
    if (_closed) return;
    try {
      log('Reconnecting dropped relay ${relay.url}');
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.info,
        relay.url,
        'Reconnecting dropped relay',
      );
      await relay.connect();
    } catch (e, stackTrace) {
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.warning,
        relay.url,
        'Dropped-relay reconnect failed',
        error: e,
        stackTrace: stackTrace,
      );
      log('dropped-relay reconnect failed for ${relay.url}: $e');
    }
  }

  /// Subscription ids that still have a silence probe armed. Tests assert on
  /// this to prove [unsubscribe] disarms the probe, rather than leaning on the
  /// [_probeSubscriptionSilence] no-op guard — which would leave a dropped
  /// `.cancel()` invisible behind a leaked one-shot timer.
  @visibleForTesting
  List<String> get armedSilenceProbeSubscriptionIds =>
      _subscriptionSilenceProbes.keys.toList(growable: false);

  /// Releases the one-shot queries [relay] is parked on once it can no longer
  /// answer them.
  ///
  /// [_fireQueryCompleteIfSettled] only runs off a terminal frame or the end of
  /// fan-out. When a relay goes quiet instead — socket dropped, AUTH refused —
  /// nothing re-runs the check, so the callers blocked behind it have to be
  /// released here.
  void _settleQueriesBlockedBy(Relay relay) {
    if (_canStillSettleQuery(relay)) return;
    for (final query in relay.getQueries()) {
      _fireQueryCompleteIfSettled(query.id);
    }
  }

  Future<void> _onEvent(Relay relay, List<dynamic> json) async {
    _lastHeardAt[relay] = _monotonic.elapsed;
    final messageType = _stringAt(relay, json, 0, 'message type');
    if (messageType == null) return;

    // Log message type + sub ID (full json is too verbose for data frames)
    if (json.length >= 2) {
      final msgSubId = json[1];
      if (messageType == 'CLOSED' || messageType == 'NOTICE') {
        log('📡 Raw message from ${relay.url}: $json');
      } else if (messageType != 'EVENT' && messageType != 'OK') {
        // EVENT is excluded: it is the highest-volume frame, and a reconnect
        // replays a whole subscription window at once. OK is excluded too:
        // its second field is an event id, which may be an ephemeral gift
        // wrap's this pool wrote, and OK logs itself below without naming
        // one. COUNT logs itself below as well, so this mainly covers EOSE
        // and unknown types.
        // Debug-only — the assert closure never runs in profile/release, and
        // logging here unconditionally cost ~6% of main-isolate CPU in
        // on-device profiling (#5957).
        assert(() {
          log('📡 ${relay.url}: $messageType $msgSubId');
          return true;
        }());
      }
    } else {
      log('📡 Raw message from ${relay.url}: $json');
    }

    // A queued frame may be dispatched after the relay reconnected: it still
    // belongs to the socket it arrived on.
    final receivedOnGeneration = relay.connectionGeneration;
    final subId = json.length > 1 && json[1] is String
        ? json[1] as String
        : null;
    final coverageRequest = subId == null
        ? null
        : _coverageRequestVersion(relay, subId);
    final answeredRequest = messageType == 'EOSE' && subId != null
        ? _liveRequestVersion(relay, subId)
        : null;

    // #5863: when an off-main verify worker is wired, serialize the frames
    // that carry or terminate a query per subscription so the asynchronous
    // verify preserves in-order delivery — a terminal frame must not complete
    // a query before its preceding events finish verifying. CLOSED is terminal
    // too: a relay may stream part of a stored replay and then abandon it, so
    // completing on CLOSED out of order would drop the events already in
    // flight. Frames of different subscriptions carry no ordering obligation
    // toward each other and run on independent chains (#7301). A frame whose
    // subscription id is not a string is malformed and belongs to no chain;
    // [_dispatchTypedFrame] logs and drops it without awaiting. With no
    // worker the original synchronous path runs unchanged.
    if (_verifyWorker != null &&
        subId != null &&
        (messageType == 'EVENT' ||
            messageType == 'EOSE' ||
            messageType == 'CLOSED')) {
      final ordered = _enqueueOrdered(
        relay,
        subId,
        () => _dispatchTypedFrame(
          relay,
          json,
          messageType,
          receivedOnGeneration: receivedOnGeneration,
          answeredRequest: answeredRequest,
          coverageRequest: coverageRequest,
        ),
      );
      return messageType == 'EVENT' ? ordered : _afterRelayWork(relay, ordered);
    }
    final dispatched = _dispatchTypedFrame(
      relay,
      json,
      messageType,
      receivedOnGeneration: receivedOnGeneration,
      answeredRequest: answeredRequest,
      coverageRequest: coverageRequest,
    );
    return messageType == 'EVENT'
        ? dispatched
        : _afterRelayWork(relay, dispatched, isAuth: messageType == 'AUTH');
  }

  void _emitCoverage(String subId) {
    final tracker = _subscriptionCoverage[subId];
    if (tracker == null) return;
    _subscriptions[subId]?.onCoverageChanged?.call(
      SubscriptionCoverage(
        deliveredEventCount: tracker.delivered,
        relays: {
          for (final entry in tracker.relays.entries)
            entry.key: SubscriptionRelayCoverage(
              connectionGeneration: entry.value.generation,
              requestRevision: entry.value.revision,
              state: entry.value.state,
              storedEventsComplete:
                  entry.value.state ==
                      SubscriptionRelayCoverageState.complete &&
                  (entry.value.tally.events == 0 ||
                      entry.value.tally.hasExhaustiveFinish),
            ),
        },
      ),
    );
  }

  void _beginCoverageRequest(Relay relay, Subscription subscription) {
    final tracker = _subscriptionCoverage[subscription.id];
    if (tracker == null || !_holdsRelay(relay)) return;
    final previous = tracker.relays[relay.url];
    final requests = previous?.generation == relay.connectionGeneration
        ? previous!.requests
        : _RelayRound(relay.connectionGeneration);
    if (identical(requests, previous?.requests)) requests.resends++;
    tracker.relays[relay.url] = _RelayCoverageRound(
      relay.connectionGeneration,
      (previous?.revision ?? -1) + 1,
      subscription.parsedFilters.length,
      requests,
    );
    _emitCoverage(subscription.id);
  }

  void _invalidateRelayCoverage(
    Relay relay,
    SubscriptionRelayCoverageState state,
  ) {
    if (!_holdsRelay(relay)) return;
    for (final entry in _subscriptionCoverage.entries.toList()) {
      final round = entry.value.relays[relay.url];
      if (round == null || !relay.hasSubscriptionById(entry.key)) continue;
      round.state = state;
      round.revision++;
      _emitCoverage(entry.key);
    }
  }

  (int, int)? _coverageRequestVersion(Relay relay, String subId) {
    final round = _subscriptionCoverage[subId]?.relays[relay.url];
    if (round == null ||
        !_holdsRelay(relay) ||
        !relay.hasSubscriptionById(subId)) {
      return null;
    }
    return (round.generation, round.revision);
  }

  /// EOSE and CLOSED name only a subscription, not the REQ they answer.
  /// On one socket a delayed pre-AUTH answer can arrive after the resend.
  /// Count every owed terminal answer, including one queued before the
  /// revision changed, but leave certification to a current-revision EOSE.
  void _recordCoverageAnswer(Relay relay, String subId, (int, int)? version) {
    final round = _subscriptionCoverage[subId]?.relays[relay.url];
    if (round == null ||
        version == null ||
        version.$1 != relay.connectionGeneration ||
        round.generation != version.$1 ||
        version.$2 > round.revision ||
        !_holdsRelay(relay) ||
        !relay.hasSubscriptionById(subId)) {
      return;
    }
    if (!round.requests.answered) round.requests.answers++;
  }

  _RelayCoverageRound? _currentCoverageRound(
    Relay relay,
    String subId,
    (int, int)? version,
  ) {
    if (version == null ||
        version != _coverageRequestVersion(relay, subId) ||
        version.$1 != relay.connectionGeneration) {
      return null;
    }
    return _subscriptionCoverage[subId]?.relays[relay.url];
  }

  /// Records that [relay] handed over a valid event for [subId], just before
  /// the subscription receives it.
  ///
  /// An event from a relay that has not answered every REQ on the
  /// connection it arrived on is a stored event; that relay now owes the
  /// rest of its batch, by URL, so a replacement relay object for the same
  /// address inherits the debt. A relay starting a batch again, after a
  /// reconnect or a REQ re-sent after AUTH, announces it through
  /// [Subscription.onStoredEventsStart] and reopens the phase. Only a relay
  /// that was sent the REQ counts.
  void _storedEventsPhaseEventDelivered(
    Relay relay,
    String subId,
    int generation,
  ) {
    final phase = _storedEventsPhases[subId];
    if (phase == null) return;
    phase.delivered++;
    if (!relay.hasSubscriptionById(subId)) return;
    phase.expected.add(relay.url);
    final tookPart = phase.rounds.containsKey(relay.url);
    final round = phase.roundFor(relay.url, generation);
    if (round == null) {
      // From an older connection, whose batch the current one replays and
      // the phase waits for. The subscription must not take it as live.
      if (!phase.open) _reopenStoredEventsPhase(phase, subId);
      return;
    }
    if (round.answered) return;
    final batch = (generation, round.resends);
    final previous = phase.batches[relay.url];
    if (previous == batch) return;
    phase.batches[relay.url] = batch;
    phase.sendingStored.add(relay.url);
    if (!phase.open || tookPart) _reopenStoredEventsPhase(phase, subId);
  }

  void _reopenStoredEventsPhase(_StoredEventsPhase phase, String subId) {
    phase.open = true;
    _subscriptions[subId]?.onStoredEventsStart?.call();
  }

  /// Records that [relay] answered [subId] on the connection of
  /// [generation], with EOSE when [completesBatch] and otherwise `CLOSED`.
  /// [dropsRequest] marks a `CLOSED` after which the relay no longer holds
  /// the REQ, so its own reconnect does not send it again.
  ///
  /// Each REQ is answered once: a further answer to one already answered,
  /// such as a `CLOSED` after its EOSE, does not count toward the next. A
  /// `CLOSED` after part of a batch leaves the rest of it owed, so the relay
  /// keeps holding the phase open until a rebuilt connection replays it or
  /// the subscriber stops waiting.
  ///
  /// The EOSE that answers a relay's last REQ ends its batch, which is then
  /// judged, with the NIP-67 hints in [eoseFrame], for whether it may have
  /// stopped at the relay's result-size limit.
  void _storedEventsPhaseAnswered(
    Relay relay,
    String subId,
    int generation, {
    required bool completesBatch,
    bool dropsRequest = false,
    List<dynamic>? eoseFrame,
  }) {
    final phase = _storedEventsPhases[subId];
    if (phase == null) return;
    phase.expected.add(relay.url);
    if (dropsRequest) phase.refused.add(relay.url);
    final round = phase.roundFor(relay.url, generation);
    if (round == null) return;
    final wasAnswered = round.answered;
    if (!wasAnswered) round.answers++;
    if (completesBatch && round.answered) {
      phase.sendingStored.remove(relay.url);
      // A relay that was never sent this REQ can still name its id, which a
      // public pubkey derives, so only a relay holding it is judged.
      if (!wasAnswered && relay.hasSubscriptionById(subId)) {
        _judgeStoredBatch(phase, relay, subId, (
          generation,
          round.resends,
        ), eoseFrame);
      }
    }
    _maybeEndStoredEventsPhase(subId);
  }

  /// Records [relay]'s stored [batch] for [subId] as possibly capped when
  /// what it sent says it may have stopped at its result-size limit, judged
  /// as a one-shot read's relays are.
  void _judgeStoredBatch(
    _StoredEventsPhase phase,
    Relay relay,
    String subId,
    (int, int) batch,
    List<dynamic>? eoseFrame,
  ) {
    final filters = _subscriptions[subId]?.parsedFilters;
    if (filters == null) return;
    final tally = phase.tallyFor(relay.url, batch, filters.length);
    phase.batchTallies.remove(relay.url);
    if (eoseFrame != null) tally.recordEoseHints(eoseFrame);
    if (tally.mayBeCapped(relay, filters)) {
      phase.recordPossiblyCapped(relay.url, tally.oldestCreatedAt);
    }
  }

  /// Counts [relay]'s [event] for [subId] toward whether its stored batch
  /// may have stopped at its result-size limit, when the event belongs to a
  /// stored batch at all.
  void _storedEventsPhaseCountEvent(
    Relay relay,
    String subId,
    int generation,
    Event event,
  ) {
    final filters = _subscriptions[subId]?.parsedFilters;
    if (filters == null) return;
    _storedBatchTally(
      relay,
      subId,
      generation,
      filters.length,
    )?.recordEvent(event, filters);
  }

  /// Records that [relay] sent [subId] an `EVENT` frame the pool dropped
  /// during its stored batch: one outside the filters, or [rejected] as
  /// malformed or not validly signed. Either may have taken a slot of the
  /// relay's result-size limit, so the batch may have stopped short of it.
  void _storedEventsPhaseUnusableFrame(
    Relay relay,
    String subId,
    int generation, {
    required bool rejected,
  }) {
    final filters = _subscriptions[subId]?.parsedFilters;
    if (filters == null) return;
    final tally = _storedBatchTally(relay, subId, generation, filters.length);
    if (tally == null) return;
    if (rejected) {
      tally.rejected += 1;
    } else {
      tally.outsideFilter += 1;
    }
  }

  /// The tally of the batch a frame from [relay] on the connection of
  /// [generation] belongs to, or null when it belongs to none: the phase is
  /// gone, the relay was never sent the REQ, or the frame came from an older
  /// connection.
  RelayAnswerTally? _storedBatchTally(
    Relay relay,
    String subId,
    int generation,
    int filterCount,
  ) {
    final phase = _storedEventsPhases[subId];
    if (phase == null || !relay.hasSubscriptionById(subId)) return null;
    final batch = phase.storedBatchOf(relay.url, generation);
    if (batch == null) return null;
    return phase.tallyFor(relay.url, batch, filterCount);
  }

  /// Records that the pool re-sent [subId]'s REQ to [relay] on its current
  /// connection. The relay answers it again, after replaying its stored
  /// events.
  void _recordLiveRequestResent(Relay relay, String subId) {
    final coverageSubscription = _subscriptions[subId];
    if (coverageSubscription != null) {
      _beginCoverageRequest(relay, coverageSubscription);
    }
    if (_subscriptions[subId]?.onEose != null) {
      final resends = _liveRequestResends.putIfAbsent(subId, () => {});
      resends.update(relay.url, (count) => count + 1, ifAbsent: () => 1);
    }
    final phase = _storedEventsPhases[subId];
    if (phase == null) return;
    phase.expected.add(relay.url);
    phase.roundFor(relay.url, relay.connectionGeneration)?.resends++;
  }

  /// Ends [subId]'s stored-events phase when nothing it can still receive
  /// from a stored replay is outstanding.
  ///
  /// Relays are followed by URL, because a reconnect can replace the relay
  /// object for an address (`RelayManager` does for every relay on app
  /// resume). An address holds the phase open while it owes the rest of a
  /// batch it started sending, even disconnected, since its reconnect
  /// replays that batch; while its NIP-42 handshake is live, since the pool
  /// re-sends the REQ once it succeeds; and while its relay is connected or
  /// still connecting and has not answered every REQ on its current
  /// connection. An address that left the pool, refused our AUTH, dropped
  /// before sending anything, or refused the REQ itself holds nothing open,
  /// and neither does a temp relay another caller opened, which is never
  /// sent this REQ. At least one
  /// relay must have answered on its current connection, so a phase in which
  /// nothing was reachable does not end.
  ///
  /// The count handed to [Subscription.onStoredEventsEnd] includes every
  /// event the answering relays sent before their EOSE: a relay's EVENT and
  /// EOSE frames reach this pool in order, through [_enqueueOrdered] when a
  /// verify worker is set and through one suspension each otherwise.
  void _maybeEndStoredEventsPhase(String subId) {
    final phase = _storedEventsPhases[subId];
    final subscription = _subscriptions[subId];
    if (phase == null || subscription == null || !phase.open) return;
    for (final relay in [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ]) {
      if (relay.hasSubscriptionById(subId)) phase.expected.add(relay.url);
    }
    var answered = false;
    for (final url in phase.expected) {
      final pooled = _relays[url];
      final relay = pooled ?? _tempRelays[url] ?? _cacheRelays[url];
      if (relay == null) continue;
      if (pooled == null && !relay.hasSubscriptionById(subId)) continue;
      if (phase.sendingStored.contains(url)) return;
      if (phase.refused.contains(url) && !relay.hasSubscriptionById(subId)) {
        continue;
      }
      final gateClosed = _authGateClosed[relay] ?? false;
      // No age limit here, unlike for queries: a remote signer can take
      // longer, and the subscriber bounds its own wait.
      if (!gateClosed && _authHandshakeStartedAt.containsKey(relay)) return;
      if (phase.answeredOn(url, relay.connectionGeneration)) {
        answered = true;
        continue;
      }
      if (gateClosed) continue;
      final status = relay.relayStatus.connected;
      if (relay.isSocketConnecting ||
          status == ClientConnected.connected ||
          status == ClientConnected.connecting) {
        return;
      }
    }
    if (!answered) return;
    phase.open = false;
    final possiblyCapped = Map<String, int?>.unmodifiable(phase.possiblyCapped);
    phase.possiblyCapped.clear();
    subscription.onStoredEventsEnd?.call(
      StoredEventsEnd(
        deliveredEventCount: phase.delivered,
        possiblyCappedRelays: possiblyCapped,
      ),
    );
  }

  /// The relays whose stored batch for live subscription [subId] has been
  /// judged possibly capped since its stored-events phase last ended, as
  /// [Subscription.onStoredEventsEnd] will report them, without ending the
  /// phase or clearing them. Empty for a subscription with no such phase.
  ///
  /// A subscriber that stops waiting for the phase to end, because a slow
  /// relay holds it open, reads this before acting on what has arrived.
  Map<String, int?> storedEventsPossiblyCapped(String subId) =>
      Map<String, int?>.unmodifiable(
        _storedEventsPhases[subId]?.possiblyCapped ?? const <String, int?>{},
      );

  /// Re-checks the stored-events phases [relay] takes part in after its
  /// connection state or AUTH gate changed: a relay that dropped before
  /// sending anything, or whose AUTH was refused, stops holding them open.
  void _recheckStoredEventsPhasesOf(Relay relay) {
    for (final entry in _storedEventsPhases.entries.toList()) {
      if (entry.value.expected.contains(relay.url) ||
          relay.hasSubscriptionById(entry.key)) {
        _maybeEndStoredEventsPhase(entry.key);
      }
    }
  }

  /// Re-checks the stored-events phases the relay at [url] took part in,
  /// once it has left the pool.
  void _recheckStoredEventsPhasesFor(String url) {
    for (final entry in _storedEventsPhases.entries.toList()) {
      if (entry.value.expected.contains(url)) {
        _maybeEndStoredEventsPhase(entry.key);
      }
    }
  }

  /// Fires live subscription [subId]'s [Subscription.onEose] once every relay
  /// that holds its REQ has sent EOSE.
  ///
  /// Until it first fires, the relays that still owe EOSE hold it for no
  /// longer than [subscriptionEoseSettleWindow] of their silence after the
  /// first EOSE. Nothing else bounds them: a relay that never connected sends
  /// nothing, and one that refused the REQ with `NOTICE`, which names no
  /// subscription (NIP-01 sets no rules for it), keeps the REQ saved and
  /// stays connected. Either one held it for good (#9007). After it has
  /// fired, it fires again only once every relay has sent EOSE since, as
  /// after a reconnect replays the REQ everywhere.
  void _maybeFireLiveEose(String subId, {bool settleWindowElapsed = false}) {
    final onEose = _subscriptions[subId]?.onEose;
    final eosed = _subscriptionEoseRelays[subId];
    if (onEose == null || eosed == null || eosed.isEmpty) return;
    final holders = _getRelaysWithSubscription(subId);
    if (holders.isEmpty) {
      _clearLiveEoseWindow(subId);
      return;
    }
    final owing = [
      for (final relay in holders.values)
        if (eosed[relay.url] != _liveRequestVersion(relay, subId)) relay.url,
    ];
    // The timer is not on the ordered frame chain. Do not close a bounded
    // read while an owing relay's already-received frames await verification.
    if (owing.isNotEmpty &&
        (!settleWindowElapsed ||
            owing.any((url) => _orderedFrameTails.containsKey((url, subId))))) {
      if (!_subscriptionEoseFired.contains(subId)) _armEoseSettleWindow(subId);
      return;
    }
    if (owing.isNotEmpty) {
      final message =
          'Live subscription $subId ended its EOSE wait after '
          '${subscriptionEoseSettleWindow.inMilliseconds}ms of silence from '
          '${owing.length} relay(s)';
      log(message);
      _diagnose(
        RelayDiagnosticSite.requestSettlement,
        RelayDiagnosticLevel.info,
        RelayDiagnostic.poolScope,
        message,
      );
    }
    _clearLiveEoseWindow(subId);
    _subscriptionEoseFired.add(subId);
    onEose();
  }

  void _armEoseSettleWindow(String subId) {
    if (_closed || _subscriptionEoseSettleTimers.containsKey(subId)) return;
    _subscriptionEoseSettleTimers[subId] = Timer(
      subscriptionEoseSettleWindow,
      () {
        _subscriptionEoseSettleTimers.remove(subId);
        _maybeFireLiveEose(subId, settleWindowElapsed: true);
      },
    );
  }

  void _clearLiveEoseWindow(String subId) {
    _subscriptionEoseRelays.remove(subId);
    _subscriptionEoseSettleTimers.remove(subId)?.cancel();
  }

  /// A replayed REQ must draw a fresh EOSE once all previous answers are gone.
  void _withdrawLiveEose(String subId, String relayUrl) {
    final eosed = _subscriptionEoseRelays[subId];
    if (eosed == null) return;
    eosed.remove(relayUrl);
    if (eosed.isEmpty) _clearLiveEoseWindow(subId);
  }

  /// Restarts [subId]'s armed EOSE settle window because [relay], which holds
  /// its REQ and still owes it EOSE, is sending it events: part-way through
  /// its stored events, or replaying them after a reconnect, it is being
  /// served, not silent. A relay that already sent EOSE is streaming live
  /// events instead, and restarting for those would hold the window open for
  /// as long as the subscription is busy.
  void _restartEoseSettleWindow(Relay relay, String subId) {
    final armed = _subscriptionEoseSettleTimers[subId];
    if (armed == null) return;
    if (!_relayHoldsLiveRequest(relay, subId)) return;
    if (_subscriptionEoseRelays[subId]?[relay.url] ==
        _liveRequestVersion(relay, subId)) {
      return;
    }
    _subscriptionEoseSettleTimers.remove(subId);
    armed.cancel();
    _armEoseSettleWindow(subId);
  }

  bool _relayHoldsLiveRequest(Relay relay, String subId) =>
      relay.hasSubscriptionById(subId) &&
      (identical(_relays[relay.url], relay) ||
          identical(_tempRelays[relay.url], relay) ||
          identical(_cacheRelays[relay.url], relay));

  /// Identifies the current REQ across reconnects and resends on one socket.
  (int, int) _liveRequestVersion(Relay relay, String subId) =>
      (relay.connectionGeneration, _liveRequestResends[subId]?[relay.url] ?? 0);

  /// Records that [relay] sent [subId] an `EVENT` frame the pool rejected,
  /// on the connection of [generation]. The frame may have taken a slot of
  /// the relay's `limit`, so a one-shot query's outcome treats the relay as
  /// possibly capped, as it does one that answered outside the filter, and
  /// so does a live subscription's stored batch.
  void _recordRejectedEvent(
    Relay relay,
    String subId,
    int generation,
    (int, int)? coverageRequest,
  ) {
    final coverage = _currentCoverageRound(relay, subId, coverageRequest);
    if (coverage?.state == SubscriptionRelayCoverageState.pending) {
      coverage!.tally.rejected++;
    }
    if (_subscriptions[subId] != null) {
      _storedEventsPhaseUnusableFrame(relay, subId, generation, rejected: true);
      return;
    }
    if (relay.getRequestSubscription(subId) == null) return;
    _queryOutcomes[subId]?.recordRejectedEvent(relay);
  }

  /// Reports [event], which [relay] sent for [subId] while that read was
  /// open, dropped because the read ended during the event's signature
  /// check. Without it a support log cannot tell this event from one that
  /// never arrived (#11048). [subId] is printed as is: the pool held it when
  /// the frame arrived, so it is not text the relay chose.
  void _reportInFlightEventDrop(
    Relay relay,
    String subId,
    String readType,
    Event event,
  ) {
    // Relay URLs can include credentials or other private routing data.
    // Report the endpoint's host and port, not the full connection URL.
    final uri = Uri.tryParse(relay.url);
    final endpoint = uri == null || uri.host.isEmpty
        ? '(unknown relay)'
        : Uri(scheme: uri.scheme, host: uri.host, port: uri.port).toString();
    _diagnose(
      RelayDiagnosticSite.inFlightEventDrop,
      RelayDiagnosticLevel.debug,
      endpoint,
      'Dropped event ${event.id} (kind ${event.kind}) for $readType $subId, '
      "which ended while the event's signature was being checked",
    );
  }

  Future<void> _dispatchTypedFrame(
    Relay relay,
    List<dynamic> json,
    String messageType, {
    required int receivedOnGeneration,
    required (int, int)? answeredRequest,
    required (int, int)? coverageRequest,
  }) async {
    if (messageType == 'EVENT') {
      try {
        final subId = _stringAt(relay, json, 1, 'EVENT subscription id');
        if (subId == null) return;

        // Nothing is listening for [subId] any more: the query was released
        // or the subscription torn down mid-replay. The verify this frame
        // would spend is what the live subscriptions behind it are waiting on
        // (#7301). The post-verify lookup below stays, because the recipient
        // can also go away during the await.
        if (_subscriptions[subId] == null &&
            relay.getRequestSubscription(subId) == null) {
          return;
        }
        // Taken now: the read may end during the verify below.
        final readType = _subscriptions[subId] != null
            ? 'subscription'
            : 'query';

        final eventJson = _mapAt(relay, json, 2, 'EVENT payload');
        if (eventJson == null) {
          _recordRejectedEvent(
            relay,
            subId,
            receivedOnGeneration,
            coverageRequest,
          );
          return;
        }

        final Event event;
        try {
          event = Event.fromJson(eventJson);
        } catch (err) {
          log('Dropping malformed relay event from ${relay.url}: $err');
          _recordRejectedEvent(
            relay,
            subId,
            receivedOnGeneration,
            coverageRequest,
          );
          return;
        }

        // Cheap integrity check first: [Event.isValid] recomputes the
        // sha256 id from the event's own content, so a tampered payload is
        // rejected here without touching the expensive EC verifier.
        if (!event.isValid) {
          log(
            'Dropping relay event with invalid id '
            'from ${relay.url}: eventId=${event.id}',
          );
          _recordRejectedEvent(
            relay,
            subId,
            receivedOnGeneration,
            coverageRequest,
          );
          return;
        }

        // Skip the expensive Schnorr verify when this exact `(id, sig)` pair
        // is already trusted. The event id commits to the body but not to
        // `sig`, so trust is keyed by both — a replayed id carrying a
        // different signature falls through to a full verify below.
        //  - Pairs verified in a previous session (known to the injected
        //    [isKnownVerifiedEvent] store) skip re-verify on cold start.
        //  - Pairs verified earlier this session (a duplicate delivery of the
        //    same event from another relay) skip re-verify.
        // Only fresh network verifications are recorded in [_verifiedEventKeys]
        // so a known/duplicate hit never masks an unverified network copy.
        if (event.sig.isEmpty) {
          log(
            'Dropping relay event with empty signature '
            'from ${relay.url}: eventId=${event.id}',
          );
          _recordRejectedEvent(
            relay,
            subId,
            receivedOnGeneration,
            coverageRequest,
          );
          return;
        }

        final verifyKey = '${event.id}:${event.sig}';
        var signatureVerified = true;
        if (_verifiedEventKeys.contains(verifyKey)) {
          _verifiesSkippedSessionDup++;
        } else if (isKnownVerifiedEvent?.call(event.id, event.sig) ?? false) {
          _verifiesSkippedKnown++;
        } else if (_shouldVerifySignature(relay)) {
          if (await _verifySignatureOffMain(event, eventJson)) {
            _markEventVerified(verifyKey);
            _verifiesPerformed++;
          } else {
            log(
              'Dropping relay event with invalid signature '
              'from ${relay.url}: eventId=${event.id}',
            );
            // Decided after an await, off the main isolate when a verify
            // worker is wired; the query may have ended meanwhile, and then
            // there is no outcome left to record on.
            _recordRejectedEvent(
              relay,
              subId,
              receivedOnGeneration,
              coverageRequest,
            );
            return;
          }
        } else {
          _verifiesSkippedByPolicy++;
          signatureVerified = false;
        }
        if (signatureVerified) {
          event.markSignatureVerified();
        }

        final poolSubscription = _subscriptions[subId];
        final querySubscription = poolSubscription == null
            ? relay.getRequestSubscription(subId)
            : null;
        final subscription = poolSubscription ?? querySubscription;

        if (subscription == null) {
          _reportInFlightEventDrop(relay, subId, readType, event);
          return;
        }

        // Liveness before admission: a frame arriving is progress whether or
        // not we wanted its contents. Both of these say "this relay is still
        // working", which is a property of the socket, not of the payload.
        relay.relayStatus.noteReceive();
        if (querySubscription != null) {
          // The relay is mid-answer for this one-shot query, so it has not
          // gone silent. Restart the grace period rather than cutting its
          // result set off part-way through.
          _restartQuerySettleWindow(subId);
        } else {
          _restartEoseSettleWindow(relay, subId);
        }

        if (!subscription.matchesEvent(event)) {
          log(
            'Dropping relay event that does not match subscription filter '
            'from ${relay.url}: eventId=${event.id}, subId=$subId',
          );
          if (querySubscription != null) {
            // A relay that does not honour the filter may have spent its
            // limit on events the query never asked for.
            _queryOutcomes[subId]?.recordOffFilterEvent(relay);
          } else {
            final coverage = _currentCoverageRound(
              relay,
              subId,
              coverageRequest,
            );
            if (coverage?.state == SubscriptionRelayCoverageState.pending) {
              coverage!.tally.outsideFilter++;
            }
            _storedEventsPhaseUnusableFrame(
              relay,
              subId,
              receivedOnGeneration,
              rejected: false,
            );
          }
          return;
        }

        if (querySubscription != null) {
          // Counted before the block list below: an event hidden from the
          // caller still took a slot in the relay's `limit`.
          _queryOutcomes[subId]?.recordEvent(relay, event);
        }

        if ((relay.relayStatus.relayType != RelayType.cache)) {
          var event = Map<String, dynamic>.from(eventJson);
          var kind = event["kind"];
          if (!cacheAvoidEvents.contains(kind)) {
            event["sources"] = [relay.url];
            _broadcaseToCache(event);
          }
        }

        if (poolSubscription != null) {
          // Counted before the block list, as a query's events are: an event
          // hidden from the subscriber still took a slot in the relay's
          // limit.
          final coverage = _currentCoverageRound(relay, subId, coverageRequest);
          if (coverage?.state == SubscriptionRelayCoverageState.pending) {
            coverage!.tally.recordEvent(event, subscription.parsedFilters);
          }
          _storedEventsPhaseCountEvent(
            relay,
            subId,
            receivedOnGeneration,
            event,
          );
        }

        // check block pubkey
        for (var eventFilter in eventFilters) {
          if (eventFilter.check(event)) {
            return;
          }
        }

        if (relay.relayStatus.relayType == RelayType.cache) {
          // local message read source from json
          var sources = eventJson["sources"];
          if (sources != null && sources is List) {
            for (var source in sources) {
              event.sources.add(source);
            }
          }
          // mark this event is from local relay.
          event.cacheEvent = true;
        } else {
          event.sources.add(relay.url);
        }
        if (poolSubscription != null) {
          _storedEventsPhaseEventDelivered(relay, subId, receivedOnGeneration);
        }
        subscription.onEvent(event);
        final tracker = _subscriptionCoverage[subId];
        if (poolSubscription != null &&
            tracker != null &&
            coverageRequest != null) {
          tracker.delivered++;
          _emitCoverage(subId);
        }
      } catch (err) {
        log(err.toString());
      }
    } else if (messageType == 'EOSE') {
      final subId = _stringAt(relay, json, 1, 'EOSE subscription id');
      if (subId == null) return;
      // Debug-only: EOSE is a per-settlement frame, and logging it
      // unconditionally cost ~6% of main-isolate CPU in on-device profiling
      // (#5957). The assert closure never runs in profile/release; the
      // structured diagnostic below carries the settlement to injected sinks.
      assert(() {
        log('Relay ${relay.url} settled request $subId with EOSE');
        return true;
      }());
      _diagnose(
        RelayDiagnosticSite.requestSettlement,
        RelayDiagnosticLevel.info,
        relay.url,
        'Relay settled request ${_subscriptionIdForDiagnostics(relay, subId)} '
        'with EOSE',
      );
      // Recorded before the await: `checkAndCompleteQuery` forgets the query
      // at once, and a completion that runs while its CLOSE is in flight
      // would otherwise find this relay gone without an answer.
      if (relay.checkQuery(subId)) {
        if (!_holdsRelay(relay)) {
          // A removed/replaced relay kept its queries only so already-received
          // events still verifying reach the caller. Its late EOSE must not
          // arm settlement against the replacement.
          relay.discardQuery(subId);
          return;
        }
        _queryOutcomes[subId]?.recordEose(relay, json);
        if (_eoseAsksForAuth(relay, json)) {
          _holdQueryForAuth(relay, subId);
          return;
        }
      }
      var isQuery = await relay.checkAndCompleteQuery(subId);
      if (isQuery) {
        _fireQueryCompleteIfSettled(subId, afterTerminalFrame: true);
      } else {
        _recordCoverageAnswer(relay, subId, coverageRequest);
        final round = _currentCoverageRound(relay, subId, coverageRequest);
        if (round?.state == SubscriptionRelayCoverageState.pending &&
            round!.requests.answered) {
          round.tally.recordEoseHints(json);
          round.state =
              round.tally.hints.contains('auth') || _hasLiveAuthHandshake(relay)
              ? SubscriptionRelayCoverageState.authBlocked
              : round.tally.mayBeCapped(
                  relay,
                  _subscriptions[subId]!.parsedFilters,
                )
              ? SubscriptionRelayCoverageState.possiblyCapped
              : SubscriptionRelayCoverageState.complete;
          _emitCoverage(subId);
        }
        _storedEventsPhaseAnswered(
          relay,
          subId,
          receivedOnGeneration,
          completesBatch: true,
          eoseFrame: json,
        );
        if (_subscriptions[subId]?.onEose != null &&
            answeredRequest != null &&
            answeredRequest == _liveRequestVersion(relay, subId) &&
            _relayHoldsLiveRequest(relay, subId)) {
          (_subscriptionEoseRelays[subId] ??= {})[relay.url] = answeredRequest;
          _maybeFireLiveEose(subId);
        }
      }
    } else if (messageType == "OK") {
      log(okResponseLine(relay, json));

      // A mistyped field is logged with its frame, which can name a wrap.
      final loggedFrame = _okFrameForLog(json);
      // Check if this OK is for an AUTH event
      final eventId = _stringAt(
        relay,
        json,
        1,
        'OK event id',
        frameForLog: loggedFrame,
      );
      if (eventId == null) return;
      final success = _boolAt(
        relay,
        json,
        2,
        'OK success',
        frameForLog: loggedFrame,
      );
      if (success == null) return;
      final message = _optionalStringAt(
        relay,
        json,
        3,
        'OK message',
        defaultValue: '',
        frameForLog: loggedFrame,
      );
      if (message == null) return;
      if (success) _onWatchedAcceptance(eventId, relay.url);
      final settlementReason = success
          ? ''
          : ' (reason=${relayRefusalCategoryForDiagnostics(message)})';
      _diagnose(
        RelayDiagnosticSite.requestSettlement,
        success ? RelayDiagnosticLevel.info : RelayDiagnosticLevel.warning,
        relay.url,
        'Relay settled event '
        '${_sentEventIdForLog(eventId)} with OK '
        'accepted=$success$settlementReason',
      );

      // The relay has spoken for this event. Unless it refused for a reason
      // NIP-42 can fix on this socket, a frame retained by
      // [_retainForAuthRetry] has served its purpose and must not be replayed
      // after a later, unrelated AUTH.
      final settledRetainedFrame =
          success ||
              _authRejected.contains(relay) ||
              !_shouldRetryPublishAfterAuth(
                relay: relay,
                eventId: eventId,
                message: message,
              )
          ? relay.takeSentFrame(eventId)
          : null;
      // This socket has answered, so a reconnect has nothing to send again;
      // an `auth-required` refusal is re-sent by the NIP-42 retry instead.
      relay.forgetPublish(eventId);

      // Check if this OK is for a publish we are awaiting.
      //
      // Trackers are keyed on event id alone, so without the membership check
      // any connected relay could accept or reject a publish it was never
      // sent — deciding the outcome of, say, a narrowly targeted direct
      // message it has no part in.
      final pendingPublish = _pendingPublishes[eventId];
      final publishTracker =
          pendingPublish != null && pendingPublish.isTarget(relay.url)
          ? pendingPublish
          : null;
      if (pendingPublish != null && publishTracker == null) {
        log(
          '📡 Ignoring OK for ${_sentEventIdForLog(eventId)} from '
          '${relay.url}: not a publish target',
        );
      }
      if (publishTracker != null) {
        if (success) {
          _removeAuthRequiredPublish(eventId, relay.url);
          publishTracker.onAccepted(relay.url);
        } else if (_shouldRetryPublishAfterAuth(
          relay: relay,
          eventId: eventId,
          message: message,
        )) {
          final originalMessage = publishTracker.message;
          final deadline = publishTracker.deadline;
          if (originalMessage == null || deadline == null) {
            publishTracker.onRejected(relay.url, message);
          } else {
            _trackAuthRequiredPublish(
              relay: relay,
              message: originalMessage,
              tracker: publishTracker,
              reason: message,
              deadline: deadline,
            );
            await _retryOverSignedInConnection(relay);
          }
        } else {
          _removeAuthRequiredPublish(eventId, relay.url);
          publishTracker.onRejected(relay.url, message);
        }
      }

      // Check if this is responding to our AUTH event
      final answeredEpoch = _pendingAuthEvents[relay]?.remove(eventId);
      if (answeredEpoch != null) {
        // An AUTH for a challenge the relay has since replaced, or for an
        // earlier socket, is not the handshake now in progress.
        final isCurrent = answeredEpoch == _authEpoch[relay];
        if (success || isCurrent) _authHandshakeStartedAt.remove(relay);

        if (success) {
          _cancelAuthProbeTimer(relay);
          final wasAuthed = relay.relayStatus.authed;
          relay.relayStatus.authed = true;
          if (!wasAuthed && identical(_relays[relay.url], relay)) {
            _notifyConnectionStatusChange(relay.url);
          }
          _queriesParkedForAuth.remove(relay);
          _queriesHeldAfterEose.remove(relay);
          _authRejected.remove(relay);
          log('🔐 AUTH succeeded for ${relay.url}');
          _diagnose(
            RelayDiagnosticSite.authentication,
            RelayDiagnosticLevel.info,
            relay.url,
            'Relay authentication succeeded',
          );

          // Replay retained first-write / probe frames ahead of messages
          // parked behind the challenge so publish order is preserved.
          for (final frame in relay.drainSentFramesForAuthRetry()) {
            relay.sendFrame(frame);
          }

          // Send pending messages
          final pendingAuthed = List<List<dynamic>>.of(
            relay.pendingAuthedMessages,
          );
          relay.pendingAuthedMessages.clear();
          for (var message in pendingAuthed) {
            relay.sendFrame(message);
          }

          // Send subscriptions
          if (relay.hasSubscription()) {
            var subs = relay.getSubscriptions();
            log(
              '🔐 AUTH post-auth: re-sending ${subs.length} '
              'subscriptions to ${relay.url}',
            );
            for (var subscription in subs) {
              log(
                '🔐 AUTH post-auth: sending ${subscription.id} '
                '${relay.url}',
              );
              _recordLiveRequestResent(relay, subscription.id);
              relay.send(subscription.toJson());
            }
          } else {
            log(
              '🔐 AUTH post-auth: NO subscriptions saved for '
              '${relay.url}',
            );
          }

          // Re-issue one-shot queries. Their pre-auth REQ was sent to trigger
          // the challenge and may have been CLOSED with auth-required, so the
          // saved query still needs to run once the relay accepts us.
          for (final query in relay.getQueries()) {
            if (query.readScope?.canRead == false) {
              relay.discardQuery(query.id);
              continue;
            }
            log('🔐 AUTH post-auth: re-sending query ${query.id} ${relay.url}');
            relay.send(query.toJson(), queueIfFailed: false);
          }
          await _retryAuthRequiredPublishesForRelay(relay);
        } else if (!isCurrent) {
          log('🔐 AUTH for a superseded challenge rejected by ${relay.url}');
        } else if (relay.relayStatus.authed) {
          // The socket accepted an earlier AUTH, which this rejection does
          // not take back: the gate is already open.
          log(
            '🔐 AUTH rejected by ${relay.url}, which already accepted one on '
            'this socket',
          );
        } else {
          final diagnosticReason = relayRefusalCategoryForDiagnostics(message);
          log('🔐 AUTH failed for ${relay.url}: reason=$diagnosticReason');
          _diagnose(
            RelayDiagnosticSite.authentication,
            RelayDiagnosticLevel.warning,
            relay.url,
            'Relay authentication failed (reason=$diagnosticReason)',
          );
          _rejectAuthRequiredPublishesForRelay(relay, message);
          // The gate stayed shut, so the queries parked for the post-AUTH
          // replay will never be replayed.
          final rejectionIsFinal = !_inconclusiveAuthRejections.contains(
            diagnosticReason,
          );
          if (rejectionIsFinal) _authRejected.add(relay);
          _endQueriesParkedForAuth(relay, rejectionIsFinal: rejectionIsFinal);
          _closeAuthGate(relay);
          _cancelAuthProbeTimer(relay);
        }
      }

      if (settledRetainedFrame != null) {
        if (!relay.hasSentFramesForAuthRetry) {
          _cancelAuthProbeTimer(relay);
        }
        if (relay.pendingAuthedMessages.isNotEmpty) {
          await _probePendingAuthedPublish(relay);
        } else {
          _finishBackgroundDrain(relay);
        }
      }
    } else if (messageType == "NOTICE") {
      log('📡 NOTICE from ${relay.url}: $json');
      final message = _stringAt(relay, json, 1, 'NOTICE message');
      if (message == null) return;
      _diagnose(
        RelayDiagnosticSite.notice,
        RelayDiagnosticLevel.warning,
        relay.url,
        'Relay NOTICE: ${relayNoticeForDiagnostics(message)}',
      );
      final namesCount = message == _unknownCountCommandNotice;
      if (namesCount || message == _unknownCommandNotice) {
        relay.handleCountUnknownCommandNotice(message, namesCount: namesCount);
      }

      if (onNotice != null) {
        onNotice!(relay.url, message);
      }
    } else if (messageType == "AUTH") {
      try {
        // auth needed
        log('🔐 AUTH challenge received from ${relay.url}');
        _diagnose(
          RelayDiagnosticSite.authentication,
          RelayDiagnosticLevel.info,
          relay.url,
          'Relay requested authentication',
        );
        final challenge = _stringAt(relay, json, 1, 'AUTH challenge');
        if (challenge == null) return;
        // Signing again for a challenge this socket already rejected cannot
        // succeed, and with a remote signer each signature is a round trip.
        if (_authRejected.contains(relay) &&
            _authChallenge[relay] == challenge) {
          log('🔐 ${relay.url} already rejected AUTH for this challenge');
          // What a fresh rejection would drop: frames parked since the last.
          _rejectAuthRequiredPublishesForRelay(relay, '');
          return;
        }
        // The AUTH already being signed or answered for this challenge
        // settles whatever this repeat was sent for.
        if (_authChallenge[relay] == challenge &&
            _hasLiveAuthHandshake(relay)) {
          log('🔐 ${relay.url} repeated the challenge of its pending AUTH');
          return;
        }
        _invalidateRelayCoverage(
          relay,
          SubscriptionRelayCoverageState.authBlocked,
        );
        _authChallenge[relay] = challenge;
        relay.relayStatus.alwaysAuth = true;
        _cancelAuthProbeTimer(relay);
        _backgroundPendingAuthDeadlines.remove(relay);
        _backgroundAuthDrains.remove(relay)?.cancel();
        // Marks the handshake outstanding before the async signing below, so
        // queries parked behind this gate keep waiting instead of reading the
        // signing gap as "nothing is coming". See [_canStillSettleQuery].
        _authHandshakeStartedAt[relay] = DateTime.now();
        // A new challenge supersedes whatever the last one concluded.
        _authGateClosed[relay] = null;
        _authRejected.remove(relay);
        // Earlier AUTHs on this socket stay known: an acceptance of one still
        // authenticates it, and a rejection of one is judged superseded.
        final epoch = _authEpoch[relay] = (_authEpoch[relay] ?? 0) + 1;
        log('🔐 Challenge: $challenge');
        var tags = [
          ["relay", relay.url],
          ["challenge", challenge],
        ];
        // Guard against empty cached pubkey: this path is triggered by
        // the relay, not a user action, and can race with sign-out,
        // initial signer load, and account-switch. Refresh from the
        // signer on demand; StateError falls through to the catch below
        // and the AUTH response is skipped.
        final pk = await localNostr.ensurePublicKey();
        Event? event = Event(pk, EventKind.authentication, tags, "");
        event = await localNostr.nostrSigner.signEvent(event);
        if (event != null) {
          log('🔐 Sending AUTH response for challenge: $challenge');

          // Track this AUTH event to match with OK response
          (_pendingAuthEvents[relay] ??= {})[event.id] = epoch;

          relay.send(["AUTH", event.toJson()]);
          log('🔐 AUTH response sent, waiting for relay confirmation...');

          if (relay.pendingAuthedMessages.isNotEmpty) {
            log(
              '🔐 Pending ${relay.pendingAuthedMessages.length} messages for after auth confirmation',
            );
          }
        } else {
          log('🔐 AUTH signing returned null for ${relay.url}');
          _rejectAuthRequiredPublishesForRelay(relay, '');
          _closeAuthGate(relay);
        }
      } catch (err, stackTrace) {
        _diagnose(
          RelayDiagnosticSite.authentication,
          RelayDiagnosticLevel.error,
          relay.url,
          'Relay authentication handling failed',
          error: err,
          stackTrace: stackTrace,
        );
        log('🔐 AUTH handling failed for ${relay.url}: $err\n$stackTrace');
        _rejectAuthRequiredPublishesForRelay(relay, '');
        _closeAuthGate(relay);
      }
    } else if (messageType == 'COUNT') {
      // NIP-45 COUNT response
      final subscriptionId = _stringAt(relay, json, 1, 'COUNT subscription id');
      if (subscriptionId == null) return;
      final payload = _mapAt(relay, json, 2, 'COUNT payload');
      if (payload == null) return;
      final count = _intPayloadField(relay, json, payload, 'count');
      if (count == null) return;
      final approximate = _optionalBoolPayloadField(
        relay,
        json,
        payload,
        'approximate',
        defaultValue: false,
      );
      if (approximate == null) return;

      log('📊 COUNT response: $count (approximate: $approximate)');

      // One relay's own answer is all that relay holds; the pool decides
      // whether the request as a whole settled.
      final response = CountResponse(
        count: count,
        approximate: approximate,
        isComplete: true,
      );

      relay.completeCountQuery(subscriptionId, response);
    } else if (messageType == 'CLOSED') {
      // Handle CLOSED messages - check if it's for a COUNT query
      final subscriptionId = _stringAt(
        relay,
        json,
        1,
        'CLOSED subscription id',
      );
      if (subscriptionId == null) return;
      final reason = _optionalStringAt(
        relay,
        json,
        2,
        'CLOSED reason',
        defaultValue: 'Unknown reason',
      );
      if (reason == null) return;

      log('📡 CLOSED from ${relay.url}: $subscriptionId - $reason');
      _diagnose(
        RelayDiagnosticSite.requestSettlement,
        RelayDiagnosticLevel.warning,
        relay.url,
        'Relay closed request '
        '${_subscriptionIdForDiagnostics(relay, subscriptionId)} '
        '(reason=${_closedReasonCategory(reason)})',
      );
      _recordCoverageAnswer(relay, subscriptionId, coverageRequest);
      // A queued refusal belongs to the request held when it arrived. It
      // cannot discard a fresh replay or let an unrelated relay end it.
      if (_subscriptionCoverage.containsKey(subscriptionId) &&
          _currentCoverageRound(relay, subscriptionId, coverageRequest) ==
              null) {
        return;
      }
      // Check if this is a COUNT query being refused
      if (relay.hasCountQuery(subscriptionId)) {
        relay.failCountQuery(subscriptionId, reason);
      }

      final coverage = _currentCoverageRound(
        relay,
        subscriptionId,
        coverageRequest,
      );
      if (coverage != null) {
        coverage.state = _shouldReplayQueryAfterAuth(relay, reason)
            ? SubscriptionRelayCoverageState.authBlocked
            : SubscriptionRelayCoverageState.closed;
        _emitCoverage(subscriptionId);
      }
      // CLOSED terminates this relay's copy of a live REQ. Forget it locally
      // immediately so reconnect cannot replay a subscription the relay has
      // already refused. Other relays may still be serving the same logical
      // subscription, or about to: one still connecting or replaying will
      // send it. Only fail that subscription once none remain (#9006).
      if (!_shouldReplayQueryAfterAuth(relay, reason) &&
          relay.discardSubscription(subscriptionId)) {
        final subscription = _subscriptions[subscriptionId];
        if (subscription == null) return;
        final servingRelays = _getRelaysWithSubscription(
          subscriptionId,
          forRefusalSettlement: true,
        );
        final awaitsReplay = servingRelays.isEmpty && _aRelayIsStillReplaying;
        if (servingRelays.isEmpty && !awaitsReplay) {
          _endRefusedSubscription(subscriptionId, reason);
          return;
        }
        if (awaitsReplay) {
          _refusedAwaitingReplay[subscriptionId] = reason;
          // The replacement's replay must draw a new EOSE.
          _clearLiveEoseWindow(subscriptionId);
        } else {
          _withdrawLiveEose(subscriptionId, relay.url);
        }
        _storedEventsPhaseAnswered(
          relay,
          subscriptionId,
          receivedOnGeneration,
          completesBatch: false,
          dropsRequest: true,
        );
        _maybeFireLiveEose(subscriptionId);
        return;
      }

      // A removed/replaced relay kept its queries only so already-received
      // events still verifying reach the caller. Its late CLOSED must not
      // arm settlement against the replacement.
      if (relay.checkQuery(subscriptionId) && !_holdsRelay(relay)) {
        relay.discardQuery(subscriptionId);
        return;
      }

      // A refused/abandoned REQ is terminal unless it is the pre-AUTH probe
      // that must stay saved for replay after NIP-42 succeeds.
      if (_shouldReplayQueryAfterAuth(relay, reason)) {
        // A refusal the post-AUTH replay may still overturn; an EOSE the
        // replay draws replaces it.
        if (relay.checkQuery(subscriptionId)) {
          _recordQueryClosed(relay, subscriptionId, reason);
          (_queriesParkedForAuth[relay] ??= {}).add(subscriptionId);
        }
        // It answers this REQ; the one re-sent after AUTH is answered anew.
        _storedEventsPhaseAnswered(
          relay,
          subscriptionId,
          receivedOnGeneration,
          completesBatch: false,
        );
        // The relay named the gate itself. With no live handshake nothing is
        // going to run that replay, and this refusal is the evidence
        // [_canStillSettleQuery] waits for before giving up on it. Judged on
        // the same bound as everywhere else: a handshake the relay swallowed
        // must stop suppressing its own refusal once it goes stale, or every
        // later query on that socket pays its full budget.
        if (!_hasLiveAuthHandshake(relay)) _closeAuthGate(relay);
        if (_authRejected.contains(relay)) _endQueriesParkedForAuth(relay);
      } else if (relay.discardQuery(subscriptionId)) {
        _recordQueryClosed(relay, subscriptionId, reason);
        _fireQueryCompleteIfSettled(
          subscriptionId,
          afterTerminalFrame: true,
          afterClosedWithoutAnswer: true,
        );
      }
    }
  }

  void addInitQuery(
    List<Map<String, dynamic>> filters,
    Function(Event) onEvent, {
    String? id,
    Function? onComplete,
  }) {
    if (filters.isEmpty) {
      throw ArgumentError("No filters given", "filters");
    }

    final Subscription subscription = Subscription(filters, onEvent, id: id);
    _initQuery[subscription.id] = subscription;
    if (onComplete != null) {
      _queryCompleteCallbacks[subscription.id] = onComplete;
    }
  }

  /// subscribe shoud be a long time filter search.
  /// like: subscribe the newest event、notice.
  /// subscribe info will hold in reply pool and close in reply pool.
  /// subscribe can be subscribe when new relay put into pool.
  String subscribe(
    List<Map<String, dynamic>> filters,
    Function(Event) onEvent, {
    String? id,
    List<String>? tempRelays,
    List<String>? targetRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth =
        false, // if relay not connected, it will send after auth
    void Function()? onEose,
    void Function(String reason)? onClosed,
    void Function()? onStoredEventsStart,
    void Function(StoredEventsEnd end)? onStoredEventsEnd,
    void Function(SubscriptionCoverage coverage)? onCoverageChanged,
  }) {
    if (filters.isEmpty) {
      throw ArgumentError("No filters given", "filters");
    }

    tempRelays = handleAddrList(tempRelays);
    targetRelays = handleAddrList(targetRelays);

    final Subscription subscription = Subscription(
      filters,
      onEvent,
      id: id,
      onEose: onEose,
      onClosed: onClosed,
      onStoredEventsStart: onStoredEventsStart,
      onStoredEventsEnd: onStoredEventsEnd,
      onCoverageChanged: onCoverageChanged,
    );
    _subscriptions[subscription.id] = subscription;
    if (onCoverageChanged != null) {
      _subscriptionCoverage[subscription.id] = _SubscriptionCoverageTracker();
    }
    if (onStoredEventsStart != null || onStoredEventsEnd != null) {
      _storedEventsPhases[subscription.id] = _StoredEventsPhase();
    }
    _subscriptionSentAt[subscription.id] = DateTime.now();
    final subscribedRelayIdentities = <String>{};
    log(
      '📋 subscribe: id=${subscription.id}, '
      'relays=${_relays.length}, filters=$filters',
    );
    // tempRelay, only query those relay which has bean provide
    if (tempRelays != null &&
        tempRelays.isNotEmpty &&
        relayTypes.contains(RelayType.temp)) {
      for (var tempRelayAddr in tempRelays) {
        // check if normal relays has this temp relay, try to get relay from normal relays
        Relay? relay = _pooledRelayForTempAddr(tempRelayAddr);
        relay ??= checkAndGenTempRelay(tempRelayAddr);
        if (!subscribedRelayIdentities.add(_relayIdentity(relay.url))) {
          continue;
        }

        relayDoSubscribe(
          relay,
          subscription,
          sendAfterAuth,
          runBeforeConnected: true,
        );
      }
    }

    // normal relay, usually will query all the normal relays, but if targetRelays has provide, it only query from the provided querys.
    if (relayTypes.contains(RelayType.normal)) {
      for (final entry in _relayEntriesSnapshot()) {
        var relayAddr = entry.key;
        var relay = entry.value;

        if (targetRelays != null && !_namesRelay(targetRelays, relayAddr)) {
          continue;
        }
        if (!subscribedRelayIdentities.add(_relayIdentity(relay.url))) {
          continue;
        }

        relayDoSubscribe(relay, subscription, sendAfterAuth);
      }
    }

    // cache relay
    if (relayTypes.contains(RelayType.cache)) {
      for (final relay in _cacheRelaysSnapshot()) {
        relayDoSubscribe(relay, subscription, sendAfterAuth);
      }
    }

    _subscriptionSilenceProbes.remove(subscription.id)?.cancel();
    if (!_closed) {
      _subscriptionSilenceProbes[subscription.id] = Timer(
        subscriptionSilenceProbe,
        () => _probeSubscriptionSilence(subscription.id),
      );
    }

    return subscription.id;
  }

  Future<bool> relayDoSubscribe(
    Relay relay,
    Subscription subscription,
    bool sendAfterAuth, {
    bool runBeforeConnected = false,
  }) async {
    if (!relay.relayStatus.readAccess) {
      return false;
    }

    relay.relayStatus.onQuery();

    try {
      relay.saveSubscription(subscription);
      _beginCoverageRequest(relay, subscription);

      var message = subscription.toJson();
      final subscribeMsg =
          '📤 relayDoSubscribe: ${subscription.id} → ${relay.url} '
          '(authed=${relay.relayStatus.authed}, '
          'readAccess=${relay.relayStatus.readAccess}, '
          'connected=${relay.relayStatus.connected})';
      log(subscribeMsg);
      _diagnose(
        RelayDiagnosticSite.queryDispatch,
        RelayDiagnosticLevel.info,
        relay.url,
        'Dispatching request ${subscription.id} '
        '(filters=${subscription.filters.length})',
      );
      if ((sendAfterAuth || relay.relayStatus.alwaysAuth) &&
          !relay.relayStatus.authed) {
        log(
          '🔐 Auth-required subscription - sending to trigger AUTH challenge',
        );
        final deadline = DateTime.now().add(perRelaySendTimeout);
        final result = await relay
            .send(message, queueIfFailed: false, deadline: deadline)
            .timeout(perRelaySendTimeout, onTimeout: () => false);
        if (result) {
          _failedReplays[relay]?.unsentIds?.remove(subscription.id);
          log('Request ${subscription.id} dispatch to ${relay.url} succeeded');
          _diagnose(
            RelayDiagnosticSite.queryDispatch,
            RelayDiagnosticLevel.info,
            relay.url,
            'Request ${subscription.id} dispatch succeeded',
          );
          return true;
        }
      } else {
        var result = await relay.send(message, skipReconnect: true);
        if (result) _failedReplays[relay]?.unsentIds?.remove(subscription.id);
        log('📤 relayDoSubscribe: ${subscription.id} send result=$result');
        _diagnose(
          RelayDiagnosticSite.queryDispatch,
          result ? RelayDiagnosticLevel.info : RelayDiagnosticLevel.warning,
          relay.url,
          'Request ${subscription.id} dispatch succeeded=$result',
        );
        return result;
      }
    } catch (err, stackTrace) {
      _diagnose(
        RelayDiagnosticSite.queryDispatch,
        RelayDiagnosticLevel.error,
        relay.url,
        'Request ${subscription.id} dispatch threw',
        error: err,
        stackTrace: stackTrace,
      );
      log(err.toString());
      relay.relayStatus.onError();
    }

    return false;
  }

  bool tempRelayHasSubscription(String relayAddr) {
    var relay = _tempRelays[relayAddr];
    if (relay != null) {
      return relay.hasSubscription();
    }

    return false;
  }

  void unsubscribe(String id) {
    _subscriptionSilenceProbes.remove(id)?.cancel();
    _refusedAwaitingReplay.remove(id);
    _clearLiveEoseWindow(id);
    _subscriptionEoseFired.remove(id);
    _liveRequestResends.remove(id);
    final subscription = _subscriptions.remove(id);
    _storedEventsPhases.remove(id);
    _subscriptionCoverage.remove(id);
    if (subscription != null) {
      // A relay that still holds this REQ never served it, so offer it to the
      // zombie repair before the teardown sweep below drops that evidence.
      _repairRelaysThatNeverServedSubscription(id);
      _releaseSubscription(id);
    } else {
      _diagnoseInconclusiveFullSettlementQuery(id);
      // No matching subscription — treat [id] as a one-shot query. Drop its
      // completion callback so a query cancelled before EOSE doesn't leak a
      // never-fired callback in [_queryCompleteCallbacks].
      _queryCompleteCallbacks.remove(id);
      _queryOutcomes.remove(id);
      _queryFanoutInProgress.remove(id);
      _queryAnswered.remove(id);
      _queryClosedWithoutAnswer.remove(id);
      _queryReachedNoRelay.remove(id);
      _queryLostRelay.remove(id);
      _queriesRequiringFullSettlement.remove(id);
      _querySettleTimers.remove(id)?.cancel();
      _releaseQuery(id);
    }
  }

  /// Reports settlement evidence before query teardown destroys it.
  ///
  /// Full-settlement queries reach this path when their caller's deadline
  /// expires. Socket repair and observability deliberately have different
  /// gates: a relay can remain connected and receive unrelated frames while
  /// still never settling this request, which makes it ineligible for zombie
  /// repair but no less important in a support export. See #9030.
  void _diagnoseInconclusiveFullSettlementQuery(String subId) {
    if (!_queriesRequiringFullSettlement.contains(subId)) return;

    final relays = [
      ..._relaysSnapshot(),
      ..._tempRelaysSnapshot(),
      ..._cacheRelaysSnapshot(),
    ];
    final unsettled = <Relay>[];
    for (final relay in relays) {
      if (relay.checkQuery(subId)) unsettled.add(relay);
    }
    for (final relay in unsettled) {
      _diagnose(
        RelayDiagnosticSite.requestSettlement,
        RelayDiagnosticLevel.warning,
        relay.url,
        'Relay did not settle request $subId within the caller window',
      );
    }

    final answered = _queryAnswered.contains(subId);
    final closedWithoutAnswer = _queryClosedWithoutAnswer.contains(subId);
    final noRelayTookRequest = _queryReachedNoRelay.contains(subId);
    final lostRelay = _queryLostRelay.contains(subId);
    final strandedOnBlockedRelay = unsettled.any(
      (relay) => !_canStillSettleQuery(relay),
    );
    if (answered &&
        !closedWithoutAnswer &&
        !noRelayTookRequest &&
        !lostRelay &&
        !strandedOnBlockedRelay &&
        unsettled.isEmpty) {
      return;
    }
    _diagnose(
      RelayDiagnosticSite.requestSettlement,
      RelayDiagnosticLevel.warning,
      RelayDiagnostic.poolScope,
      'Full-settlement request $subId ended inconclusively '
      '(answered=$answered, closedWithoutAnswer=$closedWithoutAnswer, '
      'noRelayTookRequest=$noRelayTookRequest, '
      'strandedOnBlockedRelay=$strandedOnBlockedRelay, '
      'lostRelay=$lostRelay, '
      'unsettledRelays=${unsettled.length})',
    );
  }

  // different relay use different filter
  String queryByFilters(
    Map<String, List<Map<String, dynamic>>> filtersMap,
    Function(Event) onEvent, {
    String? id,
    Function? onComplete,
  }) {
    if (filtersMap.isEmpty ||
        filtersMap.values.any((filters) => filters.isEmpty)) {
      // A per-relay entry with no filters would build a Subscription that
      // matches nothing, so every event it received would be dropped by the
      // admission gate. The sibling entry points reject this the same way.
      throw ArgumentError("No filters given", "filters");
    }
    id ??= StringUtil.rndSecureNameStr(16);
    if (onComplete != null) {
      _queryCompleteCallbacks[id] = onComplete;
    }
    var entries = filtersMap.entries;
    for (var entry in entries) {
      var url = entry.key;
      var filters = entry.value;

      var relay = _relays[url];
      if (relay != null) {
        final subscription = Subscription(
          filters,
          onEvent,
          id: id,
          readScope: ReadScope.current,
        );
        relayDoQuery(relay, subscription, false);
      }
    }
    return id;
  }

  List<String>? handleAddrList(List<String>? addrList) {
    if (addrList == null) return null;
    return addrList.map(RelayAddrUtil.handle).toList();
  }

  /// query should be a one time filter search.
  /// like: query metadata, query old event.
  /// query info will hold in relay and close in relay when EOSE message be received.
  /// if onlyTempRelays is true and tempRelays is not empty, it will only query throw tempRelays.
  /// if onlyTempRelays is false and tempRelays is not empty, it will query bath myRelays and tempRelays.
  /// Set [requireAllRelaysSettled] when a partial answer is worse for the
  /// caller than no answer — see [_queriesRequiringFullSettlement]. The query
  /// then completes only once every relay that can still answer has, so a relay
  /// that stays connected and never sends a terminal frame runs the caller out
  /// to its own timeout instead of being skipped past.
  ///
  /// The returned `sentTo` names the relays that took the REQ: the frame
  /// reached the socket, or the relay is behind an auth gate and the query is
  /// parked for post-NIP-42 replay. Only those relays can ever answer, so an
  /// empty `sentTo` means nothing was asked — which is not the same as every
  /// relay having nothing, and is the distinction a caller about to replace a
  /// replaceable event has to make. Cache relays count toward it, so it
  /// answers "did anything take this REQ", not "did a network relay take it".
  ///
  /// The future resolves once the fan-out is done. `onComplete` may already
  /// have fired by then — a fan-out that settles the query calls it inline.
  ///
  /// [onOutcome] receives how the query ended, as a [QueryOutcome], when the
  /// pool completes it: at the same moment and under the same conditions as
  /// `onComplete`, which it may replace. Its `endedBy` is never
  /// `QueryEnd.deadline`, because the pool does not own the caller's
  /// deadline; a caller whose deadline fires first calls
  /// [reportQueryDeadline], then [unsubscribe], instead.
  Future<({String id, List<String> sentTo})> query(
    List<Map<String, dynamic>> filters,
    Function(Event) onEvent, {
    String? id,
    Function? onComplete,
    void Function(QueryOutcome outcome)? onOutcome,
    List<String>? tempRelays,
    List<String>? targetRelays,
    List<int> relayTypes = RelayType.all,
    bool sendAfterAuth =
        false, // if relay not connected, it will send after auth
    bool requireAllRelaysSettled = false,
  }) async {
    if (filters.isEmpty) {
      throw ArgumentError("No filters given", "filters");
    }

    tempRelays = handleAddrList(tempRelays);
    targetRelays = handleAddrList(targetRelays);

    final subscription = Subscription(
      filters,
      onEvent,
      id: id,
      readScope: ReadScope.current,
    );
    // Either callback asks the pool to settle the query and say so.
    final completionRequested = onComplete != null || onOutcome != null;
    QueryOutcomeTracker? outcomeTracker;
    if (completionRequested) {
      _queryCompleteCallbacks[subscription.id] =
          onComplete ?? _ignoreQueryComplete;
      _queryFanoutInProgress.add(subscription.id);
      _querySentAt[subscription.id] = DateTime.now();
      if (requireAllRelaysSettled) {
        _queriesRequiringFullSettlement.add(subscription.id);
      }
      outcomeTracker = QueryOutcomeTracker(
        subscription.id,
        subscription.parsedFilters,
        onOutcome: onOutcome,
      );
      _queryOutcomes[subscription.id] = outcomeTracker;
    }

    // Collect futures so we can await them before the early-completion
    // check. Each relayDoQuery call only resolves after relay.send()
    // and saveQuery(), which is fast with skipReconnect: true. Each resolves
    // to the relay's url when it took the REQ, so the fan-out can report who
    // is actually able to answer.
    final queryFutures = <Future<String?>>[];
    final queriedRelayIdentities = <String>{};

    // Recorded on this call's own outcome record, never a newer one under
    // the same id, so a deadline that beats the fan-out can still name the
    // relays being asked.
    Future<String?> sendQueryTo(
      Relay relay, {
      bool runBeforeConnected = false,
    }) {
      outcomeTracker?.recordDispatch(relay);
      return relayDoQuery(
        relay,
        subscription,
        sendAfterAuth,
        runBeforeConnected: runBeforeConnected,
      ).then((accepted) {
        outcomeTracker?.recordReqTaken(relay, taken: accepted);
        return accepted ? relay.url : null;
      });
    }

    if (subscription.readScope?.canRead != false) {
      // tempRelay, only query those relay which has bean provide
      if (tempRelays != null &&
          tempRelays.isNotEmpty &&
          relayTypes.contains(RelayType.temp)) {
        for (var tempRelayAddr in tempRelays) {
          // check if normal relays has this temp relay, try to get relay from normal relays
          Relay? relay = _pooledRelayForTempAddr(tempRelayAddr);
          relay ??= checkAndGenTempRelay(tempRelayAddr);
          if (!queriedRelayIdentities.add(_relayIdentity(relay.url))) {
            continue;
          }

          queryFutures.add(sendQueryTo(relay, runBeforeConnected: true));
        }
      }

      // normal relay, usually will query all the normal relays, but if targetRelays has provide, it only query from the provided querys.
      if (relayTypes.contains(RelayType.normal)) {
        for (final entry in _relayEntriesSnapshot()) {
          var relayAddr = entry.key;
          var relay = entry.value;

          if (targetRelays != null && !_namesRelay(targetRelays, relayAddr)) {
            continue;
          }
          if (!queriedRelayIdentities.add(_relayIdentity(relay.url))) {
            continue;
          }

          queryFutures.add(sendQueryTo(relay));
        }
      }

      // cache relay
      if (relayTypes.contains(RelayType.cache)) {
        for (final relay in _cacheRelaysSnapshot()) {
          queryFutures.add(sendQueryTo(relay));
        }
      }
    }

    final List<String?> fanout;
    try {
      // Wait for all sends to complete (and saveQuery to run) before allowing
      // terminal frames to decide whether every relay has settled.
      fanout = await Future.wait(queryFutures);
    } finally {
      if (completionRequested) {
        _queryFanoutInProgress.remove(subscription.id);
      }
    }
    final sentTo = fanout.nonNulls.toList();
    outcomeTracker?.recordFanoutFinished();

    if (completionRequested) {
      _fireQueryCompleteIfSettled(
        subscription.id,
        afterFanoutReachedNoRelay: sentTo.isEmpty,
      );
    }

    return (id: subscription.id, sentTo: sentTo);
  }

  /// Reports that the caller's own deadline ended one-shot query [id] before
  /// the pool completed it, and returns how the query stood at that moment.
  ///
  /// Call it when that deadline fires, just before [unsubscribe]. The
  /// outcome's `endedBy` is `QueryEnd.deadline`, or `QueryEnd.noRelay` when
  /// the fan-out had already finished without any relay taking the REQ; its
  /// `possiblyCapped` and `confirmedExhaustive` are judged on what had
  /// arrived. It emits the query's one [RelayDiagnosticSite.queryCompletion]
  /// line, at warning level, and marks the query reported, so the pool emits
  /// no second line for it, even if a relay completes it before [unsubscribe]
  /// runs. Pass [silence] when the caller ended the read early because a relay
  /// owing its answer went quiet for that long or left the pool; the line then
  /// names it.
  ///
  /// Returns null when the pool holds no record of [id]: it has completed or
  /// been unsubscribed, or it was started with neither `onComplete` nor
  /// `onOutcome`.
  QueryOutcome? reportQueryDeadline(String id, {QuerySilence? silence}) {
    final tracker = _queryOutcomes[id];
    if (tracker == null) return null;
    return _concludeQueryOutcome(
      id,
      tracker,
      atDeadline: true,
      silence: silence,
    );
  }

  /// Judges how query [subId] ended and emits its completion line when due.
  QueryOutcome _concludeQueryOutcome(
    String subId,
    QueryOutcomeTracker tracker, {
    required bool atDeadline,
    QuerySilence? silence,
  }) {
    final concluded = tracker.conclude(
      atDeadline: atDeadline,
      pendingStateOf: (relay) => _pendingRelayState(relay, subId),
      silence: silence,
    );
    final diagnostic = concluded.diagnostic;
    if (diagnostic != null) emitRelayDiagnostic(diagnosticsSink, diagnostic);
    return concluded.outcome;
  }

  /// What [relay], which has sent no terminal frame for [subId], can still
  /// be expected to do about it, by the reasons [_canStillSettleQuery] gives
  /// for no longer waiting on a relay.
  PendingRelayState _pendingRelayState(Relay relay, String subId) {
    if (!relay.checkQuery(subId) ||
        relay.relayStatus.connected != ClientConnected.connected ||
        _silentRelayRepairsInFlight.contains(relay.url)) {
      return PendingRelayState.connectionLost;
    }
    // Past the connection checks, a shut NIP-42 gate is the one reason left
    // for [_canStillSettleQuery] to stop waiting on the relay.
    return _canStillSettleQuery(relay)
        ? PendingRelayState.serving
        : PendingRelayState.authGateShut;
  }

  /// Stands in for `onComplete` when a query asked only for its outcome.
  static void _ignoreQueryComplete() {}

  /// send message to relay
  /// there are tempRelays, it also send to tempRelays too.
  Future<bool> send(
    List<dynamic> message, {
    bool Function()? canPublish,
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) async {
    final result = await _sendCollect(
      canPublish == null ? message : GuardedPublishFrame(message, canPublish),
      tempRelays: tempRelays,
      targetRelays: targetRelays,
    );
    return result.sentTo.isNotEmpty;
  }

  /// Same as [send] but returns the list of relay URLs the message reached.
  ///
  /// An entry in the returned list means the relay's WebSocket accepted the
  /// frame (or it was queued for pending-auth delivery). It does NOT mean the
  /// relay accepted the event at the protocol level — use
  /// [sendEventAwaitOk] for that guarantee.
  ///
  /// Sends use `skipReconnect: true` so that a single disconnected relay
  /// cannot block the sequential fan-out by triggering a multi-minute
  /// exponential-backoff reconnect (mirrors the query fan-out paths above).
  /// Reconnection is driven by the connection manager's own retries and by
  /// the pool's owner, not by outbound publishes.
  ///
  /// Each individual `relay.send` is also wrapped in [perRelaySendTimeout]
  /// as a belt-and-suspenders backstop. `skipReconnect: true` already short-
  /// circuits the disconnected-state path inside `WebSocketConnectionManager`,
  /// but it does not bypass the `connecting`-state wait nor protect against
  /// a relay whose underlying socket is wedged after a successful handshake
  /// (TCP backpressure, slow peer). The per-relay timeout caps any single
  /// relay's contribution to the sequential fan-out, so the outer publish
  /// flow stays responsive even on degraded networks. Callers that wrap
  /// the publish call in their own outer guard should size that guard
  /// against `perRelaySendTimeout * configuredRelays.length` plus a small
  /// scheduling buffer.
  Future<({List<String> sentTo, Set<String> attemptedRelayUrls})> _sendCollect(
    List<dynamic> message, {
    List<String>? tempRelays,
    List<String>? targetRelays,
    DateTime? deadline,
  }) async {
    _rememberOrdinaryEvent(message);
    final sentTo = <String>[];
    final attemptedRelayUrls = <String>{};

    Duration sendTimeout() {
      final remaining = deadline?.difference(DateTime.now());
      if (remaining == null || remaining > perRelaySendTimeout) {
        return perRelaySendTimeout;
      }
      if (remaining.isNegative || remaining == Duration.zero) {
        return Duration.zero;
      }
      return remaining;
    }

    bool deadlineExpired() {
      return deadline != null && !DateTime.now().isBefore(deadline);
    }

    // Only tears down a temp relay once the publish deadline has passed —
    // before that the relay may still be carrying a concurrent publish or
    // query, since temp relays are keyed by URL and therefore shared. The
    // sockets this deliberately leaves behind are reclaimed by
    // [sweepIdleTempRelays] once they go quiet, which is safe precisely
    // because it judges idleness rather than guessing at ownership.
    void removeExpiredTempRelay(Relay relay) {
      if (!deadlineExpired()) return;
      unawaited(relay.disconnect());
      removeTempRelay(relay.url);
    }

    final configuredRelays = _relaysSnapshot();
    // A spare may still be handshaking after another writer recovers. Write
    // to ready sockets first so the stalled dial cannot spend their deadline.
    final readyRelays = deadline != null && (targetRelays?.isEmpty ?? true)
        ? configuredRelays
              .where(
                (relay) =>
                    relay.relayStatus.connected == ClientConnected.connected &&
                    !relay.isSocketConnecting,
              )
              .toSet()
        : const <Relay>{};
    for (final relay in [
      ...readyRelays,
      ...configuredRelays.where((relay) => !readyRelays.contains(relay)),
    ]) {
      if (message is GuardedPublishFrame && !message.canPublish()) break;
      final timeout = sendTimeout();
      if (timeout == Duration.zero) break;

      if (message is GuardedPublishFrame && !relay.supportsGuardedPublish) {
        continue;
      }
      if (message[0] == "EVENT") {
        if (!relay.relayStatus.writeAccess) {
          continue;
        }
      }

      if (targetRelays != null && targetRelays.isNotEmpty) {
        if (!_namesRelay(targetRelays, relay.url)) {
          // not contain this relay
          continue;
        }
      }

      // A dormant socket cannot finish AUTH or deliver a frame. Active
      // publishes can promote it through the relay manager before fan-out.
      if (deadline == null && isConnectionSuspended(relay.url)) continue;

      // Ask the socket as well as the status mirror. The mirror is written from
      // the connection layer's state stream, so it can still read `disconnect`
      // while a handshake is in flight — and then the only thing left to notice
      // that this relay was attempted is `deadlineExpired()` after the write
      // gives up. That check loses a race it cannot win: the wait ends on a
      // `Timer`, whose duration the VM truncates to whole milliseconds, so it
      // can return up to a millisecond before the deadline it was measured
      // against and drop a relay the fan-out spent its whole budget on.
      final sendStartedWhileConnecting =
          relay.relayStatus.connected == ClientConnected.connecting ||
          relay.isSocketConnecting;
      try {
        // Check if relay requires authentication, or already has carried
        // AUTH-gated frames or an in-flight probe on this socket. Parking
        // regardless of connection state keeps newer EVENTs behind older
        // pendingAuthedMessages instead of queueing them into pendingMessages.
        final hasCarriedAuthWork =
            relay.pendingAuthedMessages.isNotEmpty ||
            _authProbeSendsInFlight.contains(relay) ||
            _authProbeTimers.containsKey(relay);
        final parkBehindPendingAuth =
            deadline == null && !relay.relayStatus.authed && hasCarriedAuthWork;
        if ((relay.relayStatus.alwaysAuth && !relay.relayStatus.authed) ||
            parkBehindPendingAuth) {
          log(
            '🔐 Relay ${relay.url} requires auth (alwaysAuth=${relay.relayStatus.alwaysAuth}, authed=${relay.relayStatus.authed})',
          );

          // Many relays only send AUTH challenges after a frame that needs
          // auth. Deadline-bound publishes cannot sit in the auth queue, so
          // send once inside the deadline and let the OK/AUTH handlers retry
          // the EVENT if the relay accepts after NIP-42 completes. A guarded
          // frame must also reach a socket before it counts as sent.
          if (deadline != null || message is GuardedPublishFrame) {
            log(
              '🔐 Deadline-bound auth publish - sending to trigger AUTH challenge',
            );
            var timedOut = false;
            var result = await relay
                .sendFrame(message, queueIfFailed: false, deadline: deadline)
                .timeout(
                  timeout,
                  onTimeout: () {
                    timedOut = true;
                    log(
                      '⏱️ Per-relay auth-trigger send timeout for ${relay.url} '
                      '(connected=${relay.relayStatus.connected}, '
                      'authed=${relay.relayStatus.authed})',
                    );
                    return false;
                  },
                );
            if (result ||
                timedOut ||
                sendStartedWhileConnecting ||
                deadlineExpired()) {
              attemptedRelayUrls.add(relay.url);
            }
            if (result) {
              _retainForAuthRetry(relay, message, deadline);
              _retainUntilAnswered(relay, message, deadline);
              sentTo.add(relay.url);
            }
          } else {
            log('🔐 Queueing message for authentication: ${message[0]}');
            relay.pendingAuthedMessages.add(message);
            sentTo.add(relay.url);
            attemptedRelayUrls.add(relay.url);
            if (!relay.relayStatus.alwaysAuth &&
                relay.relayStatus.connected == ClientConnected.connected) {
              unawaited(_probePendingAuthedPublish(relay));
            }
          }
          log(
            '🔐 Pending authed messages count: ${relay.pendingAuthedMessages.length}',
          );
        } else {
          log(
            '🔐 Relay ${relay.url} sending immediately (alwaysAuth=${relay.relayStatus.alwaysAuth}, authed=${relay.relayStatus.authed})',
          );
          // Skip reconnect during fan-out to avoid blocking other relays
          // while one dead relay tries exponential backoff (can hang the
          // publish for many minutes). Same convention as relayDoQuery /
          // relayDoSubscribe above.
          var timedOut = false;
          var result = await relay
              .sendFrame(
                message,
                skipReconnect: true,
                queueIfFailed:
                    deadline == null && message is! GuardedPublishFrame,
                deadline: deadline,
              )
              .timeout(
                timeout,
                onTimeout: () {
                  timedOut = true;
                  log(
                    '⏱️ Per-relay send timeout for ${relay.url} '
                    '(connected=${relay.relayStatus.connected}, '
                    'authed=${relay.relayStatus.authed})',
                  );
                  return false;
                },
              );
          if (result) {
            _retainForAuthRetry(relay, message, deadline);
            _retainUntilAnswered(relay, message, deadline);
          } else if (deadline == null &&
              message is! GuardedPublishFrame &&
              message.firstOrNull == 'EVENT' &&
              !relay.relayStatus.authed &&
              (relay.relayStatus.alwaysAuth ||
                  relay.pendingAuthedMessages.isNotEmpty ||
                  relay.hasSentFramesForAuthRetry ||
                  _authProbeSendsInFlight.contains(relay) ||
                  _authProbeTimers.containsKey(relay))) {
            // If this write failed while older unauthenticated EVENTs are
            // retained or carried behind AUTH, move it from pendingMessages
            // to the tail of pendingAuthedMessages so it cannot jump ahead
            // on reconnect or replacement.
            final eventId = _eventIdFromFrame(message);
            var removedFromPending = false;
            relay.pendingMessages.removeWhere((frame) {
              final matches =
                  identical(frame, message) ||
                  (eventId != null && _eventIdFromFrame(frame) == eventId);
              if (matches) removedFromPending = true;
              return matches;
            });
            if (removedFromPending) {
              final alreadyQueued =
                  eventId != null &&
                  relay.pendingAuthedMessages.any(
                    (frame) => _eventIdFromFrame(frame) == eventId,
                  );
              if (!alreadyQueued) {
                relay.pendingAuthedMessages.add(message);
              }
              if (relay.relayStatus.connected == ClientConnected.connected &&
                  !relay.relayStatus.alwaysAuth) {
                unawaited(_probePendingAuthedPublish(relay));
              }
            }
          }
          if (result ||
              timedOut ||
              sendStartedWhileConnecting ||
              deadlineExpired()) {
            attemptedRelayUrls.add(relay.url);
          }
          if (result) {
            sentTo.add(relay.url);
          }
        }
      } catch (err) {
        if (sendStartedWhileConnecting) {
          attemptedRelayUrls.add(relay.url);
        }
        log(
          message is GuardedPublishFrame
              ? err.runtimeType.toString()
              : err.toString(),
        );
        relay.relayStatus.onError();
      }
    }

    if (tempRelays != null) {
      for (var tempRelayAddr in tempRelays) {
        if (attemptedRelayUrls.any(
          (url) => _relayIdentity(url) == _relayIdentity(tempRelayAddr),
        )) {
          continue;
        }
        attemptedRelayUrls.add(tempRelayAddr);
        if (message is GuardedPublishFrame && !message.canPublish()) break;
        final timeout = sendTimeout();
        if (timeout == Duration.zero) break;

        var tempRelay = checkAndGenTempRelay(tempRelayAddr);
        // Same skipReconnect rationale as the main loop above: a fresh
        // tempRelay whose initial connection is still in-flight must not
        // block the publish.

        if (message is GuardedPublishFrame &&
            !tempRelay.supportsGuardedPublish) {
          continue;
        }
        // A known-auth relay that has not authed yet would answer this frame
        // with `auth-required`, and a fire-and-forget publish has no tracker to
        // notice. Park it behind the handshake instead, exactly as the main
        // loop above does; `_onEvent` flushes the queue once AUTH lands.
        if (tempRelay.relayStatus.alwaysAuth &&
            !tempRelay.relayStatus.authed &&
            deadline == null &&
            message is! GuardedPublishFrame) {
          tempRelay.pendingAuthedMessages.add(message);
          sentTo.add(tempRelay.url);
          continue;
        }

        var result = await tempRelay
            .sendFrame(
              message,
              skipReconnect: true,
              queueIfFailed: false,
              deadline: deadline,
            )
            .timeout(
              timeout,
              onTimeout: () {
                log(
                  '⏱️ Per-relay send timeout for tempRelay ${tempRelay.url} '
                  '(connected=${tempRelay.relayStatus.connected})',
                );
                removeExpiredTempRelay(tempRelay);
                return false;
              },
            );
        if (!result) {
          removeExpiredTempRelay(tempRelay);
        }
        if (result) {
          _retainForAuthRetry(tempRelay, message, deadline);
          _retainUntilAnswered(tempRelay, message, deadline);
          sentTo.add(tempRelay.url);
        }
      }
    }

    return (sentTo: sentTo, attemptedRelayUrls: attemptedRelayUrls);
  }

  /// Record how broadly a publish was accepted.
  ///
  /// Counts only — never relay URLs or event ids, so the line is safe to keep
  /// on in any build and carries nothing that identifies a user. Until this
  /// existed there was no signal at all about how often a publish is accepted
  /// by some relays and refused by others.
  void _recordPublishBreadth(PublishOutcome outcome) {
    if (outcome.acceptedByAll) return;
    log(
      '📡 Publish accepted by ${outcome.acceptedBy.length}/'
      '${outcome.targetCount} relays '
      '(rejected=${outcome.rejectedBy.length} '
      'silent=${outcome.noResponseFrom.length} '
      'unreachable=${outcome.unreachableTargets.length})',
    );
  }

  /// Every relay a publish with these parameters intends to reach, split into
  /// who may answer it and who counts towards its denominator.
  ///
  /// Mirrors the iteration [_sendCollect] performs, but resolves it *before*
  /// the fan-out starts so the set is complete even for relays the fan-out
  /// later fails to write to. Deriving the target set from send results
  /// instead would silently shrink the denominator: a relay that could not be
  /// written to would be absent from the outcome entirely, and a publish could
  /// settle while later relays had not been attempted yet.
  ///
  /// `expected` is every write-enabled relay the fan-out may write to, and is
  /// what [PublishTracker.isTarget] admits. It deliberately ignores connection
  /// state: `relayStatus.connected` lags the socket it describes — it starts
  /// at [ClientConnected.disconnect] and only advances when the state stream
  /// delivers, and a relay retrying a dead host is [ClientConnected.connecting]
  /// exactly like one whose first handshake is still in flight. Gating who may
  /// answer on it would discard a real `OK true` from a healthy relay that
  /// replied before the fan-out reported, since `send` waits out the
  /// `connecting` state and writes anyway.
  ///
  /// `counted` starts as the relays a failed write should be reported against,
  /// dropping configured relays that were plainly offline before the fan-out.
  /// The fan-out then adds back relays it actually attempted, including ones
  /// whose in-flight connection waited until the publish deadline. `writeAccess`
  /// is a config flag that defaults to true, so counting on it alone made every
  /// offline relay a target that could only ever land in
  /// [PublishOutcome.unreachableTargets] — which on mobile, where some relay
  /// is nearly always down, left [PublishOutcome.acceptedByAll] permanently
  /// false and reported every successful publish as partial. Nothing the
  /// fan-out actually reached or exhausted drops out: [PublishTracker.setReachable]
  /// receives both the written relays and the attempted denominator.
  ///
  /// [targetRelays] and [tempRelays] are exempt from the narrowing. Naming a
  /// relay is the caller asserting intent for that specific relay, and "we
  /// never reached the one you asked for" is the answer it wants — the
  /// kind:10002 bootstrap publish names its indexers precisely so it can tell
  /// an unreached indexer from a refusing one.
  ({Set<String> expected, Set<String> counted}) _intendedPublishTargets(
    List<dynamic> message, {
    List<String>? tempRelays,
    List<String>? targetRelays,
  }) {
    final expected = <String>{};
    final counted = <String>{};
    final isEvent = message.isNotEmpty && message[0] == "EVENT";
    final hasFilter = targetRelays != null && targetRelays.isNotEmpty;
    for (final relay in _relaysSnapshot()) {
      if (isEvent && !relay.relayStatus.writeAccess) continue;
      if (hasFilter && !_namesRelay(targetRelays, relay.url)) continue;
      expected.add(relay.url);
      if (isEvent &&
          !hasFilter &&
          relay.relayStatus.connected != ClientConnected.connected) {
        continue;
      }
      counted.add(relay.url);
    }
    if (tempRelays != null) {
      expected.addAll(tempRelays);
      counted.addAll(tempRelays);
    }
    return (expected: expected, counted: counted);
  }

  /// Completes `true` once [relayUrl] answers `OK true` for [eventId], or
  /// `false` when [within] passes first or the pool closes.
  ///
  /// Independent of [sendEventAwaitOk]: that publish settles a short window
  /// after the first relay answers, and an `OK` arriving later is no longer
  /// recorded in its outcome. This still sees it. Arm it before publishing,
  /// so an answer that arrives at once is not missed. A refusal is not an
  /// acceptance and leaves the watch running. URLs are compared with and
  /// without a trailing slash.
  Future<bool> watchAcceptance({
    required String eventId,
    required String relayUrl,
    required Duration within,
  }) {
    if (_closed) return Future.value(false);
    final watch = _AcceptanceWatch(_relayIdentity(relayUrl));
    _acceptanceWatches.putIfAbsent(eventId, () => []).add(watch);
    watch.timer = Timer(within, () => _endAcceptanceWatch(eventId, watch));
    return watch.completer.future;
  }

  /// Ends [watch] with [accepted] and forgets it.
  void _endAcceptanceWatch(
    String eventId,
    _AcceptanceWatch watch, {
    bool accepted = false,
  }) {
    watch.timer?.cancel();
    if (!watch.completer.isCompleted) watch.completer.complete(accepted);
    final watches = _acceptanceWatches[eventId];
    if (watches == null) return;
    watches.remove(watch);
    if (watches.isEmpty) _acceptanceWatches.remove(eventId);
  }

  /// Completes every watch of [eventId] on [relayUrl] as accepted.
  void _onWatchedAcceptance(String eventId, String relayUrl) {
    final watches = _acceptanceWatches[eventId];
    if (watches == null) return;
    final identity = _relayIdentity(relayUrl);
    for (final watch in List.of(watches)) {
      if (watch.relayIdentity == identity) {
        _endAcceptanceWatch(eventId, watch, accepted: true);
      }
    }
  }

  /// Ends every acceptance watch as not accepted.
  void _endAcceptanceWatches() {
    for (final entry in _acceptanceWatches.entries.toList()) {
      for (final watch in List.of(entry.value)) {
        _endAcceptanceWatch(entry.key, watch);
      }
    }
  }

  /// Send an `EVENT` message and wait for `OK` confirmations from relays.
  ///
  /// Registers a [PublishTracker] keyed on the event id. The returned future
  /// completes when either:
  ///  * every relay the fan-out reached has responded (accept or reject) or
  ///    left the pool with no socket to answer on, OR
  ///  * [PublishTracker.settleWindow] elapses after the first response, OR
  ///  * [timeout] elapses.
  ///
  /// It does **not** complete on the first acceptance. A publish that one
  /// relay accepts and another rejects must report both, and once it settles
  /// nothing in this client republishes to the relays that did not accept.
  /// Until then, an `EVENT` is sent again on a relay's new socket when the one
  /// it went out on is replaced or reconnects.
  ///
  /// Relays that were targeted but could not be written to are reported in
  /// [PublishOutcome.unreachableTargets]. Callers should inspect
  /// [PublishOutcome.acceptedByAll] or [PublishOutcome.acceptedByAny]
  /// depending on the breadth of acceptance they require — note that relay
  /// acceptance is not a durability guarantee.
  Future<PublishOutcome> sendEventAwaitOk(
    List<dynamic> message, {
    required String eventId,
    bool Function()? canPublish,
    List<String>? tempRelays,
    List<String>? targetRelays,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    // Register tracker BEFORE sending so a fast relay can't respond with OK
    // before we start listening.
    final existing = _pendingPublishes[eventId];
    if (existing != null) {
      return existing.future;
    }
    final frame = canPublish == null
        ? message
        : GuardedPublishFrame(message, canPublish);
    final sentAt = DateTime.now();
    final deadline = sentAt.add(timeout);
    final targets = _intendedPublishTargets(
      message,
      tempRelays: tempRelays,
      targetRelays: targetRelays,
    );
    final tracker = PublishTracker(
      eventId: eventId,
      message: frame,
      deadline: deadline,
      expectedRelays: targets.expected,
      countedTargets: targets.counted,
      timeout: timeout,
    );
    _pendingPublishes[eventId] = tracker;

    // Narrow the awaited set to the relays the fan-out actually wrote to. The
    // rest become unreachable targets rather than blocking the publish until
    // the timeout. When nothing was written this settles the tracker at once.
    //
    // Reported in a `finally` because the tracker defers its hard timeout
    // until this call arrives: a fan-out that threw would otherwise leave the
    // publish hanging.
    var sentTo = const <String>[];
    var countedTargets = targets.counted;
    try {
      final result = await _sendCollect(
        frame,
        tempRelays: tempRelays,
        targetRelays: targetRelays,
        deadline: deadline,
      );
      sentTo = result.sentTo;
      countedTargets = {...targets.counted, ...result.attemptedRelayUrls};
    } finally {
      tracker.setReachable(sentTo, countedTargets: countedTargets);
    }

    unawaited(
      tracker.future
          .then((outcome) {
            _recordPublishBreadth(outcome);
            // Repair every relay that stayed silent, whether or not a sibling
            // accepted. `noResponseFrom` now means "reached this relay and it
            // never answered", not "lost the OK race", so a confirmed publish
            // can still be hiding a zombie socket. The existing filters keep
            // this from churning healthy connections: `isSilentSince` requires
            // no inbound frame of ANY kind since the publish (so a relay
            // serving subscriptions is excluded), `silentRepairCooldown`
            // rate-limits per relay, and `_silentRelayRepairsInFlight`
            // collapses concurrent repairs of the same URL.
            if (outcome.noResponseFrom.isNotEmpty) {
              _repairSilentRelays(outcome.noResponseFrom, sentAt);
            }
          })
          .whenComplete(() {
            _pendingPublishes.remove(eventId);
            _authRequiredPublishRetries.remove(eventId);
            _forgetSavedPublish(eventId);
          }),
    );
    return tracker.future;
  }

  /// Relays with an OK-timeout repair cycle already in flight, so concurrent
  /// publish timeouts don't stack reconnects on the same connection.
  final Set<String> _silentRelayRepairsInFlight = {};

  /// When each relay was last silent-repaired, enforcing [silentRepairCooldown]
  /// so a brownout relay isn't force-cycled on every timed-out publish.
  final Map<String, DateTime> _lastSilentRepairAt = {};

  /// Repair pass for frames that were written and answered with silence.
  ///
  /// A relay lands in [PublishOutcome.noResponseFrom] when its WebSocket sink
  /// accepted the EVENT frame but no OK of either polarity came back within
  /// the confirm window; the query and subscription paths feed the same check
  /// with the relays still holding an abandoned REQ. When the same connection
  /// ALSO received no inbound frame of any kind since that frame was written,
  /// the socket is a half-open zombie (typically left behind by a connectivity
  /// flap). Nothing else repairs it: publish and REQ sends pass
  /// `skipReconnect`, a missed native pong takes up to two ping intervals
  /// (about 60s by default) and web has no liveness probe, and a zombie
  /// still reports `connected` to every health gate — so every retry inside
  /// that window would deterministically time out again. Force-cycle the
  /// connection so the next attempt runs on a live socket; the reconnect
  /// re-issues the relay's saved REQs (see [Relay.onConnected]).
  void _repairSilentRelays(List<String> silentRelayUrls, DateTime sentAt) {
    if (_closed) return;
    final now = DateTime.now();
    for (final url in silentRelayUrls) {
      final relay = _relays[url] ?? _cacheRelays[url] ?? _tempRelays[url];
      if (relay is! RelayBase) continue;
      if (!relay.isSilentSince(sentAt)) continue;
      final lastRepair = _lastSilentRepairAt[url];
      if (lastRepair != null &&
          now.difference(lastRepair) < silentRepairCooldown) {
        continue;
      }
      if (!_silentRelayRepairsInFlight.add(url)) continue;
      _lastSilentRepairAt[url] = now;
      log(
        '📡 $url accepted a frame but sent nothing back for the whole window '
        'the caller waited; reconnecting the stale connection',
      );
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.warning,
        url,
        'Relay sent no response during the settlement window; reconnecting',
      );
      unawaited(
        _reconnectSilentRelay(relay).whenComplete(() {
          _silentRelayRepairsInFlight.remove(url);
          _finishBackgroundDrain(relay);
        }),
      );
    }
  }

  /// Force-cycles [relay]'s socket. [Relay.onConnected] re-issues the saved
  /// subscriptions, pending one-shot queries and unanswered publishes on the
  /// fresh connection, so an in-flight REQ or EVENT that the closed socket
  /// swallowed still runs.
  ///
  /// The closed-check is belt and braces, not a second line of defence that
  /// can be reached on its own: [_repairSilentRelays] is the only caller and
  /// it checks the same flag with no suspension point in between. It is kept
  /// so a future second caller inherits the refusal rather than having to
  /// remember it.
  Future<void> _reconnectSilentRelay(RelayBase relay) async {
    if (_closed) return;
    try {
      await relay.forceReconnect();
      log('Silent-relay reconnect completed for ${relay.url}');
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.info,
        relay.url,
        'Silent-relay reconnect completed',
      );
    } catch (e, stackTrace) {
      _diagnose(
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticLevel.warning,
        relay.url,
        'Silent-relay reconnect failed',
        error: e,
        stackTrace: stackTrace,
      );
      log('silent-relay reconnect failed for ${relay.url}: $e');
    }
  }

  /// Whether automatic repair should leave this configured relay dormant.
  bool isConnectionSuspended(String url) => _suspendedRelayUrls.contains(url);

  /// Closes spare connections while retaining their live REQs for foreground.
  ///
  /// An idle relay can still carry a live subscription. Awaited requests,
  /// queued writes, and active handshakes stay connected.
  void suspendIdleConnections({required Set<String> retainUrls}) {
    if (_closed) return;
    _clearBackgroundDrains();
    _backgroundDraining
      ..addAll(
        _relaysSnapshot().where((relay) => !retainUrls.contains(relay.url)),
      )
      ..addAll(_tempRelaysSnapshot());

    for (final relay in List<Relay>.of(_backgroundDraining)) {
      _finishBackgroundDrain(relay);
    }
  }

  /// Moves unsent EVENTs across a socket replacement on the same configured
  /// URL. Keep AUTH-gated events and unacknowledged first-write AUTH-retry
  /// events in `pendingAuthedMessages` (oldest first) so the fresh socket
  /// probes with the first frame and delivers the rest in order. When the old
  /// socket still holds unacknowledged first-write frames, any EVENTs queued
  /// in `pendingMessages` after it dropped follow behind them in
  /// `pendingAuthedMessages` so newer writes never jump ahead of older ones.
  /// Challenge responses belong to the old socket, and saved subscriptions
  /// follow their own replay path.
  void transferQueuedPublishesTo(Relay replacement) {
    final old = _relays[replacement.url];
    if (old == null ||
        identical(old, replacement) ||
        !old.relayStatus.writeAccess ||
        !replacement.relayStatus.writeAccess) {
      return;
    }
    bool isEvent(List<dynamic> frame) => frame.firstOrNull == 'EVENT';
    final seenEventIds = <String>{
      for (final frame in replacement.pendingMessages)
        if (_eventIdFromFrame(frame) case final id?) id,
      for (final frame in replacement.pendingAuthedMessages)
        if (_eventIdFromFrame(frame) case final id?) id,
    };
    void appendUnique(List<List<dynamic>> target, List<dynamic> frame) {
      final id = _eventIdFromFrame(frame);
      if (id != null && !seenEventIds.add(id)) return;
      target.add(frame);
    }

    final retainedForAuth = old.drainSentFramesForAuthRetry();
    final pendingEvents = old.pendingMessages.where(isEvent).toList();
    final authedEvents = old.pendingAuthedMessages.where(isEvent).toList();
    old.pendingMessages.removeWhere(isEvent);
    old.pendingAuthedMessages.removeWhere(isEvent);

    if (retainedForAuth.isNotEmpty) {
      for (final frame in retainedForAuth) {
        appendUnique(replacement.pendingAuthedMessages, frame);
      }
      for (final frame in authedEvents) {
        appendUnique(replacement.pendingAuthedMessages, frame);
      }
      for (final frame in pendingEvents) {
        appendUnique(replacement.pendingAuthedMessages, frame);
      }
    } else {
      for (final frame in pendingEvents) {
        appendUnique(replacement.pendingMessages, frame);
      }
      for (final frame in authedEvents) {
        appendUnique(replacement.pendingAuthedMessages, frame);
      }
    }
  }

  /// Restores a failed background promotion to the idle drain. A late
  /// completion cannot suspend a newer socket registered for the same URL.
  void suspendIdleConnection(Relay relay) {
    if (_closed || !identical(_relays[relay.url], relay)) return;
    _backgroundDraining.add(relay);
    _finishBackgroundDrain(relay);
  }

  Future<T> _afterRelayWork<T>(
    Relay relay,
    Future<T> work, {
    bool isAuth = false,
  }) {
    if (!isAuth && !_backgroundDraining.contains(relay)) return work;
    if (isAuth) {
      _authDispatches.update(relay, (count) => count + 1, ifAbsent: () => 1);
    }
    return work.whenComplete(() {
      if (isAuth) {
        final remaining = _authDispatches[relay]! - 1;
        if (remaining == 0) {
          _authDispatches.remove(relay);
        } else {
          _authDispatches[relay] = remaining;
        }
      }
      _finishBackgroundDrain(relay);
    });
  }

  void _removeBackgroundDrain(Relay relay) {
    _backgroundDraining.remove(relay);
    _backgroundAuthDrains.remove(relay)?.cancel();
    _backgroundPendingAuthDeadlines.remove(relay);
  }

  void _clearBackgroundDrains() {
    _backgroundDraining.clear();
    for (final timer in _backgroundAuthDrains.values) {
      timer.cancel();
    }
    _backgroundAuthDrains.clear();
    _backgroundPendingAuthDeadlines.clear();
  }

  // This runs on settlement, including work that finishes after the initial
  // suspension pass. Clearing the candidate set on resume cancels any late
  // callback's authority to close the new foreground connection.
  void _finishBackgroundDrain(Relay relay) {
    final authStarted = _authHandshakeStartedAt[relay];
    final isDisconnected =
        relay.relayStatus.connected == ClientConnected.disconnect &&
        !relay.isSocketConnecting;
    final hasOnlyPendingAuthed =
        relay.pendingAuthedMessages.isNotEmpty &&
        !_hasPendingRelayWork(relay, ignorePendingAuthed: true);
    if (!hasOnlyPendingAuthed) {
      _backgroundPendingAuthDeadlines.remove(relay);
    }
    if (!_backgroundDraining.contains(relay) ||
        relay.hasConnectionWork ||
        _relaysStillReplaying.contains(relay) ||
        _relaysTakingOver.contains(relay) ||
        _silentRelayRepairsInFlight.contains(relay.url) ||
        _authDispatches.containsKey(relay) ||
        _authProbeSendsInFlight.contains(relay) ||
        _authProbeTimers.containsKey(relay) ||
        _hasPendingRelayWork(
          relay,
          ignorePendingAuthed:
              authStarted != null || isDisconnected || hasOnlyPendingAuthed,
          ignorePendingMessages: isDisconnected,
        )) {
      return;
    }

    // A relay may never acknowledge AUTH. Recheck at the existing handshake
    // deadline instead of waiting for unrelated socket traffic.
    if (authStarted != null) {
      final remaining = authStarted
          .add(authHandshakeWindow)
          .difference(DateTime.now());
      if (remaining > Duration.zero) {
        _backgroundAuthDrains[relay] ??= Timer(remaining, () {
          _backgroundAuthDrains.remove(relay);
          _finishBackgroundDrain(relay);
        });
        return;
      }
    } else if (!isDisconnected && hasOnlyPendingAuthed) {
      // A connected spare holding only pendingAuthedMessages with no live AUTH
      // handshake or probe gets one bounded [authProbeWindow] to start AUTH or
      // settle; if nothing arrives, suspend it so it never pins open forever.
      final deadline = _backgroundPendingAuthDeadlines.putIfAbsent(
        relay,
        () => DateTime.now().add(authProbeWindow),
      );
      final remaining = deadline.difference(DateTime.now());
      if (remaining > Duration.zero) {
        _backgroundAuthDrains[relay] ??= Timer(remaining, () {
          _backgroundAuthDrains.remove(relay);
          _finishBackgroundDrain(relay);
        });
        return;
      }
    }
    if (identical(_relays[relay.url], relay)) {
      _removeBackgroundDrain(relay);
      if (relay.pendingAuthedMessages.isEmpty && authStarted == null) {
        relay.drainSentFramesForAuthRetry();
      }
      if (_suspendedRelayUrls.add(relay.url)) unawaited(relay.disconnect());
    } else if (identical(_tempRelays[relay.url], relay) &&
        !relay.hasSubscription()) {
      removeTempRelay(relay.url);
    }
  }

  /// Allows repairs again and reports whether any relays were suspended.
  bool resumeConnections() {
    final hadSuspendedConnections = _suspendedRelayUrls.isNotEmpty;
    _suspendedRelayUrls.clear();
    _clearBackgroundDrains();
    return hadSuspendedConnections;
  }

  bool _hasPendingRelayWork(
    Relay relay, {
    bool ignorePendingAuthed = false,
    bool ignorePendingMessages = false,
  }) =>
      relay.getQueries().isNotEmpty ||
      relay.holdsCountQueries ||
      (!ignorePendingMessages && relay.pendingMessages.isNotEmpty) ||
      (!ignorePendingAuthed && relay.pendingAuthedMessages.isNotEmpty) ||
      relay.holdsPublishes ||
      _authRequiredPublishRetries.values.any(
        (byRelay) => byRelay.containsKey(relay.url),
      );

  void reconnect() {
    if (_closed) return;
    for (final relay in _relaysSnapshot()) {
      if (!isConnectionSuspended(relay.url)) relay.connect();
    }
  }

  Relay checkAndGenTempRelay(String addr) {
    var tempRelay = _tempRelays[addr];
    SavedPublishes? heldByReplaced;
    if (tempRelay != null && _shouldReplaceTempRelay(tempRelay)) {
      _tempRelays.remove(addr);
      _removeBackgroundDrain(tempRelay);
      heldByReplaced = tempRelay.takeSavedPublishes();
      unawaited(tempRelay.disconnect());
      tempRelay.dispose();
      _forgetAuthState(tempRelay);
      // The replacement is a different socket, so nothing the pool concluded
      // about the old one carries over.
      _forgetRelayBookkeeping(addr);
      scheduleMicrotask(() => _recheckStoredEventsPhasesFor(addr));
      tempRelay = null;
    }
    if (tempRelay == null) {
      tempRelay = tempRelayGener(addr);
      heldByReplaced?.forEach(tempRelay.adoptPublish);
      tempRelay.onMessage = _onEvent;
      // Temp relays serve one-shot queries like any other relay, so they need
      // the same drop-releases-the-query sweep [add] wires up.
      _observeRelayStatus(tempRelay);
      if (!_closed) tempRelay.connect();
      _tempRelays[addr] = tempRelay;
      _ensureTempRelaySweepScheduled();
    }

    return tempRelay;
  }

  /// Whether the idle-temp-relay sweep is armed. Tests assert on this to
  /// prove teardown leaves no `Timer.periodic` behind, which is the shape
  /// that strands into an unrelated later suite under a merged isolate.
  @visibleForTesting
  bool get hasTempRelaySweepScheduled => _tempRelaySweepTimer != null;

  void _ensureTempRelaySweepScheduled() {
    if (_closed) return;
    if (_tempRelaySweepTimer != null) return;
    _tempRelaySweepTimer = Timer.periodic(
      tempRelaySweepInterval,
      (_) => sweepIdleTempRelays(),
    );
  }

  /// Closes temp relays that have gone quiet and are not serving anything.
  ///
  /// A temp relay exists to carry one publish or one targeted query. Once that
  /// is done the socket is pure liability: it holds a connection open to an
  /// address the caller may not control, and it keeps the pool paying for a
  /// peer nothing is waiting on. This is the teardown NIP-17 asks for on the
  /// DM path, applied uniformly so every `tempRelays` caller inherits it.
  ///
  /// A relay is closed only when it is **both** silent for
  /// [tempRelayIdleTimeout] **and** holds no live subscription or unanswered
  /// query. Temp relays are keyed by URL and therefore shared — a second
  /// publish, or a query naming the same address, reuses the same entry — so
  /// closing on "this publish finished" would cut a socket out from under a
  /// concurrent caller. Idleness is the only condition that is safe to judge
  /// without tracking ownership.
  @visibleForTesting
  void sweepIdleTempRelays() {
    final idleSince = clock.now().subtract(tempRelayIdleTimeout);
    for (final entry in _tempRelayEntriesSnapshot()) {
      if (!_isTempRelayReapable(entry.value, idleSince)) continue;
      log('Closing idle temp relay ${entry.key}');
      removeTempRelay(entry.key);
    }
  }

  bool _isTempRelayReapable(Relay relay, DateTime idleSince) {
    // Still carrying work for somebody — never reap.
    if (relay.hasSubscription() || relay.getQueries().isNotEmpty) return false;

    // Queued frames are work too. A disconnected relay replays these the
    // moment it reconnects (`Relay.onConnected`), and `pendingAuthedMessages`
    // is specifically a publish parked behind a NIP-42 handshake. Reaping
    // disconnects and disposes, which clears `_shouldReconnect` — so without
    // this the sweep would cancel the very reconnect the caller is waiting on
    // and the publish would be reported unanswered instead of being resent.
    if (relay.pendingMessages.isNotEmpty ||
        relay.pendingAuthedMessages.isNotEmpty) {
      return false;
    }

    // A publish written but not yet answered is resent when the socket comes
    // back, which reaping would cancel (#11446).
    if (relay.holdsPublishes) return false;

    // A relay that failed to connect, or has since dropped, is doing nothing
    // for anyone. [RelayBase.isSilentSince] deliberately answers false for a
    // socket that is not connected — it exists to spot *live* zombie sockets —
    // so the disconnected case has to be caught separately or those entries
    // would accumulate forever, which is the half of the leak that a failed
    // send used to produce.
    //
    // Give it one idle window first. `connect()` is async, so an entry is in
    // the map before its socket opens; `RelayStatus.connectTime` is stamped
    // when the status is built and never reset, which for a temp relay is its
    // creation time. Without this the branch depends on every `Relay`
    // implementation advancing to `connecting` before the first sweep can
    // observe it — true for the ones here, but by scheduler accident rather
    // than by contract, and not true of a manually driven sweep.
    if (relay.relayStatus.connected == ClientConnected.disconnect) {
      return relay.relayStatus.connectTime.isBefore(idleSince);
    }

    // Connected: reap only once genuinely quiet. The connection stamps its
    // activity clock on connect, so a freshly opened socket is never silent.
    return relay is RelayBase && relay.isSilentSince(idleSince);
  }

  bool _shouldReplaceTempRelay(Relay relay) {
    // A relay created a moment ago still reads `disconnect`: its status only
    // catches up with the dial on a later microtask. Replacing it then drops
    // the send or REQ the caller that created it is waiting on (#10189).
    if (relay.relayStatus.connected == ClientConnected.disconnect) {
      return !relay.isSocketConnecting;
    }
    return relay.relayStatus.connected == ClientConnected.connected &&
        relay is RelayBase &&
        !relay.checkHealth();
  }

  List<String> getExtralReadableRelays(
    List<String> extralRelays,
    int maxRelayNum,
  ) {
    List<String> list = [];

    int sameNum = 0;
    for (var extralRelay in extralRelays) {
      extralRelay = RelayAddrUtil.handle(extralRelay);

      var relay = _relays[extralRelay];
      if (relay == null || !relay.relayStatus.readAccess) {
        // not contains or can't readable
        list.add(extralRelay);
      } else {
        sameNum++;
      }
    }

    var needExtralNum = maxRelayNum - sameNum;
    if (needExtralNum <= 0) {
      return [];
    }

    if (list.length < needExtralNum) {
      return list;
    }

    return list.sublist(0, needExtralNum);
  }

  void removeTempRelay(String addr) {
    var relay = _tempRelays.remove(addr);
    if (relay != null) {
      _removeBackgroundDrain(relay);
      relay.disconnect();
      relay.dispose();
      _forgetAuthState(relay);
    }
    _forgetRelayBookkeeping(addr);
    scheduleMicrotask(() => _recheckStoredEventsPhasesFor(addr));
    // Pairs with the arm in [checkAndGenTempRelay]: the sweep exists only to
    // serve entries in [_tempRelays], so it stops with the last one rather
    // than waiting for a tick to notice the map is empty.
    if (_tempRelays.isEmpty) {
      _tempRelaySweepTimer?.cancel();
      _tempRelaySweepTimer = null;
    }
  }

  Relay? getTempRelay(String url) {
    return _tempRelays[url];
  }

  /// Addresses currently holding a temp-relay connection.
  ///
  /// Keys are normalised by [RelayAddrUtil.handle], so tests assert on this
  /// rather than on the raw URL they passed in — a raw-URL lookup misses and
  /// would make an "it was cleaned up" assertion pass vacuously.
  @visibleForTesting
  List<String> get tempRelayUrls => _tempRelays.keys.toList(growable: false);

  bool readable() {
    for (final relay in _relaysSnapshot()) {
      if (relay.relayStatus.connected == ClientConnected.connected &&
          relay.relayStatus.readAccess) {
        return true;
      }
    }

    return false;
  }

  /// Marks a relay's current socket as requiring authentication.
  ///
  /// Like a challenge, this lasts only until the socket is replaced, or until
  /// [Relay.connect] is called on it: see [RelayStatus.alwaysAuth].
  void setRelayAlwaysAuth(String relayUrl, bool alwaysAuth) {
    var relay = _relays[relayUrl];
    if (relay != null) {
      relay.relayStatus.alwaysAuth = alwaysAuth;
    }
  }

  /// Marks each listed relay's current socket as requiring authentication,
  /// until that socket is replaced or reconnected; see [setRelayAlwaysAuth].
  void configureRelayAuth(Map<String, bool> relayAuthConfig) {
    relayAuthConfig.forEach((url, alwaysAuth) {
      setRelayAlwaysAuth(url, alwaysAuth);
    });
  }

  /// Get current authentication configuration for all relays
  Map<String, bool> getRelayAuthConfig() {
    Map<String, bool> config = {};
    for (final entry in _relayEntriesSnapshot()) {
      final url = entry.key;
      final relay = entry.value;
      config[url] = relay.relayStatus.alwaysAuth;
    }
    return config;
  }

  bool writable() {
    for (final relay in _relaysSnapshot()) {
      if (relay.relayStatus.connected == ClientConnected.connected &&
          relay.relayStatus.writeAccess) {
        return true;
      }
    }

    return false;
  }

  /// Convenience method for searching events using NIP-50.
  ///
  /// Performs a full-text search across event content on NIP-50 compatible relays.
  ///
  /// Parameters:
  /// - [query]: The search query string
  /// - [kinds]: Optional list of event kinds to filter
  /// - [authors]: Optional list of author public keys
  /// - [since]: Optional start time for the search range
  /// - [until]: Optional end time for the search range
  /// - [limit]: Maximum number of results to return (default: 100)
  /// - [timeout]: How long to wait for results (default: 5 seconds)
  /// - [relayUrls]: Optional specific relays to query (uses all connected relays if not specified)
  ///
  /// Returns a list of [Event] objects matching the search criteria.
  /// Results are automatically deduplicated by event ID.
  Future<List<Event>> searchEvents(
    String query, {
    List<int>? kinds,
    List<String>? authors,
    DateTime? since,
    DateTime? until,
    int? limit,
    Duration? timeout,
    List<String>? relayUrls,
  }) async {
    // Create filter with search parameter
    final filter = Filter(
      search: query,
      kinds: kinds,
      authors: authors,
      since: since != null ? since.millisecondsSinceEpoch ~/ 1000 : null,
      until: until != null ? until.millisecondsSinceEpoch ~/ 1000 : null,
      limit: limit ?? 100,
    );

    // Collect events
    final eventMap = <String, Event>{};

    // Set up timeout and EOSE-based early completion
    final timeoutDuration = timeout ?? const Duration(seconds: 5);
    final completer = Completer<List<Event>>();
    String? subscriptionId;
    Timer? timeoutTimer;

    void completeSearch() {
      if (completer.isCompleted) return;
      timeoutTimer?.cancel();
      if (subscriptionId != null) {
        unsubscribe(subscriptionId);
      }
      completer.complete(eventMap.values.toList());
    }

    // Subscribe with EOSE callback for early completion
    subscriptionId = subscribe(
      [filter.toJson()],
      (event) {
        // Deduplicate by event ID
        eventMap[event.id] = event;
      },
      targetRelays: relayUrls,
      onEose: completeSearch,
    );

    // Timeout fallback in case not all relays send EOSE
    if (!completer.isCompleted) {
      timeoutTimer = Timer(timeoutDuration, completeSearch);
    }

    return completer.future;
  }

  /// Sends a COUNT query (NIP-45) to relays and returns the largest count.
  ///
  /// Unlike [query], this returns a count rather than events.
  ///
  /// [timeout] bounds the whole request, the send included, so a relay that
  /// is still connecting cannot hold it past the deadline. A COUNT that could
  /// not be written is dropped, not queued: replayed on the next connection,
  /// its answer would reach nobody.
  ///
  /// A relay that already refused COUNT on the same socket
  /// ([Relay.countUnsupported]) is skipped. A missing NIP-45 advertisement
  /// is inconclusive because some relays answer COUNT without listing it.
  ///
  /// The result is [CountResponse.isComplete] only when every relay asked
  /// answered or replied that it does not know COUNT. A relay that timed out,
  /// refused with CLOSED, could not be sent the COUNT or failed otherwise
  /// makes it incomplete: the largest answer is then only a floor.
  ///
  /// Throws [CountNotSentException] when no relay accepted the COUNT, and
  /// [CountNotSupportedException] when relays accepted it but none answered
  /// in time, whether by timing out, refusing with CLOSED or replying that
  /// they do not know COUNT, or when all readable relays were already skipped.
  ///
  /// Parameters:
  /// - [filters]: The filters to count events for (same format as REQ)
  /// - [id]: Optional subscription ID
  /// - [tempRelays]: Optional list of temporary relays to query
  /// - [relayTypes]: Types of relays to query (default: all)
  /// - [timeout]: How long the whole request may take (default: 5 seconds)
  Future<CountResponse> count(
    List<Map<String, dynamic>> filters, {
    String? id,
    List<String>? tempRelays,
    List<int> relayTypes = RelayType.all,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (filters.isEmpty) {
      throw ArgumentError('No filters given', 'filters');
    }

    final deadline = DateTime.now().add(timeout);
    Duration remaining() {
      final left = deadline.difference(DateTime.now());
      return left.isNegative ? Duration.zero : left;
    }

    tempRelays = handleAddrList(tempRelays);

    final subscriptionId = id ?? StringUtil.rndSecureNameStr(16);

    // Collect all relays to try
    final relaysToTry = <Relay>[];

    // Add temp relays first
    if (tempRelays != null &&
        tempRelays.isNotEmpty &&
        relayTypes.contains(RelayType.temp)) {
      for (var tempRelayAddr in tempRelays) {
        Relay? relay = _pooledRelayForTempAddr(tempRelayAddr);
        relay ??= checkAndGenTempRelay(tempRelayAddr);
        relaysToTry.add(relay);
      }
    }

    // Add normal relays
    if (relayTypes.contains(RelayType.normal)) {
      for (final relay in _relaysSnapshot()) {
        if (!relaysToTry.contains(relay)) {
          relaysToTry.add(relay);
        }
      }
    }

    // Add cache relays
    if (relayTypes.contains(RelayType.cache)) {
      for (final relay in _cacheRelaysSnapshot()) {
        if (!relaysToTry.contains(relay)) {
          relaysToTry.add(relay);
        }
      }
    }

    // Send COUNT to all relays in parallel, return the largest count.
    // Different relays may have different subsets of data, so the highest
    // count is the most accurate.
    final readableRelays = relaysToTry
        .where((r) => r.relayStatus.readAccess)
        .toList();

    if (readableRelays.isEmpty) {
      throw CountNotSentException('No relay can take COUNT');
    }

    final eligibleRelays = readableRelays
        .where((r) => !r.countUnsupported)
        .toList();

    if (eligibleRelays.isEmpty) {
      throw CountNotSupportedException('No relay supports COUNT');
    }

    var acceptedByAny = false;
    // Set when a relay that may hold matching events did not settle the
    // COUNT, so the largest answer is only a floor.
    var unsettled = false;
    final futures = <Future<CountResponse?>>[];
    for (var i = 0; i < eligibleRelays.length; i++) {
      final relay = eligibleRelays[i];
      // Use index as suffix to avoid hashCode collisions between URLs
      final relaySubId = '${subscriptionId}_$i';
      final relayMessage = ['COUNT', relaySubId, ...filters];

      futures.add(() async {
        // What is left of the budget once the send is done, so the timeout
        // diagnostic reports the wait the relay actually had rather than the
        // whole request budget.
        var answerBudget = timeout;
        try {
          final sent = await relay.send(
            relayMessage,
            queueIfFailed: false,
            skipReconnect: true,
            deadline: deadline,
          );
          if (!sent) {
            log('📊 COUNT not sent to ${relay.url}');
            _diagnose(
              RelayDiagnosticSite.queryDispatch,
              RelayDiagnosticLevel.info,
              relay.url,
              'COUNT $relaySubId not sent',
            );
            unsettled = true;
            return null;
          }
          acceptedByAny = true;

          // Only register after successful send to avoid orphaned completers
          final responseFuture = relay.registerCountQuery(
            relaySubId,
            request: relayMessage,
          );
          log('📊 COUNT request sent to ${relay.url}');
          answerBudget = remaining();
          return await responseFuture.timeout(answerBudget);
        } on TimeoutException {
          log('📊 COUNT timed out on ${relay.url}');
          relay.failCountQuery(relaySubId, 'Timeout');
          // A replacement for the url may have taken the COUNT over.
          _relays[relay.url]?.failCountQuery(relaySubId, 'Timeout');
          _diagnose(
            RelayDiagnosticSite.requestSettlement,
            RelayDiagnosticLevel.warning,
            relay.url,
            'Relay did not answer COUNT $relaySubId within '
            '${answerBudget.inMilliseconds} ms',
          );
          unsettled = true;
          return null;
        } on CountCommandUnknownException catch (e) {
          // The relay cannot count at all, so its silence costs nothing.
          log('📊 COUNT unknown to ${relay.url}: $e');
          return null;
        } on CountNotSupportedException catch (e) {
          // A CLOSED refusal, which its handler has already reported.
          log('📊 COUNT refused by ${relay.url}: $e');
          unsettled = true;
          return null;
        } catch (e) {
          log('📊 COUNT failed on ${relay.url}: $e');
          // Clean up if the completer is still pending
          if (relay.hasCountQuery(relaySubId)) {
            relay.failCountQuery(relaySubId, e.toString());
          }
          _diagnose(
            RelayDiagnosticSite.requestSettlement,
            RelayDiagnosticLevel.warning,
            relay.url,
            'COUNT $relaySubId failed (${e.runtimeType})',
          );
          unsettled = true;
          return null;
        } finally {
          _finishBackgroundDrain(_relays[relay.url] ?? relay);
        }
      }());
    }

    final responses = await Future.wait(futures);
    final best = responses.whereType<CountResponse>().fold<CountResponse?>(
      null,
      (a, b) => a == null || b.count > a.count ? b : a,
    );

    if (best == null) {
      if (!acceptedByAny) {
        throw CountNotSentException('No relay accepted COUNT');
      }
      throw CountNotSupportedException('No relay responded to COUNT');
    }

    return CountResponse(
      count: best.count,
      approximate: best.approximate,
      isComplete: !unsettled,
    );
  }

  /// Returns the relays with a saved copy of this subscription, keyed by URL.
  ///
  /// [forRefusalSettlement] excludes relays still attempting a replay and
  /// copies an earlier pool replay failed to send on this socket.
  ///
  /// EOSE settlement includes connecting relays with a queued copy so their
  /// replay has time to arrive.
  Map<String, Relay> _getRelaysWithSubscription(
    String subscriptionId, {
    bool forRefusalSettlement = false,
  }) {
    final relays = <String, Relay>{};
    bool holdsRequest(Relay relay) {
      if (!relay.hasSubscriptionById(subscriptionId)) return false;
      if (!forRefusalSettlement) return true;
      if (_relaysStillReplaying.contains(relay)) return false;
      final failedReplay = _failedReplays[relay];
      return failedReplay == null ||
          failedReplay.generation != relay.connectionGeneration ||
          !(failedReplay.unsentIds?.contains(subscriptionId) ?? true);
    }

    // Check normal relays
    for (final entry in _relayEntriesSnapshot()) {
      if (holdsRequest(entry.value)) {
        relays[entry.key] = entry.value;
      }
    }

    // Check temp relays
    for (final entry in _tempRelayEntriesSnapshot()) {
      if (holdsRequest(entry.value)) {
        relays[entry.key] = entry.value;
      }
    }

    // Check cache relays
    for (final entry in _cacheRelayEntriesSnapshot()) {
      if (holdsRequest(entry.value)) {
        relays[entry.key] = entry.value;
      }
    }

    return relays;
  }

  bool _shouldVerifySignature(Relay relay) {
    switch (signatureVerificationPolicy) {
      case SignatureVerificationPolicy.all:
        return true;
      case SignatureVerificationPolicy.untrustedRelays:
        return !_relays.containsKey(relay.url);
      case SignatureVerificationPolicy.nonDivineRelays:
        return !_isDivineRelayHost(relay.url);
    }
  }

  bool _isDivineRelayHost(String relayUrl) {
    final uri = Uri.tryParse(relayUrl);
    final host = uri?.host.toLowerCase();
    if (host == null || host.isEmpty) return false;
    return host == 'divine.video' || host.endsWith('.divine.video');
  }
}

/// A relay's answers to one subscription on one connection.
class _RelayRound {
  _RelayRound(this.generation);

  /// The [Relay.connectionGeneration] these answers were given on.
  final int generation;

  /// EOSE and `CLOSED` frames received on [generation].
  int answers = 0;

  /// REQs re-sent on [generation] after the first. The relay answers each
  /// of them, after replaying its stored events again.
  int resends = 0;

  /// Whether the relay has answered every REQ it was sent on [generation].
  bool get answered => answers > resends;
}

/// Where a live subscription stands in receiving stored events.
class _StoredEventsPhase {
  /// Relay URL -> its answers on the newest connection seen for it.
  final Map<String, _RelayRound> rounds = {};

  /// Relay URL -> the (generation, resends) of the batch it last started.
  final Map<String, (int, int)> batches = {};

  /// URLs of relays that sent stored events and have not answered since:
  /// the rest of their batch is still owed, whichever relay object for that
  /// address delivers it.
  final Set<String> sendingStored = {};

  /// Events handed to the subscription's `onEvent` so far.
  int delivered = 0;

  /// Whether stored events may still arrive.
  bool open = true;

  /// URLs of relays this subscription was sent to, or that took part in it.
  final Set<String> expected = {};

  /// URLs of relays that ended this REQ with `CLOSED` and dropped it. Their
  /// own reconnect does not send it again.
  final Set<String> refused = {};

  /// Relay URL -> what it has sent in its current stored batch, with the
  /// (generation, resends) of that batch.
  final Map<String, ({(int, int) batch, RelayAnswerTally tally})> batchTallies =
      {};

  /// Relay URL -> the oldest stamp of a batch that may have stopped at the
  /// relay's result-size limit since the phase last ended; see
  /// [StoredEventsEnd.possiblyCappedRelays].
  final Map<String, int?> possiblyCapped = {};

  /// The (generation, resends) of the batch a frame from [url] on the
  /// connection of [generation] belongs to, or null for a frame from an
  /// older connection than the newest seen. Unlike [roundFor], it starts no
  /// round, so counting a frame never changes whether the relay took part.
  ///
  /// A live frame after the relay answered lands on the batch it answered,
  /// which has already been judged, so it is counted but never judged.
  (int, int)? storedBatchOf(String url, int generation) {
    final round = rounds[url];
    if (round == null || round.generation < generation) return (generation, 0);
    if (round.generation > generation) return null;
    return (generation, round.resends);
  }

  /// [url]'s tally for [batch], starting a new one when it last counted
  /// another batch.
  RelayAnswerTally tallyFor(String url, (int, int) batch, int filterCount) {
    final current = batchTallies[url];
    if (current != null && current.batch == batch) return current.tally;
    final tally = RelayAnswerTally(filterCount);
    batchTallies[url] = (batch: batch, tally: tally);
    return tally;
  }

  /// Records that a batch from [url] whose oldest stamp was [oldest] may have
  /// stopped at the relay's limit. A batch with no stamp leaves the relay
  /// unbounded however many others it sent.
  ///
  /// Of two batches the relay capped in one phase, the higher oldest stamp
  /// is kept: the later batch may have withheld what was published between
  /// them, backdated below its own oldest stamp but above the earlier one.
  void recordPossiblyCapped(String url, int? oldest) {
    if (!possiblyCapped.containsKey(url)) {
      possiblyCapped[url] = oldest;
      return;
    }
    final previous = possiblyCapped[url];
    possiblyCapped[url] = previous == null || oldest == null
        ? null
        : (oldest > previous ? oldest : previous);
  }

  /// [url]'s round for a frame from [generation], or null for a frame from
  /// an older connection than the newest one seen.
  _RelayRound? roundFor(String url, int generation) {
    final round = rounds[url];
    if (round == null || round.generation < generation) {
      return rounds[url] = _RelayRound(generation);
    }
    return round.generation == generation ? round : null;
  }

  /// Whether [url] has answered every REQ sent on [generation].
  bool answeredOn(String url, int generation) {
    final round = rounds[url];
    return round != null && round.generation == generation && round.answered;
  }
}

/// One caller waiting for a relay to accept an event; see
/// [RelayPool.watchAcceptance].
class _AcceptanceWatch {
  _AcceptanceWatch(this.relayIdentity);

  /// The watched relay, without a trailing slash.
  final String relayIdentity;
  final Completer<bool> completer = Completer<bool>();
  Timer? timer;
}

class _SubscriptionCoverageTracker {
  int delivered = 0;
  final Map<String, _RelayCoverageRound> relays = {};
}

class _RelayCoverageRound {
  _RelayCoverageRound(
    this.generation,
    this.revision,
    int filterCount,
    this.requests,
  ) : tally = RelayAnswerTally(filterCount);

  final int generation;
  int revision;
  final _RelayRound requests;
  SubscriptionRelayCoverageState state = SubscriptionRelayCoverageState.pending;
  final RelayAnswerTally tally;
}
