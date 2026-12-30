// ABOUTME: Renders background pushes and routes a notification tap to a route
// ABOUTME: Split out of main.dart, which only wires the entry point (#3337)

import 'dart:async';
import 'dart:convert';

import 'package:analytics/analytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/notifications/routing/dm_push_navigation.dart';
import 'package:openvine/notifications/routing/notification_tap_target.dart';
import 'package:openvine/notifications/view/notifications_page.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/deep_link_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/deep_link_coordinator.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/services/firebase_initialization.dart';
import 'package:openvine/services/notification_background_preloader.dart';
import 'package:openvine/services/notification_helpers.dart'
    show
        NotificationWireValues,
        fcmPayloadWithMessageId,
        localNotificationTapPayload,
        parseFcmPayload;
import 'package:openvine/services/notification_target_resolver.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:unified_logger/unified_logger.dart';

/// Whether the background isolate should render a local notification for
/// [message].
///
/// iOS alert pushes (the push service sets `aps.alert` + `content_available`)
/// are presented by the OS *and* wake this handler — building our own local
/// notification on top would double-render (#4731). FlutterFire surfaces the
/// OS-presented alert as [RemoteMessage.notification], so we render only when
/// the OS has not already presented it: a data-only message that carries a
/// body. Today that is Android (the service stays data-only there); the
/// data-only iOS branch is defensive, for a future silent push the OS would
/// not surface.
@visibleForTesting
bool shouldRenderLocalPushNotification(RemoteMessage message) {
  if (message.notification != null) return false;
  final body = message.data['body'];
  return body is String && body.isNotEmpty;
}

typedef BackgroundFirebaseInitializer = Future<void> Function();
typedef BackgroundLocalPushRenderer = Future<void> Function({
  required int id,
  required String? title,
  required String body,
  required Map<String, dynamic> data,
});
Future<void> handleFirebaseMessagingBackgroundMessage(
  RemoteMessage message, {
  BackgroundFirebaseInitializer initializeFirebase =
      ensureDefaultFirebaseInitialized,
  BackgroundLocalPushRenderer renderLocalPush = _renderBackgroundLocalPush,
  Future<void> Function(Map<String, dynamic>) preloadContent =
      preloadBackgroundNotification,
}) async {
  try {
    await initializeFirebase();
  } catch (error) {
    Log.warning(
      'Firebase init failed in background push handler; attempting local '
      'notification render: $error',
      name: 'PushNotifications',
    );
  }

  final warming = () async {
    if (message.data['type'] == NotificationWireValues.directMessage) return;
    try {
      await preloadContent(message.data).timeout(const Duration(seconds: 6));
    } on Object {
      // A failed warmup must never hide an alert or change its tap payload.
    }
  }();
  // The OS already presents iOS alert pushes (aps.alert); only render a local
  // notification for data-only messages so we don't double-render (#4731).
  if (!shouldRenderLocalPushNotification(message)) {
    await warming;
    return;
  }

  final data = fcmPayloadWithMessageId(message.data, message.messageId);
  final title = data['title'] as String? ?? 'Divine';
  final body = data['body'] as String? ?? '';

  await renderLocalPush(
    id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    title: title,
    body: body,
    data: data,
  );
  await warming;
}

Future<void> _renderBackgroundLocalPush({
  required int id,
  required String? title,
  required String body,
  required Map<String, dynamic> data,
}) async {
  final plugin = FlutterLocalNotificationsPlugin();
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const darwinInit = DarwinInitializationSettings(
    requestBadgePermission: false,
  );
  const initSettings = InitializationSettings(
    android: androidInit,
    iOS: darwinInit,
    macOS: darwinInit,
  );
  await plugin.initialize(settings: initSettings);

  const androidDetails = AndroidNotificationDetails(
    'openvine_push',
    'Push Notifications',
    channelDescription: 'Notifications from Divine',
    importance: Importance.high,
    priority: Priority.high,
  );
  const details = NotificationDetails(
    android: androidDetails,
    iOS: DarwinNotificationDetails(presentBadge: false),
    macOS: DarwinNotificationDetails(presentBadge: false),
  );

  await plugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: details,
    // Carry the normalized tap payload (shared with the foreground path via
    // localNotificationTapPayload) so a tap on this background-built
    // notification routes identically to a system push tap.
    payload: jsonEncode(localNotificationTapPayload(data)),
  );
}

