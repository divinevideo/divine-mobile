// ABOUTME: Source-agnostic decision for where a notification tap should go.
// ABOUTME: One contract shared by in-app row taps, FCM push taps, and local taps.

import 'package:equatable/equatable.dart';
import 'package:models/models.dart' show NIP71VideoKinds, NotificationKind;
import 'package:openvine/router/route_paths.dart' show RoutePaths;
import 'package:openvine/services/notification_helpers.dart'
    show NotificationWireValues, parseAddressableId;

const int _curatedListKind = 30005;

/// Normalized destination for a notification tap.
///
/// Built from either a `NotificationItem` (in-app row tap) or a push/local
/// payload carrying event, actor, or campaign-route fields. All entry points
/// share these target values so destination handling cannot drift.
///
/// This is intentionally Flutter-free: it decides *what* to open, not *how*.
/// Each executor maps the target to its own navigation mechanism (the in-app
/// path opens [PooledFullscreenVideoFeedScreen] with a pre-fetched stream; the
/// push path pushes a video `DeepLink` / navigates to the profile or inbox).
sealed class NotificationTapTarget extends Equatable {
  const NotificationTapTarget();
}

/// Open the video associated with the notification.
///
/// The executor owns resolving the concrete route id (preferring a stable
/// NIP-33 addressable id, otherwise walking the target event to its root
/// video) and the fallback when that resolution fails. That fallback applies
/// only to the event-id walk: a stable addressable id is routed to directly,
/// and an unfetchable video then intentionally surfaces its failure at the
/// destination rather than rerouting to profile/inbox — the video detail
/// error state for push taps; for in-app row taps, which also navigate
/// first, a snackbar over the empty fullscreen feed. See #5079.
class OpenVideoTarget extends NotificationTapTarget {
  const OpenVideoTarget({required this.autoOpenComments});

  /// Whether the opened video should auto-expand its comments.
  final bool autoOpenComments;

  @override
  List<Object?> get props => [autoOpenComments];
}

/// Open a profile: the actor's (e.g. a follow notification, or a tap whose
/// video target could not be determined) or a campaign's creator.
class OpenProfileTarget extends NotificationTapTarget {
  const OpenProfileTarget(this.actorPubkey);

  /// Hex pubkey of the profile to open.
  final String actorPubkey;

  @override
  List<Object?> get props => [actorPubkey];
}

/// Open a public curated list by its author and d-tag.
class OpenListTarget extends NotificationTapTarget {
  const OpenListTarget({required this.pubkey, required this.listId});

  /// Hex pubkey of the list author.
  final String pubkey;

  /// The list's `d` tag.
  final String listId;

  @override
  List<Object?> get props => [pubkey, listId];
}

/// Open an absolute route inside the app.
class OpenAppRouteTarget extends NotificationTapTarget {
  const OpenAppRouteTarget(this.location);

  /// Absolute GoRouter location supplied by the campaign contract.
  final String location;

  @override
  List<Object?> get props => [location];
}

/// Deterministic safe fallback: open the notifications inbox.
///
/// Used when a tap carries no resolvable video target and no actor pubkey, so
/// an unresolved tap lands somewhere sensible instead of silently doing
/// nothing.
class OpenInboxTarget extends NotificationTapTarget {
  const OpenInboxTarget();

  @override
  List<Object?> get props => const [];
}

/// Generic Messages entry for an invalid or no longer available DM target.
class OpenMessagesTarget extends OpenInboxTarget {
  const OpenMessagesTarget();
}

/// An outer wrap address. Only verified, local DM ingest resolves the message.
class OpenDirectMessageTarget extends OpenMessagesTarget {
  const OpenDirectMessageTarget({
    required this.receiverPubkey,
    required this.giftWrapId,
  });

  final String receiverPubkey;
  final String giftWrapId;

  @override
  List<Object?> get props => [receiverPubkey, giftWrapId];
}

