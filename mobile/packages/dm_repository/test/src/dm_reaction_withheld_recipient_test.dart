// ABOUTME: An own DM reaction queued to a 1:1 peer the sender hid from DMs is
// ABOUTME: never delivered (#8353, #8665), while a queued removal still goes
// ABOUTME: through and a group reaction still reaches every member (#10150).

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

class _MockMessageService extends Mock implements NIP17MessageService {}

class _FakeEvent extends Fake implements Event {}

const _owner =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _peer =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _member =
    '3333333333333333333333333333333333333333333333333333333333333333';
const _targetMessageId =
    '4444444444444444444444444444444444444444444444444444444444444444';

void main() {
  late AppDatabase db;
  late DmReactionsDao reactionsDao;
  late _MockMessageService messageService;
  late DmReactionsRepository reactions;
  late Set<String> hidden;
  late bool wireLands;

  setUpAll(() => registerFallbackValue(_FakeEvent()));

  Future<NIP17SendResult> wrapTo([String? to]) => messageService.sendRumor(
    rumorEvent: any(named: 'rumorEvent'),
    recipientPubkey: to ?? any(named: 'recipientPubkey'),
    targetRelays: any(named: 'targetRelays'),
    awaitRecipientOk: any(named: 'awaitRecipientOk'),
    onSelfWrapDue: any(named: 'onSelfWrapDue'),
    selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
    recipientWrapBuildTimeout: any(named: 'recipientWrapBuildTimeout'),
    selfWrapBuildTimeout: any(named: 'selfWrapBuildTimeout'),
    publishRefusal: any(named: 'publishRefusal'),
  );

  setUp(() {
    db = AppDatabase.test(NativeDatabase.memory());
    reactionsDao = DmReactionsDao(db);
    messageService = _MockMessageService();
    hidden = <String>{};
    wireLands = false;

    when(
      () => messageService.buildRumor(
        recipientPubkey: any(named: 'recipientPubkey'),
        content: any(named: 'content'),
        eventKind: any(named: 'eventKind'),
        additionalTags: any(named: 'additionalTags'),
        createdAt: any(named: 'createdAt'),
      ),
    ).thenAnswer(
      (invocation) => Event(
        _owner,
        invocation.namedArguments[#eventKind] as int,
        [
          ['p', invocation.namedArguments[#recipientPubkey] as String],
          ...invocation.namedArguments[#additionalTags] as List<List<String>>,
        ],
        invocation.namedArguments[#content] as String,
      ),
    );
    when(
      () => messageService.buildDeletionRumor(
        targetEventId: any(named: 'targetEventId'),
        targetKind: any(named: 'targetKind'),
      ),
    ).thenAnswer(
      (invocation) => Event(_owner, EventKind.eventDeletion, [
        ['e', invocation.namedArguments[#targetEventId] as String],
        ['k', '${invocation.namedArguments[#targetKind]}'],
      ], ''),
    );
    when(wrapTo).thenAnswer((invocation) async {
      if (!wireLands) return const NIP17SendResult.failure('offline');
      final rumor = invocation.namedArguments[#rumorEvent] as Event;
      return NIP17SendResult.success(
        rumorEventId: rumor.id,
        messageEventId: 'wrap-${rumor.id}',
        recipientPubkey: invocation.namedArguments[#recipientPubkey] as String,
      );
    });

    reactions =
        DmReactionsRepository(
          reactionsDao: reactionsDao,
          conversationsDao: ConversationsDao(db),
          directMessagesDao: DirectMessagesDao(db),
          isDmRecipientHidden: (_, peer) => hidden.contains(peer),
        )..setCredentials(
          userPubkey: _owner,
          messageService: messageService,
        );
  });

  tearDown(() => db.close());

  Future<String> seedConversation(List<String> others) async {
    final participants = [_owner, ...others]..sort();
    final conversationId = DmRepository.computeConversationId(participants);
    await ConversationsDao(db).upsertConversation(
      id: conversationId,
      participantPubkeys: jsonEncode(participants),
      isGroup: others.length > 1,
      createdAt: 1700000000,
      ownerPubkey: _owner,
    );
    return conversationId;
  }

  Future<String> reactWhileOffline(String conversationId) async {
    final result = await reactions.publish(
      conversationId: conversationId,
      targetMessageId: _targetMessageId,
      targetMessageAuthor: _peer,
      emoji: '🔥',
    );
    expect(result.success, isFalse);
    clearInteractions(messageService);
    return result.rumorId;
  }

  Future<String?> statusOf(String rumorId) async => (await reactionsDao.getById(
    id: rumorId,
    ownerPubkey: _owner,
  ))?.publishStatus;

  group('retry', () {
    test('delivers a queued reaction to a peer who is not hidden', () async {
      final id = await reactWhileOffline(await seedConversation([_peer]));
      wireLands = true;

      final result = await reactions.retry(
        rumorId: id,
        targetMessageAuthor: _peer,
      );

      expect(result.success, isTrue);
      verify(() => wrapTo(_peer)).called(1);
    });

    test('stops a queued reaction to a hidden 1:1 peer for good', () async {
      final id = await reactWhileOffline(await seedConversation([_peer]));
      hidden.add(_peer);
      wireLands = true;

      final result = await reactions.retry(
        rumorId: id,
        targetMessageAuthor: _peer,
      );

      expect(result.success, isFalse);
      verifyNever(wrapTo);
      expect(await statusOf(id), 'blocked');
      expect(await reactions.retryableReactions(), isEmpty);
    });

    test(
      'stops a queued reaction if the peer is hidden during inbox lookup',
      () async {
        final id = await reactWhileOffline(await seedConversation([_peer]));
        wireLands = true;
        reactions.setDmInboxRelayResolver((_) async {
          hidden.add(_peer);
          return (relays: null, state: DmInboxResolution.absent);
        });

        final result = await reactions.retry(
          rumorId: id,
          targetMessageAuthor: _peer,
        );

        expect(result.success, isFalse);
        verifyNever(wrapTo);
        expect(await statusOf(id), 'blocked');
      },
    );

    test(
      'stops a queued reaction via publishRefusal if hidden during wrap build',
      () async {
        final id = await reactWhileOffline(await seedConversation([_peer]));
        wireLands = true;
        when(wrapTo).thenAnswer((invocation) async {
          hidden.add(_peer);
          final refusal =
              invocation.namedArguments[#publishRefusal]
                  as FutureOr<NIP17SendResult?> Function()?;
          expect(refusal, isNotNull);
          final refused = await refusal!();
          expect(refused, isNotNull);
          return refused!;
        });

        final result = await reactions.retry(
          rumorId: id,
          targetMessageAuthor: _peer,
        );

        expect(result.success, isFalse);
        expect(await statusOf(id), 'blocked');
      },
    );

    test(
      'defers retry without sending or blocking when DM hide state is not '
      'ready yet',
      () async {
        final id = await reactWhileOffline(await seedConversation([_peer]));
        wireLands = true;
        final pendingReactions =
            DmReactionsRepository(
              reactionsDao: reactionsDao,
              conversationsDao: ConversationsDao(db),
              directMessagesDao: DirectMessagesDao(db),
              isDmRecipientHidden: (_, _) => null,
            )..setCredentials(
              userPubkey: _owner,
              messageService: messageService,
            );

        final result = await pendingReactions.retry(
          rumorId: id,
          targetMessageAuthor: _peer,
        );

        expect(result.success, isFalse);
        expect(result.reachedNoRelay, isTrue);
        verifyNever(wrapTo);
        expect(await statusOf(id), 'failed');
      },
    );

    test(
      'still delivers a group reaction to a hidden member (#10150)',
      () async {
        final id = await reactWhileOffline(
          await seedConversation([_peer, _member]),
        );
        hidden.add(_peer);
        wireLands = true;

        await reactions.retry(rumorId: id, targetMessageAuthor: _peer);

        verify(() => wrapTo(_peer)).called(1);
      },
    );
  });

  group('publish', () {
    test(
      'stops a new reaction to a hidden 1:1 peer before it is sent',
      () async {
        final conversationId = await seedConversation([_peer]);
        hidden.add(_peer);
        wireLands = true;

        final result = await reactions.publish(
          conversationId: conversationId,
          targetMessageId: _targetMessageId,
          targetMessageAuthor: _peer,
          emoji: '🔥',
        );

        expect(result.success, isFalse);
        verifyNever(wrapTo);
        expect(await statusOf(result.rumorId), 'blocked');
      },
    );
  });

  group('retryDeletion', () {
    test('still removes a reaction from a hidden peer (#7047)', () async {
      final conversationId = await seedConversation([_peer]);
      wireLands = true;
      final reaction = await reactions.publish(
        conversationId: conversationId,
        targetMessageId: _targetMessageId,
        targetMessageAuthor: _peer,
        emoji: '🔥',
      );
      expect(reaction.success, isTrue);
      wireLands = false;
      await reactions.removeOwn(
        rumorId: reaction.rumorId,
        targetMessageAuthor: _peer,
      );
      await pumpEventQueue();
      hidden.add(_peer);
      wireLands = true;
      clearInteractions(messageService);

      final outcome = await reactions.retryDeletion(
        rumorId: reaction.rumorId,
        targetMessageAuthor: _peer,
      );

      expect(outcome, DmReactionDeletionOutcome.sent);
      verify(() => wrapTo(_peer)).called(1);
    });
  });
}
