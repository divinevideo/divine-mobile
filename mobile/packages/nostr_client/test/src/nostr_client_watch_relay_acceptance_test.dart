// ABOUTME: NostrClient.watchRelayAcceptance hands a normalized relay URL to
// ABOUTME: the pool's acceptance watch, and answers false once disposed.

import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

class _MockNostr extends Mock implements Nostr {}

class _MockRelayManager extends Mock implements RelayManager {}

const _eventId = 'watched-event-id';
const _within = Duration(seconds: 10);

void main() {
  group('NostrClient.watchRelayAcceptance', () {
    late _MockNostr nostr;
    late _MockRelayManager relayManager;
    late NostrClient client;

    setUpAll(() => registerFallbackValue(Duration.zero));

    setUp(() {
      nostr = _MockNostr();
      relayManager = _MockRelayManager();
      when(nostr.beginClose).thenReturn(null);
      when(nostr.close).thenReturn(null);
      when(relayManager.dispose).thenAnswer((_) async {});
      when(
        () => nostr.watchAcceptance(
          eventId: any(named: 'eventId'),
          relayUrl: any(named: 'relayUrl'),
          within: any(named: 'within'),
        ),
      ).thenAnswer((_) async => true);
      client = NostrClient.forTesting(nostr: nostr, relayManager: relayManager);
    });

    test('watches the normalized relay URL for the given time', () async {
      final accepted = await client.watchRelayAcceptance(
        _eventId,
        relayUrl: 'relay.divine.video/',
        within: _within,
      );

      expect(accepted, isTrue);
      verify(
        () => nostr.watchAcceptance(
          eventId: _eventId,
          relayUrl: 'wss://relay.divine.video',
          within: _within,
        ),
      ).called(1);
    });

    test('answers false without watching an invalid relay URL', () async {
      final accepted = await client.watchRelayAcceptance(
        _eventId,
        relayUrl: 'https://relay.divine.video',
        within: _within,
      );

      expect(accepted, isFalse);
      verifyNever(
        () => nostr.watchAcceptance(
          eventId: any(named: 'eventId'),
          relayUrl: any(named: 'relayUrl'),
          within: any(named: 'within'),
        ),
      );
    });

    test('answers false once the client is disposed', () async {
      await client.dispose();

      final accepted = await client.watchRelayAcceptance(
        _eventId,
        relayUrl: 'wss://relay.divine.video',
        within: _within,
      );

      expect(accepted, isFalse);
      verifyNever(
        () => nostr.watchAcceptance(
          eventId: any(named: 'eventId'),
          relayUrl: any(named: 'relayUrl'),
          within: any(named: 'within'),
        ),
      );
    });
  });
}
