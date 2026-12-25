// ABOUTME: Collects an account's clip library and drafts for a backup, and
// ABOUTME: restores a staged backup's clips, drafts and categories.

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:library_backup/library_backup.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show NostrSigner;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_local_audio_extensions.dart';
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/clip_category.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/utils/clip_swap_files.dart';
import 'package:openvine/utils/draft_audio_path_resolver.dart';
import 'package:openvine/utils/json_tree_rewrite.dart';
import 'package:openvine/utils/local_media_fields.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// The signer could not wrap or unwrap a backup's key: it refused, failed,
/// or is a remote signer that is not reachable.
class LibraryBackupSignerException implements Exception {
  /// Creates the exception.
  const LibraryBackupSignerException();

  @override
  String toString() => 'LibraryBackupSignerException';
}

/// The backup belongs to another account than the signed-in one, so its key
/// cannot be unwrapped here.
class LibraryBackupWrongAccountException implements Exception {
  /// Creates the exception.
  const LibraryBackupWrongAccountException();

  @override
  String toString() => 'LibraryBackupWrongAccountException';
}

/// A restore could not check the content credentials of a backed-up video,
/// for example offline on a device that never loaded the trust anchors.
///
/// The restore stops there: anyone can put a manifest in a file, so one that
/// could not be checked is never let in. What it restored before stays, and
/// the same file can be restored again once the check can run.
class LibraryBackupUncheckedException implements Exception {
  /// Creates the exception.
  const LibraryBackupUncheckedException();

  @override
  String toString() => 'LibraryBackupUncheckedException';
}

/// Signs the app's own clips among the given ones that are still without
/// content credentials, and returns the ids of those that could be signed
/// later but are still unsigned, for example offline.
typedef LibraryBackupClipSigner = Future<Set<String>> Function(
  List<DivineVideoClip> clips,
);

/// Signs files the editor rendered on the way to the app's own clips and
/// kept unsigned, each as an edit of its sources, and returns the paths of
/// those that could be signed later but are still unsigned.
typedef LibraryBackupEditStepSigner = Future<Set<String>> Function(
  List<C2paEditStep> steps,
);

/// Signs the photos among the paths that the camera took and that are still
/// unsigned as captures, and returns those that could be signed later but
/// are still unsigned.
typedef LibraryBackupPhotoSigner = Future<Set<String>> Function(
  List<String> paths,
);

/// Whether the video at a path carries a C2PA manifest at all.
typedef LibraryBackupCredentialCheck = Future<bool> Function(String path);

/// Backs up the signed-in account's clip library and drafts, and restores
/// them.
///
/// A clip carries its C2PA provenance two ways: the manifest inside its file,
/// which a byte-for-byte copy keeps, and fields of its library entry
/// (proof, recording hash, edit sources). The backup stores both, so a
/// restored clip can still be signed and verified like the original.
///
/// A backup holds only clips that carry valid credentials, and only drafts
/// whose every clip does: the app's own clips left unsigned are signed first,
/// and every clip is then checked the way a gallery import checks its copy
/// (see [collect]). So is every file the editor can swap in as a clip's
/// video, such as the other direction of a reversed clip: one without valid
/// credentials stays out, and only undoing that edit is lost.
///
/// A backup's key is wrapped with NIP-44 to [ownerPubkey] itself, so only
/// that account's signer opens it, on any device.
class LibraryBackupService {
  /// Creates the service for the library [clipLibrary] and [draftStorage]
  /// hold, with files below [documentsPath], for the account [ownerPubkey]
  /// whose [signer] wraps the keys.
  ///
  /// Without a [verifier] no clip is signed or checked: on a platform that
  /// cannot read C2PA, every clip with its footage is backed up.
  /// [signOwnPhotos] signs the photos the camera took for a green screen,
  /// [signOwnClips] the app's own clips that were left unsigned,
  /// [signEditSteps] the files the editor rendered on the way to them,
  /// [canSign] says whether this build can sign at all, and [hasCredentials]
  /// tells whether a file carries a manifest when the [verifier] cannot
  /// check it, for example offline before it ever loaded its trust anchors.
  LibraryBackupService({
    required ClipLibraryService clipLibrary,
    required DraftStorageService draftStorage,
    required NostrSigner signer,
    required this.ownerPubkey,
    required this.documentsPath,
    ClipProvenanceVerifier? verifier,
    LibraryBackupPhotoSigner? signOwnPhotos,
    LibraryBackupClipSigner? signOwnClips,
    LibraryBackupEditStepSigner? signEditSteps,
    LibraryBackupCredentialCheck? hasCredentials,
    bool canSign = false,
  }) : _clipLibrary = clipLibrary,
       _draftStorage = draftStorage,
       _signer = signer,
       _verifier = verifier,
       _signOwnPhotos = signOwnPhotos,
       _signOwnClips = signOwnClips,
       _signEditSteps = signEditSteps,
       _hasCredentials = hasCredentials,
       _canSign = canSign;

  /// Prefix of the directories below [documentsPath] a restore stages files
  /// in.
  static const String stagingDirectoryPrefix = '.library_restore_';

  /// Draft states a backup carries. A draft being published or already
  /// published is in the feed, and a scheduled one would be published a
  /// second time from the other device.
  static const Set<PublishStatus> backedUpStatuses = {
    PublishStatus.draft,
    PublishStatus.failed,
  };

  /// Fields that describe this device rather than the clip: whether the
  /// recording was saved to this device's gallery, and how often this device
  /// tried to find its lost files.
  static const List<String> _deviceFields = [
    'galleryBackup',
    'assetRecoveryAttempts',
  ];

