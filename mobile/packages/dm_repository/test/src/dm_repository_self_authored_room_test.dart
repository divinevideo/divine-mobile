// ABOUTME: Regression coverage for #8271 — a NIP-17 rumor the signed-in user
// ABOUTME: authored is stored in the room its pubkey + p tags name, even on an
// ABOUTME: install that holds no conversation row for that room yet, and a
// ABOUTME: reaction that arrived before it follows it there. A rumor naming
// ABOUTME: nobody but its author is kept as a note to self.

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
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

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

/// Watchdog for a wrap the receive path never settles; nothing waits this
/// long on a passing run.
const _settleTimeout = Duration(seconds: 20);

void main() {
  setUpAll(() {
    // queryEventsDetailed takes a `Duration timeout`, so a stub matching on
    // it needs a fallback (#8212).
    registerFallbackValue(Duration.zero);
  });

  // Real DAOs over a real database, and real gift wraps through the real
  // decrypt: the participant resolver reads the conversations table, so a
  // mocked DAO would answer whatever the test told it to.
  group('a NIP-17 rumor arriving on an install with no conversations', () {
    late AppDatabase db;
    late ConversationsDao conversationsDao;
    late DirectMessagesDao messagesDao;
    late ProcessedGiftWrapsDao processedDao;
    late _MockNostrClient nostrClient;
    late StreamController<Event> relay;
    late DmReactionsRepository reactions;
    late DmRepository repository;

    setUp(() async {
      db = AppDatabase.test(NativeDatabase.memory());
      conversationsDao = ConversationsDao(db);
      messagesDao = DirectMessagesDao(db);
      processedDao = ProcessedGiftWrapsDao(db);
      nostrClient = _MockNostrClient();
      relay = StreamController<Event>();

      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.configuredRelayCount).thenReturn(1);
      // The own kind-10050 resolve. Answered and empty: the live subscription
      // reads the default pool.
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
        (_) async => (
          events: const <Event>[],
          timedOut: false,
          noRelays: false,
        ),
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

      reactions = DmReactionsRepository(
        reactionsDao: DmReactionsDao(db),
        conversationsDao: conversationsDao,
        directMessagesDao: messagesDao,
        userPubkey: _owner,
      );
      repository = DmRepository(
        nostrClient: nostrClient,
        directMessagesDao: messagesDao,
        conversationsDao: conversationsDao,
        processedGiftWrapsDao: processedDao,
        reactionsRepository: reactions,
        userPubkey: _owner,
        signer: LocalNostrSigner(_ownerSecret),
      );
      await repository.startListening();
    });

    tearDown(() async {
      // stopListening() before closing the stream: onDone would otherwise arm
      // a reconnect timer that outlives this test.
      await repository.stopListening();
      await relay.close();
      await db.close();
    });

    /// The rumor Divine's own group send builds for the room: the production
    /// builder's tags (one `p` per recipient, the sender left out) plus the
    /// `batch` token `sendGroupMessage` adds.
    Event ownGroupSend() =>
        NIP17MessageService(
          signer: LocalNostrSigner(_ownerSecret),
          senderPublicKey: _owner,
          nostrService: nostrClient,
        ).buildGroupRumor(
          recipientPubkeys: [_alice, _bob],
          content: 'hello room',
          additionalTags: [
            ['batch', 'd' * 64],
          ],
          createdAt: _sentAt,
        );

    /// A kind-14 rumor by [author] with one `p` tag per entry of [pTags], as
    /// another member or another client writes it.
    Event roomMessage({
      required String author,
      required List<String> pTags,
    }) => Event(
      author,
      EventKind.privateDirectMessage,
      [
        for (final pubkey in pTags) ['p', pubkey],
      ],
      'a room message',
      createdAt: _sentAt,
    );

    /// Completes once the receive path has settled the gift wrap [id]: stored
    /// as a message, or written to the processed ledger. Those are the two
    /// places the pre-decrypt dedup reads, so every terminal outcome reaches
    /// one of them.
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

    /// Seals [rumor] with [authorSecret] and gift-wraps it to the owner, the
    /// way the author's client publishes the owner's copy, then feeds it to
    /// the live subscription and waits for it to settle.
    Future<Event> deliver(Event rumor, {required String authorSecret}) async {
      final wrap = await buildGiftWrapFromHex(
        senderPrivateKeyHex: authorSecret,
        rumorJson: rumor.toJson(),
        receiverPublicKey: _owner,
      );
      relay.add(wrap!);
      await settled(wrap.id);
      return wrap;
    }

    Future<List<ConversationRow>> conversations() =>
        conversationsDao.getAllConversations(ownerPubkey: _owner);

    Future<List<String>> messageIdsIn(String conversationId) async {
      final rows = await messagesDao.getMessagesForConversation(
        conversationId,
        ownerPubkey: _owner,
      );
      return [for (final row in rows) row.id];
    }

    /// The room is the only conversation, names all three members, and holds
    /// exactly [messageIds].
    Future<void> expectOnlyTheRoomHolding(List<String> messageIds) async {
      final stored = await conversations();
      expect(
        stored.map((conversation) => conversation.id),
        equals([_roomId]),
        reason: 'the message belongs to the room its pubkey + p tags name',
      );
      expect(stored.single.isGroup, isTrue);
      expect(
        jsonDecode(stored.single.participantPubkeys),
        unorderedEquals([_owner, _alice, _bob]),
      );
      expect(await messageIdsIn(_roomId), unorderedEquals(messageIds));
    }

    group('authored by the signed-in user', () {
      test('is stored in the room when built by a Divine group send', () async {
        final rumor = ownGroupSend();

        final wrap = await deliver(rumor, authorSecret: _ownerSecret);

        await expectOnlyTheRoomHolding([rumor.id]);
        expect(
          await processedDao.hasGiftWrapForOwner(
            giftWrapId: wrap.id,
            ownerPubkey: _owner,
          ),
          isFalse,
          reason:
              'a ledgered wrap is skipped before decryption on every later '
              'launch, so writing the message off there loses it for good',
        );
      });

      test('is stored in the room when built by another client', () async {
        // No batch token, and the sender listed among its own p tags.
        final rumor = roomMessage(
          author: _owner,
          pTags: [_owner, _alice, _bob],
        );

        final wrap = await deliver(rumor, authorSecret: _ownerSecret);

        await expectOnlyTheRoomHolding([rumor.id]);
        expect(
          await processedDao.hasGiftWrapForOwner(
            giftWrapId: wrap.id,
            ownerPubkey: _owner,
          ),
          isFalse,
        );
      });

      test('is stored once when both of its self-copies arrive', () async {
        // One group send wraps its one rumor to the sender once per
        // recipient: the same rumor id under two gift-wrap ids.
        final rumor = ownGroupSend();

        final first = await deliver(rumor, authorSecret: _ownerSecret);
        final second = await deliver(rumor, authorSecret: _ownerSecret);

        expect(second.id, isNot(equals(first.id)));
        await expectOnlyTheRoomHolding([rumor.id]);
      });

      test("is joined in the room by a member's later message", () async {
        final own = ownGroupSend();
        final fromAlice = roomMessage(author: _alice, pTags: [_owner, _bob]);

        await deliver(own, authorSecret: _ownerSecret);
        await deliver(fromAlice, authorSecret: _aliceSecret);

        await expectOnlyTheRoomHolding([own.id, fromAlice.id]);
      });

      group('as a note to self', () {
        // Keyed the way the sending device keys it, so the copy another
        // device receives joins the same thread.
        final noteToSelfId = DmRepository.computeConversationId([
          _owner,
          _owner,
        ]);

        Future<void> expectNoteToSelfHolding(String messageId) async {
          final stored = await conversations();
          expect(
            stored.map((conversation) => conversation.id),
            equals([noteToSelfId]),
          );
          expect(stored.single.isGroup, isFalse);
          expect(
            jsonDecode(stored.single.participantPubkeys),
            equals([_owner, _owner]),
          );
          expect(await messageIdsIn(noteToSelfId), equals([messageId]));
        }

        test('is stored when its only p tag is its sender', () async {
          final rumor = roomMessage(author: _owner, pTags: [_owner]);

          await deliver(rumor, authorSecret: _ownerSecret);

          await expectNoteToSelfHolding(rumor.id);
        });

        test('is stored when its p tag only respells its sender', () async {
          // Upper-case hex is the same key, not a second participant.
          final rumor = roomMessage(
            author: _owner,
            pTags: [_owner.toUpperCase()],
          );

          await deliver(rumor, authorSecret: _ownerSecret);

          await expectNoteToSelfHolding(rumor.id);
        });
      });
    });

    test('a rumor from a peer naming only themselves is discarded', () async {
      final rumor = roomMessage(author: _alice, pTags: [_alice]);

      final wrap = await deliver(rumor, authorSecret: _aliceSecret);

      expect(await conversations(), isEmpty);
      expect(
        await processedDao.hasGiftWrapForOwner(
          giftWrapId: wrap.id,
          ownerPubkey: _owner,
        ),
        isTrue,
      );
    });

    group('authored by the signed-in user, after a reaction to it', () {
      /// The reactions shown on the thread [conversationId].
      Future<List<String>> reactionIdsIn(String conversationId) async {
        final shown = await reactions
            .watchForConversation(conversationId)
            .first;
        return [for (final reaction in shown) reaction.id];
      }

      /// Alice's reaction to [message], as DmReactionsRepository.publish builds
      /// it: it names the message and its author, never the room.
      Event reactionFromAliceTo(Event message) =>
          NIP17MessageService(
            signer: LocalNostrSigner(_aliceSecret),
            senderPublicKey: _alice,
            nostrService: nostrClient,
          ).buildRumor(
            recipientPubkey: message.pubkey,
            content: '🔥',
            eventKind: EventKind.reaction,
            additionalTags: [
              ['e', message.id],
              ['k', '${EventKind.privateDirectMessage}'],
            ],
            createdAt: _sentAt + 1,
          );

      test('shows the reaction in the room', () async {
        final own = ownGroupSend();
        final reaction = reactionFromAliceTo(own);
        final oneToOne = DmRepository.computeConversationId([_owner, _alice]);

        await deliver(reaction, authorSecret: _aliceSecret);
        expect(
          await reactionIdsIn(oneToOne),
          equals([reaction.id]),
          reason:
              'with no message to say which room it belongs to, the reaction '
              'is filed under the 1:1 with the reactor',
        );

        await deliver(own, authorSecret: _ownerSecret);

        expect(await reactionIdsIn(_roomId), equals([reaction.id]));
        expect(await reactionIdsIn(oneToOne), isEmpty);
      });

      test('shows the reaction in a one-to-one conversation', () async {
        // Divine's own one-to-one send: a p tag for the recipient, plus the
        // batch token.
        final own =
            NIP17MessageService(
              signer: LocalNostrSigner(_ownerSecret),
              senderPublicKey: _owner,
              nostrService: nostrClient,
            ).buildRumor(
              recipientPubkey: _alice,
              content: 'hello alice',
              additionalTags: [
                ['batch', 'e' * 64],
              ],
              createdAt: _sentAt,
            );
        final reaction = reactionFromAliceTo(own);
        final oneToOne = DmRepository.computeConversationId([_owner, _alice]);

        await deliver(reaction, authorSecret: _aliceSecret);
        expect(
          await reactionIdsIn(oneToOne),
          equals([reaction.id]),
          reason:
              'the 1:1 of the reactor and the author is the conversation the '
              'message belongs to, so nothing has to move',
        );

        await deliver(own, authorSecret: _ownerSecret);

        expect(await messageIdsIn(oneToOne), equals([own.id]));
        expect(await reactionIdsIn(oneToOne), equals([reaction.id]));
      });
    });
  });
}
