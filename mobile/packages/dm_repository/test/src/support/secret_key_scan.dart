// ABOUTME: Finds a secret key hidden in text by deriving each 64-hex window's
// ABOUTME: public key, for tests that a gift wrap's ephemeral key never leaves.

import 'package:nostr_sdk/client_utils/keys.dart';

/// Whether a 64-character hex run in [text] is the secret key of [pubkey].
///
/// Longer runs are scanned window by window, so a key spliced into a
/// signature or an id is found too.
bool holdsSecretKeyOf(String text, String pubkey) {
  for (final run in RegExp('[0-9a-fA-F]{64,}').allMatches(text)) {
    final hex = run[0]!.toLowerCase();
    for (var start = 0; start + 64 <= hex.length; start++) {
      final String derived;
      try {
        derived = getPublicKey(hex.substring(start, start + 64));
      } on Object {
        // Outside the curve's scalar range, so no secret key at all.
        continue;
      }
      if (derived == pubkey) return true;
    }
  }
  return false;
}