/// Whether a tap of [kind] should open the video with its comments expanded.
///
/// Single source of truth for the auto-open-comments policy across every
/// entry point. The push path historically keyed this off a `'reply'` string
/// the backend never sends, so comments never auto-opened from a push; routing
/// through this helper fixes that drift.
bool notificationKindOpensComments(
  NotificationKind? kind, {
  bool hasCommentTarget = false,
}) =>
    kind == NotificationKind.comment ||
    kind == NotificationKind.reply ||
    kind == NotificationKind.likeComment ||
    (kind == NotificationKind.mention && hasCommentTarget);

/// Maps the push wire `type` to a [NotificationKind].
///
/// `divine-push-service` sends a lowercase vocabulary
/// (`like`/`comment`/`follow`/`mention`/`repost`) plus the camelCase
/// `newPost`. `list_add` is accepted for exhaustiveness with the inbox
/// notification vocabulary; current push payloads do not include list
/// coordinates, so list-add push taps fall back to the video target. The string
/// is a wire contract, not a display value. It never sends `reply`,
/// `likeComment`, or `system`. Unknown / absent values return
/// `null`, which [resolveNotificationTapTarget] treats as a best-effort
/// video/profile/inbox tap.
NotificationKind? notificationKindFromPushType(String? type) {
  switch (type) {
    case 'like':
      return NotificationKind.like;
    case 'comment':
      return NotificationKind.comment;
    case 'follow':
      return NotificationKind.follow;
    case 'mention':
      return NotificationKind.mention;
    case 'repost':
      return NotificationKind.repost;
    case 'newPost':
      return NotificationKind.newPost;
    case 'list_add':
      return NotificationKind.listAdd;
    default:
      // Keep unknown values non-fatal: a mistyped or legacy-cased payload
      // should still fall back to the best available target.
      return null;
  }
}

/// Returns a safe in-app route for a campaign target, or null when unsupported.
///
/// Announcement ids are catalog UUIDs. Featured-feed ids are Funnelcake
/// featured-tab ids, the only shape that can match a featured tab's id.
String? campaignAppRoute({required String? type, required String? value}) {
  if (value == null) return null;
  if (type == NotificationWireValues.yearInReview && value == '2026') {
    return RoutePaths.yearInReview;
  }
  if (type == NotificationWireValues.announcement &&
      _announcementId.hasMatch(value)) {
    return RoutePaths.announcementDetailForId(value);
  }
  if (type == NotificationWireValues.featuredFeed &&
      _featuredFeedId.hasMatch(value)) {
    return RoutePaths.exploreFeaturedCampaign(value);
  }
  if (type != NotificationWireValues.appRoute) return null;
  return value == RoutePaths.followingNew ? value : null;
}

final _announcementId = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Funnelcake issues and accepts featured-tab ids only in this shape.
final _featuredFeedId = RegExp(r'^ft_[a-z0-9]{8}$');

final _campaignVideoCoordinate = RegExp(
  '^${NIP71VideoKinds.addressableShortVideo}:[0-9a-f]{64}:.+\$',
);
final _lowercaseHexPubkey = RegExp(r'^[0-9a-f]{64}$');

/// Returns the coordinate of a `video_address` campaign target: kind 34236, a
/// lowercase hex creator pubkey and a non-empty d-tag. Null otherwise.
String? campaignVideoCoordinate({
  required String? type,
  required String? value,
}) {
  if (type != NotificationWireValues.videoAddress || value == null) return null;
  return _campaignVideoCoordinate.hasMatch(value) ? value : null;
}

/// Returns the lowercase hex pubkey of a `creator_profile` campaign target,
/// or null otherwise.
String? campaignCreatorPubkey({
  required String? type,
  required String? value,
}) {
  if (type != NotificationWireValues.creatorProfile || value == null) {
    return null;
  }
  return _lowercaseHexPubkey.hasMatch(value) ? value : null;
}

/// Parses a public curated-list coordinate into an in-app route target.
OpenListTarget? listTargetFromCoordinate(String? listCoordinate) {
  if (listCoordinate == null || listCoordinate.isEmpty) return null;
  final parsed = parseAddressableId(listCoordinate);
  if (parsed == null) return null;
  if (parsed.kind != _curatedListKind) return null;
  if (parsed.pubkey.isEmpty || parsed.dTag.isEmpty) return null;
  return OpenListTarget(pubkey: parsed.pubkey, listId: parsed.dTag);
}

