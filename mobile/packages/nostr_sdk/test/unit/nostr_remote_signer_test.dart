// ABOUTME: Unit tests for NostrRemoteSigner NIP-46 protocol implementation
// ABOUTME: Tests timeout handling, lifecycle (close/pause/resume), and reconnection

import 'dart:async';

import 'package:nostr_sdk/nip46/nostr_remote_request.dart';
import 'package:nostr_sdk/nip46/nostr_remote_signer.dart';
import 'package:nostr_sdk/nip46/nostr_remote_signer_info.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:nostr_sdk/relay/relay_mode.dart';
import 'package:test/test.dart';

import '../support/test_relay_server.dart';

const _remoteSignerPubkey =
    'deadbeef1234567890abcdef1234567890abcdef1234567890abcdef12345678';

void main() {
  group('NostrRemoteSigner', () {
    late NostrRemoteSigner signer;
    late NostrRemoteSignerInfo signerInfo;

    setUp(() {
      // Create a valid signer info for testing
      signerInfo = NostrRemoteSignerInfo.parseBunkerUrl(
        'bunker://deadbeef1234567890abcdef1234567890abcdef1234567890abcdef12345678'
        '?relay=wss://relay.example.com&secret=testsecret',
      );
      signer = NostrRemoteSigner(RelayMode.baseMode, signerInfo);
    });

    tearDown(() {
      signer.close();
    });

    group('pause and resume', () {
      test('pause() should set isPaused to true', () {
        expect(signer.isPaused, isFalse);

        signer.pause();

        expect(signer.isPaused, isTrue);
      });

      test('pause() should be idempotent', () {
        signer.pause();
        signer.pause();
        signer.pause();

        expect(signer.isPaused, isTrue);
      });

      test('resume() should set isPaused to false', () {
        signer.pause();
        expect(signer.isPaused, isTrue);

        signer.resume();

        expect(signer.isPaused, isFalse);
      });

      test('resume() should be idempotent', () {
        signer.pause();
        signer.resume();
        signer.resume();
        signer.resume();

        expect(signer.isPaused, isFalse);
      });

      test('resume() on non-paused signer should have no effect', () {
        expect(signer.isPaused, isFalse);

        signer.resume();

        expect(signer.isPaused, isFalse);
      });
    });

    group('close', () {
      test('close() should clear relays list', () {
        // Relays are added during connect(), so initially empty is expected
        signer.close();

        expect(signer.relays, isEmpty);
      });

      test('close() should clear callbacks', () {
        signer.close();

        expect(signer.callbacks, isEmpty);
      });

      test('close() can be called multiple times safely', () {
        expect(() {
          signer.close();
          signer.close();
          signer.close();
        }, returnsNormally);
      });

      test('close() should complete pending callbacks with error', () async {
        // Add a pending callback manually for testing
        final completer = Completer<String?>();
        signer.callbacks['test-id'] = completer;

        signer.close();

        // The callback should be completed with an error
        expect(
          completer.future,
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Signer closed'),
            ),
          ),
        );
      });
    });

    group('signer info', () {
      test('should store remote signer pubkey', () {
        expect(
          signerInfo.remoteSignerPubkey,
          equals(
            'deadbeef1234567890abcdef1234567890abcdef1234567890abcdef12345678',
          ),
        );
      });

      test('should store relay URLs', () {
        expect(signerInfo.relays, contains('wss://relay.example.com'));
      });

      test('should store optional secret', () {
        expect(signerInfo.optionalSecret, equals('testsecret'));
      });

      test('should generate client nsec', () {
        expect(signerInfo.nsec, isNotNull);
        expect(signerInfo.nsec, startsWith('nsec'));
      });
    });
  });

  group('relay lifecycle after close (#7962)', () {
    Future<NostrRemoteSigner> connectedSigner(
      List<TestRelayServer> servers, {
      int relayMode = RelayMode.baseMode,
    }) async {
      final relayParams = servers.map((s) => 'relay=${s.url}').join('&');
      final signer = NostrRemoteSigner(
        relayMode,
        NostrRemoteSignerInfo.parseBunkerUrl(
          'bunker://$_remoteSignerPubkey?$relayParams&secret=testsecret',
        ),
      );
      addTearDown(signer.close);
      await signer.connect(sendConnectRequest: false);
      return signer;
    }

    test(
      'pause closes the socket and resume recreates the inbox once',
      () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        final signer = await connectedSigner([server]);
        await _waitUntil(
          () => server.receivedMessages.any((m) => m[0] == 'REQ'),
        );

        signer.pause();
        await _waitUntil(() => server.openConnectionCount == 0);
        expect(server.connectionCount, 1);

        signer.resume();
        await _waitUntil(() => server.receivedMessages.length == 2);
        expect(server.connectionCount, 2);
        expect(server.receivedMessages.map((m) => m[0]), ['REQ', 'REQ']);
        expect(server.receivedMessages.last, server.receivedMessages.first);
      },
    );

    test(
      'legacy isolate signer resubscribes after a rapid pause and resume',
      () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        final signer = await connectedSigner([
          server,
        ], relayMode: RelayMode.fastMode);
        await _waitUntil(() => server.receivedMessages.length == 1);

        signer.pause();
        signer.resume();
        await _waitUntil(() => server.receivedMessages.length == 2);
        await _waitUntil(() => server.openConnectionCount == 1);

        expect(server.connectionCount, 2);
        expect(server.receivedMessages.last, server.receivedMessages.first);
      },
    );

    test('a scheduled resume opens no socket after close', () async {
      final server = await TestRelayServer.start();
      addTearDown(server.close);

      final signer = await connectedSigner([server]);
      expect(server.connectionCount, equals(1));

      signer.pause();
      await _settleDisconnected(signer);

      // Sign-out can land between scheduling the foreground dial and running it.
      signer.resume();
      signer.close();

      // Give any incorrectly scheduled connection a chance to reach the relay.
      await Future<void>.delayed(const Duration(milliseconds: 400));

      expect(
        server.connectionCount,
        equals(1),
        reason:
            'a resume dial scheduled before close() must not open a socket '
            'nothing is left holding',
      );
      expect(server.openConnectionCount, isZero);
    });

    test('close disposes each relay, so a later connect is refused', () async {
      final server = await TestRelayServer.start();
      addTearDown(server.close);

      final signer = await connectedSigner([server]);
      final relay = signer.relays.single;

      signer.close();

      expect(
        await relay.connect(),
        isFalse,
        reason:
            'close() only disconnected the relay, so the disposed guard '
            'added in #7367 never engages and the relay reconnects',
      );
      expect(server.connectionCount, equals(1));
    });

    test('close during a request returns null and leaves paused relays '
        'closed', () async {
      final first = await TestRelayServer.start();
      final second = await TestRelayServer.start();
      addTearDown(first.close);
      addTearDown(second.close);

      final signer = await connectedSigner([first, second]);
      expect(signer.relays, hasLength(2));

      // A request in flight must stop when close() takes ownership away.
      signer.pause();
      await _settleDisconnected(signer);

      final pending = signer.sendAndWaitForResult(
        NostrRemoteRequest('get_public_key', []),
        timeout: 1,
      );
      signer.close();

      await expectLater(
        pending,
        completion(isNull),
        reason: 'a paused request may still be preparing its payload at close',
      );

      // No signing request may resume a paused relay after close.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(first.openConnectionCount, isZero);
      expect(second.openConnectionCount, isZero);
      expect(second.connectionCount, equals(1));
    });
  });
}

/// Waits for every relay to actually report disconnected.
///
/// [Relay.disconnect] flips the status synchronously, but the connection
/// manager's earlier `connected` state event is still queued behind it and
/// lands afterwards — so the status reads connected again for a turn or two
/// before settling. A test that reads it too early sees a connected relay and
/// silently sets up the wrong scenario.
Future<void> _settleDisconnected(NostrRemoteSigner signer) async {
  bool allDown() => signer.relays.every(
    (relay) => relay.relayStatus.connected == ClientConnected.disconnect,
  );

  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (!allDown()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('relays never settled into a disconnected state');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

Future<void> _waitUntil(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('relay condition did not settle');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}
