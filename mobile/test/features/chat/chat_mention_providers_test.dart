import 'dart:async';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/concord_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/chat/chat_mention_providers.dart';
import 'package:openvine/features/chat/chat_mention_repository.dart';
import 'package:openvine/features/chat/concord_session.dart';
import 'package:openvine/features/chat/concord_store.dart';
import 'package:openvine/features/chat/room_activity_provider.dart';
import 'package:openvine/features/chat/room_catalog_provider.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';

class _Activity extends Mock implements RoomActivityRepository {}

class _Room extends Mock implements ConcordRepository {}

class _Follows extends Mock implements FollowRepository {}

class _Blocks extends Mock implements ContentBlocklistRepository {}

class _Auth extends Fake implements AuthService {
  _Auth(String pubkey, {this.isAuthenticated = true})
    : currentPublicKeyHex = pubkey,
      currentIdentity = PubkeyOnlyNostrIdentity(pubkey: pubkey);
  @override
  final bool isAuthenticated;
  @override
  final String? currentPublicKeyHex;
  @override
  final NostrIdentity? currentIdentity;
  @override
  AuthState get authState =>
      isAuthenticated ? AuthState.authenticated : AuthState.unauthenticated;
  @override
  Stream<AuthState> get authStateStream => const Stream.empty();
}

