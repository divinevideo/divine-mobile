// ABOUTME: DAO for unbounded seen-video set (id + last-seen).
// ABOUTME: Backs wasSeenRecently without decoding rich metrics.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

part 'seen_videos_dao.g.dart';

@DriftAccessor(tables: [SeenVideos])
class SeenVideosDao extends DatabaseAccessor<AppDatabase>
    with _$SeenVideosDaoMixin {
  SeenVideosDao(super.attachedDatabase);

  /// Upserts a single seen video.
  Future<void> markSeen(
    String videoId, {
    required int firstSeenAt,
    required int lastSeenAt,
  }) {
    return into(seenVideos).insert(
      SeenVideosCompanion.insert(
        videoId: videoId,
        firstSeenAt: firstSeenAt,
        lastSeenAt: lastSeenAt,
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  /// Upserts many seen videos in a single batch.
  Future<void> markSeenBatch(List<SeenVideoRow> rows) async {
    await batch((b) {
      for (final row in rows) {
        b.insert(
          seenVideos,
          SeenVideosCompanion.insert(
            videoId: row.videoId,
            firstSeenAt: row.firstSeenAt,
            lastSeenAt: row.lastSeenAt,
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  /// Raw batch upsert from videoIds + timestamps (avoid building rows).
  Future<void> upsertBatch(
    Iterable<String> videoIds, {
    required int nowMs,
  }) async {
    await batch((b) {
      for (final id in videoIds) {
        b.insert(
          seenVideos,
          SeenVideosCompanion.insert(
            videoId: id,
            firstSeenAt: nowMs,
            lastSeenAt: nowMs,
          ),
          onConflict: DoUpdate(
            (_) => SeenVideosCompanion(lastSeenAt: Value(nowMs)),
          ),
        );
      }
    });
  }

  /// Whether [videoId] was seen at all.
  Future<bool> hasSeen(String videoId) async {
    final q = select(seenVideos)
      ..where((t) => t.videoId.equals(videoId))
      ..limit(1);
    return await q.getSingleOrNull() != null;
  }

  /// Whether [videoId] was seen within [within] (e.g. 24h).
  Future<bool> wasSeenRecently(
    String videoId, {
    Duration within = const Duration(hours: 24),
  }) async {
    final cutoff =
        DateTime.now().millisecondsSinceEpoch - within.inMilliseconds;
    final q = select(seenVideos)
      ..where((t) => t.videoId.equals(videoId))
      ..where((t) => t.lastSeenAt.isBiggerThanValue(cutoff))
      ..limit(1);
    return await q.getSingleOrNull() != null;
  }

  /// Synchronous in-memory-style check using a preloaded map — prefer
  /// [wasSeenRecently] for DB truth; this is for tests.
  Future<Set<String>> getAllSeenIds() async {
    final rows = await select(seenVideos).get();
    return rows.map((r) => r.videoId).toSet();
  }

  /// Looks up only the candidates on a feed page by primary key.
  Future<List<SeenVideoRow>> getByIds(Iterable<String> videoIds) async {
    final ids = videoIds.toSet().toList();
    final rows = <SeenVideoRow>[];
    // Cached lists can exceed the SQLite host parameter limit.
    const batchSize = 500;
    for (var start = 0; start < ids.length; start += batchSize) {
      final batch = ids.getRange(
        start,
        (start + batchSize).clamp(0, ids.length),
      );
      final query = select(seenVideos)..where((t) => t.videoId.isIn(batch));
      rows.addAll(await query.get());
    }
    return rows;
  }

  /// Bounds the work queued ahead of a feed read on the database isolate.
  Future<List<SeenVideoRow>> getHistoryPage({
    required int limit,
    String? after,
  }) {
    final query = select(seenVideos)
      ..orderBy([(t) => OrderingTerm.asc(t.videoId)])
      ..limit(limit);
    if (after != null) query.where((t) => t.videoId.isBiggerThanValue(after));
    return query.get();
  }

  /// All rows, for migration verification / debug.
  Future<List<SeenVideoRow>> getAll() => select(seenVideos).get();

  /// Remove a single id (mark as unseen).
  Future<int> remove(String videoId) {
    return (delete(seenVideos)..where((t) => t.videoId.equals(videoId))).go();
  }

  /// Clear all (test / user preference).
  Future<int> clearAll() => delete(seenVideos).go();

  /// Delete entries older than [ttl] (default 1 year) — called on startup.
  Future<int> pruneExpired({Duration ttl = const Duration(days: 365)}) async {
    final cutoff = DateTime.now().millisecondsSinceEpoch - ttl.inMilliseconds;
    return (delete(
      seenVideos,
    )..where((t) => t.lastSeenAt.isSmallerThanValue(cutoff))).go();
  }

  /// Count total rows.
  Future<int> count() async {
    final r = await customSelect(
      'SELECT COUNT(*) AS c FROM seen_videos',
    ).getSingle();
    return r.read<int>('c');
  }
}
