// ABOUTME: Rebuilds a held scheduled event's content and tags for a new
// ABOUTME: publish time, so it can be re-signed without re-running the
// ABOUTME: upload or the tag builders (#3538).

import 'package:nostr_sdk/event.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/utils/proofmode_publishing_helpers.dart';
import 'package:unified_logger/unified_logger.dart';

/// Checks that a signer kept the publish time [createdAt] it was asked to
/// sign [event] for.
///
/// Throws [ScheduledSignatureTimestampException] when it did not. A remote
/// signer that re-stamps `created_at` returns a self-consistent event the
/// relay would either refuse as "not far enough in the future" or, worse,
/// publish now.
void requireScheduledTimestamp(Event event, int createdAt) {
  if (event.createdAt == createdAt) return;
  Log.error(
    'Signer changed created_at of scheduled event ${event.id} from '
    '$createdAt to ${event.createdAt}; refusing to schedule',
    name: 'ScheduledEvent',
    category: LogCategory.video,
  );
  throw ScheduledSignatureTimestampException(
    requestedCreatedAt: createdAt,
    signedCreatedAt: event.createdAt,
  );
}

/// The unsigned body of a scheduled event moved to a new publish time.
typedef RestampedScheduledEvent = ({String content, List<List<String>> tags});

/// Moves [source] to [createdAt]: same `d` tag, media, credits and proof
/// tags, with `published_at` replaced and the NIP-40 `expiration` recomputed
/// from [expireAfterSecs] (dropped when null). Both are rewritten where they
/// stand, because tag order is part of the event id: a restamp to the time
/// [source] already has rebuilds it exactly, so the caller can tell that
/// no-op from a real move by the signed id. Any other time mints a new id, and
/// so does dropping the PGP proof an earlier app version signed into [source].
///
/// An `e` tag that names a key of [replacedIds] names its value instead: the
/// sound the video uses was signed again too, under a new id.
RestampedScheduledEvent restampScheduledEvent(
  Event source, {
  required int createdAt,
  int? expireAfterSecs,
  Map<String, String> replacedIds = const {},
}) {
  final publishedAt = ['published_at', createdAt.toString()];
  final expiration = expireAfterSecs == null
      ? null
      : ['expiration', (createdAt + expireAfterSecs).toString()];
  var wrotePublishedAt = false;
  var wroteExpiration = false;
  final tags = <List<String>>[];
  for (final tag in withoutPgpProof(source.tags)) {
    if (tag.isEmpty) continue;
    switch (tag[0]) {
      case 'published_at':
        if (wrotePublishedAt) continue;
        tags.add(publishedAt);
        wrotePublishedAt = true;
      case 'expiration':
        if (expiration == null || wroteExpiration) continue;
        tags.add(expiration);
        wroteExpiration = true;
      case 'e' when tag.length > 1:
        tags.add([tag[0], replacedIds[tag[1]] ?? tag[1], ...tag.skip(2)]);
      default:
        tags.add(List<String>.of(tag));
    }
  }
  if (!wrotePublishedAt) tags.add(publishedAt);
  if (expiration != null && !wroteExpiration) tags.add(expiration);
  return (content: source.content, tags: tags);
}
