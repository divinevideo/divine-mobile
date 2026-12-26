// ABOUTME: Deletes the files of an account that is being deleted on this device
// ABOUTME: Keeps every file another account's clips, drafts or sounds still use

import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/extensions/draft_local_audio_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/file_cleanup_service.dart';
import 'package:openvine/services/local_audio_cleanup_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/storage_management_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/utils/draft_audio_path_resolver.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:upload_repository/upload_repository.dart';

/// Stops the uploads an account still has waiting on this device and returns
/// them.
typedef AccountUploadsStop = Future<List<PendingUpload>> Function(
  String ownerPubkey,
);

/// Deletes what an account recorded, edited and imported on this device.
///
/// Only the account's own rows name these files, so this has to run before
/// they are deleted.
class AccountMediaCleanupService {
  const AccountMediaCleanupService({
    required DraftsDao draftsDao,
    required ClipsDao clipsDao,
    required SharedPreferences preferences,
    required AccountUploadsStop stopUploads,
  }) : _draftsDao = draftsDao,
       _clipsDao = clipsDao,
       _preferences = preferences,
       _stopUploads = stopUploads;

  final DraftsDao _draftsDao;
  final ClipsDao _clipsDao;
  final SharedPreferences _preferences;
  final AccountUploadsStop _stopUploads;

  static const _logName = 'AccountMediaCleanupService';

  /// The files [deleteFilesOf] could not delete, each as the name of an app
  /// folder and the path in it. Nothing else names them any more.
  static const undeletedFilesKey = 'account_deletion_undeleted_files';

  /// These files have to go whoever signs in next, so the identity sweep keeps
  /// the list.
  static const List<String> deviceScopedPrefsKeys = [undeletedFilesKey];

  /// Deletes the files of [ownerPubkey]'s clips, drafts, sounds and waiting
  /// uploads, with their ProofMode folders. What another account's rows, or
  /// rows without an owner, still use stays.
  ///
  /// A file that cannot be deleted is logged and remembered for
  /// [retryUndeletedFiles]. A row, a saved sound or a folder of sounds that
  /// cannot be read is logged and skipped.
  ///
  /// Throws:
  ///
  /// * Exceptions from finding the app's folders, querying the account's rows,
  ///   stopping its uploads and querying who else uses the files, before any of
  ///   them is deleted.
  /// * What [LocalAudioCleanupService.reclaimUnreferencedAudioFiles] throws,
  ///   when only the audio is left to delete.
  /// * [UserDataCleanupException] when a file that cannot be deleted cannot be
  ///   remembered either.
  Future<void> deleteFilesOf(String ownerPubkey) async {
    // The web app keeps no media files.
    if (kIsWeb) return;
    final documentsPath = await getDocumentsPath();
    final temporaryPath = (await getTemporaryDirectory()).path;

    final named = await _filesNamedByRowsOf(ownerPubkey, documentsPath);
    final uploads = await _stopUploads(ownerPubkey);
    final notDeleted = await FileCleanupService.deleteFilesIfUnreferenced(
      [
        ...named.files,
        // A video merged for its upload is in the temporary folder.
        for (final upload in uploads)
          for (final folder in [documentsPath, temporaryPath])
            resolvePath(upload.localVideoPath, folder),
      ],
      draftsDao: _draftsDao,
      clipsDao: _clipsDao,
      proofsByFileName: {
        ...named.proofsByFileName,
        for (final upload in uploads)
          p.basename(upload.localVideoPath): ?upload.proofManifestJson,
      },
      exceptOwnerPubkey: ownerPubkey,
    );

    final audioNotDeleted = await _audioCleanup.reclaimUnreferencedAudioFiles({
      ...named.audio,
      ...SavedSoundsService.localAudioPathsOf(
        _preferences,
        ownerPubkey: ownerPubkey,
        documentsPath: documentsPath,
      ),
      ..._audioFilesNamed({
        for (final file in named.files.nonNulls) p.basename(file),
      }, documentsPath),
    }, exceptOwnerPubkey: ownerPubkey);

    final undeleted = {...notDeleted, ...audioNotDeleted};
    if (undeleted.isEmpty) return;
    _warn(
      'Could not finish deleting ${undeleted.length} file(s) of deleted '
      'account ${pubkeyForLogs(ownerPubkey)}; trying again at the next start',
    );
    await _remember(undeleted);
  }

