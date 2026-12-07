// ABOUTME: Data access for owner-scoped DM push tickets: the ones an account
// ABOUTME: issued to its contacts, the ones its contacts gave it, and the
// ABOUTME: hashes of the ones it revoked, and where each handoff stands.

import 'dart:math';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:nostr_sdk/nip59/dm_push_ticket_hash.dart';

part 'dm_push_tickets_dao.g.dart';

/// The rumor tag that carries a DM push ticket.
const dmPushTicketTag = 'dm_push_ticket';

@DriftAccessor(
  tables: [DmPushTicketEntries, DmPushTicketRevocations, DmPushTicketHandoffs],
)
class DmPushTicketsDao extends DatabaseAccessor<AppDatabase>
    with _$DmPushTicketsDaoMixin {
  DmPushTicketsDao(super.attachedDatabase);

  // The database owns one canonical accessor, including when callers construct
  // extra DAO instances over the same open connection.
  int _ticketRevision = 0;
  int _pendingTicketMutations = 0;

  /// Synchronous validity of work derived from the current issued tickets.
  bool Function() captureTicketMutationValidity() {
    final owner = attachedDatabase.dmPushTicketsDao;
    final revision = owner._ticketRevision;
    final idle = owner._pendingTicketMutations == 0;
    return () => idle && owner._ticketRevision == revision;
  }

  /// Fences readers until the outermost registration-affecting write settles.
  /// Callers nesting ticket writes in a wider transaction wrap its full future.
  Future<T> withTicketMutation<T>(Future<T> Function() write) async {
    final owner = attachedDatabase.dmPushTicketsDao;
    owner._ticketRevision++;
    owner._pendingTicketMutations++;
    try {
      return await write();
    } finally {
      owner._pendingTicketMutations--;
    }
  }

  Future<T> _ticketTransaction<T>(Future<T> Function() body) =>
      withTicketMutation(() => transaction(body));

  /// Most tickets kept per owner, peer and direction; older ones are dropped.
  static const maxTicketsPerPeer = 4;

  /// Most times one ticket is handed over again after its first handoff: the
  /// length of `DmPushTickets.handoffResendDelays`. Recorded resends never
  /// exceed it, even when a queue and another device's self-copy race.
  static const maxHandoffResends = 3;

  /// Records [ticket] for [peerPubkey] and returns `true`, or returns `false`
  /// when it is already stored. Only its earliest authenticated rumor time
  /// can change. Its first ordering time and original [notifyUrl] stay fixed.
  /// A later tag cannot rebind the
  /// same bearer. Adding a row drops all but the [maxTicketsPerPeer] newest
  /// tickets for that peer and direction.
  ///
  /// With [hashPruned], each dropped ticket is revoked in the same
  /// transaction: its hash is kept as a tombstone, so a ticket that left the
  /// table this way can still never be registered again. Issued tickets need
  /// it; received ones do not.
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
  }) {
    Future<bool> insertAndPrune() async {
      final matching = select(dmPushTicketEntries)
        ..where(
          (t) =>
              t.ownerPubkey.equals(ownerPubkey) &
              t.peerPubkey.equals(peerPubkey) &
              t.direction.equalsValue(direction) &
              t.ticket.equals(ticket),
        );
      final existing = await matching.getSingleOrNull();
      final issued = direction == DmPushTicketDirection.issued;
      if (issued) {
        final hash = dmPushTicketHash(ticket);
        if (await isRevoked(ownerPubkey, hash)) return false;
        if (!locallyMinted && existing?.locallyMinted != true) {
          final policy = await handoffFor(
            ownerPubkey: ownerPubkey,
            peerPubkey: peerPubkey,
          );
          final through = policy?.hardRevokedThrough;
          // Recovery has the authenticated rumor's seconds, not a common
          // physical clock across devices. A same-second rumor is ambiguous.
          if (through != null &&
              rumorCreatedAt != null &&
              rumorCreatedAt <= through) {
            await revoke(
              ownerPubkey: ownerPubkey,
              tickets: {ticket: hash},
              revokedAt: through,
            );
            return false;
          }
        }
      }
      if (existing != null) {
        final earliest = existing.earliestRumorCreatedAt;
        if (issued &&
            rumorCreatedAt != null &&
            (earliest == null || rumorCreatedAt < earliest)) {
          await (update(
            dmPushTicketEntries,
          )..whereSamePrimaryKey(existing)).write(
            DmPushTicketEntriesCompanion(
              earliestRumorCreatedAt: Value(rumorCreatedAt),
            ),
          );
        }
        return false;
      }
      await into(dmPushTicketEntries).insert(
        DmPushTicketEntriesCompanion.insert(
          ownerPubkey: ownerPubkey,
          peerPubkey: peerPubkey,
          direction: direction,
          ticket: ticket,
          notifyUrl: Value(notifyUrl),
          locallyMinted: Value(issued && locallyMinted),
          earliestRumorCreatedAt: Value(issued ? rumorCreatedAt : null),
          updatedAt: updatedAt,
        ),
      );
      final pruned =
          await (select(dmPushTicketEntries)
                ..where(
                  (t) =>
                      t.ownerPubkey.equals(ownerPubkey) &
                      t.peerPubkey.equals(peerPubkey) &
                      t.direction.equalsValue(direction),
                )
                ..orderBy([
                  (t) => OrderingTerm.desc(t.updatedAt),
                  (t) => OrderingTerm.desc(t.ticket),
                ])
                ..limit(-1, offset: maxTicketsPerPeer))
              .get();
      if (pruned.isEmpty) return true;
      final prunedTickets = [for (final row in pruned) row.ticket];
      await (delete(dmPushTicketEntries)..where(
            (t) =>
                t.ownerPubkey.equals(ownerPubkey) &
                t.peerPubkey.equals(peerPubkey) &
                t.direction.equalsValue(direction) &
                t.ticket.isIn(prunedTickets),
          ))
          .go();
      if (hashPruned != null) {
        await _insertRevocations(
          ownerPubkey,
          [for (final pruned in prunedTickets) hashPruned(pruned)],
          updatedAt,
        );
      }
      return true;
    }

    return direction == DmPushTicketDirection.issued
        ? _ticketTransaction(insertAndPrune)
        : transaction(insertAndPrune);
  }

  /// The newest ticket stored for [peerPubkey] in [direction], or `null`.
  Future<String?> newestTicket({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
  }) => _newestForPeer(_eligible(ownerPubkey, direction), peerPubkey);

  /// Newest ticket explicitly issued for this endpoint. A null endpoint
  /// selects legacy unbound rows only.
  Future<String?> newestTicketForService({
    required String ownerPubkey,
    required String peerPubkey,
    required DmPushTicketDirection direction,
    required String? notifyUrl,
  }) => _newestForPeer(
    _eligible(ownerPubkey, direction)
      ..where((t) => t.notifyUrl.equalsNullable(notifyUrl)),
    peerPubkey,
  );

  Future<String?> _newestForPeer(
    SimpleSelectStatement<$DmPushTicketEntriesTable, DmPushTicketRow> query,
    String peerPubkey,
  ) async {
    final row =
        await (query
              ..where((t) => t.peerPubkey.equals(peerPubkey))
              ..limit(1))
            .getSingleOrNull();
    return row?.ticket;
  }

  SimpleSelectStatement<$DmPushTicketEntriesTable, DmPushTicketRow> _owned(
    String ownerPubkey,
    DmPushTicketDirection direction,
  ) => select(dmPushTicketEntries)
    ..where(
      (t) =>
          t.ownerPubkey.equals(ownerPubkey) &
          t.direction.equalsValue(direction),
    )
    ..orderBy([
      (t) => OrderingTerm.desc(t.updatedAt),
      (t) => OrderingTerm.desc(t.ticket),
    ]);

  // An ordering timestamp on a restored row may have been clamped. After a
  // dated hide, only a local mint or an authenticated rumor can date a grant.
  Expression<bool> _unknownAtCutoff($DmPushTicketEntriesTable t) =>
      t.locallyMinted.equals(false) &
      t.earliestRumorCreatedAt.isNull() &
      existsQuery(
        selectOnly(dmPushTicketHandoffs)
          ..addColumns([dmPushTicketHandoffs.peerPubkey])
          ..where(
            dmPushTicketHandoffs.ownerPubkey.equalsExp(t.ownerPubkey) &
                dmPushTicketHandoffs.peerPubkey.equalsExp(t.peerPubkey) &
                dmPushTicketHandoffs.hardRevokedThrough.isNotNull(),
          ),
      );

  SimpleSelectStatement<$DmPushTicketEntriesTable, DmPushTicketRow> _eligible(
    String owner,
    DmPushTicketDirection direction,
  ) {
    final rows = _owned(owner, direction);
    if (direction == DmPushTicketDirection.issued) {
      rows.where((t) => _unknownAtCutoff(t).not());
    }
    return rows;
  }

  /// Bearers withheld until authenticated evidence determines their age.
  Future<Set<String>> undatedAtCutoff(String owner) async => {
    for (final row in await (_owned(
      owner,
      DmPushTicketDirection.issued,
    )..where(_unknownAtCutoff)).get())
      row.ticket,
  };

  /// Issued grants whose age and current cutoff permit reuse.
  Future<List<DmPushTicketRow>> eligibleIssuedTo({
    required String ownerPubkey,
    required String peerPubkey,
  }) => (_eligible(
    ownerPubkey,
    DmPushTicketDirection.issued,
  )..where((t) => t.peerPubkey.equals(peerPubkey))).get();

  /// Every ticket [ownerPubkey] holds in [direction], newest first.
  Future<List<DmPushTicketRow>> ticketsFor({
    required String ownerPubkey,
    required DmPushTicketDirection direction,
  }) => _owned(ownerPubkey, direction).get();

  /// Every ticket [ownerPubkey] issued to [peerPubkey].
  Future<List<DmPushTicketRow>> issuedTo({
    required String ownerPubkey,
    required String peerPubkey,
  }) => (_owned(
    ownerPubkey,
    DmPushTicketDirection.issued,
  )..where((t) => t.peerPubkey.equals(peerPubkey))).get();

  /// Records a hard block/mute before policy persistence can complete. The
  /// edge belongs to the captured account and peers even after an unblock.
  /// Its cutoff is retained for previously unknown historical self-copies.
  Future<void> hardRevokePeers({
    required String ownerPubkey,
    required Set<String> peers,
    required int? through,
    Set<String> knownHashes = const {},
  }) {
    final owner = ownerPubkey.toLowerCase();
    final targets = {for (final peer in peers) peer.toLowerCase()}
      ..remove('')
      ..remove(owner);
    if (owner.isEmpty || targets.isEmpty) return Future.value();
    return _ticketTransaction(() async {
      for (final peer in targets) {
        final policy = await handoffFor(ownerPubkey: owner, peerPubkey: peer);
        final previous = policy?.hardRevokedThrough;
        if (through != null && (previous == null || previous < through)) {
          await into(dmPushTicketHandoffs).insertOnConflictUpdate(
            DmPushTicketHandoffsCompanion.insert(
              ownerPubkey: owner,
              peerPubkey: peer,
              hardRevokedThrough: Value(through),
            ),
          );
        }
        final rows = await issuedTo(ownerPubkey: owner, peerPubkey: peer);
        final revoked = <String, String>{};
        for (final row in rows) {
          final hash = dmPushTicketHash(row.ticket);
          // A known local mint remaining after a cutoff committed was minted
          // after it. Replaying the same (or an older) edge cannot revoke it.
          final rawTime = row.earliestRumorCreatedAt;
          final issuedAt = row.locallyMinted
              ? min(row.updatedAt, rawTime ?? row.updatedAt)
              : rawTime;
          final precedesEdge =
              through != null &&
              issuedAt != null &&
              issuedAt <= through &&
              !(row.locallyMinted && previous != null && through <= previous);
          if (knownHashes.contains(hash) || precedesEdge) {
            revoked[row.ticket] = hash;
          }
        }
        if (revoked.isEmpty && knownHashes.isEmpty) continue;
        await revoke(
          ownerPubkey: owner,
          tickets: revoked,
          revokedHashes: knownHashes,
          revokedAt: through ?? 0,
        );
      }
    });
  }

  /// Emits every ticket [ownerPubkey] holds in [direction] whenever they
  /// change.
  Stream<List<DmPushTicketRow>> watchTickets({
    required String ownerPubkey,
    required DmPushTicketDirection direction,
  }) => _owned(ownerPubkey, direction).watch();

  /// Revokes [tickets], a map from each issued ticket to its hash: their
  /// issued rows are deleted and their hashes, with any other
  /// [revokedHashes], are kept as tombstones. A hash already revoked keeps its
  /// first revocation time.
  ///
  /// Order matters: hashes are listed newest first, as the published list
  /// is, and the first one is recorded as the newest.
  Future<void> revoke({
    required String ownerPubkey,
    required Map<String, String> tickets,
    required int revokedAt,
    Set<String> revokedHashes = const {},
  }) => _ticketTransaction(() async {
    await _insertRevocations(ownerPubkey, [
      ...tickets.values,
      ...revokedHashes,
    ], revokedAt);
    if (tickets.isEmpty) return;
    await (delete(dmPushTicketEntries)..where(
          (t) =>
              t.ownerPubkey.equals(ownerPubkey) &
              t.direction.equalsValue(DmPushTicketDirection.issued) &
              t.ticket.isIn(tickets.keys),
        ))
        .go();
  });

  /// Records revocations another device published: [revokedAt] maps each
  /// hash, newest first, to the time it was published, which it keeps as its
  /// revocation time so it sorts with this device's own revocations. Issued
  /// tickets whose hash is among them are deleted. A hash already revoked
  /// keeps its first time.
  Future<void> absorbRevocations({
    required String ownerPubkey,
    required Map<String, int> revokedAt,
    required Iterable<String> revokedTickets,
  }) => _ticketTransaction(() async {
    for (final MapEntry(key: hash, value: at)
        in revokedAt.entries.toList().reversed) {
      await into(dmPushTicketRevocations).insert(
        DmPushTicketRevocationsCompanion.insert(
          ownerPubkey: ownerPubkey,
          ticketHash: hash,
          revokedAt: at,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
    final tickets = revokedTickets.toList();
    if (tickets.isEmpty) return;
    await (delete(dmPushTicketEntries)..where(
          (t) =>
              t.ownerPubkey.equals(ownerPubkey) &
              t.direction.equalsValue(DmPushTicketDirection.issued) &
              t.ticket.isIn(tickets),
        ))
        .go();
  });

  /// Whether [ownerPubkey] revoked the ticket with [ticketHash].
  Future<bool> isRevoked(String ownerPubkey, String ticketHash) async =>
      await (select(dmPushTicketRevocations)..where(
            (t) =>
                t.ownerPubkey.equals(ownerPubkey) &
                t.ticketHash.equals(ticketHash),
          ))
          .getSingleOrNull() !=
      null;

  /// Records [hashesNewestFirst] as revoked at [revokedAt], keeping the first
  /// revocation of a hash already recorded. They are inserted oldest first,
  /// so insertion order breaks ties between equal times.
  Future<void> _insertRevocations(
    String ownerPubkey,
    List<String> hashesNewestFirst,
    int revokedAt,
  ) async {
    for (final hash in hashesNewestFirst.reversed) {
      await into(dmPushTicketRevocations).insert(
        DmPushTicketRevocationsCompanion.insert(
          ownerPubkey: ownerPubkey,
          ticketHash: hash,
          revokedAt: revokedAt,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
  }

  static const _revokedNewestFirst =
      'SELECT ticket_hash '
      'FROM dm_push_ticket_revocations WHERE owner_pubkey = ? '
      'ORDER BY revoked_at DESC, rowid DESC';

  Selectable<String> _revocations(String ownerPubkey) => customSelect(
    _revokedNewestFirst,
    variables: [Variable.withString(ownerPubkey)],
    readsFrom: {dmPushTicketRevocations},
  ).map((row) => row.read<String>('ticket_hash'));

  /// The hash of every ticket [ownerPubkey] revoked, newest first: by
  /// revocation time, then by the order they were recorded in.
  Future<Set<String>> revokedHashes(String ownerPubkey) async => {
    ...await _revocations(ownerPubkey).get(),
  };

  /// Emits [revokedHashes] whenever they change.
  Stream<Set<String>> watchRevokedHashes(String ownerPubkey) =>
      _revocations(ownerPubkey).watch().map((hashes) => {...hashes});

  SimpleSelectStatement<$DmPushTicketHandoffsTable, DmPushTicketHandoffRow>
  _handoff(String ownerPubkey, String peerPubkey) =>
      select(dmPushTicketHandoffs)..where(
        (t) =>
            t.ownerPubkey.equals(ownerPubkey) & t.peerPubkey.equals(peerPubkey),
      );

  UpdateStatement<$DmPushTicketHandoffsTable, DmPushTicketHandoffRow>
  _updateHandoff(String ownerPubkey, String peerPubkey) =>
      update(dmPushTicketHandoffs)..where(
        (t) =>
            t.ownerPubkey.equals(ownerPubkey) & t.peerPubkey.equals(peerPubkey),
      );

  /// Every handoff row of [ownerPubkey].
  Future<List<DmPushTicketHandoffRow>> handoffsFor(String ownerPubkey) =>
      (select(
        dmPushTicketHandoffs,
      )..where((t) => t.ownerPubkey.equals(ownerPubkey))).get();

  /// The handoff row of [ownerPubkey] for [peerPubkey], or `null`.
  Future<DmPushTicketHandoffRow?> handoffFor({
    required String ownerPubkey,
    required String peerPubkey,
  }) => _handoff(ownerPubkey, peerPubkey).getSingleOrNull();

  /// How many of [ownerPubkey]'s contacts had a handoff queued at or after
  /// [since]: what the daily limit counts.
  Future<int> handoffsQueuedSince(String ownerPubkey, int since) async {
    final count = dmPushTicketHandoffs.peerPubkey.count();
    final query = selectOnly(dmPushTicketHandoffs)
      ..addColumns([count])
      ..where(
        dmPushTicketHandoffs.ownerPubkey.equals(ownerPubkey) &
            dmPushTicketHandoffs.queuedAt.isBiggerOrEqualValue(since),
      );
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Records that a handoff of the ticket with [ticketHash] was queued for
  /// [peerPubkey] at [queuedAt].
  ///
  /// `queued_at` has two uses, both read from this row: it is what the daily
  /// limit counts ([handoffsQueuedSince]), and it is the latest known send of
  /// the ticket, from which [recordHandoffDelivered] works out how many
  /// resends some device already sent. Both want the latest send, so one
  /// column serves.
  ///
  /// A ticket already sent before counts one more resend, delivered or not,
  /// and keeps the time it was first queued and first delivered. Any other
  /// ticket starts over: first queued now, undelivered, with no resends. The
  /// time the contact was found capable is kept either way.
  Future<void> recordHandoffQueued({
    required String ownerPubkey,
    required String peerPubkey,
    required String ticketHash,
    required int queuedAt,
  }) => transaction(() async {
    final existing = await _handoff(ownerPubkey, peerPubkey).getSingleOrNull();
    if (existing != null &&
        existing.ticketHash == ticketHash &&
        (existing.queuedAt != null || existing.deliveredAt != null)) {
      await _updateHandoff(ownerPubkey, peerPubkey).write(
        DmPushTicketHandoffsCompanion(
          queuedAt: Value(queuedAt),
          firstQueuedAt: Value(
            existing.firstQueuedAt ?? existing.deliveredAt ?? queuedAt,
          ),
          resends: Value(min(existing.resends + 1, maxHandoffResends)),
        ),
      );
      return;
    }
    await into(dmPushTicketHandoffs).insertOnConflictUpdate(
      DmPushTicketHandoffsCompanion.insert(
        ownerPubkey: ownerPubkey,
        peerPubkey: peerPubkey,
        ticketHash: Value(ticketHash),
        queuedAt: Value(queuedAt),
        firstQueuedAt: Value(queuedAt),
        deliveredAt: const Value(null),
        resends: const Value(0),
        capableAt: Value(existing?.capableAt),
      ),
    );
  });

  /// Records that the handoff of the ticket with [ticketHash] reached
  /// [peerPubkey] at [deliveredAt]. The earliest delivery time of a ticket is
  /// kept, so devices that learn of deliveries in any order agree on it.
  ///
  /// [seenAt] is set for a handoff another device sent, read from its
  /// self-copy: it is the copy's send time. The latest send time seen sets
  /// the daily window, and every resend delay of [resendDelays] (seconds)
  /// that had elapsed between the earliest delivery and that time counts as
  /// a resend some device already sent. A delivery of another ticket than
  /// the one recorded replaces it.
  Future<void> recordHandoffDelivered({
    required String ownerPubkey,
    required String peerPubkey,
    required String ticketHash,
    required int deliveredAt,
    int? seenAt,
    List<int> resendDelays = const [],
  }) => transaction(() async {
    final existing = await _handoff(ownerPubkey, peerPubkey).getSingleOrNull();
    final same = existing != null && existing.ticketHash == ticketHash;
    final delivered = same && existing.deliveredAt != null
        ? min(existing.deliveredAt!, deliveredAt)
        : deliveredAt;
    final latest = [
      if (same && existing.queuedAt != null) existing.queuedAt!,
      ?seenAt,
    ];
    final latestSent = latest.isEmpty ? null : latest.reduce(max);
    final elapsed = latestSent == null
        ? 0
        : resendDelays.where((delay) => delivered + delay <= latestSent).length;
    final firstQueued = same && existing.firstQueuedAt != null
        ? min(existing.firstQueuedAt!, delivered)
        : delivered;
    await into(dmPushTicketHandoffs).insertOnConflictUpdate(
      DmPushTicketHandoffsCompanion.insert(
        ownerPubkey: ownerPubkey,
        peerPubkey: peerPubkey,
        ticketHash: Value(ticketHash),
        queuedAt: Value(latestSent ?? delivered),
        firstQueuedAt: Value(firstQueued),
        deliveredAt: Value(delivered),
        resends: Value(
          min(max(same ? existing.resends : 0, elapsed), maxHandoffResends),
        ),
        capableAt: Value(existing?.capableAt),
      ),
    );
  });

  /// Records that [peerPubkey]'s tickets wait to be revoked unless they still
  /// qualify, since [since], keeping an earlier time already recorded.
  Future<void> deferRevocationCheck({
    required String ownerPubkey,
    required String peerPubkey,
    required int since,
  }) => _ticketTransaction(() async {
    final existing = await _handoff(ownerPubkey, peerPubkey).getSingleOrNull();
    if (existing == null) {
      await into(dmPushTicketHandoffs).insert(
        DmPushTicketHandoffsCompanion.insert(
          ownerPubkey: ownerPubkey,
          peerPubkey: peerPubkey,
          revocationCheckSince: Value(since),
        ),
      );
    } else if (existing.revocationCheckSince == null) {
      await _updateHandoff(ownerPubkey, peerPubkey).write(
        DmPushTicketHandoffsCompanion(revocationCheckSince: Value(since)),
      );
    }
  });

  Selectable<String> _deferredPeers(String ownerPubkey) =>
      (select(dmPushTicketHandoffs)
            ..where(
              (t) =>
                  t.ownerPubkey.equals(ownerPubkey) &
                  t.revocationCheckSince.isNotNull(),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.revocationCheckSince)]))
          .map((row) => row.peerPubkey);

  /// The contacts of [ownerPubkey] whose revocation waits, oldest first.
  Future<List<String>> deferredRevocationChecks(String ownerPubkey) =>
      _deferredPeers(ownerPubkey).get();

  /// Emits the pending contacts whenever a revocation check changes.
  Stream<List<String>> watchDeferredRevocationChecks(String ownerPubkey) =>
      _deferredPeers(ownerPubkey).watch();

  /// Clears the waiting revocation of [peerPubkey], decided either way.
  Future<void> clearRevocationCheck({
    required String ownerPubkey,
    required String peerPubkey,
  }) => withTicketMutation(
    () => _updateHandoff(ownerPubkey, peerPubkey).write(
      const DmPushTicketHandoffsCompanion(revocationCheckSince: Value(null)),
    ),
  );

  /// Records that a message from [peerPubkey] carried a ticket at
  /// [capableAt], keeping the first time.
  Future<void> markHandoffCapable({
    required String ownerPubkey,
    required String peerPubkey,
    required int capableAt,
  }) => transaction(() async {
    final existing = await _handoff(ownerPubkey, peerPubkey).getSingleOrNull();
    if (existing == null) {
      await into(dmPushTicketHandoffs).insert(
        DmPushTicketHandoffsCompanion.insert(
          ownerPubkey: ownerPubkey,
          peerPubkey: peerPubkey,
          capableAt: Value(capableAt),
        ),
      );
    } else if (existing.capableAt == null) {
      await _updateHandoff(ownerPubkey, peerPubkey).write(
        DmPushTicketHandoffsCompanion(capableAt: Value(capableAt)),
      );
    }
  });

  /// Deletes every ticket and revocation of [ownerPubkey], and the DM alert
  /// requests that present its tickets and its handoff state, returning how
  /// many tickets.
  ///
  /// Owners are stored in lowercase, so [ownerPubkey] is compared that way.
  Future<int> clearAllForUser(String ownerPubkey) =>
      _ticketTransaction(() async {
        final owner = ownerPubkey.toLowerCase();
        await attachedDatabase.dmNotifyRequestsDao.clearAllForUser(owner);
        await (delete(
          dmPushTicketHandoffs,
        )..where((t) => t.ownerPubkey.equals(owner))).go();
        await (delete(
          dmPushTicketRevocations,
        )..where((t) => t.ownerPubkey.equals(owner))).go();
        return (delete(
          dmPushTicketEntries,
        )..where((t) => t.ownerPubkey.equals(owner))).go();
      });

  /// Deletes the tickets, revocations, DM alert requests and handoff state
  /// of every owner outside [keepOwnerPubkeys], returning how many tickets.
  ///
  /// Owners are stored in lowercase, so the keep set is compared that way: a
  /// mixed-case key in it must not get a known account's rows deleted.
  Future<int> deleteForOwnersNotIn(Set<String> keepOwnerPubkeys) =>
      _ticketTransaction(() async {
        final keep = {for (final key in keepOwnerPubkeys) key.toLowerCase()};
        await attachedDatabase.dmNotifyRequestsDao.deleteForOwnersNotIn(keep);
        await (delete(
          dmPushTicketHandoffs,
        )..where((t) => t.ownerPubkey.isNotIn(keep))).go();
        await (delete(
          dmPushTicketRevocations,
        )..where((t) => t.ownerPubkey.isNotIn(keep))).go();
        return (delete(
          dmPushTicketEntries,
        )..where((t) => t.ownerPubkey.isNotIn(keep))).go();
      });

  /// Rebuilds tickets from stored 1:1 messages that carry the ticket tag: a
  /// peer's message gives a `received` ticket from its sender, the owner's
  /// own message an `issued` one to the other participant.
  ///
  /// Each ticket keeps the `created_at` of the first message that carried it.
  /// Like live ingestion, only the first well-formed bearer in a rumor counts.
  /// Restore the third element of an exact three-element ticket tag as its
  /// endpoint only if every occurrence for that bearer agrees.
  /// Legacy tags and conflicting bindings leave it unbound. Existing rows
  /// keep their original binding, including an explicitly unbound ticket.
  Future<void> backfillFromDirectMessages() => _ticketTransaction(() async {
    await customStatement('''
WITH ticket_tags AS (
  SELECT m.owner_pubkey AS owner, m.id AS message_id,
    CASE m.owner_pubkey
      WHEN json_extract(c.participant_pubkeys, '\$[0]') THEN
        json_extract(c.participant_pubkeys, '\$[1]')
      WHEN json_extract(c.participant_pubkeys, '\$[1]') THEN
        json_extract(c.participant_pubkeys, '\$[0]')
    END AS peer,
    m.sender_pubkey AS sender,
    CASE WHEN m.sender_pubkey = m.owner_pubkey
      THEN 'issued' ELSE 'received' END AS direction,
    t.key AS tag_index, json_extract(t.value, '\$[1]') AS ticket,
    CASE WHEN json_array_length(t.value) = 3
           AND json_type(t.value, '\$[2]') = 'text'
      THEN NULLIF(json_extract(t.value, '\$[2]'), '') END AS notify_url,
    m.created_at AS created_at
  FROM direct_messages AS m
  JOIN conversations AS c
    ON c.id = m.conversation_id AND c.owner_pubkey = m.owner_pubkey
  JOIN json_each(
    CASE WHEN json_valid(m.tags_json) THEN m.tags_json ELSE '[]' END
  ) AS t
  WHERE m.owner_pubkey <> ''
    AND m.message_kind IN (14, 15)
    AND c.is_group = 0
    AND json_valid(c.participant_pubkeys)
    AND json_array_length(c.participant_pubkeys) = 2
    AND typeof(t.key) = 'integer'
    AND t.type = 'array'
    AND json_extract(t.value, '\$[0]') = '$dmPushTicketTag'
), valid_tags AS (
  SELECT *, FIRST_VALUE(ticket) OVER (
    PARTITION BY owner, message_id ORDER BY tag_index
  ) AS first_ticket
  FROM ticket_tags
  WHERE typeof(peer) = 'text' AND peer <> '' AND peer <> owner
    AND (sender = owner OR sender = peer)
    AND typeof(ticket) = 'text' AND length(ticket) = 64
    AND ticket NOT GLOB '*[^0-9a-f]*'
)
INSERT OR IGNORE INTO dm_push_tickets
  (owner_pubkey, peer_pubkey, direction, ticket, notify_url, updated_at)
SELECT owner, peer, direction, ticket,
  CASE WHEN COUNT(notify_url) = COUNT(*) AND MIN(notify_url) = MAX(notify_url)
    THEN MIN(notify_url) END,
  MIN(created_at)
FROM valid_tags WHERE ticket = first_ticket
GROUP BY owner, peer, direction, ticket
''');
    // The historical message timestamp may have been clamped for display.
    // Backfilled issued rows remain undated until live authenticated evidence
    // establishes their age. Repeating the backfill preserves that evidence.
    final revokedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    // An older build can lower the schema version and cause this migration
    // to run again. Remove revoked rows before applying the per-peer cap.
    final ownersWithRevocations = await customSelect(
      'SELECT DISTINCT owner_pubkey FROM dm_push_ticket_revocations',
    ).map((row) => row.read<String>('owner_pubkey')).get();
    for (final owner in ownersWithRevocations) {
      final revoked = await revokedHashes(owner);
      final issued = await ticketsFor(
        ownerPubkey: owner,
        direction: DmPushTicketDirection.issued,
      );
      final restored = <String, String>{};
      for (final row in issued) {
        final hash = dmPushTicketHash(row.ticket);
        if (revoked.contains(hash)) restored[row.ticket] = hash;
      }
      if (restored.isNotEmpty) {
        await revoke(
          ownerPubkey: owner,
          tickets: restored,
          revokedAt: revokedAt,
        );
      }
    }
    // Keep revocation authority before dropping historical issued tickets.
    // Received tickets belong to the peer and need no local tombstone.
    final pruned = await customSelect('''
SELECT owner_pubkey, ticket FROM (
  SELECT owner_pubkey, direction, ticket, updated_at, ROW_NUMBER() OVER (
    PARTITION BY owner_pubkey, peer_pubkey, direction
    ORDER BY updated_at DESC, ticket DESC
  ) AS position FROM dm_push_tickets
) WHERE position > $maxTicketsPerPeer AND direction = 'issued'
ORDER BY updated_at DESC, ticket DESC
''').get();
    final hashesByOwner = <String, List<String>>{};
    for (final row in pruned) {
      hashesByOwner
          .putIfAbsent(row.read<String>('owner_pubkey'), () => [])
          .add(dmPushTicketHash(row.read<String>('ticket')));
    }
    for (final entry in hashesByOwner.entries) {
      await _insertRevocations(entry.key, entry.value, revokedAt);
    }
    await customStatement('''
DELETE FROM dm_push_tickets WHERE rowid IN (
  SELECT rowid FROM (
    SELECT rowid, ROW_NUMBER() OVER (
      PARTITION BY owner_pubkey, peer_pubkey, direction
      ORDER BY updated_at DESC, ticket DESC
    ) AS position FROM dm_push_tickets
  ) WHERE position > $maxTicketsPerPeer
)
''');
  });
}
