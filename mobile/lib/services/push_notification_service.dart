// ABOUTME: Service for managing FCM push notification registration and lifecycle.
// ABOUTME: Handles token registration via NIP-44 encrypted Nostr events, deregistration,
// ABOUTME: preference updates, and foreground message display.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:firebase_messaging/firebase_messaging.dart'
    show AuthorizationStatus;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/notification_helpers.dart'
    show NotificationWireValues, localNotificationTapPayload;
import 'package:openvine/services/notification_preferences_service.dart'
    show DmTicketRead;
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/services/push_device_metadata.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:unified_logger/unified_logger.dart';

/// Whether the OS lets the app show notifications, as the push service
/// needs to know it for a Live Activity registration.
///
/// Provisional authorization delivers quietly but does deliver.
bool notificationsAuthorizedFor(AuthorizationStatus status) => switch (status) {
  AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
  AuthorizationStatus.denied ||
  AuthorizationStatus.deniedPermanently ||
  AuthorizationStatus.notDetermined => false,
};

/// Describes whether a push-token registration should be retried.
enum PushRegistrationResult {
  /// The relay confirmed that it stored the registration event.
  published,

  /// Nothing was published, so retrying cannot create a duplicate: the FCM
  /// token or signer was not ready yet, or no relay received the event.
  retryableFailure,

  /// A relay may have stored the event but did not confirm it.
  uncertainFailure,

  /// The session/configuration is invalid, an interactive signer failed, or
  /// the relay rejected the event; do not retry.
  terminalFailure,
}

/// Manages FCM push notification registration and lifecycle via Nostr events.
///
/// Token registration and deregistration are sent as NIP-44 encrypted Nostr
/// events to the divine push service. This ensures the FCM token is only
/// visible to the push service's key pair.
///
/// Event kinds:
/// - 3079: Registration — encrypted FCM token, timezone, campaign target
///   types and install metadata sent to push service
/// - 3080: Deregistration — removes device from push service
/// - 3083: Preferences — encrypted notification kind preferences
class PushNotificationService {
  /// Nostr event kind for FCM token registration.
  static const pushRegistrationKind = 3079;

  /// Nostr event kind for FCM token deregistration.
  static const pushDeregistrationKind = 3080;

  /// Nostr event kind for notification preferences update.
  static const pushPreferencesKind = 3083;

  /// App bundle identifier used in registration events.
  static const pushAppIdentifier = 'co.openvine.app';

  /// Number of days until a registration event expires.
  static const pushTokenExpirationDays = 90;

  static const _pushControlPublishTimeout = Duration(seconds: 5);

  PushNotificationService({
    required AuthService authService,
    required NostrClient nostrClient,
    required NotificationService notificationService,
    required EnvironmentConfig environmentConfig,
    required Future<String?> Function() getToken,
    FutureOr<bool> Function()? isCurrent,
    PushDeviceMetadata? deviceMetadata,
    bool Function()? readSupportsYearInReview,
    int Function()? timeZoneOffsetMinutes,
    Future<String?> Function()? timeZoneIdentifier,
    DateTime Function()? now,
    Future<int?> Function(String pubkey)? readLastPreferencesCreatedAt,
    Future<void> Function(String pubkey, int createdAt)?
    writeLastPreferencesCreatedAt,
  }) : _authService = authService,
       _nostrClient = nostrClient,
       _notificationService = notificationService,
       _environmentConfig = environmentConfig,
       _getToken = getToken,
       _isCurrent = isCurrent,
       _deviceMetadata = deviceMetadata,
       _readSupportsYearInReview = readSupportsYearInReview,
       _timeZoneOffsetMinutes =
           timeZoneOffsetMinutes ?? _deviceTimeZoneOffsetMinutes,
       _timeZoneIdentifier = timeZoneIdentifier ?? _deviceTimeZoneIdentifier,
       _now = now ?? DateTime.now,
       _readLastPreferencesCreatedAt = readLastPreferencesCreatedAt,
       _writeLastPreferencesCreatedAt = writeLastPreferencesCreatedAt;

  final AuthService _authService;
  final NostrClient _nostrClient;
  final NotificationService _notificationService;
  final EnvironmentConfig _environmentConfig;
  final Future<String?> Function() _getToken;
  final FutureOr<bool> Function()? _isCurrent;
  final PushDeviceMetadata? _deviceMetadata;
  final bool Function()? _readSupportsYearInReview;
  final int Function() _timeZoneOffsetMinutes;
  final Future<String?> Function() _timeZoneIdentifier;
  final DateTime Function() _now;
  final Future<int?> Function(String pubkey)? _readLastPreferencesCreatedAt;
  final Future<void> Function(String pubkey, int createdAt)?
  _writeLastPreferencesCreatedAt;
  final _lastPreferencesCreatedAt = <String, int>{};
  ({int offset, String? name})? _registeredTimezone;
  ({bool enabled, int createdAt})? _lastRecapRegistration;

  /// The signed event of each push-control kind that no relay has confirmed
  /// or refused yet, with the request it carries.
  ///
  /// Kinds 3079 and 3083 are regular, so a relay keeps every distinct one it
  /// stores, and a missing `OK` does not mean nothing was stored (#8380). A
  /// retry of the same request re-sends this event, which such a relay answers
  /// as a duplicate instead of storing a second one. A refusal stored nothing,
  /// so the next attempt signs afresh.
  ///
  /// One slot per kind and action keeps only the latest attempt, which holds
  /// because callers run one attempt of an action at a time: preferences
  /// through `NotificationPreferencesService`'s publication chain,
  /// registration through the session coordinator's single operation. A Live
  /// Activity registration shares the registration kind but is sent on its own
  /// schedule, so it has its own slot and cannot displace the device's.
  ///
  /// A kept event lives only as long as this instance, which serves one
  /// session. Re-sending a kept registration is safe only while no
  /// deregistration (kind 3080) comes between: the push service orders the two
  /// by `created_at`, so it would ignore the older registration while the
  /// relay confirmed it. Every deregistration first calls
  /// [deactivateRegistration], after which this instance registers nothing.
  /// The push service also ignores events older than its 7-day replay window;
  /// a kept event reaches that age only if one session retries the same
  /// unconfirmed request for a week.
  final _unconfirmedEvents =
      <({int kind, String action}), ({String request, Event event})>{};

