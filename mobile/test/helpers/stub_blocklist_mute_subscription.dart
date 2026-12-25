import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/subscription.dart';

/// Starts the mute-list subscription after an empty replay, so the stream
/// supplied by the test can deliver live events.
void stubBlocklistMuteSubscription(NostrClient client) {
  final versions = <String, Event>{};
  when(
    () => client.readCurrentVersion(
      kind: 30000,
      pubkey: any(named: 'pubkey'),
      dTag: 'block',
    ),
  ).thenAnswer((_) async => const CurrentVersionAbsent());
  when(
    () => client.readCurrentVersion(kind: 10000, pubkey: any(named: 'pubkey')),
  ).thenAnswer((call) async {
    final event = versions[call.namedArguments[#pubkey]];
    return event == null
        ? const CurrentVersionAbsent()
        : CurrentVersionFound(event);
  });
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
    return client
        .subscribe(call.positionalArguments.single as List<Filter>)
        .map((event) {
          if (event.kind == 10000) {
            final previous = versions[event.pubkey];
            if (previous == null ||
                event.createdAt > previous.createdAt ||
                (event.createdAt == previous.createdAt &&
                    event.id.compareTo(previous.id) < 0)) {
              versions[event.pubkey] = event;
            }
          }
          return event;
        });
  });
}