  /// Fields a restore does not take from the file, because signing trusts
  /// them. Anyone who holds the account's key can edit a backup.
  ///
  /// * A file without a manifest whose hash matches a `recordingSha256` is
  ///   signed as the app's own camera capture, so a restored hash would let
  ///   any video be signed that way.
  /// * An edit is signed as made from a clip's `derivedFrom` (and from a
  ///   stabilization's, boomerang's or loop alignment's `sourceDerivedFrom`),
  ///   so a restored list could pair another creator's signed video with the
  ///   restorer's own capture and take that creator's credit. A baked color
  ///   mask's `signsAsEdit` would rebuild such a list when the layer is put
  ///   back on the timeline.
  ///
  /// A restore only brings back videos and green-screen photos that carry
  /// credentials, so none of them needs signing late, and a restored clip
  /// counts as footage of its own file, as a clip received in a draft does.
  static const List<String> _untrustedFields = [
    'recordingSha256',
    'derivedFrom',
    'sourceDerivedFrom',
    detachedClipBakedChromaKeySignsAsEditKey,
  ];

  final ClipLibraryService _clipLibrary;
  final DraftStorageService _draftStorage;
  final NostrSigner _signer;
  final ClipProvenanceVerifier? _verifier;
  final LibraryBackupPhotoSigner? _signOwnPhotos;
  final LibraryBackupClipSigner? _signOwnClips;
  final LibraryBackupEditStepSigner? _signEditSteps;
  final LibraryBackupCredentialCheck? _hasCredentials;
  final bool _canSign;

  /// Hex public key of the signed-in account every backup belongs to.
  final String ownerPubkey;

  /// The documents directory every backed-up file lives below.
  final String documentsPath;

  /// Everything a backup of this library holds, and the clips and drafts it
  /// leaves out.
  ///
  /// The photos the camera took for a green screen and the app's own clips
  /// that were left unsigned, for example offline, are signed first, in the
  /// library and in the drafts, and so are the files the editor rendered on
  /// the way to them, such as a reversed copy. A clip
  /// then goes into the backup only when it carries valid credentials, and
  /// so does the second camera of a dual-camera take; one whose footage is
  /// gone or that has none is left out with its reason. A
  /// draft goes in only when every clip its timeline holds, in any step of
  /// its editor history, and every clip laid over it does, and keeps
  /// whatever of its other files are still here, as the drafts list would
  /// open it. A cached render whose credentials do not verify is dropped
  /// from the draft, so it is rendered and signed again, and so is a file
  /// the editor could swap in as a clip's video: that edit can then no
  /// longer be undone. A green-screen photo that signing could still reach,
  /// for example once the device is online, leaves the clip or draft that
  /// names it out as [LibraryBackupLeftOutReason.signingUnavailable], so a
  /// later backup keeps its backdrop. Any other green-screen photo without
  /// valid credentials, such as one taken before the camera recorded a proof
  /// for each photo, is taken out of the key that names it, in clips and
  /// drafts alike.
  ///
  /// Throws when the library or the drafts cannot be read.
  Future<LibraryBackupCollection> collect() async {
    final library = await _clipLibrary.getAllClips();
    final unsignedDrafts = await _draftStorage.getDraftsByPublishStatuses(
      backedUpStatuses,
    );
    final footage = [
      for (final clip in [
        for (final clip in library)
          if (_hasVideoFile(clip)) clip,
        for (final draft in unsignedDrafts) ..._clipsOf(draft),
      ])
      // A dual-camera take's second camera is a recording of its own.
      ...[clip, ?clip.secondaryCamera?.clip],
    ];
    final pending = await _signLate(
      [
        ...footage,
        for (final draft in unsignedDrafts) ?draft.finalRenderedClip,
      ],
      photos: {
        for (final clip in library)
          if (_hasVideoFile(clip)) ..._backdropNamesIn(clip.toJson()),
        for (final draft in unsignedDrafts) ..._backdropNamesIn(draft.toJson()),
      }.map(_localPath).toList(),
      steps: [
        for (final clip in footage) ...editStepsOf(clip),
        for (final draft in unsignedDrafts)
          for (final (:clip, :file) in bakedSwapFilesInHistory(
            draft.editorStateHistory,
            documentsPath,
          ))
            ...?editStepOf(clip, file),
      ],
    );
    // Signing writes each new proof onto the library and draft entries.
    final clips = pending == null ? library : await _clipLibrary.getAllClips();
    final drafts = pending == null
        ? unsignedDrafts
        : await _draftStorage.getDraftsByPublishStatuses(backedUpStatuses);
    final categories = await _clipLibrary.getCategories();

    final files = <String, LibraryBackupFile>{};
    final clipRecords = <Map<String, Object?>>[];
    final draftRecords = <Map<String, Object?>>[];
    final leftOut = <LibraryBackupLeftOutClip>[];
    final leftOutDrafts = <LibraryBackupLeftOutDraft>[];
    final check = _CredentialCheck(
      verifier: _verifier,
      hasCredentials: _hasCredentials,
      canSign: _canSign,
      pendingClips: pending?.clips ?? const {},
      pendingFiles: pending?.files ?? const {},
      pendingPhotos: pending?.photos ?? const {},
    );

    for (final clip in clips) {
      final problem = await check.problemOf(clip);
      if (problem != null) {
        leftOut.add(LibraryBackupLeftOutClip(clip, problem));
        continue;
      }
      if (await _namesPendingBackdrop(clip.toJson(), check)) {
        leftOut.add(
          LibraryBackupLeftOutClip(
            clip,
            LibraryBackupLeftOutReason.signingUnavailable,
          ),
        );
        continue;
      }
      final (json, refused) = await _withoutUnprovenFiles(
        clip.toJson(),
        check,
      );
      final kept = refused.isEmpty
          ? clip
          : DivineVideoClip.fromJson(json, documentsPath);
      final clipFiles = _filesOf(json, kept.ownedFilePaths, requireAll: true);
      if (clipFiles == null) {
        leftOut.add(
          LibraryBackupLeftOutClip(
            clip,
            LibraryBackupLeftOutReason.missingFootage,
          ),
        );
        continue;
      }
      clipFiles.removeWhere((_, file) => refused.contains(file.localPath));
      files.addAll(clipFiles);
      clipRecords.add({
        LibraryBackupRecord.type: LibraryBackupRecord.clipType,
        LibraryBackupRecord.clip: json,
        LibraryBackupRecord.categoryId: ?clip.categoryId,
        if (clip.archivedAt case final at?)
          LibraryBackupRecord.archivedAt: at.toUtc().toIso8601String(),
        LibraryBackupRecord.files: clipFiles.keys.toList(),
      });
    }

    for (final unchecked in drafts) {
      final reason = await _firstProblem(_clipsOf(unchecked), check);
      if (reason != null) {
        leftOutDrafts.add(LibraryBackupLeftOutDraft(unchecked, reason));
        continue;
      }
      if (await _namesPendingBackdrop(unchecked.toJson(), check)) {
        leftOutDrafts.add(
          LibraryBackupLeftOutDraft(
            unchecked,
            LibraryBackupLeftOutReason.signingUnavailable,
          ),
        );
        continue;
      }
      final render = unchecked.finalRenderedClip;
      var draft = render != null && await check.problemOf(render) != null
          ? unchecked.copyWith(
              clearFinalRenderedClip: true,
              skipUpdateLastModified: true,
            )
          : unchecked;
      final (json, refused) = await _withoutUnprovenFiles(
        draft.toJson(),
        check,
      );
      if (refused.isNotEmpty) {
        draft = DivineVideoDraft.fromJson(json, documentsPath);
      }
      final draftFiles = _filesOf(
        json,
        _draftOwnedPaths(draft),
        requireAll: false,
      )!..removeWhere((_, file) => refused.contains(file.localPath));
      files.addAll(draftFiles);
      draftRecords.add({
        LibraryBackupRecord.type: LibraryBackupRecord.draftType,
        LibraryBackupRecord.draft: json,
        LibraryBackupRecord.files: draftFiles.keys.toList(),
      });
    }

    final fileList = files.values.toList();
    return LibraryBackupCollection(
      contents: LibraryBackupContents(
        records: [
          {
            LibraryBackupRecord.type: LibraryBackupRecord.summaryType,
            LibraryBackupRecord.clipCount: clipRecords.length,
            LibraryBackupRecord.draftCount: draftRecords.length,
            LibraryBackupRecord.totalBytes: fileList.fold<int>(
              0,
              (sum, file) => sum + file.size,
            ),
          },
          {
            LibraryBackupRecord.type: LibraryBackupRecord.categoriesType,
            LibraryBackupRecord.categories: [
              for (final category in categories)
                {
                  'id': category.id,
                  'name': category.name,
                  'orderIndex': category.orderIndex,
                },
            ],
          },
          ...clipRecords,
          ...draftRecords,
        ],
        files: fileList,
        clipCount: clipRecords.length,
        draftCount: draftRecords.length,
      ),
      leftOut: leftOut,
      leftOutDrafts: leftOutDrafts,
    );
  }

