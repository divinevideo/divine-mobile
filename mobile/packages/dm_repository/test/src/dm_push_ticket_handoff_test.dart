// ABOUTME: Tests the hidden handoff of DM push tickets to existing contacts and
// ABOUTME: followed accounts: who gets one, in what order, how often, and how.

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
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip44/nip44_v2.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

class _MockNotifyClient extends Mock implements DmNotifyClient {}

/// A relay that hands its stored events over each time the app subscribes.
class _Relay {
  _Relay(this.stored);

  final List<Event> stored;
  final StreamController<Event> controller =
      StreamController<Event>.broadcast();
  void Function(StoredEventsEnd)? onEnd;

  void deliverStored() {
    stored.forEach(controller.add);
    onEnd?.call(StoredEventsEnd(deliveredEventCount: stored.length));
  }
}

// Throwaway test-only keys; they sign nothing outside this file.
final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);
final String _ticket = '7' * 64;

const _day = 86400;
const _settleTimeout = Duration(seconds: 20);

const _storedSql = '''
SELECT EXISTS (SELECT 1 FROM direct_messages WHERE gift_wrap_id = ?1)
  OR EXISTS (SELECT 1 FROM processed_gift_wraps WHERE gift_wrap_id = ?1)
  AS stored
''';

int _realNow() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

/// A 64-hex pubkey for plan tests, which never sign anything.
String _key(int n) => n.toRadixString(16).padLeft(64, '0');

/// A real NIP-59 gift wrap from the holder of [sealSecret] to [receiver].
Future<Event> _wrap({
  required String sealSecret,
  required String receiver,
  required int kind,
  required List<List<String>> tags,
  String content = 'hello',
}) async {
  final sealAuthor = getPublicKey(sealSecret);
  final wire = _realNow() - 3600;
  final rumor = Event(sealAuthor, kind, tags, content, createdAt: wire);
  final seal = Event(
    sealAuthor,
    EventKind.sealEventKind,
    [],
    await NIP44V2.encrypt(
      jsonEncode(rumor.toJson()..remove('sig')),
      NIP44V2.shareSecret(sealSecret, receiver),
    ),
    createdAt: wire,
  )..sign(sealSecret);
  final ephemeral = generatePrivateKey();
  return Event(
    getPublicKey(ephemeral),
    EventKind.giftWrap,
    [
      ['p', receiver],
    ],
    await NIP44V2.encrypt(
      jsonEncode(seal.toJson()),
      NIP44V2.shareSecret(ephemeral, receiver),
    ),
    createdAt: wire,
  )..sign(ephemeral);
}

/// Opens [wrap] with [secret] and returns its rumor as JSON.
Future<Map<String, dynamic>> _open(Event wrap, String secret) async {
  final seal = Event.fromJson(
    jsonDecode(
          await NIP44V2.decrypt(
            wrap.content,
            NIP44V2.shareSecret(secret, wrap.pubkey),
          ),
        )
        as Map<String, dynamic>,
  );
  return jsonDecode(
        await NIP44V2.decrypt(
          seal.content,
          NIP44V2.shareSecret(secret, seal.pubkey),
        ),
      )
      as Map<String, dynamic>;
}

