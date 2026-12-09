// ABOUTME: Tests the owner-scoped retry state of DM alert requests: the exact
// ABOUTME: request a recipient wrap was built with, and what it waits for.

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final owner = 'a' * 64;
  final otherOwner = '3' * 64;
  final wrap = 'c' * 64;
  final secondWrap = 'd' * 64;
  const outgoingId = 'queued-dm';
  const body = '{"wrapId":"w","ticket":"t"}';
  const proof = '{"kind":27235}';

  late AppDatabase database;
  late DmNotifyRequestsDao dao;

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.dmNotifyRequestsDao;
  });

  tearDown(() => database.close());

  Future<void> enqueue(String id, String account) =>
      database.outgoingDmsDao.enqueue(
        OutgoingDm(
          id: id,
          conversationId: 'conversation',
          recipientPubkey: 'e' * 64,
          content: 'hi',
          createdAt: 1,
          rumorEventJson: '{}',
          recipientWrapStatus: OutgoingWrapStatus.pending,
          selfWrapStatus: OutgoingWrapStatus.pending,
          queuedAt: DateTime.utc(2026),
          ownerPubkey: account,
        ),
      );

  Future<void> keep({
    String ownerPubkey = '',
    String? wrapId,
    String requestBody = body,
    String? outgoing = outgoingId,
    int expiresAt = 1000,
    bool acked = false,
  }) async {
    final account = ownerPubkey.isEmpty ? owner : ownerPubkey;
    final parent = outgoing == null || account == owner
        ? outgoing
        : '$outgoing-$account';
    if (parent != null) await enqueue(parent, account);
    await dao.keep(
      ownerPubkey: account,
      wrapId: wrapId ?? wrap,
      outgoingId: parent,
      requestBody: requestBody,
      proofJson: proof,
      expiresAt: expiresAt,
      acked: acked,
    );
  }

  Future<void> delivered({
    String ownerPubkey = '',
    String? wrapId,
    bool acked = false,
  }) async {
    final who = ownerPubkey.isEmpty ? owner : ownerPubkey;
    await keep(ownerPubkey: who, wrapId: wrapId, acked: acked);
    await dao.markDelivered(who, wrapId ?? wrap);
  }

  group(DmNotifyRequestsDao, () {
    group('keep', () {
      test('stores the exact request, neither delivered nor acked', () async {
        await keep();

        final row = await dao.find(owner, wrap);
        expect(row, isNotNull);
        expect(row!.requestBody, equals(body));
        expect(row.proofJson, equals(proof));
        expect(row.outgoingId, equals(outgoingId));
        expect(row.expiresAt, equals(1000));
        expect(row.delivered, isFalse);
        expect(row.divineAcked, isFalse);
        expect(row.attempts, equals(0));
      });

      test('keeps the request first stored for the same wrap', () async {
        await keep();
        await keep(requestBody: 'rebuilt with another ticket');

        expect((await dao.find(owner, wrap))!.requestBody, equals(body));
      });

      test('forgets the request of a wrap the same DM replaced', () async {
        await keep();
        await keep(wrapId: secondWrap);

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(owner, secondWrap), isNotNull);
      });

      test('leaves a delivered request of the same DM alone', () async {
        await delivered();
        await keep(wrapId: secondWrap);

        expect(await dao.find(owner, wrap), isNotNull);
      });
    });

    group('keep with an ACK', () {
      test('records an ACK seen before the request was kept', () async {
        await keep(acked: true);

        expect((await dao.find(owner, wrap))!.divineAcked, isTrue);
      });

      test('never takes back an ACK already recorded', () async {
        await keep(acked: true);
        await keep();

        expect((await dao.find(owner, wrap))!.divineAcked, isTrue);
      });
    });

    group('markAcked', () {
      test('marks a kept request acked, keeping its bytes', () async {
        await keep();

        expect(await dao.markAcked(owner, wrap), isTrue);

        final row = (await dao.find(owner, wrap))!;
        expect(row.divineAcked, isTrue);
        expect(row.delivered, isFalse);
        expect(row.requestBody, equals(body));
      });

      test('stores nothing for a wrap with no request', () async {
        expect(await dao.markAcked(owner, wrap), isFalse);

        expect(await dao.find(owner, wrap), isNull);
      });
    });

    group('markDelivered', () {
      test('marks a kept request delivered, keeping its ACK', () async {
        await keep(acked: true);

        expect(await dao.markDelivered(owner, wrap), isTrue);

        final row = (await dao.find(owner, wrap))!;
        expect(row.delivered, isTrue);
        expect(row.divineAcked, isTrue);
      });

      test('stores nothing for a wrap with no request', () async {
        expect(await dao.markDelivered(owner, wrap), isFalse);

        expect(await dao.find(owner, wrap), isNull);
      });

      test('joins the caller transaction, so a rollback keeps it '
          'undelivered', () async {
        await keep(acked: true);

        await expectLater(
          database.transaction(() async {
            await dao.markDelivered(owner, wrap);
            throw StateError('rolled back');
          }),
          throwsStateError,
        );

        expect((await dao.find(owner, wrap))!.delivered, isFalse);
      });
    });

    group('deliveredFor', () {
      test('lists only delivered requests of the owner', () async {
        await delivered();
        await keep(wrapId: secondWrap, outgoing: 'another');
        await delivered(ownerPubkey: otherOwner);

        final rows = await dao.deliveredFor(owner);

        expect(rows.map((row) => row.wrapId), equals([wrap]));
      });
    });

    group('reserveAttempt', () {
      test('counts each attempt', () async {
        await delivered(acked: true);

        expect(
          await dao.reserveAttempt(owner, wrap, maxAttempts: 2),
          equals(1),
        );
        expect(
          await dao.reserveAttempt(owner, wrap, maxAttempts: 2),
          equals(2),
        );
      });

      test('counts nothing for a request that is gone', () async {
        expect(await dao.reserveAttempt(owner, wrap, maxAttempts: 2), isNull);
      });
    });

    group('remove', () {
      test('deletes one request and its credential', () async {
        await delivered(acked: true);
        await delivered(wrapId: secondWrap);

        await dao.remove(owner, wrap);

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(owner, secondWrap), isNotNull);
      });
    });

    group('discardUnacked', () {
      test('deletes a delivered request with no ACK', () async {
        await delivered();

        expect(await dao.discardUnacked(owner, wrap), isTrue);

        expect(await dao.find(owner, wrap), isNull);
      });

      test('leaves an ACKed request alone, however late the ACK', () async {
        await delivered();
        await dao.markAcked(owner, wrap);

        expect(await dao.discardUnacked(owner, wrap), isFalse);

        expect((await dao.find(owner, wrap))!.divineAcked, isTrue);
      });

      test('leaves an undelivered request alone', () async {
        await keep();

        expect(await dao.discardUnacked(owner, wrap), isFalse);

        expect(await dao.find(owner, wrap), isNotNull);
      });
    });

    group('ack watch deadline', () {
      test('a shorter watch cannot replace or discard a later watch', () async {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        Future<void> watch(int deadline) => dao.keep(
          ownerPubkey: owner,
          wrapId: wrap,
          outgoingId: null,
          requestBody: body,
          proofJson: proof,
          expiresAt: now + 500,
          ackWatchUntil: deadline,
        );
        await watch(now + 200);
        await dao.markDelivered(owner, wrap);
        await watch(now - 1);
        expect((await dao.find(owner, wrap))!.ackWatchUntil, now + 200);
        expect(await dao.discardUnacked(owner, wrap), isFalse);
        expect(await dao.markAcked(owner, wrap), isTrue);
      });

      test('is stored with the request and moved by a later watch', () async {
        await enqueue(outgoingId, owner);
        await dao.keep(
          ownerPubkey: owner,
          wrapId: wrap,
          outgoingId: outgoingId,
          requestBody: body,
          proofJson: proof,
          expiresAt: 1000,
          ackWatchUntil: 50,
        );
        expect((await dao.find(owner, wrap))!.ackWatchUntil, equals(50));

        await dao.keep(
          ownerPubkey: owner,
          wrapId: wrap,
          outgoingId: outgoingId,
          requestBody: body,
          proofJson: proof,
          expiresAt: 1000,
          ackWatchUntil: 90,
        );
        expect((await dao.find(owner, wrap))!.ackWatchUntil, equals(90));

        await keep();
        expect(
          (await dao.find(owner, wrap))!.ackWatchUntil,
          equals(90),
          reason: 'a keep without a watch leaves the deadline alone',
        );
      });
    });

    group('queued DM deletes', () {
      test('a retained cancelled parent drops its credentials and refuses '
          'credentials from a late publish', () async {
        await keep();
        expect(await dao.find(owner, wrap) != null, isTrue);
        expect(
          await database.outgoingDmsDao.markRecipientCancelled(outgoingId),
          isTrue,
        );
        expect(await dao.find(owner, wrap) == null, isTrue);

        await dao.keep(
          ownerPubkey: owner,
          wrapId: secondWrap,
          outgoingId: outgoingId,
          requestBody: body,
          proofJson: proof,
          expiresAt: 1000,
        );
        expect(await dao.find(owner, secondWrap) == null, isTrue);
      });

      test(
        'requires the queued parent to belong to the sending account',
        () async {
          await enqueue(outgoingId, otherOwner);
          await dao.keep(
            ownerPubkey: owner,
            wrapId: wrap,
            outgoingId: outgoingId,
            requestBody: body,
            proofJson: proof,
            expiresAt: 1000,
          );
          expect(await dao.find(owner, wrap) == null, isTrue);
        },
      );

      test('deleting a queued DM drops its undelivered request, whichever '
          'account owns it', () async {
        await keep(ownerPubkey: otherOwner);
        await database.outgoingDmsDao.deleteById('$outgoingId-$otherOwner');

        expect(await dao.find(otherOwner, wrap), isNull);
      });

      test('keeps a delivered request of a deleted queued DM', () async {
        await delivered();
        await database.outgoingDmsDao.deleteById(outgoingId);

        expect(await dao.find(owner, wrap), isNotNull);
      });

      test('deleting a conversation drops its queued requests', () async {
        await keep();
        await database.outgoingDmsDao.deleteForConversation(
          conversationId: 'conversation',
          ownerPubkey: owner,
        );
        expect(await dao.find(owner, wrap), isNull);
      });

      test("clearing an account's queued DMs drops its queued requests and "
          "leaves another account's", () async {
        await keep();
        await keep(ownerPubkey: otherOwner);
        expect(await dao.find(owner, wrap), isNotNull);

        await database.outgoingDmsDao.clearAllForUser(owner);

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(otherOwner, wrap), isNotNull);
      });
    });

    group('discardKept', () {
      test('deletes the undelivered requests of one queued DM', () async {
        await delivered(wrapId: secondWrap);
        await keep();

        expect(await dao.discardKept(outgoingId), equals(1));

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(owner, secondWrap), isNotNull);
      });
    });

    group('deleteExpired', () {
      test('deletes requests that expired by the given time', () async {
        await keep(expiresAt: 100);
        await keep(wrapId: secondWrap, outgoing: 'another', expiresAt: 300);

        expect(await dao.deleteExpired(200), equals(1));

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(owner, secondWrap), isNotNull);
      });
    });

    group('account cleanup', () {
      test('clearAllForUser deletes only that owner', () async {
        await keep();
        await keep(ownerPubkey: otherOwner);

        expect(await dao.clearAllForUser(owner), equals(1));

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(otherOwner, wrap), isNotNull);
      });

      test('deleteForOwnersNotIn keeps the listed owners', () async {
        await keep();
        await keep(ownerPubkey: otherOwner);

        expect(await dao.deleteForOwnersNotIn({owner}), equals(1));

        expect(await dao.find(owner, wrap), isNotNull);
        expect(await dao.find(otherOwner, wrap), isNull);
      });

      test('removing push tickets removes alert requests too', () async {
        await keep();
        await keep(ownerPubkey: otherOwner);

        await database.dmPushTicketsDao.clearAllForUser(owner);
        await database.dmPushTicketsDao.deleteForOwnersNotIn({owner});

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(otherOwner, wrap), isNull);
      });
    });

    group('startup cleanup', () {
      test('deletes expired requests', () async {
        await keep(expiresAt: 1);
        await keep(wrapId: secondWrap, outgoing: 'another', expiresAt: 1 << 40);

        await database.runStartupCleanup();

        expect(await dao.find(owner, wrap), isNull);
        expect(await dao.find(owner, secondWrap), isNotNull);
      });
    });
  });
}
