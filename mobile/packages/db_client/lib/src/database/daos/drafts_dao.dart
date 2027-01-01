// ABOUTME: Data Access Object for video draft persistence operations.
// ABOUTME: Provides CRUD with publish-status filtering, timestamp
// ABOUTME: ordering, and per-account isolation via ownerPubkey.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:db_client/src/database/draft_library_index.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

part 'drafts_dao.g.dart';

/// Key in a draft's JSON data containing every file the serialized editor
/// state owns, stored as basenames so iOS container moves remain safe.
const draftOwnedFileBasenamesKey = 'ownedFileBasenames';

/// Data transfer object for clip insertion within a transaction.
class DraftClipData {
  const DraftClipData({
    required this.id,
    required this.orderIndex,
    required this.durationMs,
    required this.recordedAt,
    required this.data,
    this.filePath,
    this.thumbnailPath,
    this.categoryId,
    this.archivedAt,
  });

  final String id;
  final int orderIndex;
  final int durationMs;
  final DateTime recordedAt;
  final String data;
  final String? filePath;
  final String? thumbnailPath;
  final String? categoryId;
  final DateTime? archivedAt;
}

/// Scalar Library metadata. Never carries the stored editor history.
class DraftSummaryRow {
  const DraftSummaryRow({
    required this.id,
    required this.title,
    required this.lastModified,
    required this.publishStatus,
    required this.customThumbnailPath,
    required this.renderedFilePath,
    required this.renderedThumbnailPath,
    required this.finalRenderVersion,
    required this.canAddToSeries,
    required this.hasPostTime,
    required this.seriesName,
    this.maxOutputDurationMs,
    this.seriesPartsPublished = 0,
    this.sourceDraftId,
  });

  final String id;
  final String title;
  final DateTime lastModified;
  final String publishStatus;
  final String? customThumbnailPath;
  final String? renderedFilePath;
  final String? renderedThumbnailPath;
  final int finalRenderVersion;
  final bool canAddToSeries;
  final bool hasPostTime;
  final String? seriesName;
  final int? maxOutputDurationMs;
  final int seriesPartsPublished;
  final String? sourceDraftId;
}

@DriftAccessor(tables: [Drafts, Clips])
class DraftsDao extends DatabaseAccessor<AppDatabase> with _$DraftsDaoMixin {
  DraftsDao(super.attachedDatabase);

  /// Build a filter expression that returns rows owned by [ownerPubkey]
  /// **or** legacy rows with no owner (NULL).
  Expression<bool> _ownedOrLegacy(
    Expression<String> column,
    String? ownerPubkey,
  ) {
    if (ownerPubkey == null) return const Constant(true);
    return column.equals(ownerPubkey) | column.isNull();
  }

  /// Upsert a draft (insert or update on conflict)
  Future<void> upsertDraft({
    required String id,
    required String title,
    required String description,
    required String publishStatus,
    required DateTime createdAt,
    required DateTime lastModified,
    required String data,
    required String? renderedFilePath,
    required String? renderedThumbnailPath,
    String? customThumbnailPath,
    int publishAttempts = 0,
    String? publishError,
    String? ownerPubkey,
  }) {
    return into(drafts).insertOnConflictUpdate(
      DraftsCompanion.insert(
        id: id,
        title: Value(title),
        description: Value(description),
        publishStatus: Value(publishStatus),
        publishAttempts: Value(publishAttempts),
        publishError: Value(publishError),
        createdAt: createdAt,
        lastModified: lastModified,
        data: data,
        renderedFilePath: Value(renderedFilePath),
        renderedThumbnailPath: Value(renderedThumbnailPath),
        customThumbnailPath: Value(customThumbnailPath),
        ownerPubkey: Value(ownerPubkey),
      ),
    );
  }

