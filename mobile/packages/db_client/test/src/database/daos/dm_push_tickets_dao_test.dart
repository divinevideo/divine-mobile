// ABOUTME: Tests the owner-scoped store of private DM push tickets: the ones an
// ABOUTME: account issued to its contacts and the ones its contacts gave it.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final owner = 'a' * 64;
  final otherOwner = 'e' * 64;
  final peer = '2' * 64;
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

      test('reports that it added a new ticket', () async {
        expect(
          await dao.store(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.issued,
            ticket: ticket(1),
            updatedAt: 100,
          ),
          isTrue,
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
        final storedAgain = await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 300,
        );

        expect(storedAgain, isFalse);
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

      test('revokes the tickets it prunes when asked to, so their hashes '
          'stay tombstoned', () async {
        for (var n = 1; n <= DmPushTicketsDao.maxTicketsPerPeer; n++) {
          await dao.store(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.issued,
            ticket: ticket(n),
            updatedAt: 100 + n,
            hashPruned: (pruned) => 'hash-$pruned',
          );
        }
        expect(await dao.revokedHashes(owner), isEmpty);

        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(9),
          updatedAt: 900,
          hashPruned: (pruned) => 'hash-$pruned',
        );

        expect(
          (await dao.issuedTo(
            ownerPubkey: owner,
            peerPubkey: peer,
          )).map((row) => row.ticket),
          isNot(contains(ticket(1))),
        );
        expect(await dao.revokedHashes(owner), equals({'hash-${ticket(1)}'}));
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

    group('revoke', () {
      Future<void> issue(String peerPubkey, int n) => dao.store(
        ownerPubkey: owner,
        peerPubkey: peerPubkey,
        direction: DmPushTicketDirection.issued,
        ticket: ticket(n),
        updatedAt: 100 + n,
      );

      test(
        'deletes the issued tickets it names and keeps their hashes',
        () async {
          await issue(peer, 1);
          await issue(peer, 2);
          await issue(secondPeer, 3);
          await dao.store(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: DmPushTicketDirection.received,
            ticket: ticket(1),
            updatedAt: 100,
          );

          await dao.revoke(
            ownerPubkey: owner,
            tickets: {ticket(1): 'h1', ticket(2): 'h2'},
            revokedAt: 500,
          );

          expect(
            await dao.issuedTo(ownerPubkey: owner, peerPubkey: peer),
            isEmpty,
          );
          expect(
            (await dao.issuedTo(
              ownerPubkey: owner,
              peerPubkey: secondPeer,
            )).map((row) => row.ticket),
            equals([ticket(3)]),
          );
          expect(
            await dao.newestTicket(
              ownerPubkey: owner,
              peerPubkey: peer,
              direction: DmPushTicketDirection.received,
            ),
            equals(ticket(1)),
            reason: 'a ticket a peer gave is not the one the owner revoked',
          );
          expect(await dao.revokedHashes(owner), equals({'h1', 'h2'}));
          expect(await dao.isRevoked(owner, 'h1'), isTrue);
          expect(await dao.isRevoked(owner, 'h3'), isFalse);
          expect(await dao.isRevoked(otherOwner, 'h1'), isFalse);
        },
      );

      test('records revoked hashes of tickets it does not hold', () async {
        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'other-device'},
          revokedAt: 500,
        );

        expect(await dao.revokedHashes(owner), equals({'other-device'}));
      });

      test('keeps the first revocation time of a hash', () async {
        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'h1'},
          revokedAt: 500,
        );
        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'h1'},
          revokedAt: 900,
        );

        final rows = await database
            .select(database.dmPushTicketRevocations)
            .get();
        expect(rows.single.revokedAt, equals(500));
      });

      test('lists revoked hashes newest first, by time and then by the '
          'order they were given', () async {
        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'old'},
          revokedAt: 100,
        );
        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'newest', 'newer'},
          revokedAt: 200,
        );

        expect(
          (await dao.revokedHashes(owner)).toList(),
          equals(['newest', 'newer', 'old']),
        );
      });

      test('watchRevokedHashes emits each new revocation', () async {
        final emitted = <Set<String>>[];
        final subscription = dao.watchRevokedHashes(owner).listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();

        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'h1'},
          revokedAt: 500,
        );
        await pumpEventQueue();

        expect(emitted.first, isEmpty);
        expect(emitted.last, equals({'h1'}));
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

    group('handoffs', () {
      const day = 86400;
      const delays = [7 * day, 30 * day, 90 * day];

      Future<DmPushTicketHandoffRow> row() async =>
          (await dao.handoffFor(ownerPubkey: owner, peerPubkey: peer))!;

      test('records a queued handoff and counts it in its window', () async {
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 1000,
        );

        final handoff = await row();
        expect(handoff.ticketHash, equals('hash-1'));
        expect(handoff.queuedAt, equals(1000));
        expect(handoff.firstQueuedAt, equals(1000));
        expect(handoff.deliveredAt, isNull);
        expect(handoff.resends, equals(0));
        expect(await dao.handoffsQueuedSince(owner, 1000), equals(1));
        expect(await dao.handoffsQueuedSince(owner, 1001), equals(0));
        expect(await dao.handoffsQueuedSince(otherOwner, 0), equals(0));
      });

      test('a ticket queued again counts a resend, delivered or not, and '
          'keeps its first queue and delivery times', () async {
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 1000,
        );
        // Never delivered: queued again.
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 5000,
        );
        expect((await row()).resends, equals(1));
        expect((await row()).firstQueuedAt, equals(1000));

        await dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          deliveredAt: 5010,
        );
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 9000,
        );
        await dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          deliveredAt: 9010,
        );

        final handoff = await row();
        expect(handoff.deliveredAt, equals(5010));
        expect(handoff.firstQueuedAt, equals(1000));
        expect(handoff.queuedAt, equals(9000));
        expect(handoff.resends, equals(2));
      });

      test('a new ticket starts over: undelivered, no resends', () async {
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 1000,
        );
        await dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          deliveredAt: 1010,
        );
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 2000,
        );

        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-2',
          queuedAt: 5000,
        );

        final handoff = await row();
        expect(handoff.ticketHash, equals('hash-2'));
        expect(handoff.deliveredAt, isNull);
        expect(handoff.resends, equals(0));
        expect(handoff.queuedAt, equals(5000));
        expect(handoff.firstQueuedAt, equals(5000));
      });

      test('a delivery seen without a queued handoff records the ticket and '
          'its window', () async {
        await dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          deliveredAt: 1200,
          seenAt: 1200,
          resendDelays: delays,
        );

        final handoff = await row();
        expect(handoff.ticketHash, equals('hash-1'));
        expect(handoff.deliveredAt, equals(1200));
        expect(handoff.queuedAt, equals(1200));
        expect(handoff.resends, equals(0));
        expect(await dao.handoffsQueuedSince(owner, 1100), equals(1));
      });

      test('two devices agree on the earliest delivery and on the resends '
          'either sent', () async {
        // This device handed the ticket over on day 0 and resent it on day 7.
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 0,
        );
        await dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          deliveredAt: 10,
        );
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 7 * day + 10,
        );
        // The other device's copy of a resend it sent on day 30.
        await dao.recordHandoffDelivered(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          deliveredAt: 30 * day + 10,
          seenAt: 30 * day + 10,
          resendDelays: delays,
        );

        final handoff = await row();
        expect(handoff.deliveredAt, equals(10));
        expect(handoff.resends, equals(2));
        expect(handoff.queuedAt, equals(30 * day + 10));
      });

      test('self-copies read back out of order still count every resend '
          'sent', () async {
        // A re-drain reads the day-7 resend before the day-0 handoff.
        for (final at in [7 * day + 5, 5]) {
          await dao.recordHandoffDelivered(
            ownerPubkey: owner,
            peerPubkey: peer,
            ticketHash: 'hash-1',
            deliveredAt: at,
            seenAt: at,
            resendDelays: delays,
          );
        }

        final handoff = await row();
        expect(handoff.deliveredAt, equals(5));
        expect(handoff.resends, equals(1));
        expect(handoff.queuedAt, equals(7 * day + 5));
      });

      test('never counts more resends than the schedule has, when a queue '
          "races another device's self-copy", () async {
        // Day 0, then another device's copy of its day-90 resend: three
        // resends are already on record.
        for (final at in [0, 90 * day]) {
          await dao.recordHandoffDelivered(
            ownerPubkey: owner,
            peerPubkey: peer,
            ticketHash: 'hash-1',
            deliveredAt: at,
            seenAt: at,
            resendDelays: delays,
          );
        }
        expect((await row()).resends, equals(3));

        // This device planned its own resend before the copy arrived.
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 90 * day + 5,
        );

        expect(
          (await row()).resends,
          equals(DmPushTicketsDao.maxHandoffResends),
        );
        expect(DmPushTicketsDao.maxHandoffResends, equals(3));
      });

      test('keeps a waiting revocation check, with its first time, until it '
          'is cleared', () async {
        await dao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: peer,
          capableAt: 50,
        );
        await dao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: peer,
          since: 300,
        );
        await dao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: peer,
          since: 900,
        );
        await dao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: secondPeer,
          since: 100,
        );

        expect(
          await dao.deferredRevocationChecks(owner),
          equals([secondPeer, peer]),
        );
        expect((await row()).revocationCheckSince, equals(300));
        expect((await row()).capableAt, equals(50));
        expect(await dao.deferredRevocationChecks(otherOwner), isEmpty);

        await dao.clearRevocationCheck(ownerPubkey: owner, peerPubkey: peer);
        expect(await dao.deferredRevocationChecks(owner), equals([secondPeer]));
      });

      test('watches waiting peers in revocation order for one owner', () async {
        final emitted = <List<String>>[];
        final subscription = dao
            .watchDeferredRevocationChecks(owner)
            .listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(emitted.last, isEmpty);
        await dao.deferRevocationCheck(
          ownerPubkey: otherOwner,
          peerPubkey: owner,
          since: 1,
        );
        await dao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: peer,
          since: 300,
        );
        await dao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: secondPeer,
          since: 100,
        );
        await pumpEventQueue();
        expect(emitted.last, [secondPeer, peer]);

        await dao.clearRevocationCheck(ownerPubkey: owner, peerPubkey: peer);
        await pumpEventQueue();
        expect(emitted.last, [secondPeer]);
      });

      test('marks a peer capable once and keeps its handoff state', () async {
        await dao.recordHandoffQueued(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticketHash: 'hash-1',
          queuedAt: 1000,
        );
        await dao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: peer,
          capableAt: 3000,
        );
        await dao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: peer,
          capableAt: 4000,
        );
        await dao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: secondPeer,
          capableAt: 5000,
        );

        final handoff = await row();
        expect(handoff.capableAt, equals(3000));
        expect(handoff.ticketHash, equals('hash-1'));
        final second = await dao.handoffFor(
          ownerPubkey: owner,
          peerPubkey: secondPeer,
        );
        expect(second!.capableAt, equals(5000));
        expect(second.ticketHash, isNull);
        expect(second.queuedAt, isNull);
        expect(
          (await dao.handoffsFor(owner)).map((row) => row.peerPubkey),
          unorderedEquals([peer, secondPeer]),
        );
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

        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'gone'},
          revokedAt: 100,
        );
        await dao.revoke(
          ownerPubkey: otherOwner,
          tickets: const {},
          revokedHashes: {'kept'},
          revokedAt: 100,
        );

        for (final account in [owner, otherOwner]) {
          await dao.markHandoffCapable(
            ownerPubkey: account,
            peerPubkey: peer,
            capableAt: 100,
          );
        }

        expect(await dao.clearAllForUser(owner), equals(1));
        expect(await dao.handoffsFor(owner), isEmpty);
        expect(await dao.handoffsFor(otherOwner), hasLength(1));
        expect(await dao.revokedHashes(owner), isEmpty);
        expect(await dao.revokedHashes(otherOwner), equals({'kept'}));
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

    group('owner key case', () {
      Future<void> seed() async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(1),
          updatedAt: 100,
        );
        await dao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: peer,
          capableAt: 100,
        );
      }

      test('deleteForOwnersNotIn keeps an owner listed in another '
          'case', () async {
        await seed();
        expect(owner.toUpperCase(), isNot(equals(owner)));

        expect(await dao.deleteForOwnersNotIn({owner.toUpperCase()}), isZero);

        expect(await dao.handoffsFor(owner), hasLength(1));
        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.issued,
          ),
          hasLength(1),
        );
      });

      test('clearAllForUser clears an owner named in another case', () async {
        await seed();

        expect(await dao.clearAllForUser(owner.toUpperCase()), equals(1));

        expect(await dao.handoffsFor(owner), isEmpty);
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

        await dao.revoke(
          ownerPubkey: owner,
          tickets: const {},
          revokedHashes: {'kept'},
          revokedAt: 100,
        );
        await dao.revoke(
          ownerPubkey: otherOwner,
          tickets: const {},
          revokedHashes: {'gone'},
          revokedAt: 100,
        );

        for (final account in [owner, otherOwner]) {
          await dao.markHandoffCapable(
            ownerPubkey: account,
            peerPubkey: peer,
            capableAt: 100,
          );
        }

        expect(await dao.deleteForOwnersNotIn({owner}), equals(1));
        expect(await dao.handoffsFor(owner), hasLength(1));
        expect(await dao.handoffsFor(otherOwner), isEmpty);
        expect(await dao.revokedHashes(owner), equals({'kept'}));
        expect(await dao.revokedHashes(otherOwner), isEmpty);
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

      group('endpoint binding', () {
        const endpoint = 'https://relay.example/api/dm/notify';

        Future<DmPushTicketRow> receivedRow() async => (await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.received,
        )).single;

        setUp(
          () => conversation(
            'room',
            ownerPubkey: owner,
            participants: [owner, peer],
          ),
        );

        test('binds the tickets of three-element tags to the endpoint they '
            'name, received and issued alike', () async {
          await message(
            'from-peer',
            conversationId: 'room',
            sender: peer,
            ownerPubkey: owner,
            tags: [
              ['p', owner],
              ['dm_push_ticket', ticket(1), endpoint],
            ],
          );
          await message(
            'from-owner',
            conversationId: 'room',
            sender: owner,
            ownerPubkey: owner,
            tags: [
              ['p', peer],
              ['dm_push_ticket', ticket(2), endpoint],
            ],
          );

          await dao.backfillFromDirectMessages();

          expect(
            await dao.newestTicketForService(
              ownerPubkey: owner,
              peerPubkey: peer,
              direction: DmPushTicketDirection.received,
              notifyUrl: endpoint,
            ),
            equals(ticket(1)),
          );
          expect(
            await dao.newestTicketForService(
              ownerPubkey: owner,
              peerPubkey: peer,
              direction: DmPushTicketDirection.issued,
              notifyUrl: endpoint,
            ),
            equals(ticket(2)),
          );
        });

        test('leaves the ticket of a tag with more than three elements '
            'unbound, as live ingest does', () async {
          await message(
            'from-peer',
            conversationId: 'room',
            sender: peer,
            ownerPubkey: owner,
            tags: [
              ['dm_push_ticket', ticket(1), endpoint, 'extra'],
            ],
          );

          await dao.backfillFromDirectMessages();

          final row = await receivedRow();
          expect(row.ticket, equals(ticket(1)));
          expect(row.notifyUrl, isNull);
        });

        test('keeps a restored ticket bound to its first endpoint when a '
            'later replay names another', () async {
          const firstEndpoint = 'https://a.example/api/dm/notify';
          const laterEndpoint = 'https://b.example/api/dm/notify';
          await message(
            'first',
            conversationId: 'room',
            sender: peer,
            ownerPubkey: owner,
            tags: [
              ['dm_push_ticket', ticket(1), firstEndpoint],
            ],
          );

          // Establish the first binding before a conflicting replay arrives.
          await dao.backfillFromDirectMessages();
          expect((await receivedRow()).notifyUrl, equals(firstEndpoint));
          await message(
            'later',
            conversationId: 'room',
            sender: peer,
            ownerPubkey: owner,
            tags: [
              ['dm_push_ticket', ticket(1), laterEndpoint],
            ],
            createdAt: 600,
          );
          await dao.backfillFromDirectMessages();

          final row = await receivedRow();
          expect(row.notifyUrl, equals(firstEndpoint));
          expect(row.updatedAt, equals(500));
        });
      });

      test('restores only unambiguous signed endpoints and never rebinds '
          'an existing ticket', () async {
        const first = 'https://a.example/api/dm/notify';
        const second = 'https://b.example/api/dm/notify';
        await conversation(
          'room',
          ownerPubkey: owner,
          participants: [owner, peer],
        );
        Future<void> tagged(int n, int at, List<String> suffix) => message(
          'event-$n-$at',
          conversationId: 'room',
          sender: peer,
          ownerPubkey: owner,
          createdAt: at,
          tags: [
            ['p', owner],
            ['dm_push_ticket', ticket(n), ...suffix],
          ],
        );
        await tagged(1, 200, [first]);
        await tagged(1, 100, [first]);
        await tagged(2, 110, [first]);
        await tagged(2, 120, [second]);
        await tagged(3, 130, []);
        await tagged(3, 140, [first]);
        await tagged(4, 150, [first, 'extra']);

        await dao.backfillFromDirectMessages();

        final rows = await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.received,
        );
        expect(
          {for (final row in rows) row.ticket: row.notifyUrl},
          {
            ticket(1): first,
            ticket(2): null,
            ticket(3): null,
            ticket(4): null,
          },
        );
        expect(
          rows.singleWhere((row) => row.ticket == ticket(1)).updatedAt,
          100,
        );
        for (final n in [1, 2]) {
          expect(
            await dao.store(
              ownerPubkey: owner,
              peerPubkey: peer,
              direction: DmPushTicketDirection.received,
              ticket: ticket(n),
              updatedAt: 300,
              notifyUrl: second,
            ),
            isFalse,
          );
        }
        await tagged(1, 400, [second]);
        await dao.backfillFromDirectMessages();
        final repeated = await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.received,
        );
        expect(repeated, rows);
      });

      test('honors the first valid ticket in a rumor and leaves conflicting '
          'bindings for that ticket unbound', () async {
        const endpoint = 'https://a.example/api/dm/notify';
        await conversation(
          'room',
          ownerPubkey: owner,
          participants: [owner, peer],
        );
        await message(
          'multiple',
          conversationId: 'room',
          sender: owner,
          ownerPubkey: owner,
          tags: [
            ['p', peer],
            ['dm_push_ticket', 'bad', endpoint],
            ['dm_push_ticket', ticket(1), endpoint],
            ['dm_push_ticket', ticket(2), endpoint],
            ['dm_push_ticket', ticket(1), 'https://b.example/api/dm/notify'],
          ],
        );
        await dao.backfillFromDirectMessages();
        final issued = await dao.issuedTo(ownerPubkey: owner, peerPubkey: peer);
        expect(issued.map((row) => row.ticket), [ticket(1)]);
        expect(issued.single.notifyUrl, isNull);
      });

      test(
        'revokes pruned issued tickets while retaining the per-peer cap',
        () async {
          await conversation(
            'room',
            ownerPubkey: owner,
            participants: [owner, peer],
          );
          for (var n = 1; n <= 5; n++) {
            await message(
              'issued-$n',
              conversationId: 'room',
              sender: owner,
              ownerPubkey: owner,
              tags: [
                ['dm_push_ticket', ticket(n)],
              ],
              createdAt: n * 100,
            );
            await message(
              'received-$n',
              conversationId: 'room',
              sender: peer,
              ownerPubkey: owner,
              tags: [
                ['dm_push_ticket', ticket(n + 10)],
              ],
              createdAt: n * 100,
            );
          }

          await dao.backfillFromDirectMessages();

          final issued = await dao.issuedTo(
            ownerPubkey: owner,
            peerPubkey: peer,
          );
          expect(issued.map((row) => row.ticket), [
            for (var n = 5; n >= 2; n--) ticket(n),
          ]);
          // Known hash of the synthetic ticket 1. Losing its row must not
          // lose the authority to exclude it from a published registration.
          expect(await dao.revokedHashes(owner), {'7EkW3Sj8TBDXjih8pdnMUQ'});
          expect(await dao.revokedHashes(otherOwner), isEmpty);
          expect(
            await dao.ticketsFor(
              ownerPubkey: owner,
              direction: DmPushTicketDirection.received,
            ),
            hasLength(4),
          );
          await dao.backfillFromDirectMessages();
          expect(await dao.revokedHashes(owner), {'7EkW3Sj8TBDXjih8pdnMUQ'});
        },
      );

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
        await message(
          'well-formed',
          conversationId: 'room',
          sender: secondPeer,
          ownerPubkey: owner,
          tags: [
            ['dm_push_ticket', ticket(3)],
          ],
        );

        await dao.backfillFromDirectMessages();

        final received = await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.received,
        );
        expect(received.map((row) => row.ticket), equals([ticket(3)]));
        expect(received.single.peerPubkey, equals(secondPeer));
      });

      test('a repeat backfill keeps a revoked issued ticket out', () async {
        await conversation(
          'room',
          ownerPubkey: owner,
          participants: [owner, peer],
        );
        await message(
          'issued',
          conversationId: 'room',
          sender: owner,
          ownerPubkey: owner,
          tags: [
            ['dm_push_ticket', ticket(1)],
          ],
          createdAt: 100,
        );
        await dao.backfillFromDirectMessages();
        const hash = '7EkW3Sj8TBDXjih8pdnMUQ';
        await dao.revoke(
          ownerPubkey: owner,
          tickets: {ticket(1): hash},
          revokedAt: 200,
        );

        await dao.backfillFromDirectMessages();

        expect(
          await dao.issuedTo(ownerPubkey: owner, peerPubkey: peer),
          isEmpty,
        );
        expect(await dao.revokedHashes(owner), {hash});
      });
    });
  });
}
