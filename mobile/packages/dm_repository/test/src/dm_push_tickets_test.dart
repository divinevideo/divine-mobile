// ABOUTME: Tests the private DM push tickets an account issues to its contacts
// ABOUTME: and stores from them, and the hashes it registers with the push
// ABOUTME: service.

import 'dart:async';
import 'dart:math';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final owner = 'a' * 64;
  final peer = 'b' * 64;
  final secondPeer = 'c' * 64;
  final forger = 'd' * 64;
  final ticketA = '1' * 64;
  final ticketB = '2' * 64;

  late AppDatabase database;
  late DmPushTicketsDao dao;
  late Set<String>? hidden;
  late StreamController<void> hiddenChanges;
  late int now;

  setUp(() {
    database = AppDatabase.test(NativeDatabase.memory());
    dao = database.dmPushTicketsDao;
    hidden = <String>{};
    hiddenChanges = StreamController<void>.broadcast();
    now = 1000;
  });

  tearDown(() async {
    await hiddenChanges.close();
    await database.close();
  });

  DmPushTickets tickets({Random? random}) => DmPushTickets(
    dao: dao,
    hiddenPeers: (_) => hidden,
    hiddenChanges: hiddenChanges.stream,
    random: random,
    nowSeconds: () => now,
  );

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

  group(DmPushTickets, () {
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

      test('mints one ticket for concurrent sends to the same peer', () async {
        final subject = tickets();

        final results = await Future.wait([
          subject.ticketFor(owner, peer),
          subject.ticketFor(owner, peer),
        ]);

        expect(results.toSet(), hasLength(1));
        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.issued,
          ),
          hasLength(1),
        );
      });

      test('gives the owner itself no ticket', () async {
        expect(await tickets().ticketFor(owner, owner), isNull);
      });

      test('returns the newest issued ticket, including one another device '
          'minted', () async {
        final subject = tickets();
        final mine = await subject.ticketFor(owner, peer);
        now = 3000;
        await subject.ingestRumor(
          owner,
          rumor(
            author: owner,
            recipients: [peer],
            extraTags: [
              ['dm_push_ticket', ticketB],
            ],
            createdAt: 2000,
          ),
          outgoing: true,
        );

        expect(await subject.ticketFor(owner, peer), equals(ticketB));
        expect(mine, isNot(equals(ticketB)));
      });
    });

    group('ingestRumor', () {
      test('stores an inbound ticket as received from its author', () async {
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

        expect(await subject.receivedFrom(owner, peer), equals(ticketA));
      });

      test("stores a self-copy's ticket as issued to its recipient, the same "
          'ticket the sending device used', () async {
        final sendingDevice = tickets();
        final issued = (await sendingDevice.ticketFor(owner, peer))!;
        final otherDatabase = AppDatabase.test(NativeDatabase.memory());
        addTearDown(otherDatabase.close);
        final otherDevice = DmPushTickets(
          dao: otherDatabase.dmPushTicketsDao,
          hiddenPeers: (_) => const {},
        );

        await otherDevice.ingestRumor(
          owner,
          rumor(
            author: owner,
            recipients: [peer],
            extraTags: [
              ['dm_push_ticket', issued],
            ],
          ),
          outgoing: true,
        );

        expect(await otherDevice.ticketFor(owner, peer), equals(issued));
      });

      test('ignores a rumor whose author does not match its direction, so a '
          'forger cannot plant a ticket', () async {
        final subject = tickets();

        // Claims to be the owner's own message, but arrives as inbound.
        await subject.ingestRumor(
          owner,
          rumor(
            author: owner,
            recipients: [forger],
            extraTags: [
              ['dm_push_ticket', ticketA],
            ],
          ),
          outgoing: false,
        );
        // Claims an outgoing direction for someone else's rumor.
        await subject.ingestRumor(
          owner,
          rumor(
            author: forger,
            recipients: [owner],
            extraTags: [
              ['dm_push_ticket', ticketB],
            ],
          ),
          outgoing: true,
        );

        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.issued,
          ),
          isEmpty,
        );
        expect(
          await dao.ticketsFor(
            ownerPubkey: owner,
            direction: DmPushTicketDirection.received,
          ),
          isEmpty,
        );
      });

      test('ignores group rumors and malformed tickets', () async {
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

        expect(await subject.receivedFrom(owner, peer), isNull);
        expect(await subject.receivedFrom(owner, secondPeer), isNull);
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

        expect(await subject.receivedFrom(secondPeer, peer), isNull);
        expect(await subject.ticketFor(secondPeer, peer), isNot(ticketA));
      });
    });

    group('watchRegisteredHashes', () {
      test(
        'emits the hash of every issued ticket, both devices included',
        () async {
          final subject = tickets();
          final mine = (await subject.ticketFor(owner, peer))!;
          await subject.ingestRumor(
            owner,
            rumor(
              author: owner,
              recipients: [peer],
              extraTags: [
                ['dm_push_ticket', ticketB],
              ],
            ),
            outgoing: true,
          );

          final hashes = await subject
              .watchRegisteredHashes(owner)
              .firstWhere(
                (set) => set.length == 2,
              );

          expect(
            hashes,
            equals({DmPushTickets.hashOf(mine), DmPushTickets.hashOf(ticketB)}),
          );
        },
      );

      test('drops the hash of a peer the account blocks or mutes', () async {
        final subject = tickets();
        final blockedTicket = (await subject.ticketFor(owner, peer))!;
        final keptTicket = (await subject.ticketFor(owner, secondPeer))!;
        final emitted = <Set<String>>[];
        final subscription = subject
            .watchRegisteredHashes(owner)
            .listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(emitted.last, contains(DmPushTickets.hashOf(blockedTicket)));

        hidden = {peer};
        hiddenChanges.add(null);
        await pumpEventQueue();

        expect(emitted.last, equals({DmPushTickets.hashOf(keptTicket)}));
        expect(
          await subject.hiddenHashes(owner),
          equals({DmPushTickets.hashOf(blockedTicket)}),
        );
      });

      test('emits nothing until the block list is known', () async {
        hidden = null;
        final subject = tickets();
        await subject.ticketFor(owner, peer);
        final emitted = <Set<String>>[];
        final subscription = subject
            .watchRegisteredHashes(owner)
            .listen(emitted.add);
        addTearDown(subscription.cancel);
        await pumpEventQueue();

        expect(emitted, isEmpty);
        expect(await subject.hiddenHashes(owner), isNull);
      });
    });
  });
}
