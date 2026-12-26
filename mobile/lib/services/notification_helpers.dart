// ABOUTME: Pure helper functions for notification payload processing
// ABOUTME: shared by the notification and push notification services.

/// Parses an addressable event ID into its components.
///
/// Format: "kind:pubkey:d-tag". The d-tag may contain colons.
/// Returns `(kind, pubkey, dTag)` or null if the format is invalid.
({int kind, String pubkey, String dTag})? parseAddressableId(
  String addressableId,
) {
  final parts = addressableId.split(':');
  if (parts.length < 3) return null;

  final kind = int.tryParse(parts[0]);
  if (kind == null) return null;

  return (kind: kind, pubkey: parts[1], dTag: parts.sublist(2).join(':'));
}

/// Field names shared between the writer of the local-notification tap payload
/// ([localNotificationTapPayload]) and its readers ([parseFcmPayload] and
/// `NotificationService.handleNotificationTapPayload`). Centralised so the
/// three sites cannot drift apart when a routing field is added or renamed.
abstract class NotificationPayloadKeys {
  /// FCM wire key for the notification type (lowercase
  /// `like`/`comment`/`follow`/`mention`/`repost`/`campaign`). Stored on a
  /// locally-emitted payload under [notificationType].
  static const String wireType = 'type';

  /// FCM transport ID, used locally to coalesce duplicate tap callbacks. A
  /// campaign open with a valid [campaignRevisionId] coalesces on that instead.
  static const String messageId = 'messageId';

  /// The event acted upon (present for like/comment/repost; absent for
  /// follow/mention, which carry no `e` tag).
  static const String referencedEventId = 'referencedEventId';

  /// Authoritative NIP-33 addressable coordinate (`kind:pubkey:d-tag`) of the
  /// referenced video, taken from the source event's signed `a`/`A` tag. Stable
  /// across NIP-33 replacements, so the tap router prefers it over
  /// [referencedEventId]. Present only when the source event carries an `a`/`A`
  /// tag (like/comment/repost on an addressable video).
  static const String referencedAddress = 'referencedAddress';

  /// The source event itself (the like/comment/follow/mention event).
  static const String eventId = 'eventId';

  /// Normalised notification type carried on a locally-emitted payload.
  static const String notificationType = 'notificationType';

  /// Hex pubkey of the actor — used to route follows and unresolved taps.
  static const String senderPubkey = 'senderPubkey';
  static const String receiverPubkey = 'receiverPubkey';

  /// Campaign destination type, one of
  /// [NotificationWireValues.campaignTargetTypes].
  static const String tapTargetType = 'tapTargetType';

  /// Campaign destination value: an in-app route, a kind-34236 coordinate, a
  /// hex pubkey, catalog id or recap year, depending on [tapTargetType].
  static const String tapTargetValue = 'tapTargetValue';

  /// Immutable approved campaign revision used for consented attribution.
  static const String campaignRevisionId = 'campaignRevisionId';
}

/// Wire values shared by the push service and this client.
///
/// These are contract strings, not display values: the service emits them and
/// the tap parser compares against them, so the two sides must not drift by a
/// stray literal at either site.
abstract class NotificationWireValues {
  /// Account-wide summary whose tap opens the notification inbox.
  static const String activityDigest = 'activityDigest';

  /// `type` value for a campaign push, which carries an in-app destination
  /// instead of a Nostr event.
  static const String campaign = 'campaign';
  static const String directMessage = 'directMessage';

  /// Campaign `tapTargetType` value for an absolute in-app route.
  static const String appRoute = 'app_route';

  /// Campaign `tapTargetType` value for a kind-34236 video coordinate.
  static const String videoAddress = 'video_address';

  /// Campaign `tapTargetType` value for a creator's hex pubkey.
  static const String creatorProfile = 'creator_profile';

  /// Campaign `tapTargetType` value for an announcement catalog id.
  static const String announcement = 'announcement';

  /// Campaign `tapTargetType` value for a featured-feed configuration id.
  static const String featuredFeed = 'featured_feed';

  /// Campaign `tapTargetType` for the creator's private recap.
  static const String yearInReview = 'year_in_review';

  /// Campaign destinations every supported build advertises at registration.
  static const List<String> campaignTargetTypes = [
    appRoute,
    videoAddress,
    creatorProfile,
    announcement,
    featuredFeed,
  ];
}

/// Returns an FCM message's [data] with its transport [messageId] added under
/// [NotificationPayloadKeys.messageId].
///
/// Every `RemoteMessage` entry point goes through this so none of them drops
/// the key that tap analytics deduplicates on, unless a campaign revision
/// takes its place.
Map<String, dynamic> fcmPayloadWithMessageId(
  Map<String, dynamic> data,
  String? messageId,
) => {...data, NotificationPayloadKeys.messageId: ?messageId};

