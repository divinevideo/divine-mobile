// ABOUTME: DAO for when each account last visited other people's profiles.
// ABOUTME: One row per account and person, never moved back in time.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

part 'profile_visits_dao.g.dart';

@DriftAccessor(tables: [ProfileVisits])
class ProfileVisitsDao extends DatabaseAccessor<AppDatabase>
    with _$ProfileVisitsDaoMixin {
  ProfileVisitsDao(super.attachedDatabase);

  /// How long a visit is remembered, matching the watch history it is read
  /// beside.
  static const Duration retention = Duration(days: 365);

  /// Records that [ownerPubkey] visited [profilePubkey] at [visitedAt].
  ///
  /// An older visit than the one stored changes nothing.
  Future<void> recordVisit({
    required String ownerPubkey,
    required String profilePubkey,
    required DateTime visitedAt,
  }) {
    final visitedAtMs = visitedAt.millisecondsSinceEpoch;
    return into(profileVisits).insert(
      ProfileVisitsCompanion.insert(
        ownerPubkey: ownerPubkey,
        profilePubkey: profilePubkey,
        visitedAt: visitedAtMs,
      ),
      onConflict: DoUpdate(
        (_) => ProfileVisitsCompanion(visitedAt: Value(visitedAtMs)),
        where: (stored) => stored.visitedAt.isSmallerThanValue(visitedAtMs),
      ),
    );
  }

  /// When [ownerPubkey] last visited [profilePubkey], or null when it never
  /// did.
  Future<DateTime?> lastVisit({
    required String ownerPubkey,
    required String profilePubkey,
  }) async {
    final row =
        await (select(profileVisits)..where(
              (t) =>
                  t.ownerPubkey.equals(ownerPubkey) &
                  t.profilePubkey.equals(profilePubkey),
            ))
            .getSingleOrNull();
    return row == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(row.visitedAt);
  }

  /// Deletes every visit [ownerPubkey] made, returning how many.
  Future<int> deleteAllForOwner(String ownerPubkey) {
    return (delete(
      profileVisits,
    )..where((t) => t.ownerPubkey.equals(ownerPubkey))).go();
  }

  /// Deletes the visits of every account outside [keepOwnerPubkeys],
  /// returning how many.
  Future<int> deleteForOwnersNotIn(Set<String> keepOwnerPubkeys) {
    return (delete(
      profileVisits,
    )..where((t) => t.ownerPubkey.isNotIn(keepOwnerPubkeys))).go();
  }

  /// Deletes the visits older than [retention] at [now], returning how many.
  Future<int> deleteExpired(DateTime now) {
    final cutoff = now.subtract(retention).millisecondsSinceEpoch;
    return (delete(
      profileVisits,
    )..where((t) => t.visitedAt.isSmallerThanValue(cutoff))).go();
  }
}
