// ABOUTME: Regression tests for NIP-42 state on a socket the transport dropped
// ABOUTME: and reconnects on its own, without passing through Relay.connect,
// ABOUTME: and for a relay that challenges only when a read needs sign-in.

import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../support/fake_web_socket.dart';

void main() {
  group('RelayBase NIP-42 state across a dropped socket', () {
    const relayUrl = 'wss://relay.divine.video';
    const testPrivateKey =
        '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

    late FakeWebSocketChannelFactory factory;
    late RelayBase relay;

    setUp(() {
      factory = FakeWebSocketChannelFactory();
      relay = RelayBase(
        relayUrl,
        RelayStatus(relayUrl),
        channelFactory: factory,
      );
    });

    /// Records a completed handshake the way `RelayPool` does on `OK` for the
    /// AUTH event: the relay is known to challenge, and this socket answered.
    void markAuthenticated() {
      relay.relayStatus
        ..alwaysAuth = true
        ..authed = true;
    }

    test('a remote close clears both NIP-42 flags, so the self-healed socket '
        'starts unchallenged and unauthenticated', () async {
      addTearDown(() async {
        await relay.disconnect();
        relay.dispose();
      });
      expect(await relay.connect(), isTrue);
      markAuthenticated();

      // The manager's own reconnect follows this drop; nothing above it
      // calls Relay.connect or forceReconnect, which are where the flags were
      // reset before (#8992).
      await factory.lastChannel!.closeFromRemote();
      await pumpEventQueue();

      expect(relay.relayStatus.connected, equals(ClientConnected.disconnect));
      expect(relay.relayStatus.authed, isFalse);
      expect(
        relay.relayStatus.alwaysAuth,
        isFalse,
        reason:
            'a relay may challenge only when a read needs sign-in, so the '
            'next socket is not known to gate until it challenges itself',
      );
    });

    test(
      'connect() on the live socket also forgets its NIP-42 state, so its '
      'writes stop waiting for a challenge the relay will not repeat',
      () async {
        addTearDown(() async {
          await relay.disconnect();
          relay.dispose();
        });
        expect(await relay.connect(), isTrue);
        final channel = factory.lastChannel;
        markAuthenticated();

        // doConnect reuses the open socket: no new channel is created.
        expect(await relay.connect(), isTrue);
        expect(factory.lastChannel, same(channel));

        expect(relay.relayStatus.authed, isFalse);
        expect(
          relay.relayStatus.alwaysAuth,
          isFalse,
          reason:
              'the relay will not challenge this socket again, so keeping '
              'alwaysAuth would park every later write behind an AUTH that '
              'never comes',
        );
      },
    );

    test('an EVENT published while a dropped socket self-heals is written to '
        'the new socket, and replayed after AUTH if that socket challenges '
        'and refuses it', () async {
      final signer = LocalNostrSigner(testPrivateKey);
      final nostr = Nostr(
        signer,
        [],
        (url) => RelayBase(url, RelayStatus(url)),
      );
      addTearDown(nostr.close);
      await nostr.refreshPublicKey();
      expect(await nostr.relayPool.add(relay), isTrue);
      markAuthenticated();

      await factory.lastChannel!.closeFromRemote();
      await pumpEventQueue();

      final event = Event(nostr.publicKey, EventKind.textNote, [], 'hello');
      await nostr.sendEvent(event);
      expect(relay.pendingAuthedMessages, isEmpty);
      expect(
        relay.pendingMessages.map((m) => m.first),
        equals(['EVENT']),
        reason:
            'nothing is known about the next socket, so the frame waits '
            'for it like any other write made while the relay is down',
      );

      expect(await relay.forceReconnect(), isTrue);
      await pumpEventQueue();
      final socket = factory.lastChannel!;
      expect(_sentEventIds(socket), equals([event.id]));

      socket
        ..simulateMessage(jsonEncode(['AUTH', 'challenge-2']))
        ..simulateMessage(
          jsonEncode(['OK', event.id, false, 'auth-required: sign in']),
        );
      await pumpEventQueue();
      socket.simulateMessage(
        jsonEncode(['OK', _authEventIdSentOn(socket), true, '']),
      );
      await pumpEventQueue();

      expect(
        _sentEventIds(socket),
        equals([event.id, event.id]),
        reason: 'the refused write is replayed once, after AUTH succeeds',
      );
      expect(relay.pendingMessages, isEmpty);
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test(
      'doConnect returning false after dispose does not call onError',
      () async {
        final readyGate = Completer<void>();
        final gatedFactory = FakeWebSocketChannelFactory(
          readyFutureFactory: () => readyGate.future,
        );
        final gatedRelay = RelayBase(
          relayUrl,
          RelayStatus(relayUrl),
          channelFactory: gatedFactory,
        );

        final connecting = gatedRelay.doConnect();
        await pumpEventQueue();
        expect(gatedRelay.isSocketConnecting, isTrue);

        gatedRelay.dispose();
        readyGate.complete();

        expect(await connecting, isFalse);
        expect(gatedRelay.relayStatus.error, isZero);
        expect(gatedRelay.relayStatus.connected, ClientConnected.disconnect);
      },
    );

    test('a superseded handshake resolving mid-reconnect does not duplicate '
        'onConnected or saved REQs', () async {
      final firstGate = Completer<void>();
      final secondGate = Completer<void>();
      var dials = 0;
      final gatedFactory = FakeWebSocketChannelFactory(
        readyFutureFactory: () =>
            (++dials == 1 ? firstGate : secondGate).future,
      );
      final diagnostics = <RelayDiagnostic>[];
      final gatedRelay =
          RelayBase(
            relayUrl,
            RelayStatus(relayUrl),
            channelFactory: gatedFactory,
            diagnosticsSink: diagnostics.add,
          )..saveSubscription(
            Subscription(
              [
                {
                  'kinds': [24133],
                },
              ],
              (_) {},
              id: 'inbox',
            ),
          );
      addTearDown(() async {
        await gatedRelay.disconnect();
        gatedRelay.dispose();
      });

      final first = gatedRelay.connect();
      await pumpEventQueue();
      expect(dials, 1);

      // Disconnect mid-handshake (e.g. pause) and immediately start a new
      // connect (e.g. resume) while the superseded handshake is still parked.
      await gatedRelay.disconnect();
      final second = gatedRelay.connect();
      await pumpEventQueue();
      expect(dials, 2);

      // Superseded handshake settles before the replacement connects.
      firstGate.complete();
      expect(await first, isFalse);

      secondGate.complete();
      expect(await second, isTrue);
      await pumpEventQueue();

      expect(
        gatedFactory.lastChannel!.sentMessages,
        hasLength(1),
        reason:
            'saved REQ must be written once, not by both connect() and '
            'stateStream-reconnect',
      );
      expect(
        diagnostics.where(
          (d) => d.site == RelayDiagnosticSite.subscriptionReplay,
        ),
        hasLength(1),
        reason: 'onConnected must run exactly once for the replacement socket',
      );
    });

    test('a stalled doConnect superseded by disconnect and forceReconnect '
        'does not suppress onConnected on the replacement socket', () async {
      final stalledGate = Completer<void>();
      var dials = 0;
      final gatedFactory = FakeWebSocketChannelFactory(
        readyFutureFactory: () =>
            ++dials == 1 ? stalledGate.future : Future<void>.value(),
      );
      final diagnostics = <RelayDiagnostic>[];
      final gatedRelay =
          RelayBase(
            relayUrl,
            RelayStatus(relayUrl),
            channelFactory: gatedFactory,
            diagnosticsSink: diagnostics.add,
          )..saveSubscription(
            Subscription(
              [
                {
                  'kinds': [24133],
                },
              ],
              (_) {},
              id: 'inbox',
            ),
          );
      addTearDown(() async {
        await gatedRelay.disconnect();
        gatedRelay.dispose();
      });

      final stalled = gatedRelay.connect();
      await pumpEventQueue();
      expect(dials, 1);

      // Supersede the stalled handshake with disconnect + forceReconnect while
      // Call 1 is still parked on stalledGate.
      await gatedRelay.disconnect();
      expect(await gatedRelay.forceReconnect(), isTrue);
      await pumpEventQueue();

      expect(dials, 2);
      expect(
        gatedFactory.lastChannel!.sentMessages,
        hasLength(1),
        reason:
            'forceReconnect must run onConnected via stateStream-reconnect '
            'even while the superseded connect() is still parked',
      );
      expect(
        diagnostics.where(
          (d) => d.site == RelayDiagnosticSite.subscriptionReplay,
        ),
        hasLength(1),
      );

      stalledGate.complete();
      expect(await stalled, isFalse);
      await pumpEventQueue();
      expect(gatedFactory.lastChannel!.sentMessages, hasLength(1));
    });

    test(
      'disconnect during connect resumption makes doConnect return false, '
      'keeps status disconnected, and suppresses stale onConnected',
      () async {
        final readyGate = Completer<void>();
        final gatedFactory = FakeWebSocketChannelFactory(
          readyFutureFactory: () => readyGate.future,
        );
        final diagnostics = <RelayDiagnostic>[];
        final observedStatuses = <int>[];
        var disconnectedOnConnect = false;
        late final RelayBase gatedRelay;
        gatedRelay =
            RelayBase(
              relayUrl,
              RelayStatus(relayUrl),
              channelFactory: gatedFactory,
              diagnosticsSink: (diagnostic) {
                diagnostics.add(diagnostic);
                if (!disconnectedOnConnect &&
                    diagnostic.message == 'Connected to $relayUrl') {
                  disconnectedOnConnect = true;
                  unawaited(gatedRelay.disconnect());
                }
              },
            )..saveSubscription(
              Subscription(
                [
                  {
                    'kinds': [24133],
                  },
                ],
                (_) {},
                id: 'inbox',
              ),
            );
        gatedRelay.relayStatusCallback = () {
          observedStatuses.add(gatedRelay.relayStatus.connected);
        };
        addTearDown(gatedRelay.dispose);

        final connecting = gatedRelay.doConnect();
        await pumpEventQueue();
        readyGate.complete();

        expect(await connecting, isFalse);
        await pumpEventQueue();
        expect(disconnectedOnConnect, isTrue);
        expect(gatedRelay.relayStatus.connected, ClientConnected.disconnect);
        expect(gatedRelay.connectionGeneration, isZero);
        expect(
          diagnostics.where(
            (d) => d.site == RelayDiagnosticSite.subscriptionReplay,
          ),
          isEmpty,
        );
        expect(gatedRelay.pendingMessages, isEmpty);
        expect(observedStatuses, isNot(contains(ClientConnected.connected)));
        expect(gatedFactory.lastChannel!.sentMessages, isEmpty);
      },
    );

    test('forceReconnect during connect resumption does not replay onto the '
        'closing socket before the replacement connects', () async {
      final firstGate = Completer<void>();
      final secondGate = Completer<void>();
      var dials = 0;
      final gatedFactory = FakeWebSocketChannelFactory(
        readyFutureFactory: () =>
            (++dials == 1 ? firstGate : secondGate).future,
      );
      final diagnostics = <RelayDiagnostic>[];
      Future<bool>? forced;
      late final RelayBase gatedRelay;
      gatedRelay =
          RelayBase(
            relayUrl,
            RelayStatus(relayUrl),
            channelFactory: gatedFactory,
            diagnosticsSink: (diagnostic) {
              diagnostics.add(diagnostic);
              if (forced == null &&
                  diagnostic.message == 'Connected to $relayUrl') {
                forced = gatedRelay.forceReconnect();
              }
            },
          )..saveSubscription(
            Subscription(
              [
                {
                  'kinds': [24133],
                },
              ],
              (_) {},
              id: 'inbox',
            ),
          );
      addTearDown(() async {
        await gatedRelay.disconnect();
        gatedRelay.dispose();
      });

      final initial = gatedRelay.connect();
      await pumpEventQueue();
      expect(dials, 1);

      // Complete socket 1's handshake so forceReconnect triggers before
      // doConnect() resumes or stateStream delivers socket 1's connected event.
      firstGate.complete();
      expect(await initial, isFalse);
      await pumpEventQueue();

      expect(dials, 2);
      final closingChannel = gatedFactory.createdChannels.first;
      final replacementChannel = gatedFactory.createdChannels.last;
      expect(
        closingChannel.sentMessages,
        isEmpty,
        reason:
            'stale connected event must not trigger onConnected on the '
            'closing socket',
      );
      expect(
        diagnostics.where(
          (d) => d.site == RelayDiagnosticSite.subscriptionReplay,
        ),
        isEmpty,
      );

      // Now let the replacement socket connect and verify exactly one replay.
      secondGate.complete();
      expect(await forced!, isTrue);
      await pumpEventQueue();

      expect(closingChannel.sentMessages, isEmpty);
      expect(replacementChannel.sentMessages, hasLength(1));
      expect(
        diagnostics.where(
          (d) => d.site == RelayDiagnosticSite.subscriptionReplay,
        ),
        hasLength(1),
      );
    });

    test('immediate remote close during connect resumption makes doConnect '
        'return false without onConnected', () async {
      final readyGate = Completer<void>();
      late _SyncCloseWebSocketChannel syncChannel;
      final diagnostics = <RelayDiagnostic>[];
      var droppedOnConnect = false;
      final gatedRelay =
          RelayBase(
            relayUrl,
            RelayStatus(relayUrl),
            channelFactory: _SingleChannelFactory(
              () => syncChannel = _SyncCloseWebSocketChannel(readyGate.future),
            ),
            diagnosticsSink: (diagnostic) {
              diagnostics.add(diagnostic);
              if (!droppedOnConnect &&
                  diagnostic.message == 'Connected to $relayUrl') {
                droppedOnConnect = true;
                // Sync controller delivers onDone immediately, before
                // RelayBase.doConnect() resumes with result == true.
                unawaited(syncChannel.closeFromRemote());
              }
            },
          )..saveSubscription(
            Subscription(
              [
                {
                  'kinds': [24133],
                },
              ],
              (_) {},
              id: 'inbox',
            ),
          );
      addTearDown(() async {
        await gatedRelay.disconnect();
        gatedRelay.dispose();
      });

      final connecting = gatedRelay.connect();
      await pumpEventQueue();
      readyGate.complete();

      expect(await connecting, isFalse);
      await pumpEventQueue();
      expect(droppedOnConnect, isTrue);
      expect(gatedRelay.relayStatus.connected, ClientConnected.disconnect);
      expect(gatedRelay.connectionGeneration, isZero);
      expect(
        diagnostics.where(
          (d) => d.site == RelayDiagnosticSite.subscriptionReplay,
        ),
        isEmpty,
      );
      expect(syncChannel.sentMessages, isEmpty);
    });
  });

  group('RelayPool NIP-42 challenge state belongs to one socket', () {
    const relayUrl = 'wss://relay.divine.video';
    const testPrivateKey =
        '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

    late FakeWebSocketChannelFactory factory;
    late RelayBase relay;
    late Nostr nostr;

    setUp(() async {
      factory = FakeWebSocketChannelFactory();
      relay = RelayBase(
        relayUrl,
        RelayStatus(relayUrl),
        channelFactory: factory,
      );
      nostr = Nostr(
        LocalNostrSigner(testPrivateKey),
        [],
        (url) => RelayBase(url, RelayStatus(url)),
      );
      addTearDown(nostr.close);
      await nostr.refreshPublicKey();
      expect(await nostr.relayPool.add(relay), isTrue);
    });

    List<dynamic> giftWrap(String id) => [
      'EVENT',
      {'id': id, 'kind': EventKind.giftWrap},
    ];

    /// Challenges [socket]; when [answer] is set, the relay also accepts the
    /// AUTH we send back, otherwise the handshake stays outstanding.
    Future<void> challenge(
      FakeWebSocketChannel socket,
      String challenge, {
      bool answer = true,
    }) async {
      socket.simulateMessage(jsonEncode(['AUTH', challenge]));
      await pumpEventQueue();
      if (!answer) return;
      socket.simulateMessage(
        jsonEncode(['OK', _authEventIdSentOn(socket), true, '']),
      );
      await pumpEventQueue();
    }

    /// The relay drops the current socket.
    Future<void> dropSocket() async {
      await factory.lastChannel!.closeFromRemote();
      await pumpEventQueue();
      expect(relay.relayStatus.connected, equals(ClientConnected.disconnect));
    }

    /// Opens the next socket on the same relay object, without going through
    /// [Relay.connect], the way the connection manager's own redial does.
    Future<FakeWebSocketChannel> reopenSocket() async {
      final dials = factory.createdChannels.length;
      expect(await relay.forceReconnect(), isTrue);
      await pumpEventQueue();
      expect(factory.createdChannels, hasLength(dials + 1));
      expect(relay.relayStatus.connected, equals(ClientConnected.connected));
      return factory.lastChannel!;
    }

    test('a fire-and-forget publish goes out on a reconnected socket that the '
        'relay never challenges', () async {
      await challenge(factory.lastChannel!, 'challenge-1');
      expect(relay.relayStatus.authed, isTrue);

      await dropSocket();
      final second = await reopenSocket();
      final eventId = 'a' * 64;
      expect(await nostr.relayPool.send(giftWrap(eventId)), isTrue);
      await pumpEventQueue();

      expect(
        _sentEventIds(second),
        equals([eventId]),
        reason:
            'a relay that challenges only reads never challenges this '
            'socket, so holding the write for AUTH strands it',
      );
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test('a one-shot query that settled while the socket was down sends no '
        'REQ on the reconnected socket', () async {
      await challenge(factory.lastChannel!, 'challenge-1');
      await dropSocket();

      final result = await nostr.queryEventsDetailed([
        {
          'kinds': [EventKind.giftWrap],
        },
      ], timeout: const Duration(milliseconds: 200));
      expect(result.events, isEmpty);
      expect(
        relay.pendingMessages.where((frame) => frame.first == 'REQ'),
        isEmpty,
        reason:
            'nothing saved the query, so a queued REQ would outlive its '
            'caller and no EOSE could ever CLOSE it',
      );

      final second = await reopenSocket();
      expect(_reqSubIds(second), isEmpty);
    });

    test('writes held behind the previous socket\'s unfinished handshake go '
        'out once each, in order, on a reconnected socket that is never '
        'challenged', () async {
      final first = factory.lastChannel!;
      await challenge(first, 'challenge-1', answer: false);
      final heldId = '1' * 64;
      expect(await nostr.relayPool.send(giftWrap(heldId)), isTrue);
      expect(_sentEventIds(first), isEmpty);

      await dropSocket();
      final whileDownId = '2' * 64;
      expect(await nostr.relayPool.send(giftWrap(whileDownId)), isTrue);

      final second = await reopenSocket();
      final afterId = '3' * 64;
      expect(await nostr.relayPool.send(giftWrap(afterId)), isTrue);
      await pumpEventQueue();

      // Each write is released by the relay's answer to the one before it.
      for (final id in [heldId, whileDownId, afterId]) {
        expect(_sentEventIds(second).last, equals(id));
        second.simulateMessage(jsonEncode(['OK', id, true, '']));
        await pumpEventQueue();
      }

      expect(_sentEventIds(first), isEmpty);
      expect(_sentEventIds(second), equals([heldId, whileDownId, afterId]));
      expect(relay.pendingAuthedMessages, isEmpty);
      expect(relay.pendingMessages, isEmpty);
    });

    test('a challenge on the reconnected socket still holds a publish for '
        'AUTH, then sends it and replays the subscription', () async {
      await challenge(factory.lastChannel!, 'challenge-1');
      final subId = nostr.subscribe([
        {
          'kinds': [EventKind.giftWrap],
        },
      ], (_) {});
      await pumpEventQueue();

      await dropSocket();
      final second = await reopenSocket();
      expect(_reqCount(second, subId), equals(1));
      await challenge(second, 'challenge-2', answer: false);
      expect(relay.relayStatus.alwaysAuth, isTrue);

      final eventId = 'b' * 64;
      expect(await nostr.relayPool.send(giftWrap(eventId)), isTrue);
      await pumpEventQueue();
      expect(_sentEventIds(second), isEmpty);
      expect(relay.pendingAuthedMessages, hasLength(1));

      second.simulateMessage(
        jsonEncode(['OK', _authEventIdSentOn(second), true, '']),
      );
      await pumpEventQueue();

      expect(relay.relayStatus.authed, isTrue);
      expect(_sentEventIds(second), equals([eventId]));
      expect(relay.pendingAuthedMessages, isEmpty);
      expect(
        _reqCount(second, subId),
        equals(2),
        reason: 'the subscription is sent again once the socket is signed in',
      );
    });

    group('when the relay challenges only as it refuses a read', () {
      test('answers the challenge and re-sends a refused subscription after '
          'AUTH succeeds', () async {
        final socket = factory.lastChannel!;
        expect(relay.relayStatus.alwaysAuth, isFalse);
        String? closedReason;
        final subId = nostr.subscribe(
          [
            {
              'kinds': [EventKind.giftWrap],
            },
          ],
          (_) {},
          onClosed: (reason) => closedReason = reason,
        );
        await pumpEventQueue();
        expect(_reqCount(socket, subId), equals(1));

        socket
          ..simulateMessage(jsonEncode(['AUTH', 'on-demand']))
          ..simulateMessage(
            jsonEncode(['CLOSED', subId, 'auth-required: sign in to read']),
          );
        await pumpEventQueue();

        expect(closedReason, isNull);
        expect(relay.hasSubscriptionById(subId), isTrue);
        expect(_reqCount(socket, subId), equals(1));

        socket.simulateMessage(
          jsonEncode(['OK', _authEventIdSentOn(socket), true, '']),
        );
        await pumpEventQueue();

        expect(relay.relayStatus.authed, isTrue);
        expect(_reqCount(socket, subId), equals(2));
        expect(closedReason, isNull);
      });

      test('answers the challenge and re-sends a refused one-shot query after '
          'AUTH succeeds', () async {
        final socket = factory.lastChannel!;
        final pending = nostr.queryEventsDetailed([
          {
            'kinds': [EventKind.giftWrap],
          },
        ], timeout: const Duration(seconds: 5));
        await pumpEventQueue();
        final subId = _reqSubIds(socket).single;

        socket
          ..simulateMessage(jsonEncode(['AUTH', 'on-demand']))
          ..simulateMessage(
            jsonEncode(['CLOSED', subId, 'auth-required: sign in to read']),
          );
        await pumpEventQueue();
        socket.simulateMessage(
          jsonEncode(['OK', _authEventIdSentOn(socket), true, '']),
        );
        await pumpEventQueue();

        expect(_reqCount(socket, subId), equals(2));
        socket.simulateMessage(jsonEncode(['EOSE', subId]));

        final result = await pending;
        expect(result.timedOut, isFalse);
      });
    });
  });

  group('RelayPool one-shot query sent while the socket is connecting', () {
    const relayUrl = 'wss://relay.divine.video';
    const testPrivateKey =
        '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

    test(
      'writes no REQ when the handshake finishes after the send gave up',
      () {
        fakeAsync((async) {
          final factory = FakeWebSocketChannelFactory();
          final relay = RelayBase(
            relayUrl,
            RelayStatus(relayUrl),
            channelFactory: factory,
          );
          final nostr = Nostr(
            LocalNostrSigner(testPrivateKey),
            [],
            (url) => RelayBase(url, RelayStatus(url)),
          );
          unawaited(nostr.relayPool.add(relay));
          async.flushMicrotasks();
          expect(
            relay.relayStatus.connected,
            equals(ClientConnected.connected),
          );
          final firstSocket = factory.lastChannel!;

          final handshake = Completer<void>();
          factory.readyFutureFactory = () => handshake.future;
          unawaited(relay.forceReconnect());
          async.flushMicrotasks();
          expect(relay.isSocketConnecting, isTrue);

          String? subId;
          unawaited(
            nostr.relayPool
                .query([
                  {
                    'kinds': [EventKind.giftWrap],
                  },
                ], (_) {})
                .then((result) {
                  subId = result.id;
                  expect(
                    result.sentTo,
                    isEmpty,
                    reason:
                        'the socket was still connecting when the send '
                        'gave up, so the relay never took the REQ',
                  );
                }),
          );
          async.elapse(RelayPool.perRelaySendTimeout);
          expect(subId, isNotNull);

          // The handshake lands after the send gave up but well inside the
          // connection timeout, which an undeadlined send would still wait out.
          async.elapse(const Duration(seconds: 1));
          handshake.complete();
          async.flushMicrotasks();
          expect(
            relay.relayStatus.connected,
            equals(ClientConnected.connected),
          );

          final reconnected = [
            for (final channel in factory.createdChannels)
              if (!identical(channel, firstSocket)) channel,
          ];
          expect(reconnected, isNotEmpty);
          for (final socket in reconnected) {
            expect(
              _reqSubIds(socket),
              isEmpty,
              reason:
                  'nothing saved the query, so a late REQ would stay open '
                  'on the relay with no EOSE able to close it',
            );
          }

          nostr.close();
          async.flushMicrotasks();
        });
      },
    );
  });
}

List<List<dynamic>> _sentFrames(FakeWebSocketChannel socket) => [
  for (final raw in socket.sentMessages) jsonDecode(raw as String) as List,
];

List<String> _sentEventIds(FakeWebSocketChannel socket) => [
  for (final frame in _sentFrames(socket))
    if (frame.first == 'EVENT')
      (frame[1] as Map<String, dynamic>)['id'] as String,
];

List<String> _reqSubIds(FakeWebSocketChannel socket) => [
  for (final frame in _sentFrames(socket))
    if (frame.first == 'REQ') frame[1] as String,
];

int _reqCount(FakeWebSocketChannel socket, String subId) =>
    _reqSubIds(socket).where((id) => id == subId).length;

String _authEventIdSentOn(FakeWebSocketChannel socket) {
  final auth = _sentFrames(socket).lastWhere((frame) => frame.first == 'AUTH');
  return (auth[1] as Map<String, dynamic>)['id'] as String;
}

class _SingleChannelFactory implements WebSocketChannelFactory {
  _SingleChannelFactory(this._create);

  final WebSocketChannel Function() _create;

  @override
  WebSocketChannel create(Uri uri) => _create();
}

class _SyncCloseWebSocketChannel extends FakeWebSocketChannel {
  _SyncCloseWebSocketChannel(Future<void> readyFuture)
    : super(readyFuture: readyFuture);

  final StreamController<dynamic> _syncStream =
      StreamController<dynamic>.broadcast(sync: true);

  @override
  Stream<dynamic> get stream => _syncStream.stream;

  @override
  Future<void> closeFromRemote() => _syncStream.close();
}