bool _addressedTo(Event wrap, String pubkey) => wrap.tags.any(
  (tag) => tag.length >= 2 && tag[0] == 'p' && tag[1] == pubkey,
);

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Event(_owner, 1, const [], ''));
    registerFallbackValue(<nostr_filter.Filter>[]);
    registerFallbackValue(Uri.parse('https://example.com'));
  });

  group('DmPushTickets.planHandoffs', () {
    final owner = _key(1);
    late AppDatabase db;
    late Set<String>? hidden;
    late List<DmFollowedPeer>? followed;
    late bool mayIssue;
    late int now;
    late DmPushTickets tickets;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      hidden = <String>{};
      followed = <DmFollowedPeer>[];
      mayIssue = true;
      now = 100 * _day;
      tickets = DmPushTickets(
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => hidden,
        follows: (_, peer) => followed?.any((follow) => follow.pubkey == peer),
        followedPeers: (_) => followed,
        mayIssue: (_) async => mayIssue,
        nowSeconds: () => now,
      );
    });

    tearDown(() => db.close());

    Future<void> conversationWith(
      String peer, {
      required int at,
      bool sent = true,
    }) => db.conversationsDao.upsertConversation(
      id: DmRepository.computeConversationId([owner, peer]),
      participantPubkeys: jsonEncode([owner, peer]),
      isGroup: false,
      createdAt: at,
      lastMessageTimestamp: at,
      currentUserHasSent: sent,
      ownerPubkey: owner,
    );

    Future<List<String>> planned({Set<String> inFlight = const {}}) async => [
      for (final target in (await tickets.planHandoffs(
        owner,
        inFlight: inFlight,
      )).targets)
        target.peer,
    ];

    Future<void> handedOver(String peer, {required int at}) async {
      final ticket = (await tickets.ticketFor(owner, peer))!;
      final hash = DmPushTickets.hashOf(ticket);
      await db.dmPushTicketsDao.recordHandoffQueued(
        ownerPubkey: owner,
        peerPubkey: peer,
        ticketHash: hash,
        queuedAt: at,
        resend: false,
      );
      await db.dmPushTicketsDao.recordHandoffDelivered(
        ownerPubkey: owner,
        peerPubkey: peer,
        ticketHash: hash,
        deliveredAt: at,
      );
    }

    group('ordering', () {
      test('conversation peers come first, newest first, then mutual '
          'follows, then other follows, each newest first', () async {
        final talkedLongAgo = _key(10);
        final talkedRecently = _key(11);
        final requestOnly = _key(12);
        final mutualOld = _key(20);
        final mutualNew = _key(21);
        final otherOld = _key(30);
        final otherNew = _key(31);
        await conversationWith(talkedLongAgo, at: 100);
        await conversationWith(talkedRecently, at: 200);
        await conversationWith(requestOnly, at: 300, sent: false);
        followed = [
          (pubkey: otherNew, mutual: false),
          (pubkey: mutualNew, mutual: true),
          (pubkey: talkedLongAgo, mutual: true),
          (pubkey: otherOld, mutual: false),
          (pubkey: mutualOld, mutual: true),
        ];

        expect(
          await planned(),
          equals([
            talkedRecently,
            talkedLongAgo,
            mutualNew,
            mutualOld,
            otherNew,
            otherOld,
          ]),
        );
      });

      test('a followed peer whose conversation was never replied to counts '
          'as a conversation peer, not a request', () async {
        final followedWriter = _key(10);
        final mutual = _key(20);
        await conversationWith(followedWriter, at: 100, sent: false);
        followed = [
          (pubkey: mutual, mutual: true),
          (pubkey: followedWriter, mutual: false),
        ];

        expect(await planned(), equals([followedWriter, mutual]));
      });
    });

    group('eligibility', () {
      test('skips the account itself, blocked or muted peers, message '
          'requests and group conversations', () async {
        final blocked = _key(10);
        final kept = _key(11);
        final requester = _key(12);
        await conversationWith(requester, at: 100, sent: false);
        await db.conversationsDao.upsertConversation(
          id: DmRepository.computeConversationId([owner, _key(13), _key(14)]),
          participantPubkeys: jsonEncode([owner, _key(13), _key(14)]),
          isGroup: true,
          createdAt: 200,
          lastMessageTimestamp: 200,
          currentUserHasSent: true,
          ownerPubkey: owner,
        );
        hidden = {blocked};
        followed = [
          (pubkey: owner, mutual: false),
          (pubkey: blocked, mutual: true),
          (pubkey: kept, mutual: false),
        ];

        expect(await planned(), equals([kept]));
      });

      test(
        'plans nothing with DM alerts off or for a protected minor',
        () async {
          followed = [(pubkey: _key(10), mutual: true)];
          mayIssue = false;

          expect(await planned(), isEmpty);
        },
      );

      test('plans nothing while the block list or the follow list is '
          'unknown', () async {
        await conversationWith(_key(11), at: 100);
        followed = [(pubkey: _key(10), mutual: true)];
        hidden = null;
        expect(await planned(), isEmpty);

        hidden = {};
        followed = null;
        expect(await planned(), isEmpty);
      });

      test('leaves a peer whose handoff is still queued to it', () async {
        followed = [
          (pubkey: _key(10), mutual: true),
          (pubkey: _key(11), mutual: true),
        ];

        expect(await planned(inFlight: {_key(10)}), equals([_key(11)]));
      });

      test('mints nothing while planning', () async {
        followed = [(pubkey: _key(10), mutual: true)];

        await planned();

        expect(
          await db.dmPushTicketsDao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.issued,
          ),
          isEmpty,
        );
      });
    });

    group('current tickets', () {
      test('skips a peer that holds the current ticket, handed over or '
          'carried by a message, and hands a newer ticket over', () async {
        final handed = _key(10);
        final messaged = _key(11);
        final mintedOnly = _key(12);
        final rotated = _key(13);
        followed = [
          for (final peer in [handed, messaged, mintedOnly, rotated])
            (pubkey: peer, mutual: false),
        ];
        await handedOver(handed, at: now - _day * 2);
        await handedOver(rotated, at: now - _day * 2);
        await tickets.revokePeer(owner, rotated);
        await db.dmPushTicketsDao.store(
          ownerPubkey: owner,
          peerPubkey: rotated,
          direction: DmPushTicketDirection.issued,
          ticket: '9' * 64,
          updatedAt: now - _day,
        );
        await db.dmPushTicketsDao.store(
          ownerPubkey: owner,
          peerPubkey: messaged,
          direction: DmPushTicketDirection.issued,
          ticket: '8' * 64,
          updatedAt: now - 100,
        );
        await db.dmPushTicketsDao.store(
          ownerPubkey: owner,
          peerPubkey: mintedOnly,
          direction: DmPushTicketDirection.issued,
          ticket: '6' * 64,
          updatedAt: now - 100,
        );
        final conversationId = DmRepository.computeConversationId([
          owner,
          messaged,
        ]);
        await conversationWith(messaged, at: now - 50, sent: false);
        await db.directMessagesDao.insertMessage(
          id: 'm' * 64,
          conversationId: conversationId,
          senderPubkey: owner,
          content: 'carried the ticket',
          createdAt: now - 50,
          giftWrapId: 'w' * 64,
          ownerPubkey: owner,
        );

        final plan = await tickets.planHandoffs(owner);

        expect(
          plan.targets,
          equals([
            (peer: mintedOnly, resend: false),
            (peer: rotated, resend: false),
          ]),
        );
      });
    });

    group('daily limit', () {
      test('queues at most 100 handoffs in a rolling day', () async {
        followed = [
          for (var i = 0; i < 130; i++) (pubkey: _key(1000 + i), mutual: false),
        ];

        final first = await tickets.planHandoffs(owner);
        expect(first.targets, hasLength(DmPushTickets.maxHandoffsPerDay));
        expect(DmPushTickets.maxHandoffsPerDay, equals(100));
        for (final target in first.targets) {
          final ticket = (await tickets.ticketFor(owner, target.peer))!;
          await tickets.recordHandoffQueued(
            owner,
            target.peer,
            ticket,
            resend: false,
          );
          await tickets.recordHandoffDelivered(owner, target.peer, ticket);
        }

        final capped = await tickets.planHandoffs(owner);
        expect(capped.targets, isEmpty);
        expect(capped.nextDueAt, equals(now + _day));

        now += _day - 1;
        expect(await planned(), isEmpty);

        now += 1;
        expect(await planned(), hasLength(30));
      });
    });

    group('resends', () {
      test('a peer not yet capable gets a resend after 7, 30 and 90 days, '
          'then none', () async {
        final peer = _key(10);
        followed = [(pubkey: peer, mutual: false)];
        final handedAt = now;
        await handedOver(peer, at: handedAt);

        for (final days in [7, 30, 90]) {
          now = handedAt + days * _day - 1;
          final early = await tickets.planHandoffs(owner);
          expect(early.targets, isEmpty, reason: 'before day $days');
          expect(early.nextDueAt, equals(handedAt + days * _day));

          now = handedAt + days * _day;
          final due = await tickets.planHandoffs(owner);
          expect(due.targets, equals([(peer: peer, resend: true)]));
          await tickets.recordHandoffQueued(
            owner,
            peer,
            (await tickets.ticketFor(owner, peer))!,
            resend: true,
          );
        }

        now = handedAt + 400 * _day;
        final done = await tickets.planHandoffs(owner);
        expect(done.targets, isEmpty);
        expect(done.nextDueAt, isNull);
      });

      test('a capable peer gets no resend', () async {
        final peer = _key(10);
        followed = [(pubkey: peer, mutual: false)];
        await handedOver(peer, at: now);
        await db.dmPushTicketsDao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: peer,
          capableAt: now + 1,
        );

        now += 7 * _day;

        final plan = await tickets.planHandoffs(owner);
        expect(plan.targets, isEmpty);
        expect(plan.nextDueAt, isNull);
      });
    });

    group('capability', () {
      test('a message from a peer that carries a ticket marks them '
          'capable', () async {
        final peer = _key(10);
        final silent = _key(11);
        await tickets.ingestRumor(
          owner,
          Event(
            peer,
            EventKind.privateDirectMessage,
            [
              ['p', owner],
              ['dm_push_ticket', _ticket],
            ],
            'hi',
            createdAt: now - 10,
          ),
          outgoing: false,
        );
        await tickets.ingestRumor(
          owner,
          Event(
            silent,
            EventKind.privateDirectMessage,
            [
              ['p', owner],
            ],
            'hi',
            createdAt: now - 10,
          ),
          outgoing: false,
        );

        final row = await db.dmPushTicketsDao.handoffFor(
          ownerPubkey: owner,
          peerPubkey: peer,
        );
        expect(row?.capableAt, isNotNull);
        expect(
          await db.dmPushTicketsDao.handoffFor(
            ownerPubkey: owner,
            peerPubkey: silent,
          ),
          isNull,
        );
      });

      test("another device's handoff self-copy records the handoff, so this "
          'device sends none', () async {
        final peer = _key(10);
        followed = [(pubkey: peer, mutual: false)];
        await tickets.ingestRumor(
          owner,
          Event(
            owner,
            EventKind.appSpecificData,
            [
              ['p', peer],
              ['d', DmPushTickets.handoffDTag],
              ['dm_push_ticket', _ticket],
            ],
            '',
            createdAt: now - 10,
          ),
          outgoing: true,
        );

        expect(await planned(), isEmpty);
        final row = await db.dmPushTicketsDao.handoffFor(
          ownerPubkey: owner,
          peerPubkey: peer,
        );
        expect(row!.ticketHash, equals(DmPushTickets.hashOf(_ticket)));
        expect(row.deliveredAt, equals(now - 10));
      });
    });
  });

  group('DmRepository.handOffTickets', () {
    late AppDatabase db;
    late DmPushTickets tickets;
    late bool alertsOn;
    late bool handoffsOn;
    late Set<String> hidden;
    late List<DmFollowedPeer> followed;
    late _MockNostrClient client;
    late List<Event> published;
    late bool relayAccepts;
    late DmRepository repository;
    late _MockNotifyClient notifyClient;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      alertsOn = true;
      handoffsOn = true;
      hidden = {};
      followed = [];
      relayAccepts = true;
      published = [];
      tickets = DmPushTickets(
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => hidden,
        follows: (_, peer) => followed.any((follow) => follow.pubkey == peer),
        followedPeers: (_) => followed,
        mayIssue: (_) async => alertsOn,
      );
      client = _MockNostrClient();
      when(() => client.connectedRelayCount).thenReturn(1);
      when(() => client.configuredRelayCount).thenReturn(1);
      when(() => client.configuredRelays).thenReturn(const ['wss://r']);
      when(() => client.isRelayAllowed(any())).thenReturn(true);
      when(
        () => client.queryEventsDetailed(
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
      ).thenAnswer(
        (_) async =>
            (events: const <Event>[], timedOut: false, noRelays: false),
      );
      when(
        () => client.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          diagnosticTag: any(named: 'diagnosticTag'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        if (relayAccepts) published.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: relayAccepts ? const ['wss://r'] : const [],
          rejectedBy: relayAccepts
              ? const {}
              : const {'wss://r': 'blocked: not today'},
          noResponseFrom: const [],
        );
      });
      when(
        () => client.publishEvent(
          any(),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishSuccess(event: event);
      });
      notifyClient = _MockNotifyClient();
      repository = DmRepository(
        nostrClient: client,
        messageService: NIP17MessageService(
          signer: LocalNostrSigner(_ownerSecret),
          senderPublicKey: _owner,
          nostrService: client,
        ),
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: OutgoingDmsDao(db),
        notifyRequestsDao: db.dmNotifyRequestsDao,
        notify: DmNotifyConfig(
          client: notifyClient,
          url: Uri.parse('https://relay.example.com/notify'),
          relayUrl: 'wss://r',
          status: () => DmNotifyStatus.enabled,
        ),
        userPubkey: _owner,
        signer: LocalNostrSigner(_ownerSecret),
        pushTickets: tickets,
        ticketHandoffsEnabled: () => handoffsOn,
      );
    });

    tearDown(() async {
      await repository.stopListening();
      await db.close();
    });

    Future<int> handOff() async {
      final queued = await repository.handOffTickets(_owner);
      await repository.ticketHandoffsIdle;
      return queued;
    }

    Iterable<Event> wrapsTo(String pubkey) => published.where(
      (event) =>
          event.kind == EventKind.giftWrap && _addressedTo(event, pubkey),
    );

    Future<void> expectNoMessageOrConversation() async {
      expect(await db.select(db.directMessages).get(), isEmpty);
      expect(await db.select(db.conversations).get(), isEmpty);
    }

    group('sending', () {
      test('hands the ticket over in a hidden kind-30078 rumor, to the peer '
          'and to the account itself, creating no message or '
          'conversation', () async {
        followed = [(pubkey: _peer, mutual: true)];

        expect(await handOff(), equals(1));

        final issued = (await tickets.ticketFor(_owner, _peer))!;
        final rumor = await _open(wrapsTo(_peer).single, _peerSecret);
        expect(rumor['kind'], equals(EventKind.appSpecificData));
        expect(rumor['content'], isEmpty);
        expect(
          rumor['tags'],
          equals([
            ['p', _peer],
            ['d', DmPushTickets.handoffDTag],
            ['dm_push_ticket', issued],
          ]),
        );
        final selfCopy = await _open(wrapsTo(_owner).single, _ownerSecret);
        expect(selfCopy['id'], equals(rumor['id']));
        await expectNoMessageOrConversation();
        expect(await db.select(db.outgoingDms).get(), isEmpty);
        final state = await db.dmPushTicketsDao.handoffFor(
          ownerPubkey: _owner,
          peerPubkey: _peer,
        );
        expect(state!.ticketHash, equals(DmPushTickets.hashOf(issued)));
        expect(state.deliveredAt, isNotNull);
      });

      test('requests no alert, even when the peer gave the account a '
          'ticket', () async {
        await db.dmPushTicketsDao.store(
          ownerPubkey: _owner,
          peerPubkey: _peer,
          direction: DmPushTicketDirection.received,
          ticket: _ticket,
          updatedAt: _realNow(),
        );
        followed = [(pubkey: _peer, mutual: true)];

        expect(await handOff(), equals(1));

        expect(wrapsTo(_peer), hasLength(1));
        expect(await db.select(db.dmNotifyRequests).get(), isEmpty);
        verifyNever(
          () => notifyClient.send(
            url: any(named: 'url'),
            body: any(named: 'body'),
            authorization: any(named: 'authorization'),
          ),
        );
      });

      test('the next run hands nothing over to a peer that holds the '
          'ticket', () async {
        followed = [(pubkey: _peer, mutual: true)];
        expect(await handOff(), equals(1));
        published.clear();

        expect(await handOff(), equals(0));
        expect(published, isEmpty);
      });

      test('hands nothing over with the switch off, with DM alerts off, or to '
          'a blocked peer', () async {
        followed = [(pubkey: _peer, mutual: true)];

        handoffsOn = false;
        expect(await handOff(), equals(0));
        handoffsOn = true;
        alertsOn = false;
        expect(await handOff(), equals(0));
        alertsOn = true;
        hidden = {_peer};
        expect(await handOff(), equals(0));

        expect(published, isEmpty);
        expect(await db.select(db.outgoingDms).get(), isEmpty);
      });

      test('no ticket value reaches the captured logs', () async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        followed = [(pubkey: _peer, mutual: true)];
        relayAccepts = false;
        expect(await handOff(), equals(1));
        relayAccepts = true;
        final row = (await db.select(db.outgoingDms).get()).single;
        final recovered = await repository.recoverFullSend(rumorId: row.id);
        expect(recovered.success, isTrue);

        final issued = (await tickets.ticketFor(_owner, _peer))!;
        final logs = (await LogCaptureService().getAllLogsAsText()).join('\n');
        expect(logs, contains('ticket handoff'));
        expect(logs, isNot(contains(issued)));
      });
    });

    group('queued handoffs', () {
      Future<OutgoingDm> failedHandoff() async {
        followed = [(pubkey: _peer, mutual: false)];
        relayAccepts = false;
        expect(await handOff(), equals(1));
        relayAccepts = true;
        final row = (await db.select(db.outgoingDms).get()).single;
        expect(row.messageKind, equals(EventKind.appSpecificData));
        return db.outgoingDmsDao.getById(row.id).then((row) => row!);
      }

      test('a recovery of a failed handoff delivers it and creates no message '
          'or conversation', () async {
        final row = await failedHandoff();
        expect(row.recipientWrapStatus, equals(OutgoingWrapStatus.failed));

        final result = await repository.recoverFullSend(rumorId: row.id);

        expect(result.success, isTrue);
        expect(wrapsTo(_peer), hasLength(1));
        await expectNoMessageOrConversation();
        expect(await db.select(db.outgoingDms).get(), isEmpty);
        final state = await db.dmPushTicketsDao.handoffFor(
          ownerPubkey: _owner,
          peerPubkey: _peer,
        );
        expect(state!.deliveredAt, isNotNull);
      });

      test('a queued handoff to a peer blocked since is dropped, publishing '
          'nothing', () async {
        final row = await failedHandoff();
        hidden = {_peer};

        final result = await repository.recoverFullSend(rumorId: row.id);

        expect(result.success, isFalse);
        expect(published, isEmpty);
        expect(await db.select(db.outgoingDms).get(), isEmpty);
        await expectNoMessageOrConversation();
      });

      test('a queued handoff does not make a follow-only peer qualify, so an '
          'unfollow still revokes', () async {
        await failedHandoff();
        followed = [];

        expect(await tickets.qualifies(_owner, _peer), isFalse);
        await tickets.revokeUnlessQualified(_owner, _peer);
        expect(
          await db.dmPushTicketsDao.issuedTo(
            ownerPubkey: _owner,
            peerPubkey: _peer,
          ),
          isEmpty,
        );
      });

      test('a queued handoff never shows in the conversation or its '
          'outgoing bubbles', () async {
        await failedHandoff();

        expect(
          await repository.getOutgoing(
            DmRepository.computeConversationId([_owner, _peer]),
          ),
          isEmpty,
        );
        expect(await repository.watchConversations().first, isEmpty);
      });
    });

    group('triggers', () {
      test('re-runs when the follow set or the conversations change', () async {
        final followChanges = StreamController<void>.broadcast();
        addTearDown(followChanges.close);

        repository.startTicketHandoffs(
          _owner,
          followChanges: followChanges.stream,
        );
        await repository.ticketHandoffsIdle;
        expect(published, isEmpty);

        followed = [(pubkey: _peer, mutual: true)];
        followChanges.add(null);
        await expectLater(
          db.dmPushTicketsDao
              .select(db.dmPushTicketHandoffs)
              .watch()
              .map((rows) => rows.where((row) => row.deliveredAt != null)),
          emitsThrough(hasLength(1)),
        );

        final writer = getPublicKey('5' * 64);
        await db.conversationsDao.upsertConversation(
          id: DmRepository.computeConversationId([_owner, writer]),
          participantPubkeys: jsonEncode([_owner, writer]),
          isGroup: false,
          createdAt: _realNow(),
          lastMessageTimestamp: _realNow(),
          currentUserHasSent: true,
          ownerPubkey: _owner,
        );
        await expectLater(
          db.dmPushTicketsDao
              .select(db.dmPushTicketHandoffs)
              .watch()
              .map((rows) => rows.where((row) => row.deliveredAt != null)),
          emitsThrough(hasLength(2)),
        );
        await repository.ticketHandoffsIdle;
        expect(wrapsTo(writer), hasLength(1));
      });
    });
  });

  group('receiving a handoff', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    _MockNostrClient clientFor(_Relay relay) {
      final client = _MockNostrClient();
      when(() => client.connectedRelayCount).thenReturn(1);
      when(() => client.configuredRelayCount).thenReturn(1);
      when(() => client.configuredRelays).thenReturn(const ['wss://r']);
      when(
        () => client.queryEvents(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          useCache: any(named: 'useCache'),
        ),
      ).thenAnswer((_) async => const <Event>[]);
      when(
        () => client.queryEventsDetailed(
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
      when(() => client.unsubscribe(any())).thenAnswer((_) async {});
      when(
        () => client.subscribe(
          any(that: isLiveDmRead),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((invocation) {
        relay.onEnd =
            invocation.namedArguments[#onStoredEventsEnd]
                as void Function(StoredEventsEnd)?;
        return relay.controller.stream;
      });
      return client;
    }

    /// Delivers [wraps] to the account of [secret] on a device with [db],
    /// and waits until each one is handled.
    Future<void> receive(
      AppDatabase db,
      DmPushTickets tickets,
      String secret,
      List<Event> wraps,
    ) async {
      final account = getPublicKey(secret);
      final relay = _Relay(wraps);
      final messagesDao = DirectMessagesDao(db);
      final conversationsDao = ConversationsDao(db);
      final repository = DmRepository(
        nostrClient: clientFor(relay),
        directMessagesDao: messagesDao,
        conversationsDao: conversationsDao,
        processedGiftWrapsDao: ProcessedGiftWrapsDao(db),
        removedConversationsDao: RemovedConversationsDao(db),
        outgoingDmsDao: OutgoingDmsDao(db),
        reactionsRepository: DmReactionsRepository(
          reactionsDao: DmReactionsDao(db),
          conversationsDao: conversationsDao,
          directMessagesDao: messagesDao,
          userPubkey: account,
        ),
        syncState: DmSyncState(prefs),
        userPubkey: account,
        signer: LocalNostrSigner(secret),
        pushTickets: tickets,
      );
      addTearDown(repository.stopListening);
      await repository.startListening();
      relay.deliverStored();
      for (final wrap in wraps) {
        await db
            .customSelect(
              _storedSql,
              variables: [Variable.withString(wrap.id)],
              readsFrom: {db.directMessages, db.processedGiftWraps},
            )
            .watchSingle()
            .firstWhere((row) => row.read<bool>('stored'))
            .timeout(
              _settleTimeout,
              onTimeout: () => fail('gift wrap ${wrap.id} was never handled'),
            );
      }
      await repository.stopListening();
    }

    DmPushTickets ticketsOn(AppDatabase db) => DmPushTickets(
      dao: db.dmPushTicketsDao,
      conversationsDao: db.conversationsDao,
      outgoingDmsDao: db.outgoingDmsDao,
      hiddenPeers: (_) => const {},
      follows: (_, _) => true,
      followedPeers: (_) => [(pubkey: _peer, mutual: true)],
      mayIssue: (_) async => true,
    );

    test('the peer stores the ticket and creates no message or '
        'conversation', () async {
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final tickets = ticketsOn(db);
      final wrap = await _wrap(
        sealSecret: _ownerSecret,
        receiver: _peer,
        kind: EventKind.appSpecificData,
        content: '',
        tags: [
          ['p', _peer],
          ['d', DmPushTickets.handoffDTag],
          ['dm_push_ticket', _ticket],
        ],
      );

      await receive(db, tickets, _peerSecret, [wrap]);

      expect(await tickets.receivedFrom(_peer, _owner), equals(_ticket));
      expect(await db.select(db.directMessages).get(), isEmpty);
      expect(await db.select(db.conversations).get(), isEmpty);
      expect(await db.processedGiftWrapsDao.count(), equals(1));
      final sender = await db.dmPushTicketsDao.handoffFor(
        ownerPubkey: _peer,
        peerPubkey: _owner,
      );
      expect(sender?.capableAt, isNotNull);
    });

    test("the account's other device records its own handoff and hands no "
        'second one over', () async {
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final tickets = ticketsOn(db);
      final selfCopy = await _wrap(
        sealSecret: _ownerSecret,
        receiver: _owner,
        kind: EventKind.appSpecificData,
        content: '',
        tags: [
          ['p', _peer],
          ['d', DmPushTickets.handoffDTag],
          ['dm_push_ticket', _ticket],
        ],
      );

      await receive(db, tickets, _ownerSecret, [selfCopy]);

      expect(await tickets.ticketFor(_owner, _peer), equals(_ticket));
      expect((await tickets.planHandoffs(_owner)).targets, isEmpty);
      expect(await db.select(db.directMessages).get(), isEmpty);
      expect(await db.select(db.conversations).get(), isEmpty);
    });
  });
}
