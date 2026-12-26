import 'dart:async';

import 'package:dm_repository/dm_repository.dart' show DmTicketState;
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_ticket_registration.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final owner = 'a' * 64;
  setUp(() => SharedPreferences.setMockInitialValues({}));
  group('stored ticket delivery', () {
    test('delivery markers require the exact owner, notify URL, relay '
        'and push public key', () async {
      final prefs = await SharedPreferences.getInstance();
      const relay = 'wss://relay.example';
      const notify = 'https://notify.example/api/dm/notify';
      final key = 'b' * 64;
      DmTicketDeliveryStore history(
        String relayUrl,
        String notifyUrl,
        String pushKey,
      ) => DmTicketDeliveryStore(prefs, (
        relayUrl: relayUrl,
        notifyUrl: notifyUrl,
        pushServicePubkey: pushKey,
      ));
      final original = history(relay, notify, key);
      final delivery = (at: DateTime(2026, 12, 7), state: 'covered');
      await original.markPublished(owner, delivery);
      expect(original.lastPublished(owner.toUpperCase()), delivery);
      expect(original.everPublished('c' * 64), isFalse);
      for (final other in [
        history('wss://other.example', notify, key),
        history(relay, '$notify/other', key),
        history(relay, notify, 'd' * 64),
      ]) {
        expect(other.everPublished(owner), isFalse);
        expect(other.hasUnboundPublication(owner), isFalse);
        expect(other.lastPublished(owner), isNull);
      }
    });

    test('round-trips when and what the last publish covered', () {
      final delivery = (at: DateTime(2026, 12, 7, 9, 30), state: 'ab:cd');

      expect(
        DmTicketDeliveryStore.decodeTicketDelivery(
          DmTicketDeliveryStore.encodeTicketDelivery(delivery),
        ),
        equals(delivery),
      );
    });

    test('reads nothing from the bare flag an earlier build stored, from '
        'nothing, or from a damaged value', () {
      for (final stored in <Object?>[true, null, '', 'no-separator', 'x:y']) {
        expect(
          DmTicketDeliveryStore.decodeTicketDelivery(stored),
          isNull,
          reason: '$stored',
        );
      }
    });
  });

  group('capPublishedTicketHashes', () {
    test('reserves space for revocations above the server active limit', () {
      final active = List.generate(2400, (index) => 'active-$index');
      final revoked = List.generate(400, (index) => 'revoked-$index');

      final capped = capPublishedTicketHashes(
        active: active,
        revoked: revoked,
      );

      expect(capped.active, active.take(2000).toList());
      expect(capped.revoked, revoked);
      expect(capped.overflow, 400);
    });

    test('keeps everything under the cap', () {
      final capped = capPublishedTicketHashes(
        active: ['a1', 'a2'],
        revoked: ['r1', 'r2'],
        cap: 4,
      );

      expect(capped.active, equals(['a1', 'a2']));
      expect(capped.revoked, equals(['r1', 'r2']));
      expect(capped.overflow, isZero);
    });

    test(
      'makes space for every revocation before allocating active hashes',
      () {
        final capped = capPublishedTicketHashes(
          active: ['a1', 'a2', 'a3'],
          revoked: ['r-newest', 'r-older', 'r-oldest'],
          cap: 4,
        );

        expect(capped.active, ['a1']);
        expect(capped.revoked, ['r-newest', 'r-older', 'r-oldest']);
        expect(capped.overflow, 2);
      },
    );

    test('keeps the newest active hashes when they alone are over, and '
        'counts the rest', () {
      final capped = capPublishedTicketHashes(
        active: ['a-newest', 'a2', 'a3', 'a-oldest'],
        revoked: ['r1'],
        cap: 3,
      );

      expect(capped.active, ['a-newest', 'a2']);
      expect(capped.revoked, ['r1']);
      expect(capped.overflow, 2);
    });
  });

  group('afterHistoryDrain', () {
    test('emits nothing until the history drain completes', () async {
      final drained = StreamController<bool>();
      final states = StreamController<DmTicketState>.broadcast();
      final emitted = <DmTicketFeed>[];
      final subscription = DmTicketRegistration.afterHistoryDrain(
        owner: owner,
        historyDrained: drained.stream,
        states: states.stream,
      ).listen(emitted.add);
      addTearDown(subscription.cancel);

      drained.add(false);
      await pumpEventQueue();
      states.add((
        active: {'early'},
        revoked: <String>{},
        withheld: <String>{},
      ));
      await pumpEventQueue();
      expect(emitted, isEmpty);

      drained.add(true);
      await pumpEventQueue();
      states.add((active: {'h1'}, revoked: {'t1'}, withheld: {'pending'}));
      await pumpEventQueue();

      expect(emitted.single.owner, equals(owner));
      expect(emitted.single.active, equals({'h1'}));
      expect(emitted.single.revoked, equals({'t1'}));
      expect(emitted.single.withheld, {'pending'});
    });
  });
}
