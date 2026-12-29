// ABOUTME: Regression coverage for #8427. An old startup pass left a group's
// ABOUTME: messages in the one-to-one with one of its members, and a delete for
// ABOUTME: everyone there must still reach everyone the message was sent to.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

class _MockMessageService extends Mock implements NIP17MessageService {}

class _MockSigner extends Mock implements NostrSigner {}

class _FakeEvent extends Fake implements Event {}

final String _owner = 'a' * 64;
final String _alice = 'd' * 64;
final String _bob = 'e' * 64;

final String _messageId = '1' * 64;

const String _deletionPending = 'deletion_pending';
const String _deletionSent = 'deletion_sent';

void main() {
  group('delete for everyone in a thread a group was folded into', () {
    late AppDatabase db;
    late DirectMessagesDao messagesDao;
    late ConversationsDao conversationsDao;
    late _MockNostrClient nostrClient;
    late _MockMessageService messageService;
    late DmRepository repository;

    /// Who each deletion wrap was addressed to, in order.
    late List<String> wrapsSentTo;

    /// Members no relay confirms a wrap for. Tests change it.
    late Set<String> unconfirmed;

    setUpAll(() {
      registerFallbackValue(_FakeEvent());
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      messagesDao = DirectMessagesDao(db);
      conversationsDao = ConversationsDao(db);
      nostrClient = _MockNostrClient();
      messageService = _MockMessageService();
      wrapsSentTo = [];
      unconfirmed = {};

      when(() => nostrClient.connectedRelayCount).thenReturn(0);
      when(() => nostrClient.configuredRelayCount).thenReturn(0);
      // Nobody advertises an inbox, so a wrap the pool confirms is delivery.
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          useCache: any(named: 'useCache'),
          tempRelays: any(named: 'tempRelays'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          acceptRelayClosedWhenOthersAnswered: any(
            named: 'acceptRelayClosedWhenOthersAnswered',
          ),
          timeout: any(named: 'timeout'),
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).thenAnswer(
        (_) async =>
            (events: const <Event>[], timedOut: false, noRelays: false),
      );
      when(
        () => messageService.buildDeletionRumor(
          targetEventId: any(named: 'targetEventId'),
          targetKind: any(named: 'targetKind'),
        ),
      ).thenAnswer(
        (invocation) => Event(
          _owner,
          EventKind.eventDeletion,
          [
            ['e', invocation.namedArguments[#targetEventId] as String],
            ['k', '${invocation.namedArguments[#targetKind]}'],
          ],
          '',
        ),
      );
      when(
        () => messageService.sendRumor(
          rumorEvent: any(named: 'rumorEvent'),
          recipientPubkey: any(named: 'recipientPubkey'),
          targetRelays: any(named: 'targetRelays'),
          selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
          awaitRecipientOk: any(named: 'awaitRecipientOk'),
          onSelfWrapDue: any(named: 'onSelfWrapDue'),
        ),
      ).thenAnswer((invocation) async {
        final recipient = invocation.namedArguments[#recipientPubkey] as String;
        wrapsSentTo.add(recipient);
        if (unconfirmed.contains(recipient)) {
          return const NIP17SendResult.failure('no relay confirmed the wrap');
        }
        return NIP17SendResult.success(
          rumorEventId: (invocation.namedArguments[#rumorEvent] as Event).id,
          messageEventId: 'f' * 64,
          recipientPubkey: recipient,
        );
      });
      when(
        () => messageService.publishSelfWrap(
          rumorEvent: any(named: 'rumorEvent'),
          targetRelays: any(named: 'targetRelays'),
          prebuiltSelfWrap: any(named: 'prebuiltSelfWrap'),
        ),
      ).thenAnswer(
        (invocation) async => NIP17SendResult.success(
          rumorEventId: (invocation.namedArguments[#rumorEvent] as Event).id,
          messageEventId: 'c' * 64,
          recipientPubkey: _owner,
        ),
      );

      repository =
          DmRepository(
            nostrClient: nostrClient,
            directMessagesDao: messagesDao,
            conversationsDao: conversationsDao,
          )..setCredentials(
            userPubkey: _owner,
            signer: _MockSigner(),
            messageService: messageService,
          );
    });

    tearDown(() async {
      await repository.stopListening();
      await db.close();
    });

    /// Stores the user's own message, carrying [tags], in the one-to-one with
    /// [peer], Alice by default, and lets the group recovery pass look at it.
    Future<void> seedInOneToOne(
      List<List<String>>? tags, {
      String? peer,
    }) async {
      final participants = [_owner, peer ?? _alice];
      final conversationId = DmRepository.computeConversationId(participants);
      await conversationsDao.upsertConversation(
        id: conversationId,
        participantPubkeys: jsonEncode(participants),
        isGroup: false,
        createdAt: 1700000000,
        ownerPubkey: _owner,
      );
      await messagesDao.insertMessage(
        id: _messageId,
        conversationId: conversationId,
        senderPubkey: _owner,
        content: 'sent by me',
        createdAt: 1700000001,
        giftWrapId: 'b' * 64,
        ownerPubkey: _owner,
        tagsJson: tags == null ? null : jsonEncode(tags),
      );
      // Awaits the maintenance the recovery pass runs in.
      await repository.getConversations();
      expect(
        (await messagesDao.getMessageById(
          _messageId,
          ownerPubkey: _owner,
        ))!.conversationId,
        conversationId,
        reason: 'a message only its sender attests is left where it is',
      );
    }

    /// Deletes the message and waits out the delivery attempt, which the
    /// delete starts without awaiting.
    Future<void> deleteForEveryone() async {
      await repository.deleteMessageForEveryone(_messageId);
      await pumpEventQueue();
    }

    Future<String?> retractionStatus() async =>
        (await messagesDao.getMessageById(
          _messageId,
          ownerPubkey: _owner,
        ))!.deletionPublishStatus;

    test('reaches every member the message was sent to', () async {
      await seedInOneToOne([
        ['p', _alice],
        ['p', _bob],
      ]);

      await deleteForEveryone();

      expect(wrapsSentTo, unorderedEquals([_alice, _bob]));
      expect(await retractionStatus(), _deletionSent);
    });

    test('is not reported sent while a member has not confirmed it', () async {
      unconfirmed = {_bob};
      await seedInOneToOne([
        ['p', _alice],
        ['p', _bob],
      ]);

      await deleteForEveryone();

      expect(await retractionStatus(), _deletionPending);

      // The retry owes Bob alone, and settles once he confirms.
      wrapsSentTo.clear();
      unconfirmed = {};
      final outcome = await repository.retryMessageDeletion(
        rumorId: _messageId,
      );

      expect(outcome, DmMessageDeletionOutcome.sent);
      expect(wrapsSentTo, [_bob]);
      expect(await retractionStatus(), _deletionSent);
    });

    test('sends one wrap to a member written in another case', () async {
      await seedInOneToOne([
        ['p', _alice.toUpperCase()],
        ['p', _bob.toUpperCase()],
        ['p', _owner.toUpperCase()],
      ]);

      await deleteForEveryone();

      expect(wrapsSentTo, unorderedEquals([_alice, _bob]));
    });

    test('reaches everyone when the thread writes its member in another '
        'case', () async {
      await seedInOneToOne([
        ['p', _alice],
        ['p', _bob],
      ], peer: _alice.toUpperCase());

      await deleteForEveryone();

      expect(wrapsSentTo, unorderedEquals([_alice.toUpperCase(), _bob]));
    });

    test('skips a tag that names no public key', () async {
      await seedInOneToOne([
        ['p', _alice],
        ['p', _bob],
        ['p', 'not a public key'],
      ]);

      await deleteForEveryone();

      expect(wrapsSentTo, unorderedEquals([_alice, _bob]));
      expect(await retractionStatus(), _deletionSent);
    });

    group('stays in the one-to-one', () {
      test('for a message stored without tags', () async {
        await seedInOneToOne(null);

        await deleteForEveryone();

        expect(wrapsSentTo, [_alice]);
        expect(await retractionStatus(), _deletionSent);
      });

      // Tags that leave Alice out are not the room the message was sent to,
      // so whoever they name never got it and must not learn it existed.
      test('for a tag naming someone the message was not sent to', () async {
        await seedInOneToOne([
          ['p', _bob],
        ]);

        await deleteForEveryone();

        expect(wrapsSentTo, [_alice]);
        expect(await retractionStatus(), _deletionSent);
      });
    });
  });
}
