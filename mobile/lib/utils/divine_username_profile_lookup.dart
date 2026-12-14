// ABOUTME: Shared NIP-05 resolution for Divine username profile links.

import 'package:nostr_sdk/nip05/nip05_validor.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';

/// Looks up the public key for a NIP-05 identifier.
typedef DivineNip05PubkeyLookup = Future<String?> Function(String nip05);

/// Resolves a validated Divine username to a canonical profile npub.
Future<String?> resolveDivineUsernameNpub(
  String username, {
  DivineNip05PubkeyLookup? lookupNip05Pubkey,
}) async {
  try {
    final lookup = lookupNip05Pubkey ?? Nip05Validor.getPubkey;
    final key = await lookup('_@$username.divine.video');
    if (key == null) return null;
    final parsed = normalizePublicIdentifier(key);
    return parsed == null ? null : NostrKeyUtils.encodePubKey(parsed.hexPubkey);
  } on Object {
    return null;
  }
}