  /// The clips [draft] is made of (see [clipsOfDraft]).
  List<DivineVideoClip> _clipsOf(DivineVideoDraft draft) =>
      clipsOfDraft(draft, documentsPath);

  static bool _hasVideoFile(DivineVideoClip clip) {
    final path = clip.video?.file?.path;
    return path != null && File(path).existsSync();
  }

  /// Whether the serialized clip or draft [json] names a green-screen photo
  /// that is still unsigned but that signing could still reach.
  ///
  /// Taken out of its key, a laid-over clip would play without its backdrop
  /// after a restore, and a later backup could have kept it.
  Future<bool> _namesPendingBackdrop(
    Map<String, dynamic> json,
    _CredentialCheck check,
  ) async {
    for (final name in _backdropNamesIn(json)) {
      final path = _localPath(name);
      if (check.isPendingPhoto(path) && !await check.accepts(path)) {
        return true;
      }
    }
    return false;
  }

  /// [json] without the files the editor can swap in (see
  /// [withoutSwapFiles]) and the green-screen photos (see
  /// [_withoutBackdrops]) that carry no valid credentials, and those files'
  /// paths.
  Future<(Map<String, dynamic>, Set<String>)> _withoutUnprovenFiles(
    Map<String, dynamic> json,
    _CredentialCheck check,
  ) async {
    final refused = <String>{};
    for (final name in {...swapFileNamesIn(json), ..._backdropNamesIn(json)}) {
      final path = _localPath(name);
      if (!await check.accepts(path)) refused.add(path);
    }
    if (refused.isEmpty) return (json, refused);
    Log.info(
      'Leaving out ${refused.length} files the editor could swap in or fill a '
      'green screen with, which carry no valid credentials',
      name: 'LibraryBackupService',
      category: LogCategory.storage,
    );
    bool keep(String name) => !refused.contains(_localPath(name));
    final kept = _withoutBackdrops(withoutSwapFiles(json, keep), keep);
    return (kept! as Map<String, dynamic>, refused);
  }

  /// Fields that hold a green screen, whose `backgroundImage` names the
  /// photo it fills the keyed area with: a clip's key and the one it was
  /// recorded with, a laid-over clip's live key and its baked one.
  static const List<String> _chromaKeyFields = [
    'chromaKey',
    'captureChromaKey',
  ];

  /// The green-screen photos the serialized clip or draft [json] names
  /// anywhere, as it stores them.
  static Set<String> _backdropNamesIn(Object? json) {
    final names = <String>{};
    rewriteJsonMaps(json, (map) {
      for (final field in _chromaKeyFields) {
        if (map[field] case {'backgroundImage': final String name}
            when name.isNotEmpty) {
          names.add(name);
        }
      }
      return null;
    });
    return names;
  }

