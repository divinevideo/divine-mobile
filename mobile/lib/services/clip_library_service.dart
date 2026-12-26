// ABOUTME: Service for persisting video clips to the clip library
// ABOUTME: Saves, trashes and organizes library clips in Drift

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:models/models.dart' show NativeProofData, VideoEvent;
import 'package:openvine/constants/clip_library_constants.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/clip_category.dart';
import 'package:openvine/models/clip_gallery_backup.dart';
import 'package:openvine/models/clip_trash_usage.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/file_cleanup_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// Reads and writes the clip library, with listings scoped to one account.
///
/// Clips live in the `clips` table, which also holds the clips of drafts, so
/// a clip can have a library row and an autosave-draft copy. Trashing,
/// restoring, hard-deleting, filing and archiving a clip write both. Trash,
/// category and archive state are columns on those rows. The whole feature
/// is described in `mobile/docs/CLIP_LIBRARY.md`.
class ClipLibraryService {
  ClipLibraryService({
    required ClipsDao clipsDao,
    required DraftsDao draftsDao,
    required ClipCategoriesDao clipCategoriesDao,
    this.ownerPubkey,
  }) : _clipsDao = clipsDao,
       _draftsDao = draftsDao,
       _clipCategoriesDao = clipCategoriesDao;

  /// How long a soft-deleted clip stays in the trash bin before the
  /// startup purge sweep permanently removes it. Aliases
  /// [ClipLibraryConstants.trashRetention], which the trash UI reads too so
  /// the user-facing "Auto-deletes in N days" copy stays in sync with the
  /// actual cutoff.
  static const Duration trashRetention = ClipLibraryConstants.trashRetention;

  final ClipsDao _clipsDao;
  final DraftsDao _draftsDao;
  final ClipCategoriesDao _clipCategoriesDao;

  /// Hex pubkey of the current account. When set, new clips are tagged
  /// with this owner and queries filter by it (plus legacy NULL rows).
  final String? ownerPubkey;

  static const String _storageKey = 'clip_library';

  static const _uuid = Uuid();

