// ABOUTME: Maps a publish failure to the PublishErrorKind the UI localizes,
// ABOUTME: by its type for deliberate refusals and a full phone, else by text.

import 'package:db_client/db_client.dart' show indicatesFullStorage;
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/repositories/private_videos_repository.dart'
    show PrivateVideoException, PrivateVideoFailure;
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart'
    show DraftOverlayRestoreException;
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/utils/disk_full_error.dart';
import 'package:rsvp_repository/rsvp_repository.dart'
    show RsvpRestrictedException;

/// Maps a typed publish refusal, or a phone without storage left, to its
/// [PublishErrorKind], or null when [e] is neither.
///
/// These are not transport failures, so they are matched on type and must be
/// consulted *before* [classifyPublishErrorMessage].
///
/// The precedence is load-bearing: a refusal's message interpolates a
/// 64-character hex Nostr id, and hex digits include every digit the
/// matcher reads as an HTTP status — `404` becomes `serverNotFound`, `500`
/// `serverInternalError`, `502` and `503` `serverDown`, `401`
/// `notSignedIn`, `403` `forbidden`, `413` `fileTooLarge`, `429`
/// `rateLimited`. Roughly one id in nine hits one of them, and
/// `serverNotFound` even names the Blossom host in the copy. The container id
/// in an iOS file path does the same to a full phone.
PublishErrorKind? classifyPublishErrorObject(Object? e) {
  if (e is AccountRestrictedPublishException) {
    return PublishErrorKind.accountRestricted;
  }
  if (e is AudioReuseNotPermittedException) {
    return PublishErrorKind.audioReuseNotPermitted;
  }
  if (e is RsvpRestrictedException) {
    return PublishErrorKind.rsvpStickerRestricted;
  }
  if (e is DraftOverlayRestoreException) {
    // The draft has to be opened in the editor; a plain retry reads the
    // same history again.
    return PublishErrorKind.overlaysUnavailable;
  }
  if (e is ScheduledSignatureTimestampException) {
    // The media is up and the event is signed for the wrong moment: not a
    // transport failure, and not something a plain retry fixes. The user
    // picks another time or posts now (#3538).
    return PublishErrorKind.scheduleRejected;
  }
  if (e is PrivateVideoException) {
    return e.failure == PrivateVideoFailure.limitReached
        ? PublishErrorKind.privateLimitReached
        : PublishErrorKind.nostrPublishFailed;
  }
  if (e != null && (isDiskFullFileSystemError(e) || indicatesFullStorage(e))) {
    return PublishErrorKind.lowStorage;
  }
  return null;
}

/// Maps a technical error string to a stable [PublishErrorKind], or null
/// when no known category matches.
///
/// Handles both raw exception text and the upload manager's already-rendered
/// user-friendly sentences (e.g. "No internet connection. …"), so a failure
/// surfaced through [UploadManager] re-localizes instead of being passed
/// through as English `rawFallback`.
///
/// The upload-manager sentence substrings must stay in sync with
/// [UploadProgressReporter.userFriendlyErrorMessage]; the drift guard in
/// `publish_error_classification_test.dart` fails loudly if that copy
/// changes.
PublishErrorKind? classifyPublishErrorMessage(String error) {
  final errorString = error.toLowerCase();

  // Network / connectivity
  if (errorString.contains('socketexception') ||
      errorString.contains('network is unreachable') ||
      errorString.contains('no address associated') ||
      errorString.contains('failed host lookup') ||
      errorString.contains('no internet connection')) {
    return PublishErrorKind.noInternet;
  }
  if (errorString.contains('connection refused') ||
      errorString.contains('connection reset') ||
      errorString.contains('connection closed') ||
      errorString.contains('network error') ||
      errorString.contains('could not reach')) {
    return PublishErrorKind.serverUnreachable;
  }
  if (errorString.contains('session expired') ||
      errorString.contains('session is no longer available')) {
    return PublishErrorKind.uploadSessionExpired;
  }
  if (errorString.contains('timeout') || errorString.contains('timed out')) {
    return PublishErrorKind.timeout;
  }

  // TLS / certificate
  if (errorString.contains('certificate') ||
      errorString.contains('handshake') ||
      errorString.contains('ssl') ||
      errorString.contains('tls')) {
    return PublishErrorKind.tls;
  }

  // Server errors
  if (errorString.contains('404') || errorString.contains('not_found')) {
    return PublishErrorKind.serverNotFound;
  }
  if (errorString.contains('413') ||
      errorString.contains('payload too large') ||
      errorString.contains('too large')) {
    return PublishErrorKind.fileTooLarge;
  }
  if (errorString.contains('429') ||
      errorString.contains('too many uploads') ||
      errorString.contains('rate limit')) {
    return PublishErrorKind.rateLimited;
  }
  if (errorString.contains('500') ||
      errorString.contains('internal server error') ||
      errorString.contains('server encountered an error')) {
    return PublishErrorKind.serverInternalError;
  }
  if (errorString.contains('502') ||
      errorString.contains('503') ||
      errorString.contains('bad gateway') ||
      errorString.contains('service unavailable') ||
      errorString.contains('temporarily unavailable')) {
    return PublishErrorKind.serverDown;
  }

  // Auth / permissions
  if (errorString.contains('not authenticated') ||
      errorString.contains('unauthorized') ||
      errorString.contains('authentication failed') ||
      errorString.contains('401')) {
    return PublishErrorKind.notSignedIn;
  }
  if (errorString.contains('403') || errorString.contains('forbidden')) {
    return PublishErrorKind.forbidden;
  }
  if (errorString.contains('permission denied') ||
      errorString.contains('permission_denied')) {
    return PublishErrorKind.permissionDenied;
  }

  // Local file / device resources
  if (errorString.contains('no such file') ||
      errorString.contains('file not found') ||
      errorString.contains('pathnotfoundexception')) {
    return PublishErrorKind.fileNotFound;
  }
  if (errorString.contains('storage') ||
      errorString.contains('no space') ||
      errorString.contains('disk full')) {
    return PublishErrorKind.lowStorage;
  }
  if (errorString.contains('not enough memory') ||
      errorString.contains('out of memory') ||
      errorString.contains('outofmemory')) {
    return PublishErrorKind.outOfMemory;
  }

  if (errorString.contains('thumbnail upload failed')) {
    return PublishErrorKind.thumbnailFailed;
  }

  // Nostr event publish
  if (errorString.contains('failed to publish nostr event') ||
      errorString.contains('relay')) {
    return PublishErrorKind.nostrPublishFailed;
  }

  // Upload-manager generic fallbacks (CLIENT_ERROR / default UNKNOWN) —
  // localize as generic rather than passing the English sentence through.
  if (errorString.contains('upload request failed') ||
      errorString.contains('upload failed. please check')) {
    return PublishErrorKind.generic;
  }

  return null;
}
