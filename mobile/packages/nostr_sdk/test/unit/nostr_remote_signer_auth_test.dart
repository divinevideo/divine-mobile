// ABOUTME: Security tests for NostrRemoteSigner inbound sender authentication.
// ABOUTME: A kind-24133 response is acted on only if authored by the paired
// ABOUTME: remote signer and validly signed (#7339 auth_url, #7344 callbacks).

import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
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
  group('NostrRemoteSigner inbound sender authentication', () {
    late String clientPriv;
    late String clientPub;
    late String bunkerPriv;
    late String bunkerPub;
    late String attackerPriv;
    late NostrRemoteSigner signer;

    setUp(() {
      clientPriv = generatePrivateKey();
      clientPub = getPublicKey(clientPriv);
      bunkerPriv = generatePrivateKey();
      bunkerPub = getPublicKey(bunkerPriv);
      attackerPriv = generatePrivateKey();

      signer = NostrRemoteSigner(
        RelayMode.baseMode,
        NostrRemoteSignerInfo(
          remoteSignerPubkey: bunkerPub,
          relays: const ['wss://relay.example.com'],
          nsec: Nip19.encodePrivateKey(clientPriv),
        ),
      );
      // The field connect() would assign; set it directly to avoid any socket.
      signer.localNostrSigner = LocalNostrSigner(clientPriv);
    });

    tearDown(() {
      signer.close();
    });

    RelayBase idleRelay() => RelayBase(
      'wss://relay.example.com',
      RelayStatus('wss://relay.example.com'),
    );

    /// Builds a genuinely signed kind-24133 event whose NIP-44 payload the
    /// client can really decrypt (author = holder of [authorPriv]).
    Future<Event> buildResponse(
      String authorPriv, {
      required Map<String, dynamic> payload,
      String? sigOverride,
    }) async {
      final ciphertext = await LocalNostrSigner(
        authorPriv,
      ).nip44Encrypt(clientPub, jsonEncode(payload));
      final event = Event(
        getPublicKey(authorPriv),
        EventKind.nostrRemoteSigning,
        [
          ['p', clientPub],
        ],
        ciphertext!,
      );
      event.sign(authorPriv);
      if (sigOverride != null) event.sig = sigOverride;
      return event;
    }

    Map<String, dynamic> authUrlPayload(String id, String url) => {
      'id': id,
      'result': 'auth_url',
      'error': url,
    };

    // An auth challenge answers a request the client already sent, so its id
    // is present in `callbacks`. Register one so these tests isolate the
    // author/signature checks rather than the id-correlation gate.
    void registerPending(String id) {
      final completer = Completer<String?>();
      completer.future.ignore();
      signer.callbacks[id] = completer;
    }

    test(
      'malformed responses and uncorrelated challenge IDs stay out of logs',
      () async {
        const secret = 'synthetic-pairing-credential';
        final logs = <String>[];
        final remoteSigner = NostrRemoteSigner(
          RelayMode.baseMode,
          NostrRemoteSignerInfo(
            remoteSignerPubkey: bunkerPub,
            relays: const [],
            optionalSecret: secret,
            nsec: Nip19.encodePrivateKey(clientPriv),
          ),
          logger: logs.add,
        );
        addTearDown(remoteSigner.close);
        remoteSigner.localNostrSigner = LocalNostrSigner(clientPriv);
        final malformed = Event(
          bunkerPub,
          EventKind.nostrRemoteSigning,
          [
            ['p', clientPub],
          ],
          (await LocalNostrSigner(
            bunkerPriv,
          ).nip44Encrypt(clientPub, '{"result":"$secret"'))!,
        );
        malformed.sign(bunkerPriv);
        await remoteSigner.onMessage(idleRelay(), [
          'EVENT',
          'sub',
          malformed.toJson(),
        ]);
        expect(
          logs.any((line) => line.contains('failed to decrypt response')),
          isTrue,
        );
        for (final payload in [
          {'id': secret, 'result': 'auth_url'},
          authUrlPayload(secret, 'https://example.com/approval'),
        ]) {
          final response = await buildResponse(bunkerPriv, payload: payload);
          await remoteSigner.onMessage(idleRelay(), [
            'EVENT',
            'sub',
            response.toJson(),
          ]);
        }
        expect(
          logs.any(
            (line) => line.contains('ignoring auth challenge for unknown'),
          ),
          isTrue,
        );
        expect(logs.where((line) => line.contains(secret)), isEmpty);
      },
    );

    test('a verified response replay is not decrypted a second time', () async {
      final countingSigner = _CountingLocalSigner(clientPriv);
      signer.localNostrSigner = countingSigner;
      final callback = Completer<String?>();
      signer.callbacks['replay'] = callback;
      final event = await buildResponse(
        bunkerPriv,
        payload: {'id': 'replay', 'result': 'signed'},
      );

      final relay = idleRelay();
      final frame = ['EVENT', 'sub-1', event.toJson()];
      await signer.onMessage(relay, [
        'EVENT',
        'sub-1',
        {...event.toJson(), 'sig': ''},
      ]);
      await Future.wait([
        signer.onMessage(relay, frame),
        signer.onMessage(relay, frame),
      ]);

      expect(await callback.future, 'signed');
      expect(countingSigner.decryptions, 1);
    });

    test(
      'reconnect restores the response inbox before retrying a request',
      () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        signer.info.relays = [server.url];

        await signer.connect(sendConnectRequest: false);
        final request = NostrRemoteRequest('get_public_key', []);
        final result = signer.sendAndWaitForResult(request, timeout: 8);
        final resultCheck = expectLater(result, completion(bunkerPub));
        await _waitForRelayMessages(server, 2);

        await server.dropConnections();
        await _waitForRelayMessages(server, 4);

        expect(server.connectionCount, 2);
        expect(server.receivedMessages.map((m) => m[0]), [
          'REQ',
          'EVENT',
          'REQ',
          'EVENT',
        ]);
        expect(server.receivedMessages[2], server.receivedMessages[0]);
        expect(server.receivedMessages[3], server.receivedMessages[1]);
        final response = await buildResponse(
          bunkerPriv,
          payload: {'id': request.id, 'result': bunkerPub},
        );
        server.push([
          'EVENT',
          server.receivedMessages[2][1],
          response.toJson(),
        ]);
        await resultCheck;
      },
    );

    group('pause while a request awaits approval', () {
      // An approval happens in another app, so pause() lands while the
      // request is pending, and its ephemeral response is never stored.
      Future<NostrRemoteRequest> pendingRequest(
        TestRelayServer server, {
        int timeout = 8,
        void Function(Future<String?> result)? onResult,
      }) async {
        signer.info.relays = [server.url];
        await signer.connect(sendConnectRequest: false);
        final request = NostrRemoteRequest('get_public_key', []);
        final result = signer.sendAndWaitForResult(request, timeout: timeout);
        onResult?.call(result);
        await _waitForRelayMessages(server, 2);
        return request;
      }

      test('keeps the socket open and delivers the response', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        late Future<String?> result;
        final request = await pendingRequest(
          server,
          onResult: (r) => result = r,
        );

        signer.pause();
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(server.openConnectionCount, 1);

        final response = await buildResponse(
          bunkerPriv,
          payload: {'id': request.id, 'result': bunkerPub},
        );
        server.push([
          'EVENT',
          server.receivedMessages[0][1],
          response.toJson(),
        ]);

        expect(await result, bunkerPub);
      });

      test('closes the socket once the last response arrives', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        late Future<String?> result;
        final request = await pendingRequest(
          server,
          onResult: (r) => result = r,
        );

        signer.pause();
        final response = await buildResponse(
          bunkerPriv,
          payload: {'id': request.id, 'result': bunkerPub},
        );
        server.push([
          'EVENT',
          server.receivedMessages[0][1],
          response.toJson(),
        ]);
        await result;

        await _waitForOpenConnections(server, 0);
        expect(server.connectionCount, 1);
      });

      test('closes the socket once the last request times out', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        late Future<String?> result;
        await pendingRequest(server, timeout: 1, onResult: (r) => result = r);

        signer.pause();
        await expectLater(result, throwsA(isA<TimeoutException>()));

        await _waitForOpenConnections(server, 0);
      });

      test(
        'resume redials a retained request after reconnects have stopped',
        () async {
          final server = await TestRelayServer.start();
          addTearDown(server.close);
          late Future<String?> result;
          final request = await pendingRequest(
            server,
            onResult: (r) {
              result = r;
              r.ignore();
            },
          );
          signer.pause();
          // Model the terminal disconnected state after the socket manager has
          // exhausted its automatic retry budget, without a wall-clock wait.
          await signer.relays.single.disconnect();
          await _waitForOpenConnections(server, 0);
          signer.resume();
          await _waitForRelayMessages(server, 4);
          expect(server.connectionCount, 2);
          expect(server.receivedMessages.map((frame) => frame.first), [
            'REQ',
            'EVENT',
            'REQ',
            'EVENT',
          ]);
          expect(server.receivedMessages[3], server.receivedMessages[1]);
          final response = await buildResponse(
            bunkerPriv,
            payload: {'id': request.id, 'result': bunkerPub},
          );
          await signer.onMessage(signer.relays.single, [
            'EVENT',
            server.receivedMessages[2][1],
            response.toJson(),
          ]);
          expect(await result, bunkerPub);
        },
      );

      test('a chained request wakes idle relays while still paused', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        late Future<String?> firstResult;
        final first = await pendingRequest(
          server,
          onResult: (r) {
            firstResult = r;
            r.ignore();
          },
        );
        final second = NostrRemoteRequest('get_public_key', []);
        final chained = firstResult.then(
          (_) => signer.sendAndWaitForResult(second, timeout: 8),
        );
        chained.ignore();
        signer.pause();
        final firstResponse = await buildResponse(
          bunkerPriv,
          payload: {'id': first.id, 'result': 'connected'},
        );
        await signer.onMessage(signer.relays.single, [
          'EVENT',
          server.receivedMessages[0][1],
          firstResponse.toJson(),
        ]);
        await _waitForRelayMessages(server, 4);
        expect(signer.isPaused, isTrue);
        expect(server.connectionCount, 2);
        expect(server.receivedMessages.map((frame) => frame.first), [
          'REQ',
          'EVENT',
          'REQ',
          'EVENT',
        ]);
        final secondResponse = await buildResponse(
          bunkerPriv,
          payload: {'id': second.id, 'result': bunkerPub},
        );
        await signer.onMessage(signer.relays.single, [
          'EVENT',
          server.receivedMessages[2][1],
          secondResponse.toJson(),
        ]);
        expect(await chained, bunkerPub);
        await _waitForOpenConnections(server, 0);
      });

      test('resume before the response keeps the socket after it', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        late Future<String?> result;
        final request = await pendingRequest(
          server,
          onResult: (r) => result = r,
        );

        signer
          ..pause()
          ..resume();
        final response = await buildResponse(
          bunkerPriv,
          payload: {'id': request.id, 'result': bunkerPub},
        );
        server.push([
          'EVENT',
          server.receivedMessages[0][1],
          response.toJson(),
        ]);
        await result;
        await Future<void>.delayed(const Duration(milliseconds: 200));

        expect(signer.isPaused, isFalse);
        expect(server.openConnectionCount, 1);
        expect(server.connectionCount, 1);
      });
    });

    test(
      'recovers the response inbox after an initial handshake fails',
      () async {
        final server = await TestRelayServer.start();
        server.rejectUpgrades = 1;
        addTearDown(server.close);
        signer.info.relays = [server.url];

        await signer.connect(sendConnectRequest: false);
        await _waitForRelayMessages(server, 1);

        expect(server.connectionCount, 1);
        expect(server.receivedMessages.single[0], 'REQ');
      },
    );

    group('auth_url challenge (#7339)', () {
      test('a stranger auth_url never reaches the launcher', () async {
        String? opened;
        signer.onAuthUrlReceived = (url) => opened = url;
        registerPending('req-1');

        final forged = await buildResponse(
          attackerPriv,
          payload: authUrlPayload('req-1', 'https://evil.example/phish'),
        );
        // Prove the forgery is real, so a green test is not a broken fixture.
        expect(forged.isValid, isTrue);
        expect(forged.isSigned, isTrue);
        expect(forged.pubkey, isNot(bunkerPub));

        await signer.onMessage(idleRelay(), [
          'EVENT',
          'sub-1',
          forged.toJson(),
        ]);

        expect(opened, isNull);
      });

      test('the paired bunker auth_url still reaches the launcher (positive '
          'control)', () async {
        String? opened;
        signer.onAuthUrlReceived = (url) => opened = url;
        registerPending('req-1');

        final legit = await buildResponse(
          bunkerPriv,
          payload: authUrlPayload('req-1', 'https://bunker.example/approve'),
        );

        await signer.onMessage(idleRelay(), ['EVENT', 'sub-1', legit.toJson()]);

        expect(opened, 'https://bunker.example/approve');
      });

      test('a bunker auth_url with an invalid signature is dropped', () async {
        String? opened;
        signer.onAuthUrlReceived = (url) => opened = url;
        registerPending('req-1');

        final tampered = await buildResponse(
          bunkerPriv,
          payload: authUrlPayload('req-1', 'https://bunker.example/approve'),
          sigOverride: '',
        );
        expect(tampered.isSigned, isFalse);

        await signer.onMessage(idleRelay(), [
          'EVENT',
          'sub-1',
          tampered.toJson(),
        ]);

        expect(opened, isNull);
      });

      test('an auth_url for an uncorrelated request id is ignored', () async {
        String? opened;
        signer.onAuthUrlReceived = (url) => opened = url;
        // No registerPending: nothing is waiting on this id.

        final legit = await buildResponse(
          bunkerPriv,
          payload: authUrlPayload('never-requested', 'https://bunker/approve'),
        );

        await signer.onMessage(idleRelay(), ['EVENT', 'sub-1', legit.toJson()]);

        expect(opened, isNull);
      });

      test(
        'a malformed auth_url does not complete the pending request',
        () async {
          for (final error in <String?>[null, '']) {
            final id = 'malformed-${error == null ? 'null' : 'empty'}';
            final completer = Completer<String?>();
            completer.future.ignore();
            signer.callbacks[id] = completer;
            final response = await buildResponse(
              bunkerPriv,
              payload: {
                'id': id,
                'result': 'auth_url',
                if (error != null) 'error': error,
              },
            );

            await signer.onMessage(idleRelay(), [
              'EVENT',
              'sub-1',
              response.toJson(),
            ]);

            expect(completer.isCompleted, isFalse);
            expect(signer.callbacks[id], same(completer));
          }
        },
      );

      test('a stranger event is dropped without throwing', () async {
        registerPending('req-1');
        final forged = await buildResponse(
          attackerPriv,
          payload: authUrlPayload('req-1', 'https://evil.example/phish'),
        );

        await expectLater(
          signer.onMessage(idleRelay(), ['EVENT', 'sub-1', forged.toJson()]),
          completes,
        );
      });
    });

    group('subscription filter (defense in depth)', () {
      test('constrains authors to the paired remote signer', () async {
        final query = await signer.genQueryMsg();
        expect(query, isNotNull);
        final subscriptionId = query![1] as String;
        expect(subscriptionId, hasLength(12));
        expect(RegExp(r'^[0-9a-z]{12}$').hasMatch(subscriptionId), isTrue);
        final filter = query[2] as Map<String, dynamic>;
        expect(filter['authors'], [bunkerPub]);
        expect(filter['#p'], [clientPub]);
        expect(filter['kinds'], [EventKind.nostrRemoteSigning]);
      });

      test('generates a different subscription id on each query', () async {
        final first = await signer.genQueryMsg();
        final second = await signer.genQueryMsg();

        expect(first![1] as String, isNot(equals(second![1] as String)));
      });

      test('rejects construction without a valid remote signer pubkey', () {
        expect(
          () => NostrRemoteSigner(
            RelayMode.baseMode,
            NostrRemoteSignerInfo(
              remoteSignerPubkey: '',
              relays: const ['wss://relay.example.com'],
              nsec: Nip19.encodePrivateKey(clientPriv),
            ),
          ),
          throwsArgumentError,
        );
      });
    });

    group('pullPubkey validation (#7344)', () {
      // Reads the client's own get_public_key request off the relay and
      // decrypts it with the bunker key to recover its NIP-46 request id.
      Future<String> awaitRequestId(TestRelayServer server) async {
        final bunker = LocalNostrSigner(bunkerPriv);
        for (var attempt = 0; attempt < 100; attempt++) {
          for (final message in server.receivedMessages) {
            if (message.isEmpty || message[0] != 'EVENT') continue;
            final event = message.last as Map<String, dynamic>;
            if (event['kind'] != EventKind.nostrRemoteSigning) continue;
            if (event['pubkey'] != clientPub) continue;
            final plaintext = await bunker.nip44Decrypt(
              clientPub,
              event['content'] as String,
            );
            if (plaintext == null) continue;
            return jsonDecode(plaintext)['id'] as String;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        fail('get_public_key request never reached the relay');
      }

      Future<NostrRemoteSigner> connectedSigner(TestRelayServer server) async {
        final signer = NostrRemoteSigner(
          RelayMode.baseMode,
          NostrRemoteSignerInfo.parseBunkerUrl(
            'bunker://$bunkerPub?relay=${server.url}&secret=testsecret'
            '&nsec=${Nip19.encodePrivateKey(clientPriv)}',
          ),
        );
        addTearDown(signer.close);
        await signer.connect(sendConnectRequest: false);
        return signer;
      }

      test('rejects a non-hex get_public_key result', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        final signer = await connectedSigner(server);

        final pending = signer.pullPubkey();
        final id = await awaitRequestId(server);
        final response = await buildResponse(
          bunkerPriv,
          payload: {'id': id, 'result': 'not-a-valid-hex-pubkey'},
        );
        server.push(['EVENT', 'sub', response.toJson()]);

        expect(await pending, isNull);
        expect(signer.info.userPubkey, isNull);
      });

      test(
        'accepts and normalizes a valid hex get_public_key result',
        () async {
          final server = await TestRelayServer.start();
          addTearDown(server.close);
          final signer = await connectedSigner(server);

          final pending = signer.pullPubkey();
          final id = await awaitRequestId(server);
          final response = await buildResponse(
            bunkerPriv,
            payload: {'id': id, 'result': bunkerPub.toUpperCase()},
          );
          server.push(['EVENT', 'sub', response.toJson()]);

          expect(await pending, bunkerPub);
          expect(signer.info.userPubkey, bunkerPub);
        },
      );

      test(
        'connect() does not log the echoed pairing secret or nsec (#3356)',
        () async {
          final server = await TestRelayServer.start();
          addTearDown(server.close);
          const pairingSecret = 'super-secret-bunker-token-1234';
          final clientNsec = Nip19.encodePrivateKey(clientPriv);
          final logs = <String>[];
          final signer = NostrRemoteSigner(
            RelayMode.baseMode,
            NostrRemoteSignerInfo.parseBunkerUrl(
              'bunker://$bunkerPub?relay=${server.url}&secret=$pairingSecret'
              '&nsec=$clientNsec',
            ),
            logger: logs.add,
          );
          addTearDown(signer.close);

          final pending = signer.connect();
          final id = await awaitRequestId(server);
          final response = await buildResponse(
            bunkerPriv,
            payload: {'id': id, 'result': pairingSecret},
          );
          server.push(['EVENT', 'sub', response.toJson()]);

          expect(await pending, equals(pairingSecret));
          expect(
            logs.any(
              (line) =>
                  line.contains('[NIP46] connect: completed (hasResult=true)'),
            ),
            isTrue,
            reason: 'connect() must log completion via the injected logger',
          );
          for (final diagnostic in [
            '[NIP46] genQueryMsg: subscription',
            '[NIP46] sendAndWaitForResult: sending event',
            '[NIP46] onMessage: received event',
          ]) {
            expect(logs.any((line) => line.contains(diagnostic)), isTrue);
          }
          for (final line in logs) {
            expect(line, isNot(contains(pairingSecret)));
            expect(line, isNot(contains('secret=')));
            expect(line, isNot(contains(clientNsec)));
            expect(line, isNot(contains('bunker://')));
          }
        },
      );
      for (final operation in ['connect', 'get_public_key']) {
        test(
          '$operation redacts pairing material in a refusal reason',
          () async {
            final server = await TestRelayServer.start();
            addTearDown(server.close);
            const pairingSecret = 'example pairing/token';
            final logs = <String>[];
            final signer = NostrRemoteSigner(
              RelayMode.baseMode,
              NostrRemoteSignerInfo.parseBunkerUrl(
                'bunker://$bunkerPub?relay=${server.url}'
                '&secret=${Uri.encodeQueryComponent(pairingSecret)}'
                '&nsec=${Nip19.encodePrivateKey(clientPriv)}',
              ),
              logger: logs.add,
            );
            addTearDown(signer.close);

            if (operation == 'get_public_key') {
              await signer.connect(sendConnectRequest: false);
            }
            final pending = operation == 'connect'
                ? signer.connect()
                : signer.pullPubkey();
            final refused = expectLater(
              pending,
              throwsA(
                isA<SignerRequestRefusedException>()
                    .having((error) => error.operation, 'operation', operation)
                    .having(
                      (error) => error.reason,
                      'reason',
                      'Invalid pairing token [REDACTED] ([REDACTED])',
                    ),
              ),
            );
            final id = await awaitRequestId(server);
            final response = await buildResponse(
              bunkerPriv,
              payload: {
                'id': id,
                'error':
                    'Invalid pairing token $pairingSecret '
                    '(${Uri.encodeComponent(pairingSecret)})',
              },
            );
            server.push(['EVENT', 'sub', response.toJson()]);

            await refused;
            expect(
              logs.any((line) => line.contains('bunker returned error')),
              isTrue,
            );
            expect(logs.where((line) => line.contains(pairingSecret)), isEmpty);
          },
        );
      }
    });

    group('auth challenge bookkeeping (#8101)', () {
      Future<void> deliver(Map<String, dynamic> payload) async {
        final event = await buildResponse(bunkerPriv, payload: payload);
        await signer.onMessage(idleRelay(), ['EVENT', 'sub', event.toJson()]);
      }

      test('opens one auth URL per pending request, however often it is '
          'replayed', () async {
        final opened = <String>[];
        signer.onAuthUrlReceived = opened.add;
        registerPending('req-1');

        await deliver(authUrlPayload('req-1', 'https://bunker/approve'));
        await deliver(authUrlPayload('req-1', 'https://bunker/approve'));

        expect(opened, ['https://bunker/approve']);
        expect(signer.openedAuthChallengeCount, 1);
      });

      test('forgets a challenge once its request is answered', () async {
        registerPending('req-1');
        await deliver(authUrlPayload('req-1', 'https://bunker/approve'));
        expect(signer.openedAuthChallengeCount, 1);

        await deliver({'id': 'req-1', 'result': 'ack'});

        expect(signer.callbacks, isNot(contains('req-1')));
        expect(signer.openedAuthChallengeCount, 0);
      });

      test('forgets a challenge once its request times out', () {
        fakeAsync((async) {
          signer.relays = [];
          Object? failure;
          signer
              .sendAndWaitForResult(
                NostrRemoteRequest('sign_event', ['{}']),
                timeout: 1,
              )
              .then<void>((_) {}, onError: (Object e) => failure = e);
          async.flushMicrotasks();
          final id = signer.callbacks.keys.single;
          unawaited(deliver(authUrlPayload(id, 'https://bunker/approve')));
          async.flushMicrotasks();
          expect(signer.openedAuthChallengeCount, 1);

          async.elapse(const Duration(seconds: 1));

          expect(failure, isA<TimeoutException>());
          expect(signer.openedAuthChallengeCount, 0);
        });
      });

      test('forgets every challenge on close', () async {
        registerPending('req-1');
        await deliver(authUrlPayload('req-1', 'https://bunker/approve'));
        expect(signer.openedAuthChallengeCount, 1);

        signer.close();

        expect(signer.openedAuthChallengeCount, 0);
      });
    });

    group('response correlation (#7344)', () {
      test(
        'a stranger cannot complete a pending request via callbacks',
        () async {
          final completer = Completer<String?>();
          signer.callbacks['req-2'] = completer;
          // The stranger must not complete it; tearDown's close() will
          // error the still-pending completer, so swallow that.
          completer.future.ignore();

          final forged = await buildResponse(
            attackerPriv,
            payload: {'id': 'req-2', 'result': 'attacker-chosen-pubkey'},
          );

          await signer.onMessage(idleRelay(), [
            'EVENT',
            'sub-2',
            forged.toJson(),
          ]);

          expect(completer.isCompleted, isFalse);
        },
      );

      test('the paired bunker completes a pending request', () async {
        final completer = Completer<String?>();
        signer.callbacks['req-2'] = completer;

        final legit = await buildResponse(
          bunkerPriv,
          payload: {'id': 'req-2', 'result': 'the-real-pubkey'},
        );

        await signer.onMessage(idleRelay(), ['EVENT', 'sub-2', legit.toJson()]);

        expect(completer.isCompleted, isTrue);
        expect(await completer.future, 'the-real-pubkey');
      });
    });
  });
}

class _CountingLocalSigner extends LocalNostrSigner {
  _CountingLocalSigner(super.privateKey);

  int decryptions = 0;

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) {
    decryptions++;
    return super.nip44Decrypt(pubkey, ciphertext);
  }
}

Future<void> _waitForRelayMessages(TestRelayServer server, int count) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (server.receivedMessages.length < count) {
    if (DateTime.now().isAfter(deadline)) {
      fail(
        'relay only received ${server.receivedMessages.length} of $count frames',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

Future<void> _waitForOpenConnections(TestRelayServer server, int count) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (server.openConnectionCount != count) {
    if (DateTime.now().isAfter(deadline)) {
      fail(
        'relay has ${server.openConnectionCount} open sockets, expected $count',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
