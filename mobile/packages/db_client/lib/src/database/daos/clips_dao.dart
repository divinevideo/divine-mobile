// ABOUTME: Data Access Object for video clip persistence operations.
// ABOUTME: Provides CRUD with draft-scoped queries, ordering, and
// ABOUTME: per-account isolation via ownerPubkey.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

part 'clips_dao.g.dart';

/// Data access for the [Clips] table, which holds library clips
/// (`draft_id` NULL, or the autosave draft's) and the clips of drafts.
///
/// Owner-scoped queries return the given owner's rows plus legacy rows
/// without an owner. Listing queries leave trashed rows out unless asked;
/// lookups by id or file name, and the scans for file references, recording
/// hashes and ghost frames, include them.
@DriftAccessor(tables: [Clips])
class ClipsDao extends DatabaseAccessor<AppDatabase> with _$ClipsDaoMixin {
  ClipsDao(super.attachedDatabase);

  /// Cross-account inventory including trashed rows, without clip payloads.
  Future<
    List<
      ({
        String? draftId,
        String? filePath,
        String? ownerPubkey,
        DateTime? deletedAt,
      })
    >
  >
  getClipInventory() {
    final query = selectOnly(clips)
      ..addColumns([
        clips.draftId,
        clips.filePath,
        clips.ownerPubkey,
        clips.deletedAt,
      ]);
    return query
        .map(
          (row) => (
            draftId: row.read(clips.draftId),
            filePath: row.read(clips.filePath),
            ownerPubkey: row.read(clips.ownerPubkey),
            deletedAt: row.read(clips.deletedAt),
          ),
        )
        .get();
  }

  /// Upsert a clip (insert or update on conflict)
  Future<void> upsertClip({
    required String id,
    required int orderIndex,
    required int durationMs,
    required DateTime recordedAt,
    required String data,
    required String? filePath,
    required String? thumbnailPath,
    String? draftId,
    String? ownerPubkey,
  }) {
    return into(clips).insertOnConflictUpdate(
      ClipsCompanion.insert(
        id: id,
        draftId: Value(draftId),
        orderIndex: Value(orderIndex),
        durationMs: durationMs,
        recordedAt: recordedAt,
        data: data,
        filePath: Value(filePath),
        thumbnailPath: Value(thumbnailPath),
        ownerPubkey: Value(ownerPubkey),
      ),
    );
  }

  /// Build a filter expression that returns rows owned by [ownerPubkey]
  /// **or** legacy rows with no owner (NULL).
  Expression<bool> _ownedOrLegacy(
    GeneratedColumn<String> column,
    String? ownerPubkey,
  ) {
    if (ownerPubkey == null) return const Constant(true);
    return column.equals(ownerPubkey) | column.isNull();
  }

  /// Whether a clip is a *library* clip: it has no draft association, or (when
  /// [includeAutosaveDraftId] is given) it belongs to the throwaway autosave /
  /// recording-scratch draft. Clips saved into a named project are excluded.
  Expression<bool> _isLibraryClip(
    GeneratedColumn<String> draftIdColumn,
    String? includeAutosaveDraftId,
  ) {
    if (includeAutosaveDraftId == null) return draftIdColumn.isNull();
    return draftIdColumn.isNull() |
        draftIdColumn.equals(includeAutosaveDraftId);
  }