/// Returns [referencedAddress] when it is a usable video coordinate, else null.
///
/// The push service sends `referencedAddress` as the signed NIP-33 coordinate
/// (`kind:pubkey:d-tag`) of the referenced event. It is only a video *route*
/// when its kind is one the raw-coordinate route resolver accepts — i.e. a
/// NIP-71 video kind ([NIP71VideoKinds.isVideoKind]). Gating on the same
/// predicate guarantees a non-null result resolves to a video, so the executor
/// can push it directly without a relay round-trip; non-video or malformed
/// coordinates return null and the caller falls back to the event-id walk.
/// Coordinates with an empty pubkey or d-tag (e.g. `34236::`) parse but cannot
/// route to a video, so they also return null and fall back the same way.
String? videoAddressableTarget(String? referencedAddress) {
  if (referencedAddress == null || referencedAddress.isEmpty) return null;
  final parsed = parseAddressableId(referencedAddress);
  if (parsed == null) return null;
  // Push-service also rejects these before sending; keep the app guard as
  // defense-in-depth for stale local payloads and future non-push callers.
  if (parsed.pubkey.isEmpty || parsed.dTag.isEmpty) return null;
  return NIP71VideoKinds.isVideoKind(parsed.kind) ? referencedAddress : null;
}

/// The video a push payload points at.
///
/// A usable signed coordinate ([videoAddressableTarget]) wins and suppresses
/// the event-id walk. Otherwise the target is [referencedEventId] (the event
/// acted upon), falling back to [eventId] (the source event) for follows and
/// mentions; the caller walks it to a root video. At most one field is
/// non-null.
({String? videoCoordinate, String? targetEventId}) pushVideoTarget({
  required String? referencedAddress,
  required String? referencedEventId,
  required String? eventId,
}) {
  final videoCoordinate = videoAddressableTarget(referencedAddress);
  if (videoCoordinate != null) {
    return (videoCoordinate: videoCoordinate, targetEventId: null);
  }
  return (
    videoCoordinate: null,
    targetEventId: (referencedEventId != null && referencedEventId.isNotEmpty)
        ? referencedEventId
        : eventId,
  );
}

/// Decides where a notification tap should go.
///
/// [hasVideoTarget] is supplied by the caller: `true` when it holds a video
/// event id, a stable addressable id, or a target event id that can be walked
/// to a video. The id mechanics stay in the executor so this decision is pure
/// and testable in isolation.
///
/// Policy:
/// * `follow` → the actor's profile (or the inbox if no pubkey is known).
/// * `system` → the inbox.
/// * any other kind with a video target → the video, with comments auto-opened
///   per [notificationKindOpensComments]. Mentions only auto-open comments
///   when [hasCommentTarget] explicitly says the row targets a comment.
/// * any other kind without a video target → the actor's profile, or the inbox
///   when no pubkey is known.
NotificationTapTarget resolveNotificationTapTarget({
  required NotificationKind? kind,
  required bool hasVideoTarget,
  bool hasCommentTarget = false,
  String? actorPubkey,
  String? listCoordinate,
}) {
  if (kind == NotificationKind.listAdd) {
    final listTarget = listTargetFromCoordinate(listCoordinate);
    if (listTarget != null) return listTarget;
  }
  if (kind == NotificationKind.follow) {
    return _profileOrInbox(actorPubkey);
  }
  if (kind == NotificationKind.system) {
    return const OpenInboxTarget();
  }
  if (hasVideoTarget) {
    return OpenVideoTarget(
      autoOpenComments: notificationKindOpensComments(
        kind,
        hasCommentTarget: hasCommentTarget,
      ),
    );
  }
  return _profileOrInbox(actorPubkey);
}

NotificationTapTarget _profileOrInbox(String? actorPubkey) =>
    (actorPubkey != null && actorPubkey.isNotEmpty)
    ? OpenProfileTarget(actorPubkey)
    : const OpenInboxTarget();