  /// Tries again to delete the files that [deleteFilesOf] could not, unless
  /// something uses them by now. Each is remembered until it is gone.
  ///
  /// Throws the same exceptions as [deleteFilesOf], except that a failed check
  /// of who uses a recording is only logged.
  Future<void> retryUndeletedFiles() async {
    final entries = _preferences.getStringList(undeletedFilesKey);
    if (entries == null) return;
    final folders = await _appFolders();
    final paths = {
      for (final entry in entries)
        for (final MapEntry(key: name, value: folder) in folders.entries)
          if (entry.startsWith('$name:'))
            entry: p.join(folder, entry.substring(name.length + 1)),
    };

    final undeleted = {
      ...await FileCleanupService.deleteFilesIfUnreferenced(
        [
          for (final path in paths.values)
            if (!isDraftLocalAudioPath(path)) path,
        ],
        draftsDao: _draftsDao,
        clipsDao: _clipsDao,
      ),
      ...await _audioCleanup.reclaimUnreferencedAudioFiles(
        paths.values.where(isDraftLocalAudioPath),
      ),
    };
    await _remember(
      undeleted,
      forget: {
        for (final MapEntry(key: entry, value: path) in paths.entries)
          if (!undeleted.contains(path) &&
              FileSystemEntity.typeSync(path) == .notFound)
            entry,
      },
    );
  }

  LocalAudioCleanupService get _audioCleanup => LocalAudioCleanupService(
    draftsDao: _draftsDao,
    clipsDao: _clipsDao,
    preferences: _preferences,
  );

  /// Adds [paths] to the list at [undeletedFilesKey] and drops the entries in
  /// [forget].
  Future<void> _remember(
    Set<String> paths, {
    Set<String> forget = const {},
  }) async {
    final folders = await _appFolders();
    final entries = {
      ...?_preferences.getStringList(undeletedFilesKey),
      for (final path in paths)
        for (final MapEntry(key: name, value: folder) in folders.entries)
          if (p.isWithin(folder, path))
            '$name:${p.relative(path, from: folder)}',
    }..removeAll(forget);
    final stored = entries.isEmpty
        ? await _preferences.remove(undeletedFilesKey)
        : await _preferences.setStringList(undeletedFilesKey, [...entries]);
    if (!stored) {
      throw const UserDataCleanupException(
        'Could not record the files that are left to delete',
      );
    }
  }

  /// The folders the files are in, by a name that stays the same when an iOS
  /// update moves them.
  static Future<Map<String, String>> _appFolders() async => {
    'documents': await getDocumentsPath(),
    'support': (await getApplicationSupportDirectory()).path,
    'temporary': (await getTemporaryDirectory()).path,
  };

  /// The files in the audio folders that carry one of [fileNames].
  ///
  /// A clip made from a draft names the draft's sounds by file name alone, so
  /// the folder each is in has to be looked up.
  static Set<String> _audioFilesNamed(
    Set<String> fileNames,
    String documentsPath,
  ) {
    final files = <String>{};
    for (final name in audioRootDirNames) {
      final directory = Directory(p.join(documentsPath, name));
      try {
        if (!directory.existsSync()) continue;
        files.addAll([
          for (final entity in directory.listSync(recursive: true))
            if (entity is File && fileNames.contains(p.basename(entity.path)))
              entity.path,
        ]);
      } on FileSystemException catch (error) {
        _warn('Could not list ${directory.path}: $error');
      }
    }
    return files;
  }

  /// Deletes the previews of every account: they show footage, and nothing
  /// says whose. An editor renders the ones it needs again when it opens, but
  /// one that is open goes on using the files it knows.
  static Future<void> deleteTransitionPreviews() async {
    // The web app keeps no media files.
    if (kIsWeb) return;
    final documentsPath = await getDocumentsPath();
    for (final name in StorageManagementService.documentsCacheDirs) {
      final directory = Directory(p.join(documentsPath, name));
      try {
        if (directory.existsSync()) await directory.delete(recursive: true);
      } on FileSystemException catch (error) {
        _warn('Could not delete ${directory.path}: $error');
      }
    }
  }

