// ABOUTME: Unit tests for withholding queued 1:1 deliveries from a pubkey the
// ABOUTME: sender has hidden from DMs (#8353): the recipient wrap stops for
// ABOUTME: good while the sender's own copy stays retryable.

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late OutgoingDmsDao dao;

  const ownerA =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
  const ownerB =
      'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
  const recipient =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const conversationId =
      'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
  const otherConversationId =
      'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

  OutgoingDm makeDm({
    required String id,
    String owner = ownerA,
    String conversation = conversationId,
    OutgoingWrapStatus recipientStatus = OutgoingWrapStatus.failed,
    OutgoingWrapStatus selfStatus = OutgoingWrapStatus.failed,
    int retryCount = 0,
    String? unconfirmedRecipientWrapJson,
    bool isVideoShare = false,
  }) => OutgoingDm(
    id: id,
    conversationId: conversation,
    recipientPubkey: recipient,
    content: 'hello',
    createdAt: 1700000000,
    rumorEventJson: '{"id":"$id","kind":14,"content":"hello"}',
    recipientWrapStatus: recipientStatus,
    selfWrapStatus: selfStatus,
    retryCount: retryCount,
    queuedAt: DateTime.utc(2026, 5),
    ownerPubkey: owner,
    unconfirmedRecipientWrapJson: unconfirmedRecipientWrapJson,
    isVideoShare: isVideoShare,
  );

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.outgoingDmsDao;
  });

  tearDown(() => database.close());

  group('OutgoingDmsDao withholding a hidden recipient (#8353)', () {
    group('markRecipientWithheld', () {
      test('stops a failed recipient wrap and leaves the own copy retryable '
          'with a fresh budget', () async {
        await dao.enqueue(
          makeDm(
            id: 'aaaa',
            retryCount: 3,
            unconfirmedRecipientWrapJson: '{"id":"kept-wrap"}',
          ),
        );

        expect(await dao.markRecipientWithheld('aaaa'), isTrue);

        final row = await dao.getById('aaaa');
        expect(row!.recipientWrapStatus, OutgoingWrapStatus.withheld);
        expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
        expect(row.retryCount, 0);
        expect(
          row.unconfirmedRecipientWrapJson,
          isNull,
          reason: 'a kept recipient wrap must never be resent',
        );
        expect(row.isFullyDelivered, isFalse);
        expect(
          (await dao.getRetryableForOwner(
            ownerPubkey: ownerA,
            maxRetries: 5,
          )).map((r) => r.id),
          ['aaaa'],
          reason: 'the own copy is still owed',
        );
      });

      test(
        'hands a never-attempted own copy to the failed-wrap sweep',
        () async {
          await dao.enqueue(
            makeDm(
              id: 'aaaa',
              recipientStatus: OutgoingWrapStatus.pending,
              selfStatus: OutgoingWrapStatus.pending,
            ),
          );
          expect(await dao.getStillPendingForOwner(ownerA), hasLength(1));

          expect(await dao.markRecipientWithheld('aaaa'), isTrue);

          final row = await dao.getById('aaaa');
          expect(row!.recipientWrapStatus, OutgoingWrapStatus.withheld);
          expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
          expect(await dao.getStillPendingForOwner(ownerA), isEmpty);
          expect(
            await dao.getRetryableForOwner(ownerPubkey: ownerA, maxRetries: 5),
            hasLength(1),
          );
        },
      );

      test('keeps an own copy that already landed', () async {
        await dao.enqueue(
          makeDm(id: 'aaaa', selfStatus: OutgoingWrapStatus.sent),
        );

        expect(await dao.markRecipientWithheld('aaaa'), isTrue);

        final row = await dao.getById('aaaa');
        expect(row!.recipientWrapStatus, OutgoingWrapStatus.withheld);
        expect(row.selfWrapStatus, OutgoingWrapStatus.sent);
        expect(
          await dao.getRetryableForOwner(ownerPubkey: ownerA, maxRetries: 5),
          isEmpty,
        );
      });

      for (final status in [
        OutgoingWrapStatus.sent,
        OutgoingWrapStatus.blocked,
        OutgoingWrapStatus.cancelled,
      ]) {
        test('leaves a ${status.name} recipient wrap as it is', () async {
          await dao.enqueue(
            makeDm(id: 'aaaa', recipientStatus: status, selfStatus: status),
          );

          expect(await dao.markRecipientWithheld('aaaa'), isFalse);
          expect((await dao.getById('aaaa'))!.recipientWrapStatus, status);
        });
      }

      test('drops the alert request kept for the recipient wrap', () async {
        await dao.enqueue(makeDm(id: 'aaaa'));
        await database.dmNotifyRequestsDao.keep(
          ownerPubkey: ownerA,
          wrapId: 'wrap-1',
          outgoingId: 'aaaa',
          requestBody: '{}',
          proofJson: '{}',
          expiresAt: 1900000000,
        );
        expect(await database.dmNotifyRequestsDao.discardKept('aaaa'), 1);
        await database.dmNotifyRequestsDao.keep(
          ownerPubkey: ownerA,
          wrapId: 'wrap-1',
          outgoingId: 'aaaa',
          requestBody: '{}',
          proofJson: '{}',
          expiresAt: 1900000000,
        );

        await dao.markRecipientWithheld('aaaa');

        expect(await database.dmNotifyRequestsDao.discardKept('aaaa'), 0);
      });
    });

    group('writes to a withheld row', () {
      setUp(() async {
        await dao.enqueue(makeDm(id: 'aaaa'));
        expect(await dao.markRecipientWithheld('aaaa'), isTrue);
      });

      for (final status in [
        OutgoingWrapStatus.failed,
        OutgoingWrapStatus.pending,
      ]) {
        test(
          'a late ${status.name} recipient write does not reopen it',
          () async {
            expect(
              await dao.markRecipientWrapStatus(id: 'aaaa', status: status),
              isFalse,
            );
            expect(
              (await dao.getById('aaaa'))!.recipientWrapStatus,
              OutgoingWrapStatus.withheld,
            );
          },
        );
      }

      test(
        'a delivery that landed before the block is still recorded',
        () async {
          expect(
            await dao.markRecipientWrapStatus(
              id: 'aaaa',
              status: OutgoingWrapStatus.sent,
              eventId: 'wrap-1',
            ),
            isTrue,
          );
          expect(
            (await dao.getById('aaaa'))!.recipientWrapStatus,
            OutgoingWrapStatus.sent,
          );
        },
      );

      test('a policy refusal does not stop the own copy', () async {
        expect(
          await dao.markRecipientBlocked(id: 'aaaa', lastError: 'refused'),
          isFalse,
        );
        expect(
          (await dao.getById('aaaa'))!.selfWrapStatus,
          OutgoingWrapStatus.failed,
        );
      });

      test('the own copy can still be recorded', () async {
        expect(
          await dao.markSelfWrapStatus(
            id: 'aaaa',
            status: OutgoingWrapStatus.sent,
          ),
          isTrue,
        );
        expect(
          (await dao.getById('aaaa'))!.selfWrapStatus,
          OutgoingWrapStatus.sent,
        );
      });

      test('it no longer owns a delivery an alert could ride on', () async {
        expect(
          await dao.hasLiveParent(id: 'aaaa', ownerPubkey: ownerA),
          isFalse,
        );
      });
    });

    group('withholdUndeliveredInConversations', () {
      test("withholds only this owner's undelivered rows in the named "
          'conversations', () async {
        await dao.enqueueAll([
          makeDm(id: 'failed'),
          makeDm(
            id: 'pending',
            recipientStatus: OutgoingWrapStatus.pending,
            selfStatus: OutgoingWrapStatus.pending,
          ),
          makeDm(id: 'elsewhere', conversation: otherConversationId),
          makeDm(id: 'delivered', recipientStatus: OutgoingWrapStatus.sent),
          makeDm(
            id: 'stopped',
            recipientStatus: OutgoingWrapStatus.cancelled,
            selfStatus: OutgoingWrapStatus.cancelled,
          ),
          makeDm(id: 'video-share', isVideoShare: true),
        ], isCurrent: () => true);
        await dao.enqueue(makeDm(id: 'other-owner', owner: ownerB));

        final withheld = await dao.withholdUndeliveredInConversations(
          ownerPubkey: ownerA,
          conversationIds: {conversationId},
        );

        expect(withheld, 2);
        Future<OutgoingWrapStatus> statusOf(String id) async =>
            (await dao.getById(id))!.recipientWrapStatus;
        expect(await statusOf('failed'), OutgoingWrapStatus.withheld);
        expect(await statusOf('pending'), OutgoingWrapStatus.withheld);
        expect(await statusOf('elsewhere'), OutgoingWrapStatus.failed);
        expect(await statusOf('delivered'), OutgoingWrapStatus.sent);
        expect(await statusOf('stopped'), OutgoingWrapStatus.cancelled);
        expect(await statusOf('video-share'), OutgoingWrapStatus.failed);
        expect(await statusOf('other-owner'), OutgoingWrapStatus.failed);
      });

      test('no conversations withholds nothing', () async {
        await dao.enqueue(makeDm(id: 'failed'));

        expect(
          await dao.withholdUndeliveredInConversations(
            ownerPubkey: ownerA,
            conversationIds: const {},
          ),
          0,
        );
        expect(
          (await dao.getById('failed'))!.recipientWrapStatus,
          OutgoingWrapStatus.failed,
        );
      });
    });
  });
}
