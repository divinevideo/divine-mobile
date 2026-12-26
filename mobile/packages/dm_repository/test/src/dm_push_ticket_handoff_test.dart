// ABOUTME: Tests the hidden handoff of DM push tickets to existing contacts and
// ABOUTME: followed accounts: who gets one, in what order, how often, and how.

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show NIP17SendResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip44/nip44_v2.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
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

class _MockMessageService extends Mock implements NIP17MessageService {}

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

/// An outgoing queue whose next read of [failing] waits for [release], then
/// throws: a database error, or [programmingError] when set.
class _FailingReadOutgoingDao extends OutgoingDmsDao {
  _FailingReadOutgoingDao(super.attachedDatabase);

  String? failing;
  final release = Completer<void>();
  Error? programmingError;

  @override
  Future<OutgoingDm?> getById(String id) async {
    if (id != failing) return super.getById(id);
    failing = null;
    await release.future;
    final error = programmingError;
    if (error != null) throw error;
    throw Exception('database is locked');
  }
}

// Throwaway test-only keys; they sign nothing outside this file.
final String _ownerSecret = '1' * 64;
final String _peerSecret = '3' * 64;
final String _owner = getPublicKey(_ownerSecret);
final String _peer = getPublicKey(_peerSecret);
final String _secondSecret = '6' * 64;
final String _second = getPublicKey(_secondSecret);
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
    late bool listSettled;

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      hidden = <String>{};
      followed = <DmFollowedPeer>[];
      mayIssue = true;
      listSettled = true;
      now = 100 * _day;
      tickets = DmPushTickets(
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => hidden,
        follows: (_, peer) => followed?.any((follow) => follow.pubkey == peer),
        settledFollows: (_, peer) => listSettled
            ? followed?.any((follow) => follow.pubkey == peer)
            : null,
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

      test('plans nothing, as an incomplete answer, while the block list is '
          'unknown', () async {
        await conversationWith(_key(11), at: 100);
        followed = [(pubkey: _key(10), mutual: true)];
        hidden = null;

        final plan = await tickets.planHandoffs(owner);

        expect(plan.targets, isEmpty);
        expect(plan.complete, isFalse);
      });

      test('an account whose follow list is unknown, such as one with no '
          'contact list on any relay, still hands its ticket to the people '
          'it writes to', () async {
        await conversationWith(_key(11), at: 100);
        await conversationWith(_key(12), at: 200, sent: false);
        followed = null;

        final plan = await tickets.planHandoffs(owner);

        expect(plan.targets, equals([(peer: _key(11), resend: false)]));
        expect(plan.complete, isFalse);
        followed = [(pubkey: _key(10), mutual: true)];
        expect((await tickets.planHandoffs(owner)).complete, isTrue);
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
          await tickets.recordHandoffQueued(owner, target.peer, ticket);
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
          );
        }

        now = handedAt + 400 * _day;
        final done = await tickets.planHandoffs(owner);
        expect(done.targets, isEmpty);
        expect(done.nextDueAt, isNull);
      });

      test(
        'a peer capable when the ticket reached them gets no resend',
        () async {
          final peer = _key(10);
          followed = [(pubkey: peer, mutual: false)];
          await db.dmPushTicketsDao.markHandoffCapable(
            ownerPubkey: owner,
            peerPubkey: peer,
            capableAt: now - 1,
          );
          await handedOver(peer, at: now);

          now += 7 * _day;

          final plan = await tickets.planHandoffs(owner);
          expect(plan.targets, isEmpty);
          expect(plan.nextDueAt, isNull);
        },
      );

      test('a peer found capable only after the ticket reached them still '
          'gets a resend: an older build may have dropped it', () async {
        final peer = _key(10);
        followed = [(pubkey: peer, mutual: false)];
        await handedOver(peer, at: now);
        await db.dmPushTicketsDao.markHandoffCapable(
          ownerPubkey: owner,
          peerPubkey: peer,
          capableAt: now + _day,
        );

        now += 7 * _day;

        final plan = await tickets.planHandoffs(owner);
        expect(plan.targets, equals([(peer: peer, resend: true)]));
      });

      test('a first handoff that never arrives is sent again after 7, 30 '
          'and 90 days, then never, and spends no budget in between', () async {
        final peer = _key(10);
        final other = _key(11);
        followed = [
          (pubkey: peer, mutual: true),
          (pubkey: other, mutual: false),
        ];
        final queuedAt = now;
        final ticket = (await tickets.ticketFor(owner, peer))!;
        await tickets.recordHandoffQueued(owner, peer, ticket);
        // Its queue row was dropped after failing; nothing is in flight.

        now = queuedAt + _day;
        final waiting = await tickets.planHandoffs(owner);
        expect(waiting.targets, equals([(peer: other, resend: false)]));
        expect(waiting.nextDueAt, equals(queuedAt + 7 * _day));

        for (final days in [7, 30, 90]) {
          now = queuedAt + days * _day - 1;
          expect(await planned(), isNot(contains(peer)), reason: 'day $days');
          now = queuedAt + days * _day;
          final due = await tickets.planHandoffs(owner);
          expect(due.targets.first, equals((peer: peer, resend: true)));
          await tickets.recordHandoffQueued(owner, peer, ticket);
        }

        now = queuedAt + 400 * _day;
        expect(await planned(), isNot(contains(peer)));
        final row = await db.dmPushTicketsDao.handoffFor(
          ownerPubkey: owner,
          peerPubkey: peer,
        );
        expect(row!.resends, equals(3));
        expect(row.firstQueuedAt, equals(queuedAt));
      });

      test("another device's resend, read back before its first handoff, "
          'is counted, so this device sends no second one', () async {
        final peer = _key(10);
        followed = [(pubkey: peer, mutual: false)];
        final handedAt = now - 8 * _day;
        Event selfCopy(int at) => Event(
          owner,
          EventKind.appSpecificData,
          [
            ['p', peer],
            ['d', DmPushTickets.handoffDTag],
            ['dm_push_ticket', _ticket],
          ],
          '',
          createdAt: at,
        );
        for (final at in [handedAt + 7 * _day, handedAt]) {
          await tickets.ingestRumor(owner, selfCopy(at), outgoing: true);
        }

        final plan = await tickets.planHandoffs(owner);
        expect(plan.targets, isEmpty);
        expect(plan.nextDueAt, equals(handedAt + 30 * _day));
      });
    });

    group('rollbacks and unknowns', () {
      Future<List<DmPushTicketRow>> issuedTo(String peer) =>
          db.dmPushTicketsDao.issuedTo(ownerPubkey: owner, peerPubkey: peer);
      Future<List<String>> deferred() =>
          db.dmPushTicketsDao.deferredRevocationChecks(owner);

      test('a handed-over contact missing from two confirmed follow lists in '
          'a row loses the ticket unless they still qualify', () async {
        final rolledBack = _key(10);
        final messaged = _key(11);
        final stillFollowed = _key(12);
        for (final peer in [rolledBack, messaged, stillFollowed]) {
          await handedOver(peer, at: now);
        }
        await conversationWith(messaged, at: now);
        followed = [(pubkey: stillFollowed, mutual: false)];

        await tickets.sweepUnfollowedHandoffs(owner, [stillFollowed]);
        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);

        await tickets.sweepUnfollowedHandoffs(owner, [stillFollowed]);
        expect(await issuedTo(rolledBack), isEmpty);
        expect(await issuedTo(messaged), hasLength(1));
        expect(await issuedTo(stillFollowed), hasLength(1));
        expect(await db.dmPushTicketsDao.revokedHashes(owner), hasLength(1));
      });

      test('a contact back in the next confirmed list starts the count '
          'over', () async {
        final peer = _key(10);
        await handedOver(peer, at: now);

        await tickets.sweepUnfollowedHandoffs(owner, const []);
        await tickets.sweepUnfollowedHandoffs(owner, [peer]);
        await tickets.sweepUnfollowedHandoffs(owner, const []);

        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);
      });

      test('a removal judged while the follow list is unsettled waits, and is '
          'made on the first settled list', () async {
        final unfollowed = _key(10);
        final stillFollowed = _key(11);
        for (final peer in [unfollowed, stillFollowed]) {
          await handedOver(peer, at: now);
        }
        // A cache-only or partial answer: no relay settled the list.
        listSettled = false;
        followed = [(pubkey: stillFollowed, mutual: false)];

        for (final peer in [unfollowed, stillFollowed]) {
          await tickets.revokeUnlessQualified(owner, peer);
        }
        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);
        expect(await deferred(), unorderedEquals([unfollowed, stillFollowed]));

        // Still unsettled: the checks keep waiting.
        await tickets.recheckDeferredRevocations(owner);
        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);
        expect(await deferred(), unorderedEquals([unfollowed, stillFollowed]));

        listSettled = true;
        await tickets.recheckDeferredRevocations(owner);

        expect(await issuedTo(unfollowed), isEmpty);
        expect(await issuedTo(stillFollowed), hasLength(1));
        expect(await deferred(), isEmpty);
      });

      test('a removal judged on one settled list revokes a contact it does '
          'not have, and keeps one it has', () async {
        final removed = _key(10);
        final stillFollowed = _key(11);
        for (final peer in [removed, stillFollowed]) {
          await tickets.ticketFor(owner, peer);
        }
        followed = [(pubkey: stillFollowed, mutual: false)];

        for (final peer in [removed, stillFollowed]) {
          await tickets.revokeUnlessQualified(owner, peer);
        }

        expect(await issuedTo(removed), isEmpty);
        expect(await issuedTo(stillFollowed), hasLength(1));
        expect(await db.dmPushTicketsDao.revokedHashes(owner), hasLength(1));
        expect(await deferred(), isEmpty);
      });

      test('a sweep handed two settled lists waits when the live list is no '
          'longer settled', () async {
        final peer = _key(10);
        await handedOver(peer, at: now);
        listSettled = false;
        await tickets.revokeUnlessQualified(owner, peer);
        expect(await deferred(), equals([peer]));

        // The sweep is given a settled list while the live one is not: it
        // judges on the live one, and waits.
        await tickets.sweepUnfollowedHandoffs(owner, const []);
        await tickets.sweepUnfollowedHandoffs(owner, [_key(12)]);
        expect(await issuedTo(peer), hasLength(1));
        expect(await deferred(), equals([peer]));
      });

      test('a follow that rolled back waits for a settled list, then '
          'revokes on it', () async {
        final stranger = _key(10);
        await handedOver(stranger, at: now);
        // The rollback is judged while its edit is still pending.
        listSettled = false;

        await tickets.revokeAfterFollowRollback(owner, stranger);
        expect(await issuedTo(stranger), hasLength(1));
        expect(await deferred(), equals([stranger]));

        listSettled = true;
        await tickets.recheckDeferredRevocations(owner);

        expect(await issuedTo(stranger), isEmpty);
        expect(await deferred(), isEmpty);
      });

      test('a follow that rolled back keeps the ticket of a contact the '
          'settled list shows as followed, or one the account wrote '
          'to', () async {
        final followedElsewhere = _key(10);
        final messaged = _key(11);
        for (final peer in [followedElsewhere, messaged]) {
          await handedOver(peer, at: now);
        }
        await conversationWith(messaged, at: now);
        listSettled = false;
        for (final peer in [followedElsewhere, messaged]) {
          await tickets.revokeAfterFollowRollback(owner, peer);
        }

        // Another device followed them: the relay's list has them.
        listSettled = true;
        followed = [(pubkey: followedElsewhere, mutual: false)];
        await tickets.recheckDeferredRevocations(owner);

        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);
        expect(await deferred(), isEmpty);
      });

      test('a committed unfollow judged while the block list is unknown '
          'revokes as soon as it can be judged', () async {
        final peer = _key(10);
        await handedOver(peer, at: now);
        hidden = null;

        await tickets.revokeUnlessQualified(owner, peer, followed: false);
        expect(await issuedTo(peer), hasLength(1));
        expect(await deferred(), equals([peer]));

        hidden = {};
        await tickets.recheckDeferredRevocations(owner);
        expect(await issuedTo(peer), isEmpty);
      });

      test('a recheck waits for the sweep running before it', () async {
        final peers = [_key(10), _key(11)];
        for (final peer in peers) {
          await handedOver(peer, at: now);
        }
        listSettled = false;
        for (final peer in peers) {
          await tickets.revokeUnlessQualified(owner, peer);
        }
        final judged = <String>[];
        final ordered = DmPushTickets(
          dao: db.dmPushTicketsDao,
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          hiddenPeers: (_) => hidden,
          settledFollows: (_, peer) {
            judged.add(peer);
            return false;
          },
          mayIssue: (_) async => true,
          nowSeconds: () => now,
        );
        await ordered.sweepUnfollowedHandoffs(owner, const []);

        await Future.wait([
          ordered.sweepUnfollowedHandoffs(owner, [_key(14)]),
          ordered.recheckDeferredRevocations(owner),
        ]);

        // The sweep revoked both and cleared their checks, so the recheck
        // found none waiting: each contact was judged once.
        expect(judged, unorderedEquals(peers));
        expect(await db.dmPushTicketsDao.revokedHashes(owner), hasLength(2));
      });

      test('a new session never completes a count an earlier one '
          'started', () async {
        final peer = _key(10);
        await handedOver(peer, at: now);

        await tickets.sweepUnfollowedHandoffs(owner, const []);
        tickets.resetUnfollowSweeps();
        await tickets.sweepUnfollowedHandoffs(owner, const []);

        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);
      });

      test('a committed unfollow revokes at once, even while the follow list '
          'is not known', () async {
        final peer = _key(10);
        await handedOver(peer, at: now);
        followed = null;

        await tickets.revokeUnlessQualified(owner, peer);
        expect(await db.dmPushTicketsDao.revokedHashes(owner), isEmpty);

        await tickets.revokeUnlessQualified(owner, peer, followed: false);
        expect(await db.dmPushTicketsDao.revokedHashes(owner), hasLength(1));
      });

      test('the resend schedule and the stored cap agree', () {
        expect(
          DmPushTickets.handoffResendDelays,
          hasLength(DmPushTicketsDao.maxHandoffResends),
        );
      });

      test('a queued handoff is neither due nor not due while the block list '
          'is unknown', () async {
        final peer = _key(10);
        followed = [(pubkey: peer, mutual: false)];
        final ticket = (await tickets.ticketFor(owner, peer))!;

        hidden = null;
        expect(await tickets.handoffStillDue(owner, peer, ticket), isNull);
        hidden = {};
        expect(await tickets.handoffStillDue(owner, peer, ticket), isTrue);
        hidden = {peer};
        expect(await tickets.handoffStillDue(owner, peer, ticket), isFalse);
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
    late bool? handoffsOn;
    late Set<String>? hidden;
    late List<DmFollowedPeer> followed;
    late _MockNostrClient client;
    late List<Event> published;
    late bool relayAccepts;
    late DmRepository repository;
    late _MockNotifyClient notifyClient;
    late int? fixedNow;
    late Map<String, Completer<void>> issueGates;
    late Completer<void>? holdPublish;
    late StreamController<void> hiddenChanges;
    late bool followsKnown;
    late void Function()? onRecipientWrapBuild;
    late void Function()? onOwnWrapBuild;

    setUp(() {
      hiddenChanges = StreamController<void>.broadcast();
      followsKnown = true;
      db = AppDatabase.test(NativeDatabase.memory());
      alertsOn = true;
      handoffsOn = true;
      hidden = {};
      followed = [];
      relayAccepts = true;
      published = [];
      fixedNow = null;
      issueGates = {};
      holdPublish = null;
      onRecipientWrapBuild = null;
      onOwnWrapBuild = null;
      tickets = DmPushTickets(
        notifyUrl: Uri.parse('https://relay.example.com/notify'),
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: (_) => hidden,
        hiddenChanges: hiddenChanges.stream,
        follows: (_, peer) => followed.any((follow) => follow.pubkey == peer),
        followedPeers: (_) => followsKnown ? followed : null,
        mayIssue: (owner) async {
          final gate = issueGates[owner];
          if (gate != null) await gate.future;
          return alertsOn;
        },
        nowSeconds: () => fixedNow ?? _realNow(),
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
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        final held = holdPublish;
        if (held != null) await held.future;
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
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishSuccess(event: event);
      });
      // The Divine relay's own OK for an alert request: never heard here, so
      // a kept request stays on record for the test to see.
      when(
        () => client.watchRelayAcceptance(
          any(),
          relayUrl: any(named: 'relayUrl'),
          within: any(named: 'within'),
        ),
      ).thenAnswer((_) => Completer<bool>().future);
      notifyClient = _MockNotifyClient();
      when(
        () => notifyClient.send(
          url: any(named: 'url'),
          body: any(named: 'body'),
          authorization: any(named: 'authorization'),
        ),
      ).thenAnswer((_) async => DmNotifyOutcome.accepted);
      repository = DmRepository(
        nostrClient: client,
        messageService: NIP17MessageService(
          signer: LocalNostrSigner(_ownerSecret),
          senderPublicKey: _owner,
          nostrService: client,
          giftWrapBuilder: (nostr, rumor, receiver) {
            if (receiver == _peer) onRecipientWrapBuild?.call();
            if (receiver == _owner) onOwnWrapBuild?.call();
            return GiftWrapUtil.getGiftWrapEvent(nostr, rumor, receiver);
          },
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
        environment: 'test',
      );
    });

    tearDown(() async {
      await repository.stopListening();
      await hiddenChanges.close();
      await db.close();
    });

    NIP17MessageService serviceFor(String secret) => NIP17MessageService(
      signer: LocalNostrSigner(secret),
      senderPublicKey: getPublicKey(secret),
      nostrService: client,
    );

    /// A handoff to [_peer] a previous session left in the queue, in
    /// [status], charged [retries] failed attempts.
    /// Starts capturing log lines for this test; [loggedLines] reads them.
    /// The capture is process-wide, so it is cleared again afterwards.
    Future<void> captureLogs() async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);
    }

    /// The messages logged since [captureLogs].
    List<String> loggedLines() => [
      for (final entry in LogCaptureService().getRecentLogs()) entry.message,
    ];

    Future<OutgoingDm> queuedHandoff({
      OutgoingWrapStatus status = OutgoingWrapStatus.pending,
      int retries = 0,
      String? environment,
    }) async {
      final ticket = (await tickets.ticketFor(_owner, _peer))!;
      final rumor = serviceFor(_ownerSecret).buildRumor(
        recipientPubkey: _peer,
        content: '',
        eventKind: EventKind.appSpecificData,
        additionalTags: [
          ['d', DmPushTickets.handoffDTag],
          tickets.ticketTag(ticket),
        ],
      );
      final dao = db.outgoingDmsDao;
      await dao.enqueue(
        OutgoingDm(
          id: rumor.id,
          conversationId: DmPushTickets.handoffQueueConversationId(_peer),
          recipientPubkey: _peer,
          content: '',
          createdAt: rumor.createdAt,
          rumorEventJson: jsonEncode(rumor.toJson()),
          messageKind: rumor.kind,
          recipientWrapStatus: OutgoingWrapStatus.pending,
          selfWrapStatus: OutgoingWrapStatus.pending,
          queuedAt: DateTime.now(),
          ownerPubkey: _owner,
          environment: environment,
          skipNip04Fallback: true,
        ),
      );
      await tickets.recordHandoffQueued(_owner, _peer, ticket);
      if (status == OutgoingWrapStatus.failed) {
        await dao.markRecipientWrapStatus(id: rumor.id, status: status);
        await dao.markSelfWrapStatus(id: rumor.id, status: status);
      }
      for (var i = 0; i < retries; i++) {
        await dao.incrementRetry(rumor.id);
      }
      return (await dao.getById(rumor.id))!;
    }

    test('a delivered handoff holds its self-copy until eligibility is known '
        'and stops it when disabled', () async {
      final row = await queuedHandoff();
      final dao = db.outgoingDmsDao;
      await dao.markRecipientWrapStatus(
        id: row.id,
        status: OutgoingWrapStatus.sent,
      );
      await dao.markSelfWrapStatus(
        id: row.id,
        status: OutgoingWrapStatus.failed,
      );
      final before = (await dao.getById(row.id))!;
      handoffsOn = null;

      final waiting = await repository.recoverSelfWrap(rumorId: row.id);

      expect(waiting.queuedRumorId, row.id);
      expect(await dao.getById(row.id), before);
      handoffsOn = false;
      final stopped = await repository.recoverSelfWrap(rumorId: row.id);
      expect(stopped.blocked, isTrue);
      final kept = (await dao.getById(row.id))!;
      expect(kept.recipientWrapStatus, OutgoingWrapStatus.sent);
      expect(kept.selfWrapStatus, OutgoingWrapStatus.blocked);
      expect(kept.rumorEventJson, before.rumorEventJson);
      expect(kept.retryCount, before.retryCount);
      expect(published, isEmpty);
    });

    test('hiding the contact stops a handoff self-copy in flight', () async {
      followed = [(pubkey: _peer, mutual: true)];
      final row = await queuedHandoff();
      final dao = db.outgoingDmsDao;
      await dao.markRecipientWrapStatus(
        id: row.id,
        status: OutgoingWrapStatus.sent,
      );
      await dao.markSelfWrapStatus(
        id: row.id,
        status: OutgoingWrapStatus.failed,
      );
      var built = false;
      onOwnWrapBuild = () {
        built = true;
        hidden = {_peer};
      };

      final result = await repository.recoverSelfWrap(rumorId: row.id);

      expect(built, isTrue);
      expect(published, isEmpty);
      expect(result.blocked, isTrue);
      final kept = (await dao.getById(row.id))!;
      expect(kept.selfWrapStatus, OutgoingWrapStatus.blocked);
      expect(kept.recipientWrapStatus, OutgoingWrapStatus.sent);
      expect(kept.retryCount, row.retryCount);
    });

    /// A repository over the same store whose message service answers at
    /// once, without the gift-wrap build isolate a fake clock cannot drive.
    /// Each rumor it is asked to send is added to [sent].
    DmRepository instantTransport(List<Event> sent) {
      final service = _MockMessageService();
      when(
        () => service.buildRumor(
          recipientPubkey: any(named: 'recipientPubkey'),
          content: any(named: 'content'),
          eventKind: any(named: 'eventKind'),
          additionalTags: any(named: 'additionalTags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) {
        final named = invocation.namedArguments;
        return serviceFor(_ownerSecret).buildRumor(
          recipientPubkey: named[#recipientPubkey] as String,
          content: named[#content] as String,
          eventKind: named[#eventKind] as int,
          additionalTags: named[#additionalTags] as List<List<String>>,
          createdAt: named[#createdAt] as int?,
        );
      });
      when(
        () => service.sendRumor(
          sessionRefusal: any(named: 'sessionRefusal'),
          rumorEvent: any(named: 'rumorEvent'),
          recipientPubkey: any(named: 'recipientPubkey'),
          targetRelays: any(named: 'targetRelays'),
          selfWrapTargetRelays: any(named: 'selfWrapTargetRelays'),
          awaitRecipientOk: any(named: 'awaitRecipientOk'),
          recipientWrap: any(named: 'recipientWrap'),
          publishRefusal: any(named: 'publishRefusal'),
          recipientNotify: any(named: 'recipientNotify'),
          recipientWrapNotifyRequest: any(named: 'recipientWrapNotifyRequest'),
          notifyRelayUrl: any(named: 'notifyRelayUrl'),
          onRecipientNotify: any(named: 'onRecipientNotify'),
          selfWrapOnSoftUnconfirmed: any(named: 'selfWrapOnSoftUnconfirmed'),
          onSelfWrapDue: any(named: 'onSelfWrapDue'),
        ),
      ).thenAnswer((invocation) async {
        final rumor = invocation.namedArguments[#rumorEvent] as Event;
        sent.add(rumor);
        return NIP17SendResult.success(
          rumorEventId: rumor.id,
          messageEventId: 'w' * 64,
          recipientPubkey:
              invocation.namedArguments[#recipientPubkey] as String,
        );
      });
      final instant = DmRepository(
        nostrClient: client,
        messageService: service,
        directMessagesDao: DirectMessagesDao(db),
        conversationsDao: ConversationsDao(db),
        outgoingDmsDao: OutgoingDmsDao(db),
        userPubkey: _owner,
        signer: LocalNostrSigner(_ownerSecret),
        pushTickets: tickets,
        ticketHandoffsEnabled: () => handoffsOn,
      );
      addTearDown(instant.stopListening);
      return instant;
    }

    Stream<int> deliveredHandoffs() => db
        .select(db.dmPushTicketHandoffs)
        .watch()
        .map((rows) => rows.where((row) => row.deliveredAt != null).length);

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
            ['dm_push_ticket', issued, 'https://relay.example.com/notify'],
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
          notifyUrl: 'https://relay.example.com/notify',
          ticket: _ticket,
          updatedAt: _realNow(),
        );
        followed = [(pubkey: _peer, mutual: true)];

        expect(await handOff(), equals(1));

        expect(wrapsTo(_peer), hasLength(1));
        expect(await db.select(db.dmNotifyRequests).get(), isEmpty);

        // Positive control: a message to the same peer in the same fixture
        // does keep an alert request, so the absence above is the handoff's.
        final message = await repository.sendMessage(
          recipientPubkey: _peer,
          content: 'hi',
        );
        expect(message.success, isTrue);
        expect(await db.select(db.dmNotifyRequests).get(), hasLength(1));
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
        await tickets.revokeUnlessQualified(_owner, _peer, followed: false);
        expect(
          await db.dmPushTicketsDao.issuedTo(
            ownerPubkey: _owner,
            peerPubkey: _peer,
          ),
          isEmpty,
        );
      });

      test('a handoff that failed every attempt is dropped, and its ticket is '
          'sent again only when the resend schedule says so', () async {
        followed = [(pubkey: _peer, mutual: false)];
        final start = _realNow();
        fixedNow = start;
        await queuedHandoff(
          status: OutgoingWrapStatus.failed,
          retries: DmRepository.maxHandoffAttempts,
        );

        expect(await handOff(), equals(0));
        expect(await db.select(db.outgoingDms).get(), isEmpty);

        fixedNow = start + 7 * _day - 1;
        expect(await handOff(), equals(0));

        fixedNow = start + 7 * _day;
        expect(await handOff(), equals(1));
        expect(wrapsTo(_peer), hasLength(1));
        final state = await db.dmPushTicketsDao.handoffFor(
          ownerPubkey: _owner,
          peerPubkey: _peer,
        );
        expect(state!.resends, equals(1));
        expect(state.deliveredAt, isNotNull);
      });

      test('logs, by count only, a handoff dropped after every attempt '
          'failed', () async {
        await captureLogs();
        followed = [(pubkey: _peer, mutual: false)];
        await queuedHandoff(
          status: OutgoingWrapStatus.failed,
          retries: DmRepository.maxHandoffAttempts,
        );

        expect(await handOff(), equals(0));

        expect(await db.select(db.outgoingDms).get(), isEmpty);
        expect(
          loggedLines(),
          contains(
            'Dropped a DM push ticket handoff after '
            '${DmRepository.maxHandoffAttempts} failed attempts',
          ),
        );
      });

      test('a handoff with attempts left stays queued for the retry '
          'sweep', () async {
        followed = [(pubkey: _peer, mutual: false)];
        final row = await queuedHandoff(
          status: OutgoingWrapStatus.failed,
          retries: DmRepository.maxHandoffAttempts - 1,
        );

        expect(await handOff(), equals(0));

        expect(await db.outgoingDmsDao.getById(row.id), isNotNull);
        expect(published, isEmpty);
      });

      test('does not resume a handoff queued in another environment', () async {
        followed = [(pubkey: _peer, mutual: false)];
        final row = await queuedHandoff(environment: 'other');

        expect(await handOff(), 0);

        expect(published, isEmpty);
        expect(await db.outgoingDmsDao.getById(row.id), row);
      });

      test(
        'drops a handoff when the contact is blocked during signing',
        () async {
          followed = [(pubkey: _peer, mutual: false)];
          final row = await queuedHandoff();
          onRecipientWrapBuild = () => hidden = {_peer};

          final result = await repository.recoverFullSend(rumorId: row.id);

          expect(result.blocked, isTrue);
          expect(published, isEmpty);
          expect(await db.outgoingDmsDao.getById(row.id), isNull);
        },
      );

      test(
        'logs a handoff dropped because the send policy refuses it',
        () async {
          await captureLogs();
          followed = [(pubkey: _peer, mutual: false)];
          final row = await queuedHandoff();
          onRecipientWrapBuild = () => hidden = {_peer};

          final result = await repository.recoverFullSend(rumorId: row.id);

          expect(result.blocked, isTrue);
          expect(await db.outgoingDmsDao.getById(row.id), isNull);
          expect(
            loggedLines(),
            contains(
              'Dropped a DM push ticket handoff the send policy refuses',
            ),
          );
        },
      );

      test('drops a queued handoff it cannot read, logging the read error by '
          'type only', () async {
        await captureLogs();
        followed = [(pubkey: _peer, mutual: false)];
        final row = await queuedHandoff();
        final ticket = (await tickets.ticketFor(_owner, _peer))!;
        // Cut short, the rumor still quotes the ticket, and so does the
        // FormatException a parse of it throws.
        await (db.update(db.outgoingDms)..where((t) => t.id.equals(row.id)))
            .write(OutgoingDmsCompanion(rumorEventJson: Value('["$ticket"')));

        final result = await repository.recoverFullSend(rumorId: row.id);

        expect(result.success, isFalse);
        expect(published, isEmpty);
        expect(await db.outgoingDmsDao.getById(row.id), isNull);
        expect(
          loggedLines(),
          contains(
            'Dropped an unreadable DM push ticket handoff: FormatException',
          ),
        );
        expect(loggedLines().join('\n'), isNot(contains(ticket)));
      });

      test('a queued handoff is kept, unsent, while the switch or the block '
          'list is not known yet', () async {
        followed = [(pubkey: _peer, mutual: false)];
        final row = await queuedHandoff(status: OutgoingWrapStatus.failed);

        handoffsOn = null;
        final flagUnknown = await repository.recoverFullSend(rumorId: row.id);
        handoffsOn = true;
        hidden = null;
        final blocksUnknown = await repository.recoverFullSend(rumorId: row.id);

        for (final result in [flagUnknown, blocksUnknown]) {
          expect(result.success, isFalse);
          expect(result.retryablePending, isTrue);
        }
        expect(published, isEmpty);
        expect(await db.outgoingDmsDao.getById(row.id), isNotNull);

        hidden = {};
        final known = await repository.recoverFullSend(rumorId: row.id);
        expect(known.success, isTrue);
        expect(wrapsTo(_peer), hasLength(1));
        expect(await db.outgoingDmsDao.getById(row.id), isNull);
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

      test('a delivered handoff keeps an own copy no relay answered, and its '
          'retry sends that copy again (#11524)', () async {
        followed = [(pubkey: _peer, mutual: false)];
        final ownCopies = <Event>[];
        var ownCopyAnswered = false;
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
            diagnosticTag: any(named: 'diagnosticTag'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          final ownCopy = _addressedTo(event, _owner);
          if (ownCopy) ownCopies.add(event);
          final answered = !ownCopy || ownCopyAnswered;
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: answered ? const ['wss://r'] : const [],
            rejectedBy: const {},
            noResponseFrom: answered ? const [] : const ['wss://r'],
          );
        });

        expect(await handOff(), equals(1));

        final queued = (await db.select(db.outgoingDms).get()).single;
        final row = (await db.outgoingDmsDao.getById(queued.id))!;
        expect(row.recipientWrapStatus, OutgoingWrapStatus.sent);
        expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
        final kept = ownCopies.single;
        expect(row.unconfirmedSelfWrapJson, isNotNull);
        expect(
          Event.fromJson(
            jsonDecode(row.unconfirmedSelfWrapJson!) as Map<String, dynamic>,
          ).id,
          kept.id,
        );

        ownCopyAnswered = true;
        final retried = await repository.recoverSelfWrap(rumorId: row.id);

        expect(retried.success, isTrue);
        expect(ownCopies.map((copy) => copy.id), [kept.id, kept.id]);
        expect(await db.select(db.outgoingDms).get(), isEmpty);
      });
    });

    group('delivery tail', () {
      final other = getPublicKey('5' * 64);
      late OutgoingDm left;
      late _FailingReadOutgoingDao queue;
      late List<({Object error, String site})> reported;
      late DmRepository failing;

      setUp(() async {
        followed = [
          (pubkey: _peer, mutual: false),
          (pubkey: other, mutual: false),
        ];
        left = await queuedHandoff();
        queue = _FailingReadOutgoingDao(db)..failing = left.id;
        reported = [];
        failing = DmRepository(
          nostrClient: client,
          messageService: serviceFor(_ownerSecret),
          directMessagesDao: DirectMessagesDao(db),
          conversationsDao: ConversationsDao(db),
          outgoingDmsDao: queue,
          userPubkey: _owner,
          signer: LocalNostrSigner(_ownerSecret),
          pushTickets: tickets,
          ticketHandoffsEnabled: () => handoffsOn,
          errorReporter: (error, stackTrace, {required site}) =>
              reported.add((error: error, site: site)),
        );
      });

      tearDown(() => failing.stopListening());

      /// Hands tickets over while a retry is recovering the handoff an
      /// earlier session left, so that handoff's delivery joins the recovery,
      /// which then fails with [thrown].
      Future<void> handOffBehindFailingRecovery(Matcher thrown) async {
        final recovery = failing.recoverFullSend(rumorId: left.id);
        expect(await failing.handOffTickets(_owner), equals(1));
        queue.release.complete();
        await expectLater(recovery, throwsA(thrown));
        await failing.ticketHandoffsIdle;
      }

      test('a handoff whose delivery throws neither escapes nor holds up the '
          'next handoff', () async {
        await handOffBehindFailingRecovery(isA<Exception>());

        expect(wrapsTo(other), hasLength(1));
        expect(
          reported,
          isEmpty,
          reason: 'a database error is expected, not a defect',
        );
      });

      test('a programming error there is reported by its type alone', () async {
        final ticket = (await tickets.ticketFor(_owner, _peer))!;
        queue.programmingError = StateError('broke on $ticket');

        await handOffBehindFailingRecovery(isA<StateError>());

        expect(reported, hasLength(1));
        expect(
          reported.single.site,
          equals(DmRepositoryReportableSites.backgroundDeliveryUnexpectedThrow),
        );
        expect(reported.single.error, isA<StateError>());
        expect(reported.single.error.toString(), contains('StateError'));
        expect(reported.single.error.toString(), isNot(contains(ticket)));
        expect(wrapsTo(other), hasLength(1));
      });
    });

    group('stop and restart', () {
      test('a delivery the stopped session left running does not hold up the '
          "restarted session's", () async {
        final other = getPublicKey('5' * 64);
        followed = [(pubkey: _peer, mutual: true)];
        final held = Completer<void>();
        holdPublish = held;
        expect(await repository.handOffTickets(_owner), equals(1));
        await pumpEventQueue();

        await repository.stopListening();
        holdPublish = null;
        followed = [
          (pubkey: other, mutual: true),
          (pubkey: _peer, mutual: true),
        ];
        expect(await repository.handOffTickets(_owner), equals(1));
        await repository.ticketHandoffsIdle;

        expect(wrapsTo(other), hasLength(1));
        expect(wrapsTo(_peer), isEmpty);
        held.complete();
        await pumpEventQueue();
      });
    });

    group('account switch', () {
      void switchToSecond() => repository.setCredentials(
        userPubkey: _second,
        signer: LocalNostrSigner(_secondSecret),
        messageService: serviceFor(_secondSecret),
      );

      Future<String> authorOf(Event wrap) async =>
          (await _open(wrap, _peerSecret))['pubkey'] as String;

      test('a run for the next account is its own, not the previous '
          "account's", () async {
        followed = [(pubkey: _peer, mutual: true)];
        final gate = Completer<void>();
        issueGates[_owner] = gate;
        final previous = repository.handOffTickets(_owner);
        await pumpEventQueue();

        switchToSecond();
        final next = repository.handOffTickets(_second);

        expect(await next, equals(1));
        gate.complete();
        expect(await previous, equals(0));
        await repository.ticketHandoffsIdle;
        final wraps = wrapsTo(_peer).toList();
        expect(wraps, hasLength(1));
        expect(await authorOf(wraps.single), equals(_second));
      });

      test('a delivery the previous account left running neither holds up '
          "nor drops the next account's", () async {
        followed = [(pubkey: _peer, mutual: true)];
        final held = Completer<void>();
        holdPublish = held;
        expect(await repository.handOffTickets(_owner), equals(1));
        await pumpEventQueue();

        switchToSecond();
        holdPublish = null;
        expect(await repository.handOffTickets(_second), equals(1));
        await repository.ticketHandoffsIdle;

        final wraps = wrapsTo(_peer).toList();
        expect(wraps, hasLength(1));
        expect(await authorOf(wraps.single), equals(_second));
        held.complete();
        await pumpEventQueue();
      });
    });

    group('triggers', () {
      test('turning DM alerts on starts a run', () async {
        final gates = StreamController<void>.broadcast();
        addTearDown(gates.close);
        followed = [(pubkey: _peer, mutual: true)];
        alertsOn = false;

        repository.startTicketHandoffs(_owner, gateChanges: gates.stream);
        await pumpEventQueue();
        await repository.ticketHandoffsIdle;
        expect(published, isEmpty);

        alertsOn = true;
        gates.add(null);

        await expectLater(deliveredHandoffs(), emitsThrough(1));
        await repository.ticketHandoffsIdle;
        expect(wrapsTo(_peer), hasLength(1));
      });

      test('with the switch off the conversation list is not watched, and '
          'turning it on starts the watch and a run', () async {
        final gates = StreamController<void>.broadcast();
        addTearDown(gates.close);
        followed = [(pubkey: _peer, mutual: true)];
        handoffsOn = false;

        repository.startTicketHandoffs(_owner, gateChanges: gates.stream);
        await pumpEventQueue();
        await repository.ticketHandoffsIdle;
        expect(repository.watchesConversationsForHandoffs, isFalse);
        expect(published, isEmpty);

        handoffsOn = true;
        gates.add(null);

        await expectLater(deliveredHandoffs(), emitsThrough(1));
        await repository.ticketHandoffsIdle;
        expect(repository.watchesConversationsForHandoffs, isTrue);
        expect(wrapsTo(_peer), hasLength(1));

        handoffsOn = false;
        gates.add(null);
        await pumpEventQueue();
        expect(repository.watchesConversationsForHandoffs, isFalse);
      });

      test('a follow list that settles after a publish starts a run', () async {
        final settled = StreamController<void>.broadcast();
        addTearDown(settled.close);
        followed = [(pubkey: _peer, mutual: true)];
        followsKnown = false;

        repository.startTicketHandoffs(_owner, followChanges: settled.stream);
        await pumpEventQueue();
        await repository.ticketHandoffsIdle;
        expect(published, isEmpty);

        // The publish finished: the list did not change, but it settled.
        followsKnown = true;
        settled.add(null);

        await expectLater(deliveredHandoffs(), emitsThrough(1));
        await repository.ticketHandoffsIdle;
        expect(wrapsTo(_peer), hasLength(1));
      });

      test('a run that cannot tell keeps the rerun a resend needs', () {
        fakeAsync((async) {
          final sent = <Event>[];
          final instant = instantTransport(sent);
          final gates = StreamController<void>.broadcast(sync: true);
          addTearDown(gates.close);
          followed = [(pubkey: _peer, mutual: false)];
          final start = _realNow();
          fixedNow = start;
          final handedAt = start - 7 * _day + 120;
          unawaited(
            tickets.ticketFor(_owner, _peer).then((ticket) async {
              final hash = DmPushTickets.hashOf(ticket!);
              await db.dmPushTicketsDao.recordHandoffQueued(
                ownerPubkey: _owner,
                peerPubkey: _peer,
                ticketHash: hash,
                queuedAt: handedAt,
              );
              await db.dmPushTicketsDao.recordHandoffDelivered(
                ownerPubkey: _owner,
                peerPubkey: _peer,
                ticketHash: hash,
                deliveredAt: handedAt,
              );
            }),
          );
          async.flushMicrotasks();
          instant.startTicketHandoffs(_owner, gateChanges: gates.stream);
          async.elapse(const Duration(seconds: 1));

          // A run while the block list is unknown plans nothing.
          hidden = null;
          gates.add(null);
          async.elapse(const Duration(seconds: 30));
          expect(sent, isEmpty);

          // Known again, with no trigger: only the kept rerun can send it.
          hidden = {};
          fixedNow = start + 120;
          async.elapse(const Duration(seconds: 100));
          expect(sent, hasLength(1));
        });
      });

      test('the block list loading starts a run', () async {
        followed = [(pubkey: _peer, mutual: true)];
        hidden = null;

        repository.startTicketHandoffs(_owner);
        await pumpEventQueue();
        await repository.ticketHandoffsIdle;
        expect(published, isEmpty);

        hidden = {};
        hiddenChanges.add(null);

        await expectLater(deliveredHandoffs(), emitsThrough(1));
        await repository.ticketHandoffsIdle;
        expect(wrapsTo(_peer), hasLength(1));
      });

      test('a fresh first handoff schedules its seven-day resend', () {
        fakeAsync((async) {
          final sent = <Event>[];
          final instant = instantTransport(sent);
          followed = [(pubkey: _peer, mutual: false)];
          final start = _realNow();
          fixedNow = start;
          instant.startTicketHandoffs(_owner);
          async.elapse(const Duration(seconds: 1));
          expect(sent, hasLength(1));
          final firstId = sent.single.id;

          fixedNow = start + 7 * _day;
          async.elapse(const Duration(days: 7));
          expect(sent, hasLength(2));
          expect(sent.last.id, isNot(firstId));
          expect(
            DmPushTickets.ticketIn(sent.last),
            DmPushTickets.ticketIn(sent.first),
          );
        });
      });

      test('a fresh full daily batch schedules the remaining peers', () {
        fakeAsync((async) {
          final sent = <Event>[];
          final instant = instantTransport(sent);
          followed = [
            for (var i = 0; i < 130; i++)
              (pubkey: _key(1000 + i), mutual: false),
          ];
          final start = _realNow();
          fixedNow = start;
          instant.startTicketHandoffs(_owner);
          async.elapse(const Duration(seconds: 1));
          expect(sent, hasLength(100));

          fixedNow = start + _day;
          async.elapse(const Duration(days: 1));
          expect(sent, hasLength(130));
          expect(
            sent.map((rumor) => rumor.tags.first[1]).toSet(),
            hasLength(130),
          );
        });
      });

      test('runs again when a resend falls due', () {
        fakeAsync((async) {
          final sent = <Event>[];
          final instant = instantTransport(sent);
          followed = [(pubkey: _peer, mutual: false)];
          final start = _realNow();
          fixedNow = start;
          final handedAt = start - 7 * _day + 120;
          unawaited(
            tickets.ticketFor(_owner, _peer).then((ticket) async {
              final hash = DmPushTickets.hashOf(ticket!);
              await db.dmPushTicketsDao.recordHandoffQueued(
                ownerPubkey: _owner,
                peerPubkey: _peer,
                ticketHash: hash,
                queuedAt: handedAt,
              );
              await db.dmPushTicketsDao.recordHandoffDelivered(
                ownerPubkey: _owner,
                peerPubkey: _peer,
                ticketHash: hash,
                deliveredAt: handedAt,
              );
            }),
          );
          async.flushMicrotasks();

          instant.startTicketHandoffs(_owner);
          async.elapse(const Duration(seconds: 1));
          expect(sent, isEmpty);

          fixedNow = start + 120;
          async.elapse(const Duration(seconds: 117));
          expect(sent, isEmpty);
          async.elapse(const Duration(seconds: 3));
          expect(sent, hasLength(1));
          expect(sent.single.kind, equals(EventKind.appSpecificData));
          expect(
            sent.single.tags,
            contains(equals(['d', DmPushTickets.handoffDTag])),
          );
        });
      });

      test('sends a handoff a previous session left pending', () {
        fakeAsync((async) {
          final sent = <Event>[];
          final instant = instantTransport(sent);
          followed = [(pubkey: _peer, mutual: false)];
          OutgoingDm? row;
          unawaited(queuedHandoff().then((queued) => row = queued));
          async.flushMicrotasks();
          expect(row, isNotNull);

          int? queuedNow;
          unawaited(instant.handOffTickets(_owner).then((n) => queuedNow = n));
          async.elapse(const Duration(seconds: 1));

          // Nothing new is queued: the pending row is sent as it is.
          expect(queuedNow, equals(0));
          expect(sent.map((rumor) => rumor.id), equals([row!.id]));
          List<OutgoingDm>? left;
          unawaited(
            db.outgoingDmsDao
                .getAllForOwner(_owner)
                .then((rows) => left = rows),
          );
          async.flushMicrotasks();
          expect(left, isEmpty);
        });
      });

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