  Future<_NamedFiles> _filesNamedByRowsOf(
    String ownerPubkey,
    String documentsPath,
  ) async {
    // Both queries also return the rows without an owner, which stay.
    final clips = [
      for (final row in await _clipsDao.getAllClips(
        ownerPubkey: ownerPubkey,
        includeTrashed: true,
      ))
        if (row.ownerPubkey == ownerPubkey) row,
    ];
    final drafts = [
      for (final row in await _draftsDao.getAllDrafts(ownerPubkey: ownerPubkey))
        if (row.ownerPubkey == ownerPubkey) row,
    ];
    if (clips.isEmpty && drafts.isEmpty) return _NamedFiles(documentsPath);

    // A draft carries its whole editor history, so parsing goes off the UI
    // isolate.
    final named = await compute(_readRows, (
      clips: clips,
      drafts: drafts,
      documentsPath: documentsPath,
    ));
    for (final row in named.unreadableRows) {
      _warn('Files that only this row names may stay: $row');
    }
    return named;
  }

  static _NamedFiles _readRows(
    ({List<ClipRow> clips, List<DraftRow> drafts, String documentsPath}) rows,
  ) {
    final named = _NamedFiles(rows.documentsPath);
    rows.clips.forEach(named.addClip);
    rows.drafts.forEach(named.addDraft);
    return named;
  }

  static void _warn(String message) =>
      Log.warning('⚠️ $message', name: _logName, category: LogCategory.video);
}

/// What the rows of one account say about its files.
class _NamedFiles {
  _NamedFiles(this.documentsPath);

  final String documentsPath;
  final files = <String?>{};
  final audio = <String>{};

  /// The stored proofs, by the name of the file each belongs to.
  final proofsByFileName = <String, String>{};
  final unreadableRows = <String>[];

  void addClip(ClipRow row) {
    // The columns name files even when the data beside them is damaged.
    files
      ..add(resolvePath(row.filePath, documentsPath))
      ..add(resolvePath(row.thumbnailPath, documentsPath));
    try {
      final clip = DivineVideoClip.fromJson(
        json.decode(row.data) as Map<String, dynamic>,
        documentsPath,
      );
      files
        ..addAll(clip.ownedFilePaths)
        // Another clip owns the video behind a green screen, and that clip can
        // be gone already.
        ..add(clip.captureChromaKey?.backgroundVideoPath)
        ..add(clip.chromaKey?.backgroundVideoPath);
      proofsByFileName.addAll(FileCleanupService.proofsByFileNameOf([clip]));
    } catch (error) {
      unreadableRows.add('clip ${row.id}: $error');
    }
  }

  void addDraft(DraftRow row) {
    files
      ..add(resolvePath(row.renderedFilePath, documentsPath))
      ..add(resolvePath(row.renderedThumbnailPath, documentsPath))
      ..add(resolvePath(row.customThumbnailPath, documentsPath));
    try {
      final data = json.decode(row.data) as Map<String, dynamic>;
      _addBackgroundVideosIn(data);
      final draft = DivineVideoDraft.fromJson(data, documentsPath);
      files.addAll(DraftStorageService.ownedFilePaths(draft, documentsPath));
      audio.addAll(draft.localAudioFilePaths);
      proofsByFileName.addAll(
        FileCleanupService.proofsByFileNameOf(
          DetachedClipLayerData.clipsInHistory(
            draft.editorStateHistory,
            documentsPath,
          ),
        ),
      );
      if ((draft.finalRenderedClip?.video?.file?.path, draft.proofManifestJson)
          case (final render?, final proof?)) {
        proofsByFileName[p.basename(render)] = proof;
      }
    } catch (error) {
      unreadableRows.add('draft ${row.id}: $error');
    }
  }

  /// Adds the videos behind green screens on the layers of a draft, which
  /// [DraftStorageService.ownedFilePaths] leaves out: another clip owns each,
  /// and that clip can be gone already.
  void _addBackgroundVideosIn(Object? value) {
    if (value is Map) {
      if (value['backgroundVideo'] case final String name) {
        files.add(resolvePath(name, documentsPath));
      }
      value.values.forEach(_addBackgroundVideosIn);
    } else if (value is Iterable) {
      value.forEach(_addBackgroundVideosIn);
    }
  }
}