  /// [json] with each green-screen photo [keep] refuses taken out of the key
  /// that names it, at any depth.
  ///
  /// The key then leaves the area it removes unfilled. A baked key keeps
  /// the photo in its file; only choosing it again is lost.
  static Object? _withoutBackdrops(
    Object? json,
    bool Function(String name) keep,
  ) => rewriteJsonMaps(json, (map) {
    Map<String, dynamic>? copy;
    for (final field in _chromaKeyFields) {
      if (map[field] case final Map<Object?, Object?> key) {
        if (key['backgroundImage'] case final String name when !keep(name)) {
          (copy ??= Map<String, dynamic>.from(map))[field] = {
            ...Map<String, dynamic>.from(key),
            'backgroundImage': null,
          };
        }
      }
    }
    return copy;
  });

  /// Where the file a record stores as [name] lives on this device.
  String _localPath(String name) =>
      p.normalize(p.join(documentsPath, p.basename(name)));

  /// Why the first of [clips] that cannot go into a backup stays out, or
  /// null when all of them can.
  static Future<LibraryBackupLeftOutReason?> _firstProblem(
    List<DivineVideoClip> clips,
    _CredentialCheck check,
  ) async {
    for (final clip in clips) {
      final reason = await check.problemOf(clip);
      if (reason != null) return reason;
    }
    return null;
  }

  /// Signs the camera's unsigned [photos], then the app's own unsigned clips
  /// among [clips], then the edit [steps], whose sources those clips'
  /// recordings and photos may be. Returns the ids of the clips and the paths
  /// of the steps and photos that signing again later can still fix, or null
  /// when nothing was signed because this device or build cannot.
  Future<({Set<String> clips, Set<String> files, Set<String> photos})?>
  _signLate(
    List<DivineVideoClip> clips, {
    required List<String> photos,
    required List<C2paEditStep> steps,
  }) async {
    final sign = _signOwnClips;
    if (_verifier == null || sign == null || !_canSign) return null;
    if (clips.isEmpty && steps.isEmpty && photos.isEmpty) return null;
    var pendingPhotos = const <String>{};
    final signPhotos = _signOwnPhotos;
    if (signPhotos != null && photos.isNotEmpty) {
      try {
        pendingPhotos = await signPhotos(photos);
      } on Exception catch (error, stackTrace) {
        _logSigningFailure(error, stackTrace);
        // Nothing is known about what was signed, so a later backup may help.
        pendingPhotos = photos.toSet();
      }
    }
    Set<String> pendingClips;
    try {
      pendingClips = clips.isEmpty ? const {} : await sign(clips);
    } on Exception catch (error, stackTrace) {
      _logSigningFailure(error, stackTrace);
      // Nothing is known about what was signed, so a later backup may help.
      pendingClips = {for (final clip in clips) clip.id};
    }
    var pendingFiles = const <String>{};
    final signSteps = _signEditSteps;
    if (signSteps != null && steps.isNotEmpty) {
      try {
        // A clip and its undo copies, and split halves, name a file twice.
        pendingFiles = await signSteps([
          ...{for (final step in steps) step.path: step}.values,
        ]);
      } on Exception catch (error, stackTrace) {
        _logSigningFailure(error, stackTrace);
        pendingFiles = {for (final step in steps) step.path};
      }
    }
    return (clips: pendingClips, files: pendingFiles, photos: pendingPhotos);
  }

  static void _logSigningFailure(Exception error, StackTrace stackTrace) =>
      Log.warning(
        'Signing clips for a library backup failed: ${error.runtimeType}',
        name: 'LibraryBackupService',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );

  /// A fresh key for one backup, wrapped for [ownerPubkey].
  ///
  /// Throws [LibraryBackupSignerException] when the signer does not wrap it.
  Future<LibraryBackupKey> newKey() => LibraryBackupKey.generate((key) async {
    final String? wrapped;
    try {
      wrapped = await _signer.nip44Encrypt(ownerPubkey, key);
    } on Exception {
      throw const LibraryBackupSignerException();
    }
    if (wrapped == null || wrapped.isEmpty) {
      throw const LibraryBackupSignerException();
    }
    return wrapped;
  });

  /// The base64 key of the backup [header] opens.
  ///
  /// Throws [LibraryBackupWrongAccountException] for another account's
  /// backup, and [LibraryBackupSignerException] when the signer does not
  /// unwrap the key.
  Future<String> unwrapKey(LibraryBackupHeader header) async {
    if (!header.belongsTo(ownerPubkey)) {
      throw const LibraryBackupWrongAccountException();
    }
    final String? key;
    try {
      key = await _signer.nip44Decrypt(ownerPubkey, header.wrappedKey);
    } on Exception {
      throw const LibraryBackupSignerException();
    }
    if (key == null || key.isEmpty) throw const LibraryBackupSignerException();
    return key;
  }

  /// A new directory path for one restore to stage its files in.
  String newStagingPath() => p.join(
    documentsPath,
    '$stagingDirectoryPrefix${const Uuid().v4()}',
  );

  /// Deletes staging directories a restore that was interrupted left behind.
  Future<void> deleteStaleStaging() =>
      deleteInterruptedStaging(documentsPath: documentsPath);

