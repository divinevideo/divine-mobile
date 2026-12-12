// ABOUTME: A group's name is the newest NIP-17 `subject` in it: renaming sends
// ABOUTME: the name with no text, and a rename that arrives late loses.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

class _FakeEvent extends Fake implements Event {}

// Real key pairs: every gift wrap below is sealed, signed and decrypted for
// real, so each pubkey has to belong to its secret.
final String _ownerSecret = '1' * 64;
final String _aliceSecret = '2' * 64;
final String _bobSecret = '3' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _alice = getPublicKey(_aliceSecret);
final String _bob = getPublicKey(_bobSecret);

final String _roomId = DmRepository.computeConversationId([
  _owner,
  _alice,
  _bob,
]);

const _sentAt = 1700000000;
const _pool = 'wss://relay.divine.video';

/// Watchdog for a wrap the receive path never settles; nothing waits this
/// long on a passing run.
const _settleTimeout = Duration(seconds: 20);

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(_FakeEvent());
  });

  group('a group name', () {
    late AppDatabase db;
    late ConversationsDao conversationsDao;
    late DirectMessagesDao messagesDao;
    late _MockNostrClient nostrClient;
    late StreamController<Event> relay;
    late DmRepository repository;
    late List<Event> published;

    /// While set, relays refuse every wrap sent to a member.
    late bool failPublishes;
    Completer<void>? publishGate;

    setUp(() async {
      db = AppDatabase.test(NativeDatabase.memory());
      conversationsDao = ConversationsDao(db);
      messagesDao = DirectMessagesDao(db);
      nostrClient = _MockNostrClient();
      relay = StreamController<Event>();
      published = [];
      failPublishes = false;
      publishGate = null;

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelays).thenReturn(const [_pool]);
      when(() => nostrClient.isRelayAllowed(any())).thenReturn(true);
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
      when(() => nostrClient.unsubscribe(any())).thenAnswer((_) async {});
      when(
        () => nostrClient.subscribe(
          any(that: isLiveDmRead),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((_) => relay.stream);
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
        await publishGate?.future;
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: failPublishes ? const [] : const [_pool],
          rejectedBy: failPublishes
              ? const {_pool: 'error: temporarily unavailable'}
              : const {},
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

      final signer = LocalNostrSigner(_ownerSecret);
      repository = DmRepository(
        nostrClient: nostrClient,
        messageService: NIP17MessageService(
          signer: signer,
          senderPublicKey: _owner,
          nostrService: nostrClient,
        ),
        directMessagesDao: messagesDao,
        conversationsDao: conversationsDao,
        processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
        removedConversationsDao: RemovedConversationsDao(db),
        userPubkey: _owner,
        signer: signer,
        receivesPeerRooms: () => true,
      );
      await repository.startListening();
    });

    tearDown(() async {
      await repository.stopListening();
      await relay.close();
      await db.close();
    });

    /// A kind-14 rumor by [author] to the rest of the room.
    Event roomMessage({
      required String author,
      String content = 'a room message',
      String? subject,
      String? replyToId,
      int createdAt = _sentAt,
    }) => Event(
      author,
      EventKind.privateDirectMessage,
      [
        for (final pubkey in [_owner, _alice, _bob])
          if (pubkey != author) ['p', pubkey],
        if (subject != null) ['subject', subject],
        if (replyToId != null) ['e', replyToId],
      ],
      content,
      createdAt: createdAt,
    );

    Future<void> settled(String id) => db
        .customSelect(
          '''
          SELECT EXISTS (
            SELECT 1 FROM direct_messages WHERE gift_wrap_id = ?1
          ) OR EXISTS (
            SELECT 1 FROM processed_gift_wraps WHERE gift_wrap_id = ?1
          ) AS settled
          ''',
          variables: [Variable.withString(id)],
          readsFrom: {db.directMessages, db.processedGiftWraps},
        )
        .watchSingle()
        .firstWhere((row) => row.read<bool>('settled'))
        .timeout(
          _settleTimeout,
          onTimeout: () => fail('gift wrap $id was never settled'),
        );

    /// Gift-wraps [rumor] from [authorSecret] to the owner and feeds it to
    /// the live subscription.
    Future<void> deliver(Event rumor, {required String authorSecret}) async {
      final wrap = await buildGiftWrapFromHex(
        senderPrivateKeyHex: authorSecret,
        rumorJson: rumor.toJson(),
        receiverPublicKey: _owner,
      );
      relay.add(wrap!);
      await settled(wrap.id);
    }

    Future<String?> roomName() async => (await conversationsDao.getConversation(
      _roomId,
      ownerPubkey: _owner,
    ))?.subject;

    /// The rumor inside [wrap], opened with [secret], the key it was sealed to.
    Future<Event?> openWrap(Event wrap, {required String secret}) =>
        GiftWrapUtil.getRumorEvent(
          Nostr(
            LocalNostrSigner(secret),
            [],
            (url) => throw UnimplementedError('no relays in this test'),
          ),
          wrap,
        );

    group('received', () {
      test('names the room, trimmed', () async {
        await deliver(
          roomMessage(author: _alice, subject: '  Pier crew  '),
          authorSecret: _aliceSecret,
        );

        expect(await roomName(), equals('Pier crew'));
      });

      test('keeps the newest name when an older rename arrives late', () async {
        await deliver(
          roomMessage(
            author: _alice,
            subject: 'Pier crew',
            createdAt: _sentAt + 60,
          ),
          authorSecret: _aliceSecret,
        );
        await deliver(
          roomMessage(author: _bob, subject: 'Old name'),
          authorSecret: _bobSecret,
        );

        expect(await roomName(), equals('Pier crew'));
      });

      test('keeps the name through messages that carry none, or a blank '
          'one', () async {
        await deliver(
          roomMessage(author: _alice, subject: 'Pier crew'),
          authorSecret: _aliceSecret,
        );
        await deliver(
          roomMessage(author: _bob, createdAt: _sentAt + 30),
          authorSecret: _bobSecret,
        );
        await deliver(
          roomMessage(author: _bob, subject: '   ', createdAt: _sentAt + 60),
          authorSecret: _bobSecret,
        );

        expect(await roomName(), equals('Pier crew'));
      });

      test('gives the inbox row the name its last message gave', () async {
        await deliver(
          roomMessage(author: _alice, content: '', subject: 'Pier crew'),
          authorSecret: _aliceSecret,
        );

        final row = await repository.getConversation(_roomId);

        expect(row?.lastMessageSubject, equals('Pier crew'));
      });

      test('keeps the newest reply’s subject in the inbox metadata', () async {
        final original = roomMessage(author: _alice);
        await deliver(original, authorSecret: _aliceSecret);
        await deliver(
          roomMessage(
            author: _bob,
            subject: 'Pier crew',
            replyToId: original.id,
            createdAt: _sentAt + 30,
          ),
          authorSecret: _bobSecret,
        );

        final row = await repository.getConversation(_roomId);

        expect(row?.subject, equals('Pier crew'));
        expect(row?.lastMessageSubject, equals('Pier crew'));
        expect(row?.lastMessageIsVideoShare, isFalse);
      });

      // The row is still named, but its last message renamed nothing.
      test('gives the inbox row no name for a last message that gave '
          'none', () async {
        await deliver(
          roomMessage(author: _alice, content: '', subject: 'Pier crew'),
          authorSecret: _aliceSecret,
        );
        await deliver(
          roomMessage(author: _bob, content: '', createdAt: _sentAt + 30),
          authorSecret: _bobSecret,
        );

        final row = await repository.getConversation(_roomId);

        expect(row?.subject, equals('Pier crew'));
        expect(row?.lastMessageSenderPubkey, equals(_bob));
        expect(row?.lastMessageSubject, isNull);
      });

      // An account switch clears the messages but keeps the row (#10276).
      test('keeps the rename sentence when the rename is no longer '
          'stored', () async {
        await deliver(
          roomMessage(author: _alice, content: '', subject: 'Pier crew'),
          authorSecret: _aliceSecret,
        );
        await messagesDao.clearForAccountSwitch(_owner);

        final row = await repository.getConversation(_roomId);

        expect(row?.subject, equals('Pier crew'));
        expect(row?.lastMessageSenderPubkey, equals(_alice));
        expect(row?.lastMessageSubject, equals('Pier crew'));
      });

      test('gives no name for a stored empty reply that named '
          'nothing', () async {
        await deliver(
          roomMessage(author: _alice, content: '', subject: 'Pier crew'),
          authorSecret: _aliceSecret,
        );
        final original = roomMessage(author: _bob, createdAt: _sentAt + 10);
        await deliver(original, authorSecret: _bobSecret);
        await deliver(
          roomMessage(
            author: _bob,
            content: '',
            replyToId: original.id,
            createdAt: _sentAt + 30,
          ),
          authorSecret: _bobSecret,
        );

        final row = await repository.getConversation(_roomId);

        expect(row?.subject, equals('Pier crew'));
        expect(row?.lastMessageContent, isEmpty);
        expect(row?.lastMessageSubject, isNull);
      });

      test('falls back to the earlier name when the newer rename is '
          'deleted', () async {
        await deliver(
          roomMessage(author: _alice, content: '', subject: 'Pier crew'),
          authorSecret: _aliceSecret,
        );
        final renamedAgain = roomMessage(
          author: _alice,
          content: '',
          subject: 'Night owls',
          createdAt: _sentAt + 60,
        );
        await deliver(renamedAgain, authorSecret: _aliceSecret);
        expect(await roomName(), equals('Night owls'));

        await deliver(
          Event(
            _alice,
            EventKind.eventDeletion,
            [
              ['e', renamedAgain.id],
              ['k', '${EventKind.privateDirectMessage}'],
            ],
            '',
            createdAt: _sentAt + 120,
          ),
          authorSecret: _aliceSecret,
        );

        expect(await roomName(), equals('Pier crew'));
      });
    });

    test('keeps a pending rename and retitles after its confirmed deletion '
        'without replacing a newer preview', () async {
      await deliver(
        roomMessage(author: _alice, content: '', subject: 'Old name'),
        authorSecret: _aliceSecret,
      );
      final rename = roomMessage(
        author: _owner,
        content: '',
        subject: 'Pier crew',
        createdAt: _sentAt + 30,
      );
      await deliver(rename, authorSecret: _ownerSecret);
      final latest = roomMessage(author: _bob, createdAt: _sentAt + 60);
      await deliver(latest, authorSecret: _bobSecret);

      final gate = publishGate = Completer<void>();
      try {
        await repository.deleteMessageForEveryone(rename.id);
        expect(await roomName(), equals('Pier crew'));
      } finally {
        gate.complete();
      }

      final updated = await conversationsDao
          .watchConversation(_roomId, ownerPubkey: _owner)
          .firstWhere((row) => row?.subject == 'Old name')
          .timeout(_settleTimeout);
      expect(updated?.lastMessageId, equals(latest.id));
    });

    for (final latestName in ['Pier crew', 'Earlier name']) {
      test('settling an older retraction after account switch keeps the '
          'newer saved name $latestName until history is restored', () async {
        Future<Event> receivedName(String subject, int createdAt) async {
          final message = roomMessage(
            author: _owner,
            content: '',
            subject: subject,
            createdAt: createdAt,
          );
          await deliver(message, authorSecret: _ownerSecret);
          return message;
        }

        Future<void> queueRetraction(Event message) async {
          final deletion = Event(
            _owner,
            EventKind.eventDeletion,
            [
              ['e', message.id],
              ['k', '${EventKind.privateDirectMessage}'],
            ],
            '',
          );
          await messagesDao.markMessageDeletionPending(
            message.id,
            deletionRumorJson: jsonEncode(deletion.toJson()),
            ownerPubkey: _owner,
          );
        }

        final oldest = await receivedName('Old name', _sentAt);
        final retracted = await receivedName('Earlier name', _sentAt + 30);
        final latest = await receivedName(latestName, _sentAt + 60);
        await queueRetraction(oldest);
        await messagesDao.markMessageDeletionBlocked(
          oldest.id,
          ownerPubkey: _owner,
          restoreToThread: true,
        );
        await queueRetraction(retracted);
        await messagesDao.clearForAccountSwitch(
          _owner,
          keepQueuedRetractions: true,
        );
        expect(await roomName(), equals(latestName));
        expect(
          await messagesDao.getMessageById(latest.id, ownerPubkey: _owner),
          isNull,
        );

        final outcome = await repository.retryMessageDeletion(
          rumorId: retracted.id,
        );

        expect(outcome, DmMessageDeletionOutcome.sent);
        expect(await roomName(), equals(latestName));
      });
    }

    group('renameGroup', () {
      test('sends the name with no text and names the room', () async {
        final results = await repository.renameGroup(
          recipientPubkeys: [_alice, _bob],
          subject: '  Pier crew ',
        );

        expect(results, hasLength(2));
        expect(results.every((result) => result.success), isTrue);
        final stored = await messagesDao.getMessageById(
          results.first.rumorEventId!,
          ownerPubkey: _owner,
        );
        expect(stored, isNotNull);
        expect(stored!.content, isEmpty);
        expect(stored.subject, equals('Pier crew'));
        expect(await roomName(), equals('Pier crew'));
        // The members get the trimmed name too, not only this device's copy.
        final toAlice = [
          for (final event in published)
            if (event.tags.any(
              (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == _alice,
            ))
              event,
        ];
        expect(toAlice, hasLength(1));
        final rumor = await openWrap(toAlice.single, secret: _aliceSecret);
        expect(rumor, isNotNull);
        expect(rumor!.content, isEmpty);
        expect(
          [
            for (final tag in rumor.tags)
              if (tag.isNotEmpty && tag.first == 'subject') tag,
          ],
          equals([
            ['subject', 'Pier crew'],
          ]),
        );
      });

      test(
        'keeps the name through a later message that carries none',
        () async {
          final renamed = await repository.renameGroup(
            recipientPubkeys: [_alice, _bob],
            subject: 'Pier crew',
          );
          expect(renamed.every((result) => result.success), isTrue);

          final sent = await repository.sendGroupMessage(
            recipientPubkeys: [_alice, _bob],
            content: 'see you there',
          );
          expect(sent.every((result) => result.success), isTrue);

          expect(await roomName(), equals('Pier crew'));
        },
      );

      // A group is the sender and at least two others: one other member is a
      // one-to-one, which a rename would send an empty message to.
      test('refuses a single member and sends nothing', () async {
        await expectLater(
          () => repository.renameGroup(
            recipientPubkeys: [_alice],
            subject: 'Pier crew',
          ),
          throwsArgumentError,
        );
        // A send started before the refusal publishes turns later.
        await pumpEventQueue();
        expect(published, isEmpty);
      });

      for (final (description, recipients) in [
        ('an owner and one peer', [_owner, _alice]),
        ('the same peer twice', [_alice, _alice.toUpperCase()]),
      ]) {
        test('refuses to rename a group with $description', () async {
          await expectLater(
            () => repository.renameGroup(
              recipientPubkeys: recipients,
              subject: 'Pier crew',
            ),
            throwsArgumentError,
          );
          await pumpEventQueue();
          expect(published, isEmpty);
        });
      }

      test('refuses a blank name and sends nothing', () async {
        await expectLater(
          () => repository.renameGroup(
            recipientPubkeys: [_alice, _bob],
            subject: '   ',
          ),
          throwsArgumentError,
        );
        await pumpEventQueue();
        expect(published, isEmpty);
      });

      test('refuses a name longer than the limit and sends nothing', () async {
        await expectLater(
          () => repository.renameGroup(
            recipientPubkeys: [_alice, _bob],
            subject: 'a' * (maxDmGroupSubjectLength + 1),
          ),
          throwsArgumentError,
        );
        await pumpEventQueue();
        expect(published, isEmpty);
      });

      test('accepts a name exactly at the limit', () async {
        final name = 'a' * maxDmGroupSubjectLength;

        final results = await repository.renameGroup(
          recipientPubkeys: [_alice, _bob],
          subject: name,
        );

        expect(results.every((result) => result.success), isTrue);
        expect(await roomName(), equals(name));
      });

      test('counts grapheme clusters, not UTF-16 code units', () async {
        // Each emoji is 2 UTF-16 code units, so 50 emoji exceed 80 code units
        // while staying well under the 80-grapheme-cluster limit.
        final emojiName = '🎉' * 50;
        expect(emojiName.length, greaterThan(maxDmGroupSubjectLength));

        final results = await repository.renameGroup(
          recipientPubkeys: [_alice, _bob],
          subject: emojiName,
        );

        expect(results.every((result) => result.success), isTrue);
        expect(await roomName(), equals(emojiName));

        expect(
          () => repository.renameGroup(
            recipientPubkeys: [_alice, _bob],
            subject: '🎉' * (maxDmGroupSubjectLength + 1),
          ),
          throwsArgumentError,
        );
      });

      // A thumbs-up with a skin tone is two code points but one character,
      // so a name of them at the limit only fits counted by grapheme.
      test('counts grapheme clusters, not code points', () async {
        final thumbsName = '👍🏽' * maxDmGroupSubjectLength;
        expect(thumbsName.runes.length, greaterThan(maxDmGroupSubjectLength));

        final results = await repository.renameGroup(
          recipientPubkeys: [_alice, _bob],
          subject: thumbsName,
        );

        expect(results.every((result) => result.success), isTrue);
        expect(await roomName(), equals(thumbsName));
        await expectLater(
          () => repository.renameGroup(
            recipientPubkeys: [_alice, _bob],
            subject: '👍🏽' * (maxDmGroupSubjectLength + 1),
          ),
          throwsArgumentError,
        );
      });
    });

    // A rename whose first try reached no member is stored by the retry that
    // delivers it, not by the send.
    group('recoverFullSend', () {
      late OutgoingDmsDao outgoingDao;
      late DmRepository withQueue;

      setUp(() {
        outgoingDao = OutgoingDmsDao(db);
        final signer = LocalNostrSigner(_ownerSecret);
        withQueue = DmRepository(
          nostrClient: nostrClient,
          messageService: NIP17MessageService(
            signer: signer,
            senderPublicKey: _owner,
            nostrService: nostrClient,
          ),
          directMessagesDao: messagesDao,
          conversationsDao: conversationsDao,
          outgoingDmsDao: outgoingDao,
          userPubkey: _owner,
          signer: signer,
        );
      });

      tearDown(() => withQueue.stopListening());

      test('stores the name on the message and the room', () async {
        // An older name, which the room keeps if the retry stores none.
        await deliver(
          roomMessage(author: _alice, content: '', subject: 'Old name'),
          authorSecret: _aliceSecret,
        );
        failPublishes = true;
        final queued = await withQueue.renameGroup(
          recipientPubkeys: [_alice, _bob],
          subject: 'Pier crew',
          backgroundDelivery: true,
        );
        final rowId = queued.first.queuedRumorId!;
        expect(
          (await withQueue.recoverFullSend(rumorId: rowId)).success,
          isFalse,
        );
        final rumorId = (await outgoingDao.getById(rowId))!.rumorId;
        expect(
          await messagesDao.getMessageById(rumorId, ownerPubkey: _owner),
          isNull,
          reason: 'precondition: the first try stored nothing',
        );
        expect(await roomName(), equals('Old name'));

        failPublishes = false;
        expect(
          (await withQueue.recoverFullSend(rumorId: rowId)).success,
          isTrue,
        );

        final stored = await messagesDao.getMessageById(
          rumorId,
          ownerPubkey: _owner,
        );
        expect(stored?.subject, equals('Pier crew'));
        expect(await roomName(), equals('Pier crew'));
      });
    });

    group('sendGroupMessage', () {
      test('still refuses a message with no text and no name', () {
        expect(
          () => repository.sendGroupMessage(
            recipientPubkeys: [_alice, _bob],
            content: '  ',
          ),
          throwsArgumentError,
        );
      });
    });
  });

  group(dmSubjectOfTags, () {
    test('reads the last subject tag, trimmed', () {
      expect(
        dmSubjectOfTags([
          ['p', 'x'],
          ['subject', 'First'],
          ['subject', ' Second '],
        ]),
        equals('Second'),
      );
    });

    test('is null with no subject tag, or a blank one', () {
      expect(
        dmSubjectOfTags([
          ['p', 'x'],
        ]),
        isNull,
      );
      expect(
        dmSubjectOfTags([
          ['subject', '  '],
        ]),
        isNull,
      );
      expect(
        dmSubjectOfTags([
          ['subject'],
        ]),
        isNull,
      );
    });
  });
}
