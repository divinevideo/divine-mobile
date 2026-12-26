import 'dart:collection';
import 'dart:convert';

import 'event.dart';
import 'filter.dart';
import 'relay/read_scope.dart';
import 'utils/hash_util.dart';
import 'utils/string_util.dart';

/// NIP-01: "`<subscription_id>` is an arbitrary, non-empty string of max
/// length 64 chars."
///
/// A relay that enforces this refuses the `REQ` outright (strfry answers with
/// `CLOSED` or `NOTICE`), so a subscription with a longer id silently gets
/// nothing from that relay.
const int nip01MaxSubscriptionIdLength = 64;

/// Hex characters of the scope digest kept by [scopedSubscriptionId].
const int _scopeTagLength = 16;

/// Builds a stable subscription id for [prefix] that stays distinct per
/// [scope], such as one live subscription per account (a pubkey) or per
/// thread (a root event id).
///
/// A 64-character hex pubkey or event id behind any prefix already exceeds
/// [nip01MaxSubscriptionIdLength], so [scope] is hashed rather than
/// shortened: a shortened public identifier looks correlatable and is not,
/// whereas a digest is honestly opaque and never mistaken for the key itself.
String scopedSubscriptionId(String prefix, String scope) {
  final tag = HashUtil.sha256Bytes(
    utf8.encode(scope),
  ).substring(0, _scopeTagLength);
  final id = '${prefix}_$tag';
  assert(
    id.length <= nip01MaxSubscriptionIdLength,
    'Subscription id "$id" is ${id.length} characters; prefix "$prefix" '
    'leaves no room under the $nip01MaxSubscriptionIdLength-character cap',
  );
  return id;
}

/// Representation of a Nostr event subscription.
class Subscription {
  final String _id;
  final List<Map<String, dynamic>> filters;
  Function onEvent;
  final ReadScope? readScope;

  /// Callback invoked when EOSE (End of Stored Events) has been received from
  /// every relay serving this subscription's current REQ.
  ///
  /// The first time, the relays that still owe EOSE after another relay sent
  /// one hold it only while they keep sending this subscription events: once
  /// they have sent nothing for `RelayPool.subscriptionEoseSettleWindow` and
  /// their received events have finished verifying, it fires without them.
  /// After that it fires again only once every relay has sent EOSE since it
  /// last fired, as after a reconnect replays the REQ everywhere.
  void Function()? onEose;

  /// Callback invoked when every relay serving this subscription has ended
  /// its REQ with a `CLOSED` frame and no relay still connecting or replaying
  /// subscriptions can take it.
  void Function(String reason)? onClosed;

  /// Callback invoked when stored events start arriving again: a relay
  /// replays them after a reconnect or after the pool re-sent the REQ once
  /// AUTH succeeded, or one arrives after the stored-events phase ended.
  ///
  /// The phase starts open when the subscription is created, so this does
  /// not fire for a relay's first batch, unless that relay had already
  /// answered or refused the REQ before it.
  void Function()? onStoredEventsStart;

  /// Callback invoked when the stored-events phase ends: every relay that
  /// can still send this subscription stored events has answered its REQ
  /// (EOSE or `CLOSED`), no relay owes the rest of a batch it started, and
  /// every event received so far has been handed to [onEvent].
  ///
  /// A relay that drops before starting a batch does not hold this up. A
  /// silent relay still able to answer, or a relay with an unfinished batch,
  /// can hold it open.
  /// [onEose] differs on both: until it first fires, any relay that owes EOSE
  /// holds it, but only for `RelayPool.subscriptionEoseSettleWindow` of
  /// silence. See [StoredEventsEnd] for what it reports.
  void Function(StoredEventsEnd end)? onStoredEventsEnd;

  /// Reports current per-relay coverage independently of stored-phase timing.
  /// Reconnects, AUTH retries and refusals invalidate a prior complete answer.
  void Function(SubscriptionCoverage coverage)? onCoverageChanged;

  /// [filters] parsed once at construction.
  ///
  /// [matchesEvent] runs on every inbound frame, and `Filter.fromJson` copies
  /// each id/author list it is handed — parsing per event would make the
  /// receive path scale with the size of the author set. Parsing here also
  /// means a malformed filter throws at subscribe time rather than being
  /// swallowed per-event by the frame handler's catch-all.
  final List<Filter> _parsedFilters;

