// ABOUTME: Exercises hidden ticket handoff recovery from the encrypted queue
// ABOUTME: when SQLite temporarily refuses the ticket insert.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

void main() {
  group('retryPendingDecryptions', () {
    test('keeps a hidden handoff pending until its ticket is stored', () async {
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final ownerSecret = generatePrivateKey();
      final owner = getPublicKey(ownerSecret);
      final peerSecret = generatePrivateKey();
      final peer = getPublicKey(peerSecret);
      final endpoint = Uri.parse('https://push.example.com/notify');
      final ticket = '7' * 64;
      final tickets = DmPushTickets(
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => const {},
        mayIssue: (_) async => true,
        notifyUrl: endpoint,
      );
      final pending = db.pendingGiftWrapsDao;
      final ledger = db.processedGiftWrapsDao;
      final repo = DmRepository(
        nostrClient: _MockNostrClient(),
        directMessagesDao: db.directMessagesDao,
        conversationsDao: db.conversationsDao,
        pendingGiftWrapsDao: pending,
        processedGiftWrapsDao: ledger,
        removedConversationsDao: db.removedConversationsDao,
        userPubkey: owner,
        signer: LocalNostrSigner(ownerSecret),
        pushTickets: tickets,
      );
      addTearDown(repo.stopListening);
      final sender = Nostr(
        LocalNostrSigner(peerSecret),
        [],
        (_) => throw UnsupportedError('offline test'),
      );
      await sender.refreshPublicKey();
      final rumor = Event(peer, EventKind.appSpecificData, [
        ['d', DmPushTickets.handoffDTag],
        ['p', owner],
        ['dm_push_ticket', ticket, endpoint.toString()],
      ], '');
      final wrap = (await GiftWrapUtil.getGiftWrapEvent(sender, rumor, owner))!;
      final rawJson = jsonEncode(wrap.toJson());
      await pending.recordFailedDecrypt(
        ownerPubkey: owner,
        giftWrapId: wrap.id,
        rawJson: rawJson,
        createdAt: wrap.createdAt,
      );
      await db.customStatement('''
        CREATE TEMP TRIGGER refuse_ticket BEFORE INSERT ON dm_push_tickets
        BEGIN SELECT RAISE(ABORT, 'private database detail'); END
      ''');
      await LogCaptureService().clearAllLogs();

      await repo.retryPendingDecryptions();

      expect(
        await ledger.hasGiftWrapForOwner(
          giftWrapId: wrap.id,
          ownerPubkey: owner,
        ),
        isFalse,
      );
      expect(await tickets.receivedForNotify(owner, peer, endpoint), isNull);
      final retry = (await db.select(db.pendingGiftWraps).get()).single;
      expect(retry.attempts, 2);
      expect(retry.rawJson == rawJson, isTrue);
      final logs = (await LogCaptureService().getAllLogsAsText()).join('\n');
      expect(
        logs,
        contains(
          'Could not store the DM push ticket of rumor ${rumor.id}: '
          'SqliteException',
        ),
      );
      expect(logs.contains('private database detail'), isFalse);
      expect(logs.contains(ticket), isFalse);

      await db.customStatement('DROP TRIGGER refuse_ticket');
      await repo.retryPendingDecryptions();
      await repo.retryPendingDecryptions();

      expect(await pending.countForOwner(owner), 0);
      expect(
        await tickets.receivedForNotify(owner, peer, endpoint) == ticket,
        isTrue,
      );
      expect(await db.select(db.dmPushTicketEntries).get(), hasLength(1));
      expect(
        await ledger.hasGiftWrapForOwner(
          giftWrapId: wrap.id,
          ownerPubkey: owner,
        ),
        isTrue,
      );
      expect(await ledger.count(), 1);
      expect(await db.select(db.directMessages).get(), isEmpty);
      expect(await db.select(db.conversations).get(), isEmpty);
    });
  });
}
