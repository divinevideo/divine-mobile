// ABOUTME: Tests for HeldPostEvent: the stored form of the events a scheduled
// ABOUTME: post keeps back until it is public.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/models/held_post_event.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group(HeldPostEvent, () {
    final sound = Event(
      testPubkeyFromSeed(1),
      1063,
      const [
        ['url', 'https://cdn.example.com/sound.wav'],
      ],
      'Plants',
      createdAt: 1800000000,
    )..sig = 'signature';

    test('survives being stored', () {
      final events = [
        HeldPostEvent(
          sound,
          savesToMySounds: true,
          handOff: HeldEventHandOff.held,
        ),
      ];

      final restored = HeldPostEvent.decodeAll(HeldPostEvent.encodeAll(events));

      expect(restored, events);
      expect(restored.single.event.toJson(), sound.toJson());
      expect(
        restored.single.publishAtUtc,
        DateTime.fromMillisecondsSinceEpoch(1800000000000, isUtc: true),
      );
    });

    test('stores no events as null, and reads null as none', () {
      expect(HeldPostEvent.encodeAll(const []), isNull);
      expect(HeldPostEvent.decodeAll(null), isEmpty);
    });

    test('takes an unknown hand-off for one the relay may hold', () {
      final stored = jsonDecode(
        HeldPostEvent.encodeAll([HeldPostEvent(sound)])!,
      ) as List<dynamic>;
      (stored.single as Map<String, dynamic>)['hand_off'] = 'from_the_future';

      final restored = HeldPostEvent.decodeAll(jsonEncode(stored)).single;

      expect(restored.mayBeHeldByRelay, isTrue);
    });
  });
}