  /// Get all drafts sorted by last modified (newest first).
  /// When [ownerPubkey] is provided, returns only drafts owned by that
  /// account **plus** legacy drafts with no owner.
  Future<List<DraftRow>> getAllDrafts({int? limit, String? ownerPubkey}) {
    final query = select(drafts)
      ..where((t) => _ownedOrLegacy(t.ownerPubkey, ownerPubkey))
      ..orderBy([
        (t) =>
            OrderingTerm(expression: t.lastModified, mode: OrderingMode.desc),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  // A publish keeps the source draft until its separate upload finishes.
  // Exclude both rows, and never replace an existing choice.
  // A failed upload keeps its copy, and a retry publishes the copy and then
  // deletes the source, so the source stays excluded until that resolves.
  // The plus is there for the same reason as in [getDraftSummaries].
  static const _seriesCandidate =
      '''
    publish_status = 'draft'
    AND $draftPayloadAllowsSeriesSql
    AND id NOT IN (
      SELECT $draftSourceIdSql FROM drafts
      WHERE +publish_status IN ('publishing', 'scheduled', 'failed')
        AND json_valid(data) AND $draftSourceIdSql IS NOT NULL
    )
  ''';

  /// Adds a series to the current payloads, without rewriting clips or
  /// restoring stale editor data. A stale pick cancels the entire batch.
  ///
  /// Each tag calculation in [edits] is valid only for its source payload.
  /// A null tag list keeps the current tags.
  Future<bool> addToSeries({
    required Set<String> ids,
    required String ownerPubkey,
    required Map<String, dynamic> series,
    Map<String, ({String source, List<String>? tags})> edits = const {},
  }) => transaction(() async {
    if (ids.isEmpty) return false;
    final hashtags = <String, List<String>>{};
    for (final entry in edits.entries) {
      // Compare inside the write transaction. Two saves can share a
      // timestamp. Bind each payload separately to avoid encoding the
      // entire batch of editor histories into a single JSON parameter.
      final draft = selectOnly(drafts)
        ..addColumns([drafts.id])
        ..where(
          drafts.id.equals(entry.key) & drafts.data.equals(entry.value.source),
        );
      if (await draft.getSingleOrNull() == null) return false;
      if (entry.value.tags case final tags?) hashtags[entry.key] = tags;
    }
    final now = DateTime.now();
    final changed = await customUpdate(
      '''
      WITH eligible AS (
        SELECT id FROM drafts
        WHERE id IN (SELECT value FROM json_each(?1))
          AND (owner_pubkey = ?2 OR owner_pubkey IS NULL)
          AND json_valid(data) AND $_seriesCandidate
          AND EXISTS (SELECT 1 FROM clips WHERE draft_id = drafts.id)
      )
      UPDATE drafts
      SET data = CASE
            WHEN EXISTS (SELECT 1 FROM json_each(?7) WHERE key = drafts.id)
            THEN json_set(
              data, '\$.series', json(?3), '\$.lastModified', ?4,
              '\$.hashtags',
              json((SELECT value FROM json_each(?7) WHERE key = drafts.id))
            )
            ELSE json_set(data, '\$.series', json(?3), '\$.lastModified', ?4)
          END,
          last_modified = ?5, owner_pubkey = ?2
      WHERE id IN (SELECT id FROM eligible)
        AND (SELECT count(*) FROM eligible) = ?6
      ''',
      variables: [
        Variable.withString(jsonEncode(ids.toList())),
        Variable.withString(ownerPubkey),
        Variable.withString(jsonEncode(series)),
        Variable.withString(now.toIso8601String()),
        Variable.withDateTime(now),
        Variable.withInt(ids.length),
        Variable.withString(jsonEncode(hashtags)),
      ],
      updates: {drafts},
      updateKind: UpdateKind.update,
    );
    return changed == ids.length;
  });

  /// Library projection: transfer scalar metadata, never the draft payload.
  /// What only the payload holds comes from the index
  /// [createDraftLibraryIndexSql] creates, so listing the drafts reads no
  /// editor history either.
  Future<List<DraftSummaryRow>> getDraftSummaries({String? ownerPubkey}) =>
      _summaryRows(ownerPubkey: ownerPubkey).get();

  /// Observe only an exactly owned draft and copies or parts that may
  /// lock it. Changes to its clips must trigger a fresh viability check.
  Stream<List<DraftSummaryRow>> watchReminderRows({
    required String id,
    required String ownerPubkey,
  }) => _summaryRows(ownerPubkey: ownerPubkey, reminderId: id).watch();

  Selectable<DraftSummaryRow> _summaryRows({
    required String? ownerPubkey,
    String? reminderId,
  }) {
    // The plus hides the column from its own index. SQLite prefers that one
    // otherwise, and then opens every payload it leads to.
    const owner = CustomExpression<String>('+owner_pubkey');
    const canAdd = CustomExpression<bool>(_seriesCandidate);
    const hasPostTime = CustomExpression<bool>(draftHasPostTimeSql);
    const seriesName = CustomExpression<String>(draftSeriesNameSql);
    const version = CustomExpression<int>(draftRenderVersionSql);
    const sourceId = CustomExpression<String>(
      'CAST($draftSourceIdSql AS TEXT)',
    );
    const duration = CustomExpression<int>(draftMaxOutputDurationSql);
    const partsPublished = CustomExpression<int>(draftSeriesPartsPublishedSql);
    final query = selectOnly(drafts)
      ..addColumns([
        drafts.id,
        drafts.title,
        drafts.lastModified,
        drafts.publishStatus,
        drafts.customThumbnailPath,
        drafts.renderedFilePath,
        drafts.renderedThumbnailPath,
        version,
        canAdd,
        duration,
        partsPublished,
        sourceId,
        hasPostTime,
        seriesName,
      ])
      ..where(
        CustomExpression<bool>(
          'json_valid(data)',
          watchedTables: [if (reminderId != null) clips],
        ),
      )
      ..where(_ownedOrLegacy(owner, ownerPubkey))
      ..orderBy([OrderingTerm.desc(drafts.lastModified)]);
    if (reminderId != null) {
      // The Library accepts legacy lock rows. Its unowned drafts, however,
      // cannot be a reminder target.
      final target = drafts.id.equals(reminderId);
      query.where(
        (target & owner.isNotNull()) |
            (target.not() & sourceId.equals(reminderId)),
      );
    }
    return query.map(
      (row) => DraftSummaryRow(
        id: row.read(drafts.id)!,
        title: row.read(drafts.title)!,
        lastModified: row.read(drafts.lastModified)!,
        publishStatus: row.read(drafts.publishStatus)!,
        customThumbnailPath: row.read(drafts.customThumbnailPath),
        renderedFilePath: row.read(drafts.renderedFilePath),
        renderedThumbnailPath: row.read(drafts.renderedThumbnailPath),
        finalRenderVersion: row.read(version)!,
        canAddToSeries: row.read(canAdd)!,
        maxOutputDurationMs: row.read(duration),
        seriesPartsPublished: row.read(partsPublished)!,
        sourceDraftId: row.read(sourceId),
        hasPostTime: row.read(hasPostTime)!,
        seriesName: row.read(seriesName),
      ),
    );
  }

  /// Cross-account inventory for diagnostics, without reading draft payloads.
  Future<List<({String id, String? ownerPubkey})>> getDraftInventory() {
    final query = selectOnly(drafts)
      ..addColumns([drafts.id, drafts.ownerPubkey]);
    return query
        .map(
          (row) => (
            id: row.read(drafts.id)!,
            ownerPubkey: row.read(drafts.ownerPubkey),
          ),
        )
        .get();
  }

  /// Get a single draft by ID.
  ///
  /// When [ownerPubkey] is provided, returns the draft only when it belongs to
  /// that account **or** is a legacy row with no owner. Omit it to look the
  /// draft up across accounts (used to detect foreign ownership).
  Future<DraftRow?> getDraftById(String id, {String? ownerPubkey}) {
    return (select(drafts)..where(
          (t) => t.id.equals(id) & _ownedOrLegacy(t.ownerPubkey, ownerPubkey),
        ))
        .getSingleOrNull();
  }

  /// Get drafts filtered by publish status.
  /// When [ownerPubkey] is provided, returns only drafts owned by that
  /// account **plus** legacy drafts with no owner.
  Future<List<DraftRow>> getDraftsByStatus(
    String status, {
    int? limit,
    String? ownerPubkey,
  }) {
    final query = select(drafts)
      ..where(
        (t) =>
            t.publishStatus.equals(status) &
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey),
      )
      ..orderBy([
        (t) =>
            OrderingTerm(expression: t.lastModified, mode: OrderingMode.desc),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  /// Update publish status and optionally error/attempts
  ///
  /// With [requireScheduledPost], only a draft that a scheduled post holds is
  /// updated, see [ScheduledPostStatus.holdsDraft]. The check is part of the
  /// update, so a cancel cannot land between the two.
  Future<bool> updatePublishStatus({
    required String id,
    required String publishStatus,
    String? publishError,
    int? publishAttempts,
    bool requireScheduledPost = false,
  }) async {
    final draft = update(drafts)..where((t) => t.id.equals(id));
    if (requireScheduledPost) {
      final post = select(attachedDatabase.scheduledPosts)
        ..where(
          (t) =>
              t.draftId.equals(id) &
              t.status.isIn([
                for (final status in ScheduledPostStatus.values)
                  if (status.holdsDraft) status.name,
              ]),
        );
      draft.where((_) => existsQuery(post));
    }
    final rowsAffected = await draft.write(
      DraftsCompanion(
        publishStatus: Value(publishStatus),
        publishError: Value(publishError),
        publishAttempts: publishAttempts != null
            ? Value(publishAttempts)
            : const Value.absent(),
        lastModified: Value(DateTime.now()),
      ),
    );
    return rowsAffected > 0;
  }

  /// Delete a draft by ID, along with its clip rows.
  ///
  /// The clips table declares an `ON DELETE CASCADE` FK on `draft_id`, but
  /// `foreign_keys` enforcement is not enabled on this connection, so the
  /// cascade never fires. Deleting the clip rows explicitly (mirroring
  /// [saveDraftWithClips]) keeps orphaned clip rows from surviving and keeping
  /// the draft's media referenced — which blocks file cleanup and leaks the
  /// clip/frame files. Returns the number of draft rows deleted.
  Future<int> deleteDraft(String id) =>
      transaction(() => _deleteDraftWithClips(id));

  /// Deletes an owned or legacy draft and returns the exact rows removed.
  /// A null [ownerPubkey] permits legacy rows only.
  Future<({DraftRow row, List<ClipRow> clips})?> deleteOwnedDraftWithClips(
    String id, {
    required String? ownerPubkey,
  }) => transaction(() async {
    final row =
        await (select(drafts)..where(
              (t) =>
                  t.id.equals(id) &
                  (ownerPubkey == null
                      ? t.ownerPubkey.isNull()
                      : _ownedOrLegacy(t.ownerPubkey, ownerPubkey)),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    final clipRows = await attachedDatabase.clipsDao.getClipsByDraftId(id);
    await _deleteDraftWithClips(id);
    return (row: row, clips: clipRows);
  });

  Future<int> _deleteDraftWithClips(String id) async {
    await (delete(clips)..where((t) => t.draftId.equals(id))).go();
    return (delete(drafts)..where((t) => t.id.equals(id))).go();
  }

  /// Delete drafts older than a given date
  Future<int> deleteOlderThan(DateTime dateTime) {
    return (delete(
      drafts,
    )..where((t) => t.lastModified.isSmallerThanValue(dateTime))).go();
  }

  /// Watch all drafts (reactive stream).
  /// When [ownerPubkey] is provided, returns only drafts owned by that
  /// account **plus** legacy drafts with no owner.
  Stream<List<DraftRow>> watchAllDrafts({int? limit, String? ownerPubkey}) {
    final query = select(drafts)
      ..where((t) => _ownedOrLegacy(t.ownerPubkey, ownerPubkey))
      ..orderBy([
        (t) =>
            OrderingTerm(expression: t.lastModified, mode: OrderingMode.desc),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.watch();
  }

  /// Watch a single draft by ID (reactive stream)
  Stream<DraftRow?> watchDraftById(String id) {
    return (select(drafts)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// Watch drafts filtered by publish status (reactive stream).
  /// When [ownerPubkey] is provided, returns only drafts owned by that
  /// account **plus** legacy drafts with no owner.
  Stream<List<DraftRow>> watchDraftsByStatus(
    String status, {
    int? limit,
    String? ownerPubkey,
  }) {
    final query = select(drafts)
      ..where(
        (t) =>
            t.publishStatus.equals(status) &
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey),
      )
      ..orderBy([
        (t) =>
            OrderingTerm(expression: t.lastModified, mode: OrderingMode.desc),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.watch();
  }

  /// Get count of drafts by publish status.
  /// When [ownerPubkey] is provided, counts only drafts owned by that
  /// account **plus** legacy drafts with no owner.
  Future<int> getCountByStatus(String status, {String? ownerPubkey}) async {
    final query = selectOnly(drafts)
      ..where(
        drafts.publishStatus.equals(status) &
            _ownedOrLegacy(drafts.ownerPubkey, ownerPubkey),
      )
      ..addColumns([drafts.id.count()]);
    final result = await query.getSingle();
    return result.read(drafts.id.count()) ?? 0;
  }

  /// Get total count of all drafts.
  /// When [ownerPubkey] is provided, counts only drafts owned by that
  /// account **plus** legacy drafts with no owner.
  Future<int> getCount({String? ownerPubkey}) async {
    final query = selectOnly(drafts)
      ..where(_ownedOrLegacy(drafts.ownerPubkey, ownerPubkey))
      ..addColumns([drafts.id.count()]);
    final result = await query.getSingle();
    return result.read(drafts.id.count()) ?? 0;
  }

  /// Clear all drafts, along with every draft-owned clip row.
  ///
  /// Deletes clip rows with a non-null `draft_id` too (the FK cascade does not
  /// fire — see [deleteDraft]); library clips have a NULL `draft_id` and are
  /// preserved. Returns the number of draft rows deleted.
  Future<int> clearAll() {
    return transaction(() async {
      await (delete(clips)..where((t) => t.draftId.isNotNull())).go();
      return delete(drafts).go();
    });
  }

  /// Delete all drafts owned by [userPubkey].
  ///
  /// Legacy drafts with NULL ownerPubkey are preserved because they
  /// cannot be attributed to any specific account.
  /// Used on destructive sign-out to prevent cross-account data leaks.
  Future<int> deleteAllForUser(String userPubkey) {
    return (delete(
      drafts,
    )..where((t) => t.ownerPubkey.equals(userPubkey))).go();
  }

  /// Claim legacy drafts (NULL ownerPubkey) or rows owned by the optional
  /// [sourceOwnerPubkey] marker for [newOwnerPubkey].
  ///
  /// Called during session setup so that pre-multi-account drafts are
  /// attributed to the user who created them and signed-out recorder drafts
  /// are claimed by the next successful sign-in.
  Future<int> claimLegacyRows(
    String newOwnerPubkey, {
    String? sourceOwnerPubkey,
  }) {
    return (update(drafts)..where(
          (t) => sourceOwnerPubkey == null
              ? t.ownerPubkey.isNull()
              : t.ownerPubkey.isNull() |
                    t.ownerPubkey.equals(sourceOwnerPubkey),
        ))
        .write(DraftsCompanion(ownerPubkey: Value(newOwnerPubkey)));
  }

  /// Check if a filename is referenced by any draft-owned file column.
  ///
  /// Prefer [referencedDraftFilenames] when checking more than one file — the
  /// manifest scan below is unindexed, so a per-file loop pays for a full scan
  /// each.
  Future<bool> isDraftFileReferenced(String filename) async {
    final referenced = await referencedDraftFilenames({filename});
    return referenced.isNotEmpty;
  }

  /// The subset of [filenames] referenced by any draft-owned file reference.
  ///
  /// The indexed `rendered_file_path` / `rendered_thumbnail_path` /
  /// `custom_thumbnail_path` columns cover a draft's own media. Layer-owned
  /// files (including detached videos) live in the serialized editor state
  /// rather than an indexed clip row; DraftStorageService writes their
  /// explicit ownership manifest into `data`, which is scanned as the fallback
  /// instead of guessing ownership from arbitrary JSON string values. The
  /// video behind a layer's green screen is another clip's file, so the
  /// manifest leaves it out and it is looked up under its own key.
  ///
  /// Resolves the whole set in a single scan rather than one per filename:
  /// `data` is unindexed, and an orphan sweep of the documents directory asks
  /// about every unreferenced-looking file at once.
  ///
  /// [exceptOwnerPubkey] leaves out the drafts of an account that is being
  /// deleted: its files go before its rows, so those rows must not keep them.
  /// Drafts without an owner still count, since they belong to no known
  /// account.
  Future<Set<String>> referencedDraftFilenames(
    Set<String> filenames, {
    String? exceptOwnerPubkey,
  }) async {
    if (filenames.isEmpty) return const <String>{};

    final referenced = <String>{};
    // Bind the entire batch once so it does not run into SQLite's variable
    // limit when a cleanup sweep checks thousands of filenames at once.
    final indexedRows = await customSelect(
      '''
WITH filenames AS (SELECT value FROM json_each(?1))
SELECT rendered_file_path, rendered_thumbnail_path, custom_thumbnail_path
FROM drafts
WHERE (rendered_file_path IN filenames
    OR rendered_thumbnail_path IN filenames
    OR custom_thumbnail_path IN filenames)
  AND (?2 IS NULL OR owner_pubkey IS NOT ?2)
''',
      variables: [
        Variable<String>(jsonEncode(filenames.toList())),
        Variable<String>(exceptOwnerPubkey),
      ],
      readsFrom: {drafts},
    ).get();
    for (final row in indexedRows) {
      for (final column in const [
        'rendered_file_path',
        'rendered_thumbnail_path',
        'custom_thumbnail_path',
      ]) {
        final value = row.readNullable<String>(column);
        if (value != null && filenames.contains(value)) referenced.add(value);
      }
    }

    final unresolved = filenames.difference(referenced);
    if (unresolved.isEmpty) return referenced;

    // SQLite reads the manifests on the database isolate and returns only
    // their entries. Decoding every draft's `data`, which holds its whole
    // editor history, blocked the caller's isolate, the UI one, for seconds,
    // and the cleanup sweeps used to do it once per file.
    final manifestEntries = await customSelect(
      _ownedFileBasenamesQuery,
      variables: [Variable<String>(exceptOwnerPubkey)],
      readsFrom: {drafts},
    ).get();
    for (final row in manifestEntries) {
      final entry = p.basename(row.read<String>('entry'));
      if (unresolved.contains(entry)) referenced.add(entry);
    }
    return referenced;
  }

  /// Every string in a draft's [draftOwnedFileBasenamesKey] manifest, and every
  /// video behind a green screen anywhere in its `data`. A draft whose `data`
  /// is not valid JSON, or whose manifest is not an array, adds nothing rather
  /// than failing the whole query. The parameter is the account to leave out,
  /// or null.
  static const _ownedFileBasenamesQuery =
      '''
SELECT DISTINCT m.value AS entry
FROM drafts AS d,
  json_each(
    CASE
      WHEN json_valid(d.data)
        AND json_type(d.data, '\$.$draftOwnedFileBasenamesKey') = 'array'
      THEN json_extract(d.data, '\$.$draftOwnedFileBasenamesKey')
    END
  ) AS m
WHERE (?1 IS NULL OR d.owner_pubkey IS NOT ?1)
  AND m.type = 'text'
UNION
SELECT t.atom
FROM drafts AS d,
  json_tree(
    CASE
      WHEN instr(d.data, '"backgroundVideo"') > 0 AND json_valid(d.data)
      THEN d.data
    END
  ) AS t
WHERE (?1 IS NULL OR d.owner_pubkey IS NOT ?1)
  AND t.key = 'backgroundVideo'
  AND t.type = 'text'
''';

  /// Atomically save a draft and its clips in a single transaction.
  ///
  /// This ensures readers never observe a draft with 0 clips during updates.
  Future<void> saveDraftWithClips({
    required String id,
    required String title,
    required String description,
    required String publishStatus,
    required DateTime createdAt,
    required DateTime lastModified,
    required String data,
    required String? renderedFilePath,
    required String? renderedThumbnailPath,
    required String? customThumbnailPath,
    required List<DraftClipData> clipDataList,
    int publishAttempts = 0,
    String? publishError,
    String? ownerPubkey,
  }) {
    return transaction(() async {
      // 1. Upsert the draft row
      await into(drafts).insertOnConflictUpdate(
        DraftsCompanion.insert(
          id: id,
          title: Value(title),
          description: Value(description),
          publishStatus: Value(publishStatus),
          publishAttempts: Value(publishAttempts),
          publishError: Value(publishError),
          createdAt: createdAt,
          lastModified: lastModified,
          data: data,
          renderedFilePath: Value(renderedFilePath),
          renderedThumbnailPath: Value(renderedThumbnailPath),
          customThumbnailPath: Value(customThumbnailPath),
          ownerPubkey: Value(ownerPubkey),
        ),
      );

      final existingClipRows = await (select(
        clips,
      )..where((t) => t.draftId.equals(id))).get();
      final existingById = {for (final row in existingClipRows) row.id: row};

      // 2. Delete existing clips for this draft
      await (delete(clips)..where((t) => t.draftId.equals(id))).go();

      // 3. Insert new clips
      for (final clipData in clipDataList) {
        final rowId = '$id:${clipData.id}';
        final existingRow = existingById[rowId];
        await into(clips).insertOnConflictUpdate(
          ClipsCompanion.insert(
            id: rowId,
            draftId: Value(id),
            orderIndex: Value(clipData.orderIndex),
            durationMs: clipData.durationMs,
            recordedAt: clipData.recordedAt,
            data: clipData.data,
            filePath: Value(clipData.filePath),
            thumbnailPath: Value(clipData.thumbnailPath),
            ownerPubkey: Value(ownerPubkey),
            categoryId: Value(clipData.categoryId ?? existingRow?.categoryId),
            archivedAt: Value(clipData.archivedAt ?? existingRow?.archivedAt),
          ),
        );
      }
    });
  }
}
