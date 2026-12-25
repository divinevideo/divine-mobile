// ABOUTME: Data Access Object for user profile operations with domain
// ABOUTME: model conversion. Provides upsert from UserProfile model.
// ABOUTME: Simple CRUD is in AppDbClient.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:models/models.dart';

part 'user_profiles_dao.g.dart';

@DriftAccessor(tables: [UserProfiles, VanishedProfiles])
class UserProfilesDao extends DatabaseAccessor<AppDatabase>
    with _$UserProfilesDaoMixin {
  UserProfilesDao(super.attachedDatabase);

  static const _identityPunctuation = r''' !"#$%&'()*+,-./:;<=>?@[\]^_`{|}~''';

  static String _punctuationInsensitiveSql(String column) {
    var expression = "lower(coalesce($column, ''))";
    for (final character in _identityPunctuation.split('')) {
      final escaped = character == "'" ? "''" : character;
      expression = "replace($expression, '$escaped', '')";
    }
    return expression;
  }

  /// Upsert profile from domain model, keeping the newest version.
  ///
  /// Converts a [UserProfile] domain model to a database companion and writes
  /// it only when it should win over the currently-cached row for the same
  /// pubkey. Newest-wins is applied here — at the single write chokepoint —
  /// so every caller (relay event routing, REST caching, direct cache writes)
  /// is protected from a stale or blank kind-0 clobbering a good cached
  /// profile, without each caller having to guard on its own.
  ///
  /// Replacement rule for an incoming profile vs the existing row:
  /// - no existing row: insert;
  /// - incoming is newer (`createdAt` later): replace;
  /// - incoming is older: keep the existing row untouched;
  /// - same `createdAt`: a raw Kind 0 completes a REST projection, and a
  ///   REST projection never replaces a raw profile; otherwise replace only
  ///   when the incoming profile is *richer*
  ///   (more non-empty identity fields), which breaks ties toward the more
  ///   complete profile. A genuine field clear rides in on a strictly newer
  ///   event, so it still applies.
  ///
  /// A pubkey carrying a `vanished_profiles` tombstone is never written —
  /// see [_isVanished].
  ///
  /// The read and the conditional write run in a transaction so concurrent
  /// writers cannot race between the compare and the write.
  ///
  /// For simple CRUD operations (get, watch, delete), use AppDbClient instead.
  Future<void> upsertProfile(UserProfile profile) {
    return transaction(() async {
      if (await _isVanished(profile.pubkey)) return;
      final existing = await getProfile(profile.pubkey);
      if (existing != null && !_incomingWins(profile, existing)) {
        await (update(userProfiles)
              ..where((t) => t.pubkey.equals(profile.pubkey)))
            .write(UserProfilesCompanion(lastFetched: Value(DateTime.now())));
        return;
      }
      await into(userProfiles).insertOnConflictUpdate(
        UserProfilesCompanion.insert(
          pubkey: profile.pubkey,
          displayName: Value(profile.displayName),
          name: Value(profile.name),
          about: Value(profile.about),
          picture: Value(profile.picture),
          banner: Value(profile.banner),
          website: Value(profile.website),
          nip05: Value(profile.nip05),
          lud16: Value(profile.lud16),
          lud06: Value(profile.lud06),
          rawData: Value(
            profile.rawData.isNotEmpty ? jsonEncode(profile.rawData) : null,
          ),
          createdAt: profile.createdAt,
          eventId: profile.eventId,
          lastFetched: DateTime.now(),
        ),
      );
    });
  }

  /// Whether [pubkey] carries a NIP-62 vanish tombstone.
  ///
  /// A row in `vanished_profiles` means the account asked to be erased, so
  /// `user_profiles` must not hold a row for it. The guard lives here rather
  /// than at each call site because every production writer goes through this
  /// DAO — `AppDbClient.upsertProfile` is the one other way in and has no
  /// callers outside its own tests — and those writers are spread across
  /// layers that cannot all reach `ProfileRepository`: relay ingestion
  /// (`EventRouter`), the classic-viner seed import, and the repository's own
  /// REST and relay caching. A vanished account whose kind 0 still lives on a
  /// non-compliant relay would otherwise re-create its row minutes after
  /// eviction.
  ///
  /// The tombstone table is keyed on `pubkey` and holds only vanished
  /// accounts, so this is a primary-key lookup against a table that is empty
  /// for practically every install.
  Future<bool> _isVanished(String pubkey) async {
    final query = select(vanishedProfiles)
      ..where((t) => t.pubkey.equals(pubkey))
      ..limit(1);
    return await query.getSingleOrNull() != null;
  }

  // A persisted erasure remains authoritative if its subsequent row deletion
  // was interrupted or the repository has not finished hydrating its state.
  Expression<bool> _notVanished(GeneratedColumn<String> pubkey) {
    return notExistsQuery(
      selectOnly(vanishedProfiles)
        ..addColumns([vanishedProfiles.pubkey])
        ..where(vanishedProfiles.pubkey.equalsExp(pubkey)),
    );
  }

  /// [profiles] minus any pubkey carrying a vanish tombstone.
  ///
  /// Reads the whole tombstone table rather than an `IN (...)` over the batch:
  /// the table holds only vanished accounts, and a batch import can exceed
  /// SQLite's bound-variable limit.
  Future<List<UserProfile>> _dropVanished(List<UserProfile> profiles) async {
    final rows = await select(vanishedProfiles).get();
    if (rows.isEmpty) return profiles;
    final vanished = rows.map((row) => row.pubkey).toSet();
    return profiles
        .where((profile) => !vanished.contains(profile.pubkey))
        .toList();
  }

  /// Whether [incoming] should replace [existing] under the newest-wins rule
  /// documented on [upsertProfile].
  static bool _incomingWins(UserProfile incoming, UserProfile existing) {
    if (incoming.createdAt.isAfter(existing.createdAt)) return true;
    if (incoming.createdAt.isBefore(existing.createdAt)) return false;
    if (incoming.isRestProjection != existing.isRestProjection) {
      return !incoming.isRestProjection;
    }
    return _identityRichness(incoming) > _identityRichness(existing);
  }

  /// Counts the non-empty identity fields on [profile], used only as the
  /// equal-`createdAt` tiebreak in [_incomingWins].
  static int _identityRichness(UserProfile profile) {
    var count = 0;
    if (profile.name?.isNotEmpty ?? false) count++;
    if (profile.displayName?.isNotEmpty ?? false) count++;
    if (profile.picture?.isNotEmpty ?? false) count++;
    if (profile.about?.isNotEmpty ?? false) count++;
    if (profile.banner?.isNotEmpty ?? false) count++;
    return count;
  }

  /// Get a single profile by pubkey with domain model conversion.
  ///
  /// Returns UserProfile domain model or null if not found.
  Future<UserProfile?> getProfile(String pubkey) async {
    final query = select(userProfiles)
      ..where((t) => t.pubkey.equals(pubkey) & _notVanished(t.pubkey));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return _rowToUserProfile(row);
  }

  /// Get all profiles with domain model conversion.
  ///
  /// Returns list of UserProfile domain models sorted by created_at DESC.
  Future<List<UserProfile>> getAllProfiles() async {
    final query = select(userProfiles)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    final rows = await query.get();
    return rows.map(_rowToUserProfile).toList();
  }

  /// Finds a bounded set of cached profiles by identity fields only.
  ///
  /// Biography text is deliberately excluded: people discovery should not
  /// turn a short query into an unbounded scan of incidental prose.
  ///
  /// Name, display name, and NIP-05 comparisons ignore punctuation in
  /// addition to the raw substring match, so mention resolution can apply the
  /// same punctuation-insensitive equality check it uses after retrieval.
  ///
  /// Public keys match only when the whole key is given. A hex prefix or
  /// substring is not something a person types, and a two-character hex
  /// query would otherwise sweep a share of every cached pubkey into the
  /// bounded candidate set ahead of real name matches.
  Future<List<UserProfile>> searchProfilesByIdentity(
    String query, {
    required int limit,
  }) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty || limit <= 0) return [];
    final alphanumeric = normalized.replaceAll(RegExp('[^a-z0-9]'), '');
    final normalizedQuery = alphanumeric.isEmpty ? '\u0000' : alphanumeric;
    final normalizedName = _punctuationInsensitiveSql('name');
    final normalizedDisplayName = _punctuationInsensitiveSql('display_name');
    final normalizedNip05 = _punctuationInsensitiveSql('nip05');
    final rows = await customSelect(
      '''
        SELECT * FROM user_profiles
        WHERE instr(lower(coalesce(name, '')), ?) > 0
           OR instr(lower(coalesce(display_name, '')), ?) > 0
           OR instr(lower(coalesce(nip05, '')), ?) > 0
           OR instr($normalizedName, ?) > 0
           OR instr($normalizedDisplayName, ?) > 0
           OR instr($normalizedNip05, ?) > 0
           OR lower(pubkey) = ?
        ORDER BY
          CASE
            WHEN lower(coalesce(name, '')) = ? THEN 0
            WHEN lower(coalesce(display_name, '')) = ? THEN 0
            WHEN lower(coalesce(nip05, '')) = ? THEN 0
            WHEN lower(pubkey) = ? THEN 0
            WHEN $normalizedName = ? THEN 0
            WHEN $normalizedDisplayName = ? THEN 0
            WHEN $normalizedNip05 = ? THEN 0
            WHEN instr(lower(coalesce(name, '')), ?) = 1 THEN 1
            WHEN instr(lower(coalesce(display_name, '')), ?) = 1 THEN 1
            WHEN instr($normalizedName, ?) = 1 THEN 1
            WHEN instr($normalizedDisplayName, ?) = 1 THEN 1
            ELSE 2
          END,
          created_at DESC
        LIMIT ?
      ''',
      variables: [
        for (var i = 0; i < 3; i++) Variable.withString(normalized),
        for (var i = 0; i < 3; i++) Variable.withString(normalizedQuery),
        Variable.withString(normalized),
        for (var i = 0; i < 3; i++) Variable.withString(normalized),
        Variable.withString(normalized),
        for (var i = 0; i < 3; i++) Variable.withString(normalizedQuery),
        for (var i = 0; i < 2; i++) Variable.withString(normalized),
        for (var i = 0; i < 2; i++) Variable.withString(normalizedQuery),
        Variable.withInt(limit),
      ],
      readsFrom: {userProfiles},
    ).get();
    return rows
        .map((row) => _rowToUserProfile(userProfiles.map(row.data)))
        .toList();
  }

  /// Evicts the oldest-by-`last_fetched` rows once the table exceeds
  /// [maxRows], so a pubkey seen once (an author, commenter, or liker
  /// passing through the feed) does not stay cached forever.
  ///
  /// `last_fetched` is a last-*write* stamp, not a true last-*read* one —
  /// there is no column recording when a cached profile was last displayed.
  /// It is a reasonable proxy here: a profile that is still relevant keeps
  /// getting refreshed (re-viewed, re-mentioned, re-fetched), which advances
  /// its `last_fetched` and protects it from eviction, including the
  /// signed-in user's own row. An evicted pubkey still on screen renders as
  /// a blank author until the next relay/API refetch lands — a cache miss,
  /// not data loss. Called from [AppDatabase.evictOldProfilesOnce] and from
  /// a full [AppDatabase.runStartupCleanup]. Returns the number of rows
  /// deleted.
  Future<int> enforceRowCap({int maxRows = 5000}) async {
    // SQLite treats a negative LIMIT as unlimited, matching the previous
    // eviction query. Do not turn a disabled cap into an overflow scan.
    if (maxRows < 0) return 0;
    // SELECT 1 can use the narrow primary-key index and stops after maxRows+1
    // keys. Most opens are already at the cap: avoid reading/sorting every
    // profile payload and announcing a write when there is nothing to evict.
    final overflow = await customSelect(
      'SELECT 1 FROM user_profiles LIMIT 1 OFFSET ?',
      variables: [Variable.withInt(maxRows)],
      readsFrom: {userProfiles},
    ).get();
    if (overflow.isEmpty) return 0;
    return customUpdate(
      '''
        DELETE FROM user_profiles
        WHERE pubkey NOT IN (
          SELECT pubkey FROM user_profiles
          ORDER BY last_fetched DESC LIMIT ?
        )
      ''',
      variables: [Variable.withInt(maxRows)],
      updates: {userProfiles},
      updateKind: UpdateKind.delete,
    );
  }

  /// Delete a profile by pubkey.
  ///
  /// Returns the number of rows deleted (0 or 1).
  Future<int> deleteProfile(String pubkey) {
    return (delete(userProfiles)..where((t) => t.pubkey.equals(pubkey))).go();
  }

  /// Watch a single profile by pubkey with domain model conversion.
  ///
  /// Returns a stream that emits UserProfile domain model whenever
  /// the profile changes in the database.
  ///
  /// Drift re-runs a table watcher on *every* write to `user_profiles`, so
  /// without a distinct guard each watcher would re-emit on unrelated profile
  /// writes too — during the cold-start kind-0 flood that fans out into a
  /// rebuild for every author row and caption.
  ///
  /// The dedup key is (pubkey, eventId, createdAt), not `UserProfile` value
  /// equality. `UserProfile.==` is (pubkey, eventId) only, but the Funnelcake
  /// REST path mints a content-independent synthetic eventId (`rest-<pubkey>`),
  /// so a newer profile version can reuse the same eventId. Comparing
  /// [UserProfile.createdAt] too — which the newest-wins cache only ever
  /// advances — keeps a real update flowing through while still collapsing the
  /// no-op re-emissions.
  Stream<UserProfile?> watchProfile(String pubkey) {
    final query = select(userProfiles)
      ..where((t) => t.pubkey.equals(pubkey) & _notVanished(t.pubkey));
    return query
        .watchSingleOrNull()
        .map((row) => row == null ? null : _rowToUserProfile(row))
        .distinct(_isSameProfileVersion);
  }

  /// Whether two consecutive [watchProfile] emissions are the same profile
  /// version. Compares `createdAt` on top of `UserProfile.==` — see
  /// [watchProfile] for why the eventId alone is not enough.
  static bool _isSameProfileVersion(UserProfile? a, UserProfile? b) {
    if (a == null || b == null) return identical(a, b);
    return a.pubkey == b.pubkey &&
        a.eventId == b.eventId &&
        a.createdAt == b.createdAt;
  }

  /// Get multiple profiles by pubkeys with domain model conversion.
  ///
  /// Returns a list of UserProfile domain models for the given pubkeys.
  /// Profiles not found in the database are omitted from the result.
  Future<List<UserProfile>> getProfilesByPubkeys(List<String> pubkeys) async {
    if (pubkeys.isEmpty) return [];
    final query = select(userProfiles)
      ..where((t) => t.pubkey.isIn(pubkeys) & _notVanished(t.pubkey));
    final rows = await query.get();
    return rows.map(_rowToUserProfile).toList();
  }

  /// Batch upsert profiles with the same freshness rules as [upsertProfile].
  ///
  /// [overwriteExisting] is for versioned seed imports that intentionally
  /// replace their existing rows. Both paths respect durable vanish markers.
  /// Returns the winning profiles, including any newer cached rows that were
  /// kept, so callers can use the same result without a second cache read.
  Future<Map<String, UserProfile>> upsertProfiles(
    List<UserProfile> profiles, {
    bool overwriteExisting = false,
  }) async {
    if (profiles.isEmpty) return {};

    return transaction(() async {
      final writable = await _dropVanished(profiles);
      if (writable.isEmpty) return <String, UserProfile>{};

      final byPubkey = <String, UserProfile>{};
      for (final profile in writable) {
        final previous = byPubkey[profile.pubkey];
        if (overwriteExisting ||
            previous == null ||
            _incomingWins(profile, previous)) {
          byPubkey[profile.pubkey] = profile;
        }
      }

      final retained = <String, UserProfile>{};
      if (!overwriteExisting) {
        // Keep the decision and the write on the same SQLite snapshot. Split
        // the lookup to stay within SQLite's bound-variable limit.
        const lookupSize = 250;
        final pubkeys = byPubkey.keys.toList();
        for (var start = 0; start < pubkeys.length; start += lookupSize) {
          final end = (start + lookupSize).clamp(0, pubkeys.length);
          final existing = await getProfilesByPubkeys(
            pubkeys.sublist(start, end),
          );
          for (final profile in existing) {
            final incoming = byPubkey[profile.pubkey]!;
            final hasUnknownAge =
                incoming.isRestProjection &&
                !incoming.hasAuthoritativeTimestamp;
            if (hasUnknownAge || !_incomingWins(incoming, profile)) {
              byPubkey.remove(profile.pubkey);
              retained[profile.pubkey] = profile;
            }
          }
        }
      }

      final now = DateTime.now();
      await batch((b) {
        b.insertAllOnConflictUpdate(
          userProfiles,
          byPubkey.values.map(
            (profile) => UserProfilesCompanion.insert(
              pubkey: profile.pubkey,
              displayName: Value(profile.displayName),
              name: Value(profile.name),
              about: Value(profile.about),
              picture: Value(profile.picture),
              banner: Value(profile.banner),
              website: Value(profile.website),
              nip05: Value(profile.nip05),
              lud16: Value(profile.lud16),
              lud06: Value(profile.lud06),
              rawData: Value(
                profile.rawData.isNotEmpty ? jsonEncode(profile.rawData) : null,
              ),
              createdAt: profile.createdAt,
              eventId: profile.eventId,
              lastFetched: now,
            ),
          ),
        );
      });
      return {...byPubkey, ...retained};
    });
  }

  /// Watch all profiles with domain model conversion.
  ///
  /// Returns a stream that emits list of UserProfile domain models
  /// whenever any profile changes in the database.
  Stream<List<UserProfile>> watchAllProfiles() {
    final query = select(userProfiles)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(_rowToUserProfile).toList());
  }

  /// Convert database row to UserProfile domain model.
  UserProfile _rowToUserProfile(UserProfileRow row) {
    var rawData = <String, dynamic>{};
    if (row.rawData != null) {
      rawData = jsonDecode(row.rawData!) as Map<String, dynamic>;
    }
    return UserProfile(
      pubkey: row.pubkey,
      name: row.name,
      displayName: row.displayName,
      about: row.about,
      picture: row.picture,
      banner: row.banner,
      website: row.website,
      nip05: row.nip05,
      lud16: row.lud16,
      lud06: row.lud06,
      rawData: rawData,
      createdAt: row.createdAt,
      eventId: row.eventId,
    );
  }
}
