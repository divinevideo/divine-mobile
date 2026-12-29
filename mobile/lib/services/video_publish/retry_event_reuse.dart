// ABOUTME: Decides whether a publish retry may resend the event its failed
// ABOUTME: attempt already signed, and logs why when it may not.

import 'package:collection/collection.dart';
import 'package:models/models.dart' show VideoStickerKind, VideoStickerRegion;
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:openvine/utils/proofmode_publishing_helpers.dart';
import 'package:unified_logger/unified_logger.dart';

const _logName = 'VideoEventPublisher';

/// Tags that describe the uploaded files, the device and the signing, so they
/// may differ between two attempts at a post nobody changed. A tag that is not
/// listed here counts as a detail of the post, and a change to it signs the
/// video afresh. So does another cover, the one part of `imeta` the creator
/// picks (see [_coverOf]).
const _appStampedTags = {
  'published_at',
  'version',
  'client',
  'imeta',
  'c2pa_manifest_id',
  'verification',
  'proofmode',
  'device_attestation',
  'identity_binding',
  'identity_portable',
  'identity_verifier',
};

/// How far the expiry of a signed video may be from the one a retry asks for.
/// Every attempt counts the lifetime from its own start, so a video posted
/// again much later is signed afresh to live as long as Post details says.
const _expiryTolerance = Duration(hours: 1);

const _tagEquality = ListEquality<String>();
const _tagsEquality = ListEquality<List<String>>(_tagEquality);

/// [event] when it is the video of [upload], signed as [kind] by an earlier
/// attempt, or null. A video signed now has to replace that one on every relay
/// that already took it.
Event? signedVideoOf(PendingUpload upload, Event? event, {required int kind}) =>
    event != null &&
        event.kind == kind &&
        event.pubkey == upload.nostrPubkey &&
        event.dTagValue == upload.videoId
    ? event
    : null;

/// The event [upload]'s failed attempt signed, when a retry may resend it.
///
/// [cached] is the personal-cache copy of [PendingUpload.nostrEventId], or
/// null when the cache does not hold it. [tags], [content] and
/// [allowAudioReuse] are what the retry would sign, before the steps that
/// publish a sound, poll or calendar event and add the ProofMode tags: the
/// creator may have changed the post since, and a video that says something
/// else is signed afresh (#12434). [soundCreditChanged] tells the same of the
/// sound the video shares, whose credit is not on the video itself.
///
/// Reuse skips signing, and nothing after signing may add or remove the NIP-89
/// `client` tag (#8173), so an event signed under the other attribution
/// setting is signed afresh (#8176). So is one an earlier app version signed
/// with a PGP proof.
Future<Event?> reusableRetryEvent({
  required PendingUpload upload,
  required Event? cached,
  required int videoKind,
  required List<List<String>> tags,
  required String content,
  required bool allowAudioReuse,
  required bool soundCreditChanged,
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
    tags: [
      ...tags,
      audioReuseTag(allowed: allowAudioReuse),
    ],
    content: content,
    soundCreditChanged: soundCreditChanged,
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
  required List<List<String>> tags,
  required String content,
  required bool soundCreditChanged,
}) async {
  if (cached.kind != videoKind) {
    return 'it was signed as kind ${cached.kind}, not $videoKind';
  }
  if (signedVideoOf(upload, cached, kind: videoKind) == null) {
    return 'it was signed for another author or d-tag';
  }
  if (hasPgpProof(cached.tags)) return 'it was signed with a PGP proof';
  final changed = [
    if (cached.content != content) 'content',
    ..._changedTags(signed: cached.tags, wanted: tags),
    if (_coverOf(cached.tags) != _coverOf(tags)) 'cover',
    if (soundCreditChanged) 'sound credit',
  ];
  if (changed.isNotEmpty) return 'its ${changed.join(', ')} changed';
  final wantsTag = await Nip89ClientTag.wantsClientTag(videoKind);
  if (wantsTag != Nip89ClientTag.hasClientTag(cached.tags)) {
    return 'client attribution is now ${wantsTag ? 'on' : 'off'} but it was '
        'signed ${wantsTag ? 'without' : 'with'} the client tag';
  }
  return null;
}

/// The names of the tags whose values in [signed] are not the ones in
/// [wanted].
List<String> _changedTags({
  required List<List<String>> signed,
  required List<List<String>> wanted,
}) {
  final before = groupBy(
    signed.where(
      (tag) =>
          _isDetail(tag) &&
          (!_comesFromLookup(tag) ||
              wanted.any((other) => _tagEquality.equals(tag, other))),
    ),
    (tag) => tag.first,
  );
  final after = groupBy(wanted.where(_isDetail), (tag) => tag.first);
  return [
    for (final name in {...before.keys, ...after.keys})
      if (!_tagsEquality.equals(before[name], after[name])) name,
    if (!_isSameExpiry(_expiryOf(signed), _expiryOf(wanted))) _expiryTag,
  ];
}

/// Whether [tag] says something about the post that a retry can compare.
bool _isDetail(List<String> tag) => switch (tag) {
  [] || [_expiryTag, ...] || ['e', _, _, 'audio'] => false,
  [VideoStickerRegion.tagName, final kind, ...] => !stickerNeedsOwnEvent(
    VideoStickerKind.values.asNameMap()[kind],
  ),
  [final name, ...] => !_appStampedTags.contains(name),
};

/// Whether [tag] is missing from an attempt whose name lookup or caption
/// upload failed. A signed video that has one is then the better of the two.
bool _comesFromLookup(List<String> tag) => switch (tag) {
  ['text-track', ...] || ['p', _, _, 'mention'] => true,
  _ => false,
};

/// The `image` entry of the `imeta` tag in [tags], or null without one.
String? _coverOf(List<List<String>> tags) => tags
    .firstWhereOrNull((tag) => tag.isNotEmpty && tag.first == 'imeta')
    ?.firstWhereOrNull((entry) => entry.startsWith('image '));

const _expiryTag = 'expiration';

int? _expiryOf(List<List<String>> tags) => switch (tags.firstWhereOrNull(
  (tag) => tag.length > 1 && tag.first == _expiryTag,
)) {
  [_, final value, ...] => int.tryParse(value),
  _ => null,
};

bool _isSameExpiry(int? signed, int? wanted) =>
    signed == wanted ||
    (signed != null &&
        wanted != null &&
        (signed - wanted).abs() <= _expiryTolerance.inSeconds);
