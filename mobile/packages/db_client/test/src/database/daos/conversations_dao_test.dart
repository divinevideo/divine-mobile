// ABOUTME: Unit tests for ConversationsDao with CRUD, reactive watch streams,
// ABOUTME: unread counts, and ordering operations.

import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event_kind.dart';

void main() {
  late AppDatabase database;
  late ConversationsDao dao;
  late String tempDbPath;

  setUp(() async {
    final tempDir = Directory.systemTemp.createTempSync(
      'conversations_dao_test_',
    );
    tempDbPath = '${tempDir.path}/test.db';

    database = AppDatabase.test(NativeDatabase(File(tempDbPath)));
    dao = database.conversationsDao;
  });

  tearDown(() async {
    await database.close();
    final file = File(tempDbPath);
    if (file.existsSync()) {
      file.deleteSync();
    }
    final dir = Directory(tempDbPath).parent;
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  });

  group(ConversationsDao, () {
    group('request dismissal', () {
      Future<void> seed(String owner, {int timestamp = 100}) =>
          dao.upsertConversation(
            id: 'a' * 64,
            participantPubkeys: '["${'b' * 64}","${'c' * 64}"]',
            isGroup: false,
            createdAt: 50,
            lastMessageTimestamp: timestamp,
            lastMessageContent: 'Keep this message',
            ownerPubkey: owner,
            isRead: false,
          );

      test('dismisses and marks read only the requested account', () async {
        await seed('b' * 64);
        await seed('c' * 64);
        await dao.setDismissed(
          'a' * 64,
          ownerPubkey: 'b' * 64,
          dismissed: true,
        );
        final own = (await dao.getConversation(
          'a' * 64,
          ownerPubkey: 'b' * 64,
        ))!;
        final other = (await dao.getConversation(
          'a' * 64,
          ownerPubkey: 'c' * 64,
        ))!;
        expect(own.isDismissed, isTrue);
        expect(own.isRead, isTrue);
        expect(own.lastReadTimestamp, 100);
        expect(own.lastMessageContent, 'Keep this message');
        expect(own.currentUserHasSent, isFalse);
        expect(other.isDismissed, isFalse);
        expect(other.isRead, isFalse);
      });

      test('persists dismissal and restores without accepting', () async {
        await seed('b' * 64);
        await dao.setDismissed(
          'a' * 64,
          ownerPubkey: 'b' * 64,
          dismissed: true,
        );
        await database.close();
        database = AppDatabase.test(NativeDatabase(File(tempDbPath)));
        dao = database.conversationsDao;
        expect(
          (await dao.getConversation(
            'a' * 64,
            ownerPubkey: 'b' * 64,
          ))!.isDismissed,
          isTrue,
        );
        await dao.setDismissed(
          'a' * 64,
          ownerPubkey: 'b' * 64,
          dismissed: false,
        );
        final row = (await dao.getConversation(
          'a' * 64,
          ownerPubkey: 'b' * 64,
        ))!;
        expect(row.isDismissed, isFalse);
        expect(row.currentUserHasSent, isFalse);
        expect(row.lastMessageContent, 'Keep this message');
      });

      test('a preview refresh after a deletion keeps dismissal', () async {
        await seed('b' * 64);
        await dao.setDismissed(
          'a' * 64,
          ownerPubkey: 'b' * 64,
          dismissed: true,
        );
        // The deletion path force-writes the newest remaining message, whose
        // timestamp may be newer than the stored one after a duplicate merge.
        await dao.upsertConversation(
          id: 'a' * 64,
          participantPubkeys: '["${'b' * 64}","${'c' * 64}"]',
          isGroup: false,
          createdAt: 50,
          lastMessageTimestamp: 101,
          lastMessageContent: 'Remaining message',
          ownerPubkey: 'b' * 64,
          isRead: false,
          forceUpdateLastMessage: true,
        );
        final row = (await dao.getConversation(
          'a' * 64,
          ownerPubkey: 'b' * 64,
        ))!;
        expect(row.lastMessageContent, 'Remaining message');
        expect(row.isDismissed, isTrue);
      });

      test('only a newer message resurfaces a dismissed request', () async {
        await seed('b' * 64);
        await dao.setDismissed(
          'a' * 64,
          ownerPubkey: 'b' * 64,
          dismissed: true,
        );
        await seed('b' * 64, timestamp: 90);
        await seed('b' * 64);
        expect(
          (await dao.getConversation(
            'a' * 64,
            ownerPubkey: 'b' * 64,
          ))!.isDismissed,
          isTrue,
        );
        await database.directMessagesDao.insertMessage(
          id: 'd' * 64,
          conversationId: 'a' * 64,
          senderPubkey: 'c' * 64,
          content: 'New message',
          createdAt: 101,
          giftWrapId: 'e' * 64,
          ownerPubkey: 'b' * 64,
        );
        await seed('b' * 64, timestamp: 101);
        final row = (await dao.getConversation(
          'a' * 64,
          ownerPubkey: 'b' * 64,
        ))!;
        expect(row.isDismissed, isFalse);
        expect(row.isRead, isFalse);
      });
    });

    group('clearNip04ProtocolLatch', () {
      Future<void> seed({
        required String id,
        String? protocol,
        String? owner,
      }) => dao.upsertConversation(
        id: id,
        participantPubkeys: '["pubkey_a","pubkey_b"]',
        isGroup: false,
        createdAt: 1700000000,
        lastMessageContent: 'Hello!',
        lastMessageTimestamp: 1700000100,
        lastMessageSenderPubkey: 'pubkey_a',
        ownerPubkey: owner,
        dmProtocol: protocol,
      );

      test('clears a nip04 latch and reports that it did', () async {
        await seed(id: 'conv_1', protocol: 'nip04');

        expect(await dao.clearNip04ProtocolLatch('conv_1'), isTrue);
        expect((await dao.getConversation('conv_1'))!.dmProtocol, 'nip17');
      });

      test('is a no-op on a thread already nip17', () async {
        await seed(id: 'conv_1', protocol: 'nip17');

        // Reports false so the caller can log the transition exactly once
        // per thread rather than on every message.
        expect(await dao.clearNip04ProtocolLatch('conv_1'), isFalse);
        expect((await dao.getConversation('conv_1'))!.dmProtocol, 'nip17');
      });

      test('never sets a protocol on a thread that has none', () async {
        await seed(id: 'conv_1');

        // Only ever an upgrade: a null protocol is "not yet decided", and
        // stamping it here would invent a decision from a duplicate.
        expect(await dao.clearNip04ProtocolLatch('conv_1'), isFalse);
        expect((await dao.getConversation('conv_1'))!.dmProtocol, isNull);
      });

      test("does not touch another account's row", () async {
        await seed(id: 'conv_1', protocol: 'nip04', owner: 'owner_a');

        expect(
          await dao.clearNip04ProtocolLatch('conv_1', ownerPubkey: 'owner_b'),
          isFalse,
        );
        expect((await dao.getConversation('conv_1'))!.dmProtocol, 'nip04');
      });

      test('leaves the rest of the row alone', () async {
        await seed(id: 'conv_1', protocol: 'nip04');
        await dao.clearNip04ProtocolLatch('conv_1');

        // Narrow by design — the caller has learned one fact and must not be
        // able to rewrite the preview or timestamps through it.
        final row = (await dao.getConversation('conv_1'))!;
        expect(row.lastMessageContent, 'Hello!');
        expect(row.lastMessageTimestamp, 1700000100);
        expect(row.lastMessageSenderPubkey, 'pubkey_a');
      });
    });

    group('upsertConversation', () {
      test('inserts new conversation', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'Hello!',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: 'pubkey_a',
        );

        final result = await dao.getConversation('conv_1');
        expect(result, isNotNull);
        expect(result!.id, equals('conv_1'));
        expect(result.participantPubkeys, equals('["pubkey_a","pubkey_b"]'));
        expect(result.isGroup, isFalse);
        expect(result.lastMessageContent, equals('Hello!'));
        expect(result.lastMessageTimestamp, equals(1700000100));
        expect(result.lastMessageSenderPubkey, equals('pubkey_a'));
        expect(result.isRead, isTrue);
      });

      test('updates existing conversation with same ID', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'Hello!',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: 'pubkey_a',
        );

        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'Updated message',
          lastMessageTimestamp: 1700000200,
          lastMessageSenderPubkey: 'pubkey_b',
          isRead: false,
        );

        final result = await dao.getConversation('conv_1');
        expect(result, isNotNull);
        expect(result!.lastMessageContent, equals('Updated message'));
        expect(result.lastMessageTimestamp, equals(1700000200));
        expect(result.lastMessageSenderPubkey, equals('pubkey_b'));
        expect(result.isRead, isFalse);
      });

      test('inserts conversation with subject', () async {
        await dao.upsertConversation(
          id: 'conv_group',
          participantPubkeys: '["pubkey_a","pubkey_b","pubkey_c"]',
          isGroup: true,
          createdAt: 1700000000,
          subject: 'Group Chat',
        );

        final result = await dao.getConversation('conv_group');
        expect(result, isNotNull);
        expect(result!.isGroup, isTrue);
        expect(result.subject, equals('Group Chat'));
      });

      test(
        'does not overwrite newer preview with older timestamp (out-of-order '
        'gift-wrap protection)',
        () async {
          // Simulate newer message arriving first.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Newer message',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'pubkey_b',
          );

          // Out-of-order older message arrives — must NOT overwrite preview.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Older stale message',
            lastMessageTimestamp: 1700000100,
            lastMessageSenderPubkey: 'pubkey_a',
          );

          final result = await dao.getConversation('conv_1');
          expect(result, isNotNull);
          expect(result!.lastMessageContent, equals('Newer message'));
          expect(result.lastMessageTimestamp, equals(1700000200));
          expect(result.lastMessageSenderPubkey, equals('pubkey_b'));
        },
      );

      test('updates preview when new timestamp is strictly newer', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'First message',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: 'pubkey_a',
        );

        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'Second message',
          lastMessageTimestamp: 1700000200,
          lastMessageSenderPubkey: 'pubkey_b',
        );

        final result = await dao.getConversation('conv_1');
        expect(result, isNotNull);
        expect(result!.lastMessageContent, equals('Second message'));
        expect(result.lastMessageTimestamp, equals(1700000200));
        expect(result.lastMessageSenderPubkey, equals('pubkey_b'));
      });

      test(
        'forceUpdateLastMessage overwrites even with older timestamp',
        () async {
          // Simulate newer preview already stored.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Newer message',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'pubkey_b',
          );

          // Force refresh with older-but-correct remaining message
          // (post-delete).
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Remaining older message',
            lastMessageTimestamp: 1700000100,
            lastMessageSenderPubkey: 'pubkey_a',
            forceUpdateLastMessage: true,
          );

          final result = await dao.getConversation('conv_1');
          expect(result, isNotNull);
          expect(result!.lastMessageContent, equals('Remaining older message'));
          expect(result.lastMessageTimestamp, equals(1700000100));
          expect(result.lastMessageSenderPubkey, equals('pubkey_a'));
        },
      );

      test(
        'currentUserHasSent is only ever flipped true, never back to false',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            currentUserHasSent: true,
          );

          // Incoming message from other party with currentUserHasSent: false
          // must not clear the existing true value.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
          );

          final result = await dao.getConversation('conv_1');
          expect(result, isNotNull);
          expect(result!.currentUserHasSent, isTrue);
        },
      );

      test(
        'preserves existing nullable fields when conflict update omits them',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: true,
            createdAt: 1700000000,
            subject: 'Original Subject',
            ownerPubkey: 'owner_a',
            dmProtocol: 'nip04',
          );

          // The owner is part of the key now, so a conflicting upsert is one
          // that names the same owner. Omitting it would address the legacy
          // `''` row, which is a different conversation view (#6645).
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b","pubkey_c"]',
            isGroup: true,
            createdAt: 1700000100,
            ownerPubkey: 'owner_a',
          );

          final result = await dao.getConversation(
            'conv_1',
            ownerPubkey: 'owner_a',
          );
          expect(result, isNotNull);
          expect(result!.subject, equals('Original Subject'));
          expect(result.ownerPubkey, equals('owner_a'));
          expect(result.dmProtocol, equals('nip04'));
        },
      );

      test('each local account keeps its own view of one room', () async {
        // Two local accounts in one NIP-17 room derive the same conversation
        // id, because it hashes the participant set and carries no owner.
        // With a global key the second upsert took the row and the thread
        // vanished from the first account's inbox (#6645).
        await dao.upsertConversation(
          id: 'shared_room',
          participantPubkeys: '["peer","owner_a","owner_b"]',
          isGroup: true,
          createdAt: 1700000000,
          lastMessageContent: 'as account A sees it',
          lastMessageTimestamp: 1700000000,
          lastMessageSenderPubkey: 'peer',
          ownerPubkey: 'owner_a',
        );
        await dao.upsertConversation(
          id: 'shared_room',
          participantPubkeys: '["peer","owner_a","owner_b"]',
          isGroup: true,
          createdAt: 1700000001,
          lastMessageContent: 'as account B sees it',
          lastMessageTimestamp: 1700000001,
          lastMessageSenderPubkey: 'peer',
          ownerPubkey: 'owner_b',
        );

        final forA = await dao.getConversation(
          'shared_room',
          ownerPubkey: 'owner_a',
        );
        final forB = await dao.getConversation(
          'shared_room',
          ownerPubkey: 'owner_b',
        );

        expect(forA, isNotNull, reason: 'account A must keep its own room');
        expect(forA!.lastMessageContent, equals('as account A sees it'));
        expect(forB, isNotNull);
        expect(forB!.lastMessageContent, equals('as account B sees it'));
      });

      test('an owned conversation shadows its legacy copy', () async {
        await dao.upsertConversation(
          id: 'shared_room',
          participantPubkeys: '["peer"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'legacy copy',
          lastMessageTimestamp: 1700000000,
        );
        await dao.upsertConversation(
          id: 'shared_room',
          participantPubkeys: '["peer","owner_a"]',
          isGroup: false,
          createdAt: 1700000001,
          lastMessageContent: 'owned copy',
          lastMessageTimestamp: 1700000001,
          ownerPubkey: 'owner_a',
        );

        final single = await dao.getConversation(
          'shared_room',
          ownerPubkey: 'owner_a',
        );
        final listed = await dao.getAllConversations(ownerPubkey: 'owner_a');
        final watched = await dao
            .watchAllConversations(ownerPubkey: 'owner_a')
            .first;

        expect(single!.lastMessageContent, 'owned copy');
        expect(listed.map((row) => row.lastMessageContent), ['owned copy']);
        expect(watched.map((row) => row.lastMessageContent), ['owned copy']);
      });

      test(
        'a legacy conversation remains a fallback without an owned copy',
        () async {
          await dao.upsertConversation(
            id: 'legacy_room',
            participantPubkeys: '["peer"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'legacy copy',
            lastMessageTimestamp: 1700000000,
          );

          final result = await dao.getConversation(
            'legacy_room',
            ownerPubkey: 'owner_a',
          );

          expect(result!.lastMessageContent, 'legacy copy');
        },
      );

      test(
        'overwrites nullable fields when conflict update provides values',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            subject: 'Original Subject',
            ownerPubkey: 'owner_a',
            dmProtocol: 'nip04',
          );

          // Same owner: changing it would address a different row now that it
          // is part of the key (#6645).
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000100,
            subject: 'Updated Subject',
            ownerPubkey: 'owner_a',
            dmProtocol: 'nip17',
          );

          final result = await dao.getConversation(
            'conv_1',
            ownerPubkey: 'owner_a',
          );
          expect(result, isNotNull);
          expect(result!.subject, equals('Updated Subject'));
          expect(result.ownerPubkey, equals('owner_a'));
          expect(result.dmProtocol, equals('nip17'));
        },
      );

      test('preserves original createdAt on conflict update', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
        );

        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000100,
        );

        final result = await dao.getConversation('conv_1');
        expect(result, isNotNull);
        expect(result!.createdAt, equals(1700000000));
      });

      test(
        'covers every mutable conversation column in the conflict contract',
        () {
          final schemaColumns = database.conversations.$columns
              .map((column) => column.$name)
              .toSet();
          const immutableColumns = {'id', 'created_at'};
          // last_read_timestamp is intentionally NEVER written by the upsert
          // conflict path: the read cursor is owned exclusively by
          // markAsRead / applyReadCursor so re-ingesting messages (incl. the
          // reinstall drain) cannot move read state. (#4977)
          const cursorOwnedColumns = {'last_read_timestamp'};
          const handledColumns = {
            'participant_pubkeys',
            'is_group',
            'last_message_content',
            'last_message_id',
            'last_message_timestamp',
            'last_message_sender_pubkey',
            'last_message_created_at',
            'retained_message_ids',
            'subject',
            'is_read',
            'is_dismissed',
            'current_user_has_sent',
            'owner_pubkey',
            'dm_protocol',
          };

          expect(
            handledColumns,
            unorderedEquals(
              schemaColumns
                  .difference(immutableColumns)
                  .difference(cursorOwnedColumns),
            ),
          );
        },
      );
    });

    group('getConversationsByIds', () {
      Future<void> insert(String id, {required String owner}) =>
          dao.upsertConversation(
            id: id,
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            ownerPubkey: owner,
          );

      test('returns only the asked rows this account owns', () async {
        await insert('asked', owner: 'owner_a');
        await insert('other', owner: 'owner_a');
        await insert('foreign', owner: 'owner_b');

        final rows = await dao.getConversationsByIds([
          'asked',
          'foreign',
          'missing',
        ], ownerPubkey: 'owner_a');

        expect(rows.keys, ['asked']);
        expect(rows['asked']!.ownerPubkey, 'owner_a');
      });

      test('finds every row of several batches', () async {
        final ids = [for (var i = 0; i < 900; i++) 'conv_$i'];
        await dao.runInTransaction(() async {
          for (final id in ids) {
            await insert(id, owner: 'owner_a');
          }
        });

        final rows = await dao.getConversationsByIds(
          ids,
          ownerPubkey: 'owner_a',
        );

        expect(rows.keys, unorderedEquals(ids));
      });
    });

    group('getIncomingMessageIdsAtReadCursors', () {
      const readAt = 1700000100;

      Future<void> chat(String id, {bool isRead = true}) async {
        await dao.upsertConversation(
          id: id,
          participantPubkeys: '["me","peer"]',
          isGroup: false,
          createdAt: readAt,
          lastMessageTimestamp: readAt,
          ownerPubkey: 'me',
        );
        if (isRead) await dao.applyReadCursor(id, readAt, ownerPubkey: 'me');
      }

      Future<void> message(
        String id, {
        required String chat,
        String sender = 'peer',
        String? owner = 'me',
        int at = readAt,
      }) => database.directMessagesDao.insertMessage(
        id: id,
        conversationId: chat,
        senderPubkey: sender,
        content: 'message',
        createdAt: at,
        giftWrapId: 'wrap-$id',
        ownerPubkey: owner,
      );

      test('returns what others sent in the second of each cursor', () async {
        await chat('read');
        await message('first', chat: 'read');
        await message('second', chat: 'read', owner: null);
        await message('own', chat: 'read', sender: 'me');
        await message('earlier', chat: 'read', at: readAt - 1);
        await message('later', chat: 'read', at: readAt + 1);
        await message('foreign', chat: 'read', owner: 'someone');
        await chat('never read', isRead: false);
        await message('unread', chat: 'never read');
        await chat('not asked');
        await message('other', chat: 'not asked');

        final found = await dao.getIncomingMessageIdsAtReadCursors([
          'read',
          'never read',
          'missing',
        ], ownerPubkey: 'me');

        expect(found, {
          'read': {'first', 'second'},
        });
      });
    });

    group('getDismissedConversations', () {
      test('returns only what this account put aside', () async {
        for (final (id, owner) in [
          ('kept', 'owner_a'),
          ('aside', 'owner_a'),
          ('foreign', 'owner_b'),
        ]) {
          await dao.upsertConversation(
            id: id,
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            ownerPubkey: owner,
          );
        }
        await dao.setDismissed(
          'aside',
          ownerPubkey: 'owner_a',
          dismissed: true,
        );
        await dao.setDismissed(
          'foreign',
          ownerPubkey: 'owner_b',
          dismissed: true,
        );

        final rows = await dao.getDismissedConversations(
          ownerPubkey: 'owner_a',
        );

        expect(rows.map((row) => row.id), ['aside']);
      });
    });

    group('getAllConversations', () {
      test(
        'returns conversations sorted by lastMessageTimestamp desc',
        () async {
          await dao.upsertConversation(
            id: 'conv_old',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000100,
          );
          await dao.upsertConversation(
            id: 'conv_new',
            participantPubkeys: '["a","c"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000300,
          );
          await dao.upsertConversation(
            id: 'conv_mid',
            participantPubkeys: '["a","d"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
          );

          final results = await dao.getAllConversations();
          expect(results, hasLength(3));
          expect(results[0].id, equals('conv_new'));
          expect(results[1].id, equals('conv_mid'));
          expect(results[2].id, equals('conv_old'));
        },
      );

      test('respects limit parameter', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000100,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
        );
        await dao.upsertConversation(
          id: 'conv_3',
          participantPubkeys: '["a","d"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000300,
        );

        final results = await dao.getAllConversations(limit: 2);
        expect(results, hasLength(2));
      });

      test('returns empty list when no conversations exist', () async {
        final results = await dao.getAllConversations();
        expect(results, isEmpty);
      });
    });

    group('getConversation', () {
      test('returns conversation when found', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
        );

        final result = await dao.getConversation('conv_1');
        expect(result, isNotNull);
        expect(result!.id, equals('conv_1'));
      });

      test('returns null for non-existent conversation', () async {
        final result = await dao.getConversation('nonexistent');
        expect(result, isNull);
      });
    });

    group('watchAllConversations', () {
      test('emits initial list sorted by lastMessageTimestamp desc', () async {
        await dao.upsertConversation(
          id: 'conv_old',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000100,
        );
        await dao.upsertConversation(
          id: 'conv_new',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
        );

        final stream = dao.watchAllConversations();
        final results = await stream.first;

        expect(results, hasLength(2));
        expect(results[0].id, equals('conv_new'));
        expect(results[1].id, equals('conv_old'));
      });

      test('respects limit parameter', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000100,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
        );

        final stream = dao.watchAllConversations(limit: 1);
        final results = await stream.first;

        expect(results, hasLength(1));
        expect(results[0].id, equals('conv_2'));
      });

      test('emits empty list when no conversations exist', () async {
        final stream = dao.watchAllConversations();
        final results = await stream.first;
        expect(results, isEmpty);
      });
    });

    // Read and unread rows in both buckets, and unread rows another owner
    // holds, for the `unreadOnly` watches (#7923).
    const unreadOnlyOwner = 'owner';

    Future<void> seedRow(
      String id, {
      required bool sent,
      required bool isRead,
      String ownerPubkey = unreadOnlyOwner,
      int timestamp = 1700000100,
    }) => dao.upsertConversation(
      id: id,
      participantPubkeys: '["$ownerPubkey","peer_$id"]',
      isGroup: false,
      createdAt: 1700000000,
      lastMessageTimestamp: timestamp,
      isRead: isRead,
      currentUserHasSent: sent,
      ownerPubkey: ownerPubkey,
    );

    Future<void> seedReadAndUnreadRows() async {
      await seedRow('accepted_read', sent: true, isRead: true);
      await seedRow('accepted_unread', sent: true, isRead: false);
      await seedRow('request_read', sent: false, isRead: true);
      await seedRow('request_unread', sent: false, isRead: false);
      await seedRow(
        'other_owner_accepted_unread',
        sent: true,
        isRead: false,
        ownerPubkey: 'someone_else',
      );
      await seedRow(
        'other_owner_request_unread',
        sent: false,
        isRead: false,
        ownerPubkey: 'someone_else',
      );
    }

    group('watchAcceptedConversations', () {
      setUp(seedReadAndUnreadRows);

      test('returns every owned row by default', () async {
        final rows = await dao
            .watchAcceptedConversations(ownerPubkey: unreadOnlyOwner)
            .first;

        expect(
          rows.map((r) => r.id),
          unorderedEquals(['accepted_read', 'accepted_unread']),
        );
      });

      test('returns only unread owned rows with unreadOnly (#7923)', () async {
        final rows = await dao
            .watchAcceptedConversations(
              ownerPubkey: unreadOnlyOwner,
              unreadOnly: true,
            )
            .first;

        expect(rows.map((r) => r.id), equals(['accepted_unread']));
      });

      test(
        'with unreadOnly, a row leaves when read and returns on a new message '
        '(#7923)',
        () async {
          final emissions = <List<String>>[];
          final subscription = dao
              .watchAcceptedConversations(
                ownerPubkey: unreadOnlyOwner,
                unreadOnly: true,
              )
              .listen((rows) => emissions.add(rows.map((r) => r.id).toList()));
          addTearDown(subscription.cancel);
          await pumpEventQueue();

          await dao.markAsRead('accepted_unread', ownerPubkey: unreadOnlyOwner);
          await pumpEventQueue();
          await seedRow(
            'accepted_read',
            sent: true,
            isRead: false,
            timestamp: 1700000200,
          );
          await pumpEventQueue();

          expect(
            emissions,
            equals([
              ['accepted_unread'],
              <String>[],
              ['accepted_read'],
            ]),
          );
        },
      );
    });

    group('watchPotentialRequestConversations', () {
      setUp(seedReadAndUnreadRows);

      test('returns every owned row by default', () async {
        final rows = await dao
            .watchPotentialRequestConversations(ownerPubkey: unreadOnlyOwner)
            .first;

        expect(
          rows.map((r) => r.id),
          unorderedEquals(['request_read', 'request_unread']),
        );
      });

      test('returns only unread owned rows with unreadOnly (#7923)', () async {
        final rows = await dao
            .watchPotentialRequestConversations(
              ownerPubkey: unreadOnlyOwner,
              unreadOnly: true,
            )
            .first;

        expect(rows.map((r) => r.id), equals(['request_unread']));
      });

      // The classifier, not this query, decides whether a group the user has
      // not written in reaches the inbox or Message requests (#7684).
      test('returns a group the user has not written in', () async {
        await dao.upsertConversation(
          id: 'request_group',
          participantPubkeys: '["$unreadOnlyOwner","peer_b","peer_c"]',
          isGroup: true,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
          isRead: false,
          ownerPubkey: unreadOnlyOwner,
        );

        final rows = await dao
            .watchPotentialRequestConversations(ownerPubkey: unreadOnlyOwner)
            .first;

        expect(
          rows.map((r) => r.id),
          unorderedEquals(['request_group', 'request_read', 'request_unread']),
        );
      });
    });

    group('watchConversation', () {
      test('emits conversation when found', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
        );

        final stream = dao.watchConversation('conv_1');
        final result = await stream.first;

        expect(result, isNotNull);
        expect(result!.id, equals('conv_1'));
      });

      test('emits null for non-existent conversation', () async {
        final stream = dao.watchConversation('nonexistent');
        final result = await stream.first;
        expect(result, isNull);
      });
    });

    group('markAsRead', () {
      test('marks unread conversation as read', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );

        final updated = await dao.markAsRead('conv_1');
        expect(updated, isTrue);

        final result = await dao.getConversation('conv_1');
        expect(result!.isRead, isTrue);
      });

      test('returns false for non-existent conversation', () async {
        final updated = await dao.markAsRead('nonexistent');
        expect(updated, isFalse);
      });

      test('does not affect other conversations', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );

        await dao.markAsRead('conv_1');

        final conv2 = await dao.getConversation('conv_2');
        expect(conv2!.isRead, isFalse);
      });
    });

    group('read cursor (#4977)', () {
      test('markAsRead advances the cursor to the latest message', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
          isRead: false,
        );

        await dao.markAsRead('conv_1');

        final result = await dao.getConversation('conv_1');
        expect(result!.isRead, isTrue);
        expect(result.lastReadTimestamp, 1700000200);
      });

      test('markAsRead never lowers the cursor (monotonic)', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000500,
          isRead: false,
        );
        await dao.markAsRead('conv_1');
        // A later upsert leaves the cursor untouched; a re-read whose latest
        // message is OLDER must not lower it.
        await dao.applyReadCursor('conv_1', 1700000100);

        final result = await dao.getConversation('conv_1');
        expect(result!.lastReadTimestamp, 1700000500);
      });

      test('applyReadCursor advances the cursor and marks read when it covers '
          'the latest message', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000300,
          lastMessageSenderPubkey: 'b',
          isRead: false,
        );

        // A restored remote marker / last-sent floor at-or-after the latest
        // message marks the conversation read.
        final updated = await dao.applyReadCursor('conv_1', 1700000300);
        expect(updated, isTrue);

        final result = await dao.getConversation('conv_1');
        expect(result!.isRead, isTrue);
        expect(result.lastReadTimestamp, 1700000300);
      });

      test('applyReadCursor below the latest message advances the cursor but '
          'leaves a genuinely-unread conversation unread', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000300,
          lastMessageSenderPubkey: 'b',
          isRead: false,
        );

        final updated = await dao.applyReadCursor('conv_1', 1700000100);
        expect(updated, isTrue);

        final result = await dao.getConversation('conv_1');
        expect(result!.isRead, isFalse);
        expect(result.lastReadTimestamp, 1700000100);
      });

      test('applyReadCursor never lowers the cursor', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000300,
          isRead: false,
        );
        await dao.applyReadCursor('conv_1', 1700000250);
        await dao.applyReadCursor('conv_1', 1700000150);

        final result = await dao.getConversation('conv_1');
        expect(result!.lastReadTimestamp, 1700000250);
      });

      test('applyReadCursor returns false for a non-existent row', () async {
        final updated = await dao.applyReadCursor('nope', 1700000000);
        expect(updated, isFalse);
      });

      test('markMultipleAsRead counts IDs rather than owner copies', () async {
        for (final owner in ['', 'owner', 'other']) {
          await dao.upsertConversation(
            id: 'shared',
            ownerPubkey: owner,
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
            isRead: false,
          );
        }

        expect(
          await dao.markMultipleAsRead(['shared'], ownerPubkey: 'owner'),
          1,
        );
        expect(
          await dao.markMultipleAsRead(
            ['shared', 'shared', 'missing'],
            ownerPubkey: 'owner',
          ),
          1,
        );
        for (final owner in ['', 'owner']) {
          final row = await dao.getConversation('shared', ownerPubkey: owner);
          expect(row!.isRead, isTrue);
          expect(row.lastReadTimestamp, 1700000200);
        }
        expect(
          (await dao.getConversation('shared', ownerPubkey: 'other'))!.isRead,
          isFalse,
        );
        expect(await dao.markMultipleAsRead(['shared']), 1);
      });

      test('markMultipleAsRead advances each cursor', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
          isRead: false,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000400,
          isRead: false,
        );

        await dao.markMultipleAsRead(['conv_1', 'conv_2']);

        final c1 = await dao.getConversation('conv_1');
        final c2 = await dao.getConversation('conv_2');
        expect(c1!.isRead, isTrue);
        expect(c1.lastReadTimestamp, 1700000200);
        expect(c2!.isRead, isTrue);
        expect(c2.lastReadTimestamp, 1700000400);
      });

      test(
        'markMultipleAsRead returns how many requested rows exist',
        () async {
          for (final id in ['conv_1', 'conv_2']) {
            await dao.upsertConversation(
              id: id,
              participantPubkeys: '["a","b"]',
              isGroup: false,
              createdAt: 1700000000,
              lastMessageTimestamp: 1700000200,
              isRead: false,
            );
          }

          expect(await dao.markMultipleAsRead(['conv_1', 'conv_2']), 2);
        },
      );

      test(
        'markMultipleAsRead counts a repeated id once and skips a missing one',
        () async {
          for (final id in ['conv_1', 'conv_2']) {
            await dao.upsertConversation(
              id: id,
              participantPubkeys: '["a","b"]',
              isGroup: false,
              createdAt: 1700000000,
              lastMessageTimestamp: 1700000200,
              isRead: false,
            );
          }

          expect(
            await dao.markMultipleAsRead(['conv_1', 'conv_1', 'missing']),
            1,
          );
        },
      );

      test(
        'markMultipleAsRead returns 0 and leaves other rows unread when no '
        'requested row exists',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
            isRead: false,
          );

          expect(await dao.markMultipleAsRead(['missing']), 0);
          expect((await dao.getConversation('conv_1'))!.isRead, isFalse);
        },
      );

      test(
        'markMultipleAsRead returns 0 and leaves rows unread for an empty list',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
            isRead: false,
          );

          expect(await dao.markMultipleAsRead([]), 0);
          expect((await dao.getConversation('conv_1'))!.isRead, isFalse);
        },
      );

      test('ingest upsert never writes the cursor', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000200,
          lastMessageSenderPubkey: 'b',
          isRead: false,
        );
        // Re-ingest a newer received message (the normal ingest path).
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'newer',
          lastMessageTimestamp: 1700000600,
          lastMessageSenderPubkey: 'b',
          isRead: false,
        );

        final result = await dao.getConversation('conv_1');
        expect(result!.lastReadTimestamp, isNull);
      });

      group('ignoring your own messages (#12038)', () {
        Future<void> store(
          String sender,
          int at, {
          String? owner = 'me',
        }) => database.directMessagesDao.insertMessage(
          id: '$sender-$at',
          conversationId: 'conv_1',
          senderPubkey: sender,
          content: 'message',
          createdAt: at,
          giftWrapId: 'wrap-$sender-$at',
          ownerPubkey: owner,
        );

        Future<void> storeUnreadRow({required String lastSender}) =>
            dao.upsertConversation(
              id: 'conv_1',
              participantPubkeys: '["me","them"]',
              isGroup: false,
              createdAt: 100,
              lastMessageTimestamp: 300,
              lastMessageSenderPubkey: lastSender,
              isRead: false,
              ownerPubkey: 'me',
            );

        Future<bool> isReadUpTo(int cursor, {bool ignoring = true}) async {
          await dao.applyReadCursor(
            'conv_1',
            cursor,
            ownerPubkey: 'me',
            ignoreOwnMessages: ignoring,
          );
          final row = await dao.getConversation('conv_1', ownerPubkey: 'me');
          return row!.isRead;
        }

        Future<bool> isReadOnceOpened({
          Future<void> Function()? meanwhile,
        }) async {
          final seen = (await dao.captureDismissalBoundary(
            'conv_1',
            ownerPubkey: 'me',
            ignoreOwnMessages: true,
          ))!;
          await meanwhile?.call();
          await dao.applyReadBoundary(
            'conv_1',
            seen.timestamp,
            ownerPubkey: 'me',
            knownMessageIds: seen.knownMessageIds,
            ignoreOwnMessages: true,
          );
          final row = await dao.getConversation('conv_1', ownerPubkey: 'me');
          return row!.isRead;
        }

        test('the newest message from someone else decides', () async {
          await storeUnreadRow(lastSender: 'me');
          await store('them', 100);
          await store('them', 200);
          await store('me', 300);

          expect(await isReadUpTo(199), isFalse);
          expect(await isReadUpTo(200, ignoring: false), isFalse);
          expect(await isReadUpTo(200), isTrue);
        });

        test('a deleted message and one from another account do not', () async {
          await storeUnreadRow(lastSender: 'me');
          await store('them', 100);
          await store('them', 200);
          await store('them', 250, owner: 'another account');
          await dao.attachedDatabase.directMessagesDao.markMessageDeleted(
            'them-200',
            ownerPubkey: 'me',
          );

          expect(await isReadUpTo(99), isFalse);
          expect(await isReadUpTo(100), isTrue);
        });

        for (final (name, isStored) in [
          ('is stored', false),
          ('is left', true),
        ]) {
          test('opening the chat marks it read when no message from someone '
              'else $name', () async {
            await storeUnreadRow(lastSender: 'me');
            await store('me', 300);
            if (isStored) {
              await store('them', 200);
              await dao.attachedDatabase.directMessagesDao.markMessageDeleted(
                'them-200',
                ownerPubkey: 'me',
              );
            }

            expect(await isReadOnceOpened(), isTrue);
          });
        }

        test('opening the chat leaves a message that arrives meanwhile '
            'unread', () async {
          await storeUnreadRow(lastSender: 'me');
          await store('them', 100);
          await store('me', 300);

          expect(
            await isReadOnceOpened(meanwhile: () => store('them', 200)),
            isFalse,
          );
        });

        test('opening the chat marks it read when someone else took back '
            'what arrives meanwhile', () async {
          await storeUnreadRow(lastSender: 'me');
          await store('them', 100);

          expect(
            await isReadOnceOpened(
              meanwhile: () async {
                await store('them', 200);
                await dao.attachedDatabase.directMessagesDao.markMessageDeleted(
                  'them-200',
                  ownerPubkey: 'me',
                );
                await store('me', 300);
              },
            ),
            isTrue,
          );
        });

        // An ownerless copy, stored by an old app version, survives when the
        // sender deletes the message.
        test('a leftover copy newer than the latest message does not keep it '
            'unread', () async {
          await storeUnreadRow(lastSender: 'me');
          await store('them', 400, owner: null);

          expect(await isReadUpTo(299), isFalse);
          expect(await isReadUpTo(300), isTrue);
        });

        for (final (name, lastSender, stored) in [
          ('it is not yours', 'them', [100]),
          ('nobody else has one stored', 'me', <int>[]),
        ]) {
          test('the latest message decides when $name', () async {
            await storeUnreadRow(lastSender: lastSender);
            for (final at in stored) {
              await store('them', at);
            }

            expect(await isReadUpTo(299), isFalse);
            expect(await isReadUpTo(300), isTrue);
          });
        }
      });

      test('markUnreadPastCursor marks unread only what the cursor does not '
          'reach', () async {
        for (final owner in ['me', 'another account']) {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["me","them"]',
            isGroup: false,
            createdAt: 100,
            lastMessageTimestamp: 200,
            ownerPubkey: owner,
          );
        }
        await dao.applyReadCursor('conv_1', 200, ownerPubkey: 'me');
        Future<bool> isRead(String owner) async =>
            (await dao.getConversation('conv_1', ownerPubkey: owner))!.isRead;

        await dao.markUnreadPastCursor('conv_1', 200, ownerPubkey: 'me');
        expect(await isRead('me'), isTrue);

        await dao.markUnreadPastCursor('conv_1', 201, ownerPubkey: 'me');
        expect(await isRead('me'), isFalse);
        expect(await isRead('another account'), isTrue);
      });
    });

    group('pinReadCursorsToLatestMessage (#10276)', () {
      const now = 1800000000;

      Future<void> seed({
        required String id,
        required int lastMessageAt,
        required bool isRead,
        String? owner = 'owner_a',
      }) => dao.upsertConversation(
        id: id,
        participantPubkeys: '["a","b"]',
        isGroup: false,
        createdAt: 1700000000,
        lastMessageTimestamp: lastMessageAt,
        lastMessageSenderPubkey: 'b',
        isRead: isRead,
        ownerPubkey: owner,
      );

      test(
        'pins a read conversation without a cursor to its latest message',
        () async {
          // Read because the user sent the last message: no cursor was ever
          // written, so nothing records the read state once the row's preview
          // columns are rebuilt.
          await seed(id: 'conv_1', lastMessageAt: 1700000400, isRead: true);
          expect(
            (await dao.getConversation('conv_1'))!.lastReadTimestamp,
            isNull,
          );

          final pinned = await dao.pinReadCursorsToLatestMessage(
            'owner_a',
            nowSeconds: now,
          );

          expect(pinned, 1);
          final result = await dao.getConversation('conv_1');
          expect(result!.isRead, isTrue);
          expect(result.lastReadTimestamp, 1700000400);
        },
      );

      test(
        'leaves an unread conversation and its cursor as they were',
        () async {
          await seed(id: 'conv_1', lastMessageAt: 1700000500, isRead: false);
          await dao.applyReadCursor(
            'conv_1',
            1700000100,
            ownerPubkey: 'owner_a',
          );

          final pinned = await dao.pinReadCursorsToLatestMessage(
            'owner_a',
            nowSeconds: now,
          );

          expect(pinned, 0);
          final result = await dao.getConversation('conv_1');
          expect(result!.isRead, isFalse);
          expect(result.lastReadTimestamp, 1700000100);
        },
      );

      test(
        'never lowers a cursor that is already past the latest message',
        () async {
          await seed(id: 'conv_1', lastMessageAt: 1700000300, isRead: true);
          await dao.applyReadCursor(
            'conv_1',
            1700000500,
            ownerPubkey: 'owner_a',
          );

          final pinned = await dao.pinReadCursorsToLatestMessage(
            'owner_a',
            nowSeconds: now,
          );

          expect(pinned, 0);
          final result = await dao.getConversation('conv_1');
          expect(result!.lastReadTimestamp, 1700000500);
        },
      );

      test('pins only the named owner', () async {
        await seed(id: 'conv_a', lastMessageAt: 1700000400, isRead: true);
        await seed(
          id: 'conv_b',
          lastMessageAt: 1700000400,
          isRead: true,
          owner: 'owner_b',
        );
        await seed(
          id: 'conv_legacy',
          lastMessageAt: 1700000400,
          isRead: true,
          owner: '',
        );

        final pinned = await dao.pinReadCursorsToLatestMessage(
          'owner_a',
          nowSeconds: now,
        );

        expect(pinned, 1);
        final b = await dao.getConversation('conv_b', ownerPubkey: 'owner_b');
        expect(b!.lastReadTimestamp, isNull);
        final legacy = (await dao.getAllConversations()).singleWhere(
          (row) => row.id == 'conv_legacy',
        );
        expect(legacy.lastReadTimestamp, isNull);
      });
    });

    group('pinReadCursorsToLatestMessage with a clock-bounded stamp', () {
      // A sender whose clock ran ahead: the message's created_at is 1000, but
      // ingest at local time 999 stored 999.
      Future<void> seedBounded() async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700000999,
          lastMessageCreatedAt: 1700001000,
          ownerPubkey: 'owner_a',
        );
        await dao.markAsRead('conv_1', ownerPubkey: 'owner_a');
      }

      test('covers the message the bounded stamp stood for', () async {
        await seedBounded();

        await dao.pinReadCursorsToLatestMessage(
          'owner_a',
          nowSeconds: 1700005000,
        );

        final row = await dao.getConversation('conv_1', ownerPubkey: 'owner_a');
        expect(row!.lastReadTimestamp, 1700001000);
        // The re-downloaded copy, stored unbounded now, stays read.
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageTimestamp: 1700001000,
          lastMessageCreatedAt: 1700001000,
          isRead: false,
          ownerPubkey: 'owner_a',
        );
        final after = await dao.getConversation(
          'conv_1',
          ownerPubkey: 'owner_a',
        );
        expect(after!.isRead, isTrue);
      });

      test('never pins past the given time', () async {
        await seedBounded();

        await dao.pinReadCursorsToLatestMessage(
          'owner_a',
          nowSeconds: 1700000999,
        );

        final row = await dao.getConversation('conv_1', ownerPubkey: 'owner_a');
        expect(row!.lastReadTimestamp, 1700000999);
      });
    });

    group('lastMessageCreatedAt', () {
      Future<void> upsert({required int at, int? createdAt}) =>
          dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: at,
            lastMessageCreatedAt: createdAt,
            ownerPubkey: 'owner_a',
          );

      Future<int?> stored() async => (await dao.getConversation(
        'conv_1',
        ownerPubkey: 'owner_a',
      ))!.lastMessageCreatedAt;

      test('follows the message in the preview', () async {
        await upsert(at: 1700000200, createdAt: 1700000205);
        await upsert(at: 1700000100, createdAt: 1700000101);
        expect(await stored(), 1700000205);

        await upsert(at: 1700000300, createdAt: 1700000300);
        expect(await stored(), 1700000300);
      });

      test('is cleared when the preview is rebuilt from messages', () async {
        await upsert(at: 1700000200, createdAt: 1700000205);
        await database.directMessagesDao.insertMessage(
          id: 'msg_1',
          conversationId: 'conv_1',
          senderPubkey: 'b',
          content: 'newer',
          createdAt: 1700000300,
          giftWrapId: 'gw_1',
          ownerPubkey: 'owner_a',
        );

        await dao.backfillLatestMessagePreviews(ownerPubkey: 'owner_a');

        expect(await stored(), isNull);
      });
    });

    group('deleteForOwnersNotIn (#10276)', () {
      Future<void> seed(String id, String? owner) => dao.upsertConversation(
        id: id,
        participantPubkeys: '["a","b"]',
        isGroup: false,
        createdAt: 1700000000,
        lastMessageTimestamp: 1700000100,
        ownerPubkey: owner,
      );

      Future<List<String>> remainingIds() async =>
          (await dao.getAllConversations()).map((row) => row.id).toList()
            ..sort();

      test('deletes the conversations of owners outside the set', () async {
        await seed('conv_known', 'owner_known');
        await seed('conv_active', 'owner_active');
        await seed('conv_forgotten', 'owner_forgotten');

        final deleted = await dao.deleteForOwnersNotIn({
          'owner_known',
          'owner_active',
        });

        expect(deleted, 1);
        expect(await remainingIds(), ['conv_active', 'conv_known']);
      });

      test('leaves unattributed legacy rows alone', () async {
        await seed('conv_empty_owner', '');
        await seed('conv_null_owner', null);

        final deleted = await dao.deleteForOwnersNotIn({'owner_known'});

        expect(deleted, 0);
        expect(await remainingIds(), ['conv_empty_owner', 'conv_null_owner']);
      });

      test('an empty set deletes every attributed conversation', () async {
        await seed('conv_a', 'owner_a');
        await seed('conv_legacy', '');

        final deleted = await dao.deleteForOwnersNotIn(const {});

        expect(deleted, 1);
        expect(await remainingIds(), ['conv_legacy']);
      });
    });

    group('isRead conflict semantics', () {
      test(
        'older backfill wrap does not re-mark a read conversation unread',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Newer received',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );
          await dao.markAsRead('conv_1');

          // A delayed older received wrap arrives during backfill.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Older backfill',
            lastMessageTimestamp: 1700000100,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );

          final result = await dao.getConversation('conv_1');
          expect(result!.isRead, isTrue);
        },
      );

      test(
        'forceUpdateLastMessage refresh preserves unread read state',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Unread received',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );

          // Deletion preview refresh: older replacement, isRead defaults true.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Remaining older message',
            lastMessageTimestamp: 1700000100,
            lastMessageSenderPubkey: 'a',
            forceUpdateLastMessage: true,
          );

          final result = await dao.getConversation('conv_1');
          // Preview force-updates...
          expect(result!.lastMessageContent, equals('Remaining older message'));
          expect(result.lastMessageTimestamp, equals(1700000100));
          // ...but read state is untouched.
          expect(result.isRead, isFalse);
        },
      );

      test(
        're-ingesting the latest wrap (equal timestamp) preserves read state',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Received',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );
          await dao.markAsRead('conv_1');

          // Reconcile / re-drain replays the same wrap (equal timestamp).
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Received',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );

          final result = await dao.getConversation('conv_1');
          expect(result!.isRead, isTrue);
        },
      );

      test(
        'a newer received message the read cursor already covers stays read',
        () async {
          // A rebuilt row: its first re-ingested message is older than the
          // cursor a read marker restored, so the cursor marks it read.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'First',
            lastMessageTimestamp: 1700000100,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );
          await dao.applyReadCursor('conv_1', 1700000300);

          // The re-ingest then reaches a message the user had also read:
          // newer than the row, not newer than the cursor.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Second',
            lastMessageTimestamp: 1700000300,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );

          final result = await dao.getConversation('conv_1');
          expect(result!.lastMessageTimestamp, equals(1700000300));
          expect(result.isRead, isTrue);
        },
      );

      test(
        'a genuinely newer received message marks a read conversation unread',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'First',
            lastMessageTimestamp: 1700000100,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );
          await dao.markAsRead('conv_1');

          // New received message — strictly newer.
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["a","b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'Second',
            lastMessageTimestamp: 1700000200,
            lastMessageSenderPubkey: 'b',
            isRead: false,
          );

          final result = await dao.getConversation('conv_1');
          expect(result!.isRead, isFalse);
        },
      );

      test('an older sent wrap during drain does not mark a newer unread '
          'received conversation read', () async {
        // Newest message is received and still unread.
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'Newer received',
          lastMessageTimestamp: 1700000200,
          lastMessageSenderPubkey: 'b',
          isRead: false,
        );

        // The reinstall drain re-ingests an OLDER message we sent
        // ourselves: ingest passes isRead: isSentByMe == true (the default
        // here), but the timestamp is older, so the strict gate must
        // preserve unread.
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'Older sent',
          lastMessageTimestamp: 1700000100,
          lastMessageSenderPubkey: 'a',
        );

        final result = await dao.getConversation('conv_1');
        expect(result!.isRead, isFalse);
      });
    });

    group('getUnreadCount', () {
      test('returns count of unread conversations', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );
        await dao.upsertConversation(
          id: 'conv_3',
          participantPubkeys: '["a","d"]',
          isGroup: false,
          createdAt: 1700000000,
        );

        final count = await dao.getUnreadCount();
        expect(count, equals(2));
      });

      test('returns 0 when all conversations are read', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
        );

        final count = await dao.getUnreadCount();
        expect(count, equals(0));
      });

      test('returns 0 when no conversations exist', () async {
        final count = await dao.getUnreadCount();
        expect(count, equals(0));
      });
    });

    group('watchUnreadCount', () {
      test('emits initial unread count', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: true,
          createdAt: 1700000000,
        );

        final stream = dao.watchUnreadCount();
        final count = await stream.first;

        expect(count, equals(1));
      });

      test('emits 0 when no unread conversations', () async {
        final stream = dao.watchUnreadCount();
        final count = await stream.first;
        expect(count, equals(0));
      });
    });

    group('deleteConversation', () {
      test('deletes conversation by ID', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
        );
        await dao.upsertConversation(
          id: 'conv_2',
          participantPubkeys: '["a","c"]',
          isGroup: false,
          createdAt: 1700000000,
        );

        final deleted = await dao.deleteConversation('conv_1');

        expect(deleted, equals(1));
        final result = await dao.getConversation('conv_1');
        expect(result, isNull);
        final remaining = await dao.getAllConversations();
        expect(remaining, hasLength(1));
      });

      test('returns 0 for non-existent conversation', () async {
        final deleted = await dao.deleteConversation('nonexistent');
        expect(deleted, equals(0));
      });
    });

    group('ownerPubkey scoping', () {
      const userA = 'pubkey_user_a';
      const userB = 'pubkey_user_b';

      test(
        'queries scoped by ownerPubkey only return that user conversations',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000100,
            ownerPubkey: userA,
          );
          await dao.upsertConversation(
            id: 'conv_2',
            participantPubkeys: '["pubkey_c","pubkey_d"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
            ownerPubkey: userB,
          );

          final userAConvs = await dao.getAllConversations(ownerPubkey: userA);
          final userBConvs = await dao.getAllConversations(ownerPubkey: userB);

          expect(userAConvs, hasLength(1));
          expect(userAConvs.first.id, equals('conv_1'));
          expect(userBConvs, hasLength(1));
          expect(userBConvs.first.id, equals('conv_2'));
        },
      );

      test(
        'legacy conversations (NULL ownerPubkey) are visible to scoped queries',
        () async {
          await dao.upsertConversation(
            id: 'conv_legacy',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000100,
          );
          await dao.upsertConversation(
            id: 'conv_a1',
            participantPubkeys: '["pubkey_c","pubkey_d"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
            ownerPubkey: userA,
          );

          final userAConvs = await dao.getAllConversations(ownerPubkey: userA);
          expect(userAConvs, hasLength(2));
        },
      );

      test(
        'account-switch cleanup preserves another user conversations',
        () async {
          await dao.upsertConversation(
            id: 'conv_a1',
            participantPubkeys: '["pubkey_a","pubkey_b"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000100,
            ownerPubkey: userA,
          );
          await dao.upsertConversation(
            id: 'conv_b1',
            participantPubkeys: '["pubkey_c","pubkey_d"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageTimestamp: 1700000200,
            ownerPubkey: userB,
          );

          final deleted = await dao.clearForAccountSwitch(userA);

          expect(deleted, equals(1));
          final remaining = await dao.getAllConversations(ownerPubkey: userB);
          expect(remaining, hasLength(1));
          expect(remaining.first.id, equals('conv_b1'));
        },
      );

      test('exact-owner deletion preserves ambiguous conversations', () async {
        for (final entry in {
          'conv_a': userA,
          'conv_b': userB,
          'conv_legacy': '',
        }.entries) {
          await dao.upsertConversation(
            id: entry.key,
            participantPubkeys: '[]',
            isGroup: false,
            createdAt: 1700000000,
            ownerPubkey: entry.value,
          );
        }

        expect(await dao.deleteAllForOwner(userA), 1);
        expect(await dao.getAllConversations(), hasLength(2));
      });

      test('unread count respects ownerPubkey', () async {
        await dao.upsertConversation(
          id: 'conv_a1',
          participantPubkeys: '["pubkey_a","pubkey_b"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
          ownerPubkey: userA,
        );
        await dao.upsertConversation(
          id: 'conv_b1',
          participantPubkeys: '["pubkey_c","pubkey_d"]',
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
          ownerPubkey: userB,
        );

        final countA = await dao.getUnreadCount(ownerPubkey: userA);
        final countB = await dao.getUnreadCount(ownerPubkey: userB);

        expect(countA, equals(1));
        expect(countB, equals(1));
      });
    });

    group('backfillCurrentUserHasSent', () {
      const userA = 'pubkey_a';
      const userB = 'pubkey_b';

      test('sets flag for conversations where user sent messages', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          ownerPubkey: userA,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_1',
          conversationId: 'conv_1',
          senderPubkey: userA,
          content: 'hello',
          createdAt: 1700000001,
          giftWrapId: 'gw_1',
          ownerPubkey: userA,
        );

        final updated = await dao.backfillCurrentUserHasSent(userA);

        expect(updated, equals(1));
        final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
        expect(conv!.currentUserHasSent, isTrue);
      });

      test('does not flip true back to false', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          currentUserHasSent: true,
          ownerPubkey: userA,
        );

        final updated = await dao.backfillCurrentUserHasSent(userA);

        expect(updated, equals(0));
        final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
        expect(conv!.currentUserHasSent, isTrue);
      });

      test('skips conversations with no sent messages from user', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          ownerPubkey: userA,
        );
        // Only a received message (sender is userB, not userA).
        await database.directMessagesDao.insertMessage(
          id: 'msg_1',
          conversationId: 'conv_1',
          senderPubkey: userB,
          content: 'hey',
          createdAt: 1700000001,
          giftWrapId: 'gw_1',
          ownerPubkey: userA,
        );

        final updated = await dao.backfillCurrentUserHasSent(userA);

        expect(updated, equals(0));
        final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
        expect(conv!.currentUserHasSent, isFalse);
      });

      test('idempotent — second run is a no-op', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          ownerPubkey: userA,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_1',
          conversationId: 'conv_1',
          senderPubkey: userA,
          content: 'hello',
          createdAt: 1700000001,
          giftWrapId: 'gw_1',
          ownerPubkey: userA,
        );

        await dao.backfillCurrentUserHasSent(userA);
        final secondRun = await dao.backfillCurrentUserHasSent(userA);

        expect(secondRun, equals(0));
      });

      test('handles legacy rows with null owner_pubkey', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_1',
          conversationId: 'conv_1',
          senderPubkey: userA,
          content: 'hello',
          createdAt: 1700000001,
          giftWrapId: 'gw_1',
        );

        final updated = await dao.backfillCurrentUserHasSent(userA);

        expect(updated, equals(1));
        final conv = await dao.getConversation('conv_1');
        expect(conv!.currentUserHasSent, isTrue);
      });
    });

    group('backfillLatestMessagePreviews', () {
      const userA = 'pubkey_a';
      const userB = 'pubkey_b';

      test("moves the preview off the sender's own pending retraction, which "
          'the thread has folded away (#9772)', () async {
        // What an account switch leaves behind: every other row went with
        // the account, and the queued retraction stayed to be sent.
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'sent to the wrong room',
          lastMessageTimestamp: 1700000002,
          lastMessageSenderPubkey: userA,
          ownerPubkey: userA,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_retracted',
          conversationId: 'conv_1',
          senderPubkey: userA,
          content: 'sent to the wrong room',
          createdAt: 1700000002,
          giftWrapId: 'gw_retracted',
          ownerPubkey: userA,
        );
        expect(
          await database.directMessagesDao.markMessageDeletionPending(
            'msg_retracted',
            deletionRumorJson: '{"kind":5}',
            ownerPubkey: userA,
          ),
          isTrue,
        );

        final updated = await dao.backfillLatestMessagePreviews(
          ownerPubkey: userA,
        );

        expect(updated, equals(1));
        final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
        expect(conv!.lastMessageContent, isNull);
        expect(conv.lastMessageTimestamp, isNull);
        expect(conv.lastMessageSenderPubkey, isNull);
      });

      test("moves the preview off the sender's own pending retraction while "
          'a legacy unowned copy of it is still live', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'sent to the wrong room',
          lastMessageTimestamp: 1700000002,
          lastMessageSenderPubkey: userA,
          ownerPubkey: userA,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_kept',
          conversationId: 'conv_1',
          senderPubkey: userB,
          content: 'see you there',
          createdAt: 1700000001,
          giftWrapId: 'gw_kept',
          ownerPubkey: userA,
        );
        for (final owner in [userA, '']) {
          await database.directMessagesDao.insertMessage(
            id: 'msg_retracted',
            conversationId: 'conv_1',
            senderPubkey: userA,
            content: 'sent to the wrong room',
            createdAt: 1700000002,
            giftWrapId: 'gw_retracted',
            ownerPubkey: owner,
          );
        }
        await database.directMessagesDao.markMessageDeletionPending(
          'msg_retracted',
          deletionRumorJson: '{"kind":5}',
          ownerPubkey: userA,
        );
        final legacy = await database.directMessagesDao.getMessageById(
          'msg_retracted',
          ownerPubkey: '',
        );
        expect(legacy?.isDeleted, isFalse);

        final updated = await dao.backfillLatestMessagePreviews(
          ownerPubkey: userA,
        );

        expect(updated, equals(1));
        final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
        expect(conv!.lastMessageContent, equals('see you there'));
        expect(conv.lastMessageTimestamp, equals(1700000001));
        expect(conv.lastMessageSenderPubkey, equals(userB));
      });

      test("keeps the preview on the sender's own retraction whose retries "
          'ran out, which the thread shows again (#9772)', () async {
        await dao.upsertConversation(
          id: 'conv_1',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'sent to the wrong room',
          lastMessageTimestamp: 1700000002,
          lastMessageSenderPubkey: userA,
          ownerPubkey: userA,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_retracted',
          conversationId: 'conv_1',
          senderPubkey: userA,
          content: 'sent to the wrong room',
          createdAt: 1700000002,
          giftWrapId: 'gw_retracted',
          ownerPubkey: userA,
        );
        await database.directMessagesDao.markMessageDeletionPending(
          'msg_retracted',
          deletionRumorJson: '{"kind":5}',
          ownerPubkey: userA,
        );
        expect(
          await database.directMessagesDao.markMessageDeletionUnconfirmed(
            'msg_retracted',
            ownerPubkey: userA,
          ),
          isTrue,
        );

        final updated = await dao.backfillLatestMessagePreviews(
          ownerPubkey: userA,
        );

        expect(updated, equals(0));
        final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
        expect(conv!.lastMessageContent, equals('sent to the wrong room'));
        expect(conv.lastMessageTimestamp, equals(1700000002));
        expect(conv.lastMessageSenderPubkey, equals(userA));
      });

      test(
        'updates stale preview columns to the newest non-deleted message',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["$userA","$userB"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'stale older message',
            lastMessageTimestamp: 1700000001,
            lastMessageSenderPubkey: userA,
            ownerPubkey: userA,
          );
          await database.directMessagesDao.insertMessage(
            id: 'msg_old',
            conversationId: 'conv_1',
            senderPubkey: userA,
            content: 'first',
            createdAt: 1700000001,
            giftWrapId: 'gw_old',
            ownerPubkey: userA,
          );
          await database.directMessagesDao.insertMessage(
            id: 'msg_new',
            conversationId: 'conv_1',
            senderPubkey: userB,
            content: 'latest',
            createdAt: 1700000002,
            giftWrapId: 'gw_new',
            ownerPubkey: userA,
          );

          final updated = await dao.backfillLatestMessagePreviews(
            ownerPubkey: userA,
          );

          expect(updated, equals(1));
          final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
          expect(conv!.lastMessageContent, equals('latest'));
          expect(conv.lastMessageTimestamp, equals(1700000002));
          expect(conv.lastMessageSenderPubkey, equals(userB));
        },
      );

      test(
        'upgrades a legacy file preview without losing the sender timestamp',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["$userA","$userB"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageId: 'msg_file',
            lastMessageContent: 'Sent a video',
            lastMessageTimestamp: 1700000002,
            lastMessageCreatedAt: 1700000060,
            lastMessageSenderPubkey: userB,
            ownerPubkey: userA,
          );
          await database.directMessagesDao.insertMessage(
            id: 'msg_file',
            conversationId: 'conv_1',
            senderPubkey: userB,
            content: 'https://cdn.example.com/video.mp4',
            createdAt: 1700000002,
            giftWrapId: 'gw_file',
            messageKind: EventKind.fileMessage,
            fileType: 'video/mp4',
            ownerPubkey: userA,
          );

          final updated = await dao.backfillLatestMessagePreviews(
            ownerPubkey: userA,
          );

          expect(updated, equals(1));
          final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
          expect(conv!.lastMessageContent, equals(DmFilePreview.video.token));
          expect(conv.lastMessageTimestamp, equals(1700000002));
          expect(conv.lastMessageCreatedAt, equals(1700000060));
          expect(conv.lastMessageSenderPubkey, equals(userB));
        },
      );

      test(
        'clears stale preview when no non-deleted messages remain',
        () async {
          await dao.upsertConversation(
            id: 'conv_1',
            participantPubkeys: '["$userA","$userB"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'stale preview',
            lastMessageTimestamp: 1700000002,
            lastMessageSenderPubkey: userB,
            ownerPubkey: userA,
          );
          await database.directMessagesDao.insertMessage(
            id: 'msg_deleted',
            conversationId: 'conv_1',
            senderPubkey: userB,
            content: 'latest',
            createdAt: 1700000002,
            giftWrapId: 'gw_deleted',
            ownerPubkey: userA,
          );
          await database.directMessagesDao.markMessageDeleted(
            'msg_deleted',
            ownerPubkey: userA,
          );

          final updated = await dao.backfillLatestMessagePreviews(
            ownerPubkey: userA,
          );

          expect(updated, equals(1));
          final conv = await dao.getConversation('conv_1', ownerPubkey: userA);
          expect(conv!.lastMessageContent, isNull);
          expect(conv.lastMessageTimestamp, isNull);
          expect(conv.lastMessageSenderPubkey, isNull);
        },
      );

      test(
        'leaves a conversation whose messages are not on the device as it is',
        () async {
          // An account boundary keeps a returning account's conversations and
          // deletes its messages (#10276). Clearing the stamp here would let a
          // re-downloaded older message mark an unread chat read.
          await dao.upsertConversation(
            id: 'conv_kept',
            participantPubkeys: '["$userA","$userB"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'kept preview',
            lastMessageTimestamp: 1700000500,
            lastMessageSenderPubkey: userB,
            isRead: false,
            ownerPubkey: userA,
          );

          final updated = await dao.backfillLatestMessagePreviews(
            ownerPubkey: userA,
          );

          expect(updated, equals(0));
          final conv = await dao.getConversation(
            'conv_kept',
            ownerPubkey: userA,
          );
          expect(conv!.lastMessageContent, 'kept preview');
          expect(conv.lastMessageTimestamp, 1700000500);
          expect(conv.lastMessageSenderPubkey, userB);
        },
      );

      test('only updates conversations in the requested owner scope', () async {
        await dao.upsertConversation(
          id: 'conv_a',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'stale a',
          lastMessageTimestamp: 1700000001,
          lastMessageSenderPubkey: userA,
          ownerPubkey: userA,
        );
        await dao.upsertConversation(
          id: 'conv_b',
          participantPubkeys: '["$userA","$userB"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: 'stale b',
          lastMessageTimestamp: 1700000001,
          lastMessageSenderPubkey: userA,
          ownerPubkey: userB,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_a',
          conversationId: 'conv_a',
          senderPubkey: userB,
          content: 'fresh a',
          createdAt: 1700000002,
          giftWrapId: 'gw_a',
          ownerPubkey: userA,
        );
        await database.directMessagesDao.insertMessage(
          id: 'msg_b',
          conversationId: 'conv_b',
          senderPubkey: userB,
          content: 'fresh b',
          createdAt: 1700000002,
          giftWrapId: 'gw_b',
          ownerPubkey: userB,
        );

        final updated = await dao.backfillLatestMessagePreviews(
          ownerPubkey: userA,
        );

        expect(updated, equals(1));
        final convA = await dao.getConversation('conv_a', ownerPubkey: userA);
        final convB = await dao.getConversation('conv_b', ownerPubkey: userB);
        expect(convA!.lastMessageContent, equals('fresh a'));
        expect(convB!.lastMessageContent, equals('stale b'));
      });

      test(
        'backfills legacy ownerless conversations from scoped owner messages',
        () async {
          await dao.upsertConversation(
            id: 'conv_legacy',
            participantPubkeys: '["$userA","$userB"]',
            isGroup: false,
            createdAt: 1700000000,
            lastMessageContent: 'stale legacy preview',
            lastMessageTimestamp: 1700000001,
            lastMessageSenderPubkey: userA,
          );
          await database.directMessagesDao.insertMessage(
            id: 'msg_legacy',
            conversationId: 'conv_legacy',
            senderPubkey: userB,
            content: 'fresh legacy message',
            createdAt: 1700000002,
            giftWrapId: 'gw_legacy',
            ownerPubkey: userA,
          );

          final updated = await dao.backfillLatestMessagePreviews(
            ownerPubkey: userA,
          );

          expect(updated, equals(1));
          final conv = await dao.getConversation(
            'conv_legacy',
            ownerPubkey: userA,
          );
          expect(conv!.lastMessageContent, equals('fresh legacy message'));
          expect(conv.lastMessageTimestamp, equals(1700000002));
          expect(conv.lastMessageSenderPubkey, equals(userB));
        },
      );
    });

    group('visibleActivityExcluding (#10150)', () {
      final owner = 'a' * 64;
      final visibleMember = 'b' * 64;
      final hiddenMember = 'c' * 64;
      final otherOwner = 'd' * 64;
      final room = 'e' * 64;

      Future<void> seedRoom({
        String? id,
        int? readCursor,
        String? ownerPubkey,
      }) async {
        final roomId = id ?? room;
        await dao.upsertConversation(
          id: roomId,
          participantPubkeys: '["$owner","$visibleMember","$hiddenMember"]',
          isGroup: true,
          createdAt: 1700000000,
          isRead: false,
          ownerPubkey: ownerPubkey ?? owner,
        );
        if (readCursor != null) {
          await dao.applyReadCursor(
            roomId,
            readCursor,
            ownerPubkey: ownerPubkey ?? owner,
          );
        }
      }

      Future<void> message(
        String id, {
        required String sender,
        required int createdAt,
        String? conversationId,
        String? ownerPubkey,
        int messageKind = EventKind.privateDirectMessage,
        String? fileType,
      }) => database.directMessagesDao.insertMessage(
        id: id,
        conversationId: conversationId ?? room,
        senderPubkey: sender,
        content: 'text of $id',
        createdAt: createdAt,
        giftWrapId: 'wrap-$id-${ownerPubkey ?? owner}',
        messageKind: messageKind,
        fileType: fileType,
        ownerPubkey: ownerPubkey ?? owner,
      );

      /// A visible member's message at 150, retracted in the owner's copy,
      /// with an unattributed legacy copy of it still live.
      Future<void> retractedWithLegacyCopy() async {
        await message('retracted', sender: visibleMember, createdAt: 150);
        await message(
          'retracted',
          sender: visibleMember,
          createdAt: 150,
          ownerPubkey: '',
        );
        await database.directMessagesDao.markMessageDeleted(
          'retracted',
          ownerPubkey: owner,
        );
        final legacy = await database.directMessagesDao.getMessageById(
          'retracted',
          ownerPubkey: '',
        );
        expect(legacy?.isDeleted, isFalse);
      }

      Future<ConversationVisibleActivity?> activity({
        Set<String>? excluded,
      }) async => (await dao.visibleActivityExcluding({
        room: excluded ?? {hiddenMember},
      }, ownerPubkey: owner))[room];

      group('the newest message', () {
        test('skips a message from an excluded sender', () async {
          await seedRoom();
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.content, equals('text of visible'));
          expect(seen?.createdAt, equals(100));
          expect(seen?.senderPubkey, equals(visibleMember));
        });

        test('excludes a sender whose key differs in case', () async {
          await seedRoom();
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity(excluded: {hiddenMember.toUpperCase()});

          expect(seen?.senderPubkey, equals(visibleMember));
        });

        test('skips a retraction every recipient confirmed', () async {
          await seedRoom();
          await message('kept', sender: visibleMember, createdAt: 100);
          await message('retracted', sender: visibleMember, createdAt: 150);
          await database.directMessagesDao.markMessageDeleted(
            'retracted',
            ownerPubkey: owner,
          );
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.content, equals('text of kept'));
        });

        test("skips the owner's own pending retraction, which the thread has "
            'folded away', () async {
          await seedRoom();
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('own', sender: owner, createdAt: 150);
          await database.directMessagesDao.markMessageDeletionPending(
            'own',
            deletionRumorJson: '{}',
            ownerPubkey: owner,
          );
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.content, equals('text of visible'));
          expect(seen?.senderPubkey, equals(visibleMember));
        });

        test("keeps the owner's own retraction whose retries ran out, as the "
            'thread does (#10012)', () async {
          await seedRoom();
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('own', sender: owner, createdAt: 150);
          await database.directMessagesDao.markMessageDeletionPending(
            'own',
            deletionRumorJson: '{}',
            ownerPubkey: owner,
          );
          await database.directMessagesDao.markMessageDeletionUnconfirmed(
            'own',
            ownerPubkey: owner,
          );
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.content, equals('text of own'));
          expect(seen?.senderPubkey, equals(owner));
        });

        test('skips a legacy unowned copy of a message whose owned copy was '
            'retracted', () async {
          await seedRoom();
          await message('kept', sender: visibleMember, createdAt: 100);
          await retractedWithLegacyCopy();
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.content, equals('text of kept'));
        });

        test("ignores another account's copy of the same room", () async {
          await seedRoom();
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('hidden', sender: hiddenMember, createdAt: 200);
          await message(
            'for-other',
            sender: visibleMember,
            createdAt: 300,
            ownerPubkey: otherOwner,
          );

          final seen = await activity();

          expect(seen?.content, equals('text of visible'));
        });

        test('previews a file message as the stored preview does', () async {
          await seedRoom();
          await message(
            'photo',
            sender: visibleMember,
            createdAt: 100,
            messageKind: EventKind.fileMessage,
            fileType: 'image/jpeg',
          );
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.content, equals(DmFilePreview.photo.token));
        });

        test(
          'breaks a same-second tie by id, as the stored preview does',
          () async {
            await seedRoom();
            await message('msg-a', sender: visibleMember, createdAt: 100);
            await message('msg-b', sender: visibleMember, createdAt: 100);
            await message('hidden', sender: hiddenMember, createdAt: 200);

            final seen = await activity();

            expect(seen?.content, equals('text of msg-b'));
          },
        );

        test('is empty when only excluded senders wrote', () async {
          await seedRoom();
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen, isNotNull);
          expect(seen?.content, isNull);
          expect(seen?.createdAt, isNull);
          expect(seen?.senderPubkey, isNull);
          expect(seen?.hasUnread, isFalse);
        });
      });

      group('hasUnread', () {
        test('is false when only excluded senders wrote after the read '
            'cursor', () async {
          await seedRoom(readCursor: 150);
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.hasUnread, isFalse);
        });

        test(
          'is true when a visible member wrote after the read cursor',
          () async {
            await seedRoom(readCursor: 150);
            await message('visible', sender: visibleMember, createdAt: 200);
            await message('hidden', sender: hiddenMember, createdAt: 300);

            final seen = await activity();

            expect(seen?.hasUnread, isTrue);
          },
        );

        test('is false for a message at the read cursor itself', () async {
          await seedRoom(readCursor: 150);
          await message('visible', sender: visibleMember, createdAt: 150);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.hasUnread, isFalse);
        });

        test(
          'counts every visible message when the room was never read',
          () async {
            await seedRoom();
            final row = await dao.getConversation(room, ownerPubkey: owner);
            expect(row?.lastReadTimestamp, isNull);
            await message('visible', sender: visibleMember, createdAt: 100);
            await message('hidden', sender: hiddenMember, createdAt: 200);

            final seen = await activity();

            expect(seen?.hasUnread, isTrue);
          },
        );

        // Writing marks a group read without moving its read cursor.
        test('is false when the viewer wrote after every visible member, '
            'though the read cursor lags', () async {
          await seedRoom(readCursor: 50);
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('own', sender: owner, createdAt: 150);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.hasUnread, isFalse);
        });

        test('stays false while the deletion of the message the viewer wrote '
            'after every visible member is pending', () async {
          await seedRoom(readCursor: 50);
          await message('visible', sender: visibleMember, createdAt: 100);
          await message('own', sender: owner, createdAt: 150);
          await message('hidden', sender: hiddenMember, createdAt: 200);
          expect(
            await database.directMessagesDao.markMessageDeletionPending(
              'own',
              deletionRumorJson: '{"kind":5}',
              ownerPubkey: owner,
            ),
            isTrue,
          );

          final seen = await activity();

          expect(seen?.content, equals('text of visible'));
          expect(seen?.hasUnread, isFalse);
        });

        test("is true when a visible member wrote after the viewer's own "
            'newest message', () async {
          await seedRoom(readCursor: 50);
          await message('own', sender: owner, createdAt: 100);
          await message('visible', sender: visibleMember, createdAt: 150);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.hasUnread, isTrue);
        });

        test("never counts the viewer's own messages", () async {
          await seedRoom();
          await message('own', sender: owner, createdAt: 100);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.senderPubkey, equals(owner));
          expect(seen?.hasUnread, isFalse);
        });

        test("never counts the viewer's own messages stored in another "
            'case', () async {
          await seedRoom();
          await message('own', sender: owner.toUpperCase(), createdAt: 100);
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.senderPubkey, equals(owner.toUpperCase()));
          expect(seen?.hasUnread, isFalse);
        });

        test('does not count a legacy unowned copy of a message whose owned '
            'copy was retracted', () async {
          await seedRoom(readCursor: 120);
          await message('kept', sender: visibleMember, createdAt: 100);
          await retractedWithLegacyCopy();
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.hasUnread, isFalse);
        });

        test('does not count a retraction every recipient confirmed', () async {
          await seedRoom();
          await message('retracted', sender: visibleMember, createdAt: 100);
          await database.directMessagesDao.markMessageDeleted(
            'retracted',
            ownerPubkey: owner,
          );
          await message('hidden', sender: hiddenMember, createdAt: 200);

          final seen = await activity();

          expect(seen?.hasUnread, isFalse);
        });
      });

      test('reads each conversation against its own excluded set', () async {
        final secondRoom = 'f' * 64;
        await seedRoom();
        await seedRoom(id: secondRoom);
        for (final id in [room, secondRoom]) {
          await message(
            '$id-visible',
            sender: visibleMember,
            createdAt: 100,
            conversationId: id,
          );
          await message(
            '$id-hidden',
            sender: hiddenMember,
            createdAt: 200,
            conversationId: id,
          );
        }

        final seen = await dao.visibleActivityExcluding({
          room: {hiddenMember},
          secondRoom: {visibleMember},
        }, ownerPubkey: owner);

        expect(seen[room]?.senderPubkey, equals(visibleMember));
        expect(seen[secondRoom]?.senderPubkey, equals(hiddenMember));
      });

      test('leaves out a conversation the owner has no row for', () async {
        await seedRoom(ownerPubkey: otherOwner);
        await message(
          'visible',
          sender: visibleMember,
          createdAt: 100,
          ownerPubkey: otherOwner,
        );

        final seen = await dao.visibleActivityExcluding({
          room: {hiddenMember},
        }, ownerPubkey: owner);

        expect(seen, isEmpty);
      });

      test('writes nothing to the conversation row', () async {
        await seedRoom(readCursor: 150);
        await message('visible', sender: visibleMember, createdAt: 100);
        await message('hidden', sender: hiddenMember, createdAt: 200);
        await dao.upsertConversation(
          id: room,
          participantPubkeys: '["$owner","$visibleMember","$hiddenMember"]',
          isGroup: true,
          createdAt: 1700000000,
          lastMessageContent: 'text of hidden',
          lastMessageTimestamp: 200,
          lastMessageSenderPubkey: hiddenMember,
          isRead: false,
          ownerPubkey: owner,
        );
        final before = await dao.getConversation(room, ownerPubkey: owner);
        expect(before?.lastMessageSenderPubkey, equals(hiddenMember));

        await activity();

        final after = await dao.getConversation(room, ownerPubkey: owner);
        expect(after, equals(before));
      });
    });
  });
}
