// ABOUTME: A file message sent to a group: one kind 15 rumor wrapped for every
// ABOUTME: member, held back from the sender's own copy and local storage until
// ABOUTME: the last member has it, and retried to the missing members only.

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

// Real curve keys: the real message service encrypts every wrap.
const _ownerKey =
    '5426e5b8b4b0e2a1f5e8d3c7a9b2f4e6d8c0a2b4f6e8d0c2a4b6f8e0d2c4a6b8';

/// Private keys 1..9 are valid scalars, so their public keys are points.
String _memberKey(int seed) => seed.toRadixString(16).padLeft(64, '0');

const _poolRelay = 'wss://relay.divine.video';
const _advertisedInbox = 'wss://inbox.example.com';
const _fileUrl = 'https://media.divine.video/encrypted-video';
const _fileHash =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

const _fileMetadata = DmFileMetadata(
  fileType: 'video/mp4',
  encryptionAlgorithm: 'aes-gcm',
  decryptionKey:
      'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
  decryptionNonce: 'eeeeeeeeeeeeeeeeeeeeeeee',
  fileHash: _fileHash,
  fileSize: 2048,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
    registerFallbackValue(<nostr_filter.Filter>[]);
  });

  group('sendGroupFileMessage', () {
    final owner = getPublicKey(_ownerKey);
    final memberKeys = {
      for (var i = 1; i <= 3; i++) getPublicKey(_memberKey(i)): _memberKey(i),
    };
    final members = memberKeys.keys.toList()..sort();
    final conversationId = DmRepository.computeConversationId(
      [owner, ...members]..sort(),
    );

    late AppDatabase db;
    late _MockNostrClient nostrClient;
    late List<Event> published;
    late Set<String> unreadableInboxes;
    late Set<String> refusingRecipients;
    late Set<String> unapprovedRecipients;
    late Future<void> Function(Event event)? beforePublish;
    late DmRepository repository;

    List<Event> wrapsTo(String pubkey) => [
      for (final event in published)
        if (event.kind == EventKind.giftWrap &&
            event.tags.any(
              (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == pubkey,
            ))
          event,
    ];

    Future<Event?> openAs(String privateKey, Event wrap) =>
        GiftWrapUtil.getRumorEvent(
          Nostr(
            LocalNostrSigner(privateKey),
            [],
            (url) => throw UnimplementedError('no relays in this test'),
          ),
          wrap,
        );

    Future<List<DirectMessageRow>> storedMessages() => DirectMessagesDao(
      db,
    ).getMessagesForConversation(conversationId, ownerPubkey: owner);

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      nostrClient = _MockNostrClient();
      published = [];
      unreadableInboxes = {};
      refusingRecipients = {};
      unapprovedRecipients = {};
      beforePublish = null;

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [_poolRelay]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
      // Every member advertises an inbox unless it is unreadable; the owner
      // advertises none.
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
      ).thenAnswer((invocation) async {
        final filters = (invocation.positionalArguments.first as List)
            .cast<nostr_filter.Filter>();
        final pubkey = filters.first.authors!.single;
        if (unreadableInboxes.contains(pubkey)) {
          return (events: const <Event>[], timedOut: false, noRelays: true);
        }
        return (
          events: [
            if (pubkey != owner)
              Event(
                pubkey,
                EventKind.dmRelaysList,
                [
                  ['relay', _advertisedInbox],
                ],
                '',
                createdAt: 1700000000,
              ),
          ],
          timedOut: false,
          noRelays: false,
        );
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
        await beforePublish?.call(event);
        final targets =
            invocation.namedArguments[#targetRelays] as List<String>? ??
            const [_poolRelay];
        final refused = event.tags.any(
          (tag) =>
              tag.length >= 2 &&
              tag[0] == 'p' &&
              refusingRecipients.contains(tag[1]),
        );
        if (refused) {
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const [],
            rejectedBy: {for (final relay in targets) relay: 'invalid: test'},
            noResponseFrom: const [],
          );
        }
        published.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: targets,
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });

      final signer = LocalNostrSigner(_ownerKey);
      repository = DmRepository(
        nostrClient: nostrClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: owner,
          nostrService: nostrClient,
          sendPolicy: (pubkey) async => unapprovedRecipients.contains(pubkey)
              ? DmSendPolicyDecision.temporarilyBlocked
              : DmSendPolicyDecision.allowed,
          isOffline: () async => false,
          isolateGiftWrapBatchBuilder: buildGiftWrapBatch,
        ),
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        removedConversationsDao: RemovedConversationsDao(db),
        userPubkey: owner,
        signer: signer,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('sends one file rumor to every member and stores it once all have '
        'it', () async {
      final result = await repository.sendGroupFileMessage(
        recipientPubkeys: members,
        fileUrl: _fileUrl,
        fileMetadata: _fileMetadata,
        extraTags: const [
          ['divine-clip', '1'],
        ],
      );

      expect(result.success, isTrue);
      for (final member in members) {
        final wrap = wrapsTo(member).single;
        final rumor = await openAs(memberKeys[member]!, wrap);
        expect(rumor, isNotNull);
        expect(rumor!.id, equals(result.rumorEventId));
        expect(rumor.kind, equals(EventKind.fileMessage));
        expect(rumor.content, equals(_fileUrl));
        expect(
          [
            for (final tag in rumor.tags)
              if (tag.first == 'p') tag[1],
          ],
          equals(members),
        );
        expect(
          rumor.tags,
          containsAll(const [
            ['x', _fileHash],
            ['divine-clip', '1'],
          ]),
        );
      }
      expect(wrapsTo(owner), hasLength(1));

      final stored = await storedMessages();
      expect(stored, hasLength(1));
      expect(stored.single.id, equals(result.rumorEventId));
      expect(stored.single.messageKind, equals(EventKind.fileMessage));
      expect(stored.single.fileHash, equals(_fileHash));
      final conversation = await ConversationsDao(
        db,
      ).getConversation(conversationId, ownerPubkey: owner);
      expect(conversation?.isGroup, isTrue);
    });

    test('holds the own copy and the message until the last member has it, '
        'and a retry sends the same rumor to that member only', () async {
      refusingRecipients = {members.last};
      final delivered = <String>{};
      Event? retained;

      final first = await repository.sendGroupFileMessage(
        recipientPubkeys: members,
        fileUrl: _fileUrl,
        fileMetadata: _fileMetadata,
        createdAt: 1700000000,
        onRumorCreated: (rumor) => retained = rumor,
        onDelivered: delivered.add,
      );

      expect(first.success, isFalse);
      expect(delivered, equals(members.take(2).toSet()));
      expect(wrapsTo(owner), isEmpty);
      expect(await storedMessages(), isEmpty);

      refusingRecipients = {};
      published.clear();
      final reported = <Event>[];
      final retry = await repository.sendGroupFileMessage(
        recipientPubkeys: members,
        fileUrl: _fileUrl,
        fileMetadata: _fileMetadata,
        rumor: retained,
        onRumorCreated: reported.add,
        deliveredPubkeys: delivered,
        onDelivered: delivered.add,
      );

      expect(retry.success, isTrue);
      expect(retry.rumorEventId, equals(retained!.id));
      expect(reported.single, same(retained));
      expect(wrapsTo(members[0]), isEmpty);
      expect(wrapsTo(members[1]), isEmpty);
      final lastRumor = await openAs(
        memberKeys[members.last]!,
        wrapsTo(members.last).single,
      );
      expect(lastRumor?.id, equals(retained!.id));
      expect(wrapsTo(owner), hasLength(1));
      expect((await storedMessages()).single.id, equals(retained!.id));
    });

    group('after the user left the group', () {
      Future<RemovedConversation?> tombstone() => RemovedConversationsDao(
        db,
      ).tombstoneFor(conversationId: conversationId, ownerPubkey: owner);

      Future<void> leaveAt(int removedAt) => RemovedConversationsDao(db).record(
        conversationId: conversationId,
        ownerPubkey: owner,
        removedAt: removedAt,
      );

      test('brings back a group left before the send was asked for', () async {
        await leaveAt(1699999000);

        final result = await repository.sendGroupFileMessage(
          recipientPubkeys: members,
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
          createdAt: 1700000000,
        );

        expect(result.success, isTrue);
        expect((await tombstone())?.rejoinedAt, equals(1700000000));
        expect(await storedMessages(), hasLength(1));
      });

      test('sends nothing when the group was left after the send was asked '
          'for, while the video uploaded', () async {
        await leaveAt(1700000100);

        final result = await repository.sendGroupFileMessage(
          recipientPubkeys: members,
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
          createdAt: 1700000000,
        );

        expect(result.success, isFalse);
        expect(published, isEmpty);
        expect((await tombstone())?.rejoinedAt, isNull);
        expect(await storedMessages(), isEmpty);
      });

      test('does not store a file whose last copies went out after the '
          'Leave', () async {
        beforePublish = (event) async {
          final toOwner = event.tags.any(
            (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == owner,
          );
          if (toOwner) await leaveAt(1700000100);
        };

        final result = await repository.sendGroupFileMessage(
          recipientPubkeys: members,
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
          createdAt: 1700000000,
        );

        expect(result.success, isTrue);
        for (final member in members) {
          expect(wrapsTo(member), hasLength(1));
        }
        expect((await tombstone())?.rejoinedAt, isNull);
        expect(await storedMessages(), isEmpty);
        expect(
          await ConversationsDao(
            db,
          ).getConversation(conversationId, ownerPubkey: owner),
          isNull,
        );
      });
    });

    test('does not send to a member whose inbox cannot be read', () async {
      unreadableInboxes = {members[1]};

      final result = await repository.sendGroupFileMessage(
        recipientPubkeys: members,
        fileUrl: _fileUrl,
        fileMetadata: _fileMetadata,
      );

      expect(result.success, isFalse);
      expect(wrapsTo(members[0]), hasLength(1));
      expect(wrapsTo(members[1]), isEmpty);
      expect(await storedMessages(), isEmpty);
    });

    test(
      'refuses the whole group when one member may not be messaged',
      () async {
        unapprovedRecipients = {members[1]};

        final result = await repository.sendGroupFileMessage(
          recipientPubkeys: members,
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
        );

        expect(result.blocked, isTrue);
        expect(published, isEmpty);
      },
    );

    test('rejects a send that is not to a group of other members', () async {
      await expectLater(
        () => repository.sendGroupFileMessage(
          recipientPubkeys: [members.first],
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
        ),
        throwsArgumentError,
      );
      await expectLater(
        () => repository.sendGroupFileMessage(
          recipientPubkeys: [members.first, owner],
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
        ),
        throwsArgumentError,
      );
    });

    test('rejects a retained rumor built for other members', () async {
      final otherRoom = Event(
        owner,
        EventKind.fileMessage,
        [
          for (final member in members.take(2)) ['p', member],
          ['x', _fileHash],
        ],
        _fileUrl,
        createdAt: 1700000000,
      );

      await expectLater(
        () => repository.sendGroupFileMessage(
          recipientPubkeys: members,
          fileUrl: _fileUrl,
          fileMetadata: _fileMetadata,
          rumor: otherRoom,
        ),
        throwsArgumentError,
      );
    });
  });
}
