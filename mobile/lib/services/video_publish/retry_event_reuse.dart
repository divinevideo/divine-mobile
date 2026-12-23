// ABOUTME: Decides whether a publish retry may resend the event its failed
// ABOUTME: attempt already signed, and logs why when it may not.

import 'package:models/models.dart' show NIP71VideoKinds;
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:openvine/utils/proofmode_publishing_helpers.dart';
import 'package:unified_logger/unified_logger.dart';

const _logName = 'VideoEventPublisher';

/// The event [upload]'s failed attempt signed, when a retry may resend it.
///
/// [cached] is the personal-cache copy of [PendingUpload.nostrEventId], or
/// null when the cache does not hold it. Reuse skips signing, and nothing after
/// signing may add or remove the NIP-89 `client` tag (#8173), so an event
/// signed under the other attribution setting is signed afresh (#8176). So is
/// one an earlier app version signed with a PGP proof.
Future<Event?> reusableRetryEvent({
  required PendingUpload upload,
  required Event? cached,
  required int videoKind,
  required String? contentWarning,
}) async {
  final cachedId = upload.nostrEventId;
  if (cachedId == null || cachedId.isEmpty) return null;
  if (cached == null) {
    Log.warning(
      'Stored retry event $cachedId was missing from personal cache',
      name: _logName,
      category: LogCategory.video,
    );
    return null;
  }

  final rejection = await _retryRejection(
    cached,
    upload: upload,
    videoKind: videoKind,
    contentWarning: contentWarning,
  );
  if (rejection != null) {
    Log.info(
      'Discarding cached signed video event ${cached.id}: $rejection; '
      'signing afresh',
      name: _logName,
      category: LogCategory.video,
    );
    return null;
  }
  Log.info(
    'Reusing cached signed video event for retry: ${cached.id}',
    name: _logName,
    category: LogCategory.video,
  );
  return cached;
}

Future<String?> _retryRejection(
  Event cached, {
  required PendingUpload upload,
  required int videoKind,
  required String? contentWarning,
}) async {
  if (cached.kind != videoKind) {
    return 'it was signed as kind ${cached.kind}, not $videoKind';
  }
  if (videoKind == NIP71VideoKinds.addressableNormalVideo) {
    if (cached.pubkey != upload.nostrPubkey ||
        cached.dTagValue != upload.videoId) {
      return 'it was signed for another author or d-tag';
    }
    if (!matchesNormalVideoRetry(
      cached,
      upload: upload,
      contentWarning: contentWarning,
    )) {
      return 'its title, description, hashtags or content warning changed';
    }
  }
  if (hasPgpProof(cached.tags)) return 'it was signed with a PGP proof';
  final wantsTag = await Nip89ClientTag.wantsClientTag(videoKind);
  if (wantsTag != Nip89ClientTag.hasClientTag(cached.tags)) {
    return 'client attribution is now ${wantsTag ? 'on' : 'off'} but it was '
        'signed ${wantsTag ? 'without' : 'with'} the client tag';
  }
  return null;
}
