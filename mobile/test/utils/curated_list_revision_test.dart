// ABOUTME: Tests for ordering two copies of a curated list by relay revision.
// ABOUTME: Covers the date, the same-second tie and unsent local edits.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/curated_list_revision.dart';

CuratedList _revision({DateTime? updatedAt, String? eventId}) => CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  videoEventIds: const [],
  createdAt: DateTime.utc(2026),
  updatedAt: updatedAt ?? DateTime.utc(2026),
  nostrEventId: eventId,
);

void main() {
  group('isNewerListRevision', () {
    test('orders revisions by date', () {
      final older = _revision();
      final newer = _revision(updatedAt: DateTime.utc(2026, 1, 2));

      expect(isNewerListRevision(newer, older), isTrue);
      expect(isNewerListRevision(older, newer), isFalse);
    });

    test('breaks a tie within one second with the lowest event id', () {
      final lowest = _revision(eventId: 'a' * 64);
      final highest = _revision(
        updatedAt: DateTime.utc(2026, 1, 1, 0, 0, 0, 900),
        eventId: 'b' * 64,
      );

      expect(isNewerListRevision(lowest, highest), isTrue);
      expect(isNewerListRevision(highest, lowest), isFalse);
    });

    test('puts neither first when a tie has an unpublished copy', () {
      final published = _revision(eventId: 'a' * 64);
      final unpublished = _revision();

      expect(isNewerListRevision(published, unpublished), isFalse);
      expect(isNewerListRevision(unpublished, published), isFalse);
    });
  });

  group('relayRevisionOf', () {
    test('is the revision an unsent edit was made on', () {
      final baseline = _revision(eventId: 'a' * 64);
      final edited = baseline.copyWith(
        name: 'Coast days',
        updatedAt: DateTime.utc(2026, 1, 9),
      );

      expect(
        relayRevisionOf(
          edited.copyWith(
            localEditDraft: CuratedListEditDraft(
              baseline: baseline,
              desired: edited,
            ),
          ),
        ),
        equals(baseline),
      );
    });

    test('is the list itself without an unsent edit', () {
      final list = _revision(eventId: 'a' * 64);

      expect(relayRevisionOf(list), same(list));
    });
  });
}
