// ABOUTME: The Messages list shows a sent message as soon as it is queued, as
// ABOUTME: the open thread does, rather than once relays accept it.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/dm/conversation_list/conversation_list_bloc.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeFollowRepository extends Fake implements FollowRepository {
  @override
  Stream<List<String>> get followingStream => const Stream.empty();

  @override
  bool isFollowing(String pubkey) => false;
}

void main() {
  group('$ConversationListBloc queued sends', () {
    final owner = testPubkeyFromSeed(1);
    final friend = testPubkeyFromSeed(2);
    final other = testPubkeyFromSeed(3);
    final friendChat = DmRepository.computeConversationId([owner, friend]);

    late AppDatabase db;
    late DmRepository repository;
    late ConversationListBloc bloc;

    Future<void> receive(String peer, String content, {required int at}) =>
        db.conversationsDao.upsertConversation(
          id: DmRepository.computeConversationId([owner, peer]),
          participantPubkeys: jsonEncode([owner, peer]..sort()),
          isGroup: false,
          createdAt: 1700000000,
          lastMessageContent: content,
          lastMessageTimestamp: at,
          lastMessageSenderPubkey: peer,
          currentUserHasSent: true,
          ownerPubkey: owner,
          isNewMessage: true,
        );

    /// What a send leaves behind before any relay has answered it.
    Future<void> queueToFriend(String content, {required int at}) =>
        db.outgoingDmsDao.enqueue(
          OutgoingDm(
            id: 'queued-$at',
            conversationId: friendChat,
            recipientPubkey: friend,
            content: content,
            createdAt: at,
            rumorEventJson: jsonEncode({
              'pubkey': owner,
              'created_at': at,
              'kind': 14,
              'tags': const <List<String>>[],
              'content': content,
            }),
            recipientWrapStatus: OutgoingWrapStatus.pending,
            selfWrapStatus: OutgoingWrapStatus.pending,
            queuedAt: DateTime.now(),
            ownerPubkey: owner,
          ),
        );

    Future<ConversationListState> reach(
      bool Function(ConversationListState state) reached,
    ) async {
      if (reached(bloc.state)) return bloc.state;
      return bloc.stream
          .firstWhere(reached)
          .timeout(const Duration(seconds: 5));
    }

    bool loaded(ConversationListState state) =>
        state.status == ConversationListStatus.loaded &&
        state.conversations.length == 2;

    setUp(() async {
      db = AppDatabase.test(NativeDatabase.memory());
      repository = DmRepository(
        nostrClient: _MockNostrClient(),
        directMessagesDao: db.directMessagesDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        userPubkey: owner,
      );
      await receive(friend, 'see you at 8', at: 1700000000);
      await receive(other, 'nice loop', at: 1700000050);
      bloc = ConversationListBloc(
        dmRepository: repository,
        followRepository: _FakeFollowRepository(),
        recomputeDebounce: Duration.zero,
      )..add(const ConversationListStarted());
    });

    tearDown(() async {
      await bloc.close();
      await repository.stopListening();
      await db.close();
    });

    test("lists a queued send as its conversation's newest message", () async {
      await reach(loaded);

      await queueToFriend('on my way', at: 1700000100);

      final state = await reach(
        (state) => state.conversations.first.id == friendChat,
      );
      final row = state.conversations.first;
      expect(row.lastMessageContent, equals('on my way'));
      expect(row.lastMessageSenderPubkey, equals(owner));
    });

    test('finds the conversation by the queued message', () async {
      await reach(loaded);
      await queueToFriend('on my way', at: 1700000100);

      bloc.add(const ConversationListSearchQueryChanged('my way'));

      final state = await reach(
        (state) =>
            state.searchQuery == 'my way' &&
            state.visibleConversations.isNotEmpty,
      );
      expect(
        state.visibleConversations.map((c) => c.id),
        equals([friendChat]),
      );
    });
  });
}
