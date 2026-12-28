import 'dart:async';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('conversation dismissal persistence', () {
    late AppDatabase database;
    late Directory temp;
    final owner = 'a' * 64;
    final peer = 'b' * 64;
    final id = 'c' * 64;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('dismissal_persistence_');
      database = AppDatabase.test(NativeDatabase(File('${temp.path}/db')));
    });
    tearDown(() async {
      await database.close();
      await temp.delete(recursive: true);
    });

    Future<void> replay({
      String? account,
      int timestamp = 100,
      bool read = false,
      bool force = false,
    }) => database.conversationsDao.upsertConversation(
      id: id,
      participantPubkeys: '["$owner","$peer"]',
      isGroup: false,
      createdAt: 100,
      lastMessageTimestamp: timestamp,
      ownerPubkey: account ?? owner,
      isRead: read,
      forceUpdateLastMessage: force,
    );

    Future<void> message(
      String messageId, {
      int timestamp = 100,
      String? sender,
    }) => database.directMessagesDao.insertMessage(
      id: messageId,
      conversationId: id,
      senderPubkey: sender ?? peer,
      content: 'Message',
      createdAt: timestamp,
      giftWrapId: messageId,
      ownerPubkey: owner,
    );

    Future<void> dismiss() => database.conversationsDao.setDismissed(
      id,
      ownerPubkey: owner,
      dismissed: true,
    );

    Future<bool> isDismissed({String? account}) async =>
        (await database.conversationsDao.getConversation(
          id,
          ownerPubkey: account ?? owner,
        ))!.isDismissed;

    Future<void> switchAway() async {
      await database.directMessagesDao.clearForAccountSwitch(owner);
      await database.conversationsDao.clearForAccountSwitch(owner);
    }

    test('synced dismissal sees unknown same-second legacy messages', () async {
      await database.directMessagesDao.insertMessage(
        id: 'legacy-new',
        conversationId: id,
        senderPubkey: peer,
        content: 'legacy',
        createdAt: 100,
        giftWrapId: 'legacy-wrap',
      );
      await database.conversationsDao.upsertConversation(
        id: id,
        participantPubkeys: '["$owner","$peer"]',
        isGroup: false,
        createdAt: 100,
        lastMessageTimestamp: 100,
        isRead: false,
      );
      await database.conversationsDao.applySyncedDismissal(
        id,
        ownerPubkey: owner,
        dismissed: true,
        boundaryTimestamp: 100,
        knownMessageIds: {'known'},
      );
      expect(await isDismissed(), isFalse);
      expect(
        (await database.conversationsDao.getConversation(
          id,
          ownerPubkey: owner,
        ))!.isRead,
        isFalse,
      );
    });

    test(
      'synced boundary precedes history; a same-second new ID restores it',
      () async {
        await database.conversationsDao.applySyncedDismissal(
          id,
          ownerPubkey: owner,
          dismissed: true,
          boundaryTimestamp: 100,
          knownMessageIds: {'known'},
        );
        await message('known');
        await replay();
        expect(await isDismissed(), isTrue);
        await message('new');
        await replay();
        expect(await isDismissed(), isFalse);
        // Replaying the same account intent must not hide that new arrival.
        await database.conversationsDao.applySyncedDismissal(
          id,
          ownerPubkey: owner,
          dismissed: true,
          boundaryTimestamp: 100,
          knownMessageIds: {'known'},
        );
        expect(await isDismissed(), isFalse);
        expect(
          (await database.conversationsDao.getConversation(
            id,
            ownerPubkey: owner,
          ))!.isRead,
          isFalse,
        );
      },
    );

    test(
      'remote dismissal never reads newer local messages or another account',
      () async {
        await replay(timestamp: 200);
        await replay(account: peer, timestamp: 50);
        await database.conversationsDao.applySyncedDismissal(
          id,
          ownerPubkey: owner,
          dismissed: true,
          boundaryTimestamp: 100,
        );
        expect(await isDismissed(), isFalse);
        expect(await isDismissed(account: peer), isFalse);
        final row = (await database.conversationsDao.getConversation(
          id,
          ownerPubkey: owner,
        ))!;
        expect(row.lastMessageTimestamp, 200);
        expect(row.isRead, isFalse);
      },
    );

    test(
      'rebuilding history after account cleanup retains dismissal',
      () async {
        await replay();
        await database.conversationsDao.setDismissed(
          id,
          ownerPubkey: owner,
          dismissed: true,
        );
        expect(
          (await database.conversationsDao.getConversation(
            id,
            ownerPubkey: owner,
          ))!.isDismissed,
          isTrue,
        );
        await database.conversationsDao.clearForAccountSwitch(owner);
        expect(
          await database.conversationsDao.getConversation(
            id,
            ownerPubkey: owner,
          ),
          isNull,
        );
        await replay();
        final restored = (await database.conversationsDao.getConversation(
          id,
          ownerPubkey: owner,
        ))!;
        expect(restored.isDismissed, isTrue);
        expect(restored.isRead, isTrue);
        expect(restored.currentUserHasSent, isFalse);
      },
    );

    test(
      'replay and older history survive switching and reopening the database',
      () async {
        await message('d' * 64);
        await replay();
        await dismiss();
        await switchAway();
        await database.close();
        database = AppDatabase.test(NativeDatabase(File('${temp.path}/db')));
        await message('d' * 64);
        await replay();
        expect(await isDismissed(), isTrue);
        await message('e' * 64, timestamp: 90);
        await replay(timestamp: 90);
        expect(await isDismissed(), isTrue);
      },
    );

    test(
      'a distinct same-second incoming message clears the saved dismissal',
      () async {
        await message('d' * 64);
        await replay();
        await dismiss();
        await switchAway();
        await message('d' * 64);
        await replay();
        expect(await isDismissed(), isTrue);
        await message('e' * 64);
        await replay();
        expect(await isDismissed(), isFalse);
        await switchAway();
        await message('d' * 64);
        await replay();
        expect(await isDismissed(), isFalse);
      },
    );

    for (final incoming in [true, false]) {
      test(
        'newer ${incoming ? 'incoming' : 'outgoing'} messages restore',
        () async {
          await message('d' * 64);
          await replay();
          await dismiss();
          await message(
            'e' * 64,
            timestamp: 101,
            sender: incoming ? peer : owner,
          );
          await replay(timestamp: 101, read: !incoming);
          expect(await isDismissed(), isFalse);
          expect(
            (await database.conversationsDao.getConversation(
              id,
              ownerPubkey: owner,
            ))!.isRead,
            !incoming,
          );
        },
      );
    }

    test('replaying a previously deleted message retains dismissal', () async {
      await message('d' * 64);
      await replay();
      await message('e' * 64, timestamp: 90);
      await database.directMessagesDao.markMessageDeleted(
        'd' * 64,
        ownerPubkey: owner,
      );
      // Sender deletion is a soft-delete; its id remains known even when the
      // preview is repaired to the older remaining message before dismissal.
      await replay(timestamp: 90, force: true);
      await dismiss();
      await switchAway();
      // Model the wrap arriving before its kind-5 deletion during recovery.
      await message('d' * 64);
      await replay();
      expect(await isDismissed(), isTrue);
      await database.directMessagesDao.markMessageDeleted(
        'd' * 64,
        ownerPubkey: owner,
      );
      await message('e' * 64, timestamp: 90);
      await replay(timestamp: 90, force: true);
      expect(await isDismissed(), isTrue);
    });

    test(
      'dismissal remembers message ids from a visible legacy cache row',
      () async {
        await database.directMessagesDao.insertMessage(
          id: 'd' * 64,
          conversationId: id,
          senderPubkey: peer,
          content: 'Legacy message',
          createdAt: 100,
          giftWrapId: 'e' * 64,
          ownerPubkey: '',
        );
        await replay(account: '');
        await dismiss();
        await switchAway();
        await message('d' * 64);
        await replay();
        expect(await isDismissed(), isTrue);
      },
    );

    test(
      'another known account cannot supply this account’s replay ids',
      () async {
        await database.directMessagesDao.insertMessage(
          id: 'd' * 64,
          conversationId: id,
          senderPubkey: peer,
          content: 'Other account copy',
          createdAt: 100,
          giftWrapId: 'e' * 64,
          ownerPubkey: peer,
        );
        await replay();
        await dismiss();
        await switchAway();
        await message('d' * 64);
        await replay();
        expect(await isDismissed(), isFalse);
      },
    );

    for (final timestamp in [100, 200, 201]) {
      test(
        'read cursor beyond dismissal classifies recovered '
        'timestamp $timestamp',
        () async {
          await message('d' * 64);
          await replay();
          await dismiss();
          // A self-addressed read marker can arrive before the rest of history.
          await database.conversationsDao.applyReadCursor(
            id,
            200,
            ownerPubkey: owner,
          );
          final before = (await database.conversationsDao.getConversation(
            id,
            ownerPubkey: owner,
          ))!;
          expect(before.lastReadTimestamp, 200);
          expect(before.isDismissed, isTrue);
          await message('e' * 64, timestamp: timestamp);
          await replay(timestamp: timestamp);
          final restored = (await database.conversationsDao.getConversation(
            id,
            ownerPubkey: owner,
          ))!;
          expect(restored.isDismissed, isFalse);
          expect(restored.lastReadTimestamp, 200);
          expect(restored.isRead, timestamp <= 200);
        },
      );
    }

    test('metadata-only refresh classifies stored incoming arrivals', () async {
      await message('d' * 64);
      await replay();
      await dismiss();
      await database.conversationsDao.applyReadCursor(
        id,
        200,
        ownerPubkey: owner,
      );
      await message('e' * 64, timestamp: 200);
      await database.conversationsDao.upsertConversation(
        id: id,
        participantPubkeys: '["$owner","$peer"]',
        isGroup: false,
        createdAt: 100,
        ownerPubkey: owner,
      );
      final row = (await database.conversationsDao.getConversation(
        id,
        ownerPubkey: owner,
      ))!;
      expect(row.isDismissed, isFalse);
      expect(row.isRead, isTrue);
      expect(row.lastReadTimestamp, 200);
    });

    test('watches the dismissed ids, with or without a stored row', () async {
      final dao = database.conversationsDao;
      final ids = StreamIterator(dao.watchDismissedIds(ownerPubkey: owner));
      addTearDown(ids.cancel);
      expect(await ids.moveNext(), isTrue);
      expect(ids.current, isEmpty);

      await dao.applySyncedDismissal(id, ownerPubkey: owner, dismissed: true);

      expect(await ids.moveNext(), isTrue);
      expect(ids.current, equals({id}));
      expect(await dao.getConversation(id, ownerPubkey: owner), isNull);
      expect(await dao.watchDismissedIds(ownerPubkey: peer).first, isEmpty);

      await message('first');
      await replay();

      expect(await ids.moveNext(), isTrue);
      expect(ids.current, isEmpty);
    });

    test('explicit Restore removes the retained marker', () async {
      await replay();
      await dismiss();
      await database.conversationsDao.setDismissed(
        id,
        ownerPubkey: owner,
        dismissed: false,
      );
      await switchAway();
      await replay();
      expect(await isDismissed(), isFalse);
    });

    test(
      'account data deletion clears only that account’s retained state',
      () async {
        await replay();
        await dismiss();
        await replay(account: peer);
        expect(await isDismissed(account: peer), isFalse);
        await database.conversationsDao.setDismissed(
          id,
          ownerPubkey: peer,
          dismissed: true,
        );
        await switchAway();
        await database.conversationsDao.clearDismissalsForOwner(owner);
        await replay();
        expect(await isDismissed(), isFalse);
        expect(await isDismissed(account: peer), isTrue);
      },
    );

    group('ignoring your own messages (#12038)', () {
      Future<void> store(
        String messageId, {
        required int at,
        bool isOwn = false,
        bool ignoreOwnMessages = true,
      }) async {
        await message(messageId, timestamp: at, sender: isOwn ? owner : peer);
        await database.conversationsDao.upsertConversation(
          id: id,
          participantPubkeys: '["$owner","$peer"]',
          isGroup: false,
          createdAt: 100,
          lastMessageId: messageId,
          lastMessageTimestamp: at,
          lastMessageSenderPubkey: isOwn ? owner : peer,
          isRead: false,
          isNewMessage: true,
          ownerPubkey: owner,
          ignoreOwnMessages: ignoreOwnMessages,
        );
      }

      Future<({int timestamp, Set<String> knownMessageIds})> capture() async =>
          (await database.conversationsDao.captureDismissalBoundary(
            id,
            ownerPubkey: owner,
            ignoreOwnMessages: true,
          ))!;

      Future<void> apply(int through, Set<String> known) =>
          database.conversationsDao.applySyncedDismissal(
            id,
            ownerPubkey: owner,
            dismissed: true,
            boundaryTimestamp: through,
            knownMessageIds: known,
            ignoreOwnMessages: true,
          );

      test('the newest message from someone else sets the boundary', () async {
        await store('earlier', at: 90);
        await store('notice', at: 100);
        await store('report', at: 200, isOwn: true);

        final boundary = await capture();

        expect(boundary.timestamp, equals(100));
        expect(boundary.knownMessageIds, equals({'notice', 'report'}));
      });

      test('nothing left from someone else puts the boundary at the '
          'start', () async {
        await store('report', at: 200, isOwn: true);
        expect((await capture()).timestamp, isZero);

        await store('notice', at: 100);
        expect((await capture()).timestamp, equals(100));
        await database.directMessagesDao.markMessageDeleted(
          'notice',
          ownerPubkey: owner,
        );

        final boundary = await capture();

        expect(boundary.timestamp, isZero);
        expect(boundary.knownMessageIds, equals({'notice', 'report'}));
      });

      test('a chat kept across an account switch ends where it was '
          'read', () async {
        await store('notice', at: 100);
        await store('report', at: 200, isOwn: true);
        await database.conversationsDao.markAsRead(id, ownerPubkey: owner);
        await database.conversationsDao.retainMessageIdsForAccountSwitch(owner);
        await database.directMessagesDao.clearForAccountSwitch(owner);

        final boundary = await capture();

        expect(boundary.timestamp, equals(200));
        expect(boundary.knownMessageIds, equals({'report'}));
      });

      test('your own message still waiting to be sent does not set the '
          'boundary', () async {
        await database.conversationsDao.upsertConversation(
          id: id,
          participantPubkeys: '["$owner","$peer"]',
          isGroup: false,
          createdAt: 200,
          lastMessageId: 'report',
          lastMessageTimestamp: 200,
          lastMessageSenderPubkey: owner,
          ownerPubkey: owner,
        );

        final boundary = await capture();

        expect(boundary.timestamp, isZero);
        expect(boundary.knownMessageIds, equals({'report'}));
        await apply(boundary.timestamp, boundary.knownMessageIds);
        expect(await isDismissed(), isTrue);
        await store('report', at: 200, isOwn: true);
        expect(await isDismissed(), isTrue);
      });

      test('more of your own messages than a dismissal lists stay '
          'covered', () async {
        const listed = ConversationsDao.maxKnownOwnMessages;
        await store('notice', at: 100);
        for (var i = 1; i <= listed + 5; i++) {
          await store('report-$i', at: 100 + i, isOwn: true);
        }

        final boundary = await capture();

        expect(
          boundary.knownMessageIds,
          equals({
            'notice',
            for (var i = 6; i <= listed + 5; i++) 'report-$i',
          }),
        );
        await apply(boundary.timestamp, boundary.knownMessageIds);
        expect(await isDismissed(), isTrue);
      });

      test('the same messages elsewhere are dismissed and read', () async {
        await store('notice', at: 100);
        await store('report', at: 200, isOwn: true);

        await apply(100, {'notice', 'report'});

        final row = (await database.conversationsDao.getConversation(
          id,
          ownerPubkey: owner,
        ))!;
        expect(row.isDismissed, isTrue);
        expect(row.isRead, isTrue);
        expect(row.lastReadTimestamp, equals(100));
      });

      for (final (name, at, isOwn, staysDismissed) in [
        ('from someone else', 150, false, false),
        ('of your own from before the last known one', 150, true, true),
        ('of your own from the same second', 200, true, false),
        ('of your own from after it', 250, true, false),
      ]) {
        test(
          'an unknown message $name '
          '${staysDismissed ? 'leaves it dismissed' : 'brings it back'}',
          () async {
            await store('notice', at: 100);
            await store('report', at: 200, isOwn: true);
            await apply(100, {'notice', 'report'});
            expect(await isDismissed(), isTrue);

            await store('unknown', at: at, isOwn: isOwn);
            expect(await isDismissed(), equals(staysDismissed));

            await apply(100, {'notice', 'report'});
            expect(await isDismissed(), equals(staysDismissed));
          },
        );
      }

      test('without it, one of your own from before the last known one '
          'brings it back', () async {
        await store('notice', at: 100);
        await store('report', at: 200, isOwn: true);
        await apply(100, {'notice', 'report'});
        expect(await isDismissed(), isTrue);

        await store('unknown', at: 150, isOwn: true, ignoreOwnMessages: false);

        expect(await isDismissed(), isFalse);
      });

      test('an unknown message someone else took back leaves it dismissed '
          'and read', () async {
        await store('notice', at: 100);
        await store('unknown', at: 150);
        await store('report', at: 200, isOwn: true);
        await database.directMessagesDao.markMessageDeleted(
          'unknown',
          ownerPubkey: owner,
        );

        await apply(100, {'notice', 'report'});

        final row = (await database.conversationsDao.getConversation(
          id,
          ownerPubkey: owner,
        ))!;
        expect(row.isDismissed, isTrue);
        expect(row.isRead, isTrue);
      });

      test('a row whose unknown latest message is not stored stays in '
          'view', () async {
        await store('report', at: 200, isOwn: true);
        await database.directMessagesDao.clearForAccountSwitch(owner);

        await apply(100, {'notice'});
        expect(await isDismissed(), isFalse);

        await apply(100, {'notice', 'report'});
        expect(await isDismissed(), isTrue);
      });
    });
  });
}
