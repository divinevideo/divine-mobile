// ABOUTME: A queued or new 1:1 DM to a pubkey the sender hid from DMs is
// ABOUTME: withheld (#8353): nothing more goes to the recipient, the sender's
// ABOUTME: own copy still does, and the message stays in their history.

import 'dart:async';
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
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockMessageService extends Mock implements NIP17MessageService {}

class _FakeEvent extends Fake implements Event {}

const _owner =
    'a4f5c1b2d3e4f5061728394a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e8';
const _peer =
    'b1c2d3e4f5061728394a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e8f9a0';
const _member =
    'c2d3e4f5061728394a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e8f9a0b1';
const _privateKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';

const _createdAt = 1700000000;
const _rumorId =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _wrapId =
    '3333333333333333333333333333333333333333333333333333333333333333';
const _ownCopyId =
    '5555555555555555555555555555555555555555555555555555555555555555';

final String _directConversation = DmRepository.computeConversationId(
  [_owner, _peer]..sort(),
);

String _rumorJson(List<String> recipients) => jsonEncode({
  'id': _rumorId,
  'pubkey': _owner,
  'created_at': _createdAt,
  'kind': EventKind.privateDirectMessage,
  'tags': [
    for (final recipient in recipients) ['p', recipient],
  ],
  'content': 'queued before the block',
  'sig': '',
});

/// A 1:1 send to [_peer] as `sendMessage` queues it.
OutgoingDm _directSend({
  OutgoingWrapStatus recipientWrap = OutgoingWrapStatus.failed,
  OutgoingWrapStatus selfWrap = OutgoingWrapStatus.failed,
}) => OutgoingDm(
  id: _rumorId,
  conversationId: _directConversation,
  recipientPubkey: _peer,
  content: 'queued before the block',
  createdAt: _createdAt,
  rumorEventJson: _rumorJson([_peer]),
  recipientWrapStatus: recipientWrap,
  selfWrapStatus: selfWrap,
  queuedAt: DateTime.utc(2026, 10),
  ownerPubkey: _owner,
);

/// [_peer]'s row of a group send to [_peer] and [_member].
OutgoingDm _groupSend() {
  final recipients = [_peer, _member]..sort();
  return OutgoingDm(
    id: '$_rumorId:$_peer',
    conversationId: DmRepository.computeConversationId(
      [_owner, ...recipients]..sort(),
    ),
    recipientPubkey: _peer,
    content: 'queued before the block',
    createdAt: _createdAt,
    rumorEventJson: _rumorJson(recipients),
    recipientWrapStatus: OutgoingWrapStatus.failed,
    selfWrapStatus: OutgoingWrapStatus.failed,
    queuedAt: DateTime.utc(2026, 10),
    ownerPubkey: _owner,
  );
}

