// ABOUTME: NIP-46 signer keeps its kind-24133 subscription across reconnects.
// ABOUTME: 24133 is ephemeral, so an answer sent while no REQ is live is lost.

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip19/nip19.dart';
import 'package:nostr_sdk/nip46/nostr_remote_request.dart';
import 'package:nostr_sdk/nip46/nostr_remote_signer.dart';
import 'package:nostr_sdk/nip46/nostr_remote_signer_info.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:nostr_sdk/relay/relay.dart';
import 'package:nostr_sdk/relay/relay_mode.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:test/test.dart';

import '../support/test_relay_server.dart';

void main() {
  group(NostrRemoteSigner, () {
    group('subscription across reconnect (#8101)', () {
      late String bunkerPriv;
      late String userPub;
      late TestRelayServer server;
      late NostrRemoteSigner signer;

      setUp(() async {
        bunkerPriv = generatePrivateKey();
        userPub = getPublicKey(generatePrivateKey());
        server = await TestRelayServer.start();
        server.onEvent = (_, event) =>
            unawaited(_answerAsBunker(server, bunkerPriv, userPub, event));
        signer = NostrRemoteSigner(
          RelayMode.baseMode,
          NostrRemoteSignerInfo(
            remoteSignerPubkey: getPublicKey(bunkerPriv),
            relays: [server.url],
            nsec: Nip19.encodePrivateKey(generatePrivateKey()),
          ),
        );
        await signer.connect(sendConnectRequest: false);
        await _until(() => server.connections.single.reqs.isNotEmpty);
      });

      tearDown(() async {
        signer.close();
        await server.close();
      });

      Future<String?> requestPublicKey() => signer.sendAndWaitForResult(
        NostrRemoteRequest('get_public_key', []),
        timeout: 3,
      );

      bool relayConnected() =>
          signer.relays.single.relayStatus.connected ==
          ClientConnected.connected;

      test('answers on the first connection', () async {
        await expectLater(requestPublicKey(), completion(equals(userPub)));
      });

      test('re-subscribes a relay that drops while running', () async {
        await server.dropConnections();
        await _until(() => server.connections.length == 2 && relayConnected());

        await expectLater(requestPublicKey(), completion(equals(userPub)));
      });

      test('restores the subscription on resume after an idle pause', () async {
        signer.pause();
        await _until(() => server.openConnectionCount == 0);
        expect(server.connections, hasLength(1));

        signer.resume();
        await _until(
          () =>
              server.connections.length == 2 &&
              server.connections.last.reqs.isNotEmpty,
        );
        await expectLater(requestPublicKey(), completion(equals(userPub)));
      });

      test('re-subscribes the relay a paused request redials', () async {
        signer.pause();
        await signer.relays.single.disconnect();
        await _until(() => !relayConnected());

        await expectLater(requestPublicKey(), completion(equals(userPub)));
        // A second copy on one socket reaches an interactive bunker as a
        // second approval prompt.
        expect(server.connections.last.events, hasLength(1));
      });

      test('answers a paused request whose first redial is refused', () async {
        signer.pause();
        await signer.relays.single.disconnect();
        await _until(() => !relayConnected());
        server.rejectUpgrades = 1;

        // The transport's first backoff is 2 s; a stalled request times out.
        await expectLater(
          signer.sendAndWaitForResult(
            NostrRemoteRequest('get_public_key', []),
            timeout: 8,
          ),
          completion(equals(userPub)),
        );
      });

      test('answers a running request whose redial is refused after the '
          'signer stopped retrying', () async {
        // Drop from the server so the socket manager runs its own four
        // retries. Refuse all of them before making the explicit request.
        server.rejectUpgrades = 4;
        await server.dropConnections();
        await _until(
          () =>
              server.rejectUpgrades == 0 &&
              signer.relays.single.relayStatus.connected ==
                  ClientConnected.disconnect,
          // The transport backs off for 2 + 4 + 8 + 8 seconds.
          timeout: const Duration(seconds: 26),
        );
        server.rejectUpgrades = 1;

        // The transport's first backoff is 2 s; a stalled request times out.
        await expectLater(
          signer.sendAndWaitForResult(
            NostrRemoteRequest('get_public_key', []),
            timeout: 8,
          ),
          completion(equals(userPub)),
        );
      }, timeout: const Timeout(Duration(seconds: 60)));

      test(
        'writes a request made mid-reconnect once, behind the REQ',
        () async {
          // A copy written ahead of its socket's REQ is never answered: the
          // bunker's answer would reach no subscription.
          server.onEvent = (connection, event) {
            if (connection.reqs.isEmpty) return;
            unawaited(_answerAsBunker(server, bunkerPriv, userPub, event));
          };
          server.upgradeDelay = const Duration(milliseconds: 500);
          await server.dropConnections();
          await _until(
            () =>
                signer.relays.single.relayStatus.connected ==
                ClientConnected.connecting,
          );

          await expectLater(
            signer.sendAndWaitForResult(
              NostrRemoteRequest('get_public_key', []),
              timeout: 5,
            ),
            completion(equals(userPub)),
          );

          final fresh = server.connections.last.messages.map((m) => m.first);
          expect(fresh.where((type) => type == 'EVENT'), hasLength(1));
          expect(
            fresh.toList().indexOf('REQ'),
            lessThan(fresh.toList().indexOf('EVENT')),
          );
        },
      );

      test(
        'holds pending requests on a reconnected socket until its inbox EOSE',
        () async {
          server.onEvent = (connection, event) {};
          signer
              .sendAndWaitForResult(
                NostrRemoteRequest('get_public_key', []),
                timeout: 10,
              )
              .ignore();
          await _until(() => server.connections.single.events.isNotEmpty);

          server.holdEose = true;
          await server.dropConnections();
          await _until(
            () =>
                server.connections.length == 2 &&
                server.connections.last.reqs.isNotEmpty &&
                relayConnected(),
            timeout: const Duration(seconds: 10),
          );
          final fresh = server.connections.last;

          // An unrelated EOSE must not unlock pending requests either.
          server.push(['EOSE', 'unrelated-sub']);
          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(fresh.events, isEmpty);

          server.releaseEose();
          await _until(() => fresh.events.isNotEmpty);
          expect(fresh.events, hasLength(1));
          expect(fresh.events.single, server.connections.first.events.single);

          // A duplicate EOSE on the same socket must not write a second copy.
          server.push(['EOSE', fresh.reqs.single[1]]);
          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(fresh.events, hasLength(1));
        },
      );

      test('writes a request sent before EOSE once on that socket', () async {
        // The bunker stays silent, so every request stays pending until EOSE
        // confirms the inbox subscription is live on the new socket.
        server.onEvent = (connection, event) {};
        void send() => signer
            .sendAndWaitForResult(
              NostrRemoteRequest('get_public_key', []),
              timeout: 10,
            )
            .ignore();

        send(); // R1, on the socket about to drop: EOSE must re-send it.
        await _until(() => server.connections.single.events.isNotEmpty);
        server.holdEose = true;
        await server.dropConnections();
        await _until(
          () =>
              server.connections.length == 2 &&
              server.connections.last.reqs.isNotEmpty &&
              relayConnected(),
          timeout: const Duration(seconds: 10),
        );
        final fresh = server.connections.last;

        send(); // R2: after this socket's REQ, before its EOSE.
        await _until(() => signer.callbacks.length == 2);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(fresh.events, isEmpty);

        server.releaseEose();
        await _until(() => fresh.events.length >= 2);
        send(); // R3 lands behind everything the EOSE flush wrote.
        await _until(() => fresh.events.length >= 3);

        final ids = [
          for (final frame in fresh.events)
            (frame[1] as Map<String, dynamic>)['id'],
        ];
        expect(ids, hasLength(3));
        expect(ids.toSet(), hasLength(ids.length));
      });

      test('re-sends a request whose answer was lost in the drop', () async {
        var answer = false;
        server.onEvent = (_, event) {
          if (answer) {
            unawaited(_answerAsBunker(server, bunkerPriv, userPub, event));
          }
        };
        final pending = signer.sendAndWaitForResult(
          NostrRemoteRequest('get_public_key', []),
          timeout: 10,
        );
        final pendingCheck = expectLater(pending, completion(equals(userPub)));
        await _until(() => server.connections.single.events.isNotEmpty);
        signer.pause();
        expect(server.openConnectionCount, 1);

        answer = true;
        await server.dropConnections();
        await pendingCheck;

        expect(signer.isPaused, isTrue);
        expect(server.connections, hasLength(2));
        final replay = server.connections.last;
        expect(replay.messages.map((frame) => frame.first), ['REQ', 'EVENT']);
        expect(replay.events.single, server.connections.first.events.single);
        await _until(() => server.openConnectionCount == 0);
      });
    });
    group('subscription window (#8101)', () {
      late String bunkerPriv;
      late String userPub;
      late TestRelayServer server;
      late DateTime start;
      late DateTime now;
      late DateTime answeredAt;

      setUp(() async {
        bunkerPriv = generatePrivateKey();
        userPub = getPublicKey(generatePrivateKey());
        start = DateTime.now();
        now = start;
        answeredAt = start;
        server = await TestRelayServer.start();
        server.onEvent = (_, event) => unawaited(
          _answerAsBunker(
            server,
            bunkerPriv,
            userPub,
            event,
            createdAt: answeredAt,
          ),
        );
      });

      tearDown(() => server.close());

      test('accepts an answer after the bunker clock moves back', () async {
        await withClock(Clock(() => now), () async {
          final signer = NostrRemoteSigner(
            RelayMode.baseMode,
            NostrRemoteSignerInfo(
              remoteSignerPubkey: getPublicKey(bunkerPriv),
              relays: [server.url],
              nsec: Nip19.encodePrivateKey(generatePrivateKey()),
            ),
          );
          addTearDown(signer.close);
          Future<String?> requestPublicKey() => signer.sendAndWaitForResult(
            NostrRemoteRequest('get_public_key', []),
            timeout: 3,
          );
          await signer.connect(sendConnectRequest: false);
          await _until(() => server.connections.single.reqs.isNotEmpty);

          now = start.add(const Duration(seconds: 100));
          answeredAt = start.add(const Duration(seconds: 50));
          await expectLater(requestPublicKey(), completion(equals(userPub)));
          await server.dropConnections();
          await _until(
            () =>
                server.connections.length == 2 &&
                server.connections.last.reqs.isNotEmpty,
          );

          // The bunker's clock is corrected 45 s back after its last answer.
          answeredAt = start.add(const Duration(seconds: 5));
          await expectLater(requestPublicKey(), completion(equals(userPub)));
        });
      });
    });

    group('socket transition edge cases (#11603)', () {
      Future<Event> buildBunkerReply(
        String bunkerPriv,
        String userPub,
        Map<String, dynamic> requestEventJson,
      ) async {
        final request = Event.fromJson(requestEventJson);
        final bunker = LocalNostrSigner(bunkerPriv);
        final plaintext = await bunker.nip44Decrypt(
          request.pubkey,
          request.content,
        );
        final id = (jsonDecode(plaintext!) as Map<String, dynamic>)['id'];
        final ciphertext = await bunker.nip44Encrypt(
          request.pubkey,
          jsonEncode({'id': id, 'result': userPub}),
        );
        return Event(getPublicKey(bunkerPriv), EventKind.nostrRemoteSigning, [
          ['p', request.pubkey],
        ], ciphertext!)..sign(bunkerPriv);
      }

      test('clears socket readiness across drop and redial before onConnected '
          'bumps generation', () async {
        final bunkerPriv = generatePrivateKey();
        final bunkerPub = getPublicKey(bunkerPriv);
        final userPub = getPublicKey(generatePrivateKey());
        late _ControllableRelay relay;
        final signer = NostrRemoteSigner(
          RelayMode.baseMode,
          NostrRemoteSignerInfo(
            remoteSignerPubkey: bunkerPub,
            relays: const ['wss://controllable.example'],
            nsec: Nip19.encodePrivateKey(generatePrivateKey()),
          ),
          relayFactory: (url, status) =>
              relay = _ControllableRelay(url, status),
        );
        addTearDown(signer.close);

        await signer.connect(sendConnectRequest: false);
        final firstGeneration = relay.connectionGeneration;
        final subId = relay.sentReqs.single[1] as String;
        await signer.onMessage(relay, ['EOSE', subId]);

        // Simulate a drop where status flips to disconnect without firing
        // relayStatusCallback yet, then start a redial that pauses right
        // after doConnect() marks connected — before Relay.onConnected()
        // increments connectionGeneration and writes Socket 2's REQ.
        relay.relayStatus.connected = ClientConnected.disconnect;
        final reachedConnected = Completer<void>();
        final releaseDoConnect = Completer<void>();
        relay
          ..onDoConnectMarkedConnected = reachedConnected
          ..holdDoConnectAfterConnected = releaseDoConnect;

        final redial = signer.connect(sendConnectRequest: false);
        await reachedConnected.future;
        expect(relay.relayStatus.connected, ClientConnected.connected);
        expect(relay.connectionGeneration, firstGeneration);

        final pending = signer.sendAndWaitForResult(
          NostrRemoteRequest('get_public_key', []),
          timeout: 5,
        );
        await _until(() => signer.callbacks.length == 1);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          relay.sentEvents,
          isEmpty,
          reason:
              'stale readiness from socket 1 must not write ahead of REQ '
              'or before EOSE on socket 2',
        );

        releaseDoConnect.complete();
        await redial;
        await _until(() => relay.sentReqs.length == 2);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(relay.sentEvents, isEmpty);

        await signer.onMessage(relay, ['EOSE', subId]);
        await _until(() => relay.sentEvents.length == 1);
        expect(relay.sentFrames.map((f) => f.first), ['REQ', 'REQ', 'EVENT']);

        final reply = await buildBunkerReply(
          bunkerPriv,
          userPub,
          relay.sentEvents.single[1] as Map<String, dynamic>,
        );
        await signer.onMessage(relay, ['EVENT', subId, reply.toJson()]);
        expect(await pending, equals(userPub));
      });

      test('stops flushing pending requests on EOSE when socket drops and '
          'redials mid-flush before onConnected bumps generation', () async {
        final bunkerPriv = generatePrivateKey();
        final bunkerPub = getPublicKey(bunkerPriv);
        final userPub = getPublicKey(generatePrivateKey());
        late _ControllableRelay relay;
        final signer = NostrRemoteSigner(
          RelayMode.baseMode,
          NostrRemoteSignerInfo(
            remoteSignerPubkey: bunkerPub,
            relays: const ['wss://controllable.example'],
            nsec: Nip19.encodePrivateKey(generatePrivateKey()),
          ),
          relayFactory: (url, status) =>
              relay = _ControllableRelay(url, status),
        );
        addTearDown(signer.close);

        await signer.connect(sendConnectRequest: false);
        final firstGeneration = relay.connectionGeneration;
        final subId = relay.sentReqs.single[1] as String;

        // Queue two requests before Socket 1's EOSE so _onSubscriptionReady
        // flushes [R1, R2] in a loop.
        final firstPending = signer.sendAndWaitForResult(
          NostrRemoteRequest('get_public_key', []),
          timeout: 5,
        );
        final secondPending = signer.sendAndWaitForResult(
          NostrRemoteRequest('get_public_key', []),
          timeout: 5,
        );
        await _until(() => signer.callbacks.length == 2);

        // While R1's send() is awaiting on Socket 1, Socket 1 drops and
        // Socket 2 reaches connected inside doConnect() before
        // Relay.onConnected() bumps connectionGeneration or writes REQ.
        final reachedConnected = Completer<void>();
        final releaseDoConnect = Completer<void>();
        late Future<String?> redial;
        relay.beforeSendEvent = () async {
          relay.beforeSendEvent = null;
          relay.relayStatus.connected = ClientConnected.disconnect;
          relay.relayStatusCallback?.call();
          relay
            ..onDoConnectMarkedConnected = reachedConnected
            ..holdDoConnectAfterConnected = releaseDoConnect;
          redial = signer.connect(sendConnectRequest: false);
          await reachedConnected.future;
          expect(relay.relayStatus.connected, ClientConnected.connected);
          expect(relay.connectionGeneration, firstGeneration);
        };

        await signer.onMessage(relay, ['EOSE', subId]);

        // R1 was recorded as written on Socket 1; R2 must NOT have been
        // written onto Socket 2 ahead of its REQ / EOSE.
        expect(relay.sentEvents, hasLength(1));

        releaseDoConnect.complete();
        await redial;
        await _until(() => relay.sentReqs.length == 2);
        expect(relay.sentEvents, hasLength(1));

        // Once Socket 2's EOSE arrives, both R1 and R2 flush once on Socket 2.
        await signer.onMessage(relay, ['EOSE', subId]);
        await _until(() => relay.sentEvents.length == 3);
        expect(relay.sentFrames.map((f) => f.first), [
          'REQ',
          'EVENT',
          'REQ',
          'EVENT',
          'EVENT',
        ]);

        final socket2Events = relay.sentEvents.skip(1).toList();
        final socket2Ids = socket2Events
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
            .toSet();
        expect(socket2Ids, hasLength(2));

        for (final frame in socket2Events) {
          final reply = await buildBunkerReply(
            bunkerPriv,
            userPub,
            frame[1] as Map<String, dynamic>,
          );
          await signer.onMessage(relay, ['EVENT', subId, reply.toJson()]);
        }
        expect(await firstPending, equals(userPub));
        expect(await secondPending, equals(userPub));
      });

      test(
        'keeps a healthy relay ready when a request expires at write time',
        () async {
          var now = DateTime.utc(2026);
          await withClock(Clock(() => now), () async {
            final bunkerPriv = generatePrivateKey();
            final bunkerPub = getPublicKey(bunkerPriv);
            final userPub = getPublicKey(generatePrivateKey());
            late _ControllableRelay relay;
            final signer = NostrRemoteSigner(
              RelayMode.baseMode,
              NostrRemoteSignerInfo(
                remoteSignerPubkey: bunkerPub,
                relays: const ['wss://controllable.example'],
                nsec: Nip19.encodePrivateKey(generatePrivateKey()),
              ),
              relayFactory: (url, status) =>
                  relay = _ControllableRelay(url, status),
            );
            addTearDown(signer.close);

            await signer.connect(sendConnectRequest: false);
            final subId = relay.sentReqs.single[1] as String;
            await signer.onMessage(relay, ['EOSE', subId]);
            expect(relay.connectCalls, 1);

            // Advance the clock past R1's deadline during relay.send so it
            // returns false for deadline expiry on a still-healthy socket.
            final expiredWriteChecked = Completer<void>();
            relay.beforeSendEvent = () async {
              relay.beforeSendEvent = null;
              now = now.add(const Duration(seconds: 2));
              expiredWriteChecked.complete();
            };

            final expired = signer.sendAndWaitForResult(
              NostrRemoteRequest('get_public_key', []),
              timeout: 1,
            );
            expired.ignore();
            await expiredWriteChecked.future;
            await Future<void>.delayed(const Duration(milliseconds: 50));

            expect(relay.connectCalls, 1);
            expect(relay.sentEvents, isEmpty);

            // A subsequent request must still write immediately on Socket 1
            // without requiring a reconnect or another EOSE.
            final followUp = signer.sendAndWaitForResult(
              NostrRemoteRequest('get_public_key', []),
              timeout: 5,
            );
            await _until(() => relay.sentEvents.length == 1);
            expect(relay.connectCalls, 1);

            final reply = await buildBunkerReply(
              bunkerPriv,
              userPub,
              relay.sentEvents.single[1] as Map<String, dynamic>,
            );
            await signer.onMessage(relay, ['EVENT', subId, reply.toJson()]);
            expect(await followUp, equals(userPub));
          });
        },
      );

      test(
        'redials when a direct write fails during disconnect status lag',
        () async {
          final bunkerPriv = generatePrivateKey();
          final bunkerPub = getPublicKey(bunkerPriv);
          final userPub = getPublicKey(generatePrivateKey());
          late _ControllableRelay relay;
          final signer = NostrRemoteSigner(
            RelayMode.baseMode,
            NostrRemoteSignerInfo(
              remoteSignerPubkey: bunkerPub,
              relays: const ['wss://controllable.example'],
              nsec: Nip19.encodePrivateKey(generatePrivateKey()),
            ),
            relayFactory: (url, status) =>
                relay = _ControllableRelay(url, status),
          );
          addTearDown(signer.close);

          await signer.connect(sendConnectRequest: false);
          final subId = relay.sentReqs.single[1] as String;
          await signer.onMessage(relay, ['EOSE', subId]);
          expect(relay.connectCalls, 1);

          // Simulate WebSocketConnectionManager transitioning to disconnected
          // synchronously (after self-heal exhaustion) while relayStatus still
          // lags at connected: the direct write returns false.
          relay.failNextSend = true;
          final pending = signer.sendAndWaitForResult(
            NostrRemoteRequest('get_public_key', []),
            timeout: 5,
          );

          await _until(
            () => relay.connectCalls == 2 && relay.sentReqs.length == 2,
          );
          expect(relay.sentEvents, isEmpty);

          await signer.onMessage(relay, ['EOSE', subId]);
          await _until(() => relay.sentEvents.length == 1);

          final reply = await buildBunkerReply(
            bunkerPriv,
            userPub,
            relay.sentEvents.single[1] as Map<String, dynamic>,
          );
          await signer.onMessage(relay, ['EVENT', subId, reply.toJson()]);
          expect(await pending, equals(userPub));
        },
      );

      test('ignores unrelated EOSE for isolate retry resets and recovers on '
          'explicit request', () async {
        final bunkerPriv = generatePrivateKey();
        final userPub = getPublicKey(generatePrivateKey());
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        server.onEvent = (_, event) =>
            unawaited(_answerAsBunker(server, bunkerPriv, userPub, event));

        final signer = NostrRemoteSigner(
          RelayMode.fastMode,
          NostrRemoteSignerInfo(
            remoteSignerPubkey: getPublicKey(bunkerPriv),
            relays: [server.url],
            nsec: Nip19.encodePrivateKey(generatePrivateKey()),
          ),
        );
        addTearDown(signer.close);

        await signer.connect(sendConnectRequest: false);
        await _until(() => server.connections.single.reqs.isNotEmpty);

        // Exhaust all 5 isolate reconnect retries (100+200+400+800+1600 ms).
        server.rejectUpgrades = 5;
        await server.dropConnections();
        await _until(
          () =>
              server.rejectUpgrades == 0 &&
              signer.relays.single.relayStatus.connected ==
                  ClientConnected.disconnect,
          timeout: const Duration(seconds: 10),
        );

        // An unrelated EOSE must not reset the isolate retry counter.
        final relay = signer.relays.single;
        await signer.onMessage(relay, ['EOSE', 'unrelated-sub']);
        relay.relayStatusCallback?.call();
        await Future<void>.delayed(const Duration(milliseconds: 250));
        expect(server.connectionCount, 1);

        // An explicit request resets isolate retries and recovers.
        await expectLater(
          signer.sendAndWaitForResult(
            NostrRemoteRequest('get_public_key', []),
            timeout: 8,
          ),
          completion(equals(userPub)),
        );
        expect(server.connectionCount, 2);
      });
    });
  });
}

