// ABOUTME: Tests NostrSessionReadiness.signedInPubkey, the owner pubkey UI and
// ABOUTME: providers read instead of the client's lazily filled key cache.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/providers/nostr_client_provider.dart';

class _MockNostrClient extends Mock implements NostrClient {}

void main() {
  group(NostrSessionReadiness, () {
    group('signedInPubkey', () {
      final owner = 'a' * 64;

      test('is the pubkey once the identity is known', () {
        expect(
          NostrSessionReadiness.identityKnown(pubkey: owner).signedInPubkey,
          equals(owner),
        );
      });

      test('is the pubkey once the client is ready', () {
        expect(
          NostrSessionReadiness.nostrReady(
            pubkey: owner,
            client: _MockNostrClient(),
          ).signedInPubkey,
          equals(owner),
        );
      });

      test('is null while the previous account tears down', () {
        expect(
          NostrSessionReadiness.tearingDown(pubkey: owner).signedInPubkey,
          isNull,
        );
      });

      test('is null when signed out', () {
        expect(
          const NostrSessionReadiness.signedOut().signedInPubkey,
          isNull,
        );
      });
    });
  });
}