final String _me = 'a' * 64;
final String _friend = 'b' * 64;
final String _stranger = 'c' * 64;
final String _mutedFriend = 'd' * 64;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('chatMentionRepositoryProvider', () {
    late AppDatabase database;
    late _Activity activity;
    late _Room room;
    late StreamController<void> roomChanges;
    late StreamController<List<String>> following;
    late StreamController<BlocklistChange> blockChanges;
    late StreamController<ContentPolicyState> blockStates;
    late Set<String> followed;
    late Set<String> blocked;
    late List<ChatMessage> messages;

    setUp(() {
      database = AppDatabase.test(NativeDatabase.memory());
      room = _Room();
      roomChanges = StreamController<void>.broadcast();
      following = StreamController<List<String>>.broadcast();
      blockChanges = StreamController<BlocklistChange>.broadcast();
      blockStates = StreamController<ContentPolicyState>.broadcast();
      followed = {_friend, _mutedFriend};
      blocked = {};
      messages = [];
      activity = _Activity();
      when(() => activity.repositoryFor(any())).thenReturn(room);
      when(() => room.changes).thenAnswer((_) => roomChanges.stream);
      when(
        () => room.timeline(now: any(named: 'now')),
      ).thenAnswer((_) => FoldedThread(messages, {}));
    });

    tearDown(() async {
      await roomChanges.close();
      await following.close();
      await blockChanges.close();
      await blockStates.close();
      await database.close();
    });

    ProviderContainer container({
      bool enabled = true,
      bool restricted = false,
      AuthService? auth,
    }) {
      final follows = _Follows();
      when(
        () => follows.isFollowing(any()),
      ).thenAnswer((i) => followed.contains(i.positionalArguments.first));
      when(() => follows.followingStream).thenAnswer((_) => following.stream);
      final blocks = _Blocks();
      when(() => blocks.changes).thenAnswer((_) => blockChanges.stream);
      when(() => blocks.stateStream).thenAnswer((_) => blockStates.stream);
      when(() => blocks.currentState).thenAnswer(
        (_) => ContentPolicyState(
          currentUserPubkey: _me,
          blockedPubkeys: blocked,
          mutedPubkeys: {_mutedFriend},
          pubkeysBlockingUs: const {},
          pubkeysMutingUs: const {},
        ),
      );
      final container = ProviderContainer(
        overrides: [
          featureFlagStateProvider.overrideWithValue({
            FeatureFlag.concordChat: enabled,
          }),
          isDmRestrictedProvider.overrideWithValue(restricted),
          authServiceProvider.overrideWithValue(auth ?? _Auth(_me)),
          databaseProvider.overrideWithValue(database),
          followRepositoryProvider.overrideWithValue(follows),
          contentBlocklistRepositoryProvider.overrideWithValue(blocks),
          profileRepositoryProvider.overrideWithValue(null),
          roomActivityRepositoryProvider.overrideWithValue(activity),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    /// A mention of the owner sent a few seconds after the room was opened.
    ChatMessage mention(String author) {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return ChatMessage(
        id: author,
        channelId: 'general',
        author: author,
        body: 'hello nostr:${NostrKeyUtils.encodePubKey(_me)}',
        createdAt: now + 10,
        mentionedPubkeys: [_me],
      );
    }

    Future<ChatMentionRepository> openedRoom(
      ProviderContainer container,
    ) async {
      final subscription = container.listen(
        chatMentionRepositoryProvider,
        (_, _) {},
      );
      final repository = subscription.read()!;
      await repository.enroll('general');
      messages = [mention(_friend), mention(_stranger), mention(_mutedFriend)];
      roomChanges.add(null);
      await pumpEventQueue();
      return repository;
    }

    group('Home badge', () {
      test('does not open Rooms until this account enrolls', () async {
        await database.concordStoreDao.put(
          account: _friend,
          scope: '$concordRelayUrl/mentions',
          key: 'mention-state',
          value: '{"rooms":{"general":1},"seen":{}}',
        );
        final c = container();
        final badge = c.listen(backgroundChatMentionsProvider, (_, _) {});
        await pumpEventQueue();
        expect(c.exists(concordRoomCatalogProvider), isFalse);
        expect(badge.read(), isNull);
        final source = await openedRoom(c);
        await pumpEventQueue();
        expect(badge.read(), same(source));
      });

      test(
        'keeps previously enrolled rooms dormant on Home',
        () async {
          await database.concordStoreDao.put(
            account: _me,
            scope: '$concordRelayUrl/mentions',
            key: 'mention-state',
            value: '{"rooms":{"general":1},"seen":{}}',
          );
          final c = container();
          final badge = c.listen(backgroundChatMentionsProvider, (_, _) {});
          await pumpEventQueue();
          expect(badge.read(), isNull);
          expect(c.exists(concordRoomCatalogProvider), isFalse);
          expect(c.exists(chatMentionRepositoryProvider), isFalse);
        },
      );
    });

    group('gates', () {
      test('is null while the chat flag is off', () {
        expect(
          container(enabled: false).read(chatMentionRepositoryProvider),
          isNull,
        );
      });

      test('is null for a messaging-restricted account', () {
        expect(
          container(restricted: true).read(chatMentionRepositoryProvider),
          isNull,
        );
      });

      test('is null once the account is signed out', () {
        expect(
          container(
            auth: _Auth(_me, isAuthenticated: false),
          ).read(chatMentionRepositoryProvider),
          isNull,
        );
      });
    });

    group('trust policy', () {
      test('only followed senders that are not muted produce a row', () async {
        final repository = await openedRoom(container());
        expect(
          repository.items.map(
            (item) => (item as ActorNotification).actor.pubkey,
          ),
          [_friend],
        );
      });

      test('blocking a sender removes the row it already produced', () async {
        final repository = await openedRoom(container());
        expect(repository.items, hasLength(1));
        blocked = {_friend};
        blockChanges.add(
          BlocklistChange(pubkey: _friend, op: BlocklistOp.blocked),
        );
        await pumpEventQueue();
        expect(repository.items, isEmpty);
      });

      test('an account reload that blocks a sender removes its row', () async {
        final repository = await openedRoom(container());
        expect(repository.items, hasLength(1));
        blocked = {_friend};
        blockStates.add(ContentPolicyState.empty());
        await pumpEventQueue();
        expect(repository.items, isEmpty);
      });

      test(
        'unfollowing a sender removes the row it already produced',
        () async {
          final repository = await openedRoom(container());
          expect(repository.items, hasLength(1));
          followed = {_mutedFriend};
          following.add([_mutedFriend]);
          await pumpEventQueue();
          expect(repository.items, isEmpty);
        },
      );
    });

    group('lifecycle', () {
      test(
        'shared rooms detach on exit while the badge keeps existing rows',
        () async {
          await DriftConcordStore(
            dao: database.concordStoreDao,
            account: _me,
            scope: '$concordRelayUrl/mentions',
          ).put(
            'mention-state',
            '{"rooms":{"general":900,"retired-room":900},"seen":{}}',
          );
          final c = container();
          final badge = c.listen(backgroundChatMentionsProvider, (_, _) {});
          final visible = c.listen(chatMentionRepositoryProvider, (_, _) {});
          final source = visible.read()!;
          await source.initialize();
          messages = [mention(_friend)];
          roomChanges.add(null);
          await pumpEventQueue();
          expect(roomChanges.hasListener, isTrue);
          expect(badge.read(), same(source));
          expect(source.items, hasLength(1));
          verifyNever(
            () => activity.repositoryFor(pocChannelIdFor('retired-room')),
          );
          visible.close();
          await c.pump();
          await pumpEventQueue();
          expect(roomChanges.hasListener, isFalse);
          expect(c.exists(concordRoomCatalogProvider), isFalse);
          messages = [];
          roomChanges.add(null);
          await badge.read()!.refresh();
          expect(badge.read()!.items, hasLength(1));
          expect(roomChanges.hasListener, isFalse);
          verifyNever(room.close);
          final reopened = c.listen(chatMentionRepositoryProvider, (_, _) {});
          await pumpEventQueue();
          expect(reopened.read()!.items, isEmpty);
        },
      );

      test('disposing the account closes the source without closing borrowed rooms', () async {
        final owner = container();
        final repository = await openedRoom(owner);
        final done = expectLater(
          repository.watchSnapshot(),
          emitsThrough(emitsDone),
        );
        owner.dispose();
        await done;
        expect(roomChanges.hasListener, isFalse);
        verifyNever(room.close);
      });
    });
  });
}