  static String _pushControlRequest(
    NostrIdentity identity,
    String pushServicePubkey,
    String plaintext,
  ) => jsonEncode([identity.pubkey, pushServicePubkey, plaintext]);

  Event? _unconfirmedEvent(int kind, String action, String request) {
    final kept = _unconfirmedEvents[(kind: kind, action: action)];
    if (kept == null || kept.request != request) return null;
    Log.info(
      'Re-sending unconfirmed push event ${kept.event.id} (kind $kind) '
      'instead of signing a new one',
      name: 'PushNotificationService',
      category: LogCategory.system,
    );
    return kept.event;
  }

  void _keepIfUnconfirmed(
    int kind,
    String action,
    String request,
    Event event,
    PublishOutcome outcome,
  ) {
    final slot = (kind: kind, action: action);
    if (outcome.confirmed || outcome.rejectedBy.isNotEmpty) {
      _unconfirmedEvents.remove(slot);
    } else {
      _unconfirmedEvents[slot] = (request: request, event: event);
    }
  }

  static Future<String?> _deviceTimeZoneIdentifier() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  Future<({int offset, String? name})> _readTimezone() async {
    final offset = _timeZoneOffsetMinutes();
    String? name;
    try {
      name = await _timeZoneIdentifier().timeout(const Duration(seconds: 1));
    } on MissingPluginException {
      // Older native builds still register using their current UTC offset.
    } on PlatformException {
      // A platform lookup failure must not prevent push registration.
    } on TimeoutException {
      // Keep registration bounded when a platform channel does not answer.
    } on Object catch (error) {
      // The plugin uses ArgumentError for an absent native response.
      if (error is! ArgumentError) rethrow;
    }
    return (offset: offset, name: name);
  }

  /// Called on resume to update travel/DST changes without signing on every
  /// lifecycle transition. Initial registration owns its existing retry loop.
  Future<bool> registrationTimezoneChanged() async {
    final registered = _registeredTimezone;
    if (registered == null) return false;
    final current = await _readTimezone();
    return current.offset != registered.offset ||
        (current.name != null && current.name != registered.name);
  }

  bool _acceptsRegistration = true;

  static int _deviceTimeZoneOffsetMinutes() =>
      DateTime.now().timeZoneOffset.inMinutes;

  /// Whether this session still publishes registrations; false once
  /// [deactivateRegistration] ran for sign-out or an account switch.
  bool get acceptsRegistration => _acceptsRegistration;

  /// Prevents future token registration publishes for this session.
  ///
  /// Teardown cleanup may still use the captured identity to deregister the
  /// outgoing token, but active registration and token refresh must stop once
  /// sign-out or account-switch cleanup begins.
  void deactivateRegistration() {
    _acceptsRegistration = false;
  }

  /// Registers this device with the divine push service.
  ///
  /// Gets the current FCM token, NIP-44 encrypts it, and publishes a kind
  /// [pushRegistrationKind] Nostr event to the push service pubkey.
  ///
  /// Returns [PushRegistrationResult.retryableFailure] while the FCM token or
  /// a silent signer is not ready yet, so the caller can try again.
  ///
  /// Does nothing on web ([kIsWeb] is true).
  Future<PushRegistrationResult> register(
    String userPubkey, {
    FutureOr<bool> Function()? isCurrent,
  }) => _registerCurrentToken(userPubkey, isCurrent: isCurrent);

  /// Registers this device's post Live Activity with the push service.
  ///
  /// Publishes the same kind [pushRegistrationKind] event as [register], with
  /// the activity and whether notifications are allowed added to the payload.
  /// Results mean what they mean for [register].
  Future<PushRegistrationResult> registerLiveActivity(
    String userPubkey,
    LiveActivityRegistration registration, {
    required bool notificationsAuthorized,
  }) async {
    // The registration is signed by the current account, so it must be that
    // account's own activity.
    if (!pubkeysEqual(registration.ownerPubkey, userPubkey)) {
      return PushRegistrationResult.terminalFailure;
    }
    return _registerCurrentToken(
      userPubkey,
      extraPayload: {
        'notificationsAuthorized': notificationsAuthorized,
        'liveActivity': registration.liveActivityWire(),
      },
      action: 'live activity',
      recordsTimezone: false,
    );
  }

