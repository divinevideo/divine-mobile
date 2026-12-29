// ABOUTME: Default answers for a mocked client's one-shot relay reads.

import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/query_result.dart';

/// Answers [client]'s one-shot reads as a client without a relay does: no
/// events, and no relay that confirms there are none.
///
/// Needs a registered `Duration` fallback value.
void stubReadsWithoutRelay(NostrClient client) {
  when(
    () => client.queryEventsDetailed(
      any(),
      subscriptionId: any(named: 'subscriptionId'),
      useCache: any(named: 'useCache'),
      tempRelays: any(named: 'tempRelays'),
      relayTypes: any(named: 'relayTypes'),
      requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
      acceptRelayClosedWhenOthersAnswered: any(
        named: 'acceptRelayClosedWhenOthersAnswered',
      ),
      timeout: any(named: 'timeout'),
      silentRelayTimeout: any(named: 'silentRelayTimeout'),
    ),
  ).thenAnswer(
    (_) async => (events: const <Event>[], timedOut: false, noRelays: true),
  );
  when(
    () => client.readEvents(
      any(),
      subscriptionId: any(named: 'subscriptionId'),
      useCache: any(named: 'useCache'),
      tempRelays: any(named: 'tempRelays'),
      relayTypes: any(named: 'relayTypes'),
      requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
      timeout: any(named: 'timeout'),
      silentRelayTimeout: any(named: 'silentRelayTimeout'),
    ),
  ).thenAnswer(
    (_) async => const QueryResult(events: [], endedBy: QueryEnd.noRelay),
  );
}
