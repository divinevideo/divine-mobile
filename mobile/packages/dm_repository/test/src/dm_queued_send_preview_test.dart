// ABOUTME: An inbox row shows a sent message from the moment it is queued,
// ABOUTME: not once relays accept it, and only while the send is pending.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

// Real curve keys: the real message service encrypts the wraps it publishes.
const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';
const _peerKey =
    '6a1f2e3d4c5b6a7980f1e2d3c4b5a69788f9e0d1c2b3a4958677f8e9d0c1b2a3';
const _secondPeerKey =
    '7b2e3f4a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e8f9a0b1c2d3e4f5a6';

const _poolRelay = 'wss://relay.divine.video';

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('conversation previews of queued sends', () {
    final owner = getPublicKey(_ownerKey);
    final peer = getPublicKey(_peerKey);
    final conversationId = DmRepository.computeConversationId([owner, peer]);

    late AppDatabase db;
    late OutgoingDmsDao queue;
    late _MockNostrClient nostrClient;
    late Completer<void> discovery;
    late List<Event> published;
    late DmRepository repository;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      queue = db.outgoingDmsDao;
      nostrClient = _MockNostrClient();
      discovery = Completer<void>();
      published = [];

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [_poolRelay]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
      // The recipient's inbox lookup waits for [discovery]: until then the
      // send is queued and nothing has reached a relay.
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          relayTypes: any(named: 'relayTypes'),
          sendAfterAuth: any(named: 'sendAfterAuth'),
          useCache: any(named: 'useCache'),
          useQueryPool: any(named: 'useQueryPool'),
          timeout: any(named: 'timeout'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          acceptRelayClosedWhenOthersAnswered: any(
            named: 'acceptRelayClosedWhenOthersAnswered',
          ),
          silentRelayTimeout: any(named: 'silentRelayTimeout'),
        ),
      ).thenAnswer((_) async {
        await discovery.future;
        return (events: const <Event>[], timedOut: false, noRelays: false);
      });
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const [_poolRelay],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });
      when(
        () => nostrClient.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishSuccess(event: event);
      });

      final signer = LocalNostrSigner(_ownerKey);
      repository = DmRepository(
        nostrClient: nostrClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: owner,
          nostrService: nostrClient,
        ),
        directMessagesDao: db.directMessagesDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: queue,
        userPubkey: owner,
        signer: signer,
      );
    });

    tearDown(() async {
      if (!discovery.isCompleted) discovery.complete();
      await repository.stopListening();
      await db.close();
    });

    /// Stores [content] as the newest message of the conversation, written by
    /// [sender] at [sentAt] and shown in the preview from [shownAt].
    Future<void> store(
      String content, {
      required String sender,
      required int sentAt,
      int? shownAt,
      bool userHasSent = true,
    }) async {
      final id = 'stored-$sentAt';
      await db.directMessagesDao.insertMessage(
        id: id,
        conversationId: conversationId,
        senderPubkey: sender,
        content: content,
        createdAt: sentAt,
        giftWrapId: 'wrap-$sentAt',
        ownerPubkey: owner,
      );
      await db.conversationsDao.upsertConversation(
        id: conversationId,
        participantPubkeys: jsonEncode([owner, peer]..sort()),
        isGroup: false,
        createdAt: 1700000000,
        lastMessageId: id,
        lastMessageContent: content,
        lastMessageTimestamp: shownAt ?? sentAt,
        lastMessageSenderPubkey: sender,
        currentUserHasSent: userHasSent,
        ownerPubkey: owner,
        isNewMessage: true,
      );
    }

    /// Queues [content] the way a send does before any relay answers.
    Future<OutgoingDm> queueSend(
      String content, {
      required int createdAt,
      List<List<String>> tags = const [],
      String? id,
      DateTime? queuedAt,
    }) async {
      final send = OutgoingDm(
        id: id ?? 'queued-$createdAt',
        conversationId: conversationId,
        recipientPubkey: peer,
        content: content,
        createdAt: createdAt,
        rumorEventJson: jsonEncode({
          'pubkey': owner,
          'created_at': createdAt,
          'kind': 14,
          'tags': tags,
          'content': content,
        }),
        recipientWrapStatus: OutgoingWrapStatus.pending,
        selfWrapStatus: OutgoingWrapStatus.pending,
        queuedAt: queuedAt ?? DateTime.now(),
        ownerPubkey: owner,
      );
      await queue.enqueue(send);
      return send;
    }

    Future<DmConversation> inboxRow() async =>
        (await repository.watchAcceptedConversations().first).single;

    test(
      'previews a sent message once it is queued, before relays accept it',
      () async {
        await store('see you at 8', sender: peer, sentAt: 1700000000);

        final queued = await repository.sendMessage(
          recipientPubkey: peer,
          content: 'on my way',
          backgroundDelivery: true,
        );

        final row = await inboxRow();
        expect(published, isEmpty, reason: 'no relay has the send yet');
        expect(row.lastMessageContent, equals('on my way'));
        expect(row.lastMessageSenderPubkey, equals(owner));
        expect(row.lastMessageIsVideoShare, isFalse);

        final delivered = repository.recoverFullSend(
          rumorId: queued.queuedRumorId!,
        );
        discovery.complete();
        expect((await delivered).success, isTrue);
        expect((await inboxRow()).lastMessageContent, equals('on my way'));
      },
    );

    test('previews a group message once it is queued', () async {
      final secondPeer = getPublicKey(_secondPeerKey);
      final members = [owner, peer, secondPeer]..sort();
      final groupId = DmRepository.computeConversationId(members);
      await db.conversationsDao.upsertConversation(
        id: groupId,
        participantPubkeys: jsonEncode(members),
        isGroup: true,
        createdAt: 1700000000,
        lastMessageContent: 'who is in?',
        lastMessageTimestamp: 1700000000,
        lastMessageSenderPubkey: peer,
        currentUserHasSent: true,
        ownerPubkey: owner,
        isNewMessage: true,
      );

      final queued = await repository.sendGroupMessage(
        recipientPubkeys: [peer, secondPeer],
        content: 'count me in',
        backgroundDelivery: true,
      );

      final row = await inboxRow();
      expect(queued.every((result) => result.retryablePending), isTrue);
      expect(published, isEmpty, reason: 'no relay has the send yet');
      expect(row.lastMessageContent, equals('count me in'));

      discovery.complete();
      await repository
          .watchOutgoing(groupId)
          .firstWhere((queued) => queued.isEmpty);
      expect((await inboxRow()).lastMessageContent, equals('count me in'));
    });

    test('moves a request into the inbox once the reply is queued', () async {
      await store(
        'love your loops',
        sender: peer,
        sentAt: 1700000000,
        userHasSent: false,
      );

      await queueSend('thank you!', createdAt: 1700000100);

      final split = DmRepository.classifyPotentialRequests(
        await repository.watchPotentialRequests().first,
        userPubkey: owner,
        isFollowing: (_) => false,
      );
      expect(split.requests, isEmpty);
      expect(split.followed.single.lastMessageContent, equals('thank you!'));
    });

    test(
      'keeps a replied request out of requests when the peer writes again',
      () async {
        await store(
          'love your loops',
          sender: peer,
          sentAt: 1700000000,
          userHasSent: false,
        );
        await queueSend('thank you!', createdAt: 1700000100);
        await store(
          'you are welcome',
          sender: peer,
          sentAt: 1700000200,
          userHasSent: false,
        );

        final split = DmRepository.classifyPotentialRequests(
          await repository.watchPotentialRequests().first,
          userPubkey: owner,
          isFollowing: (_) => false,
        );
        expect(split.requests, isEmpty);
        expect(
          split.followed.single.lastMessageContent,
          equals('you are welcome'),
        );
      },
    );

    test('gives the preview back when the sender cancels the send', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);
      final send = await queueSend('on my way', createdAt: 1700000100);
      expect((await inboxRow()).lastMessageContent, equals('on my way'));

      await repository.cancelOutgoingSend(rumorId: send.id);

      expect((await inboxRow()).lastMessageContent, equals('see you at 8'));
    });

    test('gives the preview back when the send policy refuses it', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);
      final send = await queueSend('on my way', createdAt: 1700000100);
      expect((await inboxRow()).lastMessageContent, equals('on my way'));

      await queue.markRecipientBlocked(
        id: send.id,
        lastError: 'Blocked by send policy',
      );

      expect((await inboxRow()).lastMessageContent, equals('see you at 8'));
    });

    // The thread shows a failed send as "Failed to send", and the retry sweep
    // keeps a send that ran out of retries in `failed` until a manual Resend.
    test('gives the preview back when the send fails', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);
      final send = await queueSend('on my way', createdAt: 1700000100);
      expect((await inboxRow()).lastMessageContent, equals('on my way'));

      await queue.markRecipientWrapStatus(
        id: send.id,
        status: OutgoingWrapStatus.failed,
        lastError: 'No relay accepted the message',
      );

      expect((await inboxRow()).lastMessageContent, equals('see you at 8'));
    });

    test('leaves a request where it was when the reply fails', () async {
      await store(
        'love your loops',
        sender: peer,
        sentAt: 1700000000,
        userHasSent: false,
      );
      final send = await queueSend('thank you!', createdAt: 1700000100);

      await queue.markRecipientWrapStatus(
        id: send.id,
        status: OutgoingWrapStatus.failed,
        lastError: 'No relay accepted the message',
      );

      final split = DmRepository.classifyPotentialRequests(
        await repository.watchPotentialRequests().first,
        userPubkey: owner,
        isFollowing: (_) => false,
      );
      expect(split.followed, isEmpty);
      expect(
        split.requests.single.lastMessageContent,
        equals('love your loops'),
      );
    });

    test(
      'shows a queued send over an earlier one relays confirmed after it',
      () async {
        // Sent in the same second as the queued one, confirmed a second later.
        await store(
          'running late',
          sender: owner,
          sentAt: 1700000100,
          shownAt: 1700000101,
        );

        await queueSend('ten minutes', createdAt: 1700000100);

        expect((await inboxRow()).lastMessageContent, equals('ten minutes'));
      },
    );

    test('keeps the stored preview when the queue cannot be read', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);
      final send = await queueSend('on my way', createdAt: 1700000100);
      // A status this build does not know, as a newer build can leave behind.
      await db.customStatement(
        'UPDATE outgoing_dms SET recipient_wrap_status = ? WHERE id = ?',
        ['superseded', send.id],
      );

      expect((await inboxRow()).lastMessageContent, equals('see you at 8'));
    });

    test('previews the newer of two queued sends', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);
      await queueSend('on my way', createdAt: 1700000100);
      await queueSend('ten minutes', createdAt: 1700000101);

      expect((await inboxRow()).lastMessageContent, equals('ten minutes'));
    });

    test('previews the later of two sends queued in the same second', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);
      // `queued_at` is stored in whole seconds, so these two tie on it.
      final tap = DateTime.utc(2026, 12, 4, 12, 0, 0, 100);
      await queueSend(
        'on my way',
        createdAt: 1700000100,
        id: 'first',
        queuedAt: tap,
      );
      await queueSend(
        'ten minutes',
        createdAt: 1700000100,
        id: 'second',
        queuedAt: tap.add(const Duration(milliseconds: 800)),
      );

      expect((await inboxRow()).lastMessageContent, equals('ten minutes'));
    });

    test('keeps a newer incoming message over an older queued send', () async {
      await queueSend('on my way', createdAt: 1700000100);
      await store('where are you?', sender: peer, sentAt: 1700000200);

      expect((await inboxRow()).lastMessageContent, equals('where are you?'));
    });

    test('previews a queued video share as a shared video', () async {
      await store('see you at 8', sender: peer, sentAt: 1700000000);

      await queueSend(
        'check this out',
        createdAt: 1700000100,
        tags: [
          ['q', 'a' * 64, _poolRelay, peer],
        ],
      );

      expect((await inboxRow()).lastMessageIsVideoShare, isTrue);
    });

    group('in a named group', () {
      final secondPeer = getPublicKey(_secondPeerKey);
      final members = [owner, peer, secondPeer]..sort();
      final groupId = DmRepository.computeConversationId(members);

      /// Stores a member's rename to [name] as the group's newest message.
      Future<void> storeRename(String name) async {
        const id = 'stored-rename';
        await db.directMessagesDao.insertMessage(
          id: id,
          conversationId: groupId,
          senderPubkey: peer,
          content: '',
          createdAt: 1700000000,
          giftWrapId: 'wrap-stored-rename',
          subject: name,
          tagsJson: jsonEncode([
            ['subject', name],
          ]),
          ownerPubkey: owner,
        );
        await db.conversationsDao.upsertConversation(
          id: groupId,
          participantPubkeys: jsonEncode(members),
          isGroup: true,
          createdAt: 1700000000,
          lastMessageId: id,
          lastMessageContent: '',
          lastMessageTimestamp: 1700000000,
          lastMessageSenderPubkey: peer,
          subject: name,
          currentUserHasSent: true,
          ownerPubkey: owner,
          isNewMessage: true,
        );
      }

      /// Lets the queued sends reach the relays and leave the queue.
      Future<void> deliverQueued() async {
        discovery.complete();
        await repository
            .watchOutgoing(groupId)
            .firstWhere((queued) => queued.isEmpty);
      }

      test('previews a queued rename with the name it gives', () async {
        await storeRename('Old');

        final queued = await repository.renameGroup(
          recipientPubkeys: [peer, secondPeer],
          subject: 'New',
          backgroundDelivery: true,
        );

        final row = await inboxRow();
        expect(queued.every((result) => result.retryablePending), isTrue);
        expect(published, isEmpty, reason: 'no relay has the send yet');
        expect(row.lastMessageContent, isEmpty);
        expect(row.lastMessageSubject, equals('New'));
        expect(row.subject, equals('Old'));

        await deliverQueued();
      });

      test('previews a queued message with no name over a stored '
          'rename', () async {
        await storeRename('Old');

        final queued = await repository.sendGroupMessage(
          recipientPubkeys: [peer, secondPeer],
          content: 'nice name',
          backgroundDelivery: true,
        );

        final row = await inboxRow();
        expect(queued.every((result) => result.retryablePending), isTrue);
        expect(row.lastMessageContent, equals('nice name'));
        expect(row.lastMessageSubject, isNull);

        await deliverQueued();
      });
    });
  });
}
