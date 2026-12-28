// ABOUTME: Imports videos into the local clip library.
// ABOUTME: Copies cached media into documents so saved clip paths survive app restarts.

import 'dart:convert';
import 'dart:io';

import 'package:characters/characters.dart';
import 'package:models/models.dart' as models;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/published_clip_source_resolver.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/utils/clip_swap_files.dart';
import 'package:path/path.dart' as p;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:text_sanitizer/text_sanitizer.dart';
import 'package:unified_logger/unified_logger.dart';

typedef VideoClipDownloader = Future<File?> Function({
  required String url,
  required String cacheKey,
});

typedef VideoClipThumbnailExtractor = Future<VideoClipThumbnail?> Function({
  required String videoPath,
  required Duration targetTimestamp,
});

typedef VideoClipLastFrameExtractor = Future<String?> Function({
  required String videoPath,
  required Duration videoDuration,
});

typedef DocumentsPathProvider = Future<String> Function();
typedef Clock = DateTime Function();

typedef VideoMetadataReader = Future<VideoMetadata> Function(EditorVideo video);

/// Returns the lowercase hex SHA-256 of the file at `filePath`.
typedef FileSha256Hasher = Future<String> Function(String filePath);

class VideoClipThumbnail {
  const VideoClipThumbnail({required this.path, required this.timestamp});

  final String path;
  final Duration timestamp;
}

sealed class VideoClipImportResult {
  const VideoClipImportResult();
}

final class VideoClipImportSuccess extends VideoClipImportResult {
  const VideoClipImportSuccess(this.clip, {this.alreadyInLibrary = false});

  final DivineVideoClip clip;

  /// Whether [clip] was in the library already, so nothing was added.
  final bool alreadyInLibrary;
}

final class VideoClipImportFailure extends VideoClipImportResult {
  const VideoClipImportFailure(this.reason);

  final VideoClipImportFailureReason reason;
}

enum VideoClipImportFailureReason {
  missingVideoUrl,
  unsupportedPlatform,
  downloadFailed,
  copyFailed,

  /// The copied file could not be probed for a duration, so it cannot be
  /// placed on a timeline.
  unreadableVideo,

  /// It could not be determined whether the received file is an already
  /// published post, so it is not known whom to credit.
  sourceLookupFailed,

  /// The received file is not the file of a published Vine post, so nothing
  /// shows where it came from.
  notArchivedVine,

  /// Nothing shows that the published video was shot with the Divine camera:
  /// its file fails the C2PA check and is not an archived Vine.
  noCameraProof,

  /// Whether the published video was shot with the Divine camera could not be
  /// checked, so the import fails closed.
  cameraProofUnknown,

  /// The footage's credited creator does not let others use it as a clip,
  /// either this post or any video of theirs.
  remixBlocked,

  /// Whether the footage's credited creator lets others use it as a clip could
  /// not be read, so the import fails closed.
  remixConsentUnknown,
  saveFailed,
}

/// Thrown when an earlier import could not be checked for its camera proof.
class ImportedClipCheckException implements Exception {
  /// Creates an [ImportedClipCheckException] for [reason].
  const ImportedClipCheckException(this.reason);

  /// Why it could not be told whether the clip may be used.
  final VideoClipImportFailureReason reason;

  @override
  String toString() => 'ImportedClipCheckException: ${reason.name}';
}

class VideoClipImportService {
  VideoClipImportService({
    required ClipLibraryService clipLibraryService,
    required DocumentsPathProvider getDocumentsPath,
    required VideoClipDownloader downloadVideo,
    required VideoClipThumbnailExtractor extractThumbnail,
    required VideoClipLastFrameExtractor extractLastFrame,
    required ClipProvenanceVerifier provenanceVerifier,
    Clock? now,
    VideoMetadataReader? readVideoMetadata,
    FileSha256Hasher? hashFile,
    PublishedClipSourceResolver? publishedSourceResolver,
    RemixConsentRepository? remixConsentRepository,
  }) : _clipLibraryService = clipLibraryService,
       _getDocumentsPath = getDocumentsPath,
       _downloadVideo = downloadVideo,
       _extractThumbnail = extractThumbnail,
       _extractLastFrame = extractLastFrame,
       _provenanceVerifier = provenanceVerifier,
       _now = now ?? DateTime.now,
       _readVideoMetadata =
           readVideoMetadata ?? ProVideoEditor.instance.getMetadata,
       _hashFile = hashFile ?? NativeProofModeService.generateSha256FileHash,
       _publishedSourceResolver = publishedSourceResolver,
       _remixConsentRepository = remixConsentRepository;

  static const _logName = 'VideoClipImportService';

  /// Aspect-ratio threshold at or above which an own video is square-cropped.
  /// Videos meeting this threshold — including landscape videos wider than 1:1
  /// — are intentionally mapped to [models.AspectRatio.square].
  static const double _squareishMinAspectRatio = 0.9;

  final ClipLibraryService _clipLibraryService;
  final DocumentsPathProvider _getDocumentsPath;
  final VideoClipDownloader _downloadVideo;
  final VideoClipThumbnailExtractor _extractThumbnail;
  final VideoClipLastFrameExtractor _extractLastFrame;
  final ClipProvenanceVerifier _provenanceVerifier;
  final Clock _now;
  final VideoMetadataReader _readVideoMetadata;
  final PublishedClipSourceResolver? _publishedSourceResolver;
  final RemixConsentRepository? _remixConsentRepository;
  final FileSha256Hasher _hashFile;

