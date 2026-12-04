// ABOUTME: NostrRemoteSigner's side of the NostrSigner failure contract
// ABOUTME: (#8713): a bunker refusal and a closed signer throw, never null.

import 'dart:async';
import 'dart:convert';

import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip19/nip19.dart';
import 'package:nostr_sdk/nip46/nostr_remote_request.dart';
import 'package:nostr_sdk/nip46/nostr_remote_signer.dart';
import 'package:nostr_sdk/nip46/nostr_remote_signer_info.dart';
import 'package:nostr_sdk/relay/relay_base.dart';
import 'package:nostr_sdk/relay/relay_mode.dart';
import 'package:nostr_sdk/relay/relay_status.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/signer/signer_failure.dart';
import 'package:test/test.dart';

import '../support/test_relay_server.dart';

void main() {
  group('NostrRemoteSigner failure contract (#8713)', () {
    late String clientPriv;
    late String clientPub;
    late String bunkerPriv;
    late NostrRemoteSigner signer;

    setUp(() {
      clientPriv = generatePrivateKey();
      clientPub = getPublicKey(clientPriv);
      bunkerPriv = generatePrivateKey();
      signer = NostrRemoteSigner(
        RelayMode.baseMode,
        NostrRemoteSignerInfo(
          remoteSignerPubkey: getPublicKey(bunkerPriv),
          relays: const ['wss://relay.example.com'],
          nsec: Nip19.encodePrivateKey(clientPriv),
        ),
      );
      // The field connect() would assign; set it directly to avoid a socket.
      signer.localNostrSigner = LocalNostrSigner(clientPriv);
    });

    tearDown(() {
      signer.close();
    });

    RelayBase idleRelay() => RelayBase(
      'wss://relay.example.com',
      RelayStatus('wss://relay.example.com'),
    );

    /// A kind-24133 reply genuinely signed by the paired bunker.
    Future<Event> bunkerReply(Map<String, dynamic> payload) async {
      final ciphertext = await LocalNostrSigner(
        bunkerPriv,
      ).nip44Encrypt(clientPub, jsonEncode(payload));
      return Event(getPublicKey(bunkerPriv), EventKind.nostrRemoteSigning, [
        ['p', clientPub],
      ], ciphertext!)..sign(bunkerPriv);
    }

    Completer<String?> pending(String id) {
      final completer = Completer<String?>();
      signer.callbacks[id] = completer;
      return completer;
    }

    group('a bunker reply', () {
      test('carrying a result completes the request with it', () async {
        final request = pending('req-1');
        final reply = await bunkerReply({'id': 'req-1', 'result': 'plain'});

        await signer.onMessage(idleRelay(), ['EVENT', 'sub', reply.toJson()]);

        expect(await request.future, equals('plain'));
      });

      test('carrying only an error refuses the request', () async {
        final server = await TestRelayServer.start();
        addTearDown(() async {
          signer.close();
          await server.close();
        });
        final outbound = Completer<Event>();
        server.onEvent = (_, event) => outbound.complete(Event.fromJson(event));
        signer.info.relays = [server.url];
        await signer.connect(sendConnectRequest: false);

        final request = signer.nip44Decrypt(clientPub, 'ciphertext');
        request.ignore();
        final sent = await outbound.future.timeout(const Duration(seconds: 3));
        final rpc = await NostrRemoteRequest.decrypt(
          sent.content,
          LocalNostrSigner(bunkerPriv),
          clientPub,
        );
        final reply = await bunkerReply({
          'id': rpc!.id,
          'error': 'invalid payload length: 7',
        });

        expect(server.deliverToSubscribers(reply.toJson()), 1);
        await expectLater(
          request,
          throwsA(
            isA<SignerRequestRefusedException>()
                .having((e) => e.operation, 'operation', 'nip44_decrypt')
                .having((e) => e.reason, 'reason', 'invalid payload length: 7'),
          ),
        );
        expect(signer.callbacks, isEmpty);
      });

      test(
        'carrying an error beside an empty result refuses the request',
        () async {
          final request = pending('req-1');
          request.future.ignore();
          final reply = await bunkerReply({
            'id': 'req-1',
            'result': '',
            'error': 'denied',
          });

          await signer.onMessage(idleRelay(), ['EVENT', 'sub', reply.toJson()]);

          await expectLater(
            request.future,
            throwsA(isA<SignerRequestRefusedException>()),
          );
        },
      );

      // NIP-46 keys an error on the field's presence, so an empty error with
      // nothing else in the reply still answers the request.
      test('carrying only an empty error refuses the request', () async {
        final request = pending('req-1');
        request.future.ignore();
        final reply = await bunkerReply({'id': 'req-1', 'error': ''});

        await signer.onMessage(idleRelay(), ['EVENT', 'sub', reply.toJson()]);

        expect(request.isCompleted, isTrue);
        await expectLater(
          request.future,
          throwsA(
            isA<SignerRequestRefusedException>().having(
              (e) => e.reason,
              'reason',
              isNull,
            ),
          ),
        );
      });

      test('carrying an empty error beside a result completes with the '
          'result', () async {
        final request = pending('req-1');
        final reply = await bunkerReply({
          'id': 'req-1',
          'result': 'plain',
          'error': '',
        });

        await signer.onMessage(idleRelay(), ['EVENT', 'sub', reply.toJson()]);

        expect(await request.future, equals('plain'));
      });
    });

    group('a closed signer', () {
      final peer = getPublicKey(generatePrivateKey());

      test('throws from nip44Encrypt instead of returning null', () async {
        signer.close();

        await expectLater(
          signer.nip44Encrypt(peer, 'hello'),
          throwsA(isA<NostrRemoteSignerClosedException>()),
        );
      });

      test('throws from decrypt instead of returning null', () async {
        signer.close();

        await expectLater(
          signer.decrypt(peer, 'ciphertext'),
          throwsA(isA<NostrRemoteSignerClosedException>()),
        );
      });

      test('fails requests still in flight with the same exception', () async {
        final request = pending('req-1');
        request.future.ignore();

        signer.close();

        await expectLater(
          request.future,
          throwsA(isA<NostrRemoteSignerClosedException>()),
        );
      });
    });
  });
}
