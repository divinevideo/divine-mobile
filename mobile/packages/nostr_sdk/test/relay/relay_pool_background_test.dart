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

class _ControlledProbeRelay extends RelayBase {
  _ControlledProbeRelay(
    String url,
    FakeWebSocketChannelFactory factory, {
    this.failFirstConnect = false,
    this.failEventSends = false,
    this.pauseFirstEventSend = false,
  }) : super(url, RelayStatus(url), channelFactory: factory);

  final bool failFirstConnect;
  bool failEventSends;
  final bool pauseFirstEventSend;
  int connectAttempts = 0;
  int eventSendAttempts = 0;
  final firstEventSendStarted = Completer<void>();
  final firstEventSendResult = Completer<bool>();

  @override
  Future<bool> doConnect() async {
    connectAttempts++;
    if (failFirstConnect && connectAttempts == 1) {
      relayStatus.connected = ClientConnected.disconnect;
      return false;
    }
    return super.doConnect();
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (message.firstOrNull == 'EVENT') {
      eventSendAttempts++;
      if (eventSendAttempts == 1 && pauseFirstEventSend) {
        if (!firstEventSendStarted.isCompleted) {
          firstEventSendStarted.complete();
        }
        final ok = await firstEventSendResult.future;
        if (!ok) return false;
      } else if (failEventSends) {
        return false;
      }
    }
    return super.send(
      message,
      queueIfFailed: queueIfFailed,
      skipReconnect: skipReconnect,
      deadline: deadline,
    );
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
        final gated = [
          'EVENT',
          {'id': 'b' * 64},
        ];
        final auth = [
          'AUTH',
          {'id': 'c' * 64},
        ];
        old.pendingMessages.addAll([ordinary, auth]);
        old.pendingAuthedMessages.addAll([ordinary, gated]);

        for (final ineligible in [
          makeRelay('wss://other.example.com'),
          makeRelay(url)..relayStatus.writeAccess = false,
        ]) {
          pool.transferQueuedPublishesTo(ineligible);
          expect(ineligible.pendingMessages, isEmpty);
          expect(ineligible.pendingAuthedMessages, isEmpty);
          ineligible.dispose();
        }

        final replacement = makeRelay(url);
        addTearDown(replacement.dispose);
        pool.transferQueuedPublishesTo(replacement);
        expect(replacement.pendingMessages, [ordinary]);
        expect(replacement.pendingAuthedMessages, [gated]);
        expect(old.pendingMessages, [auth]);
        expect(old.pendingAuthedMessages, isEmpty);
      },
    );

    test('preserves FIFO order and deduplicates across all queues on '
        'transferQueuedPublishesTo', () async {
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

      final firstWrite = [
        'EVENT',
        {'id': '1' * 64},
      ];
      final gated = [
        'EVENT',
        {'id': '2' * 64},
      ];
      final afterDrop = [
        'EVENT',
        {'id': '3' * 64},
      ];
      final auth = [
        'AUTH',
        {'id': '4' * 64},
      ];
      old.recordSentFrame(firstWrite);
      old.pendingAuthedMessages.addAll([firstWrite, gated]);
      old.pendingMessages.addAll([gated, afterDrop, auth]);

      final readOnlyReplacement = makeRelay(url)
        ..relayStatus.writeAccess = false;
      addTearDown(readOnlyReplacement.dispose);
      pool.transferQueuedPublishesTo(readOnlyReplacement);
      expect(old.hasSentFramesForAuthRetry, isTrue);

      final replacement = makeRelay(url);
      addTearDown(replacement.dispose);
      pool.transferQueuedPublishesTo(replacement);
      expect(replacement.pendingMessages, isEmpty);
      expect(replacement.pendingAuthedMessages, [firstWrite, gated, afterDrop]);
      expect(old.pendingMessages, [auth]);
      expect(old.pendingAuthedMessages, isEmpty);
      expect(old.hasSentFramesForAuthRetry, isFalse);
    });

    test('keeps a draining replacement open until a single carried AUTH probe '
        'settles', () async {
      const url = 'wss://spare.example.com';
      final ready = Completer<void>();
      final factory = FakeWebSocketChannelFactory(
        readyFutureFactory: () => ready.future,
      );
      final relay = _ControlledProbeRelay(
        url,
        factory,
        pauseFirstEventSend: true,
      );
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        (_) => relay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      final carriedId = 'a' * 64;
      relay.pendingAuthedMessages.add([
        'EVENT',
        {'id': carriedId},
      ]);

      final adding = pool.add(relay, autoSubscribe: true);
      await pumpEventQueue();
      pool.suspendIdleConnections(retainUrls: {});
      ready.complete();
      expect(await adding, isTrue);
      await relay.firstEventSendStarted.future;
      await pumpEventQueue();

      // Single carried event was popped for the probe; draining must NOT
      // close the socket mid-send or before AUTH/OK settles.
      expect(relay.pendingAuthedMessages, isEmpty);
      expect(factory.lastChannel!.isClosed, isFalse);
      expect(pool.isConnectionSuspended(url), isFalse);

      relay.firstEventSendResult.complete(true);
      await pumpEventQueue();
      expect(factory.lastChannel!.isClosed, isFalse);
      expect(pool.isConnectionSuspended(url), isFalse);

      final channel = factory.lastChannel!;
      channel
        ..simulateMessage(jsonEncode(['AUTH', 'challenge-1']))
        ..simulateMessage(
          jsonEncode(['OK', carriedId, false, 'auth-required: sign in']),
        );
      await pumpEventQueue();
      final authFrame =
          channel.sentMessages
                  .map((raw) => jsonDecode(raw) as List<dynamic>)
                  .firstWhere((frame) => frame.first == 'AUTH')[1]
              as Map<String, dynamic>;
      channel.simulateMessage(jsonEncode(['OK', authFrame['id'], true, '']));
      await pumpEventQueue();

      final sentEvents = channel.sentMessages
          .map((raw) => jsonDecode(raw) as List<dynamic>)
          .where((frame) => frame.first == 'EVENT')
          .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
          .toList();
      expect(sentEvents, [carriedId, carriedId]);
      expect(channel.isClosed, isTrue);
      expect(pool.isConnectionSuspended(url), isTrue);
    });

    test('probes carried AUTH events after initial connect fails and socket '
        'reconnects', () async {
      const url = 'wss://spare.example.com';
      final factory = FakeWebSocketChannelFactory();
      final relay = _ControlledProbeRelay(url, factory, failFirstConnect: true);
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        (_) => relay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      final firstId = '1' * 64;
      final secondId = '2' * 64;
      relay.pendingAuthedMessages.addAll([
        [
          'EVENT',
          {'id': firstId},
        ],
        [
          'EVENT',
          {'id': secondId},
        ],
      ]);

      expect(await pool.add(relay, autoSubscribe: true), isFalse);
      expect(relay.pendingAuthedMessages, hasLength(2));

      // Later reconnect succeeds in-place without replacing the relay.
      pool.reconnect();
      await pumpEventQueue();

      final channel = factory.lastChannel!;
      List<String> sentEventIds() => channel.sentMessages
          .map((raw) => jsonDecode(raw) as List<dynamic>)
          .where((frame) => frame.first == 'EVENT')
          .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
          .toList();

      expect(sentEventIds(), [firstId]);
      expect(relay.pendingAuthedMessages, hasLength(1));

      channel
        ..simulateMessage(jsonEncode(['AUTH', 'challenge-1']))
        ..simulateMessage(
          jsonEncode(['OK', firstId, false, 'auth-required: sign in']),
        );
      await pumpEventQueue();
      final authFrame =
          channel.sentMessages
                  .map((raw) => jsonDecode(raw) as List<dynamic>)
                  .firstWhere((frame) => frame.first == 'AUTH')[1]
              as Map<String, dynamic>;
      channel.simulateMessage(jsonEncode(['OK', authFrame['id'], true, '']));
      await pumpEventQueue();

      expect(sentEventIds(), [firstId, firstId, secondId]);
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test('re-probes after a failed probe send instead of deadlocking later '
        'publishes', () async {
      const url = 'wss://spare.example.com';
      final factory = FakeWebSocketChannelFactory();
      final relay = _ControlledProbeRelay(url, factory, failEventSends: true);
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        (_) => relay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      final carriedId = '1' * 64;
      final laterId = '2' * 64;
      relay.pendingAuthedMessages.add([
        'EVENT',
        {'id': carriedId},
      ]);

      expect(await pool.add(relay, autoSubscribe: true), isTrue);
      await pumpEventQueue();
      expect(relay.eventSendAttempts, greaterThanOrEqualTo(1));
      expect(relay.pendingAuthedMessages, hasLength(1));

      // Once the socket can send again, a later fire-and-forget publish parks
      // behind the restored frame and immediately kicks a fresh probe instead
      // of deadlocking.
      relay.failEventSends = false;
      expect(
        await pool.send([
          'EVENT',
          {'id': laterId},
        ]),
        isTrue,
      );
      await pumpEventQueue();

      final channel = factory.lastChannel!;
      List<String> sentEventIds() => channel.sentMessages
          .map((raw) => jsonDecode(raw) as List<dynamic>)
          .where((frame) => frame.first == 'EVENT')
          .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
          .toList();

      expect(sentEventIds(), [carriedId]);
      channel.simulateMessage(jsonEncode(['OK', carriedId, true, '']));
      await pumpEventQueue();
      expect(sentEventIds(), [carriedId, laterId]);
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test(
      'does not restore a failed probe into pendingAuthedMessages after AUTH '
      'already succeeded',
      () async {
        const url = 'wss://spare.example.com';
        final factory = FakeWebSocketChannelFactory();
        final relay = _ControlledProbeRelay(
          url,
          factory,
          pauseFirstEventSend: true,
        );
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          (_) => relay,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final carriedId = 'a' * 64;
        relay.pendingAuthedMessages.add([
          'EVENT',
          {'id': carriedId},
        ]);

        expect(await pool.add(relay, autoSubscribe: true), isTrue);
        await relay.firstEventSendStarted.future;

        // Unsolicited AUTH succeeds while the probe send is still awaiting,
        // draining and replaying carriedId via post-AUTH flush.
        final channel = factory.lastChannel!;
        channel.simulateMessage(jsonEncode(['AUTH', 'unsolicited']));
        await pumpEventQueue();
        final authFrame =
            channel.sentMessages
                    .map((raw) => jsonDecode(raw) as List<dynamic>)
                    .firstWhere((frame) => frame.first == 'AUTH')[1]
                as Map<String, dynamic>;
        channel.simulateMessage(jsonEncode(['OK', authFrame['id'], true, '']));
        await pumpEventQueue();
        expect(relay.relayStatus.authed, isTrue);

        // Now the original probe send returns false; it must NOT be restored
        // into pendingAuthedMessages on an already-authenticated relay.
        relay.firstEventSendResult.complete(false);
        await pumpEventQueue();

        expect(relay.pendingAuthedMessages, isEmpty);
      },
    );

    test(
      'parks concurrent no-deadline publish behind carried AUTH frames while '
      'connecting',
      () async {
        const url = 'wss://spare.example.com';
        final ready = Completer<void>();
        final factory = FakeWebSocketChannelFactory(
          readyFutureFactory: () => ready.future,
        );
        final relay = RelayBase(url, RelayStatus(url), channelFactory: factory);
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          (_) => relay,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final firstId = '1' * 64;
        final secondId = '2' * 64;
        final thirdId = '3' * 64;
        relay.pendingAuthedMessages.addAll([
          [
            'EVENT',
            {'id': firstId},
          ],
          [
            'EVENT',
            {'id': secondId},
          ],
        ]);

        final adding = pool.add(relay, autoSubscribe: true);
        await pumpEventQueue();
        expect(relay.isSocketConnecting, isTrue);

        // Concurrent fire-and-forget publish during handshake must queue behind
        // carried frames rather than writing ahead of them.
        expect(
          await pool.send([
            'EVENT',
            {'id': thirdId},
          ]),
          isTrue,
        );
        expect(
          relay.pendingAuthedMessages
              .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
              .toList(),
          [firstId, secondId, thirdId],
        );

        ready.complete();
        expect(await adding, isTrue);
        await pumpEventQueue();

        final channel = factory.lastChannel!;
        List<String> sentEventIds() => channel.sentMessages
            .map((raw) => jsonDecode(raw) as List<dynamic>)
            .where((frame) => frame.first == 'EVENT')
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
            .toList();

        expect(sentEventIds(), [firstId]);
        channel
          ..simulateMessage(jsonEncode(['AUTH', 'challenge-1']))
          ..simulateMessage(
            jsonEncode(['OK', firstId, false, 'auth-required: sign in']),
          );
        await pumpEventQueue();
        final authFrame =
            channel.sentMessages
                    .map((raw) => jsonDecode(raw) as List<dynamic>)
                    .firstWhere((frame) => frame.first == 'AUTH')[1]
                as Map<String, dynamic>;
        channel.simulateMessage(jsonEncode(['OK', authFrame['id'], true, '']));
        await pumpEventQueue();

        expect(sentEventIds(), [firstId, firstId, secondId, thirdId]);
      },
    );

    test('drains a spare with parked AUTH events when the AUTH receipt window '
        'expires', () async {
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
      final channel = factory.lastChannel!;
      channel.simulateMessage(jsonEncode(['AUTH', 'challenge']));
      await pumpEventQueue();
      expect(relay.relayStatus.alwaysAuth, isTrue);

      final parkedId = 'f' * 64;
      expect(
        await pool.send([
          'EVENT',
          {'id': parkedId},
        ]),
        isTrue,
      );
      expect(relay.pendingAuthedMessages, hasLength(1));

      final drained = pool.connectionStatusChanges.firstWhere(
        pool.isConnectionSuspended,
      );
      pool.suspendIdleConnections(retainUrls: {});
      expect(channel.isClosed, isFalse);
      expect(await drained, url);
      expect(channel.isClosed, isTrue);
      // Parked frame remains on the relay so the next replacement carries it.
      expect(relay.pendingAuthedMessages, hasLength(1));
    });

    test(
      'flushes remaining carried events and drains a spare when a probe gets '
      'no OK',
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
        final pool = nostr.relayPool
          ..authProbeWindow = const Duration(milliseconds: 40);
        final relay = makeRelay(url);
        final ephemeralId = '1' * 64;
        final followUpId = '2' * 64;
        relay.pendingAuthedMessages.addAll([
          [
            'EVENT',
            {'id': ephemeralId, 'kind': 20000},
          ],
          [
            'EVENT',
            {'id': followUpId, 'kind': 1984},
          ],
        ]);

        expect(await pool.add(relay, autoSubscribe: true), isTrue);
        await pumpEventQueue();
        final channel = factory.lastChannel!;
        List<String> sentEventIds() => channel.sentMessages
            .map((raw) => jsonDecode(raw) as List<dynamic>)
            .where((frame) => frame.first == 'EVENT')
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
            .toList();

        expect(sentEventIds(), [ephemeralId]);
        expect(relay.pendingAuthedMessages, hasLength(1));

        final drained = pool.connectionStatusChanges.firstWhere(
          pool.isConnectionSuspended,
        );
        pool.suspendIdleConnections(retainUrls: {});
        expect(channel.isClosed, isFalse);

        // No OK or AUTH arrives for ephemeralId; after authProbeWindow,
        // followUpId flushes and the silent spare drains cleanly.
        expect(await drained, url);
        expect(sentEventIds(), [ephemeralId, followUpId]);
        expect(relay.pendingAuthedMessages, isEmpty);
        expect(channel.isClosed, isTrue);
      },
    );

    test('re-probes retained first-write EVENT ahead of parked events after '
        'mid-probe drop and in-place reconnect', () async {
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
      final firstId = '1' * 64;
      final secondId = '2' * 64;
      relay.pendingAuthedMessages.addAll([
        [
          'EVENT',
          {'id': firstId},
        ],
        [
          'EVENT',
          {'id': secondId},
        ],
      ]);

      expect(await pool.add(relay, autoSubscribe: true), isTrue);
      await pumpEventQueue();
      expect(relay.hasSentFramesForAuthRetry, isTrue);
      expect(relay.pendingAuthedMessages, hasLength(1));

      // Socket 1 drops mid-probe before AUTH or OK arrives.
      await relay.disconnect();
      await pumpEventQueue();

      expect(relay.hasSentFramesForAuthRetry, isFalse);
      expect(
        relay.pendingAuthedMessages
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
            .toList(),
        [firstId, secondId],
      );

      // In-place reconnect on Socket 2 re-probes firstId ahead of secondId.
      pool.reconnect();
      await pumpEventQueue();
      final secondChannel = factory.lastChannel!;
      List<String> sentEventIds() => secondChannel.sentMessages
          .map((raw) => jsonDecode(raw) as List<dynamic>)
          .where((frame) => frame.first == 'EVENT')
          .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
          .toList();

      expect(sentEventIds(), [firstId]);
      secondChannel
        ..simulateMessage(jsonEncode(['AUTH', 'challenge-2']))
        ..simulateMessage(
          jsonEncode(['OK', firstId, false, 'auth-required: sign in']),
        );
      await pumpEventQueue();
      final authFrame =
          secondChannel.sentMessages
                  .map((raw) => jsonDecode(raw) as List<dynamic>)
                  .firstWhere((frame) => frame.first == 'AUTH')[1]
              as Map<String, dynamic>;
      secondChannel.simulateMessage(
        jsonEncode(['OK', authFrame['id'], true, '']),
      );
      await pumpEventQueue();

      expect(sentEventIds(), [firstId, firstId, secondId]);
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test(
      'advances carried pendingAuthedMessages after a flushed pendingMessages '
      'event gets no OK',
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
        final pool = nostr.relayPool
          ..authProbeWindow = const Duration(milliseconds: 40);
        final relay = makeRelay(url);
        final flushedId = '1' * 64;
        final parkedId = '2' * 64;
        relay.pendingMessages.add([
          'EVENT',
          {'id': flushedId},
        ]);
        relay.pendingAuthedMessages.add([
          'EVENT',
          {'id': parkedId},
        ]);

        expect(await pool.add(relay, autoSubscribe: true), isTrue);
        await pumpEventQueue();
        final channel = factory.lastChannel!;
        List<String> sentEventIds() => channel.sentMessages
            .map((raw) => jsonDecode(raw) as List<dynamic>)
            .where((frame) => frame.first == 'EVENT')
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
            .toList();

        expect(sentEventIds(), [flushedId]);
        expect(relay.pendingAuthedMessages, hasLength(1));

        // Neither AUTH nor OK arrives for flushedId; authProbeWindow releases
        // parkedId so it does not strand behind the silent flushed frame.
        await Future<void>.delayed(const Duration(milliseconds: 80));
        await pumpEventQueue();

        expect(sentEventIds(), [flushedId, parkedId]);
        expect(relay.pendingAuthedMessages, isEmpty);
      },
    );

    test('advances remaining pendingAuthedMessages when fast OK arrives before '
        'probe send returns', () async {
      const url = 'wss://spare.example.com';
      final factory = FakeWebSocketChannelFactory();
      final relay = _ControlledProbeRelay(
        url,
        factory,
        pauseFirstEventSend: true,
      );
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        (_) => relay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      final firstId = '1' * 64;
      final secondId = '2' * 64;
      relay.pendingAuthedMessages.addAll([
        [
          'EVENT',
          {'id': firstId},
        ],
        [
          'EVENT',
          {'id': secondId},
        ],
      ]);

      expect(await pool.add(relay, autoSubscribe: true), isTrue);
      await relay.firstEventSendStarted.future;

      // Fast OK arrives while await relay.send(firstId) is still suspended.
      final channel = factory.lastChannel!;
      channel.simulateMessage(jsonEncode(['OK', firstId, true, '']));
      await pumpEventQueue();
      expect(relay.hasSentFramesForAuthRetry, isFalse);

      relay.firstEventSendResult.complete(true);
      await pumpEventQueue();

      final sentEventIds = channel.sentMessages
          .map((raw) => jsonDecode(raw) as List<dynamic>)
          .where((frame) => frame.first == 'EVENT')
          .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
          .toList();
      expect(sentEventIds, [firstId, secondId]);
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test('suspends a disconnected replacement immediately even while it holds '
        'pendingAuthedMessages', () async {
      const url = 'wss://spare.example.com';
      final factory = FakeWebSocketChannelFactory();
      final relay = _ControlledProbeRelay(url, factory, failFirstConnect: true);
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        (_) => relay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      final carriedId = 'a' * 64;
      relay.pendingAuthedMessages.add([
        'EVENT',
        {'id': carriedId},
      ]);

      expect(await pool.add(relay, autoSubscribe: true), isFalse);
      expect(relay.relayStatus.connected, ClientConnected.disconnect);

      pool.suspendIdleConnection(relay);
      await pumpEventQueue();

      expect(pool.isConnectionSuspended(url), isTrue);
      expect(relay.pendingAuthedMessages, hasLength(1));
    });

    test('drains a connected spare holding only pendingAuthedMessages when no '
        'AUTH starts within authProbeWindow', () async {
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
      final pool = nostr.relayPool
        ..authProbeWindow = const Duration(milliseconds: 40);
      final relay = makeRelay(url);
      expect(await pool.add(relay), isTrue);
      await pumpEventQueue();
      relay.relayStatus.alwaysAuth = true;
      relay.pendingAuthedMessages.add([
        'EVENT',
        {'id': 'a' * 64},
      ]);

      final channel = factory.lastChannel!;
      final drained = pool.connectionStatusChanges.firstWhere(
        pool.isConnectionSuspended,
      );
      pool.suspendIdleConnections(retainUrls: {});
      expect(channel.isClosed, isFalse);

      expect(await drained, url);
      expect(channel.isClosed, isTrue);
      expect(relay.pendingAuthedMessages, hasLength(1));
    });

    test('parks no-deadline publish behind carried pendingAuthedMessages even '
        'when disconnected', () async {
      const url = 'wss://spare.example.com';
      final factory = FakeWebSocketChannelFactory();
      final relay = _ControlledProbeRelay(url, factory, failFirstConnect: true);
      final nostr = Nostr(
        LocalNostrSigner('01'.padLeft(64, '0')),
        [],
        (_) => relay,
      );
      addTearDown(nostr.close);
      final pool = nostr.relayPool;
      final carriedId = '1' * 64;
      final laterId = '2' * 64;
      relay.pendingAuthedMessages.add([
        'EVENT',
        {'id': carriedId},
      ]);

      expect(await pool.add(relay, autoSubscribe: true), isFalse);
      expect(relay.relayStatus.connected, ClientConnected.disconnect);

      expect(
        await pool.send([
          'EVENT',
          {'id': laterId},
        ]),
        isTrue,
      );
      expect(relay.pendingMessages, isEmpty);
      expect(
        relay.pendingAuthedMessages
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
            .toList(),
        [carriedId, laterId],
      );

      pool.reconnect();
      await pumpEventQueue();
      final channel = factory.lastChannel!;
      List<String> sentEventIds() => channel.sentMessages
          .map((raw) => jsonDecode(raw) as List<dynamic>)
          .where((frame) => frame.first == 'EVENT')
          .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
          .toList();

      expect(sentEventIds(), [carriedId]);
      channel.simulateMessage(jsonEncode(['OK', carriedId, true, '']));
      await pumpEventQueue();
      expect(sentEventIds(), [carriedId, laterId]);
      expect(relay.pendingAuthedMessages, isEmpty);
    });

    test(
      'does not duplicate a carried probe when the socket disconnects mid-send',
      () async {
        const url = 'wss://spare.example.com';
        final factory = FakeWebSocketChannelFactory();
        final relay = _ControlledProbeRelay(
          url,
          factory,
          pauseFirstEventSend: true,
        );
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          (_) => relay,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final firstId = '1' * 64;
        final secondId = '2' * 64;
        relay.pendingAuthedMessages.addAll([
          [
            'EVENT',
            {'id': firstId},
          ],
          [
            'EVENT',
            {'id': secondId},
          ],
        ]);

        expect(await pool.add(relay, autoSubscribe: true), isTrue);
        await relay.firstEventSendStarted.future;

        // Socket drops while await relay.send(firstId) is still suspended;
        // _prependRetainedAuthFrames moves firstId back to pendingAuthedMessages.
        await relay.disconnect();
        await pumpEventQueue();
        expect(relay.hasSentFramesForAuthRetry, isFalse);

        // Now the in-flight send resolves false; it must NOT re-insert a
        // duplicate copy of firstId.
        relay.firstEventSendResult.complete(false);
        await pumpEventQueue();

        expect(
          relay.pendingAuthedMessages
              .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
              .toList(),
          [firstId, secondId],
        );
        expect(relay.hasSentFramesForAuthRetry, isFalse);
      },
    );

    test(
      'preserves FIFO order when pendingMessages flush disconnects mid-send',
      () async {
        const url = 'wss://spare.example.com';
        final factory = FakeWebSocketChannelFactory();
        final relay = _ControlledProbeRelay(
          url,
          factory,
          pauseFirstEventSend: true,
        );
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          (_) => relay,
        );
        addTearDown(nostr.close);
        final pool = nostr.relayPool;
        final firstId = '1' * 64;
        final secondId = '2' * 64;
        relay.pendingMessages.addAll([
          [
            'EVENT',
            {'id': firstId},
          ],
          [
            'EVENT',
            {'id': secondId},
          ],
        ]);

        expect(await pool.add(relay, autoSubscribe: true), isTrue);
        await relay.firstEventSendStarted.future;

        // Disconnect while E1 is mid-send in _flushPendingMessages:
        // _prependRetainedAuthFrames moves E1 to pendingAuthedMessages.
        await relay.disconnect();
        await pumpEventQueue();

        // Resuming E1 returns false, then iteration 1 fails E2 on the closed
        // socket; E2 must follow E1 in pendingAuthedMessages instead of
        // jumping ahead in pendingMessages.
        relay.firstEventSendResult.complete(false);
        await pumpEventQueue();

        expect(relay.pendingMessages, isEmpty);
        expect(
          relay.pendingAuthedMessages
              .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
              .toList(),
          [firstId, secondId],
        );

        // Reconnect delivers E1 first, then E2 in exact FIFO order.
        pool.reconnect();
        await pumpEventQueue();
        final secondChannel = factory.lastChannel!;
        List<String> sentEventIds() => secondChannel.sentMessages
            .map((raw) => jsonDecode(raw) as List<dynamic>)
            .where((frame) => frame.first == 'EVENT')
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
            .toList();

        expect(sentEventIds(), [firstId]);
        secondChannel.simulateMessage(jsonEncode(['OK', firstId, true, '']));
        await pumpEventQueue();
        expect(sentEventIds(), [firstId, secondId]);
        expect(relay.pendingAuthedMessages, isEmpty);
      },
    );

    test(
      'resets the pending-AUTH drain deadline across an in-place reconnect',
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
        final pool = nostr.relayPool
          ..authProbeWindow = const Duration(milliseconds: 80);
        final relay = makeRelay(url);
        expect(await pool.add(relay), isTrue);
        await pumpEventQueue();
        relay.relayStatus.alwaysAuth = true;
        relay.pendingAuthedMessages.add([
          'EVENT',
          {'id': 'a' * 64},
        ]);

        final channel = factory.lastChannel!;
        pool.suspendIdleConnections(retainUrls: {});
        expect(channel.isClosed, isFalse);

        // Wait past half of the first authProbeWindow, then simulate an
        // in-place connection transition so the stale deadline and timer reset.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        relay.relayStatusCallback?.call();
        await pumpEventQueue();

        // Past the original 80ms deadline, the reconnected socket is NOT
        // closed immediately by the stale timer.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(channel.isClosed, isFalse);
        expect(pool.isConnectionSuspended(url), isFalse);

        // A fresh drain cycle on the new socket still settles cleanly after a
        // full authProbeWindow without requiring unrelated inbound traffic.
        final drained = pool.connectionStatusChanges.firstWhere(
          pool.isConnectionSuspended,
        );
        expect(await drained, url);
        expect(channel.isClosed, isTrue);
      },
    );

    for (final replaceSocket in [false, true]) {
      test('preserves FIFO order when E2 fails on a broken socket while E1 is '
          'retained for AUTH retry (replaceSocket: $replaceSocket)', () async {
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
        final old = makeRelay(url);
        expect(await pool.add(old), isTrue);
        await pumpEventQueue();

        final firstId = '1' * 64;
        final secondId = '2' * 64;

        // E1 succeeds on the live unauthenticated socket and is retained in
        // _sentFramesForAuthRetry while awaiting OK/AUTH.
        expect(
          await pool.send([
            'EVENT',
            {'id': firstId},
          ]),
          isTrue,
        );
        expect(old.hasSentFramesForAuthRetry, isTrue);

        // Break the underlying sink so E2's write throws inside _doSend,
        // enqueuing ConnectionState.disconnected while returning false.
        await factory.lastChannel!.sink.close();
        expect(
          await pool.send([
            'EVENT',
            {'id': secondId},
          ]),
          isFalse,
        );
        await pumpEventQueue();

        expect(old.pendingMessages, isEmpty);
        expect(
          old.pendingAuthedMessages
              .map((frame) => (frame[1] as Map<String, dynamic>)['id'])
              .toList(),
          [firstId, secondId],
        );

        late final RelayBase active;
        if (replaceSocket) {
          final replacement = makeRelay(url);
          pool
            ..transferQueuedPublishesTo(replacement)
            ..remove(url);
          expect(await pool.add(replacement, autoSubscribe: true), isTrue);
          active = replacement;
        } else {
          pool.reconnect();
          active = old;
        }
        await pumpEventQueue();

        final recoveredChannel = factory.lastChannel!;
        List<String> sentEventIds() => recoveredChannel.sentMessages
            .map((raw) => jsonDecode(raw) as List<dynamic>)
            .where((frame) => frame.first == 'EVENT')
            .map((frame) => (frame[1] as Map<String, dynamic>)['id'] as String)
            .toList();

        expect(sentEventIds(), [firstId]);
        recoveredChannel.simulateMessage(jsonEncode(['OK', firstId, true, '']));
        await pumpEventQueue();
        expect(sentEventIds(), [firstId, secondId]);
        expect(active.pendingMessages, isEmpty);
        expect(active.pendingAuthedMessages, isEmpty);
      });
    }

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

        pool.suspendIdleConnections(retainUrls: {});
        await pumpEventQueue();
        expect(pool.isConnectionSuspended(url), isTrue);
        expect(relay.relayStatus.authed, isFalse);
        // Closing the socket forgets its challenge, so mark the relay as
        // gating only now, or both variants would take the same path.
        if (requiresAuth) {
          relay.relayStatus.alwaysAuth = true;
        }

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
