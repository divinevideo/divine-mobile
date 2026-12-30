// ABOUTME: Tests legacy and current following-list cache record decoding.
// ABOUTME: Pins the shared persistence contract used by app bootstrap code.

import 'package:follow_repository/follow_repository.dart';
import 'package:test/test.dart';

void main() {
  group('FollowingCacheRecord', () {
    test('reads the legacy bare-array format', () {
      final record = FollowingCacheRecord.decode('["alice","bob"]');

      expect(record.pubkeys, ['alice', 'bob']);
      expect(record.createdAt, isNull);
      expect(record.eventId, isNull);
      expect(record.needsMigration, isTrue);
    });

    test('round-trips the versioned format', () {
      final encoded = FollowingCacheRecord(
        pubkeys: const ['alice', 'bob'],
        createdAt: 1234,
        eventId: 'event-id',
      ).encode();

      final record = FollowingCacheRecord.decode(encoded);
      expect(record.pubkeys, ['alice', 'bob']);
      expect(record.createdAt, 1234);
      expect(record.eventId, 'event-id');
      expect(record.broadcastPending, isFalse);
      expect(record.pendingAdded, isEmpty);
      expect(record.pendingRemoved, isEmpty);
      expect(record.needsMigration, isFalse);
      expect(encoded, isNot(contains('broadcast_pending')));
    });

    test('round-trips withheld broadcast state and pending diff', () {
      final encoded = FollowingCacheRecord(
        pubkeys: const ['alice', 'carol'],
        createdAt: 1234,
        eventId: 'event-id',
        broadcastPending: true,
        pendingAdded: const ['carol'],
        pendingRemoved: const ['bob'],
      ).encode();

      final record = FollowingCacheRecord.decode(encoded);
      expect(record.pubkeys, ['alice', 'carol']);
      expect(record.createdAt, 1234);
      expect(record.eventId, 'event-id');
      expect(record.broadcastPending, isTrue);
      expect(record.pendingAdded, ['carol']);
      expect(record.pendingRemoved, ['bob']);
      expect(record.needsMigration, isFalse);
    });

    test('ignores pending diffs when broadcast_pending is absent or false', () {
      final record = FollowingCacheRecord.decode(
        '{"v":2,"created_at":1234,"id":"event-id","pubkeys":["alice"],'
        '"pending_added":["carol"],"pending_removed":["bob"]}',
      );

      expect(record.broadcastPending, isFalse);
      expect(record.pendingAdded, isEmpty);
      expect(record.pendingRemoved, isEmpty);
    });

    test('rejects an object without pubkeys', () {
      expect(
        () => FollowingCacheRecord.decode('{"v":2}'),
        throwsFormatException,
      );
    });
  });
}
