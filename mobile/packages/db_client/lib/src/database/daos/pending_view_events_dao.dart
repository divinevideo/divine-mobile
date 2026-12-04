// ABOUTME: Data Access Object for the durable video view-event outbox.
// ABOUTME: Stores finalized views until kind 22236 relay publish succeeds.

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

part 'pending_view_events_dao.g.dart';

enum PendingViewEventStatus { pending, publishing, failed }

class UnknownPendingViewEventStatusException implements Exception {
  const UnknownPendingViewEventStatusException(this.rawValue);

  final String rawValue;

  @override
  String toString() {
    final known = PendingViewEventStatus.values.map((e) => e.name).join(', ');
    return 'UnknownPendingViewEventStatusException: '
        'unrecognised pending_view_events status "$rawValue"; '
        'expected one of $known';
  }
}

@immutable
class PendingViewEvent {
  const PendingViewEvent({
    required this.id,
    required this.videoId,
    required this.videoPubkey,
    required this.userPubkey,
    required this.watchDurationMs,
    required this.trafficSource,
    required this.status,
    required this.createdAt,
    this.videoVineId,
    this.videoAddressableDTag,
    this.videoEventKind,
    this.totalDurationMs,
    this.loopCount,
    this.creditedLoops,
    this.phase,
    this.appVersion,
    this.sourceDetail,
    this.retryCount = 0,
    this.lastError,
    this.lastAttemptAt,
  });

  final String id;
  final String videoId;
  final String videoPubkey;
  final String? videoVineId;
  final String? videoAddressableDTag;
  final int? videoEventKind;
  final String userPubkey;
  final int watchDurationMs;
  final int? totalDurationMs;

  /// Rounded loop count, read only for a row with no [creditedLoops] and no
  /// [totalDurationMs] to derive loops from.
  final int? loopCount;

  /// Exact loop credit of an `end` row, zero included. Null when there is
  /// none to replay: `start` rows, rows whose clip length was never known,
  /// and rows queued before the column existed.
  final double? creditedLoops;

  /// Two-phase reporting phase ('start' or 'end'); null for legacy
  /// end-of-session rows that must replay without a phase tag.
  final String? phase;

  /// Version of the build that recorded the view; null on rows queued before
  /// the column existed, which replay without a `version` tag.
  final String? appVersion;
  final String trafficSource;
  final String? sourceDetail;
  final PendingViewEventStatus status;
  final int retryCount;
  final String? lastError;
  final DateTime? lastAttemptAt;
  final DateTime createdAt;

