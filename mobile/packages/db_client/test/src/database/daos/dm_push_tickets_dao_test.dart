// ABOUTME: Tests the owner-scoped store of private DM push tickets: the ones an
// ABOUTME: account issued to its contacts and the ones its contacts gave it.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final owner = 'a' * 64;
  final otherOwner = 'b' * 64;
  final peer = 'c' * 64;
  final secondPeer = 'd' * 64;

  String ticket(int n) => n.toRadixString(16).padLeft(64, '0');

  late AppDatabase database;
  late DmPushTicketsDao dao;

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.dmPushTicketsDao;
  });

  tearDown(() => database.close());

  group(DmPushTicketsDao, () {
    group('store', () {
      test('returns the newest ticket stored for a peer', () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.received,
          ticket: ticket(1),
          updatedAt: 100,
        );
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.received,
          ticket: ticket(2),
          updatedAt: 200,
        );

        expect(
          await dao.newestTicket(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
          ),
          equals(ticket(2)),
        );
      });

      test('keeps the first time a ticket was seen when it is stored '
          'again', () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 100,
        );
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(2),
          updatedAt: 200,
        );
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 300,
        );

        expect(
          await dao.newestTicket(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.issued,
          ),
          equals(ticket(2)),
        );
      });

      test('keeps at most four tickets per peer and direction, dropping the '
          'oldest', () async {
        for (var n = 1; n <= 6; n++) {
          await dao.store(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.issued,
            ticket: ticket(n),
            updatedAt: n * 100,
          );
        }
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: secondPeer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(9),
          updatedAt: 1,
        );

        final rows = await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.issued,
        );
        expect(
          rows.where((r) => r.peerPubkey == peer).map((r) => r.ticket).toSet(),
          equals({ticket(3), ticket(4), ticket(5), ticket(6)}),
        );
        expect(
          rows.where((r) => r.peerPubkey == secondPeer).map((r) => r.ticket),
          equals([ticket(9)]),
        );
      });

      test('keeps issued and received tickets apart', () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 100,
        );

        expect(
          await dao.newestTicket(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
          ),
          isNull,
        );
      });
    });

    group('watchTickets', () {
      test("emits only the owner's tickets of one direction", () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 100,
        );
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.received,
          ticket: ticket(2),
          updatedAt: 100,
        );
        await dao.store(
          ownerPubkey: otherOwner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(3),
          updatedAt: 100,
        );

        final rows = await dao
            .watchTickets(
              ownerPubkey: owner,
              direction: DmPushTicketDirection.issued,
            )
            .first;

        expect(rows.map((r) => r.ticket), equals([ticket(1)]));
      });
    });

    group('clearAllForUser', () {
      test("deletes only that owner's tickets", () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 100,
        );
        await dao.store(
          ownerPubkey: otherOwner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(2),
          updatedAt: 100,
        );

        expect(await dao.clearAllForUser(owner), equals(1));
        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.issued,
          ),
          isEmpty,
        );
        expect(
          await dao.ticketsFor(
            ownerPubkey: otherOwner,
            direction: DmPushTicketDirection.issued,
          ),
          hasLength(1),
        );
      });
    });

    group('deleteForOwnersNotIn', () {
      test('keeps only the listed owners', () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.received,
          ticket: ticket(1),
          updatedAt: 100,
        );
        await dao.store(
          ownerPubkey: otherOwner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.received,
          ticket: ticket(2),
          updatedAt: 100,
        );

        expect(await dao.deleteForOwnersNotIn({owner}), equals(1));
        expect(
          await dao.newestTicket(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
          ),
          equals(ticket(1)),
        );
        expect(
          await dao.newestTicket(
            ownerPubkey: otherOwner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
          ),
          isNull,
        );
      });
    });

    group('backfillFromDirectMessages', () {
      Future<void> conversation(
        String id, {
        required String ownerPubkey,
        required List<String> participants,
        bool isGroup = false,
      }) => database.conversationsDao.upsertConversation(
        id: id,
        participantPubkeys: jsonEncode(participants),
        isGroup: isGroup,
        createdAt: 1,
        ownerPubkey: ownerPubkey,
      );

      Future<void> message(
        String id, {
        required String conversationId,
        required String sender,
        required String ownerPubkey,
        required List<List<String>> tags,
        int createdAt = 500,
      }) async {
        final inserted = await database.directMessagesDao.insertMessage(
          id: id,
          conversationId: conversationId,
          senderPubkey: sender,
          content: 'hi',
          createdAt: createdAt,
          giftWrapId: 'wrap-$id',
          tagsJson: jsonEncode(tags),
          ownerPubkey: ownerPubkey,
        );
        expect(inserted, isTrue, reason: 'the fixture row must really exist');
      }

      test('stores received tickets from peers and issued tickets from the '
          "owner's own messages", () async {
        await conversation(
          'room',
          ownerPubkey: owner,
          participants: [
            owner,
            peer,
          ],
        );
        await message(
          'from-peer',
          conversationId: 'room',
          sender: peer,
          ownerPubkey: owner,
          tags: [
            ['p', owner],
            ['dm_push_ticket', ticket(1)],
          ],
        );
        await message(
          'from-owner',
          conversationId: 'room',
          sender: owner,
          ownerPubkey: owner,
          tags: [
            ['p', peer],
            ['dm_push_ticket', ticket(2)],
          ],
          createdAt: 600,
        );

        await dao.backfillFromDirectMessages();

        expect(
          await dao.newestTicket(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
          ),
          equals(ticket(1)),
        );
        final issued = await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.issued,
        );
        expect(issued.single.peerPubkey, equals(peer));
        expect(issued.single.ticket, equals(ticket(2)));
        expect(issued.single.updatedAt, equals(600));
      });

      test('ignores group messages and malformed tickets', () async {
        await conversation(
          'group',
          ownerPubkey: owner,
          participants: [owner, peer, secondPeer],
          isGroup: true,
        );
        await conversation(
          'room',
          ownerPubkey: owner,
          participants: [
            owner,
            secondPeer,
          ],
        );
        await message(
          'group-message',
          conversationId: 'group',
          sender: peer,
          ownerPubkey: owner,
          tags: [
            ['dm_push_ticket', ticket(1)],
          ],
        );
        await message(
          'uppercase',
          conversationId: 'room',
          sender: secondPeer,
          ownerPubkey: owner,
          tags: [
            ['dm_push_ticket', ticket(2).toUpperCase().replaceAll('0', 'A')],
          ],
        );
        await message(
          'short',
          conversationId: 'room',
          sender: secondPeer,
          ownerPubkey: owner,
          tags: [
            ['dm_push_ticket', 'abc'],
          ],
        );

        await dao.backfillFromDirectMessages();

        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.received,
          ),
          isEmpty,
        );
      });
    });
  });
}
