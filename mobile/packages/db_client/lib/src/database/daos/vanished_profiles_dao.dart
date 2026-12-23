// ABOUTME: Data Access Object for pubkeys with a NIP-62 request to vanish.
// ABOUTME: Durable so a deleted account stays evicted across app restarts.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

part 'vanished_profiles_dao.g.dart';

@DriftAccessor(tables: [VanishedProfiles])
class VanishedProfilesDao extends DatabaseAccessor<AppDatabase>
    with _$VanishedProfilesDaoMixin {
  VanishedProfilesDao(super.attachedDatabase);

  /// Records that [pubkey] has requested deletion.
  ///
  /// Idempotent, and `detected_at` is first-seen: re-marking an
  /// already-vanished pubkey keeps the original timestamp rather than
  /// refreshing it, so the column means what the table documents.
  Future<void> markVanished(String pubkey, {DateTime? detectedAt}) {
    return into(vanishedProfiles).insert(
      VanishedProfilesCompanion.insert(
        pubkey: pubkey,
        detectedAt: detectedAt ?? DateTime.now(),
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  /// Forgets that [pubkey] ever vanished.
  ///
  /// Called when the server reports the account as live again, so a wrong
  /// `has_vanish_request: true` classification is recoverable instead of
  /// erasing the user from this device permanently. Clearing a real marker
  /// also evicts any profile left by an interrupted erasure, so cache readers
  /// never see that profile become visible again.
  Future<int> clearVanished(String pubkey) {
    return transaction(() async {
      final cleared = await (delete(
        vanishedProfiles,
      )..where((t) => t.pubkey.equals(pubkey))).go();
      if (cleared > 0) {
        await (delete(
          attachedDatabase.userProfiles,
        )..where((t) => t.pubkey.equals(pubkey))).go();
      }
      return cleared;
    });
  }

  /// Whether [pubkey] is known to have requested deletion.
  Future<bool> isVanished(String pubkey) async {
    final query = select(vanishedProfiles)
      ..where((t) => t.pubkey.equals(pubkey))
      ..limit(1);
    return await query.getSingleOrNull() != null;
  }

  /// Emits whether [pubkey] is vanished, and again whenever that changes.
  Stream<bool> watchIsVanished(String pubkey) {
    final query = select(vanishedProfiles)
      ..where((t) => t.pubkey.equals(pubkey))
      ..limit(1);
    return query.watchSingleOrNull().map((row) => row != null).distinct();
  }

  /// Emits the whole vanished-pubkey set whenever the tombstone table changes.
  Stream<List<String>> watchAllPubkeys() {
    return select(vanishedProfiles).watch().map(
      (rows) => rows.map((row) => row.pubkey).toList(growable: false),
    );
  }

  /// Every vanished pubkey, for warming an in-memory set at startup.
  Future<List<String>> getAllPubkeys() async {
    final rows = await select(vanishedProfiles).get();
    return rows.map((row) => row.pubkey).toList();
  }

  /// Clears every vanished-profile row.
  ///
  /// Test and maintenance affordance only. Production must not call this on
  /// logout or account switch — see [VanishedProfiles].
  Future<int> clearAll() {
    return delete(vanishedProfiles).go();
  }
}
