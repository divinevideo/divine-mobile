// ABOUTME: Tests for reading, from stored messages, whether a peer's latest
// ABOUTME: message shares typing (#11819): the answer the sender relies on.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    when(() => unsubscribe(any())).thenAnswer((_) async {});
  }
}

// Throwaway test-only keys; they sign nothing outside this file.
final String _owner = getPublicKey('1' * 64);
final String _peer = getPublicKey('3' * 64);
final String _carol = getPublicKey('4' * 64);

final String _markerTags = jsonEncode([
  ['p', _owner],
  ['signals', 'typing'],
]);
final String _plainTags = jsonEncode([
  ['p', _owner],
]);

void main() {
  group(DmRepository, () {
    group('watchPeerSharesTyping', () {
      late AppDatabase db;
      late DirectMessagesDao messagesDao;
      late String conversation;

      setUp(() {
        db = AppDatabase.test(NativeDatabase.memory());
        messagesDao = DirectMessagesDao(db);
        conversation = DmRepository.computeConversationId([_owner, _peer]);
      });

      tearDown(() async {
        await db.close();
      });

      Future<DmRepository> repository({String? owner}) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final conversationsDao = ConversationsDao(db);
        final repo = DmRepository(
          nostrClient: _MockNostrClient(),
          directMessagesDao: messagesDao,
          conversationsDao: conversationsDao,
          pendingGiftWrapsDao: PendingGiftWrapsDao(db),
          processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
          removedConversationsDao: RemovedConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          reactionsRepository: DmReactionsRepository(
            reactionsDao: DmReactionsDao(db),
            conversationsDao: conversationsDao,
            directMessagesDao: messagesDao,
            userPubkey: owner ?? _owner,
          ),
          syncState: DmSyncState(prefs),
          userPubkey: owner ?? _owner,
        );
        addTearDown(repo.stopListening);
        return repo;
      }

      Future<void> store(
        String id, {
        required int createdAt,
        String? sender,
        String? conversationId,
        String? tagsJson,
        int kind = 14,
      }) async {
        await messagesDao.insertMessage(
          id: id,
          conversationId: conversationId ?? conversation,
          senderPubkey: sender ?? _peer,
          content: 'hi',
          createdAt: createdAt,
          giftWrapId: 'wrap_$id',
          messageKind: kind,
          tagsJson: tagsJson,
          ownerPubkey: _owner,
        );
      }

      test('is true when the newest peer message carries the marker', () async {
        await store('old', createdAt: 100, tagsJson: _plainTags);
        await store('new', createdAt: 200, tagsJson: _markerTags);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isTrue,
        );
      });

      test('is true for a kind-15 file message with the marker', () async {
        await store('file', createdAt: 100, tagsJson: _markerTags, kind: 15);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isTrue,
        );
      });

      test('is false when a newer peer message has no marker', () async {
        await store('old', createdAt: 100, tagsJson: _markerTags);
        await store('new', createdAt: 200, tagsJson: _plainTags);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('is false when a newer peer message has no tags at all', () async {
        await store('old', createdAt: 100, tagsJson: _markerTags);
        await store('new', createdAt: 200);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('is false when a newer NIP-04 copy, stored without tags, follows '
          'a marked message', () async {
        await store('old', createdAt: 100, tagsJson: _markerTags);
        await store('nip04', createdAt: 200, kind: 4);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('ignores a newer own message when the peer marked theirs', () async {
        await store('peer', createdAt: 100, tagsJson: _markerTags);
        await store(
          'own',
          createdAt: 200,
          sender: _owner,
          tagsJson: _plainTags,
        );

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isTrue,
        );
      });

      test("does not take an own marker for the peer's", () async {
        await store('peer', createdAt: 100, tagsJson: _plainTags);
        await store(
          'own',
          createdAt: 200,
          sender: _owner,
          tagsJson: _markerTags,
        );

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('ignores a marked message the peer sent in a group room', () async {
        await store(
          'group',
          createdAt: 100,
          tagsJson: _markerTags,
          conversationId: DmRepository.computeConversationId([
            _owner,
            _peer,
            _carol,
          ]),
        );

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('ignores a newer peer reaction or deletion row', () async {
        await store('text', createdAt: 100, tagsJson: _markerTags);
        await store('reaction', createdAt: 200, kind: 7);
        await store('deletion', createdAt: 300, kind: 5);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isTrue,
        );
      });

      test('is false when a newer peer message without the marker was '
          'deleted', () async {
        await store('old', createdAt: 100, tagsJson: _markerTags);
        await store('gone', createdAt: 200, tagsJson: _plainTags);
        await messagesDao.markMessageDeleted('gone', ownerPubkey: _owner);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('is true when the newest marked peer message was deleted', () async {
        await store('marked', createdAt: 100, tagsJson: _markerTags);
        await messagesDao.markMessageDeleted('marked', ownerPubkey: _owner);

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isTrue,
        );
      });

      test('is false with no stored message from the peer', () async {
        await store(
          'own',
          createdAt: 100,
          sender: _owner,
          tagsJson: _markerTags,
        );

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('is false when the stored tags do not decode', () async {
        await store('bad', createdAt: 100, tagsJson: '[["signals", "typing"');

        expect(
          await (await repository()).watchPeerSharesTyping(_peer).first,
          isFalse,
        );
      });

      test('is false when no account is signed in', () async {
        await store('marked', createdAt: 100, tagsJson: _markerTags);

        final repo = await repository(owner: '');

        expect(await repo.watchPeerSharesTyping(_peer).first, isFalse);
      });
    });
  });
}
