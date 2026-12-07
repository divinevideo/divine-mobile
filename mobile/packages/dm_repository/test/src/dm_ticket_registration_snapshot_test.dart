// ABOUTME: Tests registration snapshots against live block policy and ticket
// ABOUTME: writes from other services using the same database.

import 'dart:async';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

class _PausedSnapshotDao extends DmPushTicketsDao {
  _PausedSnapshotDao(super.attachedDatabase);
  final read = Completer<void>();
  final release = Completer<void>();

  @override
  Future<List<DmPushTicketRow>> ticketsFor({
    required String ownerPubkey,
    required DmPushTicketDirection direction,
  }) async {
    final rows = await super.ticketsFor(
      ownerPubkey: ownerPubkey,
      direction: direction,
    );
    read.complete();
    await release.future;
    return rows;
  }
}

void main() {
  group('hard block recovery', () {
    test(
      'a cached hide withholds a later self-copy until the actual unblock',
      () async {
        final db = AppDatabase.test(NativeDatabase.memory());
        addTearDown(db.close);
        final owner = 'a' * 64;
        final peer = 'b' * 64;
        final bearer = '3' * 64;
        final hash = DmPushTickets.hashOf(bearer);
        final hidden = {peer};
        final endpoint = Uri.https('notify.example', '/notify');
        final tickets = DmPushTickets(
          dao: db.dmPushTicketsDao,
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          notifyUrl: endpoint,
          hiddenRevocationsManaged: true,
          hiddenPeers: (_) => hidden,
          mayIssue: (_) async => true,
          nowSeconds: () => 300,
        );
        await db.dmPushTicketsDao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: 100,
        );
        final rumor = Event(
          owner,
          EventKind.privateDirectMessage,
          [
            ['p', peer],
            ['dm_push_ticket', bearer, endpoint.toString()],
          ],
          '',
          createdAt: 200,
        );
        await tickets.ingestRumor(owner, rumor, outgoing: true);
        await tickets.revokeHidden(owner);
        final held = (await tickets.registrationSnapshot(owner))!;
        expect(held.withheld, {hash});
        expect(held.active, isEmpty);
        expect(held.revoked, isEmpty);
        expect(await tickets.ticketFor(owner, peer), isNull);
        hidden.clear();
        expect((await tickets.registrationSnapshot(owner))!.active, {hash});
      },
    );

    test(
      'issues a fresh grant while an undated backfill stays withheld',
      () async {
        final db = AppDatabase.test(NativeDatabase.memory());
        addTearDown(db.close);
        final owner = 'a' * 64;
        final peer = 'b' * 64;
        final bearer = '3' * 64;
        final endpoint = Uri.https('notify.example', '/notify');
        final service = DmPushTickets(
          dao: db.dmPushTicketsDao,
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          notifyUrl: endpoint,
          hiddenRevocationsManaged: true,
          hiddenPeers: (_) => {},
          mayIssue: (_) async => true,
          nowSeconds: () => 200,
        );
        await db.dmPushTicketsDao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          ticket: bearer,
          direction: DmPushTicketDirection.issued,
          notifyUrl: endpoint.toString(),
          updatedAt: 50,
        );
        await db.dmPushTicketsDao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: 100,
        );
        final oldHash = DmPushTickets.hashOf(bearer);
        expect((await service.registrationSnapshot(owner))!.withheld, {
          oldHash,
        });
        final fresh = (await service.ticketFor(owner, peer))!;
        expect(fresh, isNot(bearer));
        final after = (await service.registrationSnapshot(owner))!;
        expect(after.active, {DmPushTickets.hashOf(fresh)});
        expect(after.withheld, {oldHash});
        expect(after.revoked, isEmpty);
      },
    );

    test(
      'retains the cutoff and tombstones across restart and account switches',
      () async {
        final dir = await Directory.systemTemp.createTemp('dm-block-recovery');
        addTearDown(() => dir.delete(recursive: true));
        final file = File('${dir.path}/test.sqlite');
        var db = AppDatabase.test(NativeDatabase(file));
        addTearDown(() => db.close());
        final owner = 'a' * 64;
        final otherOwner = 'c' * 64;
        final peer = 'b' * 64;
        var now = 100;
        DmPushTickets service(String host) => DmPushTickets(
          dao: db.dmPushTicketsDao,
          conversationsDao: db.conversationsDao,
          outgoingDmsDao: db.outgoingDmsDao,
          notifyUrl: Uri.https(host, '/notify'),
          hiddenPeers: (_) => {},
          mayIssue: (_) async => true,
          nowSeconds: () => now,
        );
        Future<bool> recover(String bearer, int at) =>
            service('one.example').ingestRumor(
              owner,
              Event(
                owner,
                EventKind.privateDirectMessage,
                [
                  ['p', peer],
                  ['dm_push_ticket', bearer, 'https://one.example/notify'],
                ],
                '',
                createdAt: at,
              ),
              outgoing: true,
            );
        final oldOne = (await service('one.example').ticketFor(owner, peer))!;
        final oldTwo = (await service('two.example').ticketFor(owner, peer))!;
        final other = (await service(
          'one.example',
        ).ticketFor(otherOwner, peer))!;
        final lease = (await service(
          'one.example',
        ).registrationSnapshot(owner))!;
        final edge = db.dmPushTicketsDao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: now,
        );
        expect(lease.isCurrent(), isFalse);
        await edge;
        await db.dmPushTicketsDao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: now - 10,
        );
        final newLocal = (await service('one.example').ticketFor(owner, peer))!;
        expect(newLocal == oldOne || newLocal == oldTwo, isFalse);
        // Replaying the original edge cannot wipe a positively identified
        // local mint that followed its commit, even in the same second.
        await db.dmPushTicketsDao.hardRevokePeers(
          ownerPubkey: owner,
          peers: {peer},
          through: now,
        );
        expect(
          await db.dmPushTicketsDao.isRevoked(
            owner,
            DmPushTickets.hashOf(newLocal),
          ),
          isFalse,
        );
        final remote = '2' * 64;
        now = 110;
        expect(await recover(remote, 110), isTrue);
        final unknown = '3' * 64;

        await db.close();
        db = AppDatabase.test(NativeDatabase(file));
        // Same timestamp cannot distinguish an old remote grant from a new one.
        expect(await recover(unknown, 100), isFalse);
        expect(await recover(remote, 99), isFalse);
        expect(await recover(newLocal, 99), isFalse);
        expect(await recover(oldOne, 110), isFalse);
        final state = (await service(
          'one.example',
        ).registrationSnapshot(owner))!;
        expect(state.active, {DmPushTickets.hashOf(newLocal)});
        expect(state.revoked, {
          for (final bearer in [oldOne, oldTwo, unknown, remote])
            DmPushTickets.hashOf(bearer),
        });
        expect(
          (await service(
            'one.example',
          ).registrationSnapshot(otherOwner))!.active,
          {DmPushTickets.hashOf(other)},
        );
        expect(await recover(unknown, 111), isFalse);
        expect(await recover('4' * 64, 101), isTrue);
      },
    );
  });

  group('registrationSnapshot', () {
    final owner = 'a' * 64;
    final peer = 'b' * 64;
    final endpoint = Uri.parse('https://example.com/notify');
    late AppDatabase db;
    Set<String>? hidden;
    late int policyRevision;
    late DmPushTickets tickets;
    DmPushTickets service([DmPushTicketsDao? dao]) => DmPushTickets(
      dao: dao ?? DmPushTicketsDao(db),
      conversationsDao: db.conversationsDao,
      outgoingDmsDao: db.outgoingDmsDao,
      notifyUrl: endpoint,
      mayIssue: (_) async => true,
      hiddenPeers: (_) => hidden,
      hiddenRevision: () => policyRevision,
    );

    setUp(() {
      db = AppDatabase.test(NativeDatabase.memory());
      hidden = {};
      policyRevision = 0;
      tickets = service();
    });
    tearDown(() => db.close());

    test('checks the live hidden set before its stream emits', () async {
      await tickets.ticketFor(owner, peer);
      final snapshot = (await tickets.registrationSnapshot(owner))!;
      expect(snapshot.active, hasLength(1));
      hidden = {peer};
      expect(snapshot.isCurrent(), isFalse);
      hidden = null;
      expect(await tickets.registrationSnapshot(owner), isNull);
      hidden = {};
      policyRevision += 2;
      expect(snapshot.isCurrent(), isFalse);
    });

    test(
      'pending eligibility also withholds previously unbound hashes',
      () async {
        final legacy = '6' * 64;
        await db.dmPushTicketsDao.store(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
          ticket: legacy,
          updatedAt: 5,
        );
        await tickets.recordPendingRevocation(owner, peer, since: 10);
        final pending = (await tickets.registrationSnapshot(owner))!;
        expect(pending.withheld, {DmPushTickets.hashOf(legacy)});
        expect(pending.revoked, isEmpty);
      },
    );
    test(
      'pending eligibility withholds a known remote hash until settled',
      () async {
        final issued = (await tickets.ticketFor(owner, peer))!;
        final hash = DmPushTickets.hashOf(issued);
        final snapshot = (await tickets.registrationSnapshot(owner))!;
        expect(snapshot.active, {hash});
        final writer = service();
        await writer.revokeUnlessQualified(owner, peer);
        expect(snapshot.isCurrent(), isFalse);
        final pending = (await tickets.registrationSnapshot(owner))!;
        expect(pending.active, isEmpty);
        expect(pending.withheld, {hash});
        expect(pending.revoked, isEmpty);
        await writer.revokeUnlessQualified(owner, peer, followed: true);
        expect(pending.isCurrent(), isFalse);
        expect((await tickets.registrationSnapshot(owner))!.active, {hash});
      },
    );

    for (final rollback in [false, true]) {
      test('fences the outer removal transaction through '
          '${rollback ? "rollback" : "commit"}', () async {
        await tickets.ticketFor(owner, peer);
        final snapshot = (await tickets.registrationSnapshot(owner))!;
        final writer = service();
        final entered = Completer<void>();
        final release = Completer<void>();
        final write = writer.withTicketMutation(
          () => db.transaction(() async {
            await writer.recordPendingRevocation(owner, peer, since: 100);
            entered.complete();
            await release.future;
            if (rollback) throw StateError('rolled back');
          }),
        );
        final finished = rollback
            ? expectLater(write, throwsStateError)
            : write;
        await entered.future;
        expect(snapshot.isCurrent(), isFalse);
        expect(tickets.captureTicketMutationValidity()(), isFalse);
        expect(await tickets.registrationSnapshot(owner), isNull);
        release.complete();
        await finished;
        expect(snapshot.isCurrent(), isFalse);
        final fresh = (await tickets.registrationSnapshot(owner))!;
        expect(fresh.isCurrent(), isTrue);
        expect(fresh.active, hasLength(rollback ? 1 : 0));
      });
    }

    test(
      'a write starting inside the SQL read invalidates its snapshot',
      () async {
        await tickets.ticketFor(owner, peer);
        final paused = _PausedSnapshotDao(db);
        final snapshot = service(paused).registrationSnapshot(owner);
        await paused.read.future;
        final write = db.dmPushTicketsDao.deferRevocationCheck(
          ownerPubkey: owner,
          peerPubkey: peer,
          since: 100,
        );
        paused.release.complete();
        expect(await snapshot, isNull);
        await write;
        expect(
          (await tickets.registrationSnapshot(owner))!.withheld,
          hasLength(1),
        );
      },
    );

    test('account cleanup invalidates work held by another service', () async {
      await tickets.ticketFor(owner, peer);
      final snapshot = (await tickets.registrationSnapshot(owner))!;
      await db.dmPushTicketsDao.clearAllForUser(owner);
      expect(snapshot.isCurrent(), isFalse);
      expect((await tickets.registrationSnapshot(owner))!.active, isEmpty);
    });
  });
}