/// Resolves a push/local payload to a [NotificationTapTarget], the event id to
/// navigate to, and the authoritative video coordinate, via the shared
/// [resolveNotificationTapTarget] contract.
///
/// The video target comes from [pushVideoTarget], which the notification
/// preloader shares: a usable signed coordinate is routed to directly, and
/// otherwise the executor walks `targetEventId` to a root video. Encoding the
/// coordinate-over-walk precedence in the returned value keeps it out of the
/// executor's branch order. Campaign and activity-digest payloads return
/// before preload. The helpers beside [campaignAppRoute] validate campaign
/// targets and unsupported values open the inbox.
///
/// Extracted and `@visibleForTesting` so the push-side per-kind routing can be
/// asserted without a navigator — mirrors [resolveVideoDeepLinkNavAction].
@visibleForTesting
({NotificationTapTarget target, String? targetEventId, String? videoCoordinate})
pushNotificationTapTarget({
  required String? referencedAddress,
  required String? referencedEventId,
  required String? eventId,
  required String? notificationType,
  required String? senderPubkey,
  required String? tapTargetType,
  required String? tapTargetValue,
  String? receiverPubkey,
}) {
  if (notificationType == NotificationWireValues.directMessage) {
    final hex = RegExp(r'^[0-9a-fA-F]{64}$');
    final valid =
        receiverPubkey != null &&
        hex.hasMatch(receiverPubkey) &&
        eventId != null &&
        hex.hasMatch(eventId);
    return (
      target: valid
          ? OpenDirectMessageTarget(
              receiverPubkey: receiverPubkey.toLowerCase(),
              giftWrapId: eventId.toLowerCase(),
            )
          : const OpenMessagesTarget(),
      targetEventId: null,
      videoCoordinate: null,
    );
  }
  if (notificationType == NotificationWireValues.activityDigest) {
    return (
      target: const OpenInboxTarget(),
      targetEventId: null,
      videoCoordinate: null,
    );
  }
  if (notificationType == NotificationWireValues.campaign) {
    final videoCoordinate = campaignVideoCoordinate(
      type: tapTargetType,
      value: tapTargetValue,
    );
    if (videoCoordinate != null) {
      return (
        target: const OpenVideoTarget(autoOpenComments: false),
        targetEventId: null,
        videoCoordinate: videoCoordinate,
      );
    }
    final creatorPubkey = campaignCreatorPubkey(
      type: tapTargetType,
      value: tapTargetValue,
    );
    if (creatorPubkey != null) {
      return (
        target: OpenProfileTarget(creatorPubkey),
        targetEventId: null,
        videoCoordinate: null,
      );
    }
    final location = campaignAppRoute(
      type: tapTargetType,
      value: tapTargetValue,
    );
    if (location == null) {
      // The type is a wire value that identifies no one; the value can be a
      // creator pubkey, so only its presence is logged.
      Log.warning(
        'Unsupported campaign tap target; opening inbox '
        '(tapTargetType=$tapTargetType, '
        'hasTapTargetValue=${tapTargetValue?.isNotEmpty ?? false})',
        name: 'main',
        category: LogCategory.system,
      );
    }
    return (
      target: location == null
          ? const OpenInboxTarget()
          : OpenAppRouteTarget(location),
      targetEventId: null,
      videoCoordinate: null,
    );
  }
  final (:videoCoordinate, :targetEventId) = pushVideoTarget(
    referencedAddress: referencedAddress,
    referencedEventId: referencedEventId,
    eventId: eventId,
  );
  final hasVideoTarget =
      videoCoordinate != null ||
      (targetEventId != null && targetEventId.isNotEmpty);
  return (
    target: resolveNotificationTapTarget(
      kind: notificationKindFromPushType(notificationType),
      hasVideoTarget: hasVideoTarget,
      actorPubkey: senderPubkey,
    ),
    targetEventId: targetEventId,
    videoCoordinate: videoCoordinate,
  );
}

