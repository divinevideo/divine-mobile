// ABOUTME: Direct tests for push registration against Nostr session readiness.
// ABOUTME: Complements the provider-level push notification sync suite.

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/push_notification_service.dart';
import 'package:openvine/services/push_notification_session_coordinator.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockNostrSigner extends Mock implements NostrSigner {}

class _MockPushNotificationService extends Mock
    implements PushNotificationService {}

NotificationSettings _settings(AuthorizationStatus status) =>
    NotificationSettings(
      alert: AppleNotificationSetting.enabled,
      announcement: AppleNotificationSetting.disabled,
      authorizationStatus: status,
      badge: AppleNotificationSetting.enabled,
      carPlay: AppleNotificationSetting.disabled,
      criticalAlert: AppleNotificationSetting.disabled,
      lockScreen: AppleNotificationSetting.enabled,
      notificationCenter: AppleNotificationSetting.enabled,
      providesAppNotificationSettings: AppleNotificationSetting.disabled,
      showPreviews: AppleShowPreviewSetting.always,
      sound: AppleNotificationSetting.enabled,
      timeSensitive: AppleNotificationSetting.disabled,
    );

void main() {
  group(PushNotificationSessionCoordinator, () {
    late _MockAuthService authService;
    late _MockFirebaseMessaging messaging;
    late _MockNostrClient client;
    late NostrIdentity identity;
    late _MockPushNotificationService pushService;
    late StreamController<String> tokenRefreshes;
    late NostrSessionReadiness readiness;
    late PushNotificationSessionCoordinator coordinator;

    setUp(() {
      authService = _MockAuthService();
      messaging = _MockFirebaseMessaging();
      client = _MockNostrClient();
      identity = KeycastNostrIdentity(
        pubkey: 'a' * 64,
        rpcSigner: _MockNostrSigner(),
      );
      pushService = _MockPushNotificationService();
      tokenRefreshes = StreamController<String>.broadcast();
      readiness = const NostrSessionReadiness.signedOut();
      when(
        () => messaging.onTokenRefresh,
      ).thenAnswer((_) => tokenRefreshes.stream);
      when(() => messaging.getNotificationSettings()).thenAnswer(
        (_) async => _settings(AuthorizationStatus.authorized),
      );
      when(() => authService.currentIdentity).thenReturn(identity);
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn('a' * 64);
      when(
        () => pushService.register(any(), isCurrent: any(named: 'isCurrent')),
      ).thenAnswer((_) async => PushRegistrationResult.published);
      coordinator = PushNotificationSessionCoordinator(
        authService: authService,
        firebaseMessaging: messaging,
        readReadiness: () => readiness,
        readPushService: () => pushService,
        readCleanupClientFactory: () =>
            (_) => _MockNostrClient(),
      );
    });

    tearDown(() async {
      coordinator.dispose();
      await tokenRefreshes.close();
    });

    test('does not register for identity-known readiness', () async {
      readiness = NostrSessionReadiness.identityKnown(pubkey: 'a' * 64);

      coordinator.handleReadiness(readiness);
      await pumpEventQueue();

      verifyNever(messaging.getNotificationSettings);
      verifyNever(
        () => pushService.register(any(), isCurrent: any(named: 'isCurrent')),
      );
    });

    test(
      'refreshes registration when metadata changes during a send',
      () async {
        readiness = NostrSessionReadiness.nostrReady(
          pubkey: identity.pubkey,
          client: client,
        );
        final publishing = Completer<PushRegistrationResult>();
        var attempts = 0;
        when(
          () => pushService.register(any(), isCurrent: any(named: 'isCurrent')),
        ).thenAnswer((_) {
          attempts++;
          return attempts == 1
              ? publishing.future
              : Future.value(PushRegistrationResult.published);
        });
        coordinator.handleReadiness(readiness);
        await pumpEventQueue();
        expect(attempts, 1);
        coordinator.handleReadiness(
          readiness,
          registrationMetadataChanged: true,
        );
        publishing.complete(PushRegistrationResult.published);
        await pumpEventQueue();
        expect(attempts, 2);
      },
    );

    test(
      'resume refreshes a changed timezone only for the active session',
      () async {
        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'a' * 64,
          client: client,
        );
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);
        clearInteractions(pushService);
        when(pushService.registrationTimezoneChanged)
            .thenAnswer((_) async => false);
        await coordinator.handleAppResumed();
        verifyNever(
          () => pushService.register(any(), isCurrent: any(named: 'isCurrent')),
        );
        when(pushService.registrationTimezoneChanged)
            .thenAnswer((_) async => true);
        await coordinator.handleAppResumed();
        await pumpEventQueue(times: 2);
        verify(
          () => pushService.register(
            'a' * 64,
            isCurrent: any(named: 'isCurrent'),
          ),
        ).called(1);
      },
    );

    test('disposed coordinator ignores an in-flight timezone result', () async {
      readiness = NostrSessionReadiness.nostrReady(
        pubkey: 'a' * 64,
        client: client,
      );
      coordinator.handleReadiness(readiness);
      await pumpEventQueue(times: 2);
      clearInteractions(pushService);
      final lookup = Completer<bool>();
      when(pushService.registrationTimezoneChanged)
          .thenAnswer((_) => lookup.future);
      final refresh = coordinator.handleAppResumed();
      coordinator.dispose();
      lookup.complete(true);
      await refresh;
      verifyNever(
        () => pushService.register(any(), isCurrent: any(named: 'isCurrent')),
      );
    });

    test(
      'a stale timezone result cannot register a replacement session',
      () async {
        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'a' * 64,
          client: client,
        );
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);
        clearInteractions(pushService);
        final lookup = Completer<bool>();
        when(pushService.registrationTimezoneChanged)
            .thenAnswer((_) => lookup.future);
        final refresh = coordinator.handleAppResumed();

        final replacement = _MockNostrClient();
        when(() => replacement.hasKeys).thenReturn(true);
        when(() => replacement.publicKey).thenReturn('b' * 64);
        when(() => authService.currentIdentity).thenReturn(
          KeycastNostrIdentity(
            pubkey: 'b' * 64,
            rpcSigner: _MockNostrSigner(),
          ),
        );
        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'b' * 64,
          client: replacement,
        );
        lookup.complete(true);
        await refresh;
        await pumpEventQueue(times: 2);

        verifyNever(
          () => pushService.register(any(), isCurrent: any(named: 'isCurrent')),
        );
      },
    );

    test('registers once the matching signer-backed client is ready', () async {
      readiness = NostrSessionReadiness.nostrReady(
        pubkey: 'a' * 64,
        client: client,
      );

      coordinator.handleReadiness(readiness);
      await pumpEventQueue(times: 2);

      verify(messaging.getNotificationSettings).called(1);
      verify(
        () => pushService.register(
          'a' * 64,
          isCurrent: any(named: 'isCurrent'),
        ),
      ).called(1);
    });

    test(
      'defers requestPermission for notDetermined until the prompt gate '
      'completes',
      () async {
        final gate = Completer<void>();
        var gateCalls = 0;
        coordinator.dispose();
        coordinator = PushNotificationSessionCoordinator(
          authService: authService,
          firebaseMessaging: messaging,
          readReadiness: () => readiness,
          readPushService: () => pushService,
          readCleanupClientFactory: () =>
              (_) => _MockNostrClient(),
          waitForPermissionPrompt: ({required cancel}) {
            gateCalls += 1;
            return Future.any([gate.future, cancel]);
          },
        );

        when(() => messaging.getNotificationSettings()).thenAnswer(
          (_) async => _settings(AuthorizationStatus.notDetermined),
        );
        when(
          () => messaging.requestPermission(
            alert: any(named: 'alert'),
            announcement: any(named: 'announcement'),
            badge: any(named: 'badge'),
            carPlay: any(named: 'carPlay'),
            criticalAlert: any(named: 'criticalAlert'),
            provisional: any(named: 'provisional'),
            sound: any(named: 'sound'),
            providesAppNotificationSettings: any(
              named: 'providesAppNotificationSettings',
            ),
          ),
        ).thenAnswer((_) async => _settings(AuthorizationStatus.authorized));

        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'a' * 64,
          client: client,
        );
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);

        expect(gateCalls, 1);
        verifyNever(
          () => messaging.requestPermission(
            alert: any(named: 'alert'),
            announcement: any(named: 'announcement'),
            badge: any(named: 'badge'),
            carPlay: any(named: 'carPlay'),
            criticalAlert: any(named: 'criticalAlert'),
            provisional: any(named: 'provisional'),
            sound: any(named: 'sound'),
            providesAppNotificationSettings: any(
              named: 'providesAppNotificationSettings',
            ),
          ),
        );

        gate.complete();
        await pumpEventQueue(times: 3);

        verify(
          () => messaging.requestPermission(
            alert: any(named: 'alert'),
            announcement: any(named: 'announcement'),
            badge: any(named: 'badge'),
            carPlay: any(named: 'carPlay'),
            criticalAlert: any(named: 'criticalAlert'),
            provisional: any(named: 'provisional'),
            sound: any(named: 'sound'),
            providesAppNotificationSettings: any(
              named: 'providesAppNotificationSettings',
            ),
          ),
        ).called(1);
        verify(
          () => pushService.register(
            'a' * 64,
            isCurrent: any(named: 'isCurrent'),
          ),
        ).called(1);
      },
    );

    test(
      'skips the prompt gate when notification permission is already decided',
      () async {
        var gateCalls = 0;
        coordinator.dispose();
        coordinator = PushNotificationSessionCoordinator(
          authService: authService,
          firebaseMessaging: messaging,
          readReadiness: () => readiness,
          readPushService: () => pushService,
          readCleanupClientFactory: () =>
              (_) => _MockNostrClient(),
          waitForPermissionPrompt: ({required cancel}) async {
            gateCalls += 1;
          },
        );

        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'a' * 64,
          client: client,
        );
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);

        expect(gateCalls, 0);
        verify(
          () => pushService.register(
            'a' * 64,
            isCurrent: any(named: 'isCurrent'),
          ),
        ).called(1);
      },
    );

    test(
      'cancels the deferred prompt without requesting permission when the '
      'session signs out before playback',
      () async {
        final gate = Completer<void>();
        var cancelled = false;
        coordinator.dispose();
        coordinator = PushNotificationSessionCoordinator(
          authService: authService,
          firebaseMessaging: messaging,
          readReadiness: () => readiness,
          readPushService: () => pushService,
          readCleanupClientFactory: () =>
              (_) => _MockNostrClient(),
          waitForPermissionPrompt: ({required cancel}) {
            unawaited(cancel.whenComplete(() => cancelled = true));
            return Future.any([gate.future, cancel]);
          },
        );

        when(() => messaging.getNotificationSettings()).thenAnswer(
          (_) async => _settings(AuthorizationStatus.notDetermined),
        );

        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'a' * 64,
          client: client,
        );
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);

        readiness = const NostrSessionReadiness.signedOut();
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);

        expect(cancelled, isTrue);
        verifyNever(
          () => messaging.requestPermission(
            alert: any(named: 'alert'),
            announcement: any(named: 'announcement'),
            badge: any(named: 'badge'),
            carPlay: any(named: 'carPlay'),
            criticalAlert: any(named: 'criticalAlert'),
            provisional: any(named: 'provisional'),
            sound: any(named: 'sound'),
            providesAppNotificationSettings: any(
              named: 'providesAppNotificationSettings',
            ),
          ),
        );
      },
    );

    test(
      'skips requestPermission if permission became authorized while waiting '
      'on the prompt gate',
      () async {
        final gate = Completer<void>();
        var settingsReads = 0;
        coordinator.dispose();
        coordinator = PushNotificationSessionCoordinator(
          authService: authService,
          firebaseMessaging: messaging,
          readReadiness: () => readiness,
          readPushService: () => pushService,
          readCleanupClientFactory: () =>
              (_) => _MockNostrClient(),
          waitForPermissionPrompt: ({required cancel}) =>
              Future.any([gate.future, cancel]),
        );

        when(() => messaging.getNotificationSettings()).thenAnswer((_) async {
          settingsReads += 1;
          return _settings(
            settingsReads == 1
                ? AuthorizationStatus.notDetermined
                : AuthorizationStatus.authorized,
          );
        });

        readiness = NostrSessionReadiness.nostrReady(
          pubkey: 'a' * 64,
          client: client,
        );
        coordinator.handleReadiness(readiness);
        await pumpEventQueue(times: 2);

        gate.complete();
        await pumpEventQueue(times: 3);

        expect(settingsReads, 2);
        verifyNever(
          () => messaging.requestPermission(
            alert: any(named: 'alert'),
            announcement: any(named: 'announcement'),
            badge: any(named: 'badge'),
            carPlay: any(named: 'carPlay'),
            criticalAlert: any(named: 'criticalAlert'),
            provisional: any(named: 'provisional'),
            sound: any(named: 'sound'),
            providesAppNotificationSettings: any(
              named: 'providesAppNotificationSettings',
            ),
          ),
        );
        verify(
          () => pushService.register(
            'a' * 64,
            isCurrent: any(named: 'isCurrent'),
          ),
        ).called(1);
      },
    );
  });
}