  /// Get all clips for a draft. Excludes trashed clips.
  Future<List<ClipRow>> getClipsByDraftId(String draftId) {
    final query = select(clips)
      ..where((t) => t.draftId.equals(draftId) & t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]);
    return query.get();
  }

  /// Get a single clip by ID. Returns trashed clips too — callers that
  /// only want active clips must filter on [ClipRow.deletedAt] themselves.
  Future<ClipRow?> getClipById(String id) {
    return (select(clips)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Get all clips sorted by recorded date (newest first). Excludes
  /// trashed clips unless [includeTrashed] is true. When [ownerPubkey] is
  /// provided, returns only clips owned by that account **plus** legacy
  /// clips with no owner.
  ///
  /// [includeTrashed] keeps trashed (restorable) clips in the result — useful
  /// when the caller must account for a clip that can come back. Active-clip
  /// listings should leave it at its default.
  Future<List<ClipRow>> getAllClips({
    int? limit,
    String? ownerPubkey,
    bool includeTrashed = false,
  }) {
    final query = select(clips)
      ..where(
        (t) => includeTrashed
            ? _ownedOrLegacy(t.ownerPubkey, ownerPubkey)
            : _ownedOrLegacy(t.ownerPubkey, ownerPubkey) & t.deletedAt.isNull(),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.recordedAt, mode: OrderingMode.desc),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  /// Every clip row that carries a non-null `ghostFramePath`, projected to the
  /// fields a ghost-frame reference scan needs: `data` to read the frame out
  /// of, and `id` to name the row if its blob turns out to be corrupt.
  /// `draftId` is returned too and is NULL for library clips; no caller
  /// filters on it, and none should — the scan runs after the draft being
  /// cleaned up has lost its own rows, so every row here is a survivor whose
  /// ghost frame must stay alive (#6581).
  ///
  /// Ghost frames have no indexed column — they exist only inside the `data`
  /// blob — so the alternative is loading and JSON-decoding *every* clip row in
  /// the database, which grows with the whole clip library. The `LIKE` still
  /// scans the table, but SQLite discards the non-matching rows before they
  /// cross into Dart, and clips carrying a ghost frame are a small minority of
  /// a typical library.
  ///
  /// Trashed clips are included: a soft-deleted clip can still be restored, so
  /// a ghost frame it references must survive a sharing draft's deletion.
  ///
  /// The predicate matches the encoding `DivineVideoClip.toJson` produces for
  /// a set ghost frame. A clip whose `ghostFramePath` is null serializes to
  /// `"ghostFramePath":null` and is correctly skipped. Because the filter
  /// depends on that encoding, the app layer pins it end-to-end against the
  /// real model in `draft_storage_service_test.dart`.
  Future<List<({String id, String? draftId, String data})>>
  getClipsWithGhostFrames() async {
    final rows = await customSelect(
      'SELECT id, draft_id, data FROM clips WHERE data LIKE ?',
      variables: [Variable.withString('%$_ghostFramePathJsonPrefix%')],
      readsFrom: {clips},
    ).get();

    return [
      for (final row in rows)
        (
          id: row.read<String>('id'),
          draftId: row.read<String?>('draft_id'),
          data: row.read<String>('data'),
        ),
    ];
  }

  /// Serialized prefix of a set `ghostFramePath` inside a clip's `data` blob.
  static const _ghostFramePathJsonPrefix = '"ghostFramePath":"';

  /// The `data` blobs of every clip of [ownerPubkey] (plus legacy clips with
  /// no owner) that carry a recording hash, trashed and draft clips included.
  ///
  /// Like [getClipsWithGhostFrames], the filter depends on the encoding
  /// `DivineVideoClip.toJson` produces, which the app layer pins against the
  /// real model in `clip_library_service_test.dart`.
  Future<List<String>> getClipDataWithRecordingHashes({String? ownerPubkey}) {
    final query = selectOnly(clips)
      ..addColumns([clips.data])
      ..where(
        clips.data.like('%$_recordingSha256JsonPrefix%') &
            _ownedOrLegacy(clips.ownerPubkey, ownerPubkey),
      );
    return query.map((row) => row.read(clips.data)!).get();
  }

  /// Serialized prefix of a set `recordingSha256` inside a clip's `data` blob,
  /// on the clip itself or on one of its sources.
  static const _recordingSha256JsonPrefix = '"recordingSha256":"';

  /// The ids of the clips of [ownerPubkey] (plus legacy clips with no owner)
  /// whose video is the file [fileName]: library, draft and trashed clips
  /// alike.
  Future<List<String>> getClipIdsByFileName(
    String fileName, {
    String? ownerPubkey,
  }) {
    final query = selectOnly(clips)
      ..addColumns([clips.id])
      ..where(
        clips.filePath.equals(fileName) &
            _ownedOrLegacy(clips.ownerPubkey, ownerPubkey),
      );
    return query.map((row) => row.read(clips.id)!).get();
  }

  /// Replaces the `data` blob of the clip [id] with what [rewrite] returns
  /// for the current one, in one transaction so no other write lands between.
  ///
  /// Never inserts: a clip that is gone stays gone. [rewrite] returns `null`
  /// to leave the row as it is.
  ///
  /// Returns true if the row was rewritten.
  Future<bool> rewriteClipData({
    required String id,
    required String? Function(String data) rewrite,
  }) {
    return transaction(() async {
      final row = await getClipById(id);
      if (row == null) return false;
      final data = rewrite(row.data);
      if (data == null || data == row.data) return false;
      final rowsAffected = await (update(clips)..where((t) => t.id.equals(id)))
          .write(ClipsCompanion(data: Value(data)));
      return rowsAffected > 0;
    });
  }

  /// Update the order index of a clip
  Future<bool> updateOrderIndex({
    required String id,
    required int orderIndex,
  }) async {
    final rowsAffected = await (update(clips)..where((t) => t.id.equals(id)))
        .write(ClipsCompanion(orderIndex: Value(orderIndex)));
    return rowsAffected > 0;
  }

  /// Delete a clip by ID
  Future<int> deleteClip(String id) {
    return (delete(clips)..where((t) => t.id.equals(id))).go();
  }

  /// Delete all clips belonging to a draft
  Future<int> deleteClipsByDraftId(String draftId) {
    return (delete(clips)..where((t) => t.draftId.equals(draftId))).go();
  }

  /// Deletes every clip row whose `draft_id` names a draft that no longer
  /// exists, across all owners, and returns the deleted rows so the caller
  /// can reclaim the files only they referenced.
  ///
  /// Builds before 1.0.17 deleted a draft's row without its clips, and the
  /// declared FK cascade never fires (see [DraftsDao.deleteDraft]). Those rows
  /// are invisible — no draft lists them — yet still count as references, so
  /// the recordings they name could never be freed.
  ///
  /// Rows of a draft id in [keepDraftIds] survive without their draft row: the
  /// app passes its autosave id, whose rows the library lists as clips whether
  /// or not that draft row exists. Trashed rows are left to the trash purge,
  /// and library rows (`draft_id` NULL) are never candidates.
  Future<List<ClipRow>> deleteOrphanedDraftClips({
    required Set<String> keepDraftIds,
  }) {
    Expression<bool> isOrphan($ClipsTable t) =>
        t.draftId.isNotNull() &
        t.deletedAt.isNull() &
        t.draftId.isNotIn(keepDraftIds) &
        t.draftId.isNotInQuery(selectOnly(drafts)..addColumns([drafts.id]));

    return transaction(() async {
      final orphans = await (select(clips)..where(isOrphan)).get();
      if (orphans.isNotEmpty) await (delete(clips)..where(isOrphan)).go();
      return orphans;
    });
  }

  /// Watch all clips for a draft (reactive stream). Excludes trashed clips.
  Stream<List<ClipRow>> watchClipsByDraftId(String draftId) {
    final query = select(clips)
      ..where((t) => t.draftId.equals(draftId) & t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]);
    return query.watch();
  }

  /// Watch a single clip by ID (reactive stream)
  Stream<ClipRow?> watchClipById(String id) {
    return (select(clips)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  /// Get count of clips for a draft. Excludes trashed clips.
  Future<int> getCountByDraftId(String draftId) async {
    final query = selectOnly(clips)
      ..where(clips.draftId.equals(draftId) & clips.deletedAt.isNull())
      ..addColumns([clips.id.count()]);
    final result = await query.getSingle();
    return result.read(clips.id.count()) ?? 0;
  }

  // -- Library clip methods (draftId IS NULL) --

  /// Get all library clips, newest first. Excludes trashed clips. When
  /// [ownerPubkey] is provided, returns only clips owned by that account
  /// **plus** legacy clips with no owner.
  ///
  /// Clips in a named draft are excluded; when [includeAutosaveDraftId] is
  /// given, clips in that throwaway autosave draft are included so a
  /// just-recorded clip stays visible while the editor holds it in autosave.
  Future<List<ClipRow>> getLibraryClips({
    int? limit,
    String? ownerPubkey,
    String? includeAutosaveDraftId,
  }) {
    final query = select(clips)
      ..where(
        (t) =>
            _isLibraryClip(t.draftId, includeAutosaveDraftId) &
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey) &
            t.deletedAt.isNull(),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.recordedAt, mode: OrderingMode.desc),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  /// Watch all library clips (reactive stream). Excludes trashed clips.
  /// When [ownerPubkey] is provided, returns only clips owned by that
  /// account **plus** legacy clips with no owner.
  Stream<List<ClipRow>> watchLibraryClips({
    String? ownerPubkey,
    String? includeAutosaveDraftId,
  }) {
    final query = select(clips)
      ..where(
        (t) =>
            _isLibraryClip(t.draftId, includeAutosaveDraftId) &
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey) &
            t.deletedAt.isNull(),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.recordedAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  // -- Category and archive methods --

  /// File a clip under [categoryId], or pass `null` to remove it from its
  /// current category. Does not validate that the category exists or change
  /// the clip's archive marker.
  ///
  /// Returns true if a row was updated.
  Future<bool> setClipCategory({
    required String id,
    required String? categoryId,
  }) async {
    final rows = await (update(clips)..where((t) => t.id.equals(id))).write(
      ClipsCompanion(categoryId: Value(categoryId)),
    );
    return rows > 0;
  }

  /// Mark a clip archived at [archivedAt], or pass `null` to unarchive it.
  ///
  /// Returns true if a row was updated.
  Future<bool> setClipArchived({
    required String id,
    required DateTime? archivedAt,
  }) async {
    final rows = await (update(clips)..where((t) => t.id.equals(id))).write(
      ClipsCompanion(archivedAt: Value(archivedAt)),
    );
    return rows > 0;
  }

  // -- Trash methods --

  /// Mark a clip as trashed at `deletedAt`. Also nulls out `draftId`
  /// when `clearDraftId` is true, decoupling the clip from any draft
  /// session.
  ///
  /// Returns true if a row was updated.
  Future<bool> softDeleteClip({
    required String id,
    required DateTime deletedAt,
    bool clearDraftId = false,
  }) async {
    final companion = clearDraftId
        ? ClipsCompanion(
            deletedAt: Value(deletedAt),
            draftId: const Value(null),
          )
        : ClipsCompanion(deletedAt: Value(deletedAt));
    final rows = await (update(
      clips,
    )..where((t) => t.id.equals(id))).write(companion);
    return rows > 0;
  }

  /// Restore a trashed clip by clearing its `deletedAt` marker. Leaves
  /// `draftId` untouched; the clip lands wherever it was last attached
  /// (library when `draftId` is NULL).
  ///
  /// Returns true if a row was updated.
  Future<bool> restoreClip(String id) async {
    final rows = await (update(clips)..where((t) => t.id.equals(id))).write(
      const ClipsCompanion(deletedAt: Value(null)),
    );
    return rows > 0;
  }

  /// Get all trashed library clips, newest-deleted-first.
  /// When [ownerPubkey] is provided, returns only clips owned by that
  /// account **plus** legacy clips with no owner.
  Future<List<ClipRow>> getTrashedLibraryClips({String? ownerPubkey}) {
    final query = select(clips)
      ..where(
        (t) =>
            t.draftId.isNull() &
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey) &
            t.deletedAt.isNotNull(),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc),
      ]);
    return query.get();
  }

  /// Watch all trashed library clips (reactive stream).
  Stream<List<ClipRow>> watchTrashedLibraryClips({String? ownerPubkey}) {
    final query = select(clips)
      ..where(
        (t) =>
            t.draftId.isNull() &
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey) &
            t.deletedAt.isNotNull(),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  /// Get trashed clips whose `deletedAt` is older than [cutoff], ready
  /// to be hard-deleted by the purge sweep. When [ownerPubkey] is provided,
  /// returns only clips owned by that account **plus** legacy clips with no
  /// owner.
  Future<List<ClipRow>> getTrashedClipsOlderThan(
    DateTime cutoff, {
    String? ownerPubkey,
  }) {
    final query = select(clips)
      ..where(
        (t) =>
            _ownedOrLegacy(t.ownerPubkey, ownerPubkey) &
            t.deletedAt.isNotNull() &
            t.deletedAt.isSmallerThanValue(cutoff),
      );
    return query.get();
  }

  /// Every trashed clip row on the device, across all owners, in named drafts
  /// too.
  Future<List<ClipRow>> getAllTrashedClips() {
    return (select(clips)..where((t) => t.deletedAt.isNotNull())).get();
  }

  /// Deletes every trashed clip row on the device, across all owners, and
  /// returns the deleted rows so the caller can reclaim the files only they
  /// referenced.
  ///
  /// Reads and deletes in one transaction, so a clip restored in the meantime
  /// is neither deleted nor returned.
  Future<List<ClipRow>> deleteAllTrashedClips() {
    return transaction(() async {
      final trashed = await getAllTrashedClips();
      if (trashed.isNotEmpty) {
        await (delete(clips)..where((t) => t.deletedAt.isNotNull())).go();
      }
      return trashed;
    });
  }

  /// Delete all library clips (draftId IS NULL)
  Future<int> clearLibraryClips() {
    return (delete(clips)..where((t) => t.draftId.isNull())).go();
  }

  /// Clear all clips
  Future<int> clearAll() {
    return delete(clips).go();
  }

  /// Delete all clips owned by [userPubkey].
  ///
  /// A draft lists its clips whoever owns them, so a clip in a draft that is
  /// not this account's stays and goes to the owner of the draft.
  ///
  /// Legacy clips with NULL ownerPubkey are preserved because they
  /// cannot be attributed to any specific account.
  /// Used on destructive sign-out to prevent cross-account data leaks.
  Future<int> deleteAllForUser(String userPubkey) {
    return transaction(() async {
      await customUpdate(
        '''
UPDATE clips
SET owner_pubkey =
  (SELECT drafts.owner_pubkey FROM drafts WHERE drafts.id = clips.draft_id)
WHERE owner_pubkey = ? AND draft_id IN (SELECT id FROM drafts)
''',
        variables: [Variable<String>(userPubkey)],
        updates: {clips},
        updateKind: UpdateKind.update,
      );
      final owned = delete(clips)
        ..where((t) => t.ownerPubkey.equals(userPubkey));
      return owned.go();
    });
  }

  /// Claim legacy clips (NULL ownerPubkey) or rows owned by the optional
  /// [sourceOwnerPubkey] marker for [newOwnerPubkey].
  ///
  /// Called during session setup so that pre-multi-account clips are
  /// attributed to the user who created them and signed-out recorder clips
  /// are claimed by the next successful sign-in.
  Future<int> claimLegacyRows(
    String newOwnerPubkey, {
    String? sourceOwnerPubkey,
  }) {
    return (update(clips)..where(
          (t) => sourceOwnerPubkey == null
              ? t.ownerPubkey.isNull()
              : t.ownerPubkey.isNull() |
                    t.ownerPubkey.equals(sourceOwnerPubkey),
        ))
        .write(ClipsCompanion(ownerPubkey: Value(newOwnerPubkey)));
  }

  /// Check if a filename is referenced by any clip-owned file reference.
  ///
  /// Prefer [referencedFilenames] when checking more than one file — the JSON
  /// scan below is unindexed, so a per-file loop pays for a full scan each.
  Future<bool> isFileReferenced(String filename) async {
    final referenced = await referencedFilenames({filename});
    return referenced.isNotEmpty;
  }

  /// The subset of [filenames] referenced by any clip-owned file reference.
  ///
  /// The indexed `file_path` / `thumbnail_path` columns cover normal clips and
  /// thumbnail assets. Frames-only stop-motion clips have no `file_path`; their
  /// source stills live inside the JSON `data` blob as
  /// `stopMotionFrames[].path`, so candidate JSON rows are decoded and checked
  /// before cleanup deletes a shared frame file.
  ///
  /// Resolves the whole set in a single scan rather than one per filename:
  /// `data` is unindexed, and deleting one stop-motion session asks about every
  /// still in it at once.
  ///
  /// [exceptOwnerPubkey] leaves out the clips of an account that is being
  /// deleted: its files go before its rows, so those rows must not keep them.
  /// Clips without an owner still count, since they belong to no known account,
  /// and so do its clips in a draft that is not its own.
  ///
  /// [includeTrashed] false leaves out trashed clips, to tell which files only
  /// the trash still holds. Deleting files needs the default: a trashed clip
  /// can be restored.
  Future<Set<String>> referencedFilenames(
    Set<String> filenames, {
    String? exceptOwnerPubkey,
    bool includeTrashed = true,
  }) async {
    if (filenames.isEmpty) return const <String>{};

    final referenced = <String>{};
    // Bind the entire batch once: one parameter per filename per column
    // would hit SQLite's variable limit on a large stop-motion backlog.
    final indexedRows = await customSelect(
      '''
WITH filenames AS (SELECT value FROM json_each(?2))
SELECT file_path, thumbnail_path FROM clips
WHERE (file_path IN filenames OR thumbnail_path IN filenames)
  AND $_countsWithoutAccount
  AND ${_countsWithTrash(includeTrashed: includeTrashed)}
''',
      variables: [
        Variable<String>(exceptOwnerPubkey),
        Variable<String>(jsonEncode(filenames.toList())),
      ],
      readsFrom: {clips, drafts},
    ).get();
    for (final row in indexedRows) {
      final filePath = row.readNullable<String>('file_path');
      final thumbnailPath = row.readNullable<String>('thumbnail_path');
      if (filePath != null && filenames.contains(filePath)) {
        referenced.add(filePath);
      }
      if (thumbnailPath != null && filenames.contains(thumbnailPath)) {
        referenced.add(thumbnailPath);
      }
    }

    final unresolved = filenames.difference(referenced);
    if (unresolved.isEmpty) return referenced;

    // SQLite walks the JSON on the database isolate and returns only the
    // strings that can name a file. Decoding every `data` blob here instead
    // blocked the caller's isolate, the UI one, for seconds on a large
    // library, and the cleanup sweeps used to do it once per file.
    final candidates = await customSelect(
      _jsonFilePathCandidatesQuery(includeTrashed: includeTrashed),
      variables: [Variable<String>(exceptOwnerPubkey)],
      readsFrom: {clips, drafts},
    ).get();
    for (final row in candidates) {
      final key = _owningJsonKey(row.read<String>('fullkey'));
      if (key == null || !_jsonFilePathKeys.contains(key)) continue;
      final filename = p.basename(row.read<String>('atom'));
      if (unresolved.contains(filename)) referenced.add(filename);
    }

    return referenced;
  }

  /// Whether a clip row still counts when account `?1` is left out. Every row
  /// does when `?1` is null.
  static const _countsWithoutAccount = '''
(?1 IS NULL
    OR clips.owner_pubkey IS NOT ?1
    OR clips.draft_id IN (SELECT id FROM drafts WHERE owner_pubkey IS NOT ?1))''';

  /// Whether a clip row still counts when the trash may be left out.
  static String _countsWithTrash({required bool includeTrashed}) =>
      includeTrashed ? 'TRUE' : 'clips.deleted_at IS NULL';

  /// Every string in a clip's `data` stored under a [_jsonFilePathKeys] key, or
  /// in an array, with its full JSON path. [_owningJsonKey] then decides which
  /// key an array element belongs to.
  ///
  /// A row whose `data` is not valid JSON is skipped rather than failing the
  /// whole query. The parameter is the account to leave out, or null.
  static String _jsonFilePathCandidatesQuery({required bool includeTrashed}) =>
      '''
SELECT t.fullkey AS fullkey, t.atom AS atom
FROM clips,
  json_tree(
    CASE WHEN json_valid(clips.data) THEN clips.data ELSE 'null' END
  ) AS t
WHERE $_countsWithoutAccount
  AND ${_countsWithTrash(includeTrashed: includeTrashed)}
  AND t.type = 'text'
  AND (t.key IN (${_jsonFilePathKeys.map((key) => "'$key'").join(', ')})
    OR typeof(t.key) = 'integer')
''';

  /// The object key a JSON value at [fullkey] is stored under, looking
  /// through arrays: `$.a.retainedSourcePaths[2]` belongs to
  /// `retainedSourcePaths`. Null for a value that no key holds, such as the
  /// items of a top-level array.
  static String? _owningJsonKey(String fullkey) {
    final match = _owningJsonKeyPattern.firstMatch(fullkey);
    return match?.group(1) ?? match?.group(2);
  }

  /// SQLite quotes a label unless it is a letter followed by letters and
  /// digits. Both forms are read, so a change in that rule cannot hide a
  /// reference and let its file be deleted.
  static final _owningJsonKeyPattern = RegExp(
    r'\.(?:"(.*)"|([A-Za-z][A-Za-z0-9]*))(?:\[\d+\])*$',
  );

  /// JSON keys inside a clip's `data` blob whose value is a file this clip
  /// owns. A filename found under one of these keys is live and must survive
  /// cleanup, even when no indexed column points at it.
  ///
  /// `rawSourcePath` is a stabilized clip's unstabilized footage, kept to turn
  /// stabilization off again; it is orphaned to the diff the same way.
  /// `boomerangSourcePath` is a boomerang's footage before the bounce, kept to
  /// turn the boomerang off again, for the same reason.
  ///
  /// `chromaKeySourcePath` and `backgroundImage` belong here for the same
  /// reason as the reverse caches: baking a green screen swaps the clip's
  /// `file_path` to the keyed render, which makes the pre-key original look
  /// orphaned to the draft-save diff — but the clip still needs it to undo or
  /// re-tune the key.
  ///
  /// `backgroundVideo` is another library clip's file, played behind the
  /// subject. Deleting that clip must not delete the file while a key still
  /// renders it: a recorded key waiting to bake, or a baked one that can be
  /// re-tuned.
  ///
  /// `compositeThumbnailPath` is a dual-camera take's library picture: the
  /// main frame with the second camera's window drawn over it. The indexed
  /// `thumbnail_path` holds the main frame alone, so this is the only
  /// reference to it.
  static const _jsonFilePathKeys = {
    'filePath',
    'thumbnailPath',
    'ghostFramePath',
    'forwardVideoPath',
    'reversedVideoPath',
    'retainedSourcePaths',
    'chromaKeySourcePath',
    'rawSourcePath',
    'boomerangSourcePath',
    'backgroundImage',
    'backgroundVideo',
    'compositeThumbnailPath',
    'path',
  };
}
