import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/subscription.dart';

/// Starts the mute-list subscription after an empty replay, so the stream
/// supplied by the test can deliver live events.
void stubBlocklistMuteSubscription(NostrClient client) {
  when(
    () => client.subscribe(
      any(),
      relayTypes: RelayType.network,
      onStoredEventsStart: any(named: 'onStoredEventsStart'),
      onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
    ),
  ).thenAnswer((call) {
    final end =
        call.namedArguments[#onStoredEventsEnd]
            as void Function(StoredEventsEnd);
    end(const StoredEventsEnd(deliveredEventCount: 0));
    return client.subscribe(call.positionalArguments.single as List<Filter>);
  });
}