  /// Imports the published [video] into the library, crediting its author.
  ///
  /// Only footage shot with the Divine camera gets in, as for
  /// [importReceivedClip]: the file its creator uploaded must pass the C2PA
  /// check, or be an archived Vine, which was filmed before Divine existed.
  /// Any other video fails with [VideoClipImportFailureReason.noCameraProof],
  /// and one that could not be checked with
  /// [VideoClipImportFailureReason.cameraProofUnknown].
  ///
  /// A checked clip keeps the upload's manifest and a proof record naming it,
  /// so an edit of it is signed with that history as an ingredient.
  ///
  /// The creator's consent is the caller's concern.
  Future<VideoClipImportResult> importToLibrary(
    models.VideoEvent video, {
    String? libraryTitle,
  }) async {
    // The server vouches for an archived Vine, so any copy of it will do.
    // Everything else is judged by its manifest, which only the upload has.
    final isArchivedVine = video.isVerifiedArchive;
    final sourceUrl = isArchivedVine
        ? await video.getPlayableUrl()
        : await video.getOriginalUrl();
    if (sourceUrl == null || sourceUrl.isEmpty) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.missingVideoUrl,
      );
    }

    final documentsPath = await _getDocumentsPath();
    if (documentsPath.isEmpty) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.unsupportedPlatform,
      );
    }

    final downloaded = await _downloadVideo(
      url: sourceUrl,
      // The feed caches a rendition under the plain id.
      cacheKey: isArchivedVine ? video.id : '${video.id}_original',
    );
    if (downloaded == null || !downloaded.existsSync()) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.downloadFailed,
      );
    }

    final proof = isArchivedVine
        ? const _CameraProof.archivedVine()
        : await _cameraProofOf(video, downloaded);
    if (proof.refusal case final refusal?) {
      return VideoClipImportFailure(refusal);
    }

    final importedAt = _now();
    final written = <String>[];

    try {
      final clip = await _clipOfPublishedVideo(
        video,
        source: downloaded,
        c2paManifestId: proof.c2paManifestId,
        documentsPath: documentsPath,
        importedAt: importedAt,
        written: written,
        libraryTitle: libraryTitle,
      );

      await _clipLibraryService.saveClip(clip);
      return VideoClipImportSuccess(clip);
    } on FileSystemException catch (e) {
      Log.warning(
        'Failed to copy video into documents: $e',
        name: _logName,
        category: LogCategory.video,
      );
      await _deleteAllQuietly(written);
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.copyFailed,
      );
    } catch (e) {
      Log.warning(
        'Failed to save video clip: $e',
        name: _logName,
        category: LogCategory.video,
      );
      await _deleteAllQuietly(written);
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.saveFailed,
      );
    }
  }

  /// The clip an earlier [importToLibrary] of [video] left in the library
  /// this service imports into, or null when it holds none that
  /// [importToLibrary] would still let in.
  ///
  /// See [ClipLibraryService.findImportedClipOf] for what counts as one. An
  /// import from before the camera proof was asked for is checked as
  /// [checkImportedClip] does.
  ///
  /// Throws an [ImportedClipCheckException] when that check could not tell,
  /// so the caller does not import the video a second time.
  Future<DivineVideoClip?> findImportedClipOf(models.VideoEvent video) async {
    final clip = await _clipLibraryService.findImportedClipOf(video);
    if (clip == null || video.isVerifiedArchive) return clip;
    return switch (await checkImportedClip(clip)) {
      VideoClipImportSuccess(:final clip) => clip,
      VideoClipImportFailure(
        reason: VideoClipImportFailureReason.noCameraProof,
      ) =>
        null,
      VideoClipImportFailure(:final reason) => throw ImportedClipCheckException(
        reason,
      ),
    };
  }

  /// Whether [clip] was imported before the camera proof was asked for, so
  /// [checkImportedClip] has to look at it before it is used.
  ///
  /// Never on a platform that cannot read a manifest, where the check could
  /// only ever turn a clip away.
  static bool needsCheck(DivineVideoClip clip) =>
      clip.isImportedClip &&
      !clip.importChecked &&
      !_namesManifest(clip.proofManifestJson) &&
      ClipProvenanceVerifier.isSupportedPlatform;

  static bool _namesManifest(String? proofManifestJson) {
    if (proofManifestJson == null) return false;
    try {
      final proof = jsonDecode(proofManifestJson);
      return proof is Map<String, dynamic> &&
          (models.NativeProofData.fromJson(proof).c2paManifestId?.isNotEmpty ??
              false);
    } on Object {
      // An unreadable record proves nothing, so the clip is checked again.
      return false;
    }
  }

  /// Checks an imported [clip] of the library the way [importToLibrary] checks
  /// a video on its way in, and returns the clip to use in its place.
  ///
  /// A clip that needs no check ([needsCheck]) is returned as it is. Earlier
  /// imports often hold a server rendition, which never has a manifest, so a
  /// clip whose own file proves nothing is judged by the file its post was
  /// uploaded with. The clip then plays that file from here on, so an edit of
  /// it can be signed. A pass is saved with the clip, so it is not checked
  /// again.
  ///
  /// Fails with [VideoClipImportFailureReason.noCameraProof] when nothing
  /// shows the footage was shot with the Divine camera, and with any other
  /// reason when that could not be told. Either way the clip stays in the
  /// library unchanged.
  Future<VideoClipImportResult> checkImportedClip(DivineVideoClip clip) async {
    if (!needsCheck(clip)) return VideoClipImportSuccess(clip);

    final result = await _checkEarlierImport(clip);
    if (result case VideoClipImportFailure(:final reason)) {
      Log.warning(
        'The imported clip ${clip.id} cannot be used: ${reason.name}',
        name: _logName,
        category: LogCategory.video,
      );
    }
    return result;
  }

  Future<VideoClipImportResult> _checkEarlierImport(
    DivineVideoClip clip,
  ) async {
    final path = await clip.video?.safeFilePath();
    if (path != null) {
      final provenance = await _provenanceVerifier.verify(
        path,
        unsettledSignerIsUnavailable: true,
      );
      if (provenance.isVerified) {
        return _saveChecked(
          clip.copyWith(
            importChecked: true,
            proofManifestJson: await _proofRecord(
              File(path),
              provenance.activeManifestId,
            ),
          ),
        );
      }
      if (!provenance.isRejected) {
        return const VideoClipImportFailure(
          VideoClipImportFailureReason.cameraProofUnknown,
        );
      }
    }

    final address = clip.sourceAddressableId;
    final models.VideoEvent? post;
    try {
      // The first Vine imports did not note their post, so only their file can
      // tell what they are.
      if (address == null &&
          path != null &&
          await findArchivedVine(File(path)) != null) {
        return await _saveChecked(clip.copyWith(importChecked: true));
      }
      post = address == null
          ? null
          : await _publishedSourceResolver?.findPostAt(address);
    } on PublishedClipSourceLookupException catch (e) {
      Log.warning(
        'Could not look up the post of the imported clip ${clip.id}: $e',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.sourceLookupFailed,
      );
    }
    if (post == null) {
      Log.info(
        address == null
            ? 'The imported clip ${clip.id} names no post'
            : 'The post of the imported clip ${clip.id} is gone',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.noCameraProof,
      );
    }
    if (post.isVerifiedArchive) {
      return _saveChecked(clip.copyWith(importChecked: true));
    }

    final original = await _downloadOriginal(post);
    if (original == null) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.downloadFailed,
      );
    }
    final proof = await _cameraProofOf(post, original);
    if (proof.refusal case final refusal?) {
      return VideoClipImportFailure(refusal);
    }
    // An edited clip plays a file rendered from the import, not the import.
    final isUntouched = clip.derivedFrom == null && clip.swapFiles.isEmpty;
    if (proof.c2paManifestId == null || !isUntouched) {
      return _saveChecked(clip.copyWith(importChecked: true));
    }
    return _swapInOriginal(clip, original, proof.c2paManifestId);
  }

  /// Makes [clip] play a copy of [original], the file its post was uploaded
  /// with. The file it played before stays, since a draft may still use it.
  Future<VideoClipImportResult> _swapInOriginal(
    DivineVideoClip clip,
    File original,
    String? c2paManifestId,
  ) async {
    final File copy;
    try {
      copy = await _copyVideoIntoDocuments(
        original,
        await _getDocumentsPath(),
        '${clip.id}_original',
      );
    } on FileSystemException catch (e) {
      Log.warning(
        'Failed to copy the original of an imported clip: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.copyFailed,
      );
    }
    final duration = (await _probeMetadata(copy))?.duration;
    return _saveChecked(
      clip.copyWith(
        video: EditorVideo.file(copy.path),
        // A split keeps its cut in the duration, so it never gets longer.
        duration:
            duration != null &&
                duration > Duration.zero &&
                duration < clip.duration
            ? duration
            : null,
        importChecked: true,
        proofManifestJson: await _proofRecord(copy, c2paManifestId),
      ),
    );
  }

  /// Saves [clip] with what its check found.
  ///
  /// A failed save does not take the clip away from the user: it is allowed,
  /// and is only checked again next time.
  Future<VideoClipImportResult> _saveChecked(DivineVideoClip clip) async {
    try {
      await _clipLibraryService.saveClip(clip);
    } on Exception catch (e) {
      Log.warning(
        'Failed to save the check of an imported clip: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
    }
    return VideoClipImportSuccess(clip);
  }

  /// The file [video]'s creator uploaded, or null when it cannot be had.
  Future<File?> _downloadOriginal(models.VideoEvent video) async {
    final url = await video.getOriginalUrl();
    if (url == null || url.isEmpty) return null;
    final file = await _downloadVideo(
      url: url,
      // The feed caches a rendition under the plain id.
      cacheKey: '${video.id}_original',
    );
    return file != null && file.existsSync() ? file : null;
  }

  /// The proof record of [file], whose manifest [c2paManifestId] was checked,
  /// or null when it has none.
  Future<String?> _proofRecord(File file, String? c2paManifestId) async =>
      c2paManifestId == null
      ? null
      : jsonEncode(
          models.NativeProofData(
            videoHash: await _hashFile(file.path),
            c2paManifestId: c2paManifestId,
          ).toJson(),
        );

  /// Whether [source], a file of the published [video], was shot with the
  /// Divine camera or is an archived Vine.
  ///
  /// Whether a post is an archived Vine is the server's call, not this app's:
  /// a file without a manifest must be the exact file of a Vine post the
  /// server verifies (see [findArchivedVine]). A file whose manifest fails the
  /// check claims a history it cannot show, so it is not looked up.
  Future<_CameraProof> _cameraProofOf(
    models.VideoEvent video,
    File source,
  ) async {
    final provenance = await _provenanceVerifier.verify(
      source.path,
      unsettledSignerIsUnavailable: true,
    );
    if (provenance.isVerified) {
      return _CameraProof.signed(provenance.activeManifestId);
    }
    if (!provenance.isRejected) {
      return const _CameraProof.refused(
        VideoClipImportFailureReason.cameraProofUnknown,
      );
    }
    if (provenance.status == ClipProvenanceStatus.noCredentials &&
        video.isOriginalVine) {
      try {
        if (await findArchivedVine(source) != null) {
          return const _CameraProof.archivedVine();
        }
      } catch (e) {
        Log.warning(
          'Could not tell whether ${video.id} is an archived Vine: $e',
          name: _logName,
          category: LogCategory.video,
        );
        return const _CameraProof.refused(
          VideoClipImportFailureReason.cameraProofUnknown,
        );
      }
    }
    Log.info(
      'Refused to import ${video.id}: ${provenance.status.name}',
      name: _logName,
      category: LogCategory.video,
    );
    return const _CameraProof.refused(
      VideoClipImportFailureReason.noCameraProof,
    );
  }

  /// Brings an earlier import back into the visible library without copying it.
  ///
  /// Returns the restored clip, or null when its row is no longer stored.
  /// Throws the clip store's exception when the write fails.
  Future<DivineVideoClip?> unarchiveImportedClip(DivineVideoClip clip) async {
    await _clipLibraryService.setClipArchived(clipId: clip.id, archived: false);
    return _clipLibraryService.getClipById(clip.id);
  }

  /// Imports a clip received in a direct message into the library.
  ///
  /// [source] must already have passed the C2PA camera-capture check; the
  /// clip is stored with a proof record naming [c2paManifestId]. Its file
  /// keeps the sender's manifest, so an edit of it is signed with that
  /// history as an ingredient.
  ///
  /// The clip credits [senderPubkey] unless the file turns out to be a post
  /// already published on Divine: a published video is signed as a fresh
  /// capture too, so the check alone cannot tell it from a raw recording.
  /// Then whoever published it is credited, linked to the post. When that
  /// cannot be determined, the import fails with
  /// [VideoClipImportFailureReason.sourceLookupFailed] rather than guess.
  ///
  /// The first credited account, unless it is the library's own or the
  /// sender's, must let others use the footage as a clip, on the published
  /// post itself as well as on its whole account: otherwise the import fails
  /// with
  /// [VideoClipImportFailureReason.remixBlocked], or with
  /// [VideoClipImportFailureReason.remixConsentUnknown] when that cannot be
  /// read, before anything is copied.
  ///
  /// [contributorPubkeys] are the accounts the clip's signed history names as
  /// having recorded or edited it before. Each is credited too, so a clip
  /// passed along a chain of friends credits all of them (#9893), except the
  /// account whose library it goes into.
  ///
  /// [targetAspectRatio] is the crop the sender recorded for. When absent it
  /// is derived from the file: near-square and wider maps to square,
  /// anything narrower to vertical.
  ///
  /// The clip's id is derived from [messageId], so saving the same message
  /// again returns the clip already in the library instead of adding a
  /// duplicate or overwriting edits made to it since, and restores it when it
  /// is in the trash.
  ///
  /// [beforeSave], when given, is awaited just before the clip is saved to
  /// the library, once the lookups, the copy and its frames are done, so the
  /// caller can still refuse: an error it throws fails the import and deletes
  /// the copy and its frames.
  ///
  /// [source] is copied, never moved; the caller still owns it.
  Future<VideoClipImportResult> importReceivedClip({
    required File source,
    required String messageId,
    required String senderPubkey,
    required String c2paManifestId,
    models.AspectRatio? targetAspectRatio,
    List<String> contributorPubkeys = const [],
    Future<void> Function()? beforeSave,
  }) {
    return _importVerifiedClip(
      source: source,
      clipId: _receivedClipIdFor(messageId),
      c2paManifestId: c2paManifestId,
      senderPubkey: senderPubkey,
      targetAspectRatio: targetAspectRatio,
      contributorPubkeys: contributorPubkeys,
      beforeSave: beforeSave,
      importedSource: true,
    );
  }

  /// Returns the archived Vine whose exact file [source] is, or null when it
  /// is none.
  ///
  /// An archived Vine carries no C2PA credential, so a received one is told
  /// apart from other footage without proof by its SHA-256: it must be the
  /// file a Vine post names, and the server must verify that post as an
  /// archived Vine (see [PublishedClipSourceResolver.findArchivedVine]).
  ///
  /// Throws a [PublishedClipSourceLookupException] when the relays or the
  /// verification cannot be asked, and whatever reading [source] throws when
  /// it cannot be read.
  Future<models.VideoEvent?> findArchivedVine(File source) async {
    final resolver = _publishedSourceResolver;
    if (resolver == null) return null;
    return resolver.findArchivedVine(await _hashFile(source.path));
  }

  /// Imports an archived Vine received in a direct message into the library.
  ///
  /// It is added only when [source] is the exact file of a verified Vine
  /// post (see [findArchivedVine]), so it is the same footage adding that
  /// post to clips from the feed brings in, and it is stored the same way:
  /// crediting the viner, linked to the post, without a proof record. Any
  /// other file fails with [VideoClipImportFailureReason.notArchivedVine],
  /// and one that cannot be told with
  /// [VideoClipImportFailureReason.sourceLookupFailed]. A viner other than
  /// the library's own account or [senderPubkey] who blocks remixing refuses
  /// it with
  /// [VideoClipImportFailureReason.remixBlocked], and one whose consent
  /// cannot be read with [VideoClipImportFailureReason.remixConsentUnknown].
  ///
  /// The clip's id is derived from [messageId] and [beforeSave] is awaited
  /// just before the save, both as for [importReceivedClip].
  ///
  /// [source] is copied, never moved; the caller still owns it.
  Future<VideoClipImportResult> importReceivedVine({
    required File source,
    required String messageId,
    required String senderPubkey,
    Future<void> Function()? beforeSave,
  }) async {
    final documentsPath = await _getDocumentsPath();
    if (documentsPath.isEmpty) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.unsupportedPlatform,
      );
    }

    final clipId = _receivedClipIdFor(messageId);
    final existing = await _existingClip(clipId);
    if (existing != null) return existing;

    final models.VideoEvent? vine;
    try {
      vine = await findArchivedVine(source);
    } on PublishedClipSourceLookupException catch (e) {
      Log.warning(
        'Could not tell whether a received clip is an archived Vine: $e',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.sourceLookupFailed,
      );
    } catch (e) {
      Log.warning(
        'Failed to hash received clip: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.copyFailed,
      );
    }
    if (vine == null) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.notArchivedVine,
      );
    }
    final refusal = await _remixRefusal(
      vine.pubkey,
      post: vine,
      senderPubkey: senderPubkey,
    );
    if (refusal != null) return VideoClipImportFailure(refusal);

    final written = <String>[];
    try {
      final clip = await _clipOfPublishedVideo(
        vine,
        source: source,
        documentsPath: documentsPath,
        receivedClipId: clipId,
        importedAt: _now(),
        written: written,
      );
      await beforeSave?.call();
      await _clipLibraryService.saveClip(clip);
      return VideoClipImportSuccess(clip);
    } on FileSystemException catch (e) {
      Log.warning(
        'Failed to copy received Vine into documents: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      await _deleteAllQuietly(written);
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.copyFailed,
      );
    } catch (e) {
      Log.warning(
        'Failed to save received Vine: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      await _deleteAllQuietly(written);
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.saveFailed,
      );
    }
  }

  /// Imports a video picked from the device gallery into the library.
  ///
  /// [source] must already have passed the C2PA camera-capture check, as for
  /// [importReceivedClip]: a clip saved to the gallery keeps its manifest,
  /// so it can come back into the library with the same proof it left with.
  ///
  /// Nobody sent it, so it credits only what its signed history and the
  /// media server say: whoever published it when the file is a post already
  /// published on Divine, and otherwise every account in
  /// [contributorPubkeys]. The account whose library it goes into is never
  /// credited, so its own recording or post comes back without a credit.
  /// When it cannot be told whether the file is a published post, the import
  /// fails with [VideoClipImportFailureReason.sourceLookupFailed].
  ///
  /// A post someone else published needs their consent, as it does for
  /// [importReceivedClip] and with the same failures: saving a post's file
  /// outside the app is no way around their answer.
  ///
  /// Footage the library already holds is not added twice: a clip outside
  /// the trash signed with [c2paManifestId], such as the recording the
  /// gallery copy was saved from or an earlier import of it, is returned with
  /// [VideoClipImportSuccess.alreadyInLibrary] set. The clip's id is derived
  /// from the file's SHA-256 and the library's account, so an earlier import
  /// of the same file into this library that is in the trash is restored
  /// rather than copied again.
  ///
  /// [source] is copied, never moved; the caller still owns it.
  ///
  /// Throws when the library cannot be read to look for that clip, rather
  /// than importing a copy it may already hold.
  Future<VideoClipImportResult> importGalleryClip({
    required File source,
    required String c2paManifestId,
    List<String> contributorPubkeys = const [],
  }) async {
    final String videoHash;
    try {
      videoHash = await _hashFile(source.path);
    } catch (e) {
      Log.warning(
        'Failed to hash gallery clip: $e',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.copyFailed,
      );
    }

    final inLibrary = await _clipSignedAs(c2paManifestId);
    if (inLibrary != null) {
      return VideoClipImportSuccess(inLibrary, alreadyInLibrary: true);
    }

    // Clips share one table across the accounts on this device, so the id
    // names the library too: another account importing the same file gets
    // its own clip instead of finding this one.
    final owner = _clipLibraryService.ownerPubkey;
    return _importVerifiedClip(
      source: source,
      clipId: owner == null
          ? 'gallery_clip_$videoHash'
          : 'gallery_clip_${owner}_$videoHash',
      videoHash: videoHash,
      c2paManifestId: c2paManifestId,
      contributorPubkeys: contributorPubkeys,
    );
  }

  /// Why footage credited to [authorPubkey] may not enter this library, or
  /// null when it may.
  ///
  /// Footage crediting nobody, the library's own account, or [senderPubkey]
  /// — a creator who sent their own footage chose to share it — is never
  /// asked about. Anyone else must let others use [post], the published video
  /// the footage is, as a clip; without a [post] only their account is asked.
  /// A block is [VideoClipImportFailureReason.remixBlocked], and an answer
  /// that could not be read — including no repository at all, or a [post]
  /// missing because of [postLookupFailed] — is
  /// [VideoClipImportFailureReason.remixConsentUnknown].
  Future<VideoClipImportFailureReason?> _remixRefusal(
    String? authorPubkey, {
    models.VideoEvent? post,
    bool postLookupFailed = false,
    String? senderPubkey,
  }) async {
    if (authorPubkey == null) return null;
    final owner = _clipLibraryService.ownerPubkey;
    if (owner != null && pubkeysEqual(authorPubkey, owner)) return null;
    if (senderPubkey != null && pubkeysEqual(authorPubkey, senderPubkey)) {
      return null;
    }

    final repository = _remixConsentRepository;
    final RemixConsent consent;
    if (repository == null) {
      Log.warning(
        'No remix consent repository — refusing the imported clip',
        name: _logName,
        category: LogCategory.video,
      );
      consent = RemixConsent.unknown;
    } else if (post != null) {
      consent = await repository.consentForVideo(post);
    } else if (postLookupFailed) {
      // The post may decline even though the account allows remixes.
      consent = RemixConsent.unknown;
    } else {
      consent = await repository.consentFor(authorPubkey);
    }
    if (consent != RemixConsent.allowed) {
      Log.info(
        'Refused an imported clip crediting ${pubkeyForLogs(authorPubkey)}: '
        'remix consent ${consent.name}',
        name: _logName,
        category: LogCategory.video,
      );
    }
    return switch (consent) {
      RemixConsent.allowed => null,
      RemixConsent.blocked => VideoClipImportFailureReason.remixBlocked,
      RemixConsent.unknown => VideoClipImportFailureReason.remixConsentUnknown,
    };
  }

  /// The library clip outside the trash whose proof names [c2paManifestId],
  /// if any.
  ///
  /// A manifest's label is unique to the signing that wrote it, so a clip
  /// carrying it plays the same signed footage.
  Future<DivineVideoClip?> _clipSignedAs(String c2paManifestId) async {
    for (final clip in await _clipLibraryService.getAllClips()) {
      final proof = clip.proofManifestJson;
      if (proof == null || !proof.contains(c2paManifestId)) continue;
      try {
        final decoded = jsonDecode(proof);
        if (decoded is Map<String, dynamic> &&
            decoded['c2paManifestId'] == c2paManifestId) {
          return clip;
        }
      } on FormatException {
        // A clip with an unreadable proof record names no manifest.
        continue;
      }
    }
    return null;
  }

  /// Copies a clip that passed the C2PA check into the library as [clipId].
  ///
  /// A clip already saved under [clipId] is returned as it is, and one in this
  /// library's trash is restored, since bringing it back is what was asked
  /// for. The first credit goes to whoever published the file when it is a
  /// post already published on Divine, and to [senderPubkey] otherwise; every
  /// other account in [contributorPubkeys] follows. The library's own account
  /// is never credited.
  ///
  /// [videoHash] is [source]'s SHA-256 when the caller already computed it.
  ///
  /// [importedSource] marks the clip as footage someone sent rather than the
  /// device's own coming back (see [DivineVideoClip.importedSource]).
  ///
  /// Footage whose first credit would go to an account other than the
  /// library's or [senderPubkey] is refused, before anything is copied, unless
  /// that account lets others use it as a clip (see [_remixRefusal]).
  Future<VideoClipImportResult> _importVerifiedClip({
    required File source,
    required String clipId,
    required String c2paManifestId,
    required List<String> contributorPubkeys,
    String? senderPubkey,
    String? videoHash,
    models.AspectRatio? targetAspectRatio,
    Future<void> Function()? beforeSave,
    bool importedSource = false,
  }) async {
    final documentsPath = await _getDocumentsPath();
    if (documentsPath.isEmpty) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.unsupportedPlatform,
      );
    }

    final existing = await _existingClip(clipId);
    if (existing != null) return existing;

    final importedAt = _now();

    File? copiedVideo;
    String? thumbnailPath;
    String? ghostFramePath;
    try {
      final hash = videoHash ?? await _hashFile(source.path);
      final PublishedClipSource? published;
      try {
        published = await _publishedSourceResolver?.resolve(hash);
      } on PublishedClipSourceLookupException catch (e) {
        Log.warning(
          'Could not tell whether an imported clip is a published post: $e',
          name: _logName,
          category: LogCategory.video,
        );
        return const VideoClipImportFailure(
          VideoClipImportFailureReason.sourceLookupFailed,
        );
      }

      final post = published?.video;
      // A forwarded post credits whoever published it, linked to the post the
      // way a clip imported from a published video is. Only footage that was
      // never published credits the person who sent it.
      final author = post?.pubkey ?? published?.ownerPubkey ?? senderPubkey;
      final refusal = await _remixRefusal(
        author,
        post: post,
        postLookupFailed: published?.postLookupFailed ?? false,
        senderPubkey: senderPubkey,
      );
      if (refusal != null) return VideoClipImportFailure(refusal);

      await Directory(documentsPath).create(recursive: true);
      copiedVideo = await _copyVideoIntoDocuments(
        source,
        documentsPath,
        clipId,
      );

      final metadata = await _probeMetadata(copiedVideo);
      final duration = metadata?.duration;
      if (duration == null || duration <= Duration.zero) {
        await _deleteQuietly(copiedVideo);
        return const VideoClipImportFailure(
          VideoClipImportFailureReason.unreadableVideo,
        );
      }

      final thumbnail = await _extractThumbnail(
        videoPath: copiedVideo.path,
        targetTimestamp: _thumbnailTimestampFor(duration),
      );
      thumbnailPath = thumbnail?.path;
      ghostFramePath = await _extractLastFrame(
        videoPath: copiedVideo.path,
        videoDuration: duration,
      );

      final actualRatio = _ratioOf(metadata);
      final proof = models.NativeProofData(
        videoHash: hash,
        c2paManifestId: c2paManifestId,
      );
      final owner = _clipLibraryService.ownerPubkey;

      final clip = DivineVideoClip(
        id: clipId,
        video: EditorVideo.file(copiedVideo.path),
        duration: duration,
        recordedAt: importedAt,
        thumbnailPath: thumbnail?.path,
        thumbnailTimestamp: thumbnail?.timestamp,
        originalAspectRatio: actualRatio,
        targetAspectRatio:
            targetAspectRatio ?? _targetAspectRatioForRatio(actualRatio),
        ghostFramePath: ghostFramePath,
        proofManifestJson: jsonEncode(proof.toJson()),
        importedSource: importedSource,
        sourceCredits: [
          if (author != null && author != owner)
            models.ClipSourceCredit(
              authorPubkey: author,
              eventId: post?.id,
              addressableId: post?.addressableId,
              relayUrl: post?.sourceRelay,
            ),
          // Nobody is the source of their own clip.
          for (final pubkey in contributorPubkeys)
            if (pubkey != author && pubkey != owner)
              models.ClipSourceCredit(authorPubkey: pubkey),
        ],
      );

      await beforeSave?.call();
      await _clipLibraryService.saveClip(clip);
      return VideoClipImportSuccess(clip);
    } on FileSystemException catch (e) {
      Log.warning(
        'Failed to copy imported clip into documents: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      await _deleteAllQuietly([
        copiedVideo?.path,
        thumbnailPath,
        ghostFramePath,
      ]);
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.copyFailed,
      );
    } catch (e) {
      Log.warning(
        'Failed to save imported clip: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      await _deleteAllQuietly([
        copiedVideo?.path,
        thumbnailPath,
        ghostFramePath,
      ]);
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.saveFailed,
      );
    }
  }

  /// The outcome for a clip already saved under [clipId], or null when there
  /// is none.
  ///
  /// It is returned as it is, and restored when it is in this library's
  /// trash, since bringing it back is what was asked for.
  Future<VideoClipImportResult?> _existingClip(String clipId) async {
    final existing = await _clipLibraryService.getClipById(clipId);
    if (existing == null) return null;
    // Another account's trash is not this library's to restore.
    if (existing.deletedAt == null ||
        await _clipLibraryService.belongsToAnotherAccount(clipId)) {
      return VideoClipImportSuccess(existing, alreadyInLibrary: true);
    }
    // Saving over a trashed row leaves it in the trash, so the clip would
    // be reported as added while staying out of sight.
    final restored = await _clipLibraryService.restore(clipId);
    final clip = restored
        ? await _clipLibraryService.getClipById(clipId)
        : null;
    // The trash can be emptied or the clip trashed again during import.
    if (clip == null || clip.deletedAt != null) {
      return const VideoClipImportFailure(
        VideoClipImportFailureReason.saveFailed,
      );
    }
    return VideoClipImportSuccess(clip);
  }

  /// Copies [source], the file of the published [video], into
  /// [documentsPath] using a new id or the message's [receivedClipId].
  /// Every file it writes is added to [written], so a failed import
  /// can delete them. A [source] that passed the C2PA check is stored with a
  /// proof record naming its [c2paManifestId].
  Future<DivineVideoClip> _clipOfPublishedVideo(
    models.VideoEvent video, {
    required File source,
    required String documentsPath,
    required DateTime importedAt,
    required List<String> written,
    String? receivedClipId,
    String? libraryTitle,
    String? c2paManifestId,
  }) async {
    await Directory(documentsPath).create(recursive: true);
    final clipId = receivedClipId ?? _clipIdFor(video, importedAt);
    final target = _videoCopyPath(source, documentsPath, clipId);
    // A new import owns only the file it creates. Reserve it before copying
    // so a collision cannot overwrite or later delete a saved clip. Received
    // clips reuse their message's path when the recipient retries the import.
    if (receivedClipId == null) {
      await File(target).create(exclusive: true);
      written.add(target);
    }
    final copiedVideo = await source.copy(target);
    if (receivedClipId != null) written.add(target);

    final metadata = await _probeMetadata(copiedVideo);
    final duration = _durationFor(video, metadata);

    final thumbnail = await _extractThumbnail(
      videoPath: copiedVideo.path,
      targetTimestamp: _thumbnailTimestampFor(duration),
    );
    if (thumbnail != null) written.add(thumbnail.path);
    final ghostFramePath = await _extractLastFrame(
      videoPath: copiedVideo.path,
      videoDuration: duration,
    );
    if (ghostFramePath != null) written.add(ghostFramePath);

    final actualRatio = _resolveAspectRatio(video, metadata);

    return DivineVideoClip(
      id: clipId,
      video: EditorVideo.file(copiedVideo.path),
      libraryTitle: defaultLibraryTitleFor(
        video,
        libraryTitle: libraryTitle,
        fallbackTime: importedAt,
      ),
      duration: duration,
      recordedAt: importedAt,
      thumbnailPath: thumbnail?.path,
      thumbnailTimestamp: thumbnail?.timestamp,
      originalAspectRatio: actualRatio ?? 1,
      targetAspectRatio: _targetAspectRatioFor(video, actualRatio),
      ghostFramePath: ghostFramePath,
      proofManifestJson: await _proofRecord(source, c2paManifestId),
      importedSource: true,
      importChecked: true,
      sourceAuthorPubkey: video.pubkey,
      sourceEventId: video.id,
      sourceAddressableId: video.addressableId,
      sourceRelayHint: video.sourceRelay,
    );
  }

  static String defaultLibraryTitleFor(
    models.VideoEvent video, {
    String? libraryTitle,
    DateTime? fallbackTime,
  }) {
    final explicit = _normalizedTitle(libraryTitle);
    if (explicit != null) return explicit;

    final title = _normalizedTitle(video.displayTitle);
    if (title != null) return title;

    final description = _normalizedTitle(video.displayContent);
    if (description != null) return description;

    final subtitle = _subtitleTitle(video.textTrackContent);
    if (subtitle != null) return subtitle;

    return _fallbackTitle(fallbackTime ?? DateTime.now());
  }

  static String? _subtitleTitle(String? textTrackContent) {
    if (textTrackContent == null || textTrackContent.trim().isEmpty) {
      return null;
    }
    final cues = SubtitleService.parseVtt(textTrackContent);
    for (final cue in cues) {
      final text = _normalizedTitle(cue.text);
      if (text != null) return text;
    }
    return null;
  }

  /// Caps an imported clip title, counting grapheme clusters rather than
  /// UTF-16 code units.
  ///
  /// Cutting by code unit splits a surrogate pair whenever the limit lands
  /// mid-emoji, leaving a lone surrogate that later throws
  /// `Invalid argument(s): string is not well-formed UTF-16` out of the text
  /// renderer — i.e. it makes us the source of the malformed text rather than
  /// the relay. Grapheme-cluster truncation also keeps combining marks
  /// attached to their base character.
  ///
  /// The incoming value is sanitized as well, because `_subtitleTitle` feeds
  /// this from `VideoEvent.textTrackContent` — the one source here that no
  /// model-level display boundary covers, since `SubtitleService.parseVtt`
  /// carries a relay-served cue through verbatim.
  static String? _normalizedTitle(String? value) {
    final trimmed = sanitizeUtf16OrNull(
      value,
    )?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final graphemes = trimmed.characters;
    if (graphemes.length <= 80) return trimmed;
    return '${graphemes.take(77).toString().trimRight()}...';
  }

  static String _fallbackTitle(DateTime time) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = time.toLocal();
    final month = months[local.month - 1];
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final marker = local.hour >= 12 ? 'PM' : 'AM';
    return 'Clip $month ${local.day}, $hour12:$minute $marker';
  }

  // The source can be a kept video DM, named after its account and message,
  // and the copy is named after the message, so a failure is logged by kind
  // only: an error's text can quote either path.
  static String _failureKind(Object error) => error is FileSystemException
      ? '${error.runtimeType} (OS code: ${error.osError?.errorCode})'
      : '${error.runtimeType}';

  Future<File> _copyVideoIntoDocuments(
    File source,
    String documentsPath,
    String clipId,
  ) => source.copy(_videoCopyPath(source, documentsPath, clipId));

  String _videoCopyPath(File source, String documentsPath, String clipId) {
    final sourceExtension = p.extension(source.path);
    final extension = sourceExtension.isEmpty ? '.mp4' : sourceExtension;
    return p.join(documentsPath, '$clipId$extension');
  }

  /// The id of the clip added from the received video DM [messageId].
  static String _receivedClipIdFor(String messageId) =>
      '${DivineVideoClip.receivedDmClipIdPrefix}'
      '${messageId.replaceAll(RegExp('[^a-zA-Z0-9]'), '')}';

  String _clipIdFor(models.VideoEvent video, DateTime importedAt) {
    final safeStableId = video.stableId.replaceAll(
      RegExp('[^a-zA-Z0-9_-]'),
      '_',
    );
    final prefix = video.isOriginalVine ? 'classic_vine' : 'video';
    return '${prefix}_${safeStableId}_${importedAt.microsecondsSinceEpoch}';
  }

  /// Resolves the clip's duration, preferring the measured file over the
  /// event's `duration` tag.
  ///
  /// The tag cannot be trusted: every Vine archive import advertises a
  /// hardcoded `duration 6` regardless of the real length, which measures
  /// anywhere from 5.201s to 6.548s. The value becomes the export's segment
  /// end, so a wrong one truncates the clip, and on Android — which has no
  /// track-end trim — leaves custom audio playing past the last video frame,
  /// freezing it until the loop restarts (#7920).
  Duration _durationFor(models.VideoEvent video, VideoMetadata? metadata) {
    final measured = metadata?.duration;
    if (measured != null && measured > Duration.zero) return measured;

    final seconds = video.duration;
    if (seconds != null && seconds > 0) {
      return Duration(seconds: seconds);
    }
    return const Duration(seconds: 6);
  }

  /// Probes the copied file once for the duration and resolution the import
  /// needs.
  ///
  /// Returns `null` when the probe fails, leaving both to the event's own
  /// `duration` and `dim` tags — and to their defaults when it carries
  /// neither.
  Future<VideoMetadata?> _probeMetadata(File copiedVideo) async {
    try {
      return await _readVideoMetadata(EditorVideo.file(copiedVideo.path));
    } catch (e) {
      Log.warning(
        'Failed to read video metadata: ${_failureKind(e)}',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }
  }

  Duration _thumbnailTimestampFor(Duration duration) {
    const preferred = Duration(milliseconds: 210);
    final half = Duration(milliseconds: duration.inMilliseconds ~/ 2);
    return half < preferred ? half : preferred;
  }

  /// Display aspect ratio of a probed file, or null when it has no size.
  double? _ratioOf(VideoMetadata? metadata) {
    if (metadata == null) return null;
    final width = metadata.resolution.width;
    final height = metadata.resolution.height;
    if (width <= 0 || height <= 0) return null;
    // ProVideoEditor reports display dimensions with rotation applied.
    return width / height;
  }

  models.AspectRatio _targetAspectRatioForRatio(double? actualRatio) {
    if (actualRatio != null && actualRatio >= _squareishMinAspectRatio) {
      return models.AspectRatio.square;
    }
    return models.AspectRatio.vertical;
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // Best effort: the library's orphan sweep reclaims a leftover copy.
    }
  }

  /// Deletes what an import that failed had written, the files at [paths].
  Future<void> _deleteAllQuietly(List<String?> paths) async {
    for (final path in paths) {
      if (path != null) await _deleteQuietly(File(path));
    }
  }

  double? _aspectRatioFor(models.VideoEvent video) {
    final dimensions = video.dimensions;
    if (dimensions == null || dimensions.isEmpty) return null;

    final match = RegExp(r'^(\d+)x(\d+)$').firstMatch(dimensions);
    if (match == null) return null;

    final width = int.tryParse(match.group(1)!);
    final height = int.tryParse(match.group(2)!);
    if (width == null || height == null || height == 0) return null;

    return width / height;
  }

  /// Resolves the real aspect ratio of the source video.
  ///
  /// Prefers the dimensions advertised in the Nostr event, falling back to the
  /// probed [metadata] when the event has no usable `dim` tag (common for own
  /// uploads that bypass the transcoding pipeline).
  double? _resolveAspectRatio(
    models.VideoEvent video,
    VideoMetadata? metadata,
  ) {
    return _aspectRatioFor(video) ?? _ratioOf(metadata);
  }

  /// Determines the target crop aspect ratio for the editor.
  ///
  /// Classic Vines are always 1:1 square originals.
  /// Own videos use [actualRatio]: ratios >= [_squareishMinAspectRatio]
  /// (including landscape videos wider than 1:1) intentionally map to square.
  /// Everything narrower maps to 9:16. Falls back to 9:16 when the ratio is
  /// unknown, matching the default capture orientation.
  models.AspectRatio _targetAspectRatioFor(
    models.VideoEvent video,
    double? actualRatio,
  ) {
    if (video.isOriginalVine) return models.AspectRatio.square;
    return _targetAspectRatioForRatio(actualRatio);
  }
}

/// What [VideoClipImportService] found out about where a published video's
/// file came from.
class _CameraProof {
  /// Shot with the Divine camera, as the manifest [c2paManifestId] shows.
  const _CameraProof.signed(this.c2paManifestId) : refusal = null;

  /// The file of an archived Vine, which carries no manifest.
  const _CameraProof.archivedVine() : refusal = null, c2paManifestId = null;

  /// Neither, or it could not be told; [refusal] says which.
  const _CameraProof.refused(VideoClipImportFailureReason this.refusal)
    : c2paManifestId = null;

  /// Why the file may not enter the library, or null when it may.
  final VideoClipImportFailureReason? refusal;

  /// The manifest that proves it, when there is one.
  final String? c2paManifestId;
}
