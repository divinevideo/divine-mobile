// ABOUTME: The NIP-09 deletion tombstones VideoEventService keeps for videos
// ABOUTME: it must not show again: by address, and by id until the video arrives.

import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';

/// Deletion tombstones that outlive the videos they hide.
///
/// [VideoEventService] keeps the plain event-id tombstones itself; this holds
/// the two kinds that need more than an id to apply.
class VideoDeletionTombstones {
  /// `pubkey:stable-id` coordinate to the `created_at` of the deletion that
  /// removed it.
  ///
  /// NIP-09 scopes an `a` deletion to versions up to the deletion request's
  /// own timestamp, so a version the author republishes afterwards is not
  /// covered and must stay visible.
  final Map<String, int> _coordinates = {};

  /// Event id named by an observed `e`-tag deletion, mapped to the signers of
  /// those deletions, for videos not cached when the deletion arrived.
  ///
  /// A profile grid fed by REST shows videos the service never cached, so
  /// their deletions would otherwise be dropped (#6210). NIP-09 lets only a
  /// video's author delete it, so a video matches only when its own pubkey is
  /// among the signers. Unbounded on purpose, like the service's id
  /// tombstones: deletions are read per author, so it stays small.
  final Map<String, Set<String>> _idsAwaitingVideo = {};

  /// Records a coordinate tombstone, keeping the newest deletion when the
  /// same coordinate is deleted more than once. Returns `true` when the stored
  /// tombstone was inserted or advanced.
  bool rememberCoordinate(String coordinateKey, int deletedAt) {
    final known = _coordinates[coordinateKey];
    if (known != null && known >= deletedAt) return false;
    _coordinates[coordinateKey] = deletedAt;
    return true;
  }

  /// Whether [coordinateKey] was deleted by a request at or after
  /// [createdAt] — a version published later is not covered by it.
  bool isCoordinateDeleted(String coordinateKey, int createdAt) {
    final deletedUpTo = _coordinates[coordinateKey];
    return deletedUpTo != null && createdAt <= deletedUpTo;
  }

  /// Drops the tombstone of [coordinateKey], for a video its owner had hidden
  /// and made public again.
  void forgetCoordinate(String coordinateKey) =>
      _coordinates.remove(coordinateKey);

  /// The stable id a raw event will parse into, mirroring
  /// [VideoEvent.stableId]: the `d` tag, else the `vine_id` tag some clients
  /// send instead. Returns null when neither is present, where the event id
  /// is the identity and a check by id already covers it.
  static String? rawStableId(Event event) {
    String? vineId;
    for (final tag in event.tags) {
      if (tag.length < 2 || tag[1].isEmpty) continue;
      if (tag[0] == 'd') return tag[1];
      if (tag[0] == 'vine_id') vineId ??= tag[1];
    }
    return vineId;
  }

  /// Records [eventIds] named by [deletion] so each video is hidden when it
  /// shows up. Skipped when the deletion's `k` tags name no video kind.
  /// Returns whether anything new was recorded.
  bool rememberAwaitingVideo({
    required Event deletion,
    required Iterable<String> eventIds,
  }) {
    final kinds = [
      for (final tag in deletion.tags)
        if (tag.length >= 2 && tag[0] == 'k') int.tryParse(tag[1]),
    ];
    if (kinds.isNotEmpty &&
        !kinds.any(
          (kind) => kind != null && NIP71VideoKinds.isAcceptableVideoKind(kind),
        )) {
      return false;
    }
    final signer = deletion.pubkey.toLowerCase();
    var changed = false;
    for (final id in eventIds) {
      if ((_idsAwaitingVideo[id.toLowerCase()] ??= {}).add(signer)) {
        changed = true;
      }
    }
    return changed;
  }

  /// Whether the video [id] was deleted by its own author, [pubkey].
  bool isDeletedByAuthor({required String id, required String pubkey}) =>
      _idsAwaitingVideo[id.toLowerCase()]?.contains(pubkey.toLowerCase()) ??
      false;
}