/// Whether a parsed payload carries any routable target.
///
/// Campaigns are routable through [NotificationPayloadKeys.tapTargetType] and
/// [NotificationPayloadKeys.tapTargetValue] without a Nostr event. Every other
/// type needs an event, an address, or an actor. Shared by [parseFcmPayload]
/// and `NotificationService._parseTapPayload` so the two readers cannot
/// diverge on which payloads are actionable.
bool isRoutableNotificationPayload({
  required String? referencedEventId,
  required String? referencedAddress,
  required String? eventId,
  required String? senderPubkey,
  required String? notificationType,
}) =>
    referencedEventId != null ||
    referencedAddress != null ||
    eventId != null ||
    senderPubkey != null ||
    notificationType == NotificationWireValues.campaign ||
    notificationType == NotificationWireValues.directMessage;

/// Normalises a raw push-notification payload map into the fields the tap
/// router needs.
///
/// Mirrors the `divine-push-service` data-only contract: `type` (lowercase
/// `like`/`comment`/`follow`/`mention`/`repost`), `referencedEventId` (present
/// only when the source event has an `e` tag — i.e. like/comment/repost),
/// `eventId` (the source event itself, always present), and `senderPubkey`
/// (the actor). Translates the wire key `'type'` to `notificationType` so
/// callers see one shape whether the payload came from the FCM wire or a
/// locally-emitted notification JSON.
///
/// Also surfaces `referencedAddress` (the authoritative NIP-33 coordinate from
/// the source event's signed `a`/`A` tag) so the tap router can route to the
/// stable address without walking the event.
///
/// Campaigns are routable through `tapTargetType` / `tapTargetValue` without a
/// Nostr event. Other payloads return `null` only when they carry no event,
/// address, or actor target.
({
  String? messageId,
  String? referencedEventId,
  String? referencedAddress,
  String? eventId,
  String? notificationType,
  String? senderPubkey,
  String? receiverPubkey,
  String? tapTargetType,
  String? tapTargetValue,
  String? campaignRevisionId,
})?
parseFcmPayload(Map<String, dynamic> data) {
  String? nonEmpty(String key) {
    final value = data[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  final referencedEventId = nonEmpty(NotificationPayloadKeys.referencedEventId);
  final referencedAddress = nonEmpty(NotificationPayloadKeys.referencedAddress);
  final eventId = nonEmpty(NotificationPayloadKeys.eventId);
  final senderPubkey = nonEmpty(NotificationPayloadKeys.senderPubkey);
  final notificationType =
      nonEmpty(NotificationPayloadKeys.wireType) ??
      nonEmpty(NotificationPayloadKeys.notificationType);
  final tapTargetType = nonEmpty(NotificationPayloadKeys.tapTargetType);
  final tapTargetValue = nonEmpty(NotificationPayloadKeys.tapTargetValue);

  if (!isRoutableNotificationPayload(
    referencedEventId: referencedEventId,
    referencedAddress: referencedAddress,
    eventId: eventId,
    senderPubkey: senderPubkey,
    notificationType: notificationType,
  )) {
    return null;
  }

  return (
    messageId: nonEmpty(NotificationPayloadKeys.messageId),
    receiverPubkey: nonEmpty(NotificationPayloadKeys.receiverPubkey),
    referencedEventId: referencedEventId,
    referencedAddress: referencedAddress,
    eventId: eventId,
    notificationType: notificationType,
    senderPubkey: senderPubkey,
    tapTargetType: tapTargetType,
    tapTargetValue: tapTargetValue,
    campaignRevisionId: nonEmpty(NotificationPayloadKeys.campaignRevisionId),
  );
}

/// Builds the normalized local-notification tap payload from an FCM [data] map.
///
/// Single source of truth for the JSON shape carried on a locally-displayed
/// notification, so the background and foreground paths cannot drift. Built by
/// running [data] through [parseFcmPayload] and re-keying the result, so the
/// writer shares the readers' empty-string normalization through one point
/// rather than re-deriving it.
///
/// The FCM wire key `type` is stored under [NotificationPayloadKeys.
/// notificationType]; actor and campaign target fields are preserved so taps
/// without a Nostr event can still route. Consumed on tap by
/// `NotificationService.handleNotificationTapPayload`.
Map<String, dynamic> localNotificationTapPayload(Map<String, dynamic> data) {
  final parsed = parseFcmPayload(data);
  return {
    NotificationPayloadKeys.messageId: ?parsed?.messageId,
    NotificationPayloadKeys.referencedEventId: parsed?.referencedEventId,
    NotificationPayloadKeys.referencedAddress: parsed?.referencedAddress,
    NotificationPayloadKeys.eventId: parsed?.eventId,
    NotificationPayloadKeys.notificationType: parsed?.notificationType,
    NotificationPayloadKeys.senderPubkey: parsed?.senderPubkey,
    NotificationPayloadKeys.receiverPubkey: ?parsed?.receiverPubkey,
    NotificationPayloadKeys.tapTargetType: ?parsed?.tapTargetType,
    NotificationPayloadKeys.tapTargetValue: ?parsed?.tapTargetValue,
    NotificationPayloadKeys.campaignRevisionId: ?parsed?.campaignRevisionId,
  };
}
