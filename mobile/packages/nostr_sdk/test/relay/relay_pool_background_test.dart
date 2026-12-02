// ABOUTME: Verifies that extended-background suspension preserves live work.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

import '../support/fake_web_socket.dart';

class _PausedReplayRelay extends RelayBase {
  _PausedReplayRelay(String url, FakeWebSocketChannelFactory factory)
    : super(url, RelayStatus(url), channelFactory: factory);

  final replayStarted = Completer<void>();
  final finishReplay = Completer<void>();

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    replayStarted.complete();
    await finishReplay.future;
    return super.send(
      message,
      queueIfFailed: queueIfFailed,
      skipReconnect: skipReconnect,
      deadline: deadline,
    );
  }
}

class _DelayedSigner extends LocalNostrSigner {
  _DelayedSigner() : super('01'.padLeft(64, '0'));

  final signing = Completer<void>();
  final result = Completer<Event?>();

  @override
  Future<Event?> signEvent(Event event) {
    signing.complete();
    return result.future;
  }
}

void main() {
  group('RelayPool background suspension', () {
    test(
      'only a writable replacement for the same URL inherits unsent EVENTs',
      () async {
        const url = 'wss://spare.example.com';
        RelayBase makeRelay(String url) => RelayBase(
          url,
          RelayStatus(url),
          channelFactory: FakeWebSocketChannelFactory(),
        );
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          makeRelay,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final old = makeRelay(url);
        expect(await pool.add(old), isTrue);
        await pumpEventQueue();
        final ordinary = [
          'EVENT',
          {'id': 'a' * 64},
        ];
        final firstWrite = [
          'EVENT',
          {'id': 'd' * 64},
        ];
        final gated = [
          'EVENT',
          {'id': 'b' * 64},
        ];
        final auth = [
          'AUTH',
          {'id': 'c' * 64},
        ];
        old.pendingMessages.addAll([ordinary, auth]);
        old.recordSentFrame(firstWrite);
        old.pendingAuthedMessages.add(gated);

        for (final ineligible in [
          makeRelay('wss://other.example.com'),
          makeRelay(url)..relayStatus.writeAccess = false,
        ]) {
          pool.transferQueuedPublishesTo(ineligible);
          expect(ineligible.pendingMessages, isEmpty);
          expect(ineligible.pendingAuthedMessages, isEmpty);
          expect(old.hasSentFramesForAuthRetry, isTrue);
          ineligible.dispose();
        }

        final replacement = makeRelay(url);
        addTearDown(replacement.dispose);
        pool.transferQueuedPublishesTo(replacement);
        expect(replacement.pendingMessages, [ordinary]);
        expect(replacement.pendingAuthedMessages, [firstWrite, gated]);
        expect(old.pendingMessages, [auth]);
        expect(old.pendingAuthedMessages, isEmpty);
        expect(old.hasSentFramesForAuthRetry, isFalse);
      },
    );

    for (final requiresAuth in [false, true]) {
      test('skips a suspended socket on no-deadline fan-out '
          '(alwaysAuth: $requiresAuth)', () async {
        const url = 'wss://dormant.example.com';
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
        if (requiresAuth) {
          relay.relayStatus.alwaysAuth = true;
        }

        pool.suspendIdleConnections(retainUrls: {});
        await pumpEventQueue();
        expect(pool.isConnectionSuspended(url), isTrue);
        expect(relay.relayStatus.authed, isFalse);

        final sent = await pool.send([
          'EVENT',
          {'id': 'e' * 64},
        ]);

        expect(
          sent,
          isFalse,
          reason:
              'a dormant socket cannot complete AUTH or deliver a frame, '
              'so fan-out must not count it as sent',
        );
        expect(relay.pendingAuthedMessages, isEmpty);
        expect(relay.pendingMessages, isEmpty);
      });
    }

    for (final requiresAuth in [false, true]) {
      test(
        'retains a spare with one queued frame (AUTH: $requiresAuth)',
        () async {
          const url = 'wss://spare.example.com';
          final factory = FakeWebSocketChannelFactory();
          RelayBase makeRelay(String url) =>
              RelayBase(url, RelayStatus(url), channelFactory: factory);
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

          final queue = requiresAuth
              ? relay.pendingAuthedMessages
              : relay.pendingMessages;
          queue.add([
            'EVENT',
            {'id': 'a' * 64},
          ]);
          pool.suspendIdleConnections(retainUrls: {});
          await pumpEventQueue();
          expect(factory.lastChannel!.isClosed, isFalse);
          expect(queue, hasLength(1));

          queue.clear();
          factory.lastChannel!.simulateMessage(
            jsonEncode(['NOTICE', 'settled']),
          );
          await pumpEventQueue();
          expect(factory.lastChannel!.isClosed, isTrue);
          expect(pool.isConnectionSuspended(url), isTrue);
        },
      );
    }

    test(
      'drains a spare after an AUTH that started before suspension fails',
      () async {
        const url = 'wss://spare.example.com';
        final signer = _DelayedSigner();
        final factory = FakeWebSocketChannelFactory();
        RelayBase makeRelay(String url) =>
            RelayBase(url, RelayStatus(url), channelFactory: factory);
        final nostr = Nostr(signer, [], makeRelay);
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        expect(await pool.add(makeRelay(url)), isTrue);
        final channel = factory.lastChannel!;
        channel.simulateMessage(jsonEncode(['AUTH', 'challenge']));
        await signer.signing.future;

        pool.suspendIdleConnections(retainUrls: {});
        expect(channel.isClosed, isFalse);
        signer.result.complete(null);
        await pumpEventQueue();

        expect(channel.isClosed, isTrue);
        expect(pool.isConnectionSuspended(url), isTrue);
      },
    );

    test('drains a spare when the AUTH receipt window expires', () async {
      const url = 'wss://spare.example.com';
      final factory = FakeWebSocketChannelFactory();
      RelayBase makeRelay(String url) =>
          RelayBase(url, RelayStatus(url), channelFactory: factory);
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        makeRelay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      expect(await pool.add(makeRelay(url)), isTrue);
      final channel = factory.lastChannel!;
      channel.simulateMessage(jsonEncode(['AUTH', 'challenge']));
      await pumpEventQueue();
      expect(channel.sentMessages, hasLength(1));

      final drained = pool.connectionStatusChanges.firstWhere(
        pool.isConnectionSuspended,
      );
      pool.suspendIdleConnections(retainUrls: {});
      expect(channel.isClosed, isFalse);
      expect(await drained, url);
      expect(channel.isClosed, isTrue);
    });

    for (final resumeDuringDial in [false, true]) {
      test(
        'settles a quiet spare handshake (resumed: $resumeDuringDial)',
        () async {
          const url = 'wss://spare.example.com';
          final ready = Completer<void>();
          final factory = FakeWebSocketChannelFactory(
            readyFutureFactory: () => ready.future,
          );
          RelayBase makeRelay(String address) =>
              RelayBase(address, RelayStatus(address), channelFactory: factory);
          final nostr = Nostr(
            LocalNostrSigner('01'.padLeft(64, '0')),
            [],
            makeRelay,
          );
          addTearDown(nostr.close);
          final pool = nostr.relayPool;
          final spare = makeRelay(url);
          final opening = pool.add(spare, autoSubscribe: true);
          await pumpEventQueue();

          expect(spare.isSocketConnecting, isTrue);
          expect(factory.createdChannels, hasLength(1));
          pool.suspendIdleConnections(retainUrls: {});
          expect(factory.lastChannel!.isClosed, isFalse);
          expect(pool.isConnectionSuspended(url), isFalse);
          if (resumeDuringDial) pool.resumeConnections();
          ready.complete();
          expect(await opening, isTrue);
          await pumpEventQueue();

          expect(spare.isSocketConnecting, isFalse);
          expect(factory.lastChannel!.isClosed, !resumeDuringDial);
          expect(pool.isConnectionSuspended(url), !resumeDuringDial);
        },
      );
    }
    test(
      'flushes saved frames before removing a draining temp relay',
      () async {
        const url = 'wss://temp.example.com';
        final ready = Completer<void>();
        final factory = FakeWebSocketChannelFactory(
          readyFutureFactory: () => ready.future,
        );
        final temp = _PausedReplayRelay(url, factory);
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          (_) => temp,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        expect(pool.checkAndGenTempRelay(url), same(temp));
        temp.pendingMessages.add([
          'EVENT',
          {'id': 'b' * 64},
        ]);
        await pumpEventQueue();
        expect(temp.isSocketConnecting, isTrue);
        pool.suspendIdleConnections(retainUrls: {});
        ready.complete();
        await temp.replayStarted.future;

        expect(temp.pendingMessages, isEmpty);
        factory.lastChannel!.simulateMessage(jsonEncode(['NOTICE', 'ready']));
        await pumpEventQueue();
        expect(factory.lastChannel!.isClosed, isFalse);
        expect(pool.getTempRelay(url), same(temp));
        temp.finishReplay.complete();
        await pumpEventQueue();

        expect(factory.lastChannel!.sentMessages, hasLength(1));
        expect(factory.lastChannel!.isClosed, isTrue);
        expect(pool.getTempRelay(url), isNull);
      },
    );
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
