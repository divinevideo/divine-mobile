// ABOUTME: Data access for the owner-scoped retry state of DM alert requests:
// ABOUTME: the exact request each recipient wrap was built with.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

part 'dm_notify_requests_dao.g.dart';

/// Stores [DmNotifyRequests]. Its values are credentials: never log a request
/// body or proof, and never put one in an exception message.
///
/// Never interpolate a [DmNotifyRequestRow] or companion into a log: their
/// generated `toString` prints the body and the proof.
@DriftAccessor(tables: [DmNotifyRequests])
class DmNotifyRequestsDao extends DatabaseAccessor<AppDatabase>
    with _$DmNotifyRequestsDaoMixin {
  DmNotifyRequestsDao(super.attachedDatabase);

  /// Keeps the request built with [wrapId], a recipient wrap that reached a
  /// relay, and forgets the undelivered request of any other wrap of queued
  /// DM [outgoingId]. [acked] records that the Divine relay already accepted
  /// the wrap; [ackWatchUntil] is when the watch for that ACK ends at the
  /// latest. A shorter watch never moves the deadline back.
  ///
  /// A request already stored for [wrapId] keeps its bytes, so a retry of the
  /// same wrap sends what it was built with; an ACK is only ever added.
  Future<void> keep({
    required String ownerPubkey,
    required String wrapId,
    required String? outgoingId,
    required String requestBody,
    required String proofJson,
    required int expiresAt,
    bool acked = false,
    int? ackWatchUntil,
  }) => transaction(() async {
    if (outgoingId != null) {
      // The queue key identifies the rumor (and the recipient for groups).
      // Serialize this read and insert with the parent's cancellation.
      if (!await attachedDatabase.outgoingDmsDao.hasLiveParent(
        id: outgoingId,
        ownerPubkey: ownerPubkey,
      )) {
        return;
      }
      await (delete(dmNotifyRequests)..where(
            (t) =>
                t.ownerPubkey.equals(ownerPubkey) &
                t.outgoingId.equals(outgoingId) &
                t.delivered.equals(false) &
                t.wrapId.equals(wrapId).not(),
          ))
          .go();
    }
    await into(dmNotifyRequests).insert(
      DmNotifyRequestsCompanion.insert(
        ownerPubkey: ownerPubkey,
        wrapId: wrapId,
        outgoingId: Value(outgoingId),
        requestBody: requestBody,
        proofJson: proofJson,
        expiresAt: expiresAt,
        divineAcked: Value(acked),
        ackWatchUntil: Value(ackWatchUntil),
      ),
      onConflict: DoUpdate(
        (old) => DmNotifyRequestsCompanion.custom(
          divineAcked: acked ? const Constant(true) : old.divineAcked,
          ackWatchUntil: ackWatchUntil == null
              ? old.ackWatchUntil
              : Variable<int>(ackWatchUntil).iif(
                  old.ackWatchUntil.isNull() |
                      old.ackWatchUntil.isSmallerThanValue(ackWatchUntil),
                  old.ackWatchUntil,
                ),
        ),
      ),
    );
  });

  /// Records that the Divine relay accepted [wrapId]. Returns whether a
  /// request was stored for it.
  Future<bool> markAcked(String ownerPubkey, String wrapId) async =>
      await _whereWrap(
        ownerPubkey,
        wrapId,
      ).write(const DmNotifyRequestsCompanion(divineAcked: Value(true))) >
      0;

  /// Records that [wrapId]'s delivery was finalized. Returns whether a
  /// request was stored for it. Call it inside the transaction that
  /// finalizes the delivery, so the two commit together.
  Future<bool> markDelivered(String ownerPubkey, String wrapId) async =>
      await _whereWrap(
        ownerPubkey,
        wrapId,
      ).write(const DmNotifyRequestsCompanion(delivered: Value(true))) >
      0;

  UpdateStatement<DmNotifyRequests, DmNotifyRequestRow> _whereWrap(
    String ownerPubkey,
    String wrapId,
  ) => update(dmNotifyRequests)
    ..where((t) => t.ownerPubkey.equals(ownerPubkey) & t.wrapId.equals(wrapId));

  /// The request stored for [wrapId], or `null`.
  Future<DmNotifyRequestRow?> find(String ownerPubkey, String wrapId) =>
      (select(dmNotifyRequests)..where(
            (t) => t.ownerPubkey.equals(ownerPubkey) & t.wrapId.equals(wrapId),
          ))
          .getSingleOrNull();

  /// Every request of [ownerPubkey] whose delivery was finalized.
  Future<List<DmNotifyRequestRow>> deliveredFor(String ownerPubkey) =>
      (select(dmNotifyRequests)..where(
            (t) => t.ownerPubkey.equals(ownerPubkey) & t.delivered.equals(true),
          ))
          .get();

  /// Reserves one of [maxAttempts] HTTP attempts before the caller posts.
  /// A process that dies after reserving still consumes that attempt.
  Future<int?> reserveAttempt(
    String ownerPubkey,
    String wrapId, {
    required int maxAttempts,
    bool Function()? isCurrent,
  }) => transaction(() async {
    final row = await find(ownerPubkey, wrapId);
    if (isCurrent?.call() == false) return null;
    if (row == null || !row.delivered || !row.divineAcked) return null;
    if (row.attempts >= maxAttempts) {
      await remove(ownerPubkey, wrapId);
      return null;
    }
    final attempts = row.attempts + 1;
    await _whereWrap(
      ownerPubkey,
      wrapId,
    ).write(DmNotifyRequestsCompanion(attempts: Value(attempts)));
    return attempts;
  });

  /// Deletes [wrapId]'s request.
  Future<void> remove(String ownerPubkey, String wrapId) =>
      (delete(dmNotifyRequests)..where(
            (t) => t.ownerPubkey.equals(ownerPubkey) & t.wrapId.equals(wrapId),
          ))
          .go();

  /// Deletes [wrapId]'s request only while it is delivered and not ACKed, in
  /// one statement after the persisted watch deadline. An ACK or a later
  /// deadline recorded since the caller read the row preserves it.
  Future<bool> discardUnacked(
    String ownerPubkey,
    String wrapId, {
    int? nowSeconds,
  }) async =>
      await (delete(dmNotifyRequests)..where(
            (t) =>
                t.ownerPubkey.equals(ownerPubkey) &
                t.wrapId.equals(wrapId) &
                t.delivered.equals(true) &
                t.divineAcked.equals(false) &
                (t.ackWatchUntil.isNull() |
                    t.ackWatchUntil.isSmallerOrEqualValue(
                      nowSeconds ??
                          DateTime.now().millisecondsSinceEpoch ~/ 1000,
                    )),
          ))
          .go() >
      0;

  /// Deletes the undelivered requests of queued DM [outgoingId], returning
  /// how many. Queue row ids are unique across accounts, so this needs no
  /// owner and cannot miss after an account switch.
  Future<int> discardKept(String outgoingId) => discardKeptFor([outgoingId]);

  /// Deletes the undelivered requests of the queued DMs [outgoingIds],
  /// returning how many.
  Future<int> discardKeptFor(Iterable<String> outgoingIds) {
    final ids = outgoingIds.toList(growable: false);
    if (ids.isEmpty) return Future.value(0);
    return (delete(dmNotifyRequests)..where(
          (t) => t.outgoingId.isIn(ids) & t.delivered.equals(false),
        ))
        .go();
  }

  /// Deletes every request that expired by [nowSeconds], returning how many.
  Future<int> deleteExpired(int nowSeconds) => (delete(
    dmNotifyRequests,
  )..where((t) => t.expiresAt.isSmallerOrEqualValue(nowSeconds))).go();

  /// Deletes every request of [ownerPubkey], returning how many.
  Future<int> clearAllForUser(String ownerPubkey) =>
      (delete(
            dmNotifyRequests,
          )..where(
            (t) => t.ownerPubkey.lower().equals(ownerPubkey.toLowerCase()),
          ))
          .go();

  /// Deletes the requests of every owner outside [keepOwnerPubkeys],
  /// returning how many.
  Future<int> deleteForOwnersNotIn(Set<String> keepOwnerPubkeys) =>
      (delete(dmNotifyRequests)..where(
            (t) => t.ownerPubkey.lower().isNotIn({
              for (final key in keepOwnerPubkeys) key.toLowerCase(),
            }),
          ))
          .go();
}
