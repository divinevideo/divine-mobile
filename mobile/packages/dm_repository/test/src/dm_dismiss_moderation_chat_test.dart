// ABOUTME: Dismissing the Divine Moderation chat (#12038): with a stored chat,
// ABOUTME: with none stored yet, and what brings a dismissed chat back.

import 'dart:async';
import 'dart:convert';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

class _MockMessageService extends Mock implements NIP17MessageService {}

/// Lets a message arrive just before the messages a dismissal covers are read.
class _LateArrivalDao extends ConversationsDao {
  _LateArrivalDao(super.attachedDatabase);

  Future<void> Function()? arrival;

  @override
  Future<({int timestamp, Set<String> knownMessageIds})?>
  captureDismissalBoundary(String id, {required String ownerPubkey}) async {
    await arrival?.call();
    return super.captureDismissalBoundary(id, ownerPubkey: ownerPubkey);
  }
}

const _owner =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _moderation =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _friend =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group('dismissing the Divine Moderation chat (#12038)', () {
    late AppDatabase db;
    late AccountStateRepository accountState;
    late DmSyncState syncState;
    late _MockNostrClient nostrClient;
    late _MockMessageService messageService;
    late _LateArrivalDao conversations;
    late Map<String, Event> rumorByWrapId;
    late DmRepository repository;

    DmRepository buildRepository({
      AccountStateRepository? accountState,
      DmSyncState? syncState,
    }) => DmRepository(
      nostrClient: nostrClient,
      messageService: messageService,
      directMessagesDao: db.directMessagesDao,
      conversationsDao: conversations,
      outgoingDmsDao: OutgoingDmsDao(db),
      userPubkey: _owner,
      signer: LocalNostrSigner('1' * 64),
      syncState: syncState,
      accountStateRepository: accountState,
      removalPolicy: (pubkey) => pubkey == _moderation,
      rumorDecryptor: (_, giftWrap) async => rumorByWrapId[giftWrap.id],
      nip04Decryptor: (_, ciphertext) async => ciphertext,
    );

    List<String> tuple(String peer) => [_owner, peer]..sort();
    String idFor(String peer) =>
        DmRepository.computeConversationId(tuple(peer));

    Future<ConversationRow> rowOf(String peer) async =>
        (await db.conversationsDao.getConversation(
          idFor(peer),
          ownerPubkey: _owner,
        ))!;

    Future<Set<String>> dismissedIds() =>
        repository.watchDismissedConversationIds().first;

    Future<void> storeMessage(
      String peer, {
      required String id,
      required String sender,
      required int at,
    }) async {
      await db.directMessagesDao.insertMessage(
        id: id,
        conversationId: idFor(peer),
        senderPubkey: sender,
        content: 'message $id',
        createdAt: at,
        giftWrapId: 'wrap-$id',
        ownerPubkey: _owner,
      );
      await db.conversationsDao.upsertConversation(
        id: idFor(peer),
        participantPubkeys: jsonEncode(tuple(peer)),
        isGroup: false,
        createdAt: at,
        lastMessageId: id,
        lastMessageContent: 'message $id',
        lastMessageTimestamp: at,
        lastMessageSenderPubkey: sender,
        isRead: sender == _owner,
        currentUserHasSent: sender == _owner,
        isNewMessage: true,
        ownerPubkey: _owner,
      );
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      db = AppDatabase.test(NativeDatabase.memory());
      syncState = DmSyncState(preferences);
      accountState = AccountStateRepository(
        nostrClient: _MockNostrClient(),
        sharedPreferences: preferences,
        pubkey: _owner,
        signer: () => LocalNostrSigner('1' * 64),
        namespace: 'divine/dm-dismissals/v1',
      );
      conversations = _LateArrivalDao(db);
      nostrClient = _MockNostrClient();
      rumorByWrapId = {};
      messageService = _MockMessageService();
      when(() => messageService.canSendTo(any())).thenAnswer((_) async => true);
      repository = buildRepository(
        accountState: accountState,
        syncState: syncState,
      );
    });

    tearDown(() async {
      await repository.stopListening();
      await accountState.close();
      await db.close();
    });

    for (final stored in [true, false]) {
      test(
        'a read chat ${stored ? 'with' : 'without'} messages can be dismissed '
        'and restored',
        () async {
          if (stored) {
            await storeMessage(
              _moderation,
              id: 'first',
              sender: _moderation,
              at: 100,
            );
            await repository.markConversationAsRead(idFor(_moderation));
          }
          expect(await dismissedIds(), isEmpty);

          await repository.setConversationDismissed(
            idFor(_moderation),
            dismissed: true,
            participantPubkeys: tuple(_moderation),
          );

          expect(await dismissedIds(), equals({idFor(_moderation)}));

          await repository.setConversationDismissed(
            idFor(_moderation),
            dismissed: false,
            participantPubkeys: tuple(_moderation),
          );

          expect(await dismissedIds(), isEmpty);
        },
      );
    }

    test('dismissing a chat without messages is synced', () async {
      await repository.setConversationDismissed(
        idFor(_moderation),
        dismissed: true,
        participantPubkeys: tuple(_moderation),
      );

      expect(
        accountState.value(tuple(_moderation).join(',')),
        equals({'through': 0, 'known': <String>[]}),
      );
    });

    test('refusing to dismiss an unread notice records nothing', () async {
      await storeMessage(
        _moderation,
        id: 'first',
        sender: _moderation,
        at: 100,
      );
      Future<bool> dismiss() => repository.setConversationDismissed(
        idFor(_moderation),
        dismissed: true,
      );
      final key = tuple(_moderation).join(',');

      expect(await dismiss(), isFalse);

      expect(accountState.value(key), isNull);
      expect(syncState.readCursors(_owner), isEmpty);

      await repository.markConversationAsRead(idFor(_moderation));
      expect(await dismiss(), isTrue);

      expect(accountState.value(key), isNotNull);
      expect(syncState.readCursors(_owner), equals({key: 100}));
    });

    test('a dismissal after the session ended is refused and records '
        'nothing', () async {
      await repository.closeLocalReadState();

      final changed = await repository.setConversationDismissed(
        idFor(_moderation),
        dismissed: true,
        participantPubkeys: tuple(_moderation),
      );

      expect(changed, isFalse);
      expect(accountState.value(tuple(_moderation).join(',')), isNull);
      expect(await dismissedIds(), isEmpty);
    });

    test('a chat without messages is not dismissed under another chat', () {
      expect(
        repository.setConversationDismissed(
          idFor(_moderation),
          dismissed: true,
          participantPubkeys: tuple(_friend),
        ),
        throwsStateError,
      );
    });

    for (final (name, peer, isDismissed) in [
      ('a friend is dismissed', _friend, true),
      ('Divine Moderation stays', _moderation, false),
    ]) {
      for (final isSynced in [true, false]) {
        test('an unread chat with $name '
            '${isSynced ? 'with' : 'without'} account sync', () async {
          final repository = buildRepository(
            accountState: isSynced ? accountState : null,
          );
          addTearDown(repository.stopListening);
          await storeMessage(peer, id: 'first', sender: peer, at: 100);

          final changed = await repository.setConversationDismissed(
            idFor(peer),
            dismissed: true,
          );

          expect(changed, equals(isDismissed));
          final row = await rowOf(peer);
          expect(row.isDismissed, equals(isDismissed));
          expect(row.isRead, equals(isDismissed));
        });
      }
    }

    for (final stored in [true, false]) {
      test(
        'a notice that lands during the dismissal of a chat '
        '${stored ? 'with' : 'without'} messages stays unread and in view',
        () async {
          if (stored) {
            await storeMessage(_moderation, id: 'own', sender: _owner, at: 100);
          }
          conversations.arrival = () => storeMessage(
            _moderation,
            id: 'late',
            sender: _moderation,
            at: 200,
          );

          await repository.setConversationDismissed(
            idFor(_moderation),
            dismissed: true,
            participantPubkeys: tuple(_moderation),
          );

          final row = await rowOf(_moderation);
          expect(row.isDismissed, isFalse);
          expect(row.isRead, isFalse);
        },
      );
    }

    for (final (name, sender) in [
      ('a notice from moderation', _moderation),
      ('a message you send', _owner),
    ]) {
      test('$name lifts a dismissal stored before the chat existed', () async {
        await accountState.setValue(tuple(_moderation).join(','), {
          'through': 0,
          'known': <String>[],
        });
        await repository.flushPendingReadState();
        expect(
          await db.conversationsDao.getDismissal(
            idFor(_moderation),
            ownerPubkey: _owner,
          ),
          isNotNull,
        );

        await storeMessage(_moderation, id: 'first', sender: sender, at: 100);
        await repository.flushPendingReadState();

        final row = await rowOf(_moderation);
        expect(row.isDismissed, isFalse);
        expect(row.isRead, equals(sender == _owner));
      });
    }

    test('a report queued to moderation brings the chat back', () async {
      await storeMessage(_moderation, id: 'own', sender: _owner, at: 100);
      await repository.setConversationDismissed(
        idFor(_moderation),
        dismissed: true,
      );
      Future<bool> isDismissed() async =>
          (await repository.watchAcceptedConversations().first)
              .singleWhere((c) => c.id == idFor(_moderation))
              .isDismissed;
      expect(await isDismissed(), isTrue);
      when(
        () => messageService.buildRumor(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          additionalTags: any(named: 'additionalTags'),
        ),
      ).thenReturn(
        Event.fromJson({
          'id': '2' * 64,
          'pubkey': _owner,
          'created_at': 200,
          'kind': EventKind.privateDirectMessage,
          'tags': [
            ['p', _moderation],
          ],
          'content': 'report',
          'sig': '',
        }),
      );

      final queued = await repository.enqueueSend(
        recipientPubkey: _moderation,
        content: 'report',
      );

      expect(queued.accepted, isTrue);
      expect(await isDismissed(), isFalse);
    });

    group('what counts as reading a notice', () {
      late StreamController<Event> relay;
      late int wraps;

      Event message(
        String sender, {
        required int at,
        String peer = _moderation,
        String id = '',
        int kind = EventKind.privateDirectMessage,
        List<List<String>> tags = const [],
      }) => Event.fromJson({
        'id': '$id$at'.padLeft(64, '0'),
        'pubkey': sender,
        'created_at': at,
        'kind': kind,
        'tags': [
          ['p', if (sender == _owner) peer else _owner],
          ...tags,
        ],
        'content': 'message at $at',
        'sig': '',
      });

      /// What another phone sends once the chat is read there up to [at].
      Event readMarker({
        required int at,
        String peer = _moderation,
      }) => Event.fromJson({
        'id': '9$at'.padLeft(64, '0'),
        'pubkey': _owner,
        'created_at': at,
        'kind': EventKind.appSpecificData,
        'tags': [
          ['d', 'divine/dm-read/v1'],
          ['p', _owner],
        ],
        'content': jsonEncode({
          'v': 1,
          'read': {tuple(peer).join(','): at},
        }),
        'sig': '',
      });

      /// Delivers [event] from the relay. One of the user's own is the copy
      /// another phone sent.
      Future<void> receive(Event event) async {
        if (event.kind == EventKind.directMessage) {
          relay.add(event);
          return pumpEventQueue();
        }
        final wrapId = '${++wraps}'.padLeft(64, 'f');
        rumorByWrapId[wrapId] = event;
        relay.add(
          Event.fromJson({
            'id': wrapId,
            'pubkey': _owner,
            'created_at': event.createdAt,
            'kind': EventKind.giftWrap,
            'tags': [
              ['p', _owner],
            ],
            'content': 'wrapped',
            'sig': '',
          }),
        );
        await pumpEventQueue();
      }

      /// Sends [rumor] from this phone, outside the open chat.
      Future<void> send(Event rumor, {String peer = _moderation}) async {
        when(
          () => messageService.buildRumor(
            recipientPubkey: any(named: 'recipientPubkey'),
            content: any(named: 'content'),
            additionalTags: any(named: 'additionalTags'),
          ),
        ).thenReturn(rumor);
        when(
          () => messageService.sendRumor(
            sessionRefusal: any(named: 'sessionRefusal'),
            rumorEvent: any(named: 'rumorEvent'),
            recipientPubkey: any(named: 'recipientPubkey'),
            targetRelays: any(named: 'targetRelays'),
            selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
            awaitRecipientOk: any(named: 'awaitRecipientOk'),
            selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
            recipientWrapBuildTimeout: any(named: 'recipientWrapBuildTimeout'),
            selfWrapBuildTimeout: any(named: 'selfWrapBuildTimeout'),
            onSelfWrapDue: any(named: 'onSelfWrapDue'),
            onRecipientAccepted: any(named: 'onRecipientAccepted'),
          ),
        ).thenAnswer(
          (_) async => NIP17SendResult.success(
            rumorEventId: rumor.id,
            messageEventId: '3' * 64,
            recipientPubkey: peer,
          ),
        );
        final queued = await repository.enqueueSend(
          recipientPubkey: peer,
          content: rumor.content,
        );
        final sent = await repository.recoverFullSend(
          rumorId: queued.queuedRumorId!,
        );
        expect(sent.success, isTrue);
      }

      setUp(() async {
        relay = StreamController<Event>.broadcast();
        wraps = 0;
        when(() => nostrClient.connectedRelayCount).thenReturn(1);
        when(() => nostrClient.configuredRelayCount).thenReturn(1);
        when(
          () => nostrClient.readEvents(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
            silentRelayTimeout: any(named: 'silentRelayTimeout'),
          ),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );
        when(
          () => nostrClient.queryEvents(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
          ),
        ).thenAnswer((_) async => const <Event>[]);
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
        stubQuietLiveDeletions(nostrClient);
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
        await repository.startListening();
      });

      tearDown(() => relay.close());

      const reportTags = [
        ['report_type', 'spam'],
      ];
      const shareTags = [
        ['q', '34236:$_friend:clip', 'wss://relay.divine.video', _friend],
      ];
      final notice = ('notice', message(_moderation, at: 100));
      final report = ('report', message(_owner, at: 200, tags: reportTags));
      final share = ('shared video', message(_owner, at: 200, tags: shareTags));
      final reply = ('reply', message(_owner, at: 150));
      final earlierReply = ('earlier reply', message(_owner, at: 50));
      final legacyNotice = (
        'NIP-04 notice',
        message(_moderation, at: 100, kind: EventKind.directMessage),
      );
      final legacyReply = (
        'NIP-04 reply',
        message(_owner, at: 150, kind: EventKind.directMessage),
      );
      final readElsewhere = ('read marker', readMarker(at: 100));
      final earlierRead = ('earlier read marker', readMarker(at: 50));

      Iterable<List<T>> ordersOf<T>(List<T> items) sync* {
        if (items.isEmpty) yield <T>[];
        for (final item in items) {
          for (final rest in ordersOf([...items]..remove(item))) {
            yield [item, ...rest];
          }
        }
      }

      for (final (events, isRead) in [
        ([notice, report], false),
        ([notice, share], false),
        ([notice, reply], true),
        ([notice, reply, report], true),
        ([notice, earlierReply, report], false),
        ([notice, report, readElsewhere], true),
        ([notice, report, earlierRead], false),
        ([legacyNotice, report], false),
        ([notice, report, legacyReply], true),
      ]) {
        for (final order in ordersOf(events)) {
          test(
            '${order.map((event) => event.$1).join(', then ')} '
            'leaves it ${isRead ? 'read' : 'unread'}',
            () async {
              for (final (_, event) in order) {
                await receive(event);
              }
              expect((await rowOf(_moderation)).isRead, equals(isRead));

              await repository.backfillHistoryIfNeeded();

              expect((await rowOf(_moderation)).isRead, equals(isRead));
            },
          );
        }
      }

      test('a friend is read up to your last message to them', () async {
        await receive(message(_friend, at: 100));
        await receive(message(_owner, at: 200, peer: _friend));
        expect((await rowOf(_friend)).isRead, isTrue);

        await repository.backfillHistoryIfNeeded();

        expect((await rowOf(_friend)).lastReadTimestamp, equals(200));
      });

      test("a friend's message from before a video you shared leaves their "
          'chat read', () async {
        await receive(
          message(_owner, at: 200, peer: _friend, tags: shareTags),
        );

        await receive(message(_friend, at: 100));

        expect((await rowOf(_friend)).isRead, isTrue);
      });

      test('a notice dismissed on another phone is read here, with a report '
          'after it', () async {
        await receive(notice.$2);
        await receive(report.$2);
        expect((await rowOf(_moderation)).isRead, isFalse);

        await accountState.setValue(tuple(_moderation).join(','), {
          'through': 100,
          'known': [notice.$2.id],
        });
        await receive(readMarker(at: 100));

        expect((await rowOf(_moderation)).isRead, isTrue);
      });

      test('a notice read on another phone is read here after signing out and '
          'back in', () async {
        await receive(notice.$2);
        await receive(report.$2);
        await db.directMessagesDao.clearForAccountSwitch(_owner);

        for (final (_, event) in [readElsewhere, notice, report]) {
          await receive(event);
        }
        await repository.backfillHistoryIfNeeded();

        expect((await rowOf(_moderation)).isRead, isTrue);
      });

      test("a friend's chat stays unread until a read marker reaches its "
          'latest message, even your own', () async {
        await receive(message(_friend, at: 100));
        await receive(message(_friend, at: 300));
        await receive(message(_owner, at: 200, peer: _friend));
        await receive(
          message(
            _friend,
            at: 310,
            kind: EventKind.eventDeletion,
            tags: [
              ['e', '300'.padLeft(64, '0')],
            ],
          ),
        );
        expect((await rowOf(_friend)).lastMessageTimestamp, equals(200));

        await receive(readMarker(at: 150, peer: _friend));
        expect((await rowOf(_friend)).isRead, isFalse);

        await receive(readMarker(at: 200, peer: _friend));
        expect((await rowOf(_friend)).isRead, isTrue);
      });

      test('a report does not cover a notice that arrives later', () async {
        await receive(report.$2);
        await repository.backfillHistoryIfNeeded();

        await receive(notice.$2);

        expect((await rowOf(_moderation)).isRead, isFalse);
      });

      test('a report does not cover a second notice from the second the first '
          'was read at', () async {
        await receive(notice.$2);
        await repository.markConversationAsRead(idFor(_moderation));
        await receive(report.$2);

        await receive(message(_moderation, at: 100, id: '7'));
        expect((await rowOf(_moderation)).isRead, isFalse);

        await repository.stopListening();
        repository = buildRepository(
          accountState: accountState,
          syncState: syncState,
        );
        await repository.startListening();
        await repository.backfillHistoryIfNeeded();

        expect((await rowOf(_moderation)).isRead, isFalse);
      });

      for (final (name, tags) in [
        ('report', reportTags),
        ('message', const <List<String>>[]),
      ]) {
        test('a $name sent from outside the chat leaves a notice unread, so '
            'the chat cannot be dismissed', () async {
          await receive(notice.$2);

          await send(message(_owner, at: 200, tags: tags));
          await repository.backfillHistoryIfNeeded();
          await repository.setConversationDismissed(
            idFor(_moderation),
            dismissed: true,
          );

          final row = await rowOf(_moderation);
          expect(row.lastMessageTimestamp, equals(200));
          expect(row.isRead, isFalse);
          expect(row.isDismissed, isFalse);
        });
      }

      test(
        'a report sent first does not cover a notice delivered after it',
        () async {
          await send(report.$2);
          expect((await rowOf(_moderation)).isRead, isTrue);

          await receive(notice.$2);

          expect((await rowOf(_moderation)).isRead, isFalse);
        },
      );

      test('a report leaves a read chat read', () async {
        await receive(notice.$2);
        await repository.markConversationAsRead(idFor(_moderation));

        await send(report.$2);
        await repository.backfillHistoryIfNeeded();

        final row = await rowOf(_moderation);
        expect(row.lastMessageTimestamp, equals(200));
        expect(row.isRead, isTrue);
      });

      test('a message sent to a friend marks their chat read', () async {
        await receive(message(_friend, at: 100));

        await send(message(_owner, at: 200, peer: _friend), peer: _friend);

        expect((await rowOf(_friend)).isRead, isTrue);
      });
    });
  });
}
