// ABOUTME: Verifies historical DM ticket recovery across a hard revocation.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nip59/dm_push_ticket_hash.dart';

void main() {
  final owner = 'a' * 64;
  final otherOwner = 'b' * 64;
  final peer = 'c' * 64;
  final otherPeer = 'd' * 64;
  const cutoff = 100;
  String ticket(int n) => n.toRadixString(16).padLeft(64, '0');

  late AppDatabase database;
  late DmPushTicketsDao dao;

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.dmPushTicketsDao;
  });
  tearDown(() => database.close());

  Future<void> message(
    String account,
    String contact,
    int bearer,
    int at, {
    bool received = false,
  }) async {
    final room = '$account-$contact';
    final id = '$room-$received-$bearer-$at';
    await database.conversationsDao.upsertConversation(
      id: room,
      participantPubkeys: jsonEncode([account, contact]),
      isGroup: false,
      createdAt: 1,
      ownerPubkey: account,
    );
    final inserted = await database.directMessagesDao.insertMessage(
      id: id,
      conversationId: room,
      senderPubkey: received ? contact : account,
      content: '',
      createdAt: at,
      giftWrapId: 'wrap-$id',
      tagsJson: jsonEncode([
        [dmPushTicketTag, ticket(bearer)],
      ]),
      ownerPubkey: account,
    );
    expect(inserted, isTrue);
  }

  Future<Set<String>> issued(String account, String contact) async => {
    for (final row in await dao.issuedTo(
      ownerPubkey: account,
      peerPubkey: contact,
    ))
      row.ticket,
  };

  group('historical policy timestamps', () {
    Future<bool> copy(
      int bearer,
      int orderingTime,
      int? signedAt, {
      String? url,
    }) => dao.store(
      ownerPubkey: owner,
      peerPubkey: peer,
      direction: DmPushTicketDirection.issued,
      ticket: ticket(bearer),
      updatedAt: orderingTime,
      rumorCreatedAt: signedAt,
      notifyUrl: url,
    );

    test(
      'a newly learned signed edge considers dated copies of a local mint',
      () async {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(4),
          updatedAt: 150,
          locallyMinted: true,
        );
        await copy(4, 150, 90);
        await dao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: cutoff,
        );
        expect(await dao.isRevoked(owner, dmPushTicketHash(ticket(4))), isTrue);
        expect(await issued(owner, peer), isEmpty);
      },
    );

    test(
      'dates a delayed edge by the earliest authenticated copy',
      () async {
        await copy(1, 50, 200, url: 'https://one.example/notify');
        await copy(2, 150, 190, url: 'https://one.example/notify');
        expect(
          await copy(2, 80, 100, url: 'https://two.example/notify'),
          isFalse,
        );
        await copy(3, 50, null, url: 'https://one.example/notify');
        await copy(2, 250, 220, url: 'https://two.example/notify');
        final before = await dao.issuedTo(ownerPubkey: owner, peerPubkey: peer);
        final earlier = before.singleWhere((row) => row.ticket == ticket(2));
        expect(earlier.updatedAt, 150);
        expect(earlier.earliestRumorCreatedAt, 100);
        expect(earlier.notifyUrl, 'https://one.example/notify');
        await dao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: cutoff,
        );
        expect(await issued(owner, peer), {ticket(1), ticket(3)});
        expect(await dao.revokedHashes(owner), {dmPushTicketHash(ticket(2))});
        expect(await dao.undatedAtCutoff(owner), {ticket(3)});
        expect(
          (await dao.eligibleIssuedTo(
            ownerPubkey: owner,
            peerPubkey: peer,
          )).map((row) => row.ticket),
          [ticket(1)],
        );
        expect(
          await copy(3, 50, 180, url: 'https://two.example/notify'),
          isFalse,
        );
        expect(await dao.undatedAtCutoff(owner), isEmpty);
        final recovered = (await dao.eligibleIssuedTo(
          ownerPubkey: owner,
          peerPubkey: peer,
        )).singleWhere((row) => row.ticket == ticket(3));
        expect(recovered.notifyUrl, 'https://one.example/notify');
        expect(recovered.earliestRumorCreatedAt, 180);
      },
    );
  });

  group('backfillFromDirectMessages after a hard revocation', () {
    test(
      'withholds restored rows until authenticated evidence arrives',
      () async {
        await dao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: cutoff,
        );
        await message(owner, peer, 1, 120);
        await dao.backfillFromDirectMessages();
        expect(await issued(owner, peer), {ticket(1)});

        await message(owner, peer, 1, cutoff);
        await message(owner, peer, 2, 90);
        await message(owner, peer, 2, 130);
        await message(owner, peer, 3, cutoff + 1);
        await message(owner, peer, 2, 90, received: true);
        await message(otherOwner, peer, 2, 90);
        await message(owner, otherPeer, 4, 90);

        for (var i = 0; i < 2; i++) {
          await dao.backfillFromDirectMessages();
          expect(await issued(owner, peer), {ticket(1), ticket(2), ticket(3)});
          expect(await dao.undatedAtCutoff(owner), {
            ticket(1),
            ticket(2),
            ticket(3),
          });
          expect(
            await dao.eligibleIssuedTo(ownerPubkey: owner, peerPubkey: peer),
            isEmpty,
          );
          expect(await dao.revokedHashes(owner), isEmpty);
          expect(await issued(otherOwner, peer), {ticket(2)});
          expect(await dao.revokedHashes(otherOwner), isEmpty);
          expect(await issued(owner, otherPeer), {ticket(4)});
          expect(
            await dao.newestTicket(
              ownerPubkey: owner,
              peerPubkey: peer,
              direction: DmPushTicketDirection.received,
            ),
            ticket(2),
          );
        }
      },
    );

    test('exempts only a local mint for the exact peer and honors '
        'a permanent tombstone', () async {
      await dao.hardRevokePeers(
        ownerPubkey: owner,
        peers: {peer},
        through: cutoff,
      );
      for (final n in [1, 2, 3]) {
        await dao.store(
          ownerPubkey: owner,
          peerPubkey: n == 3 ? otherPeer : peer,
          direction: DmPushTicketDirection.issued,
          ticket: ticket(n),
          updatedAt: cutoff,
          locallyMinted: true,
        );
        await message(owner, peer, n, cutoff);
      }
      expect(await issued(owner, peer), {ticket(1), ticket(2)});
      expect(await issued(owner, otherPeer), {ticket(3)});
      await dao.absorbRevocations(
        ownerPubkey: owner,
        revokedAt: {dmPushTicketHash(ticket(2)): cutoff},
        revokedTickets: const [],
      );

      // Only the authenticated copy at the cutoff proves the third bearer
      // predates the hide for this peer. Its other-peer row cannot exempt it.
      await dao.store(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
        ticket: ticket(3),
        updatedAt: cutoff,
        rumorCreatedAt: cutoff,
      );
      await dao.backfillFromDirectMessages();

      expect(await issued(owner, peer), {ticket(1)});
      expect(await issued(owner, otherPeer), isEmpty);
      expect(await dao.revokedHashes(owner), {
        dmPushTicketHash(ticket(2)),
        dmPushTicketHash(ticket(3)),
      });
    });
  });
}
