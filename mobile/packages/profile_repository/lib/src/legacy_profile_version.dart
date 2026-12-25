// ABOUTME: Checks live relay agreement for an older cached profile recovery.

import 'package:nostr_client/nostr_client.dart';
import 'package:profile_repository/src/profile_reader.dart';

/// Confirms the same revision across configured relays and on Divine's
/// default relay, whose acceptance the publish path requires.
Future<bool> relaysConfirmLegacyProfileVersion({
  required NostrClient nostrClient,
  required String pubkey,
  required String eventId,
  required Duration timeout,
  required Future<FreshProfileRead> Function(String url) readDefaultRelay,
}) async {
  final defaultRelay = nostrClient.defaultRelayUrl;
  if (await nostrClient.isUserRemovedRelay(defaultRelay)) return false;
  final matches = await Future.wait([
    nostrClient
        .readCurrentVersion(
          kind: 0,
          pubkey: pubkey,
          extraRelays: [defaultRelay],
          timeout: timeout,
        )
        .then(
          (read) => read is CurrentVersionFound && read.event.id == eventId,
        ),
    readDefaultRelay(defaultRelay).then(
      (read) => read.conclusive && read.profile?.eventId == eventId,
    ),
  ]).timeout(timeout);
  return matches.every((match) => match);
}
