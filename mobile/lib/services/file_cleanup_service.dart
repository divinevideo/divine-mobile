// ABOUTME: Central service for safe file deletion with reference checking
// ABOUTME: Only deletes files when not referenced by drafts OR clip library
// ABOUTME: Asks both tables about every file of a batch at once

import 'dart:io';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/proofmode_folder_cleanup_service.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';

/// Service for safely deleting clip files while respecting references.
///
/// Files may be shared between drafts and the clip library. This service
/// checks both storage locations before deleting to prevent data loss.
///
/// References are resolved for a whole batch at once, by the DAOs' set
/// queries; asking per file pays for a scan of both tables each time.
class FileCleanupService {
  /// A reference check that takes this long is logged as a warning, so a
  /// cleanup that holds up the database shows in a user's log.
  static const slowReferenceCheck = Duration(milliseconds: 250);

  /// The subset of [filenames] that a clip or draft still references.
  ///
  /// One query per table however many files are asked about: each reads the
  /// JSON of every row, so asking per file made cleaning up N files cost N
  /// scans of both tables.
  static Future<Set<String>> _referencedFilenames(
    Set<String> filenames, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    String? exceptOwnerPubkey,
    bool includeTrashed = true,
  }) async {
    final stopwatch = clock.stopwatch()..start();
    final referencedByClips = await clipsDao.referencedFilenames(
      filenames,
      exceptOwnerPubkey: exceptOwnerPubkey,
      includeTrashed: includeTrashed,
    );
    final unresolved = filenames.difference(referencedByClips);
    final referenced = unresolved.isEmpty
        ? referencedByClips
        : {
            ...referencedByClips,
            ...await draftsDao.referencedDraftFilenames(
              unresolved,
              exceptOwnerPubkey: exceptOwnerPubkey,
            ),
          };
    _logReferenceCheck(
      fileCount: filenames.length,
      referencedCount: referenced.length,
      elapsed: stopwatch.elapsed,
    );
    return referenced;
  }

  /// The files among [paths] that no clip or draft references.
  static Future<Set<String>> _unreferenced(
    Set<String> paths, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    String? exceptOwnerPubkey,
  }) async {
    if (paths.isEmpty) return const {};
    final referenced = await _referencedFilenames(
      paths.map(p.basename).toSet(),
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      exceptOwnerPubkey: exceptOwnerPubkey,
    );
    final unreferenced = <String>{};
    for (final path in paths) {
      if (referenced.contains(p.basename(path))) {
        _logStillReferenced(path);
      } else {
        unreferenced.add(path);
      }
    }
    return unreferenced;
  }

  static void _logReferenceCheck({
    required int fileCount,
    required int referencedCount,
    required Duration elapsed,
  }) {
    final summary =
        'Reference check for $fileCount file(s) took '
        '${elapsed.inMilliseconds} ms ($referencedCount still referenced)';
    if (elapsed >= slowReferenceCheck) {
      Log.warning(
        '🐢 Slow $summary',
        name: 'FileCleanupService',
        category: LogCategory.video,
      );
    } else {
      Log.debug(
        '🔎 $summary',
        name: 'FileCleanupService',
        category: LogCategory.video,
      );
    }
  }

  /// Deletes every file in [filePaths] that exists and nothing references,
  /// checking references for all of them at once. Returns the files it could
  /// not delete.
  ///
  /// Throws:
  ///
  /// * Exceptions from filesystem existence checks or either reference query
  ///   are propagated to the caller, before any file is deleted. File
  ///   deletion failures are logged.
  static Future<Set<String>> _deleteUnreferenced(
    Iterable<String> filePaths, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    String? exceptOwnerPubkey,
  }) async {
    final existing = {
      for (final path in filePaths)
        if (path.isNotEmpty && File(path).existsSync()) path,
    };
    final unreferenced = await _unreferenced(
      existing,
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      exceptOwnerPubkey: exceptOwnerPubkey,
    );
    return {
      for (final path in unreferenced)
        if (!await _deleteFile(path)) path,
    };
  }

  /// Deletes a file only if it's not referenced elsewhere.
  ///
  /// Throws:
  ///
  /// * Exceptions from filesystem existence checks or either reference query
  ///   are propagated to the caller. File deletion failures are logged and
  ///   otherwise ignored.
  static Future<void> deleteFileIfUnreferenced(
    String? filePath, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
  }) async {
    if (filePath == null) return;
    await _deleteUnreferenced(
      [filePath],
      draftsDao: draftsDao,
      clipsDao: clipsDao,
    );
  }

  /// Deletes multiple files, only those not referenced elsewhere, and their
  /// ProofMode folders.
  ///
  /// References are checked for the whole batch at once: a stop-motion clip
  /// hands every one of its stills to this call, and the startup sweeps hand
  /// over every file they free.
  ///
  /// A file is kept when its reference state cannot be established or its
  /// deletion fails. The returned paths were not safely processed and may be
  /// retried by callers that own a cleanup queue. They include ProofMode
  /// folders that could not be deleted. When the reference check or the search
  /// for the folders fails, they also include files that are already gone,
  /// because their folders are still to be found. Reference and filesystem
  /// failures are logged rather than thrown so one failure does not abandon the
  /// rest of the batch.
  ///
  /// [proofsByFileName] are the proofs stored for these files (see
  /// [proofsByFileNameOf]). [exceptOwnerPubkey] leaves out the rows of an
  /// account that is being deleted, whose files go before its rows. A failed
  /// reference query is then thrown before anything is deleted, because nothing
  /// names the files once the rows are gone.
  static Future<Set<String>> deleteFilesIfUnreferenced(
    List<String?> filePaths, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    Map<String, String> proofsByFileName = const {},
    String? exceptOwnerPubkey,
  }) async {
    final unprocessed = <String>{};
    final existing = <String>{};
    final missing = <String>{};
    for (final path in filePaths) {
      if (path == null || path.isEmpty) continue;
      try {
        (File(path).existsSync() ? existing : missing).add(path);
      } catch (error) {
        Log.warning(
          '⚠️ Failed to check file existence during cleanup: '
          '$path - $error',
          name: 'FileCleanupService',
          category: LogCategory.video,
        );
        unprocessed.add(path);
      }
    }

    Future<Set<String>> unreferenced(Set<String> paths) => _unreferenced(
      paths,
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      exceptOwnerPubkey: exceptOwnerPubkey,
    );
    var deletable = existing;
    Set<String>? proofFolders;
    try {
      deletable = await unreferenced(deletable);
      Set<String> searched;
      do {
        searched = deletable;
        proofFolders = await ProofModeFolderCleanupService.findFoldersOf(
          {...missing, ...searched},
          proofsByFileName: proofsByFileName,
        );
        // The search can take seconds. A clip saved in the meantime may use one
        // of these files again, and then its folders stay too.
        deletable = await unreferenced(searched);
      } while (deletable.length < searched.length);
    } catch (error) {
      if (exceptOwnerPubkey != null) rethrow;
      Log.warning(
        '⚠️ Failed to check references for cleanup batch: $error',
        name: 'FileCleanupService',
        category: LogCategory.video,
      );
      return {...unprocessed, ...missing, ...deletable};
    }

    if (proofFolders == null) {
      unprocessed.addAll({...missing, ...deletable});
    } else {
      unprocessed.addAll(
        await ProofModeFolderCleanupService.deleteFolders(proofFolders),
      );
    }
    for (final path in deletable) {
      if (!await _deleteFile(path)) unprocessed.add(path);
    }

    return unprocessed;
  }

  /// The proofs [clips] store, by the file name of the video each belongs to.
  static Map<String, String> proofsByFileNameOf(
    Iterable<DivineVideoClip> clips,
  ) => {
    for (final clip in clips)
      if (clip.video?.file?.path case final path?)
        p.basename(path): ?clip.proofManifestJson,
  };

  /// [DivineVideoClip.ownedFilePaths] minus the ghost frame, which the callers
  /// hand to [deleteGhostFrameFiles] instead — that path additionally guards
  /// against a sibling clip sharing the same ghost file, which the plain
  /// reference check below cannot see.
  static List<String?> _recordingClipFilePaths(DivineVideoClip clip) {
    final ghostFramePath = clip.ghostFramePath;
    return clip.ownedFilePaths
        .where((path) => ghostFramePath == null || path != ghostFramePath)
        .toList();
  }

  /// [DivineVideoClip.ownedFilePaths] with the video resolved rather than read
  /// raw: a library clip can carry an iOS container path from a previous
  /// install, and `safeFilePath()` re-resolves it against the current one.
  static Future<List<String?>> _savedClipFilePaths(DivineVideoClip clip) async {
    final rawVideoPath = clip.video?.file?.path;
    return [
      if (clip.video != null) await clip.video!.safeFilePath(),
      ...clip.ownedFilePaths.where((path) => path != rawVideoPath),
    ];
  }

  /// Deletes draft-local audio files in [audioFilePaths], skipping any still
  /// referenced elsewhere.
  ///
  /// Imported audio and voice-over recordings live in a draft's editor
  /// metadata rather than an indexed file column, so a surviving draft that
  /// shares the same file (e.g. a draft and its publish copy) cannot be
  /// detected by the indexed-column check. The caller therefore supplies
  /// [referencedAudioFilenames] — the basenames of local audio still
  /// referenced by other drafts — and a file is kept when its basename is in
  /// that set. The clip/draft reference check still runs: a library clip made
  /// from a draft can name the audio it was rendered with.
  ///
  /// [exceptOwnerPubkey] is an account that is being deleted, whose own rows
  /// do not keep a file.
  ///
  /// Returns the files that could not be deleted.
  ///
  /// Throws:
  ///
  /// * Exceptions from filesystem existence checks or either reference query
  ///   are propagated to the caller. File deletion failures are logged.
  static Future<Set<String>> deleteDraftAudioFiles(
    Iterable<String> audioFilePaths, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    Set<String> referencedAudioFilenames = const {},
    String? exceptOwnerPubkey,
  }) async {
    final candidates = <String>[];
    for (final path in audioFilePaths) {
      if (path.isEmpty) continue;
      if (referencedAudioFilenames.contains(p.basename(path))) {
        Log.info(
          '🔗 Audio still referenced by another draft, skipping delete: $path',
          name: 'FileCleanupService',
          category: LogCategory.video,
        );
        continue;
      }
      candidates.add(path);
    }
    return _deleteUnreferenced(
      candidates,
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      exceptOwnerPubkey: exceptOwnerPubkey,
    );
  }

  /// Deletes clip ghost-frame files in [ghostFramePaths], skipping any still
  /// referenced by another clip.
  ///
  /// A clip's ghost frame (the last-frame overlay used for continue-recording
  /// alignment and transitions) is persisted only inside the clip `data` blob,
  /// not an indexed file column, so a surviving clip that shares the same ghost
  /// file (e.g. a draft and its duplicate) cannot be detected by the
  /// indexed-column check. The caller supplies [referencedGhostFrameFilenames]
  /// — the basenames of ghost frames still referenced by other clips — and a
  /// file is kept when its basename is in that set. The indexed clip/draft
  /// reference check still runs as a defensive backstop.
  ///
  /// Throws:
  ///
  /// * Exceptions from filesystem existence checks or either reference query
  ///   are propagated to the caller. File deletion failures are logged and
  ///   otherwise ignored.
  static Future<void> deleteGhostFrameFiles(
    Iterable<String?> ghostFramePaths, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    Set<String> referencedGhostFrameFilenames = const {},
  }) => _deleteUnreferenced(
    _unclaimedGhostFramePaths(ghostFramePaths, referencedGhostFrameFilenames),
    draftsDao: draftsDao,
    clipsDao: clipsDao,
  );

  static Iterable<String> _unclaimedGhostFramePaths(
    Iterable<String?> ghostFramePaths,
    Set<String> referencedGhostFrameFilenames,
  ) sync* {
    for (final path in ghostFramePaths) {
      if (path == null || path.isEmpty) continue;
      if (referencedGhostFrameFilenames.contains(p.basename(path))) {
        Log.info(
          '🔗 Ghost frame still referenced by another clip, skipping delete: '
          '$path',
          name: 'FileCleanupService',
          category: LogCategory.video,
        );
        continue;
      }
      yield path;
    }
  }

  /// Deletes files for a RecordingClip if not referenced.
  ///
  /// Video and thumbnail files are protected by their indexed columns; ghost
  /// frames live only in the clip `data` blob and are guarded instead by
  /// [referencedGhostFrameFilenames] (see [deleteGhostFrameFiles]).
  static Future<void> deleteRecordingClipFiles(
    DivineVideoClip clip, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    Set<String> referencedGhostFrameFilenames = const {},
  }) async {
    await deleteFilesIfUnreferenced(
      _recordingClipFilePaths(clip),
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      proofsByFileName: proofsByFileNameOf([clip]),
    );
    await deleteGhostFrameFiles(
      [clip.ghostFramePath],
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      referencedGhostFrameFilenames: referencedGhostFrameFilenames,
    );
  }

  /// Deletes files for multiple RecordingClips if not referenced.
  ///
  /// Video and thumbnail files are protected by their indexed columns; ghost
  /// frames live only in the clip `data` blob and are guarded instead by
  /// [referencedGhostFrameFilenames] (see [deleteGhostFrameFiles]).
  static Future<void> deleteRecordingClipsFiles(
    List<DivineVideoClip> clips, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    Set<String> referencedGhostFrameFilenames = const {},
  }) async {
    await deleteFilesIfUnreferenced(
      [
        ...clips.expand(_recordingClipFilePaths),
        ..._unclaimedGhostFramePaths(
          clips.map((clip) => clip.ghostFramePath),
          referencedGhostFrameFilenames,
        ),
      ],
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      proofsByFileName: proofsByFileNameOf(clips),
    );
  }

  /// The bytes that deleting [trashedClips] for good frees: the size of the
  /// files they own that no draft and no clip outside the trash references.
  ///
  /// Throws:
  ///
  /// * Exceptions from either reference query.
  static Future<int> sizeHeldByTrash(
    Iterable<DivineVideoClip> trashedClips, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
  }) async {
    final sizes = <String, int>{};
    for (final path in {
      for (final clip in trashedClips) ...clip.ownedFilePaths.nonNulls,
    }) {
      final stat = await FileStat.stat(path);
      if (stat.type == FileSystemEntityType.file) sizes[path] = stat.size;
    }
    if (sizes.isEmpty) return 0;
    final referenced = await _referencedFilenames(
      sizes.keys.map(p.basename).toSet(),
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      includeTrashed: false,
    );
    return [
      for (final MapEntry(key: path, value: size) in sizes.entries)
        if (!referenced.contains(p.basename(path))) size,
    ].fold<int>(0, (sum, size) => sum + size);
  }

  /// Deletes files for multiple SavedClips if not referenced
  static Future<void> deleteSavedClipsFiles(
    List<DivineVideoClip> clips, {
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
  }) async {
    final paths = <String?>[
      for (final clip in clips) ...await _savedClipFilePaths(clip),
    ];

    await deleteFilesIfUnreferenced(
      paths,
      draftsDao: draftsDao,
      clipsDao: clipsDao,
      proofsByFileName: proofsByFileNameOf(clips),
    );
  }

  static void _logStillReferenced(String filePath) => Log.info(
    '🔗 File still referenced, skipping delete: $filePath',
    name: 'FileCleanupService',
    category: LogCategory.video,
  );

  /// Internal helper to delete a single file
  static Future<bool> _deleteFile(String filePath) async {
    try {
      await File(filePath).delete();
      Log.info(
        '🗑️ Deleted file: $filePath',
        name: 'FileCleanupService',
        category: LogCategory.video,
      );
      return true;
    } on PathNotFoundException {
      Log.info(
        '🗑️ File already deleted: $filePath',
        name: 'FileCleanupService',
        category: LogCategory.video,
      );
      return true;
    } catch (e) {
      Log.warning(
        '⚠️ Failed to delete file: $filePath - $e',
        name: 'FileCleanupService',
        category: LogCategory.video,
      );
      return false;
    }
  }
}
