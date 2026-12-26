// ABOUTME: How a one-shot query ended, as RelayPool reports it to a caller:
// ABOUTME: the end reason, caps and NIP-67 finish, and what each relay sent.

import 'query_result.dart';

export 'query_relay_summary.dart';

/// Why a caller's silence bound ended a read early: the relay that showed no
/// sign of life for [bound], and whether it had left the pool before
/// answering rather than gone quiet in it.
typedef QuerySilence = ({String relayUrl, Duration bound, bool leftPool});

/// How a one-shot query ended, as far as the relay pool can tell.
///
/// `RelayPool.query` hands one to its `onOutcome` callback when the pool
/// completes the query, and `RelayPool.reportQueryDeadline` returns one when
/// the caller's own deadline ends the query first. The events are not part of
/// it: they reach the caller through the query's `onEvent` callback.
class QueryOutcome {
  /// Creates a query outcome.
  const QueryOutcome({
    required this.endedBy,
    this.answeredNetworkRelayCount = 0,
    this.answeredRelays = const [],
    this.unsentNetworkRelayCount = 0,
    this.unansweredRelayCount = 0,
    this.rateLimitedRelayCount = 0,
    this.closedRelayReasons = const {},
    this.possiblyCapped = false,
    this.hasCapEvidence = false,
    this.confirmedExhaustive = false,
    this.relays = const [],
    this.cappedWithoutEvents = const [],
    this.authRestrictedRelays = const [],
    this.moreRelays = const [],
  });

  /// Why the query ended.
  ///
  /// [QueryEnd.noRelay] when no relay took the `REQ`. Otherwise, when the
  /// pool completed the query, the most severe way a relay that took the
  /// `REQ` left it: [QueryEnd.socketDropped], then [QueryEnd.relayClosed],
  /// then [QueryEnd.settledEarly], then [QueryEnd.complete]. The pool never
  /// reaches [QueryEnd.deadline] on its own, because it does not own the
  /// caller's deadline; only `RelayPool.reportQueryDeadline` reports it.
  final QueryEnd endedBy;

  /// Number of non-cache relays that sent `EOSE`; see
  /// [QueryResult.answeredNetworkRelayCount].
  final int answeredNetworkRelayCount;

  /// The urls of those relays; see [QueryResult.answeredRelays].
  final List<String> answeredRelays;

  /// Readable non-cache relays the query could not reach; see
  /// [QueryResult.unsentNetworkRelayCount].
  final int unsentNetworkRelayCount;

  /// Number of relays that sent no terminal frame and could still have
  /// answered; see [QueryResult.unansweredRelayCount].
  final int unansweredRelayCount;

  /// Number of relays that refused with a `rate-limited` `CLOSED`; see
  /// [QueryResult.rateLimitedRelayCount].
  final int rateLimitedRelayCount;

  /// Each non-cache relay's `CLOSED` reason category, keyed by url; see
  /// [QueryResult.closedRelayReasons].
  final Map<String, String> closedRelayReasons;

  /// Whether a relay may have withheld matching events because the query
  /// reached that relay's result-size limit; see [QueryResult.possiblyCapped].
  final bool possiblyCapped;

  /// Whether a relay may have withheld events for a reason beyond an unknown
  /// result limit; see [QueryResult.hasCapEvidence].
  final bool hasCapEvidence;

  /// Whether every relay that answered confirmed, with a NIP-67 `finish`
  /// hint, that it sent every matching stored event; see
  /// [QueryResult.confirmedExhaustive].
  final bool confirmedExhaustive;

  /// Every relay that sent an event matching the query's filters, cache
  /// relays aside.
  final List<QueryRelaySummary> relays;

  /// The urls of the relays that may have stopped at their result-size limit
  /// without sending one event matching the query's filters, cache relays
  /// aside.
  ///
  /// A [QueryRelaySummary] needs an event to carry its `oldestCreatedAt`, so
  /// [relays] cannot name such a relay at all: a caller paging by those
  /// summaries would never hear that this one may be holding matching events
  /// back. A relay that answered entirely outside the filters, entirely with
  /// frames the pool rejected, or with a NIP-67 `more` hint and no events
  /// lands here.
  final List<String> cappedWithoutEvents;

  /// Non-cache relays whose NIP-67 answer declared authorization restrictions,
  /// including empty answers that have no per-event relay summary. This does
  /// not imply the read was exhaustive or remove any independent cap evidence.
  final List<String> authRestrictedRelays;

  /// Non-cache relays that explicitly reported more matching events (NIP-67),
  /// including those that returned no events.
  final List<String> moreRelays;
}
