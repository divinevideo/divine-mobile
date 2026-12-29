// ABOUTME: Gives a finished upload another cover without sending its video
// ABOUTME: again, for a failed post whose creator picked a new one (#12746).

import 'dart:io';

import 'package:unified_logger/unified_logger.dart';
import 'package:upload_repository/src/pending_upload.dart';
import 'package:upload_repository/src/pending_upload_store.dart';
import 'package:upload_repository/src/thumbnail_leg_uploader.dart';
import 'package:upload_repository/src/upload_config.dart';
import 'package:upload_repository/src/upload_ports.dart';
import 'package:upload_repository/src/upload_session_errors.dart';

/// Uploads the frame at [timestamp] of the video of [uploadId] and stores it
/// as the cover of that upload.
///
/// Returns the upload with its new cover, or null when [store] does not hold
/// the upload, also when it was removed while the image was sent.
///
/// Throws a [ThumbnailUploadException] when the image did not reach the
/// server. The stored upload then keeps its old cover and timestamp, so the
/// next attempt sees that the cover still differs.
Future<PendingUpload?> replaceUploadCover(
  String uploadId,
  Duration timestamp, {
  required PendingUploadStore store,
  required ThumbnailLegUploader thumbnailLeg,
  required UploadTelemetry telemetry,
}) async {
  final upload = store.getUpload(uploadId);
  if (upload == null) return null;

  Log.info(
    'Replacing the cover of upload $uploadId with the frame at '
    '${timestamp.inMilliseconds} ms',
    name: 'UploadManager',
    category: LogCategory.video,
  );
  final watch = Stopwatch()..start();
  final leg = await thumbnailLeg.run(
    videoFile: File(upload.localVideoPath),
    nostrPubkey: upload.nostrPubkey,
    upload: upload.copyWith(thumbnailTimestamp: timestamp),
  );
  telemetry(UploadPhases.uploadThumbnail, watch.elapsed);

  final cdnUrl = leg.cdnUrl;
  if (cdnUrl == null) {
    throw leg.failure ??
        const ThumbnailUploadException(
          ThumbnailUploadFailureStage.upload,
          'the thumbnail leg returned no URL',
        );
  }

  final current = store.getUpload(uploadId);
  if (current == null) return null;
  final replaced = current.copyWith(
    thumbnailPath: cdnUrl,
    thumbnailTimestamp: timestamp,
    // Empty rather than null, which would keep the blurhash of the old cover.
    // Publishing computes an empty one from the new frame.
    blurhash: leg.blurhash ?? '',
  );
  await store.update(replaced);
  return replaced;
}
