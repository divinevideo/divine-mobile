// ABOUTME: Regression tests for NIP-42 state on a socket the transport dropped
// ABOUTME: and reconnects on its own, without passing through Relay.connect.

import 'dart:async';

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

    test('a remote close clears authed, so the self-healed socket has to '
        'answer a fresh challenge', () async {
      addTearDown(() async {
        await relay.disconnect();
        relay.dispose();
      });
      expect(await relay.connect(), isTrue);
      markAuthenticated();

      // The manager's own reconnect follows this drop; nothing above it
      // calls Relay.connect or forceReconnect, which are where the flag was
      // reset before (#8992).
      await factory.lastChannel!.closeFromRemote();
      await pumpEventQueue();

      expect(relay.relayStatus.connected, equals(ClientConnected.disconnect));
      expect(relay.relayStatus.authed, isFalse);
      expect(
        relay.relayStatus.alwaysAuth,
        isTrue,
        reason: 'the relay is still known to gate on NIP-42',
      );
    });

    test('an EVENT published while a dropped auth-gated socket self-heals is '
        'held for the handshake, not queued for an unauthenticated '
        'replay', () async {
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

      // Parked frames are written only once the fresh socket's AUTH succeeds.
      // The other queue is flushed by onConnected before any challenge can
      // arrive, and a fire-and-forget EVENT refused there with auth-required
      // is never retried.
      expect(
        relay.pendingAuthedMessages.map((m) => m.first),
        equals(['EVENT']),
      );
      expect(relay.pendingMessages, isEmpty);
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
