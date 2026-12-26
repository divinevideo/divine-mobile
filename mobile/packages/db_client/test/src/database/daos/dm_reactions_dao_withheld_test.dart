// ABOUTME: Unit tests for stopping own DM reactions queued to a pubkey the
// ABOUTME: sender has hidden from DMs (#8353, #8665): undelivered reactions
// ABOUTME: become terminal, removals and delivered rows stay as they are.

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DmReactionsDao dao;

  const owner =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
  const otherOwner =
      'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
  const peer =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const conversationId =
      'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
  const otherConversationId =
      'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

  Future<void> react(
    String id, {
    String ownerPubkey = owner,
    String conversation = conversationId,
  }) => dao.insertOwnReactionSuperseding(
    placeholderId: id,
    conversationId: conversation,
    targetMessageId: 'target-$id',
    targetMessageAuthor: peer,
    reactorPubkey: ownerPubkey,
    emoji: '🔥',
    createdAt: 1700000000,
    ownerPubkey: ownerPubkey,
    rumorEventJson: '{"id":"$id","kind":7}',
  );

  Future<DmReactionRow> row(String id, {String ownerPubkey = owner}) async =>
      (await dao.getById(id: id, ownerPubkey: ownerPubkey))!;

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.dmReactionsDao;
  });

  tearDown(() => database.close());

  group('DmReactionsDao.blockUndeliveredInConversations (#8353)', () {
    test('stops every own reaction not yet delivered in the named '
        'conversations', () async {
      await react('pending');
      await react('failed');
      await dao.markFailed(placeholderId: 'failed', ownerPubkey: owner);
      await react('unconfirmed');
      await dao.markUnconfirmed(id: 'unconfirmed', ownerPubkey: owner);

      final stopped = await dao.blockUndeliveredInConversations(
        ownerPubkey: owner,
        conversationIds: {conversationId},
      );

      expect(stopped, 3);
      for (final id in ['pending', 'failed', 'unconfirmed']) {
        expect((await row(id)).publishStatus, 'blocked', reason: id);
        expect((await row(id)).rumorEventJson, isNull, reason: id);
      }
      expect(await dao.getRetryableOwnReactions(ownerPubkey: owner), isEmpty);
    });

    test('lets a queued removal through and leaves delivered reactions, '
        'other conversations and other accounts alone', () async {
      await react('removal');
      await dao.markOwnDeletionPending(
        id: 'removal',
        ownerPubkey: owner,
        deletionRumorJson: '{"id":"kind5","kind":5}',
      );
      await react('delivered');
      await dao.swapPlaceholderId(
        placeholderId: 'delivered',
        realRumorId: 'delivered',
        ownerPubkey: owner,
      );
      await react('elsewhere', conversation: otherConversationId);
      await react('other-account', ownerPubkey: otherOwner);

      final stopped = await dao.blockUndeliveredInConversations(
        ownerPubkey: owner,
        conversationIds: {conversationId},
      );

      expect(stopped, 0);
      expect(
        (await dao.getRetryableOwnDeletions(ownerPubkey: owner)).map(
          (r) => r.id,
        ),
        ['removal'],
        reason: 'retractions are let through (#7047)',
      );
      expect((await row('delivered')).publishStatus, 'sent');
      expect((await row('elsewhere')).publishStatus, 'pending');
      expect(
        (await row('other-account', ownerPubkey: otherOwner)).publishStatus,
        'pending',
      );
    });

    test('no conversations stops nothing', () async {
      await react('pending');

      expect(
        await dao.blockUndeliveredInConversations(
          ownerPubkey: owner,
          conversationIds: const {},
        ),
        0,
      );
      expect((await row('pending')).publishStatus, 'pending');
    });

    test('markFailed and markPending do not overwrite a blocked row', () async {
      await react('stopped');
      await dao.blockUndeliveredInConversations(
        ownerPubkey: owner,
        conversationIds: {conversationId},
      );
      expect((await row('stopped')).publishStatus, 'blocked');

      await dao.markFailed(placeholderId: 'stopped', ownerPubkey: owner);
      expect((await row('stopped')).publishStatus, 'blocked');

      await dao.markPending(id: 'stopped', ownerPubkey: owner);
      expect((await row('stopped')).publishStatus, 'blocked');
    });
  });
}
