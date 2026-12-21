import 'dart:io';

import 'package:models/models.dart' show NIP71VideoKinds, divineVideoShareUrl;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish_format.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// Why a confirmed recap was not posted.
enum YearInReviewPublishFailure {
  invalidMetadata,
  uploadNotReady,
  notConfirmed,
}

/// An upload or post outcome that stopped a confirmed recap.
final class YearInReviewPublishException implements Exception {
  const YearInReviewPublishException(this.reason);

  final YearInReviewPublishFailure reason;

  @override
  String toString() => 'YearInReviewPublishException(${reason.name})';
}

/// Metadata needed to upload a rendered recap.
typedef YearInReviewMediaMetadata = ({
  Duration duration,
  int width,
  int height,
});

/// Publishes an already-rendered recap using the app's authenticated video
/// pipeline. The user must confirm the post before calling [publish].
class YearInReviewPublisher {
  YearInReviewPublisher({
    required UploadManager uploadManager,
    required VideoEventPublisher eventPublisher,
    required AuthService authService,
    Future<YearInReviewMediaMetadata> Function(File file)? readMetadata,
  }) : _uploadManager = uploadManager,
       _eventPublisher = eventPublisher,
       _authService = authService,
       _readMetadata = readMetadata ?? _probe;

  final UploadManager _uploadManager;
  final VideoEventPublisher _eventPublisher;
  final AuthService _authService;
  final Future<YearInReviewMediaMetadata> Function(File file) _readMetadata;

  /// Publishes [file] under its recap owner's identity and returns its link.
  ///
  /// Caller-owned [file] stays available for retries and device sharing.
  /// [contentWarnings] must include the warnings on the source clips.
  ///
  /// [checkSounds] runs after the upload and right before the post goes out,
  /// and stops it by throwing.
  ///
  /// Throws:
  ///
  /// * [VideoPublishIdentityException] when [ownerPubkey] is no longer the
  ///   active account.
  /// * [YearInReviewPublishException] when the file, upload or post does not
  ///   complete.
  Future<Uri> publish({
    required File file,
    required String ownerPubkey,
    required String title,
    required String caption,
    required Future<void> Function() checkSounds,
    String? proofManifestJson,
    Iterable<String> contentWarnings = const [],
    void Function(double)? onProgress,
  }) async {
    _requireOwner(ownerPubkey);

    final warnings = contentWarnings
        .map((warning) => warning.trim())
        .where((warning) => warning.isNotEmpty)
        .toSet()
        .join(',');
    final existing = _uploadManager.findReusableUpload(file.path);
    final PendingUpload? upload;
    if (existing != null &&
        existing.nostrPubkey == ownerPubkey &&
        existing.hashtags?.contains(yearInReviewVideoHashtag) == true &&
        (existing.status == UploadStatus.readyToPublish ||
            (existing.canRetry && existing.resumableSession != null))) {
      if (existing.status == UploadStatus.readyToPublish) {
        upload = existing;
      } else {
        await _uploadManager.retryUpload(existing.id);
        upload = _uploadManager.getUpload(existing.id);
      }
    } else {
      final (:duration, :width, :height) = await _readMetadata(file);
      if (duration <= Duration.zero || width <= 0 || height <= 0) {
        throw const YearInReviewPublishException(.invalidMetadata);
      }
      _requireOwner(ownerPubkey);
      upload = await _uploadManager.startUpload(
        videoFile: file,
        nostrPubkey: ownerPubkey,
        onProgress: onProgress,
        title: title,
        description: caption,
        hashtags: const [yearInReviewVideoHashtag],
        videoWidth: width,
        videoHeight: height,
        videoDuration: duration,
        proofManifestJson: proofManifestJson,
      );
    }

    _requireOwner(ownerPubkey);
    final stableId = upload?.videoId;
    final thumbnail = Uri.tryParse(upload?.thumbnailPath ?? '');
    if (upload == null ||
        upload.nostrPubkey != ownerPubkey ||
        upload.hashtags?.contains(yearInReviewVideoHashtag) != true ||
        upload.status != UploadStatus.readyToPublish ||
        stableId == null ||
        stableId.isEmpty ||
        thumbnail == null ||
        thumbnail.host.isEmpty ||
        (thumbnail.scheme != 'https' && thumbnail.scheme != 'http')) {
      throw const YearInReviewPublishException(.uploadNotReady);
    }

    await checkSounds();
    _requireOwner(ownerPubkey);
    Event? publishedEvent;
    final published = await _eventPublisher.publishVideoEvent(
      upload: upload,
      allowVideoReuse: false,
      videoKind: NIP71VideoKinds.addressableNormalVideo,
      title: title,
      description: caption,
      hashtags: const [yearInReviewVideoHashtag],
      contentWarning: warnings.isEmpty ? null : warnings,
      onPublishedEvent: (event) => publishedEvent = event,
    );
    final event = publishedEvent;
    if (!published ||
        event == null ||
        event.pubkey != ownerPubkey ||
        event.kind != NIP71VideoKinds.addressableNormalVideo) {
      throw const YearInReviewPublishException(.notConfirmed);
    }

    return Uri.parse(
      divineVideoShareUrl(
        stableId,
        kind: event.kind,
        authorPubkey: event.pubkey,
      ),
    );
  }

  void _requireOwner(String ownerPubkey) {
    if (!_authService.isAuthenticated ||
        ownerPubkey.isEmpty ||
        _authService.currentPublicKeyHex != ownerPubkey) {
      throw const VideoPublishIdentityException.inactiveOwner();
    }
  }

  static Future<YearInReviewMediaMetadata> _probe(File file) async {
    final metadata = await ProVideoEditor.instance.getMetadata(
      EditorVideo.file(file.path),
    );
    return (
      duration: metadata.duration,
      width: metadata.resolution.width.round(),
      height: metadata.resolution.height.round(),
    );
  }
}
