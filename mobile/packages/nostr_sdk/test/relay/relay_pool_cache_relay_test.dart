// ABOUTME: Tests which events RelayPool copies to its cache relay: what a
// ABOUTME: relay sends is copied, except the kinds that must never be stored.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

/// Relay that records what it was sent and answers only when the test says.
class _ScriptedRelay extends Relay {
  _ScriptedRelay(String url) : super(url, RelayStatus(url));

  final List<List<dynamic>> sentMessages = [];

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
    sentMessages.add(message);
    return true;
  }

  Future<void> deliver(List<dynamic> json) async {
    final handler = onMessage;
    expect(handler, isNotNull, reason: 'RelayPool did not wire onMessage');
    final dynamic result = handler!(this, json);
    if (result is Future) await result;
  }
}

const _privateKey =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

const _queryId = 'cache-copy-query';

void main() {
  group(RelayPool, () {
    group('cache relay', () {
      late Nostr nostr;
      late _ScriptedRelay relay;
      late _ScriptedRelay cache;

      setUp(() async {
        nostr = Nostr(
          LocalNostrSigner(_privateKey),
          const [],
          (url) => RelayBase(url, RelayStatus(url)),
        );
        relay = _ScriptedRelay('wss://relay.example');
        cache = _ScriptedRelay('wss://cache.example')
          ..relayStatus.relayType = RelayType.cache;
        expect(await nostr.relayPool.add(relay), isTrue);
        expect(
          await nostr.relayPool.add(cache, relayType: RelayType.cache),
          isTrue,
        );
        await nostr.relayPool.query(
          [
            {
              'kinds': [EventKind.textNote, EventKind.ephemeralGiftWrap],
            },
          ],
          (_) {},
          id: _queryId,
        );
      });

      /// Sends a signed event of [kind] from the relay for the query.
      Future<Event> deliverFromRelay(int kind) async {
        final event = await nostr.nostrSigner.signEvent(
          Event(await nostr.ensurePublicKey(), kind, const [], 'kind $kind'),
        );
        await relay.deliver(['EVENT', _queryId, event!.toJson()]);
        return event;
      }

      Iterable<String?> copiedIds() => cache.sentMessages
          .where((message) => message.first == 'EVENT')
          .map(
            (message) => (message[1] as Map<String, dynamic>)['id'] as String?,
          );

      test('gets a copy of an event a relay sends', () async {
        final note = await deliverFromRelay(EventKind.textNote);

        expect(copiedIds(), contains(note.id));
      });

      test('never gets an ephemeral gift wrap', () async {
        final wrap = await deliverFromRelay(EventKind.ephemeralGiftWrap);
        // Positive control: the same path still copies an ordinary event.
        final note = await deliverFromRelay(EventKind.textNote);

        expect(copiedIds(), contains(note.id));
        expect(copiedIds(), isNot(contains(wrap.id)));
      });
    });
  });
}