  Future<PushRegistrationResult> _registerCurrentToken(
    String userPubkey, {
    FutureOr<bool> Function()? isCurrent,
    Map<String, Object?> extraPayload = const {},
    String action = 'registration',
    bool recordsTimezone = true,
  }) async {
    if (kIsWeb) return PushRegistrationResult.terminalFailure;

    final pushServicePubkey = _configuredPushServicePubkey();
    if (pushServicePubkey == null) {
      return PushRegistrationResult.terminalFailure;
    }
    if (!await _isPublishCurrent(isCurrent)) {
      return PushRegistrationResult.terminalFailure;
    }

    String? token;
    try {
      token = await _getToken();
    } on Object catch (error) {
      Log.warning(
        'FCM token is unavailable for push notification registration: '
        '$error',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return error is Exception
          ? PushRegistrationResult.retryableFailure
          : PushRegistrationResult.terminalFailure;
    }
    if (!await _isPublishCurrent(isCurrent)) {
      return PushRegistrationResult.terminalFailure;
    }
    if (token == null) {
      Log.warning(
        'FCM token is not ready — will retry push notification registration',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return PushRegistrationResult.retryableFailure;
    }

    return _publishRegistration(
      userPubkey,
      token,
      pushServicePubkey,
      isCurrent: isCurrent,
      extraPayload: extraPayload,
      action: action,
      recordsTimezone: recordsTimezone,
    );
  }

  Future<PushRegistrationResult> registerToken(
    String userPubkey,
    String token, {
    FutureOr<bool> Function()? isCurrent,
  }) async {
    if (kIsWeb) return PushRegistrationResult.terminalFailure;
    if (userPubkey != _authService.currentIdentity?.pubkey) {
      return PushRegistrationResult.terminalFailure;
    }

    final pushServicePubkey = _configuredPushServicePubkey();
    if (pushServicePubkey == null) {
      return PushRegistrationResult.terminalFailure;
    }
    if (!await _isPublishCurrent(isCurrent)) {
      return PushRegistrationResult.terminalFailure;
    }

    return _publishRegistration(
      userPubkey,
      token,
      pushServicePubkey,
      isCurrent: isCurrent,
    );
  }

  /// Deregisters this device from the divine push service.
  ///
  /// NIP-44 encrypts the current FCM token and publishes a kind
  /// [pushDeregistrationKind] Nostr event to the push service pubkey so the
  /// service can identify and remove exactly this device's token. The push
  /// service rejects plaintext/empty content, so the token must be encrypted
  /// the same way as registration.
  ///
  /// If [signingIdentity] is provided, deregistration signs with that captured
  /// outgoing identity instead of the live auth session. This is used by
  /// teardown cleanup that may finish after AuthService clears current identity.
  ///
  /// Does nothing on web ([kIsWeb] is true).
  Future<void> deregister(
    String userPubkey, {
    FutureOr<bool> Function()? isCurrent,
    NostrIdentity? signingIdentity,
    NostrClient? publishClient,
  }) async {
    if (kIsWeb) return;

    final pushServicePubkey = _configuredPushServicePubkey();
    if (pushServicePubkey == null) return;
    if (!await _isPublishCurrent(
      isCurrent,
      checkServiceCurrent: signingIdentity == null,
    )) {
      return;
    }

    final event = signingIdentity == null
        ? await _createLiveDeregistrationEvent(pushServicePubkey)
        : await createSignedDeregistrationEvent(
            userPubkey,
            signingIdentity: signingIdentity,
            isCurrent: isCurrent,
          );
    if (!await _isPublishCurrent(
      isCurrent,
      checkServiceCurrent: signingIdentity == null,
    )) {
      return;
    }

    if (event == null) {
      return;
    }
    if (!await _isPublishCurrent(
      isCurrent,
      checkServiceCurrent: signingIdentity == null,
    )) {
      return;
    }

    await publishDeregistrationEvent(event, publishClient: publishClient);
  }

  Future<Event?> createSignedDeregistrationEvent(
    String userPubkey, {
    required NostrIdentity signingIdentity,
    FutureOr<bool> Function()? isCurrent,
  }) async {
    if (kIsWeb) return null;
    if (userPubkey != signingIdentity.pubkey) return null;

    final pushServicePubkey = _configuredPushServicePubkey();
    if (pushServicePubkey == null) return null;
    if (!await _isPublishCurrent(isCurrent, checkServiceCurrent: false)) {
      return null;
    }

    final content = await _encryptedDeregistrationContent(
      pushServicePubkey,
      signingIdentity.nip44Encrypt,
    );
    if (content == null) return null;
    if (!await _isPublishCurrent(isCurrent, checkServiceCurrent: false)) {
      return null;
    }

    final event = await _createAndSignEventWithIdentity(
      signingIdentity,
      kind: pushDeregistrationKind,
      content: content,
      tags: _deregistrationTags(pushServicePubkey),
    );
    if (!await _isPublishCurrent(isCurrent, checkServiceCurrent: false)) {
      return null;
    }
    return event;
  }

  Future<void> publishDeregistrationEvent(
    Event event, {
    NostrClient? publishClient,
  }) async {
    await _publishPushControlEvent(
      event,
      'deregistration',
      publishClient: publishClient,
    );
  }

  List<List<String>> _deregistrationTags(String pushServicePubkey) => [
    ['p', pushServicePubkey],
    ['app', pushAppIdentifier],
  ];

  /// Updates notification preferences on the divine push service.
  ///
  /// NIP-44 encrypts the list of enabled Nostr event kinds, campaign consent
  /// and the delivery mode (`deliveryMode`: `instant` or `summarized`), and
  /// publishes a kind [pushPreferencesKind] event to the push service pubkey.
  ///
  /// When [dmTickets] is given, this publishes only DM push-ticket fields,
  /// omitting kinds, campaign consent and the delivery mode. Background
  /// maintenance must not overwrite a newer preference choice another device
  /// published. The push service must support ticket-only updates before
  /// issuance is enabled.
  /// The fields are: `dmTicketHashes`, the hashes the push service accepts a DM alert
  /// for, and `dmTicketRevokedHashes`, the hashes no device may register
  /// again. Only a ticket publish passes them. Without them the payload has
  /// neither key, which leaves the push service's ticket registration as it
  /// was, so an ordinary preference change never needs a ticket read first.
  /// Both lists are sent in the order given. Revocations take priority
  /// within the combined wire limit.
  /// An empty active list is sent as an explicit `[]`: it clears the
  /// registration, which a missing key never does. A `null` revoked list is
  /// left out, leaving the push service's revoked list as it was.
  ///
  /// [isTicketWorkCurrent] rechecks eligibility for this ticket payload after
  /// signer waits and before an unconfirmed event is retried.
  /// Does nothing on web ([kIsWeb] is true).
  Future<bool> updatePreferences(
    NotificationPreferences prefs, {
    ({Set<String> active, Set<String>? revoked})? dmTickets,
    bool Function()? isTicketWorkCurrent,
  }) async {
    if (kIsWeb) return false;
    final identity = _authService.currentIdentity;
    if (identity == null) return false;

    // Sample synchronously after each awaited session check and immediately
    // before encrypting, signing or submitting the (possibly cached) event.
    bool workCurrent() =>
        dmTickets == null || (isTicketWorkCurrent?.call() ?? true);

    final pushServicePubkey = _configuredPushServicePubkey();
    if (pushServicePubkey == null) return false;
    if (!await _isIdentityCurrent(identity, null) || !workCurrent()) {
      return false;
    }
    final plaintext = jsonEncode({
      if (dmTickets == null) ...{
        'kinds': prefs.toKindsList(),
        'campaignsEnabled': prefs.campaignsEnabled,
        'deliveryMode': prefs.deliveryMode,
      },
      if (dmTickets != null) 'dmTicketHashes': dmTickets.active.toList(),
      if (dmTickets?.revoked case final revoked?)
        'dmTicketRevokedHashes': revoked.toList(),
    });
    final request = _pushControlRequest(identity, pushServicePubkey, plaintext);
    final unconfirmed = _unconfirmedEvent(
      pushPreferencesKind,
      'preferences',
      request,
    );
    if (unconfirmed != null) {
      return _publishPreferencesEvent(
        unconfirmed,
        request,
        identity.pubkey,
        canPublish: dmTickets == null ? null : isTicketWorkCurrent,
      );
    }

    int? persistedFloor;
    try {
      persistedFloor = await _readLastPreferencesCreatedAt?.call(
        identity.pubkey,
      );
    } on Object catch (error) {
      Log.warning(
        'Failed to read last preferences timestamp: $error',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
    }
    if (!await _isIdentityCurrent(identity, null) || !workCurrent()) {
      return false;
    }

    final encrypted = await identity.nip44Encrypt(
      pushServicePubkey,
      plaintext,
    );
    if (!await _isIdentityCurrent(identity, null) || !workCurrent()) {
      return false;
    }

    if (encrypted == null) {
      Log.error(
        'NIP-44 encryption failed for preferences update',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return false;
    }

    final memoryFloor = _lastPreferencesCreatedAt[identity.pubkey];
    final floor = switch ((memoryFloor, persistedFloor)) {
      (final a?, final b?) => math.max(a, b),
      (final a?, null) => a,
      (null, final b?) => b,
      (null, null) => null,
    };
    final baseCreatedAt = NostrTimestamp.fromDateTime(
      _now(),
      driftTolerance: NostrTimestamp.getDriftToleranceForKind(
        pushPreferencesKind,
      ),
    );
    final createdAt = (floor != null && baseCreatedAt <= floor)
        ? floor + 1
        : baseCreatedAt;

    final event = await _authService.createAndSignEvent(
      kind: pushPreferencesKind,
      content: encrypted,
      tags: [
        ['p', pushServicePubkey],
        ['app', pushAppIdentifier],
      ],
      createdAt: createdAt,
    );
    if (!await _isIdentityCurrent(identity, null) || !workCurrent()) {
      return false;
    }

    if (event == null) {
      Log.error(
        'Failed to sign preferences event',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return false;
    }

    return _publishPreferencesEvent(
      event,
      request,
      identity.pubkey,
      canPublish: dmTickets == null ? null : isTicketWorkCurrent,
    );
  }

  /// How many kind [pushPreferencesKind] events one page of
  /// [fetchPublishedTicketState] or [fetchPublishedPreferences] asks for.
  @visibleForTesting
  static const ticketReadLimit = 10;

  /// How many pages [fetchPublishedTicketState] reads before giving up.
  @visibleForTesting
  static const ticketReadMaxPages = 30;

  /// The DM push-ticket state the account last published.
  ///
  /// Pages back from the newest kind [pushPreferencesKind] event to find
  /// the latest value of each ticket field. An ordinary preference change
  /// omits both fields, and an active-only restriction clear omits the
  /// revocations. The push service keeps each omitted field as it was.
  ///
  /// * `active` and `latestRevoked` are the latest lists, newest first.
  /// * `revoked` is the union over every event read, newest first: that
  ///   includes the first event that supplies the last missing field.
  ///   `revokedAt` gives each the `created_at` of the newest event that listed
  ///   it. Nothing older is decrypted, and an event is decrypted once per run.
  /// * `found` is `false` when the relay ran out of events without one
  ///   carrying ticket fields. Whether that means "never published" is the
  ///   caller's call: a relay that dropped older events looks the same.
  ///   `activeFound` and `revokedFound` track each list independently.
  ///
  /// `null` when the relay could not answer, an event could not be
  /// decrypted, a full same-second page prevents proving its winning
  /// snapshot, or a field is still unknown after [ticketReadMaxPages] pages.
  /// In these cases the caller cannot safely replace the real state.
  Future<DmTicketRead?> fetchPublishedTicketState() async {
    if (kIsWeb) return null;
    final identity = _authService.currentIdentity;
    if (identity == null) return null;
    final pushServicePubkey = _configuredPushServicePubkey();
    if (pushServicePubkey == null) return null;
    final seen = <String>{};
    final revokedAt = <String, int>{};
    Set<String>? newestActive;
    Set<String>? newestRevoked;
    DmTicketRead state() => (
      active: newestActive ?? <String>{},
      latestRevoked: newestRevoked ?? <String>{},
      revoked: {...revokedAt.keys},
      revokedAt: revokedAt,
      found: newestActive != null || newestRevoked != null,
      activeFound: newestActive != null,
      revokedFound: newestRevoked != null,
    );
    int? until;
    for (var page = 0; page < ticketReadMaxPages; page++) {
      final events = await _queryPublished(
        identity,
        pushServicePubkey,
        untils: [until],
      );
      if (events == null) return null;
      final fullPage = events.length >= ticketReadLimit;
      // A full page may omit a lower-ID event at its oldest second. Only
      // newer seconds are complete; defer that boundary without marking its
      // IDs seen until an inclusive page also reaches an older second or ends.
      final boundary = fullPage
          ? events.map((event) => event.createdAt).reduce(math.min)
          : null;
      final own = _ownNewestFirst(
        identity,
        events.where(
          (event) =>
              !seen.contains(event.id) &&
              (boundary == null || event.createdAt > boundary),
        ),
      );
      // A full bucket with no safe events cannot establish its winning
      // snapshot. Never decrement until and silently skip a possible clear.
      if (fullPage && (own.isEmpty || (until != null && boundary! >= until))) {
        return null;
      }
      for (final event in own) {
        seen.add(event.id);
        var fields = _ticketFieldsByEventId[event.id];
        if (fields == null) {
          final decoded = await _decryptPublished(
            identity,
            pushServicePubkey,
            event,
          );
          if (decoded == null) return null;
          fields = (
            active: _hashList(decoded['dmTicketHashes']),
            revoked: _hashList(decoded['dmTicketRevokedHashes']),
          );
          _rememberTicketFields(event.id, fields);
        }
        newestActive ??= fields.active;
        newestRevoked ??= fields.revoked;
        for (final hash in fields.revoked ?? const <String>{}) {
          revokedAt.putIfAbsent(hash, () => event.createdAt);
        }
        if (newestActive != null && newestRevoked != null) return state();
      }
      // A short page proves its oldest second complete and ends the read.
      if (!fullPage) return state();
      // Inclusive: the boundary was deferred, so its events remain unseen.
      until = boundary;
    }
    return null;
  }

  /// The choices in the newest record an app without account sync may have
  /// sent: the defaults when there is none, `null` when the relay did not
  /// answer or the account changed.
  ///
  /// For an account that holds no synced choice but those this device added.
  /// A record with a `deliveryMode` then has nothing to add, because apps that
  /// send one sync choices. Versions 1.0.27 to 1.0.39 synced too, but their
  /// records look like older ones and count as a choice. A choice sent after
  /// [_deliveryModeIntroducedAt] is missed behind a full page of newer records.
  ///
  /// Throws a [FormatException] when a record could not be decrypted.
  Future<NotificationPreferences?> fetchPublishedPreferences() async {
    final identity = _authService.currentIdentity;
    final pushServicePubkey = _configuredPushServicePubkey();
    if (identity == null || pushServicePubkey == null) return null;
    // Those apps add a record at every launch, so also look where none of them
    // existed yet.
    final events = await _queryPublished(
      identity,
      pushServicePubkey,
      untils: [null, _deliveryModeIntroducedAt],
    );
    if (events == null) return null;
    for (final event in _ownNewestFirst(identity, events)) {
      final record = await _decryptPublished(
        identity,
        pushServicePubkey,
        event,
      );
      if (record == null) {
        if (!await _isIdentityCurrent(identity, null)) return null;
        throw const FormatException('Undecryptable push preferences');
      }
      final kinds = record['kinds'];
      if (kinds is! List || record.containsKey('deliveryMode')) continue;
      final preferences = NotificationPreferences.fromKindsList(
        kinds.whereType<int>().toList(),
      );
      return preferences.copyWith(
        campaignsEnabled: record['campaignsEnabled'] == true,
        // Apps from before the switch existed left new posts out. Only the date
        // hints at them: one that was updated late counts as a choice.
        newPostsEnabled:
            preferences.newPostsEnabled ||
            event.createdAt < _newPostsSwitchIntroducedAt,
      );
    }
    return const NotificationPreferences();
  }

  /// When the first app that could switch new posts off was built (#6517).
  static final int _newPostsSwitchIntroducedAt =
      DateTime.utc(2026, 8, 8, 4, 36).millisecondsSinceEpoch ~/ 1000;

  /// When the first app that sends a `deliveryMode` was built (#11983).
  static final int _deliveryModeIntroducedAt =
      DateTime.utc(2026, 12, 11, 14, 42).millisecondsSinceEpoch ~/ 1000;

  /// The account's kind [pushPreferencesKind] events: for each of [untils] the
  /// newest [ticketReadLimit] at or before it. `null` when the relay could not
  /// answer or the account changed.
  Future<List<Event>?> _queryPublished(
    NostrIdentity identity,
    String pushServicePubkey, {
    required List<int?> untils,
  }) async {
    final QueryResult result;
    try {
      result = await _nostrClient.readEvents(
        [
          for (final until in untils)
            Filter(
              authors: [identity.pubkey],
              kinds: const [pushPreferencesKind],
              p: [pushServicePubkey],
              limit: ticketReadLimit,
              until: until,
            ),
        ],
        // The relay the preferences are published to, and only that one:
        // another pool relay never holds them, so waiting on it could only
        // turn a readable answer into a timeout.
        tempRelays: [_environmentConfig.relayUrl],
        relayTypes: const [RelayType.temp],
        useCache: false,
        requireAllRelaysSettled: true,
      );
    } on Object catch (error) {
      Log.warning(
        'Could not read published push preferences: ${error.runtimeType}',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return null;
    }
    if (!await _isIdentityCurrent(identity, null)) return null;
    // An EOSE can still withhold events. Treat that as an unknown state,
    // especially when an empty answer would otherwise import defaults.
    if (!result.isComplete ||
        result.authRestrictedRelays.isNotEmpty ||
        result.cappedWithoutEvents.isNotEmpty) {
      return null;
    }
    return result.events;
  }

  List<Event> _ownNewestFirst(NostrIdentity identity, Iterable<Event> events) =>
      [
        for (final event in events)
          if (event.pubkey == identity.pubkey &&
              event.kind == pushPreferencesKind)
            event,
      ]..sort((a, b) {
        final timeOrder = b.createdAt.compareTo(a.createdAt);
        // Match the push service's per-field stamp: lower full event ID wins
        // when two snapshots share a second.
        return timeOrder != 0 ? timeOrder : a.id.compareTo(b.id);
      });

  /// What [event] told the push service. `null` when it could not be
  /// decrypted or the account changed.
  Future<Map<String, dynamic>?> _decryptPublished(
    NostrIdentity identity,
    String pushServicePubkey,
    Event event,
  ) async {
    final Object? decoded;
    try {
      final plaintext = await identity.nip44Decrypt(
        pushServicePubkey,
        event.content,
      );
      decoded = plaintext == null ? null : jsonDecode(plaintext);
    } on Object catch (error) {
      Log.warning(
        'Could not decrypt published push preferences: ${error.runtimeType}',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return null;
    }
    if (!await _isIdentityCurrent(identity, null)) return null;
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  /// The ticket fields of kind [pushPreferencesKind] events already
  /// decrypted, by event id, oldest first. An event never changes, and each
  /// decryption is a signer operation, a round trip for a remote signer.
  /// Hashes only, in memory only.
  final _ticketFieldsByEventId =
      <String, ({Set<String>? active, Set<String>? revoked})>{};

  /// How many events [_ticketFieldsByEventId] keeps.
  @visibleForTesting
  static const ticketFieldCacheSize = 64;

  void _rememberTicketFields(
    String eventId,
    ({Set<String>? active, Set<String>? revoked}) fields,
  ) {
    _ticketFieldsByEventId[eventId] = fields;
    while (_ticketFieldsByEventId.length > ticketFieldCacheSize) {
      _ticketFieldsByEventId.remove(_ticketFieldsByEventId.keys.first);
    }
  }

  // Sixteen bytes encode as 21 full base64url digits and two final bits.
  // Only these four final digits have zeroes in all four unused bit positions.
  static final _canonicalHash = RegExp(r'^[A-Za-z0-9_-]{21}[AQgw]$');

  /// Only an array replaces the field, including one with no valid hashes.
  static Set<String>? _hashList(Object? value) {
    if (value is! List) return null;
    return {
      for (final hash in value)
        if (hash is String &&
            hash.length == 22 &&
            _canonicalHash.hasMatch(hash))
          hash,
    };
  }

  Future<bool> _publishPreferencesEvent(
    Event event,
    String request,
    String pubkey, {
    bool Function()? canPublish,
  }) async {
    final outcome = await _publishPushControlEvent(
      event,
      'preferences',
      canPublish: canPublish,
    );
    _keepIfUnconfirmed(
      pushPreferencesKind,
      'preferences',
      request,
      event,
      outcome,
    );
    if (outcome.confirmed || outcome.noResponseFrom.isNotEmpty) {
      final previous = _lastPreferencesCreatedAt[pubkey];
      final updated = previous == null
          ? event.createdAt
          : math.max(previous, event.createdAt);
      _lastPreferencesCreatedAt[pubkey] = updated;
      if (previous == null || updated > previous) {
        try {
          await _writeLastPreferencesCreatedAt?.call(pubkey, updated);
        } on Object catch (error) {
          Log.warning(
            'Failed to persist last preferences timestamp: $error',
            name: 'PushNotificationService',
            category: LogCategory.system,
          );
        }
      }
    }
    return outcome.confirmed;
  }

  /// Handles a foreground FCM message by displaying a local notification.
  ///
  /// Extracts `title` and `body` from [data]. Falls back to `'Divine'` as
  /// the title when absent. Skips display when `body` is missing.
  Future<void> handleForegroundMessage(Map<String, dynamic> data) async {
    final body = data['body'] as String?;
    if (body == null) {
      Log.warning(
        'Foreground message missing body — skipping local notification',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return;
    }

    final title = (data['title'] as String?) ?? 'Divine';

    // Carry the normalized tap payload so a tap on this foreground-displayed
    // notification routes through the shared contract exactly like a
    // background/system-push tap (previously the payload was dropped here, so
    // foreground taps could not deep-link).
    await _notificationService.sendLocal(
      title: title,
      body: body,
      payload: jsonEncode(localNotificationTapPayload(data)),
    );
  }

  /// Releases resources held by this service.
  void dispose() {}

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<PushRegistrationResult> _publishRegistration(
    String userPubkey,
    String token,
    String pushServicePubkey, {
    FutureOr<bool> Function()? isCurrent,
    Map<String, Object?> extraPayload = const {},
    String action = 'registration',
    bool recordsTimezone = true,
  }) async {
    final identity = _authService.currentIdentity;
    if (identity == null || identity.pubkey != userPubkey) {
      return PushRegistrationResult.terminalFailure;
    }
    final beforeEncryption = await _registrationIdentityFailure(
      identity,
      isCurrent,
    );
    if (beforeEncryption != null) return beforeEncryption;

    final timezone = await _readTimezone();
    if (await _registrationIdentityFailure(identity, isCurrent)
        case final failure?) {
      return failure;
    }
    final supportsYearInReview = _readSupportsYearInReview?.call() ?? false;
    final previousRecapRegistration = _lastRecapRegistration;
    final recapChangedAfter =
        previousRecapRegistration != null &&
            previousRecapRegistration.enabled != supportsYearInReview
        ? previousRecapRegistration.createdAt
        : null;
    // The push service resolves same-second registrations by event ID. Let
    // the coordinator retry a capability change in a later second, without
    // dating a registration ahead of a possible sign-out.
    if (recapChangedAfter != null &&
        _now().millisecondsSinceEpoch ~/ 1000 <= recapChangedAfter) {
      return PushRegistrationResult.retryableFailure;
    }
    final plaintext = jsonEncode({
      'token': token,
      'timezoneOffsetMinutes': timezone.offset,
      'campaignTargetTypes': [
        ...NotificationWireValues.campaignTargetTypes,
        if (supportsYearInReview) NotificationWireValues.yearInReview,
      ],
      ...?_deviceMetadata?.toJson(),
      if (_deviceMetadata?.supportsDirectMessageRouting ?? false)
        'directMessageRouting': true,
      if (timezone.name != null) 'timezone': timezone.name,
      ...extraPayload,
    });
    final request = _pushControlRequest(identity, pushServicePubkey, plaintext);
    final unconfirmed = _unconfirmedEvent(
      pushRegistrationKind,
      action,
      request,
    );
    if (unconfirmed != null) {
      return _publishRegistrationEvent(
        unconfirmed,
        request,
        timezone,
        action: action,
        recordsTimezone: recordsTimezone,
      );
    }

    String? encrypted;
    try {
      encrypted = await identity.nip44Encrypt(
        pushServicePubkey,
        plaintext,
      );
    } on Exception catch (error) {
      Log.warning(
        'Push registration encryption unavailable (${error.runtimeType})',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return await _registrationIdentityFailure(identity, isCurrent) ??
          _signerUnavailableResult();
    }
    final afterEncryption = await _registrationIdentityFailure(
      identity,
      isCurrent,
    );
    if (afterEncryption != null) return afterEncryption;

    if (encrypted == null) {
      Log.error(
        'NIP-44 encryption failed for token registration',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return _signerUnavailableResult();
    }

    final expirationTimestamp =
        DateTime.now()
            .add(const Duration(days: pushTokenExpirationDays))
            .millisecondsSinceEpoch ~/
        1000;

    final event = await _authService.createAndSignEvent(
      kind: pushRegistrationKind,
      content: encrypted,
      tags: [
        ['p', pushServicePubkey],
        ['app', pushAppIdentifier],
        ['expiration', expirationTimestamp.toString()],
      ],
    );
    final afterSigning = await _registrationIdentityFailure(
      identity,
      isCurrent,
    );
    if (afterSigning != null) return afterSigning;

    if (event == null) {
      Log.error(
        'Failed to sign registration event',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return _signerUnavailableResult();
    }

    if (recapChangedAfter != null && event.createdAt <= recapChangedAfter) {
      return PushRegistrationResult.retryableFailure;
    }
    if (_readSupportsYearInReview != null &&
        (previousRecapRegistration == null ||
            event.createdAt >= previousRecapRegistration.createdAt)) {
      _lastRecapRegistration = (
        enabled: supportsYearInReview,
        createdAt: event.createdAt,
      );
    }
    return _publishRegistrationEvent(
      event,
      request,
      timezone,
      action: action,
      recordsTimezone: recordsTimezone,
    );
  }

  Future<PushRegistrationResult> _publishRegistrationEvent(
    Event event,
    String request,
    ({int offset, String? name}) timezone, {
    required String action,
    required bool recordsTimezone,
  }) async {
    final outcome = await _publishPushControlEvent(event, action);
    _keepIfUnconfirmed(pushRegistrationKind, action, request, event, outcome);
    if (outcome.confirmed) {
      // A Live Activity registration does not refresh the device's
      // notification timezone, so it must not hide a later change from
      // registrationTimezoneChanged().
      if (recordsTimezone) _registeredTimezone = timezone;
      return PushRegistrationResult.published;
    }
    if (outcome.rejectedBy.isNotEmpty) {
      return PushRegistrationResult.terminalFailure;
    }
    // No-response is ambiguous: the relay may have stored the event, but it can
    // also mean the pool repaired a half-open socket for the next attempt.
    if (outcome.noResponseFrom.isNotEmpty) {
      return PushRegistrationResult.uncertainFailure;
    }
    // Nothing accepted, rejected or stayed silent: the event was never written
    // to a relay. The named relay lands in unreachableTargets, so the outcome
    // is not literally empty.
    return PushRegistrationResult.retryableFailure;
  }

  Future<PushRegistrationResult?> _registrationIdentityFailure(
    NostrIdentity identity,
    FutureOr<bool> Function()? isCurrent,
  ) async {
    if (!await _isPublishCurrent(isCurrent)) {
      return PushRegistrationResult.terminalFailure;
    }
    final current = _authService.currentIdentity;
    if (current?.pubkey != identity.pubkey) {
      return PushRegistrationResult.terminalFailure;
    }
    if (identical(current, identity)) return null;
    // An in-flight same-account silent upgrade must wake another attempt,
    // not stop the coordinator while it deliberately reuses the client.
    return _signerUnavailableResult();
  }

  PushRegistrationResult _signerUnavailableResult() {
    final identity = _authService.currentIdentity;
    // Retry silent local/Keycast recovery, including an offline OAuth restore.
    // External signers can require approval: never repeatedly prompt on denial.
    if (identity is PubkeyOnlyNostrIdentity ||
        (identity?.signsWithLocalKey ?? false) ||
        (identity?.signsRemotelyNonInteractive ?? false)) {
      return PushRegistrationResult.retryableFailure;
    }
    return PushRegistrationResult.terminalFailure;
  }

  Future<PublishOutcome> _publishPushControlEvent(
    Event event,
    String action, {
    NostrClient? publishClient,
    bool Function()? canPublish,
  }) async {
    final relayUrl = _environmentConfig.relayUrl;
    final outcome = await (publishClient ?? _nostrClient).publishEventAwaitOk(
      event,
      targetRelays: [relayUrl],
      timeout: _pushControlPublishTimeout,
      canPublish: canPublish,
    );

    final outcomeDetails =
        'eventId=${event.id}, relay=$relayUrl, acceptedBy=${outcome.acceptedBy}, '
        'rejectedBy=${outcome.rejectionCategories}, '
        'noResponseFrom=${outcome.noResponseFrom}, '
        'unreachableTargets=${outcome.unreachableTargets}';

    if (outcome.confirmed) {
      Log.info(
        'Push notification $action accepted by relay: $outcomeDetails',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
    } else {
      Log.error(
        'Push notification $action not accepted by relay: $outcomeDetails',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
    }
    return outcome;
  }

  /// Builds the live-session deregistration event: NIP-44 encrypts the current
  /// FCM token for [pushServicePubkey] and signs a kind [pushDeregistrationKind]
  /// event with the live signer. Returns null when the token is unavailable or
  /// encryption fails (both already logged).
  Future<Event?> _createLiveDeregistrationEvent(
    String pushServicePubkey,
  ) async {
    final identity = _authService.currentIdentity;
    if (identity == null) return null;
    final content = await _encryptedDeregistrationContent(
      pushServicePubkey,
      identity.nip44Encrypt,
    );
    if (content == null || !await _isIdentityCurrent(identity, null)) {
      return null;
    }

    final event = await _authService.createAndSignEvent(
      kind: pushDeregistrationKind,
      content: content,
      tags: _deregistrationTags(pushServicePubkey),
    );
    if (!await _isIdentityCurrent(identity, null)) return null;
    if (event == null) {
      Log.error(
        'Failed to sign deregistration event',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
    }
    return event;
  }

  /// Fetches the current FCM token and NIP-44 encrypts `{"token": <token>}` for
  /// [pushServicePubkey] using [nip44Encrypt], so a deregistration event tells
  /// the push service which token to remove (it rejects empty/plaintext
  /// content). Returns null (and logs) when the token is unavailable or
  /// encryption fails.
  Future<String?> _encryptedDeregistrationContent(
    String pushServicePubkey,
    Future<String?> Function(String pubkey, String plaintext) nip44Encrypt,
  ) async {
    final token = await _getToken();
    if (token == null) {
      Log.warning(
        'FCM token is null — skipping push notification deregistration',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return null;
    }

    final encrypted = await nip44Encrypt(
      pushServicePubkey,
      jsonEncode({'token': token}),
    );
    if (encrypted == null) {
      Log.error(
        'NIP-44 encryption failed for token deregistration',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
    }
    return encrypted;
  }

  Future<Event?> _createAndSignEventWithIdentity(
    NostrIdentity identity, {
    required int kind,
    required String content,
    required List<List<String>> tags,
  }) async {
    try {
      final driftTolerance = NostrTimestamp.getDriftToleranceForKind(kind);
      final event = Event(
        identity.pubkey,
        kind,
        List<List<String>>.from(tags),
        content,
        createdAt: NostrTimestamp.now(driftTolerance: driftTolerance),
      );
      final signedEvent = await identity.signEvent(event);
      if (signedEvent == null ||
          !signedEvent.isSigned ||
          !signedEvent.isValid) {
        Log.error(
          'Failed to sign deregistration event with captured identity',
          name: 'PushNotificationService',
          category: LogCategory.system,
        );
        return null;
      }
      return signedEvent;
    } catch (e) {
      Log.error(
        'Failed to create or sign deregistration event: $e',
        name: 'PushNotificationService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Same-account signer upgrades are picked up on the next operation. A
  /// change during encryption/signing must not mix two identity lifetimes.
  Future<bool> _isIdentityCurrent(
    NostrIdentity identity,
    FutureOr<bool> Function()? isCurrent,
  ) async =>
      await _isPublishCurrent(isCurrent) &&
      identical(_authService.currentIdentity, identity);

  Future<bool> _isPublishCurrent(
    FutureOr<bool> Function()? isCurrent, {
    bool checkServiceCurrent = true,
  }) async {
    if (checkServiceCurrent && !_acceptsRegistration) {
      return false;
    }
    if (checkServiceCurrent && _isCurrent != null && !await _isCurrent()) {
      return false;
    }
    return isCurrent == null || await isCurrent();
  }

  String? _configuredPushServicePubkey() {
    final pushServicePubkey = _environmentConfig.pushServicePubkey;
    final isPlaceholder = pushServicePubkey.startsWith('TODO_');
    final isValidHex = NostrHexUtils.isValidPubkey(pushServicePubkey);

    if (!isPlaceholder && isValidHex) {
      return pushServicePubkey;
    }

    Log.warning(
      'Push service pubkey is not configured for ${_environmentConfig.displayName} '
      '— skipping push notification sync',
      name: 'PushNotificationService',
      category: LogCategory.system,
    );
    return null;
  }
}