  /// Removes interrupted restores before startup creates account containers.
  ///
  /// Does not need a signed-in account or a ready signer. Only the exact
  /// reserved UUID names [newStagingPath] creates are disposable; similarly
  /// named directories, ordinary files and symbolic links are kept. Call
  /// before a restore can start, so an active job is never mistaken for debris.
  static Future<void> deleteInterruptedStaging({
    required String documentsPath,
  }) async {
    if (documentsPath.isEmpty) return;
    final documents = Directory(documentsPath);
    final stagingName = RegExp(
      '^${RegExp.escape(stagingDirectoryPrefix)}'
      r'[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    try {
      if (!documents.existsSync()) return;
      await for (final entity in documents.list(followLinks: false)) {
        if (entity is Directory &&
            stagingName.hasMatch(p.basename(entity.path))) {
          await _deleteQuietly(entity);
        }
      }
    } on FileSystemException catch (error) {
      // A storage failure must not prevent the app opening its existing library.
      Log.warning(
        'Could not inspect restore staging: ${error.osError?.errorCode}',
        name: 'LibraryBackupService',
        category: LogCategory.storage,
      );
    }
  }

  /// Restores the clips, drafts and categories of [staged], then deletes its
  /// staging directory.
  ///
  /// Every file a restored clip or draft names gets a new name, and only the
  /// files it names are moved into place, so nothing a backup names reaches a
  /// file already on this device. A clip or draft this device already has is
  /// kept as it is, except that a clip in its trash comes back from there.
  /// One whose video carries no valid content credentials is left out, by
  /// the same check as [collect]: an honest backup holds none, and late
  /// signing must never take a changed file for the app's own recording.
  /// Both are counted in the result. A file the editor could swap in as a
  /// clip's video stays out the same way, with the field that names it,
  /// because exporting the clip after the swap signs it as an edit of the
  /// clip's sources. The other device's recovery draft comes back as an
  /// ordinary draft, under an id that follows from what it holds, so
  /// restoring the same backup again does not add it twice.
  ///
  /// Throws [LibraryBackupUncheckedException] when a video's credentials
  /// cannot be checked, and when the library cannot be written. What was
  /// restored before stays.
  Future<LibraryRestoreResult> restore(StagedLibraryBackup staged) async {
    try {
      final categoryIds = await _restoreCategories(staged.records);
      final files = _RestoredFiles(
        documentsPath: documentsPath,
        staged: staged,
      );
      // A file is checked where it is now: still in staging, or already in
      // place when a record restored before shares it. A check that cannot
      // run stops the restore rather than trusting any manifest: anyone can
      // put one in a file, and cutting off the trust anchors only takes
      // airplane mode.
      final check = _CredentialCheck(
        verifier: _verifier,
        hasCredentials: null,
        refuseUnchecked: true,
        canSign: false,
        pendingClips: const {},
        pendingFiles: const {},
        locate: files.locate,
      );
      var clips = 0;
      var drafts = 0;
      var present = 0;
      var unreadable = 0;
      var unproven = 0;
      for (final record in staged.records) {
        final kind = record[LibraryBackupRecord.type];
        if (kind != LibraryBackupRecord.clipType &&
            kind != LibraryBackupRecord.draftType) {
          continue;
        }
        final outcome = kind == LibraryBackupRecord.clipType
            ? await _restoreClip(record, files, categoryIds, check)
            : await _restoreDraft(record, files, check);
        switch (outcome) {
          case _Outcome.restored:
            kind == LibraryBackupRecord.clipType ? clips++ : drafts++;
          case _Outcome.alreadyPresent:
            present++;
          case _Outcome.unreadable:
            unreadable++;
          case _Outcome.unproven:
            unproven++;
        }
      }
      Log.info(
        'Restored $clips clips and $drafts drafts; skipped $present present, '
        '$unreadable unreadable, $unproven without valid credentials',
        name: 'LibraryBackupService',
        category: LogCategory.storage,
      );
      return LibraryRestoreResult(
        restoredClips: clips,
        restoredDrafts: drafts,
        alreadyPresent: present,
        unreadable: unreadable,
        unproven: unproven,
      );
    } finally {
      await _deleteQuietly(Directory(staged.stagingPath));
    }
  }

  /// The files [json] and [owned] name that are on this device, by archive
  /// path, or `null` when [requireAll] and a file [json] cannot do without
  /// is missing.
  Map<String, LibraryBackupFile>? _filesOf(
    Map<String, dynamic> json,
    Iterable<String?> owned, {
    required bool requireAll,
  }) {
    final found = <String, LibraryBackupFile>{};
    var missingRequired = false;
    rewriteJsonMaps(json, (map) {
      for (final field in localMediaFieldsOf(map)) {
        if (!_addFile(found, _localPathOf(field)) && !field.optional) {
          missingRequired = true;
        }
      }
      return null;
    });
    if (requireAll && missingRequired) return null;
    for (final path in owned) {
      if (path != null && path.isNotEmpty) _addFile(found, path);
    }
    return found;
  }

  /// Where the file [field] names lives on this device.
  String _localPathOf(LocalMediaField field) => field.audio
      ? resolveAudioPath(field.value, documentsPath)
      : p.join(documentsPath, p.basename(field.value));

  /// The files [json] and [owned] name, apart from the [refused] ones: a
  /// file only a part of the record that was dropped named stays out of the
  /// documents directory.
  Set<String> _namedPaths(
    Map<String, dynamic> json,
    Iterable<String?> owned,
    Set<String> refused,
  ) {
    final named = <String?>[...owned];
    rewriteJsonMaps(json, (map) {
      named.addAll(localMediaFieldsOf(map).map(_localPathOf));
      return null;
    });
    return {
      for (final path in named)
        if (path != null && path.isNotEmpty) p.normalize(path),
    }.difference({for (final path in refused) p.normalize(path)});
  }

  /// Adds [localPath] to [found] when it is a file below [documentsPath].
  bool _addFile(Map<String, LibraryBackupFile> found, String localPath) {
    final normalized = p.normalize(localPath);
    if (!p.isWithin(documentsPath, normalized)) return false;
    final archivePath = p.relative(normalized, from: documentsPath);
    if (found.containsKey(archivePath)) return true;
    if (!isValidBackupPath(archivePath)) return false;
    final stat = File(normalized).statSync();
    if (stat.type != FileSystemEntityType.file) return false;
    found[archivePath] = LibraryBackupFile(
      archivePath: archivePath,
      localPath: normalized,
      size: stat.size,
    );
    return true;
  }