void main() {
  late AppDatabase db;
  late OutgoingDmsDao outgoingDao;
  late _MockMessageService messageService;
  late DmRepository repository;
  late Set<String> hidden;
  late _MockNostrClient nostrClient;
  void Function()? onInboxLookup;

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  /// Any publish that carries a wrap to [to], or to anyone when null.
  Future<NIP17SendResult> recipientPublish({String? to}) =>
      messageService.sendRumor(
        rumorEvent: any(named: 'rumorEvent'),
        recipientPubkey: to ?? any(named: 'recipientPubkey'),
        targetRelays: any(named: 'targetRelays'),
        selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
        awaitRecipientOk: any(named: 'awaitRecipientOk'),
        selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
        recipientWrapBuildTimeout: any(named: 'recipientWrapBuildTimeout'),
        selfWrapBuildTimeout: any(named: 'selfWrapBuildTimeout'),
        onSelfWrapDue: any(named: 'onSelfWrapDue'),
        recipientWrap: any(named: 'recipientWrap'),
        publishRefusal: any(named: 'publishRefusal'),
        sessionRefusal: any(named: 'sessionRefusal'),
        grantRefusal: any(named: 'grantRefusal'),
        canNotify: any(named: 'canNotify'),
        recipientNotify: any(named: 'recipientNotify'),
        recipientWrapNotifyRequest: any(named: 'recipientWrapNotifyRequest'),
        notifyRelayUrl: any(named: 'notifyRelayUrl'),
        onRecipientNotify: any(named: 'onRecipientNotify'),
        onRecipientAccepted: any(named: 'onRecipientAccepted'),
      );

  Future<NIP17SendResult> ownCopyPublish() => messageService.publishSelfWrap(
    sessionRefusal: any(named: 'sessionRefusal'),
    rumorEvent: any(named: 'rumorEvent'),
    targetRelays: any(named: 'targetRelays'),
  );

  Future<void> openHarness() async {
    db = AppDatabase.test(NativeDatabase.memory());
    outgoingDao = OutgoingDmsDao(db);
    hidden = <String>{};
    onInboxLookup = null;
    nostrClient = _MockNostrClient();
    messageService = _MockMessageService();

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
    ).thenAnswer((_) async {
      onInboxLookup?.call();
      return (events: const <Event>[], timedOut: false, noRelays: false);
    });
    when(
      () => nostrClient.publishEventAwaitOk(
        any(),
        targetRelays: any(named: 'targetRelays'),
        timeout: any(named: 'timeout'),
        diagnosticTag: any(named: 'diagnosticTag'),
      ),
    ).thenAnswer(
      (invocation) async => PublishOutcome(
        eventId: (invocation.positionalArguments.first as Event).id,
        acceptedBy: const ['wss://relay.example'],
        rejectedBy: const <String, String>{},
        noResponseFrom: const <String>[],
      ),
    );
    when(recipientPublish).thenAnswer(
      (invocation) async => NIP17SendResult.success(
        rumorEventId: (invocation.namedArguments[#rumorEvent] as Event).id,
        messageEventId: _wrapId,
        recipientPubkey: invocation.namedArguments[#recipientPubkey] as String,
      ),
    );
    when(ownCopyPublish).thenAnswer(
      (invocation) async => NIP17SendResult.success(
        rumorEventId: (invocation.namedArguments[#rumorEvent] as Event).id,
        messageEventId: _ownCopyId,
        recipientPubkey: _owner,
      ),
    );

    repository = DmRepository(
      nostrClient: nostrClient,
      messageService: messageService,
      directMessagesDao: DirectMessagesDao(db),
      conversationsDao: ConversationsDao(db),
      outgoingDmsDao: outgoingDao,
      userPubkey: _owner,
      signer: LocalNostrSigner(_privateKey),
      isDmRecipientHidden: (_, peer) => hidden.contains(peer),
    );
  }

  Future<void> closeHarness() => db.close();

  Future<OutgoingDm> rowOf([String id = _rumorId]) async =>
      (await outgoingDao.getById(id))!;

  group('recoverFullSend', () {
    setUp(openHarness);
    tearDown(closeHarness);

    // Control for every "sent nothing to the peer" assertion below.
    test('republishes to a recipient who is not hidden', () async {
      await outgoingDao.enqueue(_directSend());

      final result = await repository.recoverFullSend(rumorId: _rumorId);

      expect(result.success, isTrue);
      verify(() => recipientPublish(to: _peer)).called(1);
      expect(await outgoingDao.getById(_rumorId), isNull);
    });

    test('withholds a hidden recipient and sends only the own copy', () async {
      hidden.add(_peer);
      await outgoingDao.enqueue(_directSend());

      final result = await repository.recoverFullSend(rumorId: _rumorId);

      expect(result.success, isTrue);
      verifyNever(recipientPublish);
      verify(ownCopyPublish).called(1);
      final row = await rowOf();
      expect(row.recipientWrapStatus, OutgoingWrapStatus.withheld);
      expect(row.selfWrapStatus, OutgoingWrapStatus.sent);
      final messages = await db.select(db.directMessages).get();
      expect(messages.map((m) => m.id), [_rumorId]);
      expect(messages.single.senderPubkey, _owner);
      expect(await db.select(db.conversations).get(), hasLength(1));
    });

    test(
      'keeps a withheld row withheld once the recipient is unhidden',
      () async {
        await outgoingDao.enqueue(_directSend());
        expect(await outgoingDao.markRecipientWithheld(_rumorId), isTrue);

        final result = await repository.recoverFullSend(rumorId: _rumorId);

        expect(result.success, isTrue);
        verifyNever(recipientPublish);
        verify(ownCopyPublish).called(1);
        expect(
          (await rowOf()).recipientWrapStatus,
          OutgoingWrapStatus.withheld,
        );
      },
    );

    test(
      'sends nothing more once the own copy of a withheld row landed',
      () async {
        await outgoingDao.enqueue(
          _directSend(selfWrap: OutgoingWrapStatus.sent),
        );
        expect(await outgoingDao.markRecipientWithheld(_rumorId), isTrue);

        final result = await repository.recoverFullSend(rumorId: _rumorId);

        expect(result.success, isTrue);
        verifyNever(recipientPublish);
        verifyNever(ownCopyPublish);
      },
    );

    group('on a thread latched to NIP-04', () {
      Future<PublishOutcome> kind4Publish() => nostrClient.publishEventAwaitOk(
        any(that: isA<Event>().having((e) => e.kind, 'kind', 4)),
        targetRelays: any(named: 'targetRelays'),
        timeout: any(named: 'timeout'),
        diagnosticTag: any(named: 'diagnosticTag'),
      );

      setUp(
        () => db.conversationsDao.upsertConversation(
          id: _directConversation,
          participantPubkeys: jsonEncode([_owner, _peer]..sort()),
          isGroup: false,
          createdAt: _createdAt,
          ownerPubkey: _owner,
          dmProtocol: 'nip04',
        ),
      );

      test('sends the kind-4 twin to a recipient who is not hidden', () async {
        await outgoingDao.enqueue(_directSend());

        final result = await repository.recoverFullSend(rumorId: _rumorId);
        await pumpEventQueue();

        expect(result.success, isTrue);
        verify(kind4Publish).called(1);
      });

      test('sends no kind-4 twin to a hidden recipient', () async {
        hidden.add(_peer);
        await outgoingDao.enqueue(_directSend());

        final result = await repository.recoverFullSend(rumorId: _rumorId);
        await pumpEventQueue();

        expect(result.success, isTrue, reason: 'the own copy landed');
        verifyNever(kind4Publish);
      });
    });

    test('still sends a group row to a hidden member (#10150)', () async {
      hidden.add(_peer);
      final row = _groupSend();
      await outgoingDao.enqueue(row);

      final result = await repository.recoverFullSend(rumorId: row.id);

      expect(result.success, isTrue);
      verify(() => recipientPublish(to: _peer)).called(1);
    });

    test(
      'stops a retry whose recipient is hidden during the inbox lookup',
      () async {
        await outgoingDao.enqueue(_directSend());
        onInboxLookup = () => hidden.add(_peer);

        final result = await repository.recoverFullSend(rumorId: _rumorId);

        expect(result.success, isTrue, reason: 'the own copy landed');
        verifyNever(recipientPublish);
        verify(ownCopyPublish).called(1);
        final row = await rowOf();
        expect(row.recipientWrapStatus, OutgoingWrapStatus.withheld);
        expect(row.selfWrapStatus, OutgoingWrapStatus.sent);
      },
    );
  });

  group('sendMessage', () {
    setUp(() async {
      await openHarness();
      when(
        () => messageService.buildRumor(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          createdAt: any(named: 'createdAt'),
          additionalTags: any(named: 'additionalTags'),
        ),
      ).thenAnswer(
        (invocation) => Event.fromJson(
          jsonDecode(_rumorJson([_peer])) as Map<String, dynamic>,
        ),
      );
      when(() => messageService.canSendTo(any())).thenAnswer((_) async => true);
    });
    tearDown(closeHarness);

    test('sends to a recipient who is not hidden', () async {
      final result = await repository.sendMessage(
        recipientPubkey: _peer,
        content: 'queued before the block',
      );

      expect(result.success, isTrue);
      verify(() => recipientPublish(to: _peer)).called(1);
    });

    test(
      'stops a send whose recipient is hidden during the inbox lookup',
      () async {
        onInboxLookup = () => hidden.add(_peer);

        final result = await repository.sendMessage(
          recipientPubkey: _peer,
          content: 'queued before the block',
        );

        expect(result.success, isFalse);
        verifyNever(recipientPublish);
        expect(
          (await rowOf()).recipientWrapStatus,
          OutgoingWrapStatus.withheld,
        );
      },
    );

    test('refuses a hidden recipient when no queue is wired', () async {
      hidden.add(_peer);
      final unqueued = DmRepository(
        nostrClient: nostrClient,
        messageService: messageService,
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        userPubkey: _owner,
        signer: LocalNostrSigner(_privateKey),
        isDmRecipientHidden: (_, peer) => hidden.contains(peer),
      );

      final result = await unqueued.sendMessage(
        recipientPubkey: _peer,
        content: 'queued before the block',
      );

      expect(result.blocked, isTrue);
      verifyNever(recipientPublish);
    });

    test('queues a message to a hidden recipient withheld and sends them '
        'nothing', () async {
      hidden.add(_peer);

      final result = await repository.sendMessage(
        recipientPubkey: _peer,
        content: 'queued before the block',
      );

      expect(result.success, isFalse);
      verifyNever(recipientPublish);
      final row = await rowOf();
      expect(row.recipientWrapStatus, OutgoingWrapStatus.withheld);
      expect(
        row.selfWrapStatus,
        OutgoingWrapStatus.failed,
        reason: 'the own copy is left to the sweep',
      );
    });

    test('stops delivery via publishRefusal if the peer is hidden during '
        'wrap build', () async {
      when(recipientPublish).thenAnswer((invocation) async {
        hidden.add(_peer);
        final refusal =
            invocation.namedArguments[#publishRefusal]
                as FutureOr<NIP17SendResult?> Function()?;
        expect(refusal, isNotNull);
        final refused = await refusal!();
        expect(refused, isNotNull);
        return refused!;
      });

      final result = await repository.sendMessage(
        recipientPubkey: _peer,
        content: 'queued before the block',
      );

      expect(result.success, isFalse);
      final row = await rowOf();
      expect(row.recipientWrapStatus, OutgoingWrapStatus.withheld);
      expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
      expect(await db.select(db.directMessages).get(), isEmpty);
    });

    test('does not resurrect a queued send marked withheld and then unblocked '
        'during inbox lookup', () async {
      onInboxLookup = () {
        unawaited(outgoingDao.markRecipientWithheld(_rumorId));
      };

      final result = await repository.sendMessage(
        recipientPubkey: _peer,
        content: 'queued before the block',
      );

      expect(result.success, isFalse);
      verifyNever(recipientPublish);
      expect(
        (await rowOf()).recipientWrapStatus,
        OutgoingWrapStatus.withheld,
      );
    });
  });

  group('sendFileMessage', () {
    const metadata = DmFileMetadata(
      fileType: 'video/mp4',
      encryptionAlgorithm: 'aes-gcm',
      decryptionKey:
          'f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2f1e2',
      decryptionNonce: 'a1b2c3d4e5f60718293a4b5c',
      fileHash:
          '0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e0f1e',
    );

    Future<NIP17SendResult> filePublish() => messageService.sendPrivateMessage(
      recipientPubkey: any(named: 'recipientPubkey'),
      content: any(named: 'content'),
      eventKind: any(named: 'eventKind'),
      additionalTags: any(named: 'additionalTags'),
      createdAt: any(named: 'createdAt'),
      targetRelays: any(named: 'targetRelays'),
      selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
      awaitRecipientOk: any(named: 'awaitRecipientOk'),
      selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
      publishRefusal: any(named: 'publishRefusal'),
      sessionRefusal: any(named: 'sessionRefusal'),
      grantRefusal: any(named: 'grantRefusal'),
      canNotify: any(named: 'canNotify'),
      recipientNotify: any(named: 'recipientNotify'),
      notifyRelayUrl: any(named: 'notifyRelayUrl'),
      onRecipientNotify: any(named: 'onRecipientNotify'),
      onRecipientAccepted: any(named: 'onRecipientAccepted'),
    );

    setUp(() async {
      await openHarness();
      when(filePublish).thenAnswer(
        (_) async => NIP17SendResult.success(
          rumorEventId: _rumorId,
          messageEventId: _wrapId,
          recipientPubkey: _peer,
        ),
      );
    });
    tearDown(closeHarness);

    test('sends a file to a recipient who is not hidden', () async {
      final result = await repository.sendFileMessage(
        recipientPubkey: _peer,
        fileUrl: 'https://media.example.com/clip',
        fileMetadata: metadata,
      );

      expect(result.success, isTrue);
      verify(filePublish).called(1);
    });

    test('refuses a file to a hidden recipient and sends nothing', () async {
      hidden.add(_peer);

      final result = await repository.sendFileMessage(
        recipientPubkey: _peer,
        fileUrl: 'https://media.example.com/clip',
        fileMetadata: metadata,
      );

      expect(result.success, isFalse);
      expect(result.blocked, isTrue);
      verifyNever(filePublish);
    });
  });

  group('recoverSelfWrap', () {
    setUp(openHarness);
    tearDown(closeHarness);

    test(
      'keeps a withheld row as the record and the message in history',
      () async {
        await outgoingDao.enqueue(_directSend());
        await outgoingDao.markRecipientWithheld(_rumorId);

        final result = await repository.recoverSelfWrap(rumorId: _rumorId);

        expect(result.success, isTrue);
        verify(ownCopyPublish).called(1);
        final row = await rowOf();
        expect(row.recipientWrapStatus, OutgoingWrapStatus.withheld);
        expect(row.selfWrapStatus, OutgoingWrapStatus.sent);
        expect(row.selfWrapEventId, _ownCopyId);
        expect(
          (await db.select(db.directMessages).get()).map((m) => m.id),
          [_rumorId],
        );
      },
    );

    test('leaves the own copy owed when it fails to publish', () async {
      when(ownCopyPublish).thenAnswer(
        (_) async => const NIP17SendResult.failure('relay refused'),
      );
      await outgoingDao.enqueue(_directSend());
      await outgoingDao.markRecipientWithheld(_rumorId);

      final result = await repository.recoverSelfWrap(rumorId: _rumorId);

      expect(result.success, isFalse);
      final row = await rowOf();
      expect(row.recipientWrapStatus, OutgoingWrapStatus.withheld);
      expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
      expect(await db.select(db.directMessages).get(), isEmpty);
    });

    test(
      'drops the withheld record once a delete for everyone is confirmed',
      () async {
        await outgoingDao.enqueue(_directSend());
        await outgoingDao.markRecipientWithheld(_rumorId);
        expect(
          (await repository.recoverSelfWrap(rumorId: _rumorId)).success,
          isTrue,
        );

        when(
          () => messageService.buildDeletionRumor(
            targetEventId: _rumorId,
            targetKind: any(named: 'targetKind'),
          ),
        ).thenReturn(
          Event(
            _owner,
            5,
            [
              ['e', _rumorId],
              ['k', '14'],
            ],
            '',
            createdAt: 1700000100,
          ),
        );

        // Mirrors ConversationBloc._onMessageDeleted, which calls
        // cancelOutgoingBatch before deleteMessageForEveryone.
        expect(
          await repository.cancelOutgoingBatch(rumorId: _rumorId),
          0,
          reason:
              'settled withheld record stays for deleteMessageForEveryone '
              'so kind-5 deletion routes only to the sender',
        );
        await repository.deleteMessageForEveryone(_rumorId);
        await pumpEventQueue();

        expect(await outgoingDao.getById(_rumorId), isNull);
        verify(() => recipientPublish(to: _owner)).called(1);
        verifyNever(() => recipientPublish(to: _peer));
      },
    );

    test(
      'defers recovery without sending or withholding when DM hide state is '
      'not ready yet',
      () async {
        final pendingRepo = DmRepository(
          nostrClient: nostrClient,
          messageService: messageService,
          directMessagesDao: DirectMessagesDao(db),
          conversationsDao: ConversationsDao(db),
          outgoingDmsDao: outgoingDao,
          userPubkey: _owner,
          signer: LocalNostrSigner(_privateKey),
          isDmRecipientHidden: (_, _) => null,
        );
        await outgoingDao.enqueue(_directSend());

        final result = await pendingRepo.recoverFullSend(rumorId: _rumorId);

        expect(result.success, isFalse);
        expect(result.reachedNoRelay, isTrue);
        verifyNever(recipientPublish);
        final row = await rowOf();
        expect(row.recipientWrapStatus, OutgoingWrapStatus.failed);
        expect(row.retryCount, 0);
      },
    );
  });
}
