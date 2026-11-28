// ABOUTME: Verifies that extended-background suspension preserves live work.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

import '../support/fake_web_socket.dart';

void main() {
  group('RelayPool background suspension', () {
    for (final resumeBeforeOk in [false, true]) {
      test(
        'settles a protected spare publish (resumed: $resumeBeforeOk)',
        () async {
          const url = 'wss://spare.example.com';
          final factory = FakeWebSocketChannelFactory();
          RelayBase makeRelay(String address) =>
              RelayBase(address, RelayStatus(address), channelFactory: factory);
          final nostr = Nostr(
            LocalNostrSigner('01'.padLeft(64, '0')),
            [],
            makeRelay,
          );
          addTearDown(nostr.close);
          final pool = nostr.relayPool;
          final relay = makeRelay(url);
          expect(await pool.add(relay), isTrue);
          await pumpEventQueue();
          final eventId = 'a' * 64;
          final publish = pool.sendEventAwaitOk([
            'EVENT',
            {'id': eventId},
          ], eventId: eventId);
          await pumpEventQueue();

          expect(relay.holdsPublishes, isTrue);
          pool.suspendIdleConnections(retainUrls: {});
          expect(factory.lastChannel!.isClosed, isFalse);
          if (resumeBeforeOk) pool.resumeConnections();
          factory.lastChannel!.simulateMessage(
            jsonEncode(['OK', eventId, true, '']),
          );
          expect((await publish).acceptedByAny, isTrue);
          await pumpEventQueue();

          expect(relay.holdsPublishes, isFalse);
          expect(factory.lastChannel!.isClosed, !resumeBeforeOk);
          expect(pool.isConnectionSuspended(url), !resumeBeforeOk);
        },
      );
    }
    test(
      'closes spare sockets and preserves subscriptions and active writes',
      () async {
        final signer = LocalNostrSigner(
          '0000000000000000000000000000000000000000000000000000000000000001',
        );
        final primary = 'wss://primary.example.com';
        final spare = 'wss://spare.example.com';
        final publisher = 'wss://publisher.example.com';
        final spareFactory = FakeWebSocketChannelFactory();

        RelayBase relayFor(String url) => RelayBase(
          url,
          RelayStatus(url),
          channelFactory: url == spare
              ? spareFactory
              : FakeWebSocketChannelFactory(),
        );

        final nostr = Nostr(signer, [], relayFor);
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final primaryRelay = relayFor(primary);
        final spareRelay = relayFor(spare);
        final publishRelay = relayFor(publisher);
        for (final relay in [primaryRelay, spareRelay, publishRelay]) {
          expect(await pool.add(relay), isTrue);
        }
        spareRelay.saveSubscription(
          Subscription(
            [
              {
                'kinds': [1],
              },
            ],
            () {},
            id: 'saved-live',
          ),
        );
        publishRelay.savePublish('awaited-publish', [
          'EVENT',
          <String, dynamic>{},
        ], DateTime.now().add(const Duration(seconds: 1)));
        await pumpEventQueue();
        final updates = <String>[];
        final subscription = pool.connectionStatusChanges.listen(updates.add);
        addTearDown(subscription.cancel);
        pool.suspendIdleConnections(retainUrls: {primary});
        await pumpEventQueue();

        expect(spareFactory.lastChannel!.isClosed, isTrue);
        expect(updates, [spare]);
        expect(spareRelay.hasSubscriptionById('saved-live'), isTrue);
        expect(primaryRelay.relayStatus.connected, ClientConnected.connected);
        expect(publishRelay.relayStatus.connected, ClientConnected.connected);
        expect(pool.isConnectionSuspended(spare), isTrue);
        pool.reconnect();
        await pumpEventQueue();
        expect(spareFactory.createdChannels, hasLength(1));

        pool.resumeConnections();
        pool.reconnect();
        await pumpEventQueue();
        expect(spareFactory.createdChannels, hasLength(2));
        expect(
          spareFactory.lastChannel!.sentMessages,
          contains('["REQ","saved-live",{"kinds":[1]}]'),
        );
      },
    );
  });
}