  Iterable<String?> _draftOwnedPaths(DivineVideoDraft draft) sync* {
    for (final clip in draft.clips) {
      yield* clip.ownedFilePaths;
    }
    yield* draft.finalRenderedClip?.ownedFilePaths ?? const <String?>[];
    yield draft.customThumbnailPath;
    yield* draft.localAudioFilePaths;
    yield* DetachedClipLayerData.ownedFilePathsInHistory(
      draft.editorStateHistory,
      documentsPath,
    );
  }

  /// Maps each category id of the backup to a category of this account with
  /// the same name, creating the ones it lacks.
  Future<Map<String, String>> _restoreCategories(
    List<Map<String, dynamic>> records,
  ) async {
    final record = records.firstWhere(
      (record) =>
          record[LibraryBackupRecord.type] ==
          LibraryBackupRecord.categoriesType,
      orElse: () => const {},
    );
    final entries = record[LibraryBackupRecord.categories];
    if (entries is! List) return const {};

    final byName = {
      for (final category in await _clipLibrary.getCategories())
        category.name: category.id,
    };
    final sorted = entries.whereType<Map<String, dynamic>>().toList()
      ..sort(
        (a, b) => _intOr(a['orderIndex']).compareTo(_intOr(b['orderIndex'])),
      );
    final ids = <String, String>{};
    for (final entry in sorted) {
      final id = entry['id'];
      final name = ClipCategory.sanitizeName('${entry['name'] ?? ''}');
      if (id is! String || name == null) continue;
      final local =
          byName[name] ?? (await _clipLibrary.createCategory(name))?.id;
      if (local == null) continue;
      byName[name] = local;
      ids[id] = local;
    }
    return ids;
  }

  Future<_Outcome> _restoreClip(
    Map<String, dynamic> record,
    _RestoredFiles files,
    Map<String, String> categoryIds,
    _CredentialCheck check,
  ) async {
    final json = record[LibraryBackupRecord.clip];
    if (json is! Map<String, dynamic>) return _Outcome.unreadable;
    final Map<String, dynamic> restorable;
    final DivineVideoClip clip;
    try {
      restorable = files.rename(_restorable(json));
      clip = DivineVideoClip.fromJson(restorable, documentsPath);
    } catch (e) {
      Log.warning(
        'Skipping a backed-up clip that cannot be read: ${e.runtimeType}',
        name: 'LibraryBackupService',
        category: LogCategory.storage,
      );
      return _Outcome.unreadable;
    }
    if (await _clipLibrary.belongsToAnotherAccount(clip.id)) {
      return _Outcome.alreadyPresent;
    }
    final existing = await _clipLibrary.getClipById(clip.id);
    if (existing != null) {
      // A clip in this device's trash still has its files here.
      return existing.deletedAt != null && await _clipLibrary.restore(clip.id)
          ? _Outcome.restored
          : _Outcome.alreadyPresent;
    }
    if (!files.namesOnlyRestored(clip.ownedFilePaths)) {
      return _unreadableNames('clip');
    }
    if (await check.problemOf(clip) != null) return _Outcome.unproven;
    final (kept, refused) = await _withoutUnprovenFiles(restorable, check);
    final restored = refused.isEmpty
        ? clip
        : DivineVideoClip.fromJson(kept, documentsPath);

    await files.place(_namedPaths(kept, restored.ownedFilePaths, refused));
    await _clipLibrary.saveClip(restored);
    final categoryId = categoryIds[record[LibraryBackupRecord.categoryId]];
    if (categoryId != null) {
      await _clipLibrary.setClipCategory(
        clipId: clip.id,
        categoryId: categoryId,
      );
    }
    if (record[LibraryBackupRecord.archivedAt] is String) {
      await _clipLibrary.setClipArchived(clipId: clip.id, archived: true);
    }
    return _Outcome.restored;
  }

  Future<_Outcome> _restoreDraft(
    Map<String, dynamic> record,
    _RestoredFiles files,
    _CredentialCheck check,
  ) async {
    final json = record[LibraryBackupRecord.draft];
    if (json is! Map<String, dynamic>) return _Outcome.unreadable;
    final id = switch (json['id']) {
      // The recovery draft of this device is its unsaved work, so the other
      // device's comes back as an ordinary draft. An id that follows from
      // what it holds lets restoring the same backup again find it.
      VideoEditorConstants.autoSaveId =>
        'draft_restored_${sha256.convert(utf8.encode(jsonEncode(json)))}',
      final String id when id.isNotEmpty => id,
      _ => null,
    };
    if (id == null) return _Outcome.unreadable;
    if (await _draftStorage.draftExists(id)) return _Outcome.alreadyPresent;
    DivineVideoDraft draft;
    try {
      draft = DivineVideoDraft.fromJson(
        files.rename({..._restorable(json), 'id': id}),
        documentsPath,
      );
    } catch (e) {
      Log.warning(
        'Skipping a backed-up draft that cannot be read: ${e.runtimeType}',
        name: 'LibraryBackupService',
        category: LogCategory.storage,
      );
      return _Outcome.unreadable;
    }
    if (!files.namesOnlyRestored(_draftOwnedPaths(draft))) {
      return _unreadableNames('draft');
    }
    if (await _firstProblem(_clipsOf(draft), check) != null) {
      return _Outcome.unproven;
    }
    // As in [collect]: an unverified render is dropped, so it is rendered
    // and signed again, and so is a file the editor could swap in. Files
    // only they named stay out of the documents directory.
    final render = draft.finalRenderedClip;
    if (render != null && await check.problemOf(render) != null) {
      draft = draft.copyWith(
        clearFinalRenderedClip: true,
        skipUpdateLastModified: true,
      );
    }
    final (kept, refused) = await _withoutUnprovenFiles(draft.toJson(), check);
    if (refused.isNotEmpty) {
      draft = DivineVideoDraft.fromJson(kept, documentsPath);
    }

    await files.place(_namedPaths(kept, _draftOwnedPaths(draft), refused));
    await _draftStorage.saveDraft(draft);
    return _Outcome.restored;
  }

