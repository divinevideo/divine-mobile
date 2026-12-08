// ABOUTME: Tests the private DM push tickets an account issues to its contacts
// ABOUTME: and stores from them, who may hold one, how they are revoked, and
// ABOUTME: the state it registers with the push service.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

class _HeldTicketStore extends DmPushTicketsDao {
  _HeldTicketStore(super.attachedDatabase);

  final entered = Completer<void>();
  final release = Completer<void>();
  String? pendingTicket;

  @override
  Future<bool> store({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String ticket,
    required int updatedAt,
    String? notifyUrl,
    String Function(String ticket)? hashPruned,
    bool locallyMinted = false,
    int? rumorCreatedAt,
  }) async {
    if (!entered.isCompleted) {
      pendingTicket = ticket;
      entered.complete();
      await release.future;
    }
    return super.store(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
      direction: direction,
      ticket: ticket,
      notifyUrl: notifyUrl,
      updatedAt: updatedAt,
      hashPruned: hashPruned,
      locallyMinted: locallyMinted,
      rumorCreatedAt: rumorCreatedAt,
    );
  }
}

class _HeldRevocationClear extends DmPushTicketsDao {
  _HeldRevocationClear(super.attachedDatabase);

  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> clearRevocationCheck({
    required String ownerPubkey,
    required String peerPubkey,
  }) async {
    entered.complete();
    await release.future;
    await super.clearRevocationCheck(
      ownerPubkey: ownerPubkey,
      peerPubkey: peerPubkey,
    );
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final owner = 'a' * 64;
  final peer = 'e' * 64;
  final secondPeer = '3' * 64;
  final forger = 'd' * 64;
  final ticketA = '1' * 64;
  final ticketB = '2' * 64;

  late AppDatabase database;
  late DmPushTicketsDao dao;
  late Set<String>? hidden;
  late Set<String>? followed;
  late bool mayIssue;
  late StreamController<void> hiddenChanges;
  late int now;

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.dmPushTicketsDao;
    hidden = <String>{};
    followed = <String>{};
    mayIssue = true;
    hiddenChanges = StreamController<void>.broadcast();
    now = 1000;
  });

  tearDown(() async {
    await hiddenChanges.close();
    await database.close();
  });

  DmPushTickets ticketsOver(AppDatabase db, {Uri? notifyUrl}) => DmPushTickets(
    notifyUrl: notifyUrl,
    dao: db.dmPushTicketsDao,
    conversationsDao: db.conversationsDao,
    outgoingDmsDao: db.outgoingDmsDao,
    hiddenPeers: (_) => hidden,
    hiddenChanges: hiddenChanges.stream,
    follows: (_, candidate) => followed?.contains(candidate),
    settledFollows: (_, candidate) => followed?.contains(candidate),
    mayIssue: (_) async => mayIssue,
    nowSeconds: () => now,
  );

  DmPushTickets tickets() => ticketsOver(database);

  Event rumor({
    required String author,
    required List<String> recipients,
    List<List<String>> extraTags = const [],
    int kind = EventKind.privateDirectMessage,
    int createdAt = 900,
  }) => Event(
    author,
    kind,
    [
      for (final recipient in recipients) ['p', recipient],
      ...extraTags,
    ],
    'hello',
    createdAt: createdAt,
  );

  Event selfCopy(String ticket, {String to = '', int createdAt = 900}) => rumor(
    author: owner,
    recipients: [if (to.isEmpty) peer else to],
    extraTags: [
      ['dm_push_ticket', ticket],
    ],
    createdAt: createdAt,
  );

  Future<void> conversation(List<String> participants, {required bool sent}) =>
      database.conversationsDao.upsertConversation(
        id: DmRepository.computeConversationId(participants),
        participantPubkeys: jsonEncode(participants),
        isGroup: participants.length > 2,
        createdAt: 100,
        ownerPubkey: owner,
        currentUserHasSent: sent,
      );

  Future<List<String>> issued([String to = '']) async => [
    for (final row in await dao.ticketsFor(
      ownerPubkey: owner,
      direction: DmPushTicketDirection.issued,
    ))
      if (to.isEmpty || row.peerPubkey == to) row.ticket,
  ];

  group(DmPushTickets, () {
    group('handoffStillDue', () {
      test('a completed check observes revocation from another store '
          'on the same database before publish', () async {
        followed!.add(peer);
        final subject = tickets();
        final ticket = (await subject.ticketFor(owner, peer))!;
        final valid = subject.captureHandoffValidity(owner, peer);
        expect(await subject.handoffStillDue(owner, peer, ticket), isTrue);
        expect(valid(), isTrue);
        expect(await tickets().revokePeer(owner, peer), 1);
        expect(valid(), isFalse);
      });

      for (final revoke in [true, false]) {
        final change = revoke ? 'completed revocation' : 'unknown hidden list';
        test(
          '$change during final consent invalidates the handoff',
          () async {
            final checking = Completer<void>();
            final release = Completer<void>();
            var reads = 0;
            var gate = false;
            followed!.add(peer);
            final subject = DmPushTickets(
              dao: dao,
              conversationsDao: database.conversationsDao,
              outgoingDmsDao: database.outgoingDmsDao,
              hiddenPeers: (_) => hidden,
              follows: (_, key) => followed?.contains(key),
              mayIssue: (_) async {
                if (gate && ++reads == 2) {
                  checking.complete();
                  await release.future;
                }
                return true;
              },
            );
            final ticket = (await subject.ticketFor(owner, peer))!;
            gate = true;
            final due = subject.handoffStillDue(owner, peer, ticket);
            await checking.future;
            if (revoke) {
              followed!.remove(peer);
              await subject.revokeUnlessQualified(owner, peer, followed: false);
              expect(
                await dao.isRevoked(owner, DmPushTickets.hashOf(ticket)),
                isTrue,
              );
            } else {
              hidden = null;
            }
            release.complete();
            expect(await due, revoke ? isFalse : isNull);
          },
        );
      }
    });

    group('hashOf', () {
      test('is the unpadded base64url of the first 16 bytes of SHA-256 over '
          'the 32 ticket bytes', () {
        expect(
          DmPushTickets.hashOf('0' * 64),
          equals('Zmh6rfhivXdsj8GLjp-OIA'),
        );
        expect(
          DmPushTickets.hashOf('ab' * 32),
          equals('mi2y4j8VBM0FZgZVOsBJxQ'),
        );
      });
    });

    group('isValidTicket', () {
      test('accepts only 64 lowercase hex characters', () {
        expect(DmPushTickets.isValidTicket(ticketA), isTrue);
        expect(DmPushTickets.isValidTicket('A' * 64), isFalse);
        expect(DmPushTickets.isValidTicket('1' * 63), isFalse);
        expect(DmPushTickets.isValidTicket('g' * 64), isFalse);
        expect(DmPushTickets.isValidTicket(null), isFalse);
      });
    });

    group('notify service binding', () {
      final primary = Uri.parse('https://relay.example/api/dm/notify');
      final secondary = Uri.parse('https://secondary.example/api/dm/notify');

      Future<void> receive(String ticket, [Uri? endpoint]) async {
        await ticketsOver(database, notifyUrl: primary).ingestRumor(
          owner,
          rumor(
            author: peer,
            recipients: [owner],
            extraTags: [
              [DmPushTickets.tag, ticket, ?endpoint?.toString()],
            ],
          ),
          outgoing: false,
        );
      }

      test(
        'a newly opened store withholds a ticket from another service',
        () async {
          await receive(ticketA, primary);
          final other = ticketsOver(database, notifyUrl: secondary);
          expect(
            await other.receivedForNotify(owner, peer, secondary) == null,
            isTrue,
          );
          expect(
            await other.receivedForNotify(owner, peer, primary) == null,
            isTrue,
          );
          final original = ticketsOver(database, notifyUrl: primary);
          expect(
            await original.receivedForNotify(owner, peer, primary) == ticketA,
            isTrue,
          );
          expect(
            await original.receivedForNotify(
                  owner,
                  peer,
                  primary.replace(path: '/other'),
                ) ==
                null,
            isTrue,
          );

          await receive(ticketA, secondary);
          expect(
            await other.receivedForNotify(owner, peer, secondary) == null,
            isTrue,
          );
          await receive(ticketB, secondary);
          expect(
            await other.receivedForNotify(owner, peer, secondary) == ticketB,
            isTrue,
          );
          expect(
            await original.receivedForNotify(owner, peer, primary) == ticketA,
            isTrue,
          );
        },
      );

      test('a legacy tag never authorizes a notify destination', () async {
        await receive(ticketA);
        final subject = ticketsOver(database, notifyUrl: primary);
        expect(await subject.receivedFrom(owner, peer) == ticketA, isTrue);
        expect(
          await subject.receivedForNotify(owner, peer, primary) == null,
          isTrue,
        );
        await receive(ticketA, primary);
        expect(
          await subject.receivedForNotify(owner, peer, primary) == null,
          isTrue,
        );
      });

      test(
        'issuing on another service uses and registers a different bearer',
        () async {
          final original = ticketsOver(database, notifyUrl: primary);
          final other = ticketsOver(database, notifyUrl: secondary);
          final first = (await original.ticketFor(owner, peer))!;
          final second = (await other.ticketFor(owner, peer))!;
          expect(first != second, isTrue);
          expect(original.ticketTag(first)[2], primary.toString());
          expect(other.ticketTag(second)[2], secondary.toString());
          expect(await original.ticketFor(owner, peer) == first, isTrue);
          expect((await original.state(owner))!.active, {
            DmPushTickets.hashOf(first),
          });
          expect((await other.state(owner))!.active, {
            DmPushTickets.hashOf(second),
          });
        },
      );
      test('a mint collision cannot rebind a bearer', () async {
        DmPushTickets store(Uri endpoint) => DmPushTickets(
          dao: dao,
          conversationsDao: database.conversationsDao,
          outgoingDmsDao: database.outgoingDmsDao,
          hiddenPeers: (_) => hidden,
          mayIssue: (_) async => mayIssue,
          notifyUrl: endpoint,
          random: Random(42),
        );
        final original = (await store(primary).ticketFor(owner, peer))!;
        final other = store(secondary);
        final collision = await other.ticketFor(owner, peer);
        expect(collision == original, isFalse);
        final next = await other.ticketFor(owner, peer);
        expect(DmPushTickets.isValidTicket(next), isTrue);
        expect(next == original, isFalse);
      });
    });

    group('ticketFor', () {
      test('is stable per peer and distinct across peers', () async {
        final subject = tickets();

        final first = await subject.ticketFor(owner, peer);
        final again = await subject.ticketFor(owner, peer);
        final other = await subject.ticketFor(owner, secondPeer);

        expect(DmPushTickets.isValidTicket(first), isTrue);
        expect(again, equals(first));
        expect(other, isNot(equals(first)));
        expect(DmPushTickets.isValidTicket(other), isTrue);
      });

      test(
        'a block completed while consent is pending prevents issuance',
        () async {
          final entered = Completer<void>();
          final release = Completer<bool>();
          final subject = DmPushTickets(
            dao: dao,
            conversationsDao: database.conversationsDao,
            outgoingDmsDao: database.outgoingDmsDao,
            hiddenPeers: (_) => hidden,
            mayIssue: (_) {
              entered.complete();
              return release.future;
            },
          );
          final pending = subject.ticketFor(owner, peer);
          await entered.future;
          hidden = {peer};
          await subject.revokeHidden(owner);
          release.complete(true);

          expect(await pending, isNull);
          expect(await issued(peer), isEmpty);
          hidden = {};
          final state = await subject.state(owner);
          expect(state!.active, isEmpty);
          expect(state.revoked, isEmpty);
        },
      );

      test('closing issuance during storage withholds the ticket', () async {
        final held = _HeldTicketStore(database);
        final subject = DmPushTickets(
          dao: held,
          conversationsDao: database.conversationsDao,
          outgoingDmsDao: database.outgoingDmsDao,
          hiddenPeers: (_) => hidden,
          mayIssue: (_) async => mayIssue,
        );
        final pending = subject.ticketFor(owner, peer);
        await held.entered.future;
        mayIssue = false;
        held.release.complete();

        expect(await pending == null, isTrue);
        expect((await issued()).isEmpty, isTrue);
        mayIssue = true;
        expect(
          DmPushTickets.isValidTicket(await subject.ticketFor(owner, peer)),
          isTrue,
        );
      });

      test(
        'closing issuance while waiting in the owner queue prevents minting',
        () async {
          final held = _HeldTicketStore(database);
          final subject = DmPushTickets(
            dao: held,
            conversationsDao: database.conversationsDao,
            outgoingDmsDao: database.outgoingDmsDao,
            hiddenPeers: (_) => hidden,
            mayIssue: (_) async => mayIssue,
          );
          final first = subject.ticketFor(owner, peer);
          await held.entered.future;
          final queued = subject.ticketFor(owner, secondPeer);
          await pumpEventQueue();
          mayIssue = false;
          held.release.complete();
          await first;

          expect(await queued == null, isTrue);
          expect((await issued(secondPeer)).isEmpty, isTrue);
        },
      );

      test('revocation waits for an in-flight issued-row write', () async {
        final held = _HeldTicketStore(database);
        final subject = DmPushTickets(
          dao: held,
          conversationsDao: database.conversationsDao,
          outgoingDmsDao: database.outgoingDmsDao,
          hiddenPeers: (_) => hidden,
          mayIssue: (_) async => true,
        );
        final issuing = subject.ticketFor(owner, peer);
        await held.entered.future;
        hidden = {peer};
        var revoked = false;
        final revoking = subject
            .revokeHidden(owner)
            .then((_) => revoked = true);
        await pumpEventQueue();
        expect(revoked, isFalse);
        held.release.complete();
        expect(await issuing, isNull);
        await revoking;
        expect(await issued(peer), isEmpty);
        expect(await dao.revokedHashes(owner), {
          DmPushTickets.hashOf(held.pendingTicket!),
        });

        hidden = {};
        final next = await subject.ticketFor(owner, peer);
        expect(DmPushTickets.isValidTicket(next), isTrue);
        expect(next, isNot(held.pendingTicket));
      });

      test(
        'a self-copy held during a block cannot revive on unblock',
        () async {
          final held = _HeldTicketStore(database);
          final subject = DmPushTickets(
            dao: held,
            conversationsDao: database.conversationsDao,
            outgoingDmsDao: database.outgoingDmsDao,
            hiddenPeers: (_) => hidden,
            mayIssue: (_) async => true,
          );
          final ingesting = subject.ingestRumor(
            owner,
            selfCopy(ticketA),
            outgoing: true,
          );
          await held.entered.future;
          hidden = {peer};
          final revoking = subject.revokeHidden(owner);
          await pumpEventQueue();
          held.release.complete();
          await ingesting;
          await revoking;
          hidden = {};

          final state = await subject.state(owner);
          expect(state!.active, isEmpty);
          expect(state.revoked, contains(DmPushTickets.hashOf(ticketA)));
        },
      );

      test('mints one ticket for concurrent sends to the same peer', () async {
        final subject = tickets();

        final results = await Future.wait([
          subject.ticketFor(owner, peer),
          subject.ticketFor(owner, peer),
        ]);

        expect(results.toSet(), hasLength(1));
        expect(await issued(), hasLength(1));
      });

      test(
        'issues to a stranger, since the send itself qualifies them',
        () async {
          // No conversation, no follow: the reply being sent is what makes
          // the recipient someone the account has messaged.
          final ticket = await tickets().ticketFor(owner, peer);

          expect(DmPushTickets.isValidTicket(ticket), isTrue);
          expect(await issued(peer), equals([ticket]));
        },
      );

      test('gives the owner itself no ticket', () async {
        expect(await tickets().ticketFor(owner, owner), isNull);
        expect(await issued(), isEmpty);
      });

      test('issues nothing while DM alerts are off or the account is a '
          'protected minor', () async {
        mayIssue = false;

        expect(await tickets().ticketFor(owner, peer), isNull);
        expect(await issued(), isEmpty);
      });

      test('issues nothing to a hidden peer, nor while the block list is '
          'unknown', () async {
        hidden = {peer};
        expect(await tickets().ticketFor(owner, peer), isNull);

        hidden = null;
        expect(await tickets().ticketFor(owner, secondPeer), isNull);

        expect(await issued(), isEmpty);
      });

      test('treats a mixed-case peer as the same lowercase peer', () async {
        final subject = tickets();
        final lower = await subject.ticketFor(owner, peer);

        expect(
          await subject.ticketFor(owner.toUpperCase(), peer.toUpperCase()),
          equals(lower),
        );
        hidden = {peer.toUpperCase()};
        expect(await subject.ticketFor(owner, peer), isNull);
      });

      test('returns the newest issued ticket, including one another device '
          'minted', () async {
        final subject = tickets();
        final mine = await subject.ticketFor(owner, peer);
        now = 3000;
        await subject.ingestRumor(
          owner,
          selfCopy(ticketB, createdAt: 2000),
          outgoing: true,
        );

        expect(await subject.ticketFor(owner, peer), equals(ticketB));
        expect(mine, isNot(equals(ticketB)));
      });
    });

    group('ingestRumor', () {
      test('stores an inbound ticket as received from its author', () async {
        final subject = tickets();

        final stored = await subject.ingestRumor(
          owner,
          rumor(
            author: peer,
            recipients: [owner],
            extraTags: [
              ['dm_push_ticket', ticketA],
            ],
          ),
          outgoing: false,
        );

        expect(stored, isTrue);
        expect(await subject.receivedFrom(owner, peer), equals(ticketA));
      });

      test("stores a self-copy's ticket as issued to its recipient, the same "
          'ticket the sending device used', () async {
        final issuedTicket = (await tickets().ticketFor(owner, peer))!;
        final otherDatabase = AppDatabase.test(NativeDatabase.memory());
        addTearDown(otherDatabase.close);
        final otherDevice = ticketsOver(otherDatabase);

        await otherDevice.ingestRumor(
          owner,
          selfCopy(issuedTicket),
          outgoing: true,
        );

        expect(await otherDevice.ticketFor(owner, peer), equals(issuedTicket));
      });

      test('writes nothing when the ticket is already stored', () async {
        final subject = tickets();
        expect(
          await subject.ingestRumor(owner, selfCopy(ticketA), outgoing: true),
          isTrue,
        );

        expect(
          await subject.ingestRumor(
            owner,
            selfCopy(ticketA, createdAt: 500),
            outgoing: true,
          ),
          isFalse,
        );
        final rows = await dao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.issued,
        );
        expect(rows.single.updatedAt, equals(900));
      });

      test('ignores a rumor whose author does not match its direction, so a '
          'forger cannot plant a ticket', () async {
        final subject = tickets();

        // Claims to be the owner's own message, but arrives as inbound.
        await subject.ingestRumor(
          owner,
          selfCopy(ticketA, to: forger),
          outgoing: false,
        );
        // Claims an outgoing direction for someone else's rumor to a third
        // party, so only the author check stands between it and an issued
        // ticket for that party.
        await subject.ingestRumor(
          owner,
          rumor(
            author: forger,
            recipients: [peer],
            extraTags: [
              ['dm_push_ticket', ticketB],
            ],
          ),
          outgoing: true,
        );

        expect(await issued(), isEmpty);
        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.received,
          ),
          isEmpty,
        );
      });

      test('ignores group rumors and malformed tickets, and stores a '
          'well-formed 1:1 ticket from the same run', () async {
        final subject = tickets();

        await subject.ingestRumor(
          owner,
          rumor(
            author: peer,
            recipients: [owner, secondPeer],
            extraTags: [
              ['dm_push_ticket', ticketA],
            ],
          ),
          outgoing: false,
        );
        await subject.ingestRumor(
          owner,
          rumor(
            author: secondPeer,
            recipients: [owner],
            extraTags: [
              ['dm_push_ticket', 'A' * 64],
            ],
          ),
          outgoing: false,
        );
        await subject.ingestRumor(
          owner,
          rumor(
            author: forger,
            recipients: [owner],
            extraTags: [
              ['dm_push_ticket', ticketB],
            ],
          ),
          outgoing: false,
        );

        expect(await subject.receivedFrom(owner, peer), isNull);
        expect(await subject.receivedFrom(owner, secondPeer), isNull);
        expect(await subject.receivedFrom(owner, forger), equals(ticketB));
      });

      test('keeps accounts apart', () async {
        final subject = tickets();
        await subject.ingestRumor(
          owner,
          rumor(
            author: peer,
            recipients: [owner],
            extraTags: [
              ['dm_push_ticket', ticketA],
            ],
          ),
          outgoing: false,
        );
        await subject.ingestRumor(owner, selfCopy(ticketB), outgoing: true);

        expect(await subject.receivedFrom(secondPeer, peer), isNull);
        expect(
          await dao.newestTicket(
            ownerPubkey: secondPeer,
            peerPubkey: peer,
            direction: DmPushTicketDirection.issued,
          ),
          isNull,
        );
      });
    });

    group('qualifies', () {
      test('a peer the account has sent a 1:1 message to qualifies', () async {
        followed = null;
        await conversation([owner, peer], sent: true);

        expect(await tickets().qualifies(owner, peer), isTrue);
      });

      test('a peer with a send still in the queue qualifies', () async {
        followed = {};
        final subject = tickets();
        await subject.ticketFor(owner, peer);
        await database.outgoingDmsDao.enqueue(
          OutgoingDm(
            id: 'queued',
            conversationId: DmRepository.computeConversationId([owner, peer]),
            recipientPubkey: peer,
            content: 'hi',
            createdAt: 100,
            rumorEventJson: '{}',
            recipientWrapStatus: OutgoingWrapStatus.pending,
            selfWrapStatus: OutgoingWrapStatus.pending,
            queuedAt: DateTime.utc(2026, 12),
            ownerPubkey: owner,
          ),
        );

        expect(await subject.qualifies(owner, peer), isTrue);
        await subject.revokeUnlessQualified(owner, peer);
        expect(await issued(peer), hasLength(1));

        await database.outgoingDmsDao.markRecipientWrapStatus(
          id: 'queued',
          status: OutgoingWrapStatus.failed,
        );
        await subject.recheckDeferredRevocations(owner);

        expect(await issued(peer), isEmpty);
      });

      test('a peer the account follows qualifies without a conversation, '
          'which also makes their conversation accepted', () async {
        followed = {peer};

        expect(await tickets().qualifies(owner, peer), isTrue);
      });

      test('a stranger does not qualify', () async {
        expect(await tickets().qualifies(owner, peer), isFalse);
      });

      test('a peer whose conversation is only a request does not '
          'qualify', () async {
        await conversation([owner, peer], sent: false);

        expect(await tickets().qualifies(owner, peer), isFalse);
      });

      test('sending in a group with a peer does not qualify them', () async {
        await conversation([owner, peer, secondPeer], sent: true);

        expect(await tickets().qualifies(owner, peer), isFalse);
      });

      test('the account itself and a hidden peer never qualify', () async {
        followed = {peer};
        hidden = {peer};

        expect(await tickets().qualifies(owner, owner), isFalse);
        expect(await tickets().qualifies(owner, peer), isFalse);
      });

      test('is unknown while the follow list or block list is', () async {
        followed = null;
        expect(await tickets().qualifies(owner, peer), isNull);

        followed = {peer};
        hidden = null;
        expect(await tickets().qualifies(owner, peer), isNull);
      });
    });

    group('revocation', () {
      test('blocking a peer revokes their ticket, and a peer who qualifies '
          'again gets a new one', () async {
        final subject = tickets();
        final old = (await subject.ticketFor(owner, peer))!;

        hidden = {peer};
        await subject.revokeHidden(owner);
        expect(await issued(peer), isEmpty);
        expect(
          await dao.revokedHashes(owner),
          equals({DmPushTickets.hashOf(old)}),
        );

        hidden = {};
        final fresh = await subject.ticketFor(owner, peer);
        expect(DmPushTickets.isValidTicket(fresh), isTrue);
        expect(fresh, isNot(equals(old)));
      });

      test('a ticket pruned for age is tombstoned, so a later block still '
          "leaves none of the peer's tickets registered", () async {
        final subject = tickets();
        final tickets5 = [for (var n = 1; n <= 5; n++) '$n' * 64];
        for (var n = 0; n < tickets5.length; n++) {
          await subject.ingestRumor(
            owner,
            selfCopy(tickets5[n], createdAt: 100 + n),
            outgoing: true,
          );
        }
        expect(await issued(peer), hasLength(4));
        expect(
          (await subject.state(owner))!.revoked,
          equals({DmPushTickets.hashOf(tickets5.first)}),
        );

        hidden = {peer};
        final state = (await subject.state(owner))!;

        expect(state.active, isEmpty);
        expect(
          state.revoked,
          equals({for (final ticket in tickets5) DmPushTickets.hashOf(ticket)}),
        );
      });

      test('a revoked ticket is not stored again from a self-copy', () async {
        final subject = tickets();
        await subject.ingestRumor(owner, selfCopy(ticketA), outgoing: true);
        await subject.revokePeer(owner, peer);

        final stored = await subject.ingestRumor(
          owner,
          selfCopy(ticketA, createdAt: 950),
          outgoing: true,
        );

        expect(stored, isFalse);
        expect(await issued(peer), isEmpty);
      });

      test('unfollowing revokes a peer the account never messaged', () async {
        final subject = tickets();
        followed = {peer};
        final ticket = (await subject.ticketFor(owner, peer))!;

        followed = {};
        await subject.revokeUnlessQualified(owner, peer);

        expect(await issued(peer), isEmpty);
        expect(
          await dao.revokedHashes(owner),
          contains(DmPushTickets.hashOf(ticket)),
        );
      });

      test(
        'unfollowing keeps the ticket of a peer the account has messaged',
        () async {
          final subject = tickets();
          final ticket = await subject.ticketFor(owner, peer);
          await conversation([owner, peer], sent: true);

          followed = {};
          await subject.revokeUnlessQualified(owner, peer);

          expect(await issued(peer), equals([ticket]));
        },
      );

      test(
        'removing the conversation revokes unless the peer is followed',
        () async {
          final subject = tickets();
          final unfollowedTicket = await subject.ticketFor(owner, peer);
          final followedTicket = await subject.ticketFor(owner, secondPeer);
          followed = {secondPeer};

          // The conversations are gone: removal deletes their rows.
          await subject.revokeUnlessQualified(owner, peer);
          await subject.revokeUnlessQualified(owner, secondPeer);

          expect(await issued(peer), isEmpty);
          expect(await issued(secondPeer), equals([followedTicket]));
          expect(
            await dao.revokedHashes(owner),
            equals({DmPushTickets.hashOf(unfollowedTicket!)}),
          );
        },
      );

      test('revokes nothing while qualification is unknown', () async {
        final subject = tickets();
        final ticket = await subject.ticketFor(owner, peer);

        followed = null;
        await subject.revokeUnlessQualified(owner, peer);

        expect(await issued(peer), equals([ticket]));
      });

      test('an eligibility check preserves the revocation owed by a '
          'concurrent conversation removal', () async {
        final heldDao = _HeldRevocationClear(database);
        final conversations = database.conversationsDao;
        final subject = DmPushTickets(
          dao: heldDao,
          conversationsDao: conversations,
          outgoingDmsDao: database.outgoingDmsDao,
          hiddenPeers: (_) => {},
          settledFollows: (_, _) => false,
          mayIssue: (_) async => true,
        );
        await conversation([owner, peer], sent: true);
        await subject.deferRevocationCheck(owner, peer, since: 100);

        final recheck = subject.recheckDeferredRevocations(owner);
        await heldDao.entered.future;
        final removal = conversations.runInTransaction(() async {
          await conversations.deleteConversation(
            DmRepository.computeConversationId([owner, peer]),
            ownerPubkey: owner,
          );
          await subject.deferRevocationCheck(owner, peer, since: 200);
        });
        await pumpEventQueue();
        heldDao.release.complete();
        await Future.wait([recheck, removal]);

        expect(await dao.deferredRevocationChecks(owner), [peer]);
      });

      test('without a settled follow list, an absence from the live one '
          'revokes nothing and the check waits', () async {
        final subject = DmPushTickets(
          dao: dao,
          conversationsDao: database.conversationsDao,
          outgoingDmsDao: database.outgoingDmsDao,
          hiddenPeers: (_) => hidden,
          follows: (_, candidate) => followed?.contains(candidate),
          mayIssue: (_) async => mayIssue,
          nowSeconds: () => now,
        );
        followed = {peer};
        final ticket = (await subject.ticketFor(owner, peer))!;

        // An optimistic unfollow: the live list drops them before any relay
        // settled it.
        followed = {};
        await subject.revokeUnlessQualified(owner, peer);

        expect(await issued(peer), equals([ticket]));
        expect(await dao.revokedHashes(owner), isEmpty);
        expect(await dao.deferredRevocationChecks(owner), equals([peer]));
      });

      test('a device revokes a ticket another device issued, and a stale '
          'device that absorbs the revocation cannot restore it', () async {
        // Device A minted the ticket; device B learned it from the self-copy.
        final deviceA = tickets();
        final ticket = (await deviceA.ticketFor(owner, peer))!;
        final otherDatabase = AppDatabase.test(NativeDatabase.memory());
        addTearDown(otherDatabase.close);
        final deviceB = ticketsOver(otherDatabase);
        await deviceB.ingestRumor(owner, selfCopy(ticket), outgoing: true);

        await deviceB.revokePeer(owner, peer);
        final published = (await deviceB.state(owner))!;
        expect(published.revoked, equals({DmPushTickets.hashOf(ticket)}));

        // Device A reads the published revocation.
        await deviceA.absorbRevoked(owner, {
          for (final hash in published.revoked) hash: 2000,
        });

        final stateA = (await deviceA.state(owner))!;
        expect(stateA.active, isEmpty);
        expect(stateA.revoked, equals(published.revoked));
        final fresh = await deviceA.ticketFor(owner, peer);
        expect(fresh, isNot(equals(ticket)));
        expect(
          await deviceA.ingestRumor(owner, selfCopy(ticket), outgoing: true),
          isFalse,
        );
      });
    });

    group('absorbRevoked', () {
      test(
        'remote revocation reaches a self-copy whose write is in flight',
        () async {
          final held = _HeldTicketStore(database);
          final subject = DmPushTickets(
            dao: held,
            conversationsDao: database.conversationsDao,
            outgoingDmsDao: database.outgoingDmsDao,
            hiddenPeers: (_) => hidden,
            mayIssue: (_) async => true,
          );
          final ingesting = subject.ingestRumor(
            owner,
            selfCopy(ticketA),
            outgoing: true,
          );
          await held.entered.future;
          final absorbing = subject.absorbRevoked(owner, {
            DmPushTickets.hashOf(ticketA): 2000,
          });
          await pumpEventQueue();
          held.release.complete();
          await ingesting;
          await absorbing;

          expect(await issued(peer), isEmpty);
          expect(
            await dao.revokedHashes(owner),
            contains(DmPushTickets.hashOf(ticketA)),
          );
          final next = await subject.ticketFor(owner, peer);
          expect(DmPushTickets.isValidTicket(next), isTrue);
          expect(next, isNot(ticketA));
        },
      );

      test('keeps the published revocation times, so absorbed tombstones '
          "sort with this device's own by when they were revoked", () async {
        final subject = tickets();
        now = 1500;
        await subject.ingestRumor(owner, selfCopy(ticketA), outgoing: true);
        await subject.revokePeer(owner, peer);

        await subject.absorbRevoked(owner, {'newer': 2000, 'older': 1000});

        expect(
          (await dao.revokedHashes(owner)).toList(),
          equals(['newer', DmPushTickets.hashOf(ticketA), 'older']),
        );
      });
    });

    group('state', () {
      test('holds the hash of every active issued ticket, both devices '
          'included, and every revoked one', () async {
        final subject = tickets();
        final mine = (await subject.ticketFor(owner, peer))!;
        await subject.ingestRumor(owner, selfCopy(ticketB), outgoing: true);
        await subject.ingestRumor(
          owner,
          selfCopy(ticketA, to: secondPeer),
          outgoing: true,
        );
        await subject.revokePeer(owner, secondPeer);

        final state = (await subject.state(owner))!;

        expect(
          state.active,
          equals({DmPushTickets.hashOf(mine), DmPushTickets.hashOf(ticketB)}),
        );
        expect(state.revoked, equals({DmPushTickets.hashOf(ticketA)}));
      });

      test('revokes the tickets of a peer blocked since', () async {
        final subject = tickets();
        final blocked = (await subject.ticketFor(owner, peer))!;
        final kept = (await subject.ticketFor(owner, secondPeer))!;

        hidden = {peer};
        final state = (await subject.state(owner))!;

        expect(state.active, equals({DmPushTickets.hashOf(kept)}));
        expect(state.revoked, equals({DmPushTickets.hashOf(blocked)}));
      });

      test('is unknown while the block list is', () async {
        hidden = null;

        expect(await tickets().state(owner), isNull);
      });
    });

    group('watchState', () {
      test('emits again when a peer is blocked, without their hash', () async {
        final subject = tickets();
        final blocked = (await subject.ticketFor(owner, peer))!;
        final kept = (await subject.ticketFor(owner, secondPeer))!;
        final emitted = <DmTicketState>[];
        final subscription = subject.watchState(owner).listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(emitted.last.active, contains(DmPushTickets.hashOf(blocked)));

        hidden = {peer};
        hiddenChanges.add(null);
        await pumpEventQueue();

        expect(emitted.last.active, equals({DmPushTickets.hashOf(kept)}));
      });

      test('emits nothing until the block list is known', () async {
        await tickets().ticketFor(owner, peer);
        hidden = null;
        final emitted = <DmTicketState>[];
        final subscription = tickets().watchState(owner).listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();

        expect(emitted, isEmpty);
      });
    });
  });
}
