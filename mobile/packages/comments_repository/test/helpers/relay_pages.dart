// ABOUTME: Relay read results for tests that stub NostrClient.readEvents.

import 'package:nostr_sdk/nostr_sdk.dart';

/// A read that returned [events], all sent by one relay unless [cached].
///
/// [answered] relays finished it, and [unsent] could not be asked.
QueryResult relayRead(
  List<Event> events, {
  bool cached = false,
  QueryEnd endedBy = QueryEnd.complete,
  int answered = 1,
  int unsent = 0,
}) => QueryResult(
  events: events,
  endedBy: endedBy,
  answeredNetworkRelayCount: answered,
  unsentNetworkRelayCount: unsent,
  relays: [
    if (!cached && events.isNotEmpty)
      QueryRelaySummary(
        url: 'wss://relay.test',
        oldestCreatedAt: events
            .map((event) => event.createdAt)
            .reduce((a, b) => a < b ? a : b),
        capped: false,
      ),
  ],
);