class _ControllableRelay extends Relay {
  _ControllableRelay(super.url, super.relayStatus);

  int connectCalls = 0;
  bool failNextSend = false;
  Future<void> Function()? beforeSendEvent;
  Completer<void>? onDoConnectMarkedConnected;
  Completer<void>? holdDoConnectAfterConnected;

  final List<List<dynamic>> sentFrames = [];

  Iterable<List<dynamic>> get sentReqs =>
      sentFrames.where((frame) => frame.isNotEmpty && frame.first == 'REQ');

  Iterable<List<dynamic>> get sentEvents =>
      sentFrames.where((frame) => frame.isNotEmpty && frame.first == 'EVENT');

  @override
  Future<bool> doConnect() async {
    connectCalls++;
    relayStatus.connected = ClientConnected.connected;
    final signal = onDoConnectMarkedConnected;
    onDoConnectMarkedConnected = null;
    if (signal != null && !signal.isCompleted) {
      signal.complete();
    }
    final gate = holdDoConnectAfterConnected;
    holdDoConnectAfterConnected = null;
    if (gate != null) {
      await gate.future;
    }
    return true;
  }

  @override
  Future<void> disconnect() async {
    relayStatus.connected = ClientConnected.disconnect;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (failNextSend) {
      failNextSend = false;
      return false;
    }
    if (message.isNotEmpty && message.first == 'EVENT') {
      final hook = beforeSendEvent;
      if (hook != null) {
        await hook();
      }
    }
    if (deadline != null && !clock.now().isBefore(deadline)) {
      return false;
    }
    sentFrames.add(message);
    return true;
  }
}

/// Answers a kind-24133 request the way a bunker does: an encrypted response
/// to the client, published once and forwarded only to live subscribers.
Future<void> _answerAsBunker(
  TestRelayServer server,
  String bunkerPriv,
  String userPub,
  Map<String, dynamic> eventJson, {
  DateTime? createdAt,
}) async {
  final request = Event.fromJson(eventJson);
  if (request.kind != EventKind.nostrRemoteSigning) return;
  final bunker = LocalNostrSigner(bunkerPriv);
  final plaintext = await bunker.nip44Decrypt(request.pubkey, request.content);
  final id = (jsonDecode(plaintext!) as Map<String, dynamic>)['id'];
  final ciphertext = await bunker.nip44Encrypt(
    request.pubkey,
    jsonEncode({'id': id, 'result': userPub}),
  );
  final response = Event(
    getPublicKey(bunkerPriv),
    EventKind.nostrRemoteSigning,
    [
      ['p', request.pubkey],
    ],
    ciphertext!,
    createdAt: createdAt == null
        ? null
        : createdAt.millisecondsSinceEpoch ~/ 1000,
  )..sign(bunkerPriv);
  server.deliverToSubscribers(response.toJson());
}

Future<void> _until(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('condition not reached within $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
