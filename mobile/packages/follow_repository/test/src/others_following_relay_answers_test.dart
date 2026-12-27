// ABOUTME: Tests what FollowRepository.getOthersFollowing makes of relays that
// ABOUTME: answer late, refuse or stay silent, over the real relay pool.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

class _MockRelayManager extends Mock implements RelayManager {}

const _viewerKey =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _targetKey =
    '6ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

const _firstUrl = 'wss://first.example';
const _secondUrl = 'wss://second.example';
const _fast = Duration(milliseconds: 200);

/// A connected relay that answers every REQ after [answerAfter], or never when
/// it is null: with [events] and an `EOSE` carrying [eoseHints], or with
/// [refusal] as a `CLOSED`. One that does not [takeReqs] fails to send them, as
/// a dead connection does.
class _ScriptedRelay extends Relay {
  _ScriptedRelay(
    String url, {
    this.events = const [],
    this.answerAfter,
    this.refusal,
    this.eoseHints = const [],
    this.takeReqs = true,
    int relayType = RelayType.normal,
  }) : super(url, RelayStatus(url, relayType: relayType));

  final List<Event> events;
  final Duration? answerAfter;
  final String? refusal;
  final List<String> eoseHints;
  final bool takeReqs;

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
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
    if (message.first == 'REQ' && !takeReqs) return false;
    final after = answerAfter;
    if (message.first == 'REQ' && after != null) {
      final subId = message[1] as String;
      Timer(after, () => unawaited(_answer(subId)));
    }
    return true;
  }

  Future<void> _answer(String subId) async {
    final reason = refusal;
    final frames = reason != null
        ? [
            ['CLOSED', subId, reason],
          ]
        : [
            for (final event in events) ['EVENT', subId, event.toJson()],
            ['EOSE', subId, if (eoseHints.isNotEmpty) eoseHints],
          ];
    for (final frame in frames) {
      final dynamic handled = onMessage!(this, frame);
      if (handled is Future) await handled;
    }
  }
}