  /// Migrate clips from SharedPreferences to Drift database.
  ///
  /// TODO(hm21): Remove migration in the future.
  /// That migration was created at 03.03.2026.
  Future<void> migrateOldClips() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey);
    if (jsonString == null || jsonString.isEmpty) return;

    final documentsPath = await getDocumentsPath();
    final jsonList = json.decode(jsonString) as List<dynamic>;

    final failedClips = <dynamic>[];
    var successCount = 0;

    for (final rawJson in jsonList) {
      try {
        final clipMap = rawJson as Map<String, dynamic>;
        final clip = DivineVideoClip.fromJson(clipMap, documentsPath);

        await _clipsDao.upsertClip(
          id: clip.id,
          orderIndex: 0,
          durationMs: clip.duration.inMilliseconds,
          recordedAt: clip.recordedAt,
          data: json.encode(clip.toJson()),
          filePath: clip.video?.file?.path != null
              ? p.basename(clip.video!.file!.path)
              : null,
          thumbnailPath: clip.thumbnailPath != null
              ? p.basename(clip.thumbnailPath!)
              : null,
        );
        successCount++;
      } catch (e) {
        Log.error(
          'Failed to migrate clip: $e',
          name: 'ClipLibraryService',
          category: LogCategory.video,
        );
        failedClips.add(rawJson);
      }
    }

    if (failedClips.isEmpty) {
      // All clips migrated successfully - remove the legacy key
      await prefs.remove(_storageKey);
      Log.info(
        '📂 Migrated $successCount clips from SharedPreferences to Drift',
        name: 'ClipLibraryService',
      );
    } else {
      // Keep only failed clips for retry on next app launch
      await prefs.setString(_storageKey, json.encode(failedClips));
      Log.warning(
        '⚠️ Migrated $successCount clips, ${failedClips.length} failed and '
        'will be retried on next launch',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
    }
  }

  /// Save a clip to the library. Updates existing clip if ID matches.
  ///
  /// A recording hash the entry holds for a file [clip] still plays is kept
  /// when [clip] carries none (see [rememberRecordingHash]), and so are a
  /// proof naming a C2PA manifest when [clip]'s names none (see
  /// [recordLateProof]) and the entry's gallery backup state (see
  /// [setGalleryBackup]).
  Future<void> saveClip(DivineVideoClip clip) =>
      _saveClip(clip, keepExisting: false);

  /// Gives this recording a Library row if all earlier saves failed. An
  /// existing recording can already carry newer metadata or keyed footage.
  Future<void> retainClip(DivineVideoClip clip) =>
      _saveClip(clip, keepExisting: true);

  Future<void> _saveClip(
    DivineVideoClip clip, {
    required bool keepExisting,
  }) async {
    Log.debug(
      '💾 Saving clip to library: ${clip.id}',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );

    // One transaction from read to write: the capture proof can note the
    // recording hash (see [rememberRecordingHash]) while a copy read before
    // it is being saved, and the save must not land on top of it.
    await _clipsDao.transaction(() async {
      final existingLibraryRow = await _clipsDao.getClipById(clip.id);
      if (keepExisting && existingLibraryRow != null) {
        if (existingLibraryRow.ownerPubkey != ownerPubkey) {
          throw StateError('Existing recording belongs to another account');
        }
        return;
      }
      final existingAutosaveRow = existingLibraryRow == null
          ? await _clipsDao.getClipById(_autosaveDraftRowId(clip.id))
          : null;
      final stored = await _storedClip(existingLibraryRow);
      final keptProof = await _lateProofKeptFor(
        clip,
        existingLibraryRow ?? existingAutosaveRow,
      );
      final saved = clip.copyWith(
        recordingSha256: _recordingHashKeptFor(clip, stored),
        proofManifestJson: keptProof,
        // The entry owns this state. A copy read before a backup step landed
        // would otherwise put an older step back, and a recording would be
        // copied to the gallery twice.
        galleryBackup: stored?.galleryBackup,
      );

      await _clipsDao.upsertClip(
        id: clip.id,
        orderIndex: 0,
        durationMs: clip.duration.inMilliseconds,
        recordedAt: clip.recordedAt,
        data: json.encode(saved.toJson()),
        filePath: clip.video?.file?.path != null
            ? p.basename(clip.video!.file!.path)
            : null,
        thumbnailPath: clip.thumbnailPath != null
            ? p.basename(clip.thumbnailPath!)
            : null,
        ownerPubkey: ownerPubkey,
      );

      if (existingLibraryRow == null && existingAutosaveRow != null) {
        if (existingAutosaveRow.categoryId != null) {
          await _clipsDao.setClipCategory(
            id: clip.id,
            categoryId: existingAutosaveRow.categoryId,
          );
        }
        if (existingAutosaveRow.archivedAt != null) {
          await _clipsDao.setClipArchived(
            id: clip.id,
            archivedAt: existingAutosaveRow.archivedAt,
          );
        }
      }
    });
  }

  /// Get all clips from the library, sorted by creation date (newest first).
  ///
  /// A single corrupt row (e.g. a clip persisted without a file path) is
  /// skipped and logged rather than discarding the entire library — one bad
  /// row must never hide every other clip.
  ///
  /// Throws when the library itself cannot be read, such as a database
  /// error, so a failed read is never mistaken for an empty library.
  Future<List<DivineVideoClip>> getAllClips() async {
    // Include the autosave draft so a just-recorded clip (which the editor
    // immediately holds in its autosave draft) stays visible in the library.
    // Clips saved into a named project keep their own draftId and stay hidden.
    final rows = await _clipsDao.getLibraryClips(
      ownerPubkey: ownerPubkey,
      includeAutosaveDraftId: VideoEditorConstants.autoSaveId,
    );
    // Trashing a clip trashes its autosave-draft copy too (see [softDelete]),
    // but the editor's next autosave writes that copy again, untrashed. The
    // library row decides, or the trashed clip would be listed again.
    final trashedClipIds = {
      for (final row in await _clipsDao.getTrashedLibraryClips(
        ownerPubkey: ownerPubkey,
      ))
        row.id,
    };

    final documentsPath = await getDocumentsPath();

    // The clips table keys draft clips by `<draftId>:<clipId>` (composite row
    // id) but library clips by the plain clip id, so several rows can parse
    // to the same `clip.id`: the library row, an autosave-draft row, and an
    // autosave copy the recorder's delete detached from its draft (see
    // [softDelete]) that a restore from the trash brought back. Keep one per
    // clip id, preferring the library row: it is the row [saveClip] writes,
    // so a clip shows exactly once and with the assets recovered for it.
    final byClipId = <String, ({int rank, DivineVideoClip clip})>{};
    for (final row in rows) {
      final clip = _tryParseClipRow(row, documentsPath, label: 'clip');
      if (clip == null) continue;
      // A placeholder is the colour or still holding the slot a detached
      // clip left behind. It is part of the composition, so the autosave
      // draft has to carry it — but it is a backdrop the editor generated,
      // not footage the user shot, and it has no meaning outside the
      // composition it stands in. Listing it would put a flat colour in the
      // library next to real recordings. A freeze frame is the same kind of
      // generated still, held between two halves of a clip.
      if (clip.isPlaceholder || clip.isFreezeFrame) continue;
      final isLibraryRow = row.id == clip.id;
      if (!isLibraryRow && trashedClipIds.contains(clip.id)) continue;
      final rank = isLibraryRow ? 0 : (row.draftId == null ? 1 : 2);
      final existing = byClipId[clip.id];
      if (existing == null || rank < existing.rank) {
        byClipId[clip.id] = (rank: rank, clip: clip);
      }
    }

    return byClipId.values.map((e) => e.clip).toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  /// The newest clip outside the trash imported from [video] whose video file
  /// is still on disk, or null when the library holds none.
  ///
  /// An import is matched by its first credit naming [video]'s event id or
  /// its addressable coordinate, so an import of an earlier edit of the same
  /// post counts too.
  ///
  /// Only the import itself qualifies: a library row holding the footage
  /// whole. Clips the editor rendered from an import carry its credit as well
  /// but are not the import (see [DivineVideoClip.isImportedClip]), and the
  /// halves of a split keep its flag and credit while holding part of it. Those
  /// live in the autosave and other drafts, so draft rows are not read; a
  /// trimmed copy that reached the library is skipped too, and so is an import
  /// whose file is gone, since the editor would open it on missing footage.
  Future<DivineVideoClip?> findImportedClipOf(VideoEvent video) async {
    final addressableId = video.addressableId;
    final rows = await _clipsDao.getLibraryClips(ownerPubkey: ownerPubkey);
    final documentsPath = await getDocumentsPath();
    final matches = <DivineVideoClip>[];
    for (final row in rows) {
      final clip = _tryParseClipRow(row, documentsPath, label: 'clip');
      // A copy the recorder's delete detached from a draft has no draft id
      // but keeps its composite row id; only [saveClip] writes the plain id.
      if (clip == null || row.id != clip.id) continue;
      if (!clip.isImportedClip || !_holdsWholeFootage(clip)) continue;
      final isOfVideo =
          clip.sourceEventId == video.id ||
          (addressableId != null && clip.sourceAddressableId == addressableId);
      if (isOfVideo && !await _isMissingVideoFile(clip)) matches.add(clip);
    }
    if (matches.isEmpty) return null;
    return matches.reduce(
      (newest, clip) =>
          clip.recordedAt.isAfter(newest.recordedAt) ? clip : newest,
    );
  }

  /// Whether [clip] has no video file on disk to play.
  static Future<bool> _isMissingVideoFile(DivineVideoClip clip) async {
    final video = clip.video;
    return video == null || _isMissingFile(await video.safeFilePath());
  }

  /// Whether [clip] plays its file from the start to the end, as an import
  /// does until the editor trims or splits it.
  static bool _holdsWholeFootage(DivineVideoClip clip) =>
      clip.trimStart == Duration.zero &&
      clip.trimEnd == Duration.zero &&
      clip.minTrimStart == Duration.zero;

  /// Deserialize a single clip [row], returning `null` (and logging) when the
  /// row is corrupt so one bad clip can't abort the whole list load.
  ///
  /// The organization columns (`category_id`, `archived_at`) and the trash
  /// column (`deleted_at`) live on the row rather than inside the JSON blob,
  /// so they are copied onto the parsed clip here — the column stays the
  /// single source of truth.
  DivineVideoClip? _tryParseClipRow(
    ClipRow row,
    String documentsPath, {
    required String label,
  }) {
    try {
      final clipJson = json.decode(row.data) as Map<String, dynamic>;
      return DivineVideoClip.fromJson(
        clipJson,
        documentsPath,
      ).copyWith(
        categoryId: row.categoryId,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
      );
    } catch (e) {
      Log.error(
        '❌ Skipping corrupt $label ${row.id}: $e',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Get a single clip by ID.
  ///
  /// A clip in the trash is returned too, with its [DivineVideoClip.deletedAt]
  /// set. Returns `null` when the row is missing or corrupt, matching the
  /// list loaders' skip-and-log behaviour so a single bad row can't throw
  /// out of a lookup. Callers already treat `null` as "no clip".
  Future<DivineVideoClip?> getClipById(String id) async {
    final row = await _clipsDao.getClipById(id);
    if (row == null) return null;

    final documentsPath = await getDocumentsPath();
    return _tryParseClipRow(row, documentsPath, label: 'clip');
  }

  /// Whether the clip [id] is stored for an account other than this
  /// library's owner.
  ///
  /// Clips share one table across the accounts on a device, keyed by id
  /// alone, so a clip [getClipById] finds may belong to another account.
  /// A clip with no owner predates per-account libraries and is shared.
  Future<bool> belongsToAnotherAccount(String id) async {
    final owner = ownerPubkey;
    if (owner == null) return false;
    final rowOwner = (await _clipsDao.getClipById(id))?.ownerPubkey;
    return rowOwner != null && rowOwner != owner;
  }

  /// Notes [sha256] as the hash the camera wrote the recording [fileName]
  /// with on the library entry of the clip [clipId], so the recording can
  /// still be signed later (see `DivineVideoClip.recordingSha256`).
  ///
  /// The capture proof comes back after the recorder saved the take, so the
  /// entry is written then. Only an entry that still plays [fileName], or
  /// keeps it as the footage under its chroma key, is touched; a clip deleted
  /// since is not brought back, and a trashed one keeps the hash for a
  /// restore.
  ///
  /// Returns whether the entry was updated. Never throws.
  Future<bool> rememberRecordingHash({
    required String clipId,
    required String fileName,
    required String sha256,
  }) async {
    try {
      final documentsPath = await getDocumentsPath();
      return await _clipsDao.rewriteClipData(
        id: clipId,
        rewrite: (data) {
          final clip = DivineVideoClip.fromJson(
            json.decode(data) as Map<String, dynamic>,
            documentsPath,
          );
          if (clip.recordingSha256 == sha256 ||
              !_recordingFileNames(clip).contains(fileName)) {
            return null;
          }
          return json.encode(clip.copyWith(recordingSha256: sha256).toJson());
        },
      );
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to note the recording hash on library clip $clipId',
        name: 'ClipLibraryService',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Writes [proof] onto every entry whose video is the file [fileName], once
  /// that file was signed after the fact, for example back online (see
  /// `NativeProofModeService.signOwnRecordings`).
  ///
  /// Signing rewrote the file, so the proof the entries kept describes bytes
  /// that are gone and names no C2PA manifest. The gallery import recognises a
  /// clip it already holds by the manifest its proof names, so a copy saved
  /// to the gallery would otherwise come back as a second clip. Library,
  /// draft and trashed entries are all updated; an entry that moved on to
  /// another file since is left alone.
  ///
  /// Returns how many entries were updated. Never throws.
  Future<int> recordLateProof({
    required String fileName,
    required NativeProofData proof,
  }) async {
    try {
      final proofJson = json.encode(proof);
      final documentsPath = await getDocumentsPath();
      var updated = 0;
      for (final id in await _clipsDao.getClipIdsByFileName(
        fileName,
        ownerPubkey: ownerPubkey,
      )) {
        final rewritten = await _clipsDao.rewriteClipData(
          id: id,
          rewrite: (data) {
            final DivineVideoClip clip;
            try {
              clip = DivineVideoClip.fromJson(
                json.decode(data) as Map<String, dynamic>,
                documentsPath,
              );
            } catch (_) {
              // A corrupt entry is left as it is; the others still update.
              return null;
            }
            final path = clip.video?.file?.path;
            if (path == null ||
                p.basename(path) != fileName ||
                clip.proofManifestJson == proofJson) {
              return null;
            }
            return json.encode(
              clip.copyWith(proofManifestJson: proofJson).toJson(),
            );
          },
        );
        if (rewritten) updated++;
      }
      return updated;
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to record the late proof of $fileName on library clips',
        name: 'ClipLibraryService',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return 0;
    }
  }

  /// The hashes the camera wrote this account's own recordings with, by file
  /// name, from every clip that names one: library, draft and trashed clips
  /// alike, and the sources of clips edited from them.
  ///
  /// Lets a recording whose capture signing failed be signed later even when
  /// the clip at hand lost its copy of the hash, such as a library video used
  /// as a chroma-key backdrop. A name may map to a hash its file no longer
  /// has; signing checks the file against the hash before trusting it.
  Future<Map<String, Set<String>>> recordingHashesByFileName() async {
    final rows = await _clipsDao.getClipDataWithRecordingHashes(
      ownerPubkey: ownerPubkey,
    );
    final documentsPath = await getDocumentsPath();
    final hashes = <String, Set<String>>{};
    void add(String path, String hash) =>
        (hashes[p.basename(path)] ??= {}).add(hash);
    for (final data in rows) {
      final DivineVideoClip clip;
      try {
        clip = DivineVideoClip.fromJson(
          json.decode(data) as Map<String, dynamic>,
          documentsPath,
        );
      } catch (_) {
        // A corrupt row names no recording; the others still count.
        continue;
      }
      if (clip.recordingSha256 case final hash?) {
        for (final name in _recordingFileNames(clip)) {
          add(name, hash);
        }
      }
      for (final source in [...?clip.derivedFrom]) {
        if (source.recordingSha256 case final hash?) add(source.path, hash);
      }
    }
    return hashes;
  }

  /// The clip [row] stores, or `null` when there is no row or it is corrupt.
  Future<DivineVideoClip?> _storedClip(ClipRow? row) async {
    if (row == null) return null;
    try {
      return DivineVideoClip.fromJson(
        json.decode(row.data) as Map<String, dynamic>,
        await getDocumentsPath(),
      );
    } catch (_) {
      // A corrupt row has nothing to keep; the save replaces it.
      return null;
    }
  }

  /// The recording hash [stored] holds for a file [clip] still plays, when
  /// [clip] carries none itself.
  ///
  /// [clip] can be a copy read before [rememberRecordingHash] noted the hash,
  /// such as one asset recovery or a chroma-key bake saves back. Saving it as
  /// it is would drop the hash again.
  String? _recordingHashKeptFor(
    DivineVideoClip clip,
    DivineVideoClip? stored,
  ) {
    if (stored == null || clip.recordingSha256 != null) return null;
    final hash = stored.recordingSha256;
    if (hash == null) return null;
    final files = _recordingFileNames(stored);
    return _recordingFileNames(clip).any(files.contains) ? hash : null;
  }

  /// Sets the gallery backup state of the library entry [clipId] to
  /// [backup], or clears it when [backup] is `null` (#10067).
  ///
  /// A clip deleted since is not brought back, and a trashed one keeps the
  /// state, so a restore picks the backup up again.
  ///
  /// Returns whether the entry was updated. Never throws.
  Future<bool> setGalleryBackup({
    required String clipId,
    required ClipGalleryBackup? backup,
  }) async {
    try {
      final documentsPath = await getDocumentsPath();
      return await _clipsDao.rewriteClipData(
        id: clipId,
        rewrite: (data) {
          final clip = DivineVideoClip.fromJson(
            json.decode(data) as Map<String, dynamic>,
            documentsPath,
          );
          if (clip.galleryBackup == backup) return null;
          final updated = backup == null
              ? clip.copyWith(clearGalleryBackup: true)
              : clip.copyWith(galleryBackup: backup);
          return json.encode(updated.toJson());
        },
      );
    } catch (e, stackTrace) {
      Log.error(
        '❌ Failed to note the gallery backup of library clip $clipId',
        name: 'ClipLibraryService',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// The proof [row] holds for the file [clip] still plays when it names a
  /// C2PA manifest and [clip]'s proof names none.
  ///
  /// [clip] can be a copy read before [recordLateProof] wrote the proof of
  /// its file signed after the fact, such as one asset recovery saves back.
  /// Saving it as it is would bring back the unsigned proof, and with it the
  /// duplicate gallery import that proof exists to prevent.
  Future<String?> _lateProofKeptFor(DivineVideoClip clip, ClipRow? row) async {
    if (row == null || _proofManifestId(clip.proofManifestJson) != null) {
      return null;
    }
    final DivineVideoClip stored;
    try {
      stored = DivineVideoClip.fromJson(
        json.decode(row.data) as Map<String, dynamic>,
        await getDocumentsPath(),
      );
    } catch (_) {
      // A corrupt row has no proof to keep; the save replaces it.
      return null;
    }
    final storedPath = stored.video?.file?.path;
    final path = clip.video?.file?.path;
    if (storedPath == null ||
        path == null ||
        p.basename(storedPath) != p.basename(path)) {
      return null;
    }
    final storedProof = stored.proofManifestJson;
    return _proofManifestId(storedProof) == null ? null : storedProof;
  }

  /// The C2PA manifest [proofJson] names, read the way the gallery import
  /// matches it, if it parses and names one.
  static String? _proofManifestId(String? proofJson) {
    if (proofJson == null) return null;
    try {
      final decoded = json.decode(proofJson);
      if (decoded is! Map<String, dynamic>) return null;
      final manifestId = decoded['c2paManifestId'];
      return manifestId is String ? manifestId : null;
    } on FormatException {
      return null;
    }
  }

  /// The files [clip]'s recording hash can describe: its video, or the raw
  /// take under its chroma key once that key is baked in.
  static Set<String> _recordingFileNames(DivineVideoClip clip) => {
    if (clip.video?.file?.path case final path?) p.basename(path),
    if (clip.chromaKeySourcePath case final path?) p.basename(path),
  };

  /// Move a clip to the trash. The clip is hidden from active queries
  /// but its files remain on disk until [purgeExpiredTrash] sweeps them
  /// (default 30-day retention) or [hardDelete] is called explicitly.
  ///
  /// When [clearDraftId] is true the clip's `draft_id` is also nulled,
  /// decoupling it from any session it was recorded into so a restored
  /// clip lands in the library rather than a stale draft. The recorder
  /// path uses `clearDraftId: true`; the library tab leaves it false
  /// since those clips already have no draft.
  ///
  /// Returns true if the clip was found and trashed.
  Future<bool> softDelete(String id, {bool clearDraftId = false}) async {
    final now = DateTime.now();
    final deletedLibraryRow = await _clipsDao.softDeleteClip(
      id: id,
      deletedAt: now,
      clearDraftId: clearDraftId,
    );
    // A set that has been through the editor also has an autosave-draft copy
    // (row id `<autoSaveId>:<clipId>`) which the library surfaces via
    // getLibraryClips(includeAutosaveDraftId:). Trash that row too, or the clip
    // reappears from it the moment the library reloads after deletion.
    final deletedAutosaveRow = await _clipsDao.softDeleteClip(
      id: _autosaveDraftRowId(id),
      deletedAt: now,
      clearDraftId: clearDraftId,
    );
    final ok = deletedLibraryRow || deletedAutosaveRow;
    if (ok) {
      Log.debug(
        '🗑️ Soft-deleted clip: $id',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
    }
    return ok;
  }

  /// Row id of the autosave-draft copy of the clip [clipId], mirroring the
  /// `<draftId>:<clipId>` scheme [DraftsDao.saveDraftWithClips] writes.
  String _autosaveDraftRowId(String clipId) =>
      '${VideoEditorConstants.autoSaveId}:$clipId';

  /// Restore a trashed clip. The clip becomes visible to active queries
  /// again with its previous `draft_id` (library if `draft_id` is NULL).
  ///
  /// Returns true if a trashed clip with [id] was restored.
  Future<bool> restore(String id) async {
    final restoredLibraryRow = await _clipsDao.restoreClip(id);
    // Mirror softDelete: restore the autosave-draft copy too, so an undo brings
    // the set back exactly as it was.
    final restoredAutosaveRow = await _clipsDao.restoreClip(
      _autosaveDraftRowId(id),
    );
    final ok = restoredLibraryRow || restoredAutosaveRow;
    if (ok) {
      Log.debug(
        '♻️ Restored clip: $id',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
    }
    return ok;
  }

  /// Every category owned by the current account, in chip-row order.
  ///
  /// Throws when the categories cannot be read, such as a database error.
  Future<List<ClipCategory>> getCategories() async {
    final rows = await _clipCategoriesDao.getCategories(
      ownerPubkey: ownerPubkey,
    );
    return [
      for (final row in rows)
        ClipCategory(
          id: row.id,
          name: row.name,
          createdAt: row.createdAt,
          orderIndex: row.orderIndex,
        ),
    ];
  }

  /// Create a category named [rawName], appended after the existing ones.
  ///
  /// Returns the created category, or `null` when [rawName] holds no usable
  /// text after trimming — a blank name is rejected rather than stored.
  Future<ClipCategory?> createCategory(String rawName) async {
    final name = ClipCategory.sanitizeName(rawName);
    if (name == null) return null;

    final highest = await _clipCategoriesDao.highestOrderIndex(
      ownerPubkey: ownerPubkey,
    );
    final category = ClipCategory(
      id: _uuid.v4(),
      name: name,
      createdAt: DateTime.now(),
      orderIndex: (highest ?? -1) + 1,
    );
    await _clipCategoriesDao.upsertCategory(
      id: category.id,
      name: category.name,
      createdAt: category.createdAt,
      orderIndex: category.orderIndex,
      ownerPubkey: ownerPubkey,
    );
    Log.debug(
      '🗂️ Created clip category: ${category.id}',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );
    return category;
  }

  /// Rename the category [id] to [rawName].
  ///
  /// Returns false when the category is gone or [rawName] holds no usable
  /// text after trimming.
  Future<bool> renameCategory({
    required String id,
    required String rawName,
  }) async {
    final name = ClipCategory.sanitizeName(rawName);
    if (name == null) return false;
    return _clipCategoriesDao.renameCategory(id: id, name: name);
  }

  /// Delete the category [id]. Its clips are kept and fall back to the
  /// library's default view.
  ///
  /// Returns true if the category existed.
  Future<bool> deleteCategory(String id) async {
    final deleted = await _clipCategoriesDao.deleteCategory(id);
    if (deleted) {
      Log.debug(
        '🗂️ Deleted clip category: $id',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
    }
    return deleted;
  }

  /// File the clip [clipId] under [categoryId], or pass `null` to remove it
  /// from its current category.
  ///
  /// Filing and archiving are independent: changing a clip's category leaves
  /// its archive marker alone.
  Future<void> setClipCategory({
    required String clipId,
    required String? categoryId,
  }) async {
    await _writeToBothClipRows(
      clipId,
      (id) => _clipsDao.setClipCategory(
        id: id,
        categoryId: categoryId,
      ),
    );
  }

  /// Archive or unarchive the clip [clipId]. Archived clips stay in the
  /// library but are hidden from its default view.
  Future<void> setClipArchived({
    required String clipId,
    required bool archived,
  }) async {
    final archivedAt = archived ? DateTime.now() : null;
    await _writeToBothClipRows(
      clipId,
      (id) => _clipsDao.setClipArchived(id: id, archivedAt: archivedAt),
    );
  }

  /// Apply [write] to a clip's library row **and** its autosave-draft copy
  /// (row id `<autoSaveId>:<clipId>`).
  ///
  /// A set that has been through the editor exists as both rows, and
  /// [getAllClips] surfaces whichever is present. Writing only one leaves the
  /// other stale, so the clip's category or archive state would flip back the
  /// next time the surviving row is the one that gets loaded.
  Future<void> _writeToBothClipRows(
    String clipId,
    Future<bool> Function(String rowId) write,
  ) async {
    await write(clipId);
    await write(_autosaveDraftRowId(clipId));
  }

  /// Permanently removes a single clip's library row, leaving its on-disk
  /// files untouched.
  ///
  /// Used to drop an abandoned in-progress stop-motion session (all frames
  /// undone): the recorder owns and cleans up the frame files, so — unlike
  /// [hardDelete] — this must not delete them.
  Future<void> deleteClipRow(String id) => _clipsDao.deleteClip(id);

  /// Permanently delete a clip and its files. Skips the trash; use
  /// [softDelete] for the standard delete flow.
  Future<void> hardDelete(String id) async {
    Log.debug(
      '🗑️ Hard-deleting clip: $id',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );

    // A set that went through the editor also has an autosave-draft copy
    // (row id `<autoSaveId>:<clipId>`) which the library surfaces via
    // getLibraryClips(includeAutosaveDraftId:). Remove it alongside the plain
    // library row, or the DB row (and, since it still references the media, its
    // source files) survives "empty trash" and reappears on the next reload.
    final autosaveRowId = _autosaveDraftRowId(id);
    final clip = await getClipById(id);
    final autosaveClip = await getClipById(autosaveRowId);
    if (clip == null && autosaveClip == null) {
      Log.info(
        '🗑️ Clip already deleted, skipping: $id',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
      return;
    }

    await _clipsDao.deleteClip(id);
    await _clipsDao.deleteClip(autosaveRowId);

    // Reap files only after both rows are gone, so a leftover row can't keep
    // the media referenced.
    await FileCleanupService.deleteRecordingClipsFiles(
      [?clip, ?autosaveClip],
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );
  }

  /// Get all trashed library clips, newest-deleted-first.
  Future<List<DivineVideoClip>> getTrashedClips() async {
    try {
      final rows = await _clipsDao.getTrashedLibraryClips(
        ownerPubkey: ownerPubkey,
      );
      final documentsPath = await getDocumentsPath();
      // A set that went through the editor has both a library row and an
      // autosave-draft row; softDelete(clearDraftId: true) nulls draft_id on
      // both, so both match the trashed (draftId IS NULL) query and parse to
      // the same clip.id. Keep one per clip id — mirroring getAllClips — so a
      // trashed set shows (and counts) exactly once. Rows arrive newest-deleted
      // first, so the retained (first) entry keeps that ordering.
      final byClipId = <String, DivineVideoClip>{};
      for (final row in rows) {
        final clip = _tryParseClipRow(
          row,
          documentsPath,
          label: 'trashed clip',
        );
        if (clip == null) continue;
        // Kept out of the trash for the same reason it is kept out of the
        // library: a backdrop the editor generated is not something the user
        // can restore into a composition on its own.
        if (clip.isPlaceholder || clip.isFreezeFrame) continue;
        byClipId.putIfAbsent(clip.id, () => clip);
      }
      return byClipId.values.toList();
    } catch (e) {
      Log.error(
        '❌ Failed to load trashed clips: $e',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
      return [];
    }
  }

  /// Hard-delete every trashed clip older than [retention] (default 30
  /// days). Idempotent and safe to run repeatedly on app startup.
  ///
  /// Returns the number of clips purged.
  Future<int> purgeExpiredTrash({Duration retention = trashRetention}) async {
    final cutoff = DateTime.now().subtract(retention);
    final expired = await _clipsDao.getTrashedClipsOlderThan(
      cutoff,
      ownerPubkey: ownerPubkey,
    );
    if (expired.isEmpty) return 0;
    Log.info(
      '🧹 Purging ${expired.length} trashed clip(s) older than '
      '${retention.inDays}d',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );

    final documentsPath = await getDocumentsPath();
    final purgedClips = <DivineVideoClip>[];
    for (final row in expired) {
      try {
        final clipJson = json.decode(row.data) as Map<String, dynamic>;
        final clip = DivineVideoClip.fromJson(clipJson, documentsPath);
        await _clipsDao.deleteClip(row.id);
        purgedClips.add(clip);
      } catch (e, s) {
        Log.error(
          '⚠️ Failed to purge trashed clip ${row.id}: $e',
          name: 'ClipLibraryService',
          category: LogCategory.video,
          error: e,
          stackTrace: s,
        );
      }
    }

    // Files are reaped once for the whole purge, after every row is gone: a
    // check per clip rescanned every clip and draft for each one, and a
    // backlog of expired trash kept startup busy for many minutes.
    try {
      await FileCleanupService.deleteRecordingClipsFiles(
        purgedClips,
        draftsDao: _draftsDao,
        clipsDao: _clipsDao,
      );
    } catch (e, s) {
      Log.error(
        '⚠️ Failed to delete the files of purged trashed clips: $e',
        name: 'ClipLibraryService',
        category: LogCategory.video,
        error: e,
        stackTrace: s,
      );
    }

    final purged = purgedClips.length;
    Log.info(
      '🧹 Purged $purged trashed clip(s) older than ${retention.inDays}d',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );
    return purged;
  }

  /// What the trash of every account on this device holds.
  ///
  /// The library shows only [ownerPubkey]'s trash, but the clips other
  /// accounts deleted take up space on the same device.
  ///
  /// Throws:
  ///
  /// * Exceptions from the database queries.
  Future<ClipTrashUsage> trashUsage() async {
    final rows = await _clipsDao.getAllTrashedClips();
    if (rows.isEmpty) return ClipTrashUsage.empty;
    final clips = await _parseTrashedRows(rows);
    return ClipTrashUsage(
      // A clip that went through the editor has two rows. Backdrops the editor
      // generated are left out, as in [getTrashedClips].
      clipCount: {
        for (final clip in clips)
          if (!clip.isPlaceholder && !clip.isFreezeFrame) clip.id,
      }.length,
      bytes: await FileCleanupService.sizeHeldByTrash(
        clips,
        draftsDao: _draftsDao,
        clipsDao: _clipsDao,
      ),
      includesOtherAccounts: rows.any(
        (row) => row.ownerPubkey != null && row.ownerPubkey != ownerPubkey,
      ),
    );
  }

  /// Permanently deletes every trashed clip of every account on this device,
  /// and the files nothing else uses.
  ///
  /// Rows go in one step and files once afterwards, as in [purgeExpiredTrash].
  /// A row too corrupt to parse leaves its files to the Storage screen, as in
  /// [purgeOrphanedDraftClips].
  ///
  /// Returns the number of rows removed.
  ///
  /// Throws:
  ///
  /// * Exceptions from deleting the rows. Failures to delete a file are logged.
  Future<int> emptyTrashOfAllAccounts() async {
    final rows = await _clipsDao.deleteAllTrashedClips();
    if (rows.isEmpty) return 0;
    await FileCleanupService.deleteRecordingClipsFiles(
      await _parseTrashedRows(rows),
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );
    Log.info(
      '🧹 Emptied the trash of every account: ${rows.length} clip row(s)',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );
    return rows.length;
  }

  Future<List<DivineVideoClip>> _parseTrashedRows(List<ClipRow> rows) async {
    final documentsPath = await getDocumentsPath();
    return [
      for (final row in rows)
        ?_tryParseClipRow(row, documentsPath, label: 'trashed clip'),
    ];
  }

  /// Removes the clip rows of drafts that no longer exist, then the media only
  /// those rows still referenced. Idempotent and safe to run on every startup.
  ///
  /// Builds before 1.0.17 deleted a draft without its clip rows (see
  /// [ClipsDao.deleteOrphanedDraftClips]), so their recordings could never be
  /// freed. Every account's rows are swept, not only [ownerPubkey]'s: no
  /// account can open a draft that is gone. Rows of the autosave draft are
  /// kept, because [getAllClips] lists them whether or not that draft exists.
  ///
  /// Files go through [FileCleanupService], which checks every remaining row
  /// and draft first, so a recording a library clip still uses survives. A row
  /// too corrupt to parse leaves its files to the Storage screen, which reports
  /// them once no row points at them: camera recordings as unclaimed
  /// recordings under Fix problems, everything else as leftover files.
  ///
  /// Returns the number of rows removed.
  Future<int> purgeOrphanedDraftClips() async {
    final orphans = await _clipsDao.deleteOrphanedDraftClips(
      keepDraftIds: const {VideoEditorConstants.autoSaveId},
    );
    if (orphans.isEmpty) return 0;
    Log.info(
      '🧹 Removed ${orphans.length} clip row(s) of deleted drafts, deleting '
      'their files',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );

    final documentsPath = await getDocumentsPath();
    final clips = [
      for (final row in orphans)
        ?_tryParseClipRow(row, documentsPath, label: 'orphaned draft clip'),
    ];
    await FileCleanupService.deleteRecordingClipsFiles(
      clips,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );

    Log.info(
      '🧹 Deleted the files of ${orphans.length} clip row(s) of deleted drafts',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );
    return orphans.length;
  }

  /// Clear all clips from the library and delete associated files
  Future<void> clearAllClips() async {
    Log.info(
      '🧹 Clearing all clips from library',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );
    final activeClips = await getAllClips();
    final trashedClips = await getTrashedClips();
    final clips = [...activeClips, ...trashedClips];

    // Clear active + trashed library rows first, then delete files.
    // clearLibraryClips only removes `draft_id IS NULL` rows, so the
    // autosave-draft copies a set picks up in the editor (row id
    // `<autoSaveId>:<clipId>`) — which getAllClips surfaces as library clips —
    // would otherwise survive with their media. Drop those rows too.
    await _clipsDao.clearLibraryClips();
    await _clipsDao.deleteClipsByDraftId(VideoEditorConstants.autoSaveId);

    // Delete files only if not referenced by drafts
    await FileCleanupService.deleteSavedClipsFiles(
      clips,
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
    );
  }

  /// Whether [recoverMissingAssets] would try to rebuild [clip]'s assets: a
  /// video clip whose thumbnail or ghost frame is unset or gone from disk,
  /// with attempts left.
  ///
  /// A stop-motion clip never is: its thumbnail is its first still, and it
  /// has no rendered video to take a frame from.
  static bool needsAssetRecovery(DivineVideoClip clip) =>
      !clip.isStopMotion &&
      clip.assetRecoveryAttempts <
          ClipLibraryConstants.maxAssetRecoveryAttempts &&
      (_isMissingFile(clip.thumbnailPath) ||
          _isMissingFile(clip.ghostFramePath));

  static bool _isMissingFile(String? path) =>
      path == null || !File(path).existsSync();

  /// Rebuilds the missing thumbnails and ghost frames of the clips that
  /// [needsAssetRecovery] picks, one clip after another.
  ///
  /// Each pass on a clip counts as an attempt, whether or not it succeeds,
  /// and a clip gets at most [ClipLibraryConstants.maxAssetRecoveryAttempts]
  /// of them, so a video that cannot be read is not retried on every library
  /// load.
  ///
  /// Returns the updated list if any clips were recovered, or the original
  /// list unchanged.
  Future<List<DivineVideoClip>> recoverMissingAssets(
    List<DivineVideoClip> clips,
  ) async {
    final incomplete = clips.where(needsAssetRecovery).toList();

    if (incomplete.isEmpty) return clips;

    Log.info(
      '📚 Found ${incomplete.length} clip(s) missing a thumbnail or ghost '
      'frame',
      name: 'ClipLibraryService',
      category: LogCategory.video,
    );

    var updated = false;
    final missingVideoClipIds = <String>[];
    final exhaustedClipIds = <String>[];

    for (final clip in incomplete) {
      final attempt = clip.assetRecoveryAttempts + 1;
      try {
        // Noted before the extraction, so a video that brings the extractor
        // down still uses up its attempts instead of being retried on every
        // launch.
        await _noteAssetRecoveryAttempt(clip.id, attempt);
        final videoPath = await clip.video!.safeFilePath();
        // Nothing to extract from, and trying anyway reports a failed
        // extraction to Crashlytics on every library load.
        final source = File(videoPath).statSync();
        if (source.type != FileSystemEntityType.file || source.size == 0) {
          missingVideoClipIds.add(clip.id);
          continue;
        }
        var updatedClip = clip;

        if (_isMissingFile(clip.thumbnailPath)) {
          final result = await VideoThumbnailService.extractThumbnail(
            videoPath: videoPath,
          );
          if (result != null) {
            updatedClip = updatedClip.copyWith(
              thumbnailPath: result.path,
              thumbnailTimestamp: result.timestamp,
            );
          }
        }

        if (_isMissingFile(clip.ghostFramePath)) {
          final ghostPath = await VideoThumbnailService.extractLastFrame(
            videoPath: videoPath,
            videoDuration: clip.duration,
          );
          if (ghostPath != null) {
            updatedClip = updatedClip.copyWith(ghostFramePath: ghostPath);
          }
        }

        if (!identical(updatedClip, clip)) {
          final complete =
              !_isMissingFile(updatedClip.thumbnailPath) &&
              !_isMissingFile(updatedClip.ghostFramePath);
          // A clip with every asset back starts over, should one go missing
          // again later.
          await saveClip(
            updatedClip.copyWith(assetRecoveryAttempts: complete ? 0 : attempt),
          );
          updated = true;
          Log.debug(
            '📚 Recovered assets for clip ${clip.id}',
            name: 'ClipLibraryService',
            category: LogCategory.video,
          );
          if (complete) continue;
        }
      } catch (e, s) {
        Log.error(
          '📚 Failed to recover assets for clip ${clip.id}: $e',
          name: 'ClipLibraryService',
          category: LogCategory.video,
          error: e,
          stackTrace: s,
        );
      }
      if (attempt >= ClipLibraryConstants.maxAssetRecoveryAttempts) {
        exhaustedClipIds.add(clip.id);
      }
    }

    if (missingVideoClipIds.isNotEmpty) {
      // A warning, not a debug line, so the skip survives into bug-report
      // log summaries, which keep warnings but drop older debug lines.
      Log.warning(
        '📚 Skipped asset recovery for ${missingVideoClipIds.length} clip(s) '
        'whose video file is missing or empty: ${missingVideoClipIds.join(', ')}',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
    }

    if (exhaustedClipIds.isNotEmpty) {
      Log.warning(
        '📚 Gave up recovering the thumbnail or ghost frame of '
        '${exhaustedClipIds.length} clip(s) after '
        '${ClipLibraryConstants.maxAssetRecoveryAttempts} attempts: '
        '${exhaustedClipIds.join(', ')}',
        name: 'ClipLibraryService',
        category: LogCategory.video,
      );
    }

    if (updated) {
      return getAllClips();
    }
    return clips;
  }

  /// Stores [attempts] as the asset recovery count of the clip [clipId] in
  /// whichever row the library lists it from: its own entry, or the autosave
  /// draft's copy of a clip that has none yet.
  Future<void> _noteAssetRecoveryAttempt(String clipId, int attempts) async {
    final documentsPath = await getDocumentsPath();
    String rewrite(String data) => json.encode(
      DivineVideoClip.fromJson(
        json.decode(data) as Map<String, dynamic>,
        documentsPath,
      ).copyWith(assetRecoveryAttempts: attempts).toJson(),
    );
    if (await _clipsDao.getClipById(clipId) != null) {
      await _clipsDao.rewriteClipData(id: clipId, rewrite: rewrite);
    } else {
      await _clipsDao.rewriteClipData(
        id: _autosaveDraftRowId(clipId),
        rewrite: rewrite,
      );
    }
  }
}