/// Routes a notification tap (FCM system push, local notification, or
/// cold-start) to a destination using the shared [resolveNotificationTapTarget]
/// contract — the same contract the in-app notification rows use, so the three
/// entry points share one target-selection policy even though each executor
/// keeps its own navigation mechanics.
///
/// [referencedEventId] is the event acted upon (present for like/comment/
/// repost). [eventId] is the source event itself, used as the target for
/// mentions, which carry no `referencedEventId`. [senderPubkey] is the actor —
/// it opens a profile for follows and is the safe fallback when a video target
/// cannot be resolved. Campaigns use [tapTargetType] and [tapTargetValue]; an
/// unsupported or unsafe campaign target opens the inbox.
///
/// Failure UX contract (decided in #5079): the profile/inbox fallback applies
/// only to the event-id walk, where resolution happens *before* a route exists
/// and can fail. A valid video coordinate is pushed without a pre-fetch; if
/// the video is then unfetchable (deleted, moderated, offline), the user
/// intentionally lands on [VideoDetailScreen]'s error state — same
/// trust-the-coordinate contract as the in-app rows, which push immediately on
/// an addressable id and surface fetch failure in place. Redirecting a "they
/// interacted with your video" tap to the actor's profile would be
/// misdirection, and a pre-push fetch would reintroduce the relay round-trip
/// this path exists to avoid. Transient failures are already mitigated
/// downstream: the route lookup tries cache → Funnelcake REST → relays, and
/// the screen searches with bounded retries while connections or indexing
/// catch up, then offers Retry rather than treating a miss as proof of deletion.
Future<void> routeNotificationTap({
  required String? referencedAddress,
  required String? referencedEventId,
  required String? eventId,
  required String? notificationType,
  required String? senderPubkey,
  required ProviderContainer container,
  required String? tapTargetType,
  required String? tapTargetValue,
  required NotificationOpenSource openSource,
  String? receiverPubkey,
  String? messageId,
  String? campaignRevisionId,
}) async {
  // Keep provider initialization and analytics off the navigation critical path.
  if (notificationType != NotificationWireValues.directMessage) {
    cancelPendingDmPush(container);
    // An addressed staff tap left in the tray across account changes
    // must not open the previous account's thread or record an open.
    if (socialPreview &&
        receiverPubkey != null &&
        (notificationType == 'newPost' || notificationType == 'comment') &&
        container.read(nostrSessionProvider).signedInPubkey != receiverPubkey) {
      _navigateToNotificationInbox(container);
      return;
    }
    if (notificationType == NotificationWireValues.campaign &&
        tapTargetType == NotificationWireValues.yearInReview) {
      final owner = container.read(nostrSessionProvider).signedInPubkey;
      if (owner == null || owner != receiverPubkey) {
        _navigateToNotificationInbox(container);
        return;
      }
    }
    scheduleMicrotask(() {
      try {
        unawaited(
          container
              .read(notificationAnalyticsTrackerProvider)
              .opened(
                notificationType: notificationType,
                source: openSource,
                deduplicationKey: messageId ?? eventId,
                campaignRevisionId: campaignRevisionId,
              ),
        );
      } on Object catch (error) {
        // The account container may have been disposed since the tap arrived.
        Log.warning(
          'Skipped notification open analytics: $error',
          name: 'PushNotifications',
          category: LogCategory.system,
        );
      }
    });
  }
  final (:target, :targetEventId, :videoCoordinate) = pushNotificationTapTarget(
    receiverPubkey: receiverPubkey,
    referencedAddress: referencedAddress,
    referencedEventId: referencedEventId,
    eventId: eventId,
    notificationType: notificationType,
    senderPubkey: senderPubkey,
    tapTargetType: tapTargetType,
    tapTargetValue: tapTargetValue,
  );

  switch (target) {
    case OpenListTarget(:final pubkey, :final listId):
      _pushRoute(
        container,
        CuratedListByAuthorScreen.pathFor(pubkey: pubkey, listId: listId),
      );
    case OpenAppRouteTarget(:final location):
      container.read(goRouterProvider).go(location);
    case OpenProfileTarget(:final actorPubkey):
      _navigateToNotificationProfile(container, actorPubkey);
    case OpenMessagesTarget():
      openDmPush(container, target);
    case OpenInboxTarget():
      _navigateToNotificationInbox(container);
    case OpenVideoTarget(:final autoOpenComments):
      if (videoCoordinate != null) {
        // Coordinate path: a signed NIP-33 coordinate, or a validated campaign
        // `video_address`, is stable across metadata replacements and resolves
        // without a relay round-trip, so push it straight to the video route.
        _pushVideoDeepLink(
          container,
          videoRef: videoCoordinate,
          autoOpenComments: autoOpenComments,
        );
      } else {
        await _resolveAndPushVideoLink(
          container: container,
          targetEventId: targetEventId!,
          autoOpenComments: autoOpenComments,
          fallbackPubkey: senderPubkey,
        );
      }
  }
}

