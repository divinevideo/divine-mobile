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

      test('re-subscribes a relay that healed itself while paused', () async {
        signer.pause();
        await server.dropConnections();
        await _until(
          () => server.connections.length == 2 && relayConnected(),
          timeout: const Duration(seconds: 10),
        );
        signer.resume();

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
        // Five refused handshakes spend the signer's own retry budget.
        server.rejectUpgrades = 5;
        await signer.relays.single.disconnect();
        await _until(
          () =>
              server.rejectUpgrades == 0 &&
              signer.relays.single.relayStatus.connected ==
                  ClientConnected.disconnect,
          timeout: const Duration(seconds: 10),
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
      });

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

      test('writes a request sent before EOSE once on that socket', () async {
        // The bunker stays silent, so every request stays pending and is a
        // candidate for the EOSE re-send.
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
        );
        final fresh = server.connections.last;

        send(); // R2: after this socket's REQ, before its EOSE.
        await _until(() => fresh.events.isNotEmpty);
        server.releaseEose();
        await _until(() => fresh.events.length >= 2);
        send(); // R3 lands behind everything the EOSE re-send wrote.
        await _until(() => fresh.events.length >= 3);

        final ids = [
          for (final frame in fresh.events)
            (frame[1] as Map<String, dynamic>)['id'],
        ];
        expect(ids.toSet(), hasLength(ids.length));
      });

      test('re-sends a request whose answer was lost in the drop', () async {
        var answer = false;
        server.onEvent = (_, event) {
          if (answer) {
            unawaited(_answerAsBunker(server, bunkerPriv, userPub, event));
          }
        };
        signer.pause();
        final pending = signer.sendAndWaitForResult(
          NostrRemoteRequest('get_public_key', []),
          timeout: 10,
        );
        await _until(() => server.connections.single.events.isNotEmpty);

        answer = true;
        await server.dropConnections();
        await _until(
          () => server.connections.length == 2 && relayConnected(),
          timeout: const Duration(seconds: 10),
        );
        signer.resume();

        await expectLater(pending, completion(equals(userPub)));
        expect(server.connections.last.events, hasLength(1));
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
  });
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