void main() {
  group(IncompleteFollowingLookupException, () {
    test('toString says that the answer was incomplete', () {
      expect(
        const IncompleteFollowingLookupException().toString(),
        contains('did not show that there is none'),
      );
    });
  });

  group('FollowRepository.getOthersFollowing', () {
    final target = getPublicKey(_targetKey);
    final followed = getPublicKey(_viewerKey);
    late Event contactList;

    setUpAll(() {
      contactList = Event(
        target,
        EventKind.contactList,
        [
          ['p', followed],
        ],
        '',
        createdAt: 1700000000,
      )..sign(_targetKey);
    });

    /// Reads [target]'s list from [relays], and says how long that took.
    ({FollowingSnapshot? snapshot, Object? error, Duration took}) read(
      List<_ScriptedRelay> relays,
    ) => fakeAsync((async) {
      final nostr = Nostr(
        LocalNostrSigner(_viewerKey),
        [],
        _ScriptedRelay.new,
      );
      for (final relay in relays) {
        unawaited(nostr.relayPool.add(relay));
      }
      async.flushMicrotasks();
      final urls = [for (final relay in relays) relay.url];
      final relayManager = _MockRelayManager();
      when(() => relayManager.connectedRelays).thenReturn(urls);
      when(() => relayManager.configuredRelays).thenReturn(urls);
      when(() => relayManager.isRelayAllowed(any())).thenReturn(true);
      when(() => relayManager.diagnosticsSink).thenReturn(null);
      when(relayManager.retryDisconnectedRelays).thenAnswer((_) async {});
      final repository = FollowRepository(
        nostrClient: NostrClient.forTesting(
          nostr: nostr,
          relayManager: relayManager,
        ),
        indexerRelayUrls: const [],
      );

      FollowingSnapshot? snapshot;
      Object? error;
      Duration? took;
      final start = async.elapsed;
      unawaited(
        repository
            .getOthersFollowing(target)
            .then<void>(
              (value) => snapshot = value,
              onError: (Object e) => error = e,
            )
            .whenComplete(() => took = async.elapsed - start),
      );
      async.elapse(const Duration(minutes: 1));
      return (snapshot: snapshot, error: error, took: took!);
    });

    test('fails when the only relay never answers', () {
      final result = read([_ScriptedRelay(_firstUrl)]);

      expect(result.error, isA<IncompleteFollowingLookupException>());
      expect(result.took, const Duration(seconds: 8));
    });

    test('returns a list that takes longer than five seconds', () {
      final result = read([
        _ScriptedRelay(
          _firstUrl,
          events: [contactList],
          answerAfter: const Duration(milliseconds: 6300),
        ),
      ]);

      expect(result.error, isNull);
      expect(result.snapshot?.pubkeys, [followed]);
    });

    test('waits for the relay holding the list after another answers that it '
        'has none', () {
      final result = read([
        _ScriptedRelay(_firstUrl, answerAfter: _fast),
        _ScriptedRelay(
          _secondUrl,
          events: [contactList],
          answerAfter: const Duration(seconds: 4),
        ),
      ]);

      expect(result.error, isNull);
      expect(result.snapshot?.pubkeys, [followed]);
    });

    test('fails when one relay has no list and the other never answers', () {
      final result = read([
        _ScriptedRelay(_firstUrl, answerAfter: _fast),
        _ScriptedRelay(_secondUrl),
      ]);

      expect(result.error, isA<IncompleteFollowingLookupException>());
      expect(result.took, lessThan(const Duration(seconds: 10)));
    });

    test('fails when the only relay refuses the read', () {
      final result = read([
        _ScriptedRelay(
          _firstUrl,
          answerAfter: _fast,
          refusal: 'restricted: members only',
        ),
      ]);

      expect(result.error, isA<IncompleteFollowingLookupException>());
    });

    test('fails when the relay says it may be holding events back', () {
      final result = read([
        _ScriptedRelay(_firstUrl, answerAfter: _fast, eoseHints: ['auth']),
      ]);

      expect(result.error, isA<IncompleteFollowingLookupException>());
    });

    test('fails when only the cache on this device answers', () {
      final result = read([
        _ScriptedRelay(
          _firstUrl,
          answerAfter: _fast,
          relayType: RelayType.cache,
        ),
      ]);

      expect(result.error, isA<IncompleteFollowingLookupException>());
    });

    test('fails when no relay is connected', () {
      expect(read([]).error, isA<IncompleteFollowingLookupException>());
    });

    test('returns an empty list when every relay answers that it has none', () {
      final result = read([
        _ScriptedRelay(_firstUrl, answerAfter: _fast),
        _ScriptedRelay(
          _secondUrl,
          answerAfter: const Duration(seconds: 3),
        ),
      ]);

      expect(result.error, isNull);
      expect(result.snapshot?.pubkeys, isEmpty);
    });

    test('returns an empty list when a relay has none and the other does not '
        'serve the viewer', () {
      final result = read([
        _ScriptedRelay(_firstUrl, answerAfter: _fast),
        _ScriptedRelay(
          _secondUrl,
          answerAfter: _fast,
          refusal: 'restricted: members only',
        ),
      ]);

      expect(result.error, isNull);
      expect(result.snapshot?.pubkeys, isEmpty);
      expect(result.took, _fast);
    });

    test('returns an empty list when a relay has none and the other could not '
        'be asked', () {
      final result = read([
        _ScriptedRelay(_firstUrl, answerAfter: _fast),
        _ScriptedRelay(_secondUrl, takeReqs: false),
      ]);

      expect(result.error, isNull);
      expect(result.snapshot?.pubkeys, isEmpty);
    });

    test('does not hold a found list back for a relay that never answers', () {
      final result = read([
        _ScriptedRelay(_firstUrl, events: [contactList], answerAfter: _fast),
        _ScriptedRelay(_secondUrl),
      ]);

      expect(result.snapshot?.pubkeys, [followed]);
      expect(result.took, lessThan(const Duration(seconds: 2)));
    });
  });
}
