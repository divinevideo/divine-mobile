// ABOUTME: A caller can watch one relay's `OK` for an event for a bounded
// ABOUTME: time, independently of when the aggregate publish settles.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

import '../support/fake_web_socket.dart';

void main() {
  group('RelayPool.watchAcceptance', () {
    const watchedUrl = 'wss://relay.divine.video';
    const otherUrl = 'wss://relay.example.com';
    const eventId = 'acceptance-watch-event-id';

    late Nostr nostr;
    late FakeWebSocketChannelFactory watchedFactory;
    late FakeWebSocketChannelFactory otherFactory;

    void answer(
      FakeWebSocketChannelFactory factory, {
      required bool accepted,
      String id = eventId,
    }) {
      factory.createdChannels.last.simulateMessage(
        jsonEncode(['OK', id, accepted, accepted ? '' : 'blocked: policy']),
      );
    }

    setUp(() async {
      final signer = LocalNostrSigner(
        '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12',
      );
      nostr = Nostr(signer, [], (url) => RelayBase(url, RelayStatus(url)));
      await nostr.refreshPublicKey();
      watchedFactory = FakeWebSocketChannelFactory();
      otherFactory = FakeWebSocketChannelFactory();
      await nostr.relayPool.add(
        RelayBase(
          watchedUrl,
          RelayStatus(watchedUrl),
          channelFactory: watchedFactory,
        ),
      );
      await nostr.relayPool.add(
        RelayBase(
          otherUrl,
          RelayStatus(otherUrl),
          channelFactory: otherFactory,
        ),
      );
    });

    tearDown(() => nostr.close());

    test('completes true when the watched relay accepts the event', () async {
      final watch = nostr.relayPool.watchAcceptance(
        eventId: eventId,
        relayUrl: watchedUrl,
        within: const Duration(seconds: 5),
      );
      answer(watchedFactory, accepted: true);

      expect(await watch, isTrue);
    });

    test(
      'sees an OK that arrives after the publish it answers has settled',
      () async {
        final watch = nostr.relayPool.watchAcceptance(
          eventId: eventId,
          relayUrl: watchedUrl,
          within: const Duration(seconds: 5),
        );
        var watched = false;
        unawaited(watch.then((value) => watched = value));
        Timer.run(() => answer(otherFactory, accepted: true));

        final outcome = await nostr.relayPool.sendEventAwaitOk(
          [
            'EVENT',
            {'id': eventId, 'kind': 1059},
          ],
          eventId: eventId,
          timeout: const Duration(milliseconds: 100),
        );
        expect(outcome.acceptedBy, equals([otherUrl]));
        expect(
          outcome.acceptedBy,
          isNot(contains(watchedUrl)),
          reason: 'the watched relay had not answered when this settled',
        );
        await pumpEventQueue();
        expect(watched, isFalse);

        answer(watchedFactory, accepted: true);

        expect(await watch, isTrue);
      },
    );

    test('ignores an OK from another relay', () async {
      final watch = nostr.relayPool.watchAcceptance(
        eventId: eventId,
        relayUrl: watchedUrl,
        within: const Duration(milliseconds: 50),
      );
      answer(otherFactory, accepted: true);

      expect(await watch, isFalse);
    });

    test('ignores an OK for another event', () async {
      final watch = nostr.relayPool.watchAcceptance(
        eventId: eventId,
        relayUrl: watchedUrl,
        within: const Duration(milliseconds: 50),
      );
      answer(watchedFactory, accepted: true, id: 'another-event-id');

      expect(await watch, isFalse);
    });

    test('a refusal from the watched relay is not an acceptance', () async {
      final watch = nostr.relayPool.watchAcceptance(
        eventId: eventId,
        relayUrl: watchedUrl,
        within: const Duration(milliseconds: 50),
      );
      answer(watchedFactory, accepted: false);

      expect(await watch, isFalse);
    });

    test('matches the relay whether or not its URL ends in a slash', () async {
      final watch = nostr.relayPool.watchAcceptance(
        eventId: eventId,
        relayUrl: '$watchedUrl/',
        within: const Duration(seconds: 5),
      );
      answer(watchedFactory, accepted: true);

      expect(await watch, isTrue);
    });

    test('ends false when the pool closes', () async {
      final watch = nostr.relayPool.watchAcceptance(
        eventId: eventId,
        relayUrl: watchedUrl,
        within: const Duration(seconds: 5),
      );
      nostr.relayPool.beginClose();

      expect(await watch, isFalse);
    });

    test('ends false at once on a pool that is already closed', () async {
      nostr.relayPool.beginClose();

      expect(
        await nostr.relayPool.watchAcceptance(
          eventId: eventId,
          relayUrl: watchedUrl,
          within: const Duration(seconds: 5),
        ),
        isFalse,
      );
    });

    test('is reachable through Nostr', () async {
      final watch = nostr.watchAcceptance(
        eventId: eventId,
        relayUrl: watchedUrl,
        within: const Duration(seconds: 5),
      );
      answer(watchedFactory, accepted: true);

      expect(await watch, isTrue);
    });
  });
}
