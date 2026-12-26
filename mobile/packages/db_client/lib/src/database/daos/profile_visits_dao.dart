// ABOUTME: DAO for when each account last visited other people's profiles.
// ABOUTME: One row per account and person, never moved back in time.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

part 'profile_visits_dao.g.dart';

@DriftAccessor(tables: [ProfileVisits, AuthorVideoWatches])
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

  /// Keeps the first playback even if the same publication is edited.
  Future<void> recordPlayback({
    required String ownerPubkey,
    required String authorPubkey,
    required String videoKey,
    required DateTime at,
  }) => into(authorVideoWatches).insert(
    AuthorVideoWatchesCompanion.insert(
      ownerPubkey: ownerPubkey,
      authorPubkey: authorPubkey,
      videoKey: videoKey,
      watchedAt: at.millisecondsSinceEpoch,
    ),
    mode: InsertMode.insertOrIgnore,
  );

  /// The primary key covers both filters, including a batch of visible authors.
  Future<List<AuthorVideoWatch>> playbacks(
    String owner,
    Iterable<String> authors,
  ) =>
      (select(authorVideoWatches)..where(
            (t) => t.ownerPubkey.equals(owner) & t.authorPubkey.isIn(authors),
          ))
          .get();

  /// Deletes every visit [ownerPubkey] made, returning how many.
  Future<int> deleteAllForOwner(String ownerPubkey) => transaction(() async {
    final watches = await (delete(
      authorVideoWatches,
    )..where((t) => t.ownerPubkey.equals(ownerPubkey))).go();
    final visits = await (delete(
      profileVisits,
    )..where((t) => t.ownerPubkey.equals(ownerPubkey))).go();
    return visits + watches;
  });

  /// Deletes the visits of every account outside [keepOwnerPubkeys],
  /// returning how many.
  Future<int> deleteForOwnersNotIn(Set<String> keepOwnerPubkeys) =>
      transaction(() async {
        final watches = await (delete(
          authorVideoWatches,
        )..where((t) => t.ownerPubkey.isNotIn(keepOwnerPubkeys))).go();
        final visits = await (delete(
          profileVisits,
        )..where((t) => t.ownerPubkey.isNotIn(keepOwnerPubkeys))).go();
        return visits + watches;
      });

  /// Deletes the visits older than [retention] at [now], returning how many.
  Future<int> deleteExpired(DateTime now) {
    final cutoff = now.subtract(retention).millisecondsSinceEpoch;
    return (delete(
      profileVisits,
    )..where((t) => t.visitedAt.isSmallerThanValue(cutoff))).go();
  }
}