/// Routes a push the user tapped while the app was in the background.
///
/// [liveContainer] is resolved when the tap arrives, not when the listener
/// was registered: the listener lives for the whole process, while an
/// in-place account switch replaces and disposes the container the app
/// started with (#9764). A payload with no tap target is ignored.
Future<void> routeBackgroundPushTap(
  Map<String, dynamic> data, {
  required ProviderContainer Function() liveContainer,
}) async {
  final parsed = parseFcmPayload(data);
  if (parsed == null) return;
  Log.info(
    'Push notification tapped (background) (type: '
    '${parsed.notificationType})',
    name: 'main',
    category: LogCategory.system,
  );
  await routeNotificationTap(
    messageId: parsed.messageId,
    campaignRevisionId: parsed.campaignRevisionId,
    openSource: NotificationOpenSource.osBackground,
    referencedAddress: parsed.referencedAddress,
    referencedEventId: parsed.referencedEventId,
    eventId: parsed.eventId,
    notificationType: parsed.notificationType,
    senderPubkey: parsed.senderPubkey,
    receiverPubkey: parsed.receiverPubkey,
    tapTargetType: parsed.tapTargetType,
    tapTargetValue: parsed.tapTargetValue,
    container: liveContainer(),
  );
}

/// Resolves [targetEventId] to a root video and pushes a video [DeepLink].
///
/// For comment/reply targets [targetEventId] is a Kind 1111 comment event, not
/// a video; [NotificationTargetResolver] walks its NIP-22 `E` / NIP-10 `e`
/// tags to the root video. When resolution fails the tap falls back to the
/// actor's profile (or the inbox if no pubkey is known) instead of silently
/// doing nothing.
Future<void> _resolveAndPushVideoLink({
  required ProviderContainer container,
  required String targetEventId,
  required bool autoOpenComments,
  required String? fallbackPubkey,
}) async {
  String? videoEventId;
  try {
    videoEventId = await NotificationTargetResolver(
      videoEventService: container.read(videoEventServiceProvider),
      nostrService: container.read(nostrServiceProvider),
    ).resolveVideoEventIdFromNotificationTarget(targetEventId);
  } catch (e) {
    Log.error(
      'Failed to resolve notification target: $e',
      name: 'main',
      category: LogCategory.system,
    );
  }

  if (videoEventId == null) {
    Log.warning(
      'Could not resolve notification target to a video '
      '(targetEventId=$targetEventId) — falling back',
      name: 'main',
      category: LogCategory.system,
    );
    if (fallbackPubkey != null && fallbackPubkey.isNotEmpty) {
      _navigateToNotificationProfile(container, fallbackPubkey);
    } else {
      _navigateToNotificationInbox(container);
    }
    return;
  }

  _pushVideoDeepLink(
    container,
    videoRef: videoEventId,
    autoOpenComments: autoOpenComments,
  );
}

/// Pushes a video [DeepLink] for [videoRef] (an event id or a NIP-33
/// `kind:pubkey:d-tag` coordinate) through the shared deep-link stream.
void _pushVideoDeepLink(
  ProviderContainer container, {
  required String videoRef,
  required bool autoOpenComments,
}) {
  container
      .read(deepLinkServiceProvider)
      .pushLink(
        DeepLink(
          type: DeepLinkType.video,
          videoRef: videoRef,
          autoOpenComments: autoOpenComments,
        ),
      );
}

/// Opens the actor's profile. Used for follow taps and as the fallback when a
/// video target cannot be resolved.
///
/// An actor who is the signed-in account, such as on a notification left in
/// the tray from before an account switch, opens the Profile tab: a push of
/// your own viewer route stacks a second shell page (#11097).
void _navigateToNotificationProfile(
  ProviderContainer container,
  String actorPubkeyHex,
) {
  final npub = NostrKeyUtils.encodePubKey(actorPubkeyHex);
  final currentUserHex = container
      .read(authServiceProvider)
      .currentPublicKeyHex;
  if (routeIdentifiesUser(npub, currentUserHex)) {
    container.read(goRouterProvider).go(ProfileScreenRouter.pathForNpub(npub));
    return;
  }
  _pushRoute(container, OtherProfileScreen.pathForNpub(npub));
}

void _pushRoute(ProviderContainer container, String location) {
  // A push future is the eventual pop result; keep tap routing non-blocking.
  unawaited(
    container.read(goRouterProvider).push<void>(location).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      Log.error(
        'Notification route failed: $error',
        name: 'PushNotifications',
        category: LogCategory.ui,
        stackTrace: stackTrace,
      );
    }),
  );
}

/// Opens the notifications inbox — the deterministic safe fallback when a tap
/// carries no resolvable target and no actor pubkey.
void _navigateToNotificationInbox(ProviderContainer container) {
  container.read(goRouterProvider).go(NotificationsPage.pathForIndex(0));
}