  /// [filters] as parsed at construction, in the same order.
  ///
  /// Read-only: [matchesEvent] reads these same objects, so a caller that
  /// needs per-filter matching reuses this parse instead of repeating it.
  List<Filter> get parsedFilters => UnmodifiableListView(_parsedFilters);

  /// Subscription ID
  String get id => _id;

  /// Creates a subscription for [filters].
  ///
  /// An explicit [id] must be 1 to [nip01MaxSubscriptionIdLength] characters
  /// long; build one with [scopedSubscriptionId]. Without it, a random
  /// 16-character id is generated.
  Subscription(
    this.filters,
    this.onEvent, {
    String? id,
    this.onEose,
    this.onClosed,
    this.onStoredEventsStart,
    this.onStoredEventsEnd,
    this.onCoverageChanged,
    this.readScope,
  }) : assert(
         id == null ||
             (id.isNotEmpty && id.length <= nip01MaxSubscriptionIdLength),
         'Subscription id "$id" is ${id.length} characters; NIP-01 allows '
         '1 to $nip01MaxSubscriptionIdLength, and a relay enforcing that '
         'refuses the REQ',
       ),
       _id = id ?? StringUtil.rndSecureNameStr(16),
       _parsedFilters = [for (final filter in filters) Filter.fromJson(filter)];

  /// Whether [event] satisfies at least one filter in this subscription.
  ///
  /// A subscription carrying no filters matches nothing; the pool's entry
  /// points reject an empty filter list before one can be constructed.
  bool matchesEvent(Event event) =>
      _parsedFilters.any((filter) => filter.checkEvent(event));

  /// Returns the subscription as a Nostr subscription request in JSON format
  List<dynamic> toJson() {
    List<dynamic> json = ["REQ", _id];

    for (Map<String, dynamic> filter in filters) {
      json.add(filter);
    }

    final scope = readScope;
    return scope == null ? json : ScopedReadRequest(json, scope);
  }
}

/// How a live subscription's stored-events phase ended, as
/// [Subscription.onStoredEventsEnd] reports it.
class StoredEventsEnd {
  /// Creates the report of a stored-events phase that ended.
  const StoredEventsEnd({
    required this.deliveredEventCount,
    this.possiblyCappedRelays = const {},
  });

  /// How many events [Subscription.onEvent] has received for the
  /// subscription, so a caller can tell when it has handled all of them.
  final int deliveredEventCount;

  /// The relays whose stored batch, since the phase last ended, may have
  /// stopped at the relay's result-size limit rather than run out of
  /// matching events, keyed by url. Judged as a one-shot read's
  /// `QueryResult.possiblyCapped` is.
  ///
  /// Each value is the oldest `created_at` that relay sent in such a batch.
  /// A relay sends its newest events first, so it has sent everything it
  /// holds after that stamp, and anything it withheld lies at or below it.
  /// When the relay capped more than one batch in the phase, the value is
  /// the highest of their oldest stamps, which bounds what any of them
  /// withheld. The value is null when a batch held no event matching the
  /// filters, so no stamp bounds what the relay withheld.
  final Map<String, int?> possiblyCappedRelays;
}

/// What the current held request proves about one relay's stored history.
enum SubscriptionRelayCoverageState {
  pending,
  complete,
  possiblyCapped,
  closed,
  authBlocked,
  disconnected,
}

/// Immutable evidence for the request currently held at one relay URL.
class SubscriptionRelayCoverage {
  const SubscriptionRelayCoverage({
    required this.connectionGeneration,
    required this.requestRevision,
    required this.state,
    this.storedEventsComplete = false,
  });

  final int connectionGeneration;
  final int requestRevision;
  final SubscriptionRelayCoverageState state;

  /// Positive evidence: an empty completed answer or valid NIP-67 finish.
  /// [state] alone can classify a short answer below an advertised upper limit.
  final bool storedEventsComplete;
}

/// Immutable current coverage plus the number of events delivered so far.
class SubscriptionCoverage {
  SubscriptionCoverage({
    required this.deliveredEventCount,
    required Map<String, SubscriptionRelayCoverage> relays,
  }) : relays = Map.unmodifiable(relays);

  final int deliveredEventCount;
  final Map<String, SubscriptionRelayCoverage> relays;
}
