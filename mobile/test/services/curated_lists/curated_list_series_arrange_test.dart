// ABOUTME: Verifies how a creator's new episode order merges with what the
// ABOUTME: series holds by the time it is saved.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/services/curated_list_service.dart';

import '../../helpers/test_pubkeys.dart';

final String _owner = testPubkeyFromSeed(1);
final String _guestVideo = '34236:${testPubkeyFromSeed(2)}:guest';

/// An item the list holds by event id, which is not an episode reference.
final String _eventId = 'a' * 64;

String _episode(int number) => '34236:$_owner:episode-$number';

CuratedList _series(List<String> items) => CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  pubkey: _owner,
  videoEventIds: items,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

void main() {
  group('arrangedSeriesItems', () {
    test('puts the episodes in the new order, without the removed ones', () {
      expect(
        arrangedSeriesItems(
          _series([_episode(1), _episode(2), _episode(3)]),
          before: [_episode(1), _episode(2), _episode(3)],
          after: [_episode(3), _episode(1)],
        ),
        equals([_episode(3), _episode(1)]),
      );
    });

    test('puts an episode another device added last', () {
      expect(
        arrangedSeriesItems(
          _series([_episode(1), _episode(3), _episode(2)]),
          before: [_episode(1), _episode(2)],
          after: [_episode(2), _episode(1)],
        ),
        equals([_episode(2), _episode(1), _episode(3)]),
      );
    });

    test("takes an episode out of another device's newer order", () {
      expect(
        arrangedSeriesItems(
          _series([_episode(4), _episode(3), _episode(2), _episode(1)]),
          before: [_episode(1), _episode(2), _episode(3)],
          after: [_episode(1), _episode(3)],
        ),
        equals([_episode(4), _episode(3), _episode(1)]),
      );
    });

    test('does not bring back an episode another device removed', () {
      expect(
        arrangedSeriesItems(
          _series([_episode(1), _episode(3)]),
          before: [_episode(1), _episode(2), _episode(3)],
          after: [_episode(3), _episode(2), _episode(1)],
        ),
        equals([_episode(3), _episode(1)]),
      );
    });

    test('leaves what is not an episode where it is', () {
      expect(
        arrangedSeriesItems(
          _series([_episode(1), _guestVideo, _eventId, _episode(2)]),
          before: [_episode(1), _episode(2)],
          after: [_episode(2), _episode(1)],
        ),
        equals([_episode(2), _guestVideo, _eventId, _episode(1)]),
      );
    });

    test('drops the other names of a removed episode', () {
      expect(
        arrangedSeriesItems(
          _series([_episode(1), _guestVideo, _eventId, _episode(2)]),
          before: [_episode(1), _episode(2)],
          after: [_episode(2)],
          removedAliases: {_eventId},
        ),
        equals([_episode(2), _guestVideo]),
      );
    });
  });
}
