import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

/// Every relay answered `readCurrentVersion`, and they hold [events] between
/// them.
CurrentVersionRead relaysHold(Iterable<Event> events) {
  if (events.isEmpty) return const CurrentVersionAbsent();
  return CurrentVersionFound(
    events.reduce((best, event) {
      final byDate = event.createdAt.compareTo(best.createdAt);
      final newer =
          byDate > 0 || (byDate == 0 && event.id.compareTo(best.id) < 0);
      return newer ? event : best;
    }),
  );
}

/// One relay answered `readCurrentVersion` and another one did not.
const oneRelaySilent = CurrentVersionFailed(
  noRelay: false,
  answeredRelays: ['wss://answering.example'],
  unansweredRelays: ['wss://silent.example'],
);

/// Not one relay answered `readCurrentVersion`.
const noRelayAnswered = CurrentVersionFailed(noRelay: true);
