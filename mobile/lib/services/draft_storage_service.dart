// ABOUTME: Service for persisting vine drafts using Drift database
// ABOUTME: Handles save, load, delete, clear, and migration from SharedPreferences

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_local_audio_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/series_episode_tags.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/file_cleanup_service.dart';
import 'package:openvine/services/local_audio_cleanup_service.dart';
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/utils/animated_sticker.dart';
import 'package:openvine/utils/editor_state_contents.dart';
import 'package:openvine/utils/editor_state_history_stats.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class DraftStorageService {
  DraftStorageService({
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    this.ownerPubkey,
    SharedPreferences? preferences,
    CrashReporter? crashReporter,
  }) : _crashReporter = crashReporter ?? const SilentCrashReporter(),
       _draftsDao = draftsDao,
       _clipsDao = clipsDao,
       _localAudioCleanup = LocalAudioCleanupService(
         draftsDao: draftsDao,
         clipsDao: clipsDao,
         preferences: preferences,
       );

  final DraftsDao _draftsDao;

  /// Shared sweep over every store that can name a draft-local audio file.
  final LocalAudioCleanupService _localAudioCleanup;

  final CrashReporter _crashReporter;

  @visibleForTesting
  CrashReporter get crashReporterForTesting => _crashReporter;

  final ClipsDao _clipsDao;

  /// Hex pubkey of the current account. When set, new drafts are tagged
  /// with this owner and queries filter by it (plus legacy NULL rows).
  final String? ownerPubkey;

  /// Owner marker for drafts captured before a user is signed in.
  ///
  /// Do not store new signed-out drafts as NULL: NULL is the legacy migration
  /// shape that signed-in services intentionally claim for backward
  /// compatibility.
  static const anonymousOwnerPubkey = '__anonymous_offline_draft__';

  static const String _storageKey = 'vine_drafts';

  /// Migrate drafts from SharedPreferences to Drift database.
  ///
  /// TODO(hm21): Remove migration in the future.
  /// That migration was created at 03.03.2026.
  Future<void> migrateOldDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString == null || jsonString.isEmpty) return;

    final documentsPath = await getDocumentsPath();
    final jsonList = json.decode(jsonString) as List<dynamic>;

    final failedDrafts = <dynamic>[];
    var successCount = 0;

    for (final rawJson in jsonList) {
      try {
        final draftMap = rawJson as Map<String, dynamic>;
        final draft = DivineVideoDraft.fromJson(draftMap, documentsPath);

        // Persist the draft and its clips atomically. A non-transactional
        // migration could be interrupted (e.g. the app is backgrounded or
        // killed right after an OS update) between writing the draft row
        // and its clip rows, leaving a draft with 0 clips. Readers treat
        // such rows as corrupted and permanently delete them, silently
        // destroying the user's drafts. Committing both in one transaction
        // guarantees a draft is never observed without its clips.
        final draftJson = draft.toJson();
        // Remove clips from JSON blob – they live in their own table.
        draftJson.remove('clips');

        final clipDataList = <DraftClipData>[];
        for (var i = 0; i < draft.clips.length; i++) {
          final clip = draft.clips[i];
          clipDataList.add(
            DraftClipData(
              id: clip.id,
              orderIndex: i,
              durationMs: clip.duration.inMilliseconds,
              recordedAt: clip.recordedAt,
              data: json.encode(clip.toJson()),
              filePath: clip.video?.file?.path != null
                  ? p.basename(clip.video!.file!.path)
                  : null,
              thumbnailPath: clip.thumbnailPath != null
                  ? p.basename(clip.thumbnailPath!)
                  : null,
            ),
          );
        }

        await _draftsDao.saveDraftWithClips(
          id: draft.id,
          title: draft.title,
          description: draft.description,
          publishStatus: draft.publishStatus.name,
          createdAt: draft.createdAt,
          lastModified: draft.lastModified,
          publishAttempts: draft.publishAttempts,
          publishError: draft.publishError,
          data: json.encode(draftJson),
          renderedFilePath: draft.finalRenderedClip?.video?.file?.path != null
              ? p.basename(draft.finalRenderedClip!.video!.file!.path)
              : null,
          renderedThumbnailPath: draft.finalRenderedClip?.thumbnailPath != null
              ? p.basename(draft.finalRenderedClip!.thumbnailPath!)
              : null,
          customThumbnailPath: draft.customThumbnailPath != null
              ? p.basename(draft.customThumbnailPath!)
              : null,
          clipDataList: clipDataList,
          ownerPubkey: ownerPubkey,
        );
        successCount++;
      } catch (e) {
        Log.error(
          'Failed to migrate draft: $e',
          name: 'DraftStorageService',
          category: LogCategory.video,
        );
        failedDrafts.add(rawJson);
      }
    }

    if (failedDrafts.isEmpty) {
      // All drafts migrated successfully - remove the legacy key
      await prefs.remove(_storageKey);
      Log.info(
        '📂 Migrated $successCount drafts from SharedPreferences to Drift',
        name: 'DraftStorageService',
      );
    } else {
      // Keep only failed drafts for retry on next app launch
      await prefs.setString(_storageKey, json.encode(failedDrafts));
      Log.warning(
        '⚠️ Migrated $successCount drafts, ${failedDrafts.length} failed and '
        'will be retried on next launch',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
    }
  }

  /// Save a draft to storage. If a draft with the same ID exists, it will be
  /// updated. When updating, clip/thumbnail files the old draft referenced but
  /// the new one no longer does are orphaned.
  ///
  /// By default those orphans are deleted immediately. Pass
  /// [deferOrphanCleanup] to instead hand the candidate paths to the caller —
  /// the active editor session uses this to keep files that are still reachable
  /// through its undo/redo history alive until teardown. Deleting them mid-
  /// session would land undo/redo on a clip whose source file is gone
  /// (`COMPOSITION_ERROR`); the session reaps them once that history is gone.
  ///
  /// A writer that saves the same draft repeatedly can pass one
  /// [ownedFilesMemo] to each save; the files the row owns are then taken from
  /// the save that wrote it instead of being read back from the row.
  ///
  /// Throws a `SqliteException` if the underlying Drift read/write fails —
  /// e.g. the database is locked, the disk is full, or the file is corrupt.
  /// These are environmental IO failures (an `Exception`, not an `Error`), so
  /// per the reportability matrix they are expected rather than bugs. Orphaned
  /// clip-file deletions are best-effort: their failures are logged and
  /// swallowed, never thrown.
  Future<void> saveDraft(
    DivineVideoDraft draft, {
    void Function(List<String?> orphanPaths)? deferOrphanCleanup,
    DraftOwnedFilesMemo? ownedFilesMemo,
  }) async {
    Log.debug(
      '💾 Saving draft: ${draft.id}',
      name: 'DraftStorageService',
      category: LogCategory.video,
    );
    final stopwatch = Stopwatch()..start();

    // Check for orphaned files before overwriting. Delete them only after the
    // new row is committed, so this draft's old indexed file references no
    // longer protect files it just stopped using. Read across accounts: the
    // upsert below is keyed on `id` alone and destroys whatever row is there,
    // so an owner-scoped read here would skip the cleanup for the very files
    // it just orphaned.
    final documentsPath = await getDocumentsPath();
    final previouslyOwnedFilePaths =
        ownedFilesMemo?._ownedFilePathsOf(draft.id) ??
        await _previouslyOwnedFilePaths(draft.id, documentsPath);
    final layerOwnedFilePaths = _layerOwnedFilePaths(
      draft.editorStateHistory,
      documentsPath,
    );
    final newOwnedFilePaths = ownedFilePaths(
      draft,
      documentsPath,
      layerOwnedFilePaths: layerOwnedFilePaths,
    );
    // Both halves diff [DivineVideoClip.ownedFilePaths]. The local list this
    // replaced had fallen behind the model — no reverse caches, no ghost
    // frame — so a render a transform dropped was invisible to this sweep.
    final orphanedFiles = <String?>[
      ...?previouslyOwnedFilePaths?.where(
        (path) => !newOwnedFilePaths.contains(path),
      ),
    ];

    // Upsert draft and clips atomically in a single transaction
    final draftJson = draft.toJson();
    // Indexed draft and clip columns already own ordinary timeline media.
    // Only layer-owned assets need the JSON manifest; including indexed clip
    // media here would keep it alive after its clip rows are deliberately
    // removed (for example by a library hard-delete).
    draftJson[draftOwnedFileBasenamesKey] = layerOwnedFilePaths
        .map(p.basename)
        .toSet()
        .toList();
    // Remove clips from JSON blob – they live in their own table
    draftJson.remove('clips');
    final draftData = await _encodeDraftData(draftJson);

    final clipDataList = <DraftClipData>[];
    for (var i = 0; i < draft.clips.length; i++) {
      final clip = draft.clips[i];
      clipDataList.add(
        DraftClipData(
          id: clip.id,
          orderIndex: i,
          durationMs: clip.duration.inMilliseconds,
          recordedAt: clip.recordedAt,
          data: json.encode(clip.toJson()),
          filePath: clip.video?.file?.path != null
              ? p.basename(clip.video!.file!.path)
              : null,
          thumbnailPath: clip.thumbnailPath != null
              ? p.basename(clip.thumbnailPath!)
              : null,
          categoryId: clip.categoryId,
          archivedAt: clip.archivedAt,
        ),
      );
    }

    Future<void> write() => _draftsDao.saveDraftWithClips(
      id: draft.id,
      title: draft.title,
      description: draft.description,
      publishStatus: draft.publishStatus.name,
      createdAt: draft.createdAt,
      lastModified: draft.lastModified,
      publishAttempts: draft.publishAttempts,
      publishError: draft.publishError,
      data: draftData,
      renderedFilePath: draft.finalRenderedClip?.video?.file?.path != null
          ? p.basename(draft.finalRenderedClip!.video!.file!.path)
          : null,
      renderedThumbnailPath: draft.finalRenderedClip?.thumbnailPath != null
          ? p.basename(draft.finalRenderedClip!.thumbnailPath!)
          : null,
      customThumbnailPath: draft.customThumbnailPath != null
          ? p.basename(draft.customThumbnailPath!)
          : null,
      clipDataList: clipDataList,
      ownerPubkey: ownerPubkey,
    );

    // Only the initial handoff owns the autosave. Put the publish copy
    // and retirement of its exact source in the same SQLite transaction.
    // A later checkpoint must never consume a reused recovery slot.
    if (draft.postsAsSeries &&
        draft.publishStatus == PublishStatus.publishing &&
        draft.sourceDraftId == VideoEditorConstants.autoSaveId &&
        draft.id != VideoEditorConstants.autoSaveId &&
        previouslyOwnedFilePaths == null) {
      await _draftsDao.transaction(() async {
        await write();
        const slot = VideoEditorConstants.autoSaveId;
        final row = await _draftsDao.getDraftById(
          slot,
          ownerPubkey: ownerPubkey,
        );
        if (row == null || row.ownerPubkey != ownerPubkey) return;
        final source = _tryParseDraftRow(
          row: row,
          clipRows: await _clipsDao.getClipsByDraftId(slot),
          documentsPath: documentsPath,
        );
        if (source == null ||
            !source.postsAsSeries ||
            source.clips.isEmpty ||
            !listEquals(
              source.clips.map((c) => c.id).toList(),
              draft.clips.map((c) => c.id).toList(),
            )) {
          return;
        }
        final deleted = await _draftsDao.deleteOwnedDraftWithClips(
          slot,
          ownerPubkey: ownerPubkey,
        );
        if (deleted == null) throw StateError('Series autosave handoff failed');
        orphanedFiles.addAll(
          ownedFilePaths(source, documentsPath).difference(newOwnedFilePaths),
        );
      });
    } else {
      await write();
    }
    ownedFilesMemo?._remember(draft.id, newOwnedFilePaths);
    final weight = _describeStoredDraft(draftData, draft);
    Log.info(
      '💾 Saved draft ${draft.id} in ${stopwatch.elapsedMilliseconds} ms: '
      '$weight',
      name: 'DraftStorageService',
      category: LogCategory.video,
    );
    InterruptedRenderMonitor.noteLastDraft('${draft.id}: $weight');

    // Reap orphaned files only after the new draft/clip rows are committed, so
    // this draft's old indexed references no longer protect them. When the
    // caller defers, hand over the candidates instead — they may still be
    // reachable through the editor's live undo/redo history.
    if (deferOrphanCleanup != null) {
      deferOrphanCleanup(orphanedFiles);
    } else {
      await FileCleanupService.deleteFilesIfUnreferenced(
        orphanedFiles,
        draftsDao: _draftsDao,
        clipsDao: _clipsDao,
      );
    }
  }

  /// The files the stored row of draft [id] owns, or `null` when there is no
  /// readable row. Read across accounts — see [saveDraft].
  ///
  /// Decoding the row means parsing its whole editor history, and the editor
  /// autosaves after every change, so the parse and the ownership walk run off
  /// the UI isolate.
  Future<Set<String>?> _previouslyOwnedFilePaths(
    String id,
    String documentsPath,
  ) async {
    final row = await _draftsDao.getDraftById(id);
    if (row == null) return null;
    final clipRows = await _clipsDao.getClipsByDraftId(id);
    final result = await _runOffMain(_ownedFilePathsOfRow, (
      row: row,
      clipRows: clipRows,
      documentsPath: documentsPath,
    ));
    if (result.parseError case final error?) {
      Log.error(
        '🧹 Skipping corrupt draft ${row.id}: $error',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
    }
    return result.ownedFilePaths;
  }

  static ({Set<String>? ownedFilePaths, String? parseError})
  _ownedFilePathsOfRow(
    ({DraftRow row, List<ClipRow> clipRows, String documentsPath}) input,
  ) {
    try {
      final draft = DivineVideoDraft.fromDriftRow(
        row: input.row,
        clipRows: input.clipRows,
        documentsPath: input.documentsPath,
      );
      return (
        ownedFilePaths: ownedFilePaths(draft, input.documentsPath),
        parseError: null,
      );
    } catch (e) {
      return (ownedFilePaths: null, parseError: '$e');
    }
  }

  /// Encodes the draft `data` column off the UI isolate: with a long editor
  /// history it is large, and every autosave re-encodes it.
  static Future<String> _encodeDraftData(Map<String, dynamic> draftJson) =>
      _runOffMain(_encodeJson, draftJson);

  static String _encodeJson(Map<String, dynamic> value) => json.encode(value);

  /// Runs [callback] on a background isolate, or here when [message] cannot
  /// cross an isolate boundary — the move is an optimization, never a reason
  /// for a save to fail.
  static Future<R> _runOffMain<Q, R>(R Function(Q) callback, Q message) async {
    try {
      return await compute(callback, message);
    } catch (_) {
      // Running it here either succeeds (the message could not be sent) or
      // throws the callback's own error to the caller, as it did before.
      return callback(message);
    }
  }

  /// The files [draft] owns, except its audio: see
  /// [DraftLocalAudioPaths.localAudioFilePaths].
  static Set<String> ownedFilePaths(
    DivineVideoDraft draft,
    String documentsPath, {
    Set<String>? layerOwnedFilePaths,
  }) => {
    for (final clip in draft.clips)
      ...clip.ownedFilePaths.whereType<String>().where(
        (path) => path.isNotEmpty,
      ),
    if (draft.finalRenderedClip != null)
      ...draft.finalRenderedClip!.ownedFilePaths.whereType<String>().where(
        (path) => path.isNotEmpty,
      ),
    if (draft.customThumbnailPath case final path? when path.isNotEmpty) path,
    ...layerOwnedFilePaths ??
        _layerOwnedFilePaths(draft.editorStateHistory, documentsPath),
  };

  /// The files the layers anywhere in [history] own: the media of detached
  /// clips and the moving files of animated stickers.
  static Set<String> _layerOwnedFilePaths(
    Map<String, dynamic> history,
    String documentsPath,
  ) => {
    ...DetachedClipLayerData.ownedFilePathsInHistory(history, documentsPath),
    ...keptAnimatedStickerPathsInHistory(history, documentsPath),
  };

  /// Never offer a reminder for a legacy, deleted, scheduled, series-bound,
  /// failed/publishing, empty or posted draft.
  Stream<bool> watchEditableDraft(String id) {
    final owner = ownerPubkey;
    if (owner == null || owner.isEmpty) {
      return Stream<bool>.value(false);
    }
    return _draftsDao.watchReminderRows(id: id, ownerPubkey: owner).asyncMap((
      rows,
    ) async {
      final summaries = await _summarize(rows, reminderId: id);
      return summaries.any((draft) => draft.canResumeFromReminder);
    }).distinct();
  }

  /// Get total count of drafts without loading their data.
  Future<int> getDraftCount() => _draftsDao.getCount(ownerPubkey: ownerPubkey);

  /// Returns drafts matching any of the given [statuses].
  ///
  /// Queries the database directly by `publish_status` column instead of
  /// loading all drafts into memory. Corrupted rows (0 clips) are cleaned
  /// up automatically. Pending series retain their original timelines so a
  /// failed upload can still be dismissed when only some media survives.
  Future<List<DivineVideoDraft>> getDraftsByPublishStatuses(
    Set<PublishStatus> statuses,
  ) async {
    final documentsPath = await getDocumentsPath();
    final drafts = <DivineVideoDraft>[];
    final corruptedDraftIds = <String>[];
    final localOnlyHiddenOriginals = <String>{};
    if (statuses.contains(PublishStatus.draft) &&
        !statuses.contains(PublishStatus.localOnly)) {
      final summaries = await _draftsDao.getDraftSummaries(
        ownerPubkey: ownerPubkey,
      );
      for (final row in summaries) {
        if (row.publishStatus == PublishStatus.localOnly.name) {
          final hidden = _originalHiddenBy(row);
          if (hidden != null) localOnlyHiddenOriginals.add(hidden);
        }
      }
    }

    for (final status in statuses) {
      final rows = await _draftsDao.getDraftsByStatus(
        status.name,
        ownerPubkey: ownerPubkey,
      );

      for (final row in rows) {
        if (status == PublishStatus.draft &&
            localOnlyHiddenOriginals.contains(row.id)) {
          continue;
        }
        final clipRows = await _clipsDao.getClipsByDraftId(row.id);

        if (clipRows.isEmpty) {
          corruptedDraftIds.add(row.id);
          continue;
        }

        final draft = _tryParseDraftRow(
          row: row,
          clipRows: clipRows,
          documentsPath: documentsPath,
        );
        if (draft == null) continue;
        final pending =
            status == PublishStatus.publishing ||
            status == PublishStatus.failed;
        // Discovery must keep the failure visible even if Retry cannot
        // render it. Dismissal parks the complete checkpoint for editing.
        if (pending &&
            (draft.postsAsSeries ||
                isSeriesPartDraftId(draft.id, draft.sourceDraftId))) {
          drafts.add(draft);
          continue;
        }
        final validatedDraft = _validatedDraft(draft);
        if (validatedDraft != null) {
          drafts.add(validatedDraft);
        }
      }
    }

    if (corruptedDraftIds.isNotEmpty) {
      Log.warning(
        '🧹 Removing ${corruptedDraftIds.length} corrupted '
        'draft(s) with 0 clips: $corruptedDraftIds',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
      for (final id in corruptedDraftIds) {
        await _draftsDao.deleteDraft(id);
      }
    }

    return drafts;
  }

  /// Updates the publish status of a draft directly in the database.
  ///
  /// More efficient than loading the full draft, mutating, and saving.
  Future<bool> updatePublishStatus({
    required String draftId,
    required PublishStatus status,
    String? publishError,
    int? publishAttempts,
    bool requireScheduledPost = false,
  }) {
    return _draftsDao.updatePublishStatus(
      id: draftId,
      publishStatus: status.name,
      publishError: publishError,
      publishAttempts: publishAttempts,
      requireScheduledPost: requireScheduledPost,
    );
  }

  /// Saves the local publishing intent only. A new series is created by
  /// publishing a single draft, so only existing series can take a batch.
  ///
  /// Each draft also gets [episodeTags], the tags the series gives its new
  /// episodes, after its own and as many as it can still carry. They are
  /// added now rather than when it is posted, so the creator can take one
  /// off before posting.
  Future<bool> addToSeries(
    Set<String> ids,
    VideoSeriesSelection series, {
    List<String> episodeTags = const [],
  }) async {
    final owner = ownerPubkey;
    if (owner == null ||
        owner.isEmpty ||
        owner == anonymousOwnerPubkey ||
        ids.contains(VideoEditorConstants.autoSaveId) ||
        (series is NewVideoSeries && ids.length != 1) ||
        (series is ExistingVideoSeries &&
            !series.coordinate.startsWith('30005:$owner:'))) {
      return false;
    }
    final edits = <String, ({String source, List<String>? tags})>{};
    if (episodeTags.isNotEmpty) {
      final documentsPath = await getDocumentsPath();
      for (final id in ids) {
        final row = await _draftsDao.getDraftById(id, ownerPubkey: owner);
        if (row == null) return false;
        final draft = _tryParseDraftRow(
          row: row,
          clipRows: await _clipsDao.getClipsByDraftId(id),
          documentsPath: documentsPath,
        );
        if (draft == null) return false;
        final tags = draftHashtagsWithSeriesTags(draft, episodeTags);
        edits[id] = (
          source: row.data,
          tags: tags.length == draft.hashtags.length ? null : [...tags],
        );
      }
    }
    return _draftsDao.addToSeries(
      ids: ids,
      ownerPubkey: owner,
      series: series.toJson(),
      edits: edits,
    );
  }

  /// Points the draft's remembered publish time at [scheduledAt].
  ///
  /// The draft mirrors the intent the creator last expressed, so a move
  /// rewrites it and a withdrawal clears it. Left alone, a post moved from
  /// Thursday to Friday and then cancelled comes back as a draft still
  /// offering Thursday — a time the creator had already moved away from.
  Future<void> updateScheduledAt({
    required String draftId,
    DateTime? scheduledAt,
  }) async {
    final draft = await getDraftById(draftId);
    if (draft == null) return;
    await saveDraft(
      scheduledAt == null
          ? draft.copyWith(clearScheduledAt: true)
          : draft.copyWith(scheduledAt: scheduledAt),
    );
  }

  /// Whether the draft [id] exists but is owned by a different account.
  ///
  /// Returns `false` for an unknown id (a draft that was never persisted) and
  /// for legacy rows with no owner, so only a genuine cross-account read is
  /// reported. Used to stop a publish from posting another account's video
  /// under the signed-in identity after an account switch.
  Future<bool> isDraftOwnedByAnotherAccount(String id) async {
    final row = await _draftsDao.getDraftById(id);
    final owner = row?.ownerPubkey;
    if (owner == null) return false;
    return owner != ownerPubkey;
  }

  Future<DivineVideoDraft?> getDraftById(String id) =>
      _loadDraft(id, scopedToOwner: true);

  /// Reads the draft [id] regardless of who owns it.
  ///
  /// Row bookkeeping — deleting a row by primary key, or diffing the row an
  /// upsert is about to overwrite — is not an account-facing read: the write it
  /// pairs with (`DraftsDao.deleteDraft`, `saveDraftWithClips`) is keyed on
  /// `id` alone, so scoping only the read would leave the two disagreeing and
  /// silently skip the file cleanup. Anything the user sees goes through
  /// [getDraftById] instead.
  Future<DivineVideoDraft?> _loadDraftAcrossAccounts(String id) =>
      _loadDraft(id, scopedToOwner: false);

  Future<DivineVideoDraft?> _loadDraft(
    String id, {
    required bool scopedToOwner,
  }) async {
    final stopwatch = Stopwatch()..start();
    final row = await _draftsDao.getDraftById(
      id,
      ownerPubkey: scopedToOwner ? ownerPubkey : null,
    );
    if (row == null) {
      Log.debug(
        '📝 Draft not found: $id',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
      return null;
    }

    final clipRows = await _clipsDao.getClipsByDraftId(id);
    final documentsPath = await getDocumentsPath();
    final draft = _tryParseDraftRow(
      row: row,
      clipRows: clipRows,
      documentsPath: documentsPath,
    );
    if (draft != null) {
      final weight = _describeStoredDraft(row.data, draft);
      final message =
          '📂 Loaded draft $id in ${stopwatch.elapsedMilliseconds} ms: $weight';
      Log.info(
        message,
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
      // The in-app log dies with a session iOS kills for memory (#10677).
      // The crash log keeps the line for any report this session still
      // sends, and the render marker for the one the next session sends.
      // Saves stay out of the crash log: every autosave would crowd its 64 KB.
      _crashReporter.log(message);
      InterruptedRenderMonitor.noteLastDraft('$id: $weight');
    }
    return draft;
  }

  /// How heavy the stored [draft] is: the size of its stored [data], its
  /// clips and the length of the longest, how much its editor history holds,
  /// and what the shown step holds.
  /// A draft that grows too heavy takes seconds to load and save, and can run
  /// the editor out of memory.
  static String _describeStoredDraft(String data, DivineVideoDraft draft) {
    final contents = EditorStateContents.of(
      history: draft.editorStateHistory,
      clips: draft.clips,
    ).toString();
    final longest = draft.clips.fold(
      Duration.zero,
      (longest, clip) =>
          clip.trimmedDuration > longest ? clip.trimmedDuration : longest,
    );
    return 'data ${(data.length / 1024).toStringAsFixed(0)} KB, '
        'clips ${draft.clips.length}, '
        'longest ${(longest.inMilliseconds / 1000).toStringAsFixed(1)} s, '
        '${EditorStateHistoryStats.of(draft.editorStateHistory)}'
        '${contents.isEmpty ? '' : '; $contents'}';
  }

  /// Whether a draft row with [id] exists at all, whoever owns it.
  ///
  /// Bookkeeping probe, same rationale as [_loadDraftAcrossAccounts].
  Future<bool> draftExists(String id) async =>
      await _draftsDao.getDraftById(id) != null;

  /// Deserialize a single draft [row] with its [clipRows], returning `null`
  /// (and logging) when the row is corrupt so one bad draft can't abort a
  /// list load or throw out of a single-draft lookup.
  DivineVideoDraft? _tryParseDraftRow({
    required DraftRow row,
    required List<ClipRow> clipRows,
    required String documentsPath,
  }) {
    try {
      return DivineVideoDraft.fromDriftRow(
        row: row,
        clipRows: clipRows,
        documentsPath: documentsPath,
      );
    } catch (e) {
      Log.error(
        '🧹 Skipping corrupt draft ${row.id}: $e',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Get draft by ID with validation - filters out clips with missing video files.
  ///
  /// Returns null if draft not found or all clips are invalid.
  Future<DivineVideoDraft?> getValidatedDraftById(String id) async {
    final draft = await getDraftById(id);
    return draft == null ? null : _validatedDraft(draft);
  }

  /// A direct series retry keeps the source timeline paired with its render.
  /// The original clips need not exist to cut that completed render again.
  Future<DivineVideoDraft?> getDraftForPost(String id) async {
    final draft = await getDraftById(id);
    if (draft == null) return null;
    if (draft.postsAsSeries) return _seriesForPost(draft);
    return _validatedDraft(draft);
  }

  Future<DivineVideoDraft?> _seriesForPost(DivineVideoDraft draft) async {
    final render = draft.finalRenderedClip;
    if (render != null) {
      if (!draft.hasStaleFinalRender && render.hasResolvableVideoFile) {
        return draft;
      }
      // Reconcile saved cuts, pending membership or final cleanup first.
      // Keep the original timeline for the publisher's exact window check.
      // None of them needs the render, so one an update replaced still counts.
      final plan = draft.remainingSeriesPlan;
      if (plan.firstIndex > 0 && plan.windows.isEmpty) {
        return draft;
      }
      if (draft.seriesEpisodeNotAdded == null && plan.windows.isNotEmpty) {
        final part = await getDraftById(
          seriesPartDraftId(draft.id, draft.seriesPartsPublished),
        );
        if (part != null &&
            part.sourceDraftId == draft.id &&
            (part.finalRenderedClip?.hasResolvableVideoFile ?? false)) {
          return draft;
        }
      }
    }
    // A salvaged timeline is an edit. Direct Post must never silently
    // shorten it and report success for an unfinished recording.
    final validated = _validatedDraft(draft);
    return validated != null && listEquals(draft.clips, validated.clips)
        ? validated
        : null;
  }

  /// Move a series out of the camera's autosave slot before a single-video
  /// session takes it. A crash must leave either the original or the named
  /// draft, never two independently publishable copies of a checkpoint.
  /// [matches] lets Save for Later claim only the snapshot it just saved.
  Future<String?> moveSeriesAutosaveToDraft({
    bool Function(DivineVideoDraft)? matches,
  }) => _draftsDao.transaction(
    () async {
      const slot = VideoEditorConstants.autoSaveId;
      final source = await getDraftById(slot);
      if (source == null ||
          !source.postsAsSeries ||
          matches?.call(source) == false) {
        return null;
      }
      final id = 'draft_${DateTime.now().microsecondsSinceEpoch}';
      if (await draftExists(id)) throw StateError('Draft ID already exists');
      // This is the same project, including its cuts, progress and sticker IDs.
      await saveDraft(source.copyWith(id: id, skipUpdateLastModified: true));
      final removed = await _draftsDao.deleteOwnedDraftWithClips(
        slot,
        ownerPubkey: ownerPubkey,
      );
      if (removed == null || matches?.call(source) == false) {
        throw StateError('Series autosave move failed');
      }
      return id;
    },
  );

  /// Get the autosaved draft with validation.
  ///
  /// Returns null if no autosave exists or all clips are invalid.
  Future<DivineVideoDraft?> getAutosaveDraft() async {
    return getValidatedDraftById(VideoEditorConstants.autoSaveId);
  }

  /// Hides unusable clips from a loaded draft without counting as an edit:
  /// the stored `lastModified` is kept, so reading the list can't restamp
  /// every draft with the current time (and scramble its newest-first order).
  DivineVideoDraft? _validatedDraft(DivineVideoDraft draft) {
    final validClips = _filterValidClips(draft.clips);
    if (validClips.isEmpty) {
      Log.warning(
        '📝 Draft ${draft.id} hidden because all clip files are missing',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
      return null;
    }

    if (validClips.length < draft.clips.length) {
      Log.info(
        '📝 Draft ${draft.id}: ${validClips.length} playable clips '
        '(${draft.clips.length - validClips.length} missing)',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
    }

    return _clearUnusableFinalRenderedClip(draft).copyWith(
      clips: validClips,
      // Editing a salvaged timeline requires a render of those clips.
      clearFinalRenderedClip:
          draft.postsAsSeries && !listEquals(draft.clips, validClips),
      skipUpdateLastModified: true,
    );
  }

  /// Filter clips to only those whose source media still exists.
  ///
  /// Normal video clips are kept only when their file resolves. Frames-only
  /// stop-motion clips are *sanitized* rather than dropped wholesale: unreadable
  /// stills are removed and the clip survives while at least one readable still
  /// remains (it drops out only when none do). This mirrors the per-frame
  /// salvage in `VideoEditorNotifier.restoreDraft`, so list/autosave validation
  /// can't hide a stop-motion draft before restore gets a chance to recover it.
  List<DivineVideoClip> _filterValidClips(List<DivineVideoClip> clips) {
    return [
      for (final clip in clips)
        if (clip.isStopMotion)
          ?StopMotionFrameOps.sanitizedClip(clip)
        else if (clip.hasResolvableVideoFile)
          clip,
    ];
  }

  /// Drops a cached final render that is missing or was rendered by an older
  /// renderer, so it is rendered again. Only user-facing loads call this:
  /// bookkeeping loads keep the render so its files are still reaped.
  DivineVideoDraft _clearUnusableFinalRenderedClip(DivineVideoDraft draft) {
    final finalClip = draft.finalRenderedClip;
    if (finalClip == null) return draft;

    if (draft.hasStaleFinalRender) {
      Log.info(
        '📝 Draft ${draft.id}: final rendered clip is from an older renderer, '
        'clearing reference',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
    } else if (finalClip.hasResolvableVideoFile) {
      return draft;
    } else {
      Log.info(
        '📝 Draft ${draft.id}: final rendered clip missing, clearing reference',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
    }
    return draft.copyWith(
      clearFinalRenderedClip: true,
      skipUpdateLastModified: true,
    );
  }

  // A series' publish copy is hidden while it publishes and after it failed,
  // and so is the original it was made from. Parking keeps the copy, which
  // holds the progress a retry needs, so it is then listed in place of its
  // original.
  Set<String> _pendingSeriesDraftIds(List<DraftSummaryRow> rows) => {
    for (final row in rows) ...[
      if (_isActiveSeriesCopy(row)) row.id,
      ?_originalHiddenBy(row),
    ],
  };

  bool _isSeriesCopy(DraftSummaryRow row) =>
      row.sourceDraftId != null &&
      (row.maxOutputDurationMs ?? 0) >
          VideoEditorConstants.maxDuration.inMilliseconds;

  bool _isActiveSeriesCopy(DraftSummaryRow row) =>
      _isSeriesCopy(row) &&
      (row.publishStatus == PublishStatus.publishing.name ||
          row.publishStatus == PublishStatus.failed.name);

  /// The original that the active or parked series copy [row] stands for, or
  /// null when it stands for none. The autosave slot is never one: it can
  /// already belong to a new recording.
  String? _originalHiddenBy(DraftSummaryRow row) {
    final parked =
        _isSeriesCopy(row) &&
        (row.publishStatus == PublishStatus.draft.name ||
            row.publishStatus == PublishStatus.localOnly.name) &&
        row.id.startsWith('${VideoEditorConstants.publishPrefixId}_');
    if (!parked && !_isActiveSeriesCopy(row)) return null;
    final original = row.sourceDraftId;
    return original == row.id || original == VideoEditorConstants.autoSaveId
        ? null
        : original;
  }

  /// Recheck stale Library actions without loading other editor histories.
  Future<bool> isPendingSeriesDraft(String id) async {
    final rows = await _draftsDao.getDraftSummaries(ownerPubkey: ownerPubkey);
    return _pendingSeriesDraftIds(rows).contains(id);
  }

  /// Library metadata without decoding or retaining any draft history.
  /// Clip payloads are validated one draft at a time to preserve stop-motion
  /// recovery and missing-media filtering; none escape into Library state.
  Future<List<DraftSummary>> getDraftSummaries() async {
    final rows = await _draftsDao.getDraftSummaries(ownerPubkey: ownerPubkey);
    return _summarize(rows);
  }

  /// Related rows only supply series locks in a reminder check. Only a full
  /// Library load can reclaim empty drafts.
  Future<List<DraftSummary>> _summarize(
    List<DraftSummaryRow> rows, {
    String? reminderId,
  }) async {
    final documentsPath = await getDocumentsPath();
    final pending = _pendingSeriesDraftIds(rows);
    final partParents = {
      for (final row in rows)
        if (isSeriesPartDraftId(row.id, row.sourceDraftId))
          row.id: row.sourceDraftId,
    };
    final summaries = <DraftSummary>[];
    final emptyDraftIds = <String>[];
    for (final row in rows) {
      if (reminderId != null &&
          (row.id != reminderId || !row.canAddToSeries || row.hasPostTime)) {
        continue;
      }
      if (pending.contains(row.id)) continue;
      final clipRows = await _clipsDao.getClipsByDraftId(row.id);
      if (clipRows.isEmpty) {
        emptyDraftIds.add(row.id);
        continue;
      }
      try {
        final clips = _filterValidClips([
          for (final clip in clipRows)
            DivineVideoClip.fromJson(
              json.decode(clip.data) as Map<String, dynamic>,
              documentsPath,
            ),
        ]);
        final renderPath = resolvePath(row.renderedFilePath, documentsPath);
        final hasUsableRender =
            row.finalRenderVersion ==
                DivineVideoDraft.currentFinalRenderVersion &&
            renderPath != null &&
            File(renderPath).existsSync();
        final hasUsableSeriesRender =
            hasUsableRender &&
            (row.maxOutputDurationMs ?? 0) >
                VideoEditorConstants.maxDuration.inMilliseconds;
        // Only load the full parked row when no playable source remains
        // and the last cut or series membership may still be recoverable.
        final recoverable =
            clips.isEmpty &&
            !hasUsableSeriesRender &&
            row.publishStatus == PublishStatus.draft.name &&
            (row.maxOutputDurationMs ?? 0) >
                VideoEditorConstants.maxDuration.inMilliseconds &&
            await getDraftForPost(row.id) != null;
        if (clips.isEmpty && !hasUsableSeriesRender && !recoverable) continue;
        summaries.add(
          DraftSummary(
            id: row.id,
            sourceDraftId: row.sourceDraftId,
            hasUnresolvedSeriesPart:
                partParents[seriesPartDraftId(
                  row.id,
                  row.seriesPartsPublished,
                )] ==
                row.id,
            title: row.title,
            lastModified: row.lastModified,
            publishStatus: PublishStatus.values.byName(row.publishStatus),
            clipCount: hasUsableSeriesRender || recoverable
                ? clipRows.length
                : clips.length,
            canAddToSeries: row.canAddToSeries,
            hasPostTime: row.hasPostTime,
            seriesName: row.seriesName,
            coverThumbnailPath:
                resolvePath(row.customThumbnailPath, documentsPath) ??
                (hasUsableRender
                    ? resolvePath(row.renderedThumbnailPath, documentsPath)
                    : null) ??
                clips.firstOrNull?.thumbnailPath,
          ),
        );
      } on Object catch (error, stack) {
        Log.warning(
          'Draft ${row.id} could not be summarized: $error',
          name: 'DraftStorageService',
          category: LogCategory.video,
        );
        await _crashReporter.recordError(
          error,
          stack,
          reason: 'Failed to summarize draft',
        );
      }
    }
    if (reminderId == null) await _removeEmptyDrafts(emptyDraftIds);
    return summaries;
  }

  Future<void> _removeEmptyDrafts(List<String> ids) async {
    if (ids.isEmpty) return;
    Log.warning(
      '🧹 Removing ${ids.length} corrupted draft(s) with 0 clips: $ids',
      name: 'DraftStorageService',
      category: LogCategory.video,
    );
    for (final id in ids) {
      await _draftsDao.deleteDraft(id);
    }
  }

  /// Get all drafts from storage
  Future<List<DivineVideoDraft>> getAllDrafts() async {
    try {
      final rows = await _draftsDao.getAllDrafts(ownerPubkey: ownerPubkey);
      final documentsPath = await getDocumentsPath();
      final drafts = <DivineVideoDraft>[];
      final corruptedDraftIds = <String>[];

      for (final row in rows) {
        final clipRows = await _clipsDao.getClipsByDraftId(row.id);

        if (clipRows.isEmpty) {
          corruptedDraftIds.add(row.id);
          continue;
        }

        final draft = _tryParseDraftRow(
          row: row,
          clipRows: clipRows,
          documentsPath: documentsPath,
        );
        final validatedDraft = draft == null ? null : _validatedDraft(draft);
        if (validatedDraft != null) {
          drafts.add(validatedDraft);
        }
      }

      await _removeEmptyDrafts(corruptedDraftIds);

      return drafts;
    } catch (e, stackTrace) {
      Log.error(
        'Failed to load drafts: $e',
        name: 'DraftStorageService',
        category: LogCategory.video,
      );
      await _crashReporter.recordError(
        e,
        stackTrace,
        reason: 'Failed to load drafts from database',
      );
      rethrow;
    }
  }

  /// Removes this account's recovery draft or an ownerless legacy draft.
  /// Returns whether the row was removed. The shared autosave ID can already
  /// refer to another account's draft by the time this operation runs.
  Future<bool> deleteAutosavedDraft() async {
    // Keep the draft if its media directory cannot be resolved.
    final documentsPath = await getDocumentsPath();
    final deleted = await _draftsDao.deleteOwnedDraftWithClips(
      VideoEditorConstants.autoSaveId,
      ownerPubkey: ownerPubkey,
    );
    if (deleted == null) return false;

    final draft = _tryParseDraftRow(
      row: deleted.row,
      clipRows: deleted.clips,
      documentsPath: documentsPath,
    );
    if (draft == null) {
      await _cleanUnreadableDraftFiles(
        deleted.row,
        deleted.clips,
        documentsPath,
      );
    } else {
      await _cleanDeletedDraftFiles(draft, documentsPath);
    }
    return true;
  }

  /// Deletes the draft the Library lists as [id], with the rows it stands
  /// for: the original a parked series hides, and the episodes cut from it.
  ///
  /// The original does not count the episodes its copy posted. Left behind, it
  /// would be listed again and post them a second time.
  Future<void> deleteListedDraft(String id) async {
    final rows = await _draftsDao.getDraftSummaries(ownerPubkey: ownerPubkey);
    final originals = [
      for (final row in rows)
        if (row.id == id) ?_originalHiddenBy(row),
    ];
    final episodes = [
      for (final row in rows)
        if (row.sourceDraftId == id && isSeriesPartDraftId(row.id, id)) row.id,
    ];
    // The original goes first, so a delete cut short never leaves it behind
    // without the copy that hides it.
    for (final rowId in [...originals, id, ...episodes]) {
      await deleteDraft(rowId);
    }
  }

  /// Delete a draft by ID and remove associated video/thumbnail files
  Future<void> deleteDraft(String id) async {
    // Fetch draft before deleting so we can clean up files. Read across
    // accounts to stay consistent with DraftsDao.deleteDraft, which deletes by
    // primary key — an owner-scoped read would turn every deletion issued by a
    // service whose ownerPubkey no longer matches the row into a silent no-op.
    final draft = await _loadDraftAcrossAccounts(id);
    if (draft == null) {
      await _deleteUnreadableDraft(id);
      return;
    }
    final documentsPath = await getDocumentsPath();

    Log.debug(
      '🗑️ Deleting draft: $id',
      name: 'DraftStorageService',
      category: LogCategory.video,
    );

    // Delete the draft and its clip rows first, then delete files — so the
    // reference scan in FileCleanupService no longer sees this draft's clips
    // and can reclaim their media (DraftsDao.deleteDraft removes both rows).
    await _draftsDao.deleteDraft(id);
    await _cleanDeletedDraftFiles(draft, documentsPath);
  }

  Future<void> _cleanDeletedDraftFiles(
    DivineVideoDraft draft,
    String documentsPath,
  ) async {
    // Ghost frames live only in the clip `data` blob, so — like draft-local
    // audio — the indexed-column check can't tell that a surviving draft (e.g.
    // a duplicate sharing this draft's clips) still references them. This
    // draft's own rows are already gone, so every clip the scan sees is a
    // legitimate survivor whose ghost frame must stay alive.
    final referencedGhostFrames = await _referencedGhostFrameFilenames();

    // Delete clip files only if not referenced by clip library
    await FileCleanupService.deleteRecordingClipsFiles(
      draft.clips,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      referencedGhostFrameFilenames: referencedGhostFrames,
    );

    // Delete final rendered clip if present
    if (draft.finalRenderedClip case final render?) {
      await FileCleanupService.deleteRecordingClipFiles(
        // The draft stores the proof of its render.
        render.copyWith(proofManifestJson: draft.proofManifestJson),
        draftsDao: _draftsDao,
        clipsDao: _clipsDao,
        referencedGhostFrameFilenames: referencedGhostFrames,
      );
    }

    // Delete the user-selected cover, which lives outside the clips.
    await FileCleanupService.deleteFileIfUnreferenced(
      draft.customThumbnailPath,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );

    await FileCleanupService.deleteFilesIfUnreferenced(
      _layerOwnedFilePaths(draft.editorStateHistory, documentsPath).toList(),
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      proofsByFileName: FileCleanupService.proofsByFileNameOf(
        DetachedClipLayerData.clipsInHistory(
          draft.editorStateHistory,
          documentsPath,
        ),
      ),
    );

    // Delete draft-local audio (imported audio + voice-over recordings) held
    // in the editor metadata, keeping any file a surviving draft still
    // references (e.g. a draft shared with its publish copy).
    final audioPaths = draft.localAudioFilePaths;
    if (audioPaths.isNotEmpty) {
      await FileCleanupService.deleteDraftAudioFiles(
        audioPaths,
        draftsDao: _draftsDao,
        clipsDao: _clipsDao,
        referencedAudioFilenames: await _referencedLocalAudioFilenames(),
      );
    }
  }

  /// Deletes an unreadable draft using independently recoverable media metadata.
  Future<void> _deleteUnreadableDraft(String id) async {
    final row = await _draftsDao.getDraftById(id);
    if (row == null) return;
    final documentsPath = await getDocumentsPath();
    final clipRows = await _clipsDao.getClipsByDraftId(id);
    await _draftsDao.deleteDraft(id);
    await _cleanUnreadableDraftFiles(row, clipRows, documentsPath);
  }

  Future<void> _cleanUnreadableDraftFiles(
    DraftRow row,
    List<ClipRow> clipRows,
    String documentsPath,
  ) async {
    final clips = <DivineVideoClip>[];
    final indexedPaths = <String?>[
      resolvePath(row.renderedFilePath, documentsPath),
      resolvePath(row.renderedThumbnailPath, documentsPath),
      resolvePath(row.customThumbnailPath, documentsPath),
      for (final clip in clipRows) ...[
        resolvePath(clip.filePath, documentsPath),
        resolvePath(clip.thumbnailPath, documentsPath),
      ],
    ];
    for (final clip in clipRows) {
      try {
        clips.add(
          DivineVideoClip.fromJson(
            json.decode(clip.data) as Map<String, dynamic>,
            documentsPath,
          ),
        );
      } catch (error) {
        Log.warning(
          'Skipping unreadable clip metadata during draft deletion: $error',
          name: 'DraftStorageService',
          category: LogCategory.video,
        );
      }
    }

    // Unreadable editor metadata cannot safely identify extra owned assets.
    // Retain those for the existing orphan-file cleanup rather than guess.
    await FileCleanupService.deleteRecordingClipsFiles(
      clips,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      referencedGhostFrameFilenames: await _referencedGhostFrameFilenames(),
    );
    await FileCleanupService.deleteFilesIfUnreferenced(
      indexedPaths,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );
  }

  /// Basenames of draft-local audio files referenced by any surviving draft or
  /// saved sound, across all accounts.
  ///
  /// The same local audio file can be shared by a draft and its publish copy —
  /// `copyWith` carries [DivineVideoDraft.editorStateHistory] and
  /// [DivineVideoDraft.selectedSound] — so this guard keeps shared audio until
  /// the last referencing draft is deleted.
  ///
  /// My Sounds is scanned too. Imported audio lives in library storage, but a
  /// draft can still reference the same file as a saved sound, so deleting the
  /// draft must not reclaim it. Unlike a stale path, a deleted file cannot be
  /// healed on load (#7977).
  ///
  /// Callers run this *after* deleting the draft they are cleaning up, so
  /// every row it sees is a survivor and there is nothing to exclude.
  ///
  /// The sweep's completeness flag is deliberately ignored here: an unreadable
  /// store only ever costs this caller references it would have *kept*, so the
  /// worst case is the pre-#7977 behaviour for one file. Saved-sound removal
  /// deletes on the same set and must not ignore it.
  Future<Set<String>> _referencedLocalAudioFilenames() async =>
      (await _localAudioCleanup.referencedAudioFilenames()).filenames;

  /// Basenames of clip ghost-frame files referenced by any surviving clip,
  /// across all accounts — library clips, whose `draftId` is NULL, included.
  ///
  /// A clip's ghost frame is persisted only inside the clip `data` blob (no
  /// indexed column), so a draft that shares clips with another draft — a
  /// duplicate, or a publish copy — cannot be protected by the indexed-column
  /// check when the sibling is deleted. This scans every remaining clip's blob
  /// and collects the shared ghost basenames so deletion keeps them alive until
  /// the last referencing clip is gone. Never throws: a corrupt blob is logged
  /// and skipped.
  ///
  /// Trashed clips are included: a soft-deleted clip can still be restored, so
  /// a ghost frame it shares with the draft being deleted must survive. This
  /// mirrors [ClipsDao.isFileReferenced], which already protects the indexed
  /// video/thumbnail files of trashed clips.
  ///
  /// Uses [ClipsDao.getClipsWithGhostFrames] rather than reading the whole clip
  /// table: this scan runs on every draft deletion, and decoding every blob in
  /// the database made it grow with the size of the clip library (#6548).
  ///
  /// Callers run this *after* deleting the draft they are cleaning up, so
  /// every clip it sees is a survivor and there is nothing to exclude.
  Future<Set<String>> _referencedGhostFrameFilenames() async {
    final clipRows = await _clipsDao.getClipsWithGhostFrames();
    final filenames = <String>{};

    for (final row in clipRows) {
      try {
        final data = json.decode(row.data) as Map<String, dynamic>;
        final ghostFramePath = data['ghostFramePath'] as String?;
        if (ghostFramePath != null && ghostFramePath.isNotEmpty) {
          filenames.add(p.basename(ghostFramePath));
        }
      } catch (e) {
        Log.error(
          '🧹 Skipping clip ${row.id} during ghost-frame reference scan: $e',
          name: 'DraftStorageService',
          category: LogCategory.video,
        );
      }
    }

    return filenames;
  }

  /// Clear all drafts from storage and delete associated files
  Future<void> clearAllDrafts() async {
    Log.info(
      '🧹 Clearing all drafts',
      name: 'DraftStorageService',
      category: LogCategory.video,
    );
    final drafts = await getAllDrafts();
    final allClips = drafts.expand((draft) => draft.clips).toList();
    final allFinalRenderedClips = drafts
        .map((draft) => draft.finalRenderedClip)
        .whereType<DivineVideoClip>()
        .toList();
    final allCustomThumbnailPaths = drafts
        .map((draft) => draft.customThumbnailPath)
        .toList();
    final allAudioPaths = drafts
        .expand((draft) => draft.localAudioFilePaths)
        .toSet();

    // Clear drafts and their clip rows first, then delete files — so the
    // reference scan can reclaim the media (DraftsDao.clearAll removes both;
    // library clips with a NULL draftId are preserved).
    await _draftsDao.clearAll();

    // Every draft and its clips are gone; the clips that survive are library
    // clips (active or trashed). Ghost frames live only in the clip `data`
    // blob, so protect any a surviving library clip still references.
    final referencedGhostFrames = await _referencedGhostFrameFilenames();

    // Delete clip files only if not referenced by clip library
    await FileCleanupService.deleteRecordingClipsFiles(
      allClips,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      referencedGhostFrameFilenames: referencedGhostFrames,
    );
    await FileCleanupService.deleteRecordingClipsFiles(
      allFinalRenderedClips,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      referencedGhostFrameFilenames: referencedGhostFrames,
    );
    await FileCleanupService.deleteFilesIfUnreferenced(
      allCustomThumbnailPaths,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );
    // No draft survives a clear-all, but My Sounds does — and a saved sound
    // can point at a file the cleared drafts owned (#7977).
    await FileCleanupService.deleteDraftAudioFiles(
      allAudioPaths,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      referencedAudioFilenames: _localAudioCleanup
          .savedSoundReferences()
          .filenames,
    );
  }
}

/// The files a draft row owned when one writer last saved it.
///
/// Before overwriting a row, [DraftStorageService.saveDraft] needs the files
/// the stored version owns, to find the ones the new version stops using.
/// Reading them back means decoding the row's whole editor history, which
/// grows with every edit, and the editor saves after each edit. A writer that
/// passes the same memo to each save of a draft skips that read: the memo
/// holds what its previous save wrote.
///
/// Only a writer that owns the row should keep one, and it calls [forget]
/// when something else writes or deletes the row. A change it misses can
/// leave a file out of the orphan candidates or offer one that is still in
/// use; candidates are reference-checked before anything is deleted, so the
/// worst case is a file kept that could have gone.
class DraftOwnedFilesMemo {
  String? _draftId;
  Set<String>? _ownedFilePaths;

  Set<String>? _ownedFilePathsOf(String draftId) =>
      draftId == _draftId ? _ownedFilePaths : null;

  void _remember(String draftId, Set<String> ownedFilePaths) {
    _draftId = draftId;
    _ownedFilePaths = ownedFilePaths;
  }

  /// Drops the remembered row, so the next save reads the stored one again.
  void forget() {
    _draftId = null;
    _ownedFilePaths = null;
  }
}