  PendingViewEvent copyWith({
    String? id,
    String? videoId,
    String? videoPubkey,
    String? videoVineId,
    String? videoAddressableDTag,
    int? videoEventKind,
    String? userPubkey,
    int? watchDurationMs,
    int? totalDurationMs,
    int? loopCount,
    double? creditedLoops,
    String? phase,
    String? appVersion,
    String? trafficSource,
    String? sourceDetail,
    PendingViewEventStatus? status,
    int? retryCount,
    String? lastError,
    DateTime? lastAttemptAt,
    DateTime? createdAt,
  }) => PendingViewEvent(
    id: id ?? this.id,
    videoId: videoId ?? this.videoId,
    videoPubkey: videoPubkey ?? this.videoPubkey,
    videoVineId: videoVineId ?? this.videoVineId,
    videoAddressableDTag: videoAddressableDTag ?? this.videoAddressableDTag,
    videoEventKind: videoEventKind ?? this.videoEventKind,
    userPubkey: userPubkey ?? this.userPubkey,
    watchDurationMs: watchDurationMs ?? this.watchDurationMs,
    totalDurationMs: totalDurationMs ?? this.totalDurationMs,
    loopCount: loopCount ?? this.loopCount,
    creditedLoops: creditedLoops ?? this.creditedLoops,
    phase: phase ?? this.phase,
    appVersion: appVersion ?? this.appVersion,
    trafficSource: trafficSource ?? this.trafficSource,
    sourceDetail: sourceDetail ?? this.sourceDetail,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    lastError: lastError ?? this.lastError,
    lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
    createdAt: createdAt ?? this.createdAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PendingViewEvent &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

@DriftAccessor(tables: [PendingViewEvents])
class PendingViewEventsDao extends DatabaseAccessor<AppDatabase>
    with _$PendingViewEventsDaoMixin {
  PendingViewEventsDao(super.attachedDatabase);

  PendingViewEventsCompanion _modelToCompanion(PendingViewEvent event) {
    return PendingViewEventsCompanion.insert(
      id: event.id,
      videoId: event.videoId,
      videoPubkey: event.videoPubkey,
      videoVineId: Value(event.videoVineId),
      videoAddressableDTag: Value(event.videoAddressableDTag),
      videoEventKind: Value(event.videoEventKind),
      userPubkey: event.userPubkey,
      watchDurationMs: event.watchDurationMs,
      totalDurationMs: Value(event.totalDurationMs),
      loopCount: Value(event.loopCount),
      creditedLoops: Value(event.creditedLoops),
      phase: Value(event.phase),
      appVersion: Value(event.appVersion),
      trafficSource: event.trafficSource,
      sourceDetail: Value(event.sourceDetail),
      status: event.status.name,
      retryCount: Value(event.retryCount),
      lastError: Value(event.lastError),
      lastAttemptAt: Value(event.lastAttemptAt),
      createdAt: event.createdAt,
    );
  }

  PendingViewEvent _rowToModel(PendingViewEventRow row) {
    return PendingViewEvent(
      id: row.id,
      videoId: row.videoId,
      videoPubkey: row.videoPubkey,
      videoVineId: row.videoVineId,
      videoAddressableDTag: row.videoAddressableDTag,
      videoEventKind: row.videoEventKind,
      userPubkey: row.userPubkey,
      watchDurationMs: row.watchDurationMs,
      totalDurationMs: row.totalDurationMs,
      loopCount: row.loopCount,
      creditedLoops: row.creditedLoops,
      phase: row.phase,
      appVersion: row.appVersion,
      trafficSource: row.trafficSource,
      sourceDetail: row.sourceDetail,
      status: _parseStatus(row.status),
      retryCount: row.retryCount,
      lastError: row.lastError,
      lastAttemptAt: row.lastAttemptAt,
      createdAt: row.createdAt,
    );
  }

  PendingViewEventStatus _parseStatus(String raw) {
    for (final status in PendingViewEventStatus.values) {
      if (status.name == raw) return status;
    }
    throw UnknownPendingViewEventStatusException(raw);
  }

  Future<void> enqueue(PendingViewEvent event) async {
    await into(
      pendingViewEvents,
    ).insert(_modelToCompanion(event), mode: InsertMode.insertOrIgnore);
  }

  Future<bool> markPublishing(String id) async {
    final rows =
        await (update(pendingViewEvents)..where((t) => t.id.equals(id))).write(
          PendingViewEventsCompanion(
            status: Value(PendingViewEventStatus.publishing.name),
            lastAttemptAt: Value(DateTime.now()),
          ),
        );
    return rows > 0;
  }

  Future<bool> markFailed(String id, String error) async {
    return transaction(() async {
      final row = await (select(
        pendingViewEvents,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return false;

      final rows =
          await (update(
            pendingViewEvents,
          )..where((t) => t.id.equals(id))).write(
            PendingViewEventsCompanion(
              status: Value(PendingViewEventStatus.failed.name),
              retryCount: Value(row.retryCount + 1),
              lastError: Value(error),
              lastAttemptAt: Value(DateTime.now()),
            ),
          );
      return rows > 0;
    });
  }

  Future<int> resetPublishingToPending(String userPubkey) {
    return (update(pendingViewEvents)..where(
          (t) =>
              t.userPubkey.equals(userPubkey) &
              t.status.equals(PendingViewEventStatus.publishing.name),
        ))
        .write(
          PendingViewEventsCompanion(
            status: Value(PendingViewEventStatus.pending.name),
          ),
        );
  }

  Future<int> deleteById(String id) {
    return (delete(pendingViewEvents)..where((t) => t.id.equals(id))).go();
  }

  /// Deletes every queued view event belonging to [userPubkey].
  ///
  /// Used when analytics consent is withdrawn: these rows are identity-bearing
  /// Kind 22236 events that would otherwise stay on disk and be published by
  /// the next foreground sweep.
  Future<int> deleteAllForUser(String userPubkey) {
    return (delete(
      pendingViewEvents,
    )..where((t) => t.userPubkey.equals(userPubkey))).go();
  }

  /// Deletes every queued view event whose owner is not in
  /// [keepUserPubkeys], returning how many rows were removed.
  ///
  /// Only the owning account's next session signs its queued events, so
  /// rows of an account this device no longer knows are never sent — and must
  /// not be, should the same key be imported again later.
  Future<int> deleteForUsersNotIn(Set<String> keepUserPubkeys) {
    return (delete(
      pendingViewEvents,
    )..where((t) => t.userPubkey.isNotIn(keepUserPubkeys))).go();
  }

  Future<PendingViewEvent?> getById(String id) async {
    final row = await (select(
      pendingViewEvents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _rowToModel(row);
  }

  Future<List<PendingViewEvent>> getRetryableForUser({
    required String userPubkey,
    int? limit,
  }) async {
    final query = select(pendingViewEvents)
      ..where(
        (t) =>
            t.userPubkey.equals(userPubkey) &
            (t.status.equals(PendingViewEventStatus.pending.name) |
                t.status.equals(PendingViewEventStatus.failed.name)),
      )
      ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]);
    if (limit != null) {
      query.limit(limit);
    }
    final rows = await query.get();
    return rows.map(_rowToModel).toList();
  }
}