  /// Logs a backed-up [kind] that owns a file it does not name where the
  /// restore renames files, which would let it reach one of this device's.
  static _Outcome _unreadableNames(String kind) {
    Log.warning(
      'Skipping a backed-up $kind that owns a file it does not name',
      name: 'LibraryBackupService',
      category: LogCategory.storage,
    );
    return _Outcome.unreadable;
  }

  /// [json] without [_deviceFields] and [_untrustedFields] at any depth.
  static Map<String, dynamic> _restorable(Map<String, dynamic> json) =>
      rewriteJsonMaps(json, (map) {
            if (!_deviceFields.any(map.containsKey) &&
                !_untrustedFields.any(map.containsKey)) {
              return null;
            }
            final copy = Map<String, dynamic>.from(map);
            _deviceFields.forEach(copy.remove);
            _untrustedFields.forEach(copy.remove);
            return copy;
          })!
          as Map<String, dynamic>;

  static int _intOr(Object? value) => value is int ? value : 0;

  static Future<void> _deleteQuietly(Directory directory) async {
    try {
      if (directory.existsSync()) await directory.delete(recursive: true);
    } on FileSystemException catch (e) {
      Log.warning(
        'Could not delete a restore staging directory: ${e.osError?.errorCode}',
        name: 'LibraryBackupService',
        category: LogCategory.storage,
      );
    }
  }
}

enum _Outcome { restored, alreadyPresent, unreadable, unproven }

/// Checks clips' content credentials for one backup, checking each video
/// file once however many clips and drafts share it.
class _CredentialCheck {
  _CredentialCheck({
    required ClipProvenanceVerifier? verifier,
    required LibraryBackupCredentialCheck? hasCredentials,
    required bool canSign,
    required Set<String> pendingClips,
    required Set<String> pendingFiles,
    Set<String> pendingPhotos = const {},
    bool refuseUnchecked = false,
    String Function(String path) locate = _inPlace,
  }) : _verifier = verifier,
       _hasCredentials = hasCredentials,
       _refuseUnchecked = refuseUnchecked,
       _canSign = canSign,
       _pendingClips = pendingClips,
       _pendingFiles = pendingFiles,
       _pendingPhotos = pendingPhotos,
       _locate = locate;

  final ClipProvenanceVerifier? _verifier;
  final LibraryBackupCredentialCheck? _hasCredentials;
  final bool _canSign;

  /// Whether a check that cannot run throws
  /// [LibraryBackupUncheckedException] instead of looking for a manifest.
  final bool _refuseUnchecked;

  /// Ids of the clips signing could not reach yet.
  final Set<String> _pendingClips;

  /// Paths of the edit steps signing could not reach yet.
  final Set<String> _pendingFiles;

  /// Paths of the green-screen photos signing could not reach yet.
  final Set<String> _pendingPhotos;

  /// Whether signing could not reach the green-screen photo at [path] yet,
  /// but a later backup may.
  bool isPendingPhoto(String path) => _pendingPhotos.contains(path);

  /// Where the video a clip names is read from.
  final String Function(String path) _locate;

  /// Whether each video file carries credentials a backup accepts, by path.
  final Map<String, Future<bool?>> _byPath = {};

  /// Why [clip] cannot go into a backup, or null when it carries valid
  /// credentials or this platform cannot check them.
  ///
  /// A dual-camera take's second camera has to carry them too: the app lays
  /// it over the clip by itself, even in a post made without the editor, and
  /// signs that post as an edit of the clip's sources.
  Future<LibraryBackupLeftOutReason?> problemOf(DivineVideoClip clip) async {
    final verifier = _verifier;
    if (verifier == null) return null;
    final problem = await _problemOfVideo(clip, verifier);
    if (problem != null) return problem;
    final second = clip.secondaryCamera?.clip;
    return second == null ? null : problemOf(second);
  }

  Future<LibraryBackupLeftOutReason?> _problemOfVideo(
    DivineVideoClip clip,
    ClipProvenanceVerifier verifier,
  ) async {
    if (clip.isStopMotion) return LibraryBackupLeftOutReason.stopMotion;
    final named = clip.video?.file?.path;
    if (named == null) return LibraryBackupLeftOutReason.noProof;
    final path = _locate(named);
    if (!File(path).existsSync()) {
      return LibraryBackupLeftOutReason.missingFootage;
    }
    return switch (await (_byPath[path] ??= _accepts(verifier, path))) {
      true => null,
      false => _missingCredentials(clip, named),
      null => LibraryBackupLeftOutReason.notVerified,
    };
  }

  /// Whether the file at [named], a video a clip does not play now or a
  /// green-screen photo, carries valid credentials or this platform cannot
  /// check them.
  Future<bool> accepts(String named) async {
    final verifier = _verifier;
    if (verifier == null) return true;
    final path = _locate(named);
    if (!File(path).existsSync()) return false;
    return await (_byPath[path] ??= _accepts(verifier, path)) ?? false;
  }

  /// Whether the file at [path] carries valid credentials (true), none
  /// (false), or credentials that do not prove a Divine capture (null).
  Future<bool?> _accepts(ClipProvenanceVerifier verifier, String path) async {
    final result = await verifier.verify(path);
    return switch (result.status) {
      ClipProvenanceStatus.verified => true,
      // The check could not run, which says nothing about the clip. A
      // backup of this device's own library still needs to know that the
      // file carries a manifest; a restore lets nothing in unchecked.
      ClipProvenanceStatus.unavailable =>
        _refuseUnchecked
            ? throw const LibraryBackupUncheckedException()
            : await (_hasCredentials?.call(path) ?? Future.value(true)),
      ClipProvenanceStatus.noCredentials => false,
      ClipProvenanceStatus.untrustedSigner ||
      ClipProvenanceStatus.invalid ||
      ClipProvenanceStatus.notCameraCapture => null,
    };
  }

  static String _inPlace(String path) => path;

  LibraryBackupLeftOutReason _missingCredentials(
    DivineVideoClip clip,
    String path,
  ) {
    if (!_canSign) return LibraryBackupLeftOutReason.signingUnsupported;
    if (_pendingClips.contains(clip.id) || _pendingFiles.contains(path)) {
      return LibraryBackupLeftOutReason.signingUnavailable;
    }
    return LibraryBackupLeftOutReason.noProof;
  }
}

/// The files one restore brings back, each under a name of its own.
///
/// A name stored in a backup could be one of this device's files: a restored
/// clip would then own it and delete it with itself, or the app would read
/// what a backup placed there for a file of its own. So every file a
/// restored record names gets a new name, and only the files a restored
/// record names are moved into place. Videos and pictures go into the
/// documents directory and sounds into the audio directory they came from,
/// as the app keeps them. A named file the backup does not carry stays
/// missing under its new name, or is dropped where it is optional.
class _RestoredFiles {
  _RestoredFiles({
    required String documentsPath,
    required StagedLibraryBackup staged,
  }) : _documentsPath = documentsPath,
       _staged = staged;

  final String _documentsPath;
  final StagedLibraryBackup _staged;
  final String _nonce = const Uuid().v4();

  /// The new documents-relative name of each file a record named, by the
  /// archive path it has in the backup.
  final Map<String, String> _names = {};

  /// Every new name given out.
  final Set<String> _given = {};

  /// The archive path of each carried file not moved into place yet, by its
  /// new name.
  final Map<String, String> _waiting = {};

  static final RegExp _plainExtension = RegExp(r'^\.[a-z0-9]{1,10}$');

  /// [json] with every file it names renamed.
  Map<String, dynamic> rename(Map<String, dynamic> json) =>
      rewriteJsonMaps(json, (map) {
            final fields = localMediaFieldsOf(map).toList();
            if (fields.isEmpty) return null;
            final result = Map<String, dynamic>.from(map);
            final retained = <String>[];
            for (final field in fields) {
              final name = _renamed(field);
              if (field.index != null) {
                if (name != null) retained.add(name);
              } else {
                result[field.key] = name;
              }
            }
            if (map['retainedSourcePaths'] is List) {
              result['retainedSourcePaths'] = retained;
            }
            return result;
          })!
          as Map<String, dynamic>;

  /// The new name of the file [field] names, or null when the backup does
  /// not carry it and what names it can do without it.
  String? _renamed(LocalMediaField field) {
    final original = _archivePathOf(field);
    final carried = original != null && _staged.files.contains(original);
    if (!carried && field.optional) return null;
    if (original == null) return _newName(field.value, audio: field.audio);
    return _names.putIfAbsent(original, () {
      final name = _newName(original, audio: field.audio);
      if (carried) _waiting[name] = original;
      return name;
    });
  }

  /// The archive path a backup stores the file [field] names under, or null
  /// when it names no file below the documents directory.
  String? _archivePathOf(LocalMediaField field) {
    // As the clip and draft models load them: a sound below its audio
    // directory, anything else from the documents directory by name.
    if (!field.audio) return p.basename(field.value);
    final local = p.normalize(resolveAudioPath(field.value, _documentsPath));
    return p.isWithin(_documentsPath, local)
        ? p.relative(local, from: _documentsPath)
        : null;
  }

  String _newName(String original, {required bool audio}) {
    final extension = p.extension(original).toLowerCase();
    final name =
        'restored_${_nonce}_${_given.length}'
        '${_plainExtension.hasMatch(extension) ? extension : ''}';
    final relative = audio ? p.join(_audioDirectoryOf(original), name) : name;
    _given.add(relative);
    return relative;
  }

  /// The audio directory the sound at [original] was kept in.
  static String _audioDirectoryOf(String original) =>
      isDraftLocalAudioPath(original) &&
          toPortableAudioPath(original) == original
      ? p.split(original).first
      : extractedClipAudioDirName;

  /// Whether every one of [paths] is a name this restore gave out, so a
  /// restored record owns only files it brought.
  bool namesOnlyRestored(Iterable<String?> paths) => paths.every((path) {
    if (path == null || path.isEmpty) return true;
    final normalized = p.normalize(path);
    return p.isWithin(_documentsPath, normalized) &&
        _given.contains(p.relative(normalized, from: _documentsPath));
  });

  /// Where the file a restored record names at [path] is now: in the
  /// staging directory until a record moved it into place.
  String locate(String path) {
    final normalized = p.normalize(path);
    if (!p.isWithin(_documentsPath, normalized)) return normalized;
    final archivePath = _waiting[p.relative(normalized, from: _documentsPath)];
    return archivePath == null
        ? normalized
        : p.join(_staged.stagingPath, archivePath);
  }

  /// Moves the carried files among [paths] into place under their new names.
  Future<void> place(Iterable<String> paths) async {
    for (final path in paths) {
      if (!p.isWithin(_documentsPath, path)) continue;
      final name = p.relative(path, from: _documentsPath);
      final archivePath = _waiting.remove(name);
      if (archivePath == null) continue;
      final target = File(path);
      // A new name is not taken, but nothing on this device is overwritten.
      if (target.existsSync()) continue;
      await target.parent.create(recursive: true);
      await File(p.join(_staged.stagingPath, archivePath)).rename(target.path);
    }
  }
}
