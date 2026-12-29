// ABOUTME: Tests for PushNotificationService covering FCM token registration,
// ABOUTME: deregistration, preference updates, and foreground message handling.

import 'dart:async';
import 'dart:convert';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:dm_repository/dm_repository.dart' show DmPushTickets;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:nostr_sdk/signer/signer_failure.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/notification_helpers.dart'
    show localNotificationTapPayload;
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/services/push_device_metadata.dart';
import 'package:openvine/services/push_notification_service.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockNotificationService extends Mock implements NotificationService {}

class _MockNostrSigner extends Mock implements NostrSigner {}

class _MockLocalIdentity extends Mock implements LocalNostrIdentity {}

enum _SignerFailure {
  encryptionReturnsNull('NIP-44 encryption returns null'),
  encryptionThrows('NIP-44 encryption throws'),
  signatureReturnsNull('event signing returns null');

  const _SignerFailure(this.label);

  final String label;
}

enum _SignerKind {
  keycast('a Keycast identity', retries: true),
  offlineRestore('an offline-restored identity', retries: true),
  localKey('a local-key identity', retries: true),
  bunker('a Bunker identity', retries: false);

  const _SignerKind(this.label, {required this.retries});

  final String label;

  /// Whether the signer can recover silently, so registration is retried.
  final bool retries;
}

class _FakeEvent extends Fake implements Event {
  @override
  String get id => 'push-control-event-id';

  @override
  int get createdAt => 1700000000;
}

class _MockEvent extends Mock implements Event {}

_MockEvent _eventWithId(String id, {int createdAt = 1700000000}) {
  final event = _MockEvent();
  when(() => event.id).thenReturn(id);
  when(() => event.createdAt).thenReturn(createdAt);
  return event;
}

class _ConfiguredEnvironmentConfig extends EnvironmentConfig {
  const _ConfiguredEnvironmentConfig({
    required super.environment,
    required this.configuredPushServicePubkey,
  });

  final String configuredPushServicePubkey;

  @override
  String get pushServicePubkey => configuredPushServicePubkey;
}

void main() {
  late _MockAuthService mockAuthService;
  late _MockNostrClient mockNostrClient;
  late _MockNotificationService mockNotificationService;
  late _MockNostrSigner mockNostrSigner;

  const testPubkey =
      'abcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890';
  const testToken = 'fcm-test-token-abc123';
  const encryptedPayload = 'encrypted-payload-xyz';
  const testTimeZoneOffsetMinutes = -300;
  const pushPublishTimeout = Duration(seconds: 5);

  const configuredPushServicePubkey =
      '1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef';

  const testEnvironment = _ConfiguredEnvironmentConfig(
    environment: AppEnvironment.staging,
    configuredPushServicePubkey: configuredPushServicePubkey,
  );

  const placeholderEnvironment = _ConfiguredEnvironmentConfig(
    environment: AppEnvironment.staging,
    configuredPushServicePubkey: 'TODO_TEST_PUBKEY',
  );

  setUp(() {
    mockAuthService = _MockAuthService();
    mockNostrClient = _MockNostrClient();
    mockNotificationService = _MockNotificationService();
    mockNostrSigner = _MockNostrSigner();

    when(() => mockNostrClient.signer).thenReturn(mockNostrSigner);
    when(() => mockAuthService.currentIdentity).thenReturn(
      BunkerNostrIdentity(pubkey: testPubkey, remoteSigner: mockNostrSigner),
    );
    when(() => mockNostrSigner.nip44Encrypt(any(), any()))
        .thenAnswer((_) async => encryptedPayload);

    registerFallbackValue(_FakeEvent());
    registerFallbackValue(<String>[]);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(() => true);
  });

  PushNotificationService buildService({
    String? token = testToken,
    bool includeDeviceMetadata = true,
    bool Function()? readSupportsYearInReview,
    Future<String?> Function()? getToken,
    FutureOr<bool> Function()? isCurrent,
    int Function()? timeZoneOffsetMinutes,
    Future<String?> Function()? timeZoneIdentifier,
    DateTime Function()? now,
    Future<int?> Function(String pubkey)? readLastPreferencesCreatedAt,
    Future<void> Function(String pubkey, int createdAt)?
    writeLastPreferencesCreatedAt,
  }) {
    return PushNotificationService(
      authService: mockAuthService,
      nostrClient: mockNostrClient,
      notificationService: mockNotificationService,
      environmentConfig: testEnvironment,
      getToken: getToken ?? () async => token,
      deviceMetadata: includeDeviceMetadata
          ? PushDeviceMetadata.resolve(
              platform: TargetPlatform.iOS,
              source: InstallSource.appStore,
              appVersion: '1.2.3',
            )
          : null,
      isCurrent: isCurrent,
      readSupportsYearInReview: readSupportsYearInReview,
      timeZoneIdentifier: timeZoneIdentifier ?? () async => null,
      timeZoneOffsetMinutes:
          timeZoneOffsetMinutes ?? () => testTimeZoneOffsetMinutes,
      now: now,
      readLastPreferencesCreatedAt: readLastPreferencesCreatedAt,
      writeLastPreferencesCreatedAt: writeLastPreferencesCreatedAt,
    );
  }

  PublishOutcome silentOutcome(Event event) => PublishOutcome(
    eventId: event.id,
    acceptedBy: const [],
    rejectedBy: const {},
    noResponseFrom: [testEnvironment.relayUrl],
  );

  PublishOutcome acceptedOutcome(Event event) => PublishOutcome(
    eventId: event.id,
    acceptedBy: [testEnvironment.relayUrl],
    rejectedBy: const {},
    noResponseFrom: const [],
  );

  PublishOutcome refusedOutcome(Event event) => PublishOutcome(
    eventId: event.id,
    acceptedBy: const [],
    rejectedBy: {testEnvironment.relayUrl: 'invalid: created_at too old'},
    noResponseFrom: const [],
  );

  /// Signs [signed] in order for [kind], answers each publish with the next
  /// of [outcomes], and returns the events as they were published.
  List<Event> stubSignAndPublish(
    int kind,
    List<Event> signed,
    List<PublishOutcome Function(Event)> outcomes,
  ) {
    final published = <Event>[];
    when(
      () => mockAuthService.createAndSignEvent(
        kind: kind,
        content: any(named: 'content'),
        tags: any(named: 'tags'),
        createdAt: any(named: 'createdAt'),
      ),
    ).thenAnswer((_) async => signed.removeAt(0));
    Future<PublishOutcome> answer(Invocation invocation) async {
      final event = invocation.positionalArguments.single as Event;
      published.add(event);
      return outcomes.removeAt(0)(event);
    }

    when(
      () => mockNostrClient.publishEventAwaitOk(
        any(),
        targetRelays: any(named: 'targetRelays'),
        timeout: any(named: 'timeout'),
        canPublish: any(named: 'canPublish'),
      ),
    ).thenAnswer(answer);
    return published;
  }

  group(PushNotificationService, () {
    group('register', () {
      test(
        'publishes changed recap capability in a later Nostr second',
        () async {
          const firstSecond = 1796688000;
          var now = DateTime.fromMillisecondsSinceEpoch(
            firstSecond * 1000 + 200,
          );
          stubSignAndPublish(
            PushNotificationService.pushRegistrationKind,
            [
              _eventWithId('recap-enabled', createdAt: firstSecond),
              _eventWithId('recap-disabled', createdAt: firstSecond + 1),
              _eventWithId('recap-enabled-again', createdAt: firstSecond + 2),
            ],
            [acceptedOutcome, acceptedOutcome, acceptedOutcome],
          );
          var supportsRecap = true;
          final service = buildService(
            readSupportsYearInReview: () => supportsRecap,
            now: () => now,
          );
          addTearDown(service.dispose);
          expect(
            await service.register(testPubkey),
            PushRegistrationResult.published,
          );
          supportsRecap = false;
          expect(
            await service.register(testPubkey),
            PushRegistrationResult.retryableFailure,
          );
          now = now.add(const Duration(seconds: 1));
          expect(
            await service.register(testPubkey),
            PushRegistrationResult.published,
          );
          supportsRecap = true;
          expect(
            await service.register(testPubkey),
            PushRegistrationResult.retryableFailure,
          );
          now = now.add(const Duration(seconds: 1));
          expect(
            await service.register(testPubkey),
            PushRegistrationResult.published,
          );
          final payloads =
              verify(
                () => mockNostrSigner.nip44Encrypt(
                  testEnvironment.pushServicePubkey,
                  captureAny(),
                ),
              ).captured.map(
                (value) => jsonDecode(value as String) as Map<String, dynamic>,
              );
          expect(payloads, hasLength(3));
          expect(
            payloads.first['campaignTargetTypes'],
            contains('year_in_review'),
          );
          expect(
            payloads.elementAt(1)['campaignTargetTypes'],
            isNot(contains('year_in_review')),
          );
          expect(
            payloads.last['campaignTargetTypes'],
            contains('year_in_review'),
          );
        },
      );

      test('encrypts token JSON and publishes kind 3079 event to environment relay with OK timeout', () async {
        when(
          () => mockNostrSigner.nip44Encrypt(
            testEnvironment.pushServicePubkey,
            any(),
          ),
        ).thenAnswer((_) async => encryptedPayload);

        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: PushNotificationService.pushRegistrationKind,
            content: encryptedPayload,
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => fakeEvent);

        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: [testEnvironment.relayUrl],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        var timezone = 'Pacific/Auckland';
        final service = buildService(timeZoneIdentifier: () async => timezone);
        await service.register(testPubkey);
        expect(await service.registrationTimezoneChanged(), isFalse);
        timezone = 'Pacific/Fiji';
        expect(await service.registrationTimezoneChanged(), isTrue);

        final registrationCapture = verify(
          () => mockNostrSigner.nip44Encrypt(
            testEnvironment.pushServicePubkey,
            captureAny(),
          ),
        );
        registrationCapture.called(1);
        final registrationJson = jsonDecode(
          registrationCapture.captured.single as String,
        ) as Map<String, dynamic>;
        expect(registrationJson['token'], testToken);
        expect(registrationJson['directMessageRouting'], isTrue);
        expect(registrationJson['platform'], 'ios');
        expect(registrationJson['installChannel'], 'app_store');
        expect(registrationJson['appVersion'], '1.2.3');
        expect(registrationJson['timezone'], 'Pacific/Auckland');
        expect(registrationJson['campaignTargetTypes'], [
          'app_route',
          'video_address',
          'creator_profile',
          'announcement',
          'featured_feed',
        ]);
        expect(
          registrationJson['timezoneOffsetMinutes'],
          testTimeZoneOffsetMinutes,
        );

        verify(
          () => mockAuthService.createAndSignEvent(
            kind: PushNotificationService.pushRegistrationKind,
            content: encryptedPayload,
            tags: any(named: 'tags'),
          ),
        ).called(1);

        verify(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).called(1);
        service.dispose();
      });

      test('includes required tags on registration event', () async {
        List<List<String>>? capturedTags;

        when(() => mockNostrSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);

        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((invocation) async {
          capturedTags =
              invocation.namedArguments[const Symbol('tags')]
                  as List<List<String>>?;
          return fakeEvent;
        });

        when(
          () => mockNostrClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: [testEnvironment.relayUrl],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.published,
        );

        expect(capturedTags, isNotNull);

        final pTag = capturedTags!.firstWhere(
          (t) => t.isNotEmpty && t[0] == 'p',
          orElse: () => [],
        );
        expect(pTag, hasLength(greaterThanOrEqualTo(2)));
        expect(pTag[1], equals(testEnvironment.pushServicePubkey));

        final appTag = capturedTags!.firstWhere(
          (t) => t.isNotEmpty && t[0] == 'app',
          orElse: () => [],
        );
        expect(appTag, hasLength(greaterThanOrEqualTo(2)));
        expect(appTag[1], equals(PushNotificationService.pushAppIdentifier));

        final expirationTag = capturedTags!.firstWhere(
          (t) => t.isNotEmpty && t[0] == 'expiration',
          orElse: () => [],
        );
        expect(expirationTag, hasLength(greaterThanOrEqualTo(2)));
        final expirationValue = int.tryParse(expirationTag[1]);
        expect(expirationValue, isNotNull);
        expect(
          expirationValue,
          greaterThan(DateTime.now().millisecondsSinceEpoch ~/ 1000),
        );

        service.dispose();
      });

      test('returns retryable failure when FCM token is not ready', () async {
        final service = buildService(token: null);
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.retryableFailure,
        );

        verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
          ),
        );
        service.dispose();
      });

      test(
        'returns terminal failure when FCM token lookup throws an Error',
        () async {
          final service = buildService(
            getToken: () => throw StateError('apns-token-not-set'),
          );

          expect(
            await service.register(testPubkey),
            PushRegistrationResult.terminalFailure,
          );
          verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
          service.dispose();
        },
      );

      test(
        'returns retryable failure when FCM token lookup throws an Exception',
        () async {
          final service = buildService(
            getToken: () => throw Exception('apns-token-not-set'),
          );

          expect(
            await service.register(testPubkey),
            PushRegistrationResult.retryableFailure,
          );
          verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
          service.dispose();
        },
      );

      test(
        'skips registration when push service pubkey is still placeholder',
        () async {
          final service = PushNotificationService(
            authService: mockAuthService,
            nostrClient: mockNostrClient,
            notificationService: mockNotificationService,
            environmentConfig: placeholderEnvironment,
            getToken: () async => testToken,
          );

          expect(
            await service.register(testPubkey),
            PushRegistrationResult.terminalFailure,
          );

          verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
          verifyNever(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          );
          service.dispose();
        },
      );

      test('does nothing when NIP-44 encryption fails', () async {
        when(() => mockNostrSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => null);

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.terminalFailure,
        );

        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
          ),
        );
        service.dispose();
      });

      // NostrSigner throws a refusal where an external signer once returned
      // null (#8713); registration must reach the same result either way.
      test('does nothing when the signer refuses NIP-44 encryption', () async {
        when(() => mockNostrSigner.nip44Encrypt(any(), any())).thenAnswer(
          (_) async =>
              throw const SignerRequestRefusedException('nip44_encrypt'),
        );

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.terminalFailure,
        );

        verify(() => mockNostrSigner.nip44Encrypt(any(), any())).called(1);
        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
          ),
        );
        service.dispose();
      });

      test('does nothing when event signing returns null', () async {
        when(() => mockNostrSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);

        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.terminalFailure,
        );

        verifyNever(
          () => mockNostrClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
          ),
        );
        service.dispose();
      });

      group('when the signer is not ready', () {
        NostrIdentity identityFor(_SignerKind kind) {
          final remoteSigner = mockNostrSigner;
          final local = _MockLocalIdentity();
          when(() => local.pubkey).thenReturn(testPubkey);
          when(() => local.signsWithLocalKey).thenReturn(true);
          when(() => local.nip44Encrypt(any(), any())).thenAnswer(
            (call) => mockNostrSigner.nip44Encrypt(
              call.positionalArguments[0] as String,
              call.positionalArguments[1] as String,
            ),
          );
          return switch (kind) {
            _SignerKind.keycast => KeycastNostrIdentity(
              pubkey: testPubkey,
              rpcSigner: remoteSigner,
            ),
            _SignerKind.offlineRestore => PubkeyOnlyNostrIdentity(
              pubkey: testPubkey,
            ),
            _SignerKind.localKey => local,
            _SignerKind.bunker => BunkerNostrIdentity(
              pubkey: testPubkey,
              remoteSigner: remoteSigner,
            ),
          };
        }

        for (final kind in _SignerKind.values) {
          for (final failure in _SignerFailure.values) {
            // A pubkey-only identity cannot reach event signing or RPC errors.
            if (kind == _SignerKind.offlineRestore &&
                failure != _SignerFailure.encryptionReturnsNull) {
              continue;
            }
            final expected = kind.retries
                ? PushRegistrationResult.retryableFailure
                : PushRegistrationResult.terminalFailure;

            test(
              'returns $expected when ${failure.label} for ${kind.label}',
              () async {
                final identity = identityFor(kind);
                when(
                  () => mockAuthService.currentIdentity,
                ).thenReturn(identity);
                switch (failure) {
                  case _SignerFailure.encryptionReturnsNull:
                    when(
                      () => mockNostrSigner.nip44Encrypt(any(), any()),
                    ).thenAnswer((_) async => null);
                  case _SignerFailure.encryptionThrows:
                    when(
                      () => mockNostrSigner.nip44Encrypt(any(), any()),
                    ).thenAnswer(
                      (_) async => throw TimeoutException('signer unavailable'),
                    );
                  case _SignerFailure.signatureReturnsNull:
                    when(
                      () => mockAuthService.createAndSignEvent(
                        kind: any(named: 'kind'),
                        content: any(named: 'content'),
                        tags: any(named: 'tags'),
                      ),
                    ).thenAnswer((_) async => null);
                }

                final service = buildService();
                expect(await service.register(testPubkey), expected);

                if (kind == _SignerKind.offlineRestore) {
                  verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
                } else {
                  verify(() => mockNostrSigner.nip44Encrypt(any(), any()))
                      .called(1);
                }
                if (failure == _SignerFailure.signatureReturnsNull) {
                  verify(
                    () => mockAuthService.createAndSignEvent(
                      kind: any(named: 'kind'),
                      content: any(named: 'content'),
                      tags: any(named: 'tags'),
                    ),
                  ).called(1);
                } else {
                  verifyNever(
                    () => mockAuthService.createAndSignEvent(
                      kind: any(named: 'kind'),
                      content: any(named: 'content'),
                      tags: any(named: 'tags'),
                    ),
                  );
                }
                service.dispose();
              },
            );
          }
        }
      });

      test('returns uncertain failure when registration publish receives no OK response', () async {
        when(() => mockNostrSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);

        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => fakeEvent);

        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: [testEnvironment.relayUrl],
          ),
        );

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.uncertainFailure,
        );
        service.dispose();
      });

      test(
        'returns terminal failure when registration publish is rejected',
        () async {
          when(() => mockNostrSigner.nip44Encrypt(any(), any()))
              .thenAnswer((_) async => encryptedPayload);

          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => fakeEvent);

          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).thenAnswer(
            (_) async => PublishOutcome(
              eventId: fakeEvent.id,
              acceptedBy: const [],
              rejectedBy: {testEnvironment.relayUrl: 'blocked'},
              noResponseFrom: const [],
            ),
          );

          final service = buildService();
          expect(
            await service.register(testPubkey),
            PushRegistrationResult.terminalFailure,
          );
          service.dispose();
        },
      );

      test(
        'logs only the refusal category when registration is rejected',
        () async {
          await LogCaptureService().clearAllLogs();
          when(
            () => mockNostrSigner.nip44Encrypt(any(), any()),
          ).thenAnswer((_) async => encryptedPayload);
          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => fakeEvent);
          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).thenAnswer(
            (_) async => PublishOutcome(
              eventId: fakeEvent.id,
              acceptedBy: const [],
              rejectedBy: {
                testEnvironment.relayUrl:
                    'rate-limited: too many registrations from 203.0.113.9',
              },
              noResponseFrom: const [],
            ),
          );

          final service = buildService();
          await service.register(testPubkey);
          service.dispose();

          final messages = LogCaptureService().getRecentLogs().map(
            (entry) => entry.message,
          );
          expect(messages, anyElement(contains('rate-limited')));
          expect(messages, everyElement(isNot(contains('203.0.113.9'))));
          expect(
            messages,
            everyElement(isNot(contains('too many registrations'))),
          );
        },
      );

      test('retries when no relay received the registration', () async {
        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => fakeEvent);
        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.retryableFailure,
        );
        service.dispose();
      });

      test('retries when the configured relay is unreachable', () async {
        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => fakeEvent);
        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: const [],
            unreachableTargets: [testEnvironment.relayUrl],
          ),
        );

        final service = buildService();
        expect(
          await service.register(testPubkey),
          PushRegistrationResult.retryableFailure,
        );
        service.dispose();
      });

      test(
        'an upgraded install registers its existing token with routing',
        () async {
          final published = stubSignAndPublish(
            PushNotificationService.pushRegistrationKind,
            [
              _eventWithId('old-registration'),
              _eventWithId('new-registration'),
            ],
            [acceptedOutcome, acceptedOutcome],
          );
          final legacy = buildService(includeDeviceMetadata: false);
          expect(
            await legacy.register(testPubkey),
            PushRegistrationResult.published,
          );
          legacy.dispose();
          final upgraded = buildService();
          expect(
            await upgraded.register(testPubkey),
            PushRegistrationResult.published,
          );
          upgraded.dispose();
          final registrations =
              verify(
                    () => mockNostrSigner.nip44Encrypt(
                      testEnvironment.pushServicePubkey,
                      captureAny(),
                    ),
                  ).captured
                  .cast<String>()
                  .map((data) => jsonDecode(data) as Map<String, dynamic>)
                  .toList();
          expect(published, hasLength(2));
          expect(registrations.map((data) => data['token']), [
            testToken,
            testToken,
          ]);
          expect(
            registrations.first.containsKey('directMessageRouting'),
            isFalse,
          );
          expect(registrations.last['directMessageRouting'], isTrue);
        },
      );

      // Kind 3079 is a regular kind, so a re-signed retry of a registration
      // the relay already stored leaves a second one beside it (#8380).
      group('after an attempt no relay confirmed', () {
        test(
          're-sends the same signed registration on the next attempt',
          () async {
            final first = _eventWithId('first-registration-event-id');
            final published = stubSignAndPublish(
              PushNotificationService.pushRegistrationKind,
              [first, _eventWithId('second-registration-event-id')],
              [silentOutcome, acceptedOutcome],
            );
            final service = buildService();

            expect(
              await service.register(testPubkey),
              PushRegistrationResult.uncertainFailure,
            );
            expect(
              await service.register(testPubkey),
              PushRegistrationResult.published,
            );

            expect(published, [same(first), same(first)]);
            service.dispose();
          },
        );

        test('signs a new registration for a refreshed token', () async {
          final first = _eventWithId('first-registration-event-id');
          final second = _eventWithId('second-registration-event-id');
          final published = stubSignAndPublish(
            PushNotificationService.pushRegistrationKind,
            [first, second],
            [silentOutcome, acceptedOutcome],
          );
          final service = buildService();

          await service.register(testPubkey);
          await service.registerToken(testPubkey, 'fcm-refreshed-token');

          expect(published, [same(first), same(second)]);
          service.dispose();
        });

        test(
          'keeps it apart from an unconfirmed Live Activity registration',
          () async {
            final device = _eventWithId('device-registration-event-id');
            final activity = _eventWithId('activity-registration-event-id');
            final published = stubSignAndPublish(
              PushNotificationService.pushRegistrationKind,
              [device, activity],
              [silentOutcome, silentOutcome, acceptedOutcome, acceptedOutcome],
            );
            final registration = LiveActivityRegistration.forPost(
              activityId: 'activity-1',
              ownerPubkey: testPubkey,
              activityPushToken: 'activity-push-token',
              postCoordinate: '34236:$testPubkey:post-d-tag',
              postEventIds: const ['event-id-1'],
              postedAt: DateTime.utc(2026, 11, 19),
              showFirstRunNote: false,
            );
            final service = buildService();
            Future<void> registerActivity() => service.registerLiveActivity(
              testPubkey,
              registration,
              notificationsAuthorized: true,
            );

            await service.register(testPubkey);
            await registerActivity();
            await service.register(testPubkey);
            await registerActivity();

            expect(published, [
              same(device),
              same(activity),
              same(device),
              same(activity),
            ]);
            service.dispose();
          },
        );

        // Every deregistration deactivates the service first, and the push
        // service would ignore a registration older than that deregistration.
        test(
          'does not re-send the kept registration once deactivated',
          () async {
            final first = _eventWithId('first-registration-event-id');
            final published = stubSignAndPublish(
              PushNotificationService.pushRegistrationKind,
              [first, _eventWithId('second-registration-event-id')],
              [silentOutcome, acceptedOutcome],
            );
            final service = buildService();

            expect(
              await service.register(testPubkey),
              PushRegistrationResult.uncertainFailure,
            );
            service.deactivateRegistration();
            expect(
              await service.register(testPubkey),
              PushRegistrationResult.terminalFailure,
            );

            expect(published, [same(first)]);
            service.dispose();
          },
        );
      });
    });

    group('deregister', () {
      test(
        'encrypts the FCM token into the deregistration event content',
        () async {
          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushDeregistrationKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => fakeEvent);
          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).thenAnswer(
            (_) async => PublishOutcome(
              eventId: fakeEvent.id,
              acceptedBy: [testEnvironment.relayUrl],
              rejectedBy: const {},
              noResponseFrom: const [],
            ),
          );

          final service = buildService();
          await service.deregister(testPubkey);

          verify(
            () => mockNostrSigner.nip44Encrypt(
              testEnvironment.pushServicePubkey,
              '{"token":"$testToken"}',
            ),
          ).called(1);
          verify(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushDeregistrationKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
            ),
          ).called(1);
          service.dispose();
        },
      );

      test(
        'does not publish deregistration when the FCM token is unavailable',
        () async {
          await LogCaptureService().clearAllLogs();
          final service = buildService(token: null);

          await service.deregister(testPubkey);

          verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
          verifyNever(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          );
          verifyNever(
            () => mockNostrClient.publishEventAwaitOk(
              any(),
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
            ),
          );
          final messages = LogCaptureService().getRecentLogs().map(
            (entry) => entry.message,
          );
          expect(
            messages,
            contains(
              'FCM token is null — skipping push notification deregistration',
            ),
          );
          expect(
            messages,
            isNot(contains('Failed to sign deregistration event')),
          );
          service.dispose();
        },
      );

      test(
        'publishes kind 3080 event to environment relay with OK timeout',
        () async {
          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushDeregistrationKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => fakeEvent);

          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).thenAnswer(
            (_) async => PublishOutcome(
              eventId: fakeEvent.id,
              acceptedBy: [testEnvironment.relayUrl],
              rejectedBy: const {},
              noResponseFrom: const [],
            ),
          );

          final service = buildService();
          await service.deregister(testPubkey);

          verify(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushDeregistrationKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
            ),
          ).called(1);

          verify(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).called(1);
          service.dispose();
        },
      );

      test('does not publish when event signing fails', () async {
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);

        final service = buildService();
        await service.deregister(testPubkey);

        verifyNever(
          () => mockNostrClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
          ),
        );
        service.dispose();
      });
      test('completes without error when deregistration publish receives no OK response', () async {
        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => fakeEvent);

        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: [testEnvironment.relayUrl],
          ),
        );

        final service = buildService();
        await expectLater(service.deregister(testPubkey), completes);
        service.dispose();
      });

      test(
        'completes without error when deregistration publish is rejected',
        () async {
          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => fakeEvent);

          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).thenAnswer(
            (_) async => PublishOutcome(
              eventId: fakeEvent.id,
              acceptedBy: const [],
              rejectedBy: {testEnvironment.relayUrl: 'blocked'},
              noResponseFrom: const [],
            ),
          );

          final service = buildService();
          await expectLater(service.deregister(testPubkey), completes);
          service.dispose();
        },
      );

      test(
        'does not sign deregistration when session is already stale',
        () async {
          final service = buildService(isCurrent: () => false);

          await service.deregister(testPubkey);

          verifyNever(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
            ),
          );
          verifyNever(() => mockNostrClient.publishEvent(any()));
          service.dispose();
        },
      );

      test('does not publish deregistration when session becomes stale after signing', () async {
        var current = true;
        final fakeEvent = _MockEvent();
        when(() => fakeEvent.id).thenReturn('captured-deregistration-event-id');
        when(() => fakeEvent.isSigned).thenReturn(true);
        when(() => fakeEvent.isValid).thenReturn(true);
        when(
          () => mockAuthService.createAndSignEvent(
            kind: PushNotificationService.pushDeregistrationKind,
            content: encryptedPayload,
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async {
          current = false;
          return fakeEvent;
        });

        final service = buildService(isCurrent: () => current);

        await service.deregister(testPubkey);

        verify(
          () => mockAuthService.createAndSignEvent(
            kind: PushNotificationService.pushDeregistrationKind,
            content: encryptedPayload,
            tags: any(named: 'tags'),
          ),
        ).called(1);
        verifyNever(() => mockNostrClient.publishEvent(any()));
        service.dispose();
      });

      test('can sign deregistration with captured outgoing identity', () async {
        final capturedSigner = _MockNostrSigner();
        final capturedIdentity = KeycastNostrIdentity(
          pubkey: testPubkey,
          rpcSigner: capturedSigner,
        );
        final fakeEvent = _MockEvent();
        when(() => fakeEvent.id).thenReturn('captured-deregistration-event-id');
        when(() => fakeEvent.isSigned).thenReturn(true);
        when(() => fakeEvent.isValid).thenReturn(true);
        when(() => capturedSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);
        when(() => capturedSigner.signEvent(any()))
            .thenAnswer((_) async => fakeEvent);
        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: [testEnvironment.relayUrl],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final service = buildService(isCurrent: () => false);
        await service.deregister(testPubkey, signingIdentity: capturedIdentity);

        verifyNever(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        );
        verify(() => capturedSigner.signEvent(any())).called(1);
        verify(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).called(1);
        service.dispose();
      });

      test('publishes captured-identity deregistration with supplied cleanup client', () async {
        final capturedSigner = _MockNostrSigner();
        final capturedIdentity = KeycastNostrIdentity(
          pubkey: testPubkey,
          rpcSigner: capturedSigner,
        );
        final cleanupClient = _MockNostrClient();
        final fakeEvent = _MockEvent();
        when(() => fakeEvent.id).thenReturn('cleanup-deregistration-event-id');
        when(() => fakeEvent.isSigned).thenReturn(true);
        when(() => fakeEvent.isValid).thenReturn(true);
        when(() => capturedSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);
        when(() => capturedSigner.signEvent(any()))
            .thenAnswer((_) async => fakeEvent);
        when(
          () => cleanupClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: [testEnvironment.relayUrl],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final service = buildService(isCurrent: () => false);
        await service.deregister(
          testPubkey,
          signingIdentity: capturedIdentity,
          publishClient: cleanupClient,
        );

        verify(() => capturedSigner.signEvent(any())).called(1);
        verifyNever(
          () => mockNostrClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
          ),
        );
        verify(
          () => cleanupClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).called(1);
        service.dispose();
      });
    });

    group('updatePreferences', () {
      group('DM push-ticket fields', () {
        Future<Map<String, dynamic>> payloadOf(
          Future<bool> Function(PushNotificationService) update,
        ) async {
          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushPreferencesKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((_) async => fakeEvent);
          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) async => acceptedOutcome(fakeEvent));

          await update(buildService());

          final plaintext =
              verify(
                    () => mockNostrSigner.nip44Encrypt(
                      testEnvironment.pushServicePubkey,
                      captureAny(),
                    ),
                  ).captured.single
                  as String;
          return jsonDecode(plaintext) as Map<String, dynamic>;
        }

        for (final holdSigning in [false, true]) {
          test('withholds a stale ticket update after '
              '${holdSigning ? 'signing' : 'encryption'} resumes', () async {
            final entered = Completer<void>();
            final release = Completer<void>();
            var ticketWorkCurrent = true;
            var signingCalls = 0;
            final event = _FakeEvent();
            when(() => mockNostrSigner.nip44Encrypt(any(), any()))
                .thenAnswer((_) async {
                  if (!holdSigning) {
                    entered.complete();
                    await release.future;
                  }
                  return encryptedPayload;
                });
            when(
              () => mockAuthService.createAndSignEvent(
                kind: PushNotificationService.pushPreferencesKind,
                content: encryptedPayload,
                tags: any(named: 'tags'),
                createdAt: any(named: 'createdAt'),
              ),
            ).thenAnswer((_) async {
              signingCalls++;
              if (holdSigning) {
                entered.complete();
                await release.future;
              }
              return event;
            });
            when(
              () => mockNostrClient.publishEventAwaitOk(
                event,
                targetRelays: any(named: 'targetRelays'),
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer((_) async => acceptedOutcome(event));

            final pending = buildService().updatePreferences(
              const NotificationPreferences(directMessagesEnabled: true),
              dmTickets: (active: {'active'}, revoked: <String>{}),
              isTicketWorkCurrent: () => ticketWorkCurrent,
            );
            await entered.future;
            ticketWorkCurrent = false;
            release.complete();
            expect(await pending, isFalse);
            expect(signingCalls, holdSigning ? 1 : 0);
            verifyNever(
              () => mockNostrClient.publishEventAwaitOk(
                event,
                targetRelays: any(named: 'targetRelays'),
                timeout: any(named: 'timeout'),
              ),
            );
          });
        }

        test('a pending socket write rechecks the ticket lease', () async {
          final service = buildService();
          final event = _eventWithId('pending-ticket-write');
          final entered = Completer<void>();
          final release = Completer<void>();
          var current = true;
          var writes = 0;
          Future<PublishOutcome> send(Invocation invocation) async {
            entered.complete();
            await release.future;
            final allowed =
                invocation.namedArguments[#canPublish] as bool Function()?;
            if (allowed != null && !allowed()) return silentOutcome(event);
            writes++;
            return acceptedOutcome(event);
          }

          when(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushPreferencesKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((_) async => event);
          when(
            () => mockNostrClient.publishEventAwaitOk(
              event,
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(send);
          when(
            () => mockNostrClient.publishEventAwaitOk(
              event,
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
              canPublish: any(named: 'canPublish'),
            ),
          ).thenAnswer(send);
          final pending = service.updatePreferences(
            const NotificationPreferences(),
            dmTickets: (active: {'active'}, revoked: <String>{}),
            isTicketWorkCurrent: () => current,
          );
          await entered.future;
          current = false;
          release.complete();
          expect(await pending, isFalse);
          expect(writes, isZero);
        });

        test('a cached retry checks ticket eligibility before using the signed event', () async {
          final service = buildService();
          final first = _eventWithId('first-ticket-update');
          final published = stubSignAndPublish(
            PushNotificationService.pushPreferencesKind,
            [first],
            [silentOutcome, acceptedOutcome],
          );
          var eligible = true;
          Future<bool> attempt() => service.updatePreferences(
            const NotificationPreferences(directMessagesEnabled: true),
            dmTickets: (active: {'active'}, revoked: <String>{}),
            isTicketWorkCurrent: () => eligible,
          );
          expect(await attempt(), isFalse);
          expect(published, [same(first)]);
          eligible = false;
          expect(await attempt(), isFalse);
          expect(published, [same(first)]);
          eligible = true;
          expect(await attempt(), isTrue);
          expect(published, [same(first), same(first)]);
        });

        test('a ticket publish carries the active and revoked hashes in the '
            'order given, newest first', () async {
          final payload = await payloadOf(
            (service) => service.updatePreferences(
              const NotificationPreferences(directMessagesEnabled: true),
              dmTickets: (active: {'h2', 'h1'}, revoked: {'t2', 't1'}),
            ),
          );

          expect(payload['dmTicketHashes'], equals(['h2', 'h1']));
          expect(payload['dmTicketRevokedHashes'], equals(['t2', 't1']));
        });

        test('ticket maintenance omits ordinary consent even when this '
            'device still has opt-in cached', () async {
          final payload = await payloadOf(
            (service) => service.updatePreferences(
              const NotificationPreferences(
                directMessagesEnabled: true,
                campaignsEnabled: true,
              ),
              dmTickets: (active: {'h1'}, revoked: {'t1'}),
            ),
          );

          expect(payload, isNot(contains('kinds')));
          expect(payload, isNot(contains('campaignsEnabled')));
          expect(payload, isNot(contains('deliveryMode')));
          expect(payload['dmTicketHashes'], ['h1']);
          expect(payload['dmTicketRevokedHashes'], ['t1']);
        });

        test('a full list of 2400 hashes stays under the NIP-44 plaintext '
            'limit', () async {
          // Real hashes: 22 unpadded base64url characters.
          String hash(int n) =>
              DmPushTickets.hashOf(n.toRadixString(16).padLeft(64, '0'));
          final payload = await payloadOf(
            (service) => service.updatePreferences(
              const NotificationPreferences(
                directMessagesEnabled: true,
                campaignsEnabled: true,
              ),
              dmTickets: (
                active: {for (var n = 0; n < 100; n++) hash(n)},
                revoked: {for (var n = 100; n < 2400; n++) hash(n)},
              ),
            ),
          );

          expect(hash(0), hasLength(22));
          expect(payload['dmTicketHashes'], hasLength(100));
          expect(payload['dmTicketRevokedHashes'], hasLength(2300));
          expect(utf8.encode(jsonEncode(payload)).length, lessThan(65535));
        });

        test('a protected minor publishes an explicit empty list', () async {
          final payload = await payloadOf(
            (service) => service.updatePreferences(
              const NotificationPreferences(directMessagesEnabled: true),
              dmTickets: (active: <String>{}, revoked: {'t1'}),
            ),
          );

          expect(payload, containsPair('dmTicketHashes', isEmpty));
        });

        test('a blind clear sends an empty active list and leaves the '
            'revoked list out', () async {
          final payload = await payloadOf(
            (service) => service.updatePreferences(
              const NotificationPreferences(directMessagesEnabled: true),
              dmTickets: (active: <String>{}, revoked: null),
            ),
          );

          expect(payload, containsPair('dmTicketHashes', isEmpty));
          expect(payload, isNot(contains('dmTicketRevokedHashes')));
        });

        test('an ordinary update leaves the ticket fields out', () async {
          final payload = await payloadOf(
            (service) => service.updatePreferences(
              const NotificationPreferences(directMessagesEnabled: true),
            ),
          );

          expect(payload['kinds'], contains(1059));
          expect(payload, contains('campaignsEnabled'));
          expect(payload, containsPair('deliveryMode', 'instant'));
          expect(payload, isNot(contains('dmTicketHashes')));
          expect(payload, isNot(contains('dmTicketRevokedHashes')));
        });

        test(
          'a summarized choice tells the push service to summarize',
          () async {
            final payload = await payloadOf(
              (service) => service.updatePreferences(
                const NotificationPreferences(summarizedDeliveryEnabled: true),
              ),
            );

            expect(payload, containsPair('deliveryMode', 'summarized'));
          },
        );
      });

      group('fetchPublishedTicketState', () {
        final activeHash = DmPushTickets.hashOf('01' * 32);
        final revokedHash = DmPushTickets.hashOf('02' * 32);
        final olderActiveHash = DmPushTickets.hashOf('03' * 32);
        final olderRevokedHash = DmPushTickets.hashOf('04' * 32);

        Event published(String content, int createdAt) => Event(
          testPubkey,
          PushNotificationService.pushPreferencesKind,
          [
            ['p', configuredPushServicePubkey],
          ],
          content,
          createdAt: createdAt,
        );

        void answerQuery(
          List<Event> events, {
          bool timedOut = false,
        }) =>
            when(
              () => mockNostrClient.readEvents(
                any(),
                // Only the relay the preferences are published to.
                tempRelays: [testEnvironment.relayUrl],
                relayTypes: const [RelayType.temp],
                useCache: false,
                requireAllRelaysSettled: true,
              ),
            ).thenAnswer((invocation) async {
              // A relay answering one page: the newest `limit` events at or
              // before `until`.
              final filter =
                  (invocation.positionalArguments.first as List<Filter>).single;
              final until = filter.until;
              final page = [
                for (final event in events)
                  if (until == null || event.createdAt <= until) event,
              ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return QueryResult(
                events: page.take(filter.limit!).toList(),
                endedBy: timedOut ? QueryEnd.deadline : QueryEnd.complete,
              );
            });

        void decrypts(String content, String plaintext) => when(
          () => mockNostrSigner.nip44Decrypt(
            configuredPushServicePubkey,
            content,
          ),
        ).thenAnswer((_) async => plaintext);

        for (final activeFirst in [false, true]) {
          test(
            'same-second clear wins with ${activeFirst ? 'active' : 'clear'} '
            'first in the relay response',
            () async {
              final clear = published('same-second-clear-1', 200);
              final active = published('same-second-active', 200);
              // Canonical full event IDs: this clear wins the server's stamp.
              expect(clear.id.compareTo(active.id), lessThan(0));
              answerQuery(activeFirst ? [active, clear] : [clear, active]);
              decrypts('same-second-clear-1', '{"dmTicketHashes":[]}');
              decrypts(
                'same-second-active',
                '{"dmTicketHashes":["$activeHash"],'
                    '"dmTicketRevokedHashes":["$revokedHash"]}',
              );

              final state = await buildService().fetchPublishedTicketState();

              expect(state!.active, isEmpty);
              expect(state.latestRevoked, {revokedHash});
            },
          );
        }

        for (final visibleActive in [false, true]) {
          test(
            'a truncated same-second ${visibleActive ? 'active' : 'consent'} '
            'page cannot bypass a hidden clear',
            () async {
              final clear = published('same-second-clear-1', 200);
              final active = published('same-second-active', 200);
              expect(clear.id.compareTo(active.id), lessThan(0));
              answerQuery([
                if (visibleActive) active,
                for (
                  var i = 0;
                  i <
                      PushNotificationService.ticketReadLimit -
                          (visibleActive ? 1 : 0);
                  i++
                )
                  published('same-second-consent-$i', 200),
                clear,
                published('older-active', 100),
              ]);
              when(() => mockNostrSigner.nip44Decrypt(any(), any()))
                  .thenAnswer((_) async => '{"kinds":[1]}');
              decrypts('same-second-clear-1', '{"dmTicketHashes":[]}');
              decrypts(
                'same-second-active',
                '{"dmTicketHashes":["$activeHash"],'
                    '"dmTicketRevokedHashes":["$revokedHash"]}',
              );
              decrypts(
                'older-active',
                '{"dmTicketHashes":["$olderActiveHash"],'
                    '"dmTicketRevokedHashes":["$olderRevokedHash"]}',
              );

              expect(await buildService().fetchPublishedTicketState(), isNull);
              verifyNever(
                () => mockNostrSigner.nip44Decrypt(
                  configuredPushServicePubkey,
                  'older-active',
                ),
              );
            },
          );
        }

        test(
          'defers an oldest-second event until all of its ties are read',
          () async {
            final clear = published('same-second-clear-1', 200);
            final active = published('same-second-active', 200);
            expect(clear.id.compareTo(active.id), lessThan(0));
            answerQuery([
              for (
                var i = 0;
                i < PushNotificationService.ticketReadLimit - 1;
                i++
              )
                published('newer-consent-$i', 300 + i),
              active,
              clear,
              published('older-active', 100),
            ]);
            when(() => mockNostrSigner.nip44Decrypt(any(), any()))
                .thenAnswer((_) async => '{"kinds":[1]}');
            decrypts('same-second-clear-1', '{"dmTicketHashes":[]}');
            decrypts(
              'same-second-active',
              '{"dmTicketHashes":["$activeHash"],'
                  '"dmTicketRevokedHashes":["$revokedHash"]}',
            );
            decrypts(
              'older-active',
              '{"dmTicketHashes":["$olderActiveHash"],'
                  '"dmTicketRevokedHashes":["$olderRevokedHash"]}',
            );

            final state = await buildService().fetchPublishedTicketState();

            expect(state!.active, isEmpty);
            expect(state.latestRevoked, {revokedHash});
            verify(
              () => mockNostrSigner.nip44Decrypt(
                configuredPushServicePubkey,
                'same-second-active',
              ),
            ).called(1);
            verifyNever(
              () => mockNostrSigner.nip44Decrypt(
                configuredPushServicePubkey,
                'older-active',
              ),
            );
          },
        );

        test('returns the ticket state of the latest published preferences '
            'that carry one', () async {
          answerQuery([
            published('old', 100),
            published('tickets', 200),
            published('consent-only', 300),
          ]);
          decrypts('consent-only', '{"kinds":[1]}');
          decrypts(
            'tickets',
            '{"kinds":[1],"dmTicketHashes":["$activeHash"],'
                '"dmTicketRevokedHashes":["$revokedHash"]}',
          );
          decrypts(
            'old',
            '{"kinds":[1],"dmTicketHashes":["$olderActiveHash"]}',
          );

          final state = await buildService().fetchPublishedTicketState();

          expect(state!.active, equals({activeHash}));
          expect(state.revoked, equals({revokedHash}));
        });

        test('stops at the newest ticket-bearing event: nothing older is '
            'decrypted', () async {
          answerQuery([
            published('older', 100),
            published('tickets', 200),
            published('consent', 300),
          ]);
          decrypts('consent', '{"kinds":[1]}');
          decrypts(
            'tickets',
            '{"kinds":[1],"dmTicketHashes":["$olderActiveHash"],'
                '"dmTicketRevokedHashes":["$olderRevokedHash"]}',
          );
          decrypts(
            'older',
            '{"kinds":[1],"dmTicketHashes":["$activeHash"],'
                '"dmTicketRevokedHashes":["$revokedHash"]}',
          );

          final state = await buildService().fetchPublishedTicketState();

          expect(state!.found, isTrue);
          expect(state.active, equals({olderActiveHash}));
          expect(state.revoked, equals({olderRevokedHash}));
          verifyNever(
            () => mockNostrSigner.nip44Decrypt(
              configuredPushServicePubkey,
              'older',
            ),
          );
          verify(() => mockNostrSigner.nip44Decrypt(any(), any())).called(2);
        });

        test('decrypts an event once, however often the state is '
            'read', () async {
          answerQuery([published('tickets', 200), published('consent', 300)]);
          decrypts('consent', '{"kinds":[1]}');
          decrypts(
            'tickets',
            '{"kinds":[1],"dmTicketHashes":["$activeHash"],'
                '"dmTicketRevokedHashes":["$revokedHash"]}',
          );
          final service = buildService();

          final first = await service.fetchPublishedTicketState();
          verify(() => mockNostrSigner.nip44Decrypt(any(), any())).called(2);

          final second = await service.fetchPublishedTicketState();

          verifyNever(() => mockNostrSigner.nip44Decrypt(any(), any()));
          expect(second!.active, equals(first!.active));
          expect(second.latestRevoked, equals({revokedHash}));
          expect(second.revokedAt, equals(first.revokedAt));
        });

        test(
          'keeps the latest revocations across an active-only clear',
          () async {
            answerQuery([
              published('tickets', 200),
              for (var i = 0; i < 12; i++) published('consent-$i', 300 + i),
              published('clear', 400),
            ]);
            when(
              () => mockNostrSigner.nip44Decrypt(any(), any()),
            ).thenAnswer((_) async => '{"kinds":[1]}');
            decrypts(
              'tickets',
              '{"dmTicketHashes":["$activeHash"],'
                  '"dmTicketRevokedHashes":["$revokedHash"]}',
            );
            decrypts('clear', '{"dmTicketHashes":[]}');

            final state = await buildService().fetchPublishedTicketState();

            expect(state!.found, isTrue);
            expect(state.active, isEmpty);
            expect(state.latestRevoked, equals({revokedHash}));
            expect(state.revokedAt, equals({revokedHash: 200}));
          },
        );

        for (final field in ['dmTicketHashes', 'dmTicketRevokedHashes']) {
          for (final nonArray in <Object?>[
            null,
            'unexpected',
            {'value': 1},
          ]) {
            test(
              'treats ${nonArray.runtimeType} in $field as omitted',
              () async {
                answerQuery([
                  published('older-tickets', 200),
                  published('newer', 300),
                ]);
                decrypts(
                  'older-tickets',
                  jsonEncode({
                    'dmTicketHashes': [olderActiveHash],
                    'dmTicketRevokedHashes': [olderRevokedHash],
                  }),
                );
                decrypts(
                  'newer',
                  jsonEncode({
                    'dmTicketHashes': [activeHash],
                    'dmTicketRevokedHashes': [revokedHash],
                    field: nonArray,
                  }),
                );
                final service = buildService();

                for (var read = 0; read < 2; read++) {
                  final state = await service.fetchPublishedTicketState();

                  expect(state, isNotNull);
                  expect(
                    state!.active,
                    field == 'dmTicketHashes'
                        ? {olderActiveHash}
                        : {activeHash},
                  );
                  expect(
                    state.latestRevoked,
                    field == 'dmTicketRevokedHashes'
                        ? {olderRevokedHash}
                        : {revokedHash},
                  );
                }
              },
            );
          }
        }

        test('retains only canonical ticket hashes from an array', () async {
          const valid = 'ABCDEFGHIJKLMNOPQRS-_w';
          final invalid = <Object?>[
            null,
            12,
            'short',
            'A' * 20000,
            '$valid==',
            valid.replaceFirst('-', '+'),
            valid.replaceFirst('_', '/'),
            valid.replaceFirst('w', 'x'), // Same bytes, nonzero trailing bits.
          ];
          answerQuery([published('tickets', 200), published('older', 100)]);
          decrypts('older', '{"dmTicketHashes":["$olderActiveHash"]}');
          decrypts(
            'tickets',
            jsonEncode({
              'dmTicketHashes': invalid,
              'dmTicketRevokedHashes': [valid, ...invalid, valid],
            }),
          );
          final service = buildService();

          for (var read = 0; read < 2; read++) {
            final state = await service.fetchPublishedTicketState();

            expect(state!.found, isTrue);
            expect(state.active.length, 0);
            expect(state.latestRevoked.length, 1);
            expect(state.latestRevoked, {valid});
            expect(state.revokedAt, {valid: 200});
          }
        });

        test('reports nothing found when nothing was published', () async {
          answerQuery(const []);

          final state = await buildService().fetchPublishedTicketState();

          expect(state!.found, isFalse);
          expect(state.activeFound, isFalse);
          expect(state.active, isEmpty);
          expect(state.revoked, isEmpty);
        });

        test(
          'distinguishes missing active state from an explicit clear',
          () async {
            decrypts('revoked', '{"dmTicketRevokedHashes":["t1"]}');
            decrypts('clear', '{"dmTicketHashes":[]}');
            final service = buildService();

            answerQuery([published('revoked', 200)]);
            final missing = (await service.fetchPublishedTicketState())!;
            expect(missing.found, isTrue);
            expect(missing.activeFound, isFalse);

            answerQuery([published('revoked', 200), published('clear', 300)]);
            final cleared = (await service.fetchPublishedTicketState())!;
            expect(cleared.activeFound, isTrue);
            expect(cleared.active, isEmpty);
          },
        );

        test('reports whether relay history holds a revoked list', () async {
          decrypts('revoked', '{"dmTicketRevokedHashes":["t1"]}');
          decrypts('clear', '{"dmTicketHashes":[]}');
          final service = buildService();

          answerQuery([published('clear', 300)]);
          final clearOnly = (await service.fetchPublishedTicketState())!;
          expect(clearOnly.activeFound, isTrue);
          expect(clearOnly.revokedFound, isFalse);

          answerQuery([published('revoked', 200), published('clear', 300)]);
          final both = (await service.fetchPublishedTicketState())!;
          expect(both.revokedFound, isTrue);
        });

        test('pages back past more than a page of consent-only publishes to '
            'the newest ticket-bearing one', () async {
          answerQuery([
            published('old', 100),
            published('tickets', 200),
            for (var i = 0; i < 12; i++) published('consent-$i', 300 + i),
          ]);
          when(
            () => mockNostrSigner.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => '{"kinds":[1]}');
          decrypts(
            'tickets',
            '{"kinds":[1],"dmTicketHashes":["$activeHash"],'
                '"dmTicketRevokedHashes":["$revokedHash"]}',
          );

          final state = await buildService().fetchPublishedTicketState();

          expect(state!.found, isTrue);
          expect(state.active, equals({activeHash}));
          expect(state.latestRevoked, equals({revokedHash}));
          expect(state.revokedAt, equals({revokedHash: 200}));
        });

        test('reports nothing found when the relay runs out of events without '
            'ticket fields', () async {
          answerQuery([
            for (var i = 0; i < PushNotificationService.ticketReadLimit; i++)
              published('consent-$i', 300 + i),
          ]);
          when(
            () => mockNostrSigner.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => '{"kinds":[1]}');

          final state = await buildService().fetchPublishedTicketState();

          expect(state!.found, isFalse);
          expect(state.active, isEmpty);
        });

        test('returns null once it has read its page limit without ticket '
            'fields', () async {
          answerQuery([
            for (
              var i = 0;
              i <
                  PushNotificationService.ticketReadLimit *
                          PushNotificationService.ticketReadMaxPages +
                      5;
              i++
            )
              published('consent-$i', 1000 + i),
          ]);
          when(
            () => mockNostrSigner.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => '{"kinds":[1]}');

          expect(await buildService().fetchPublishedTicketState(), isNull);
        });

        test('returns null when the relays did not answer', () async {
          answerQuery(const [], timedOut: true);

          expect(await buildService().fetchPublishedTicketState(), isNull);
        });

        test('returns null when an event cannot be decrypted', () async {
          answerQuery([published('new', 200)]);
          when(
            () => mockNostrSigner.nip44Decrypt(any(), any()),
          ).thenAnswer((_) async => null);

          expect(await buildService().fetchPublishedTicketState(), isNull);
        });
      });

      test('encrypts kinds JSON and publishes kind 3083 event to environment relay with OK timeout', () async {
        const prefs = NotificationPreferences(
          commentsEnabled: false,
          mentionsEnabled: false,
          repostsEnabled: false,
        );

        when(
          () => mockNostrSigner.nip44Encrypt(
            testEnvironment.pushServicePubkey,
            any(),
          ),
        ).thenAnswer((_) async => encryptedPayload);

        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: PushNotificationService.pushPreferencesKind,
            content: encryptedPayload,
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((_) async => fakeEvent);

        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: [testEnvironment.relayUrl],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final service = buildService();
        await service.updatePreferences(prefs);

        final captureResult = verify(
          () => mockNostrSigner.nip44Encrypt(
            testEnvironment.pushServicePubkey,
            captureAny(),
          ),
        );
        captureResult.called(1);

        final capturedJson = captureResult.captured.first as String;
        expect(capturedJson, contains('"kinds"'));
        expect(capturedJson, contains('"campaignsEnabled":false'));

        final kinds = prefs.toKindsList();
        for (final kind in kinds) {
          expect(capturedJson, contains(kind.toString()));
        }

        verify(
          () => mockAuthService.createAndSignEvent(
            kind: PushNotificationService.pushPreferencesKind,
            content: encryptedPayload,
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).called(1);

        verify(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).called(1);
        service.dispose();
      });

      test(
        'skips preferences update when push service pubkey is placeholder',
        () async {
          const prefs = NotificationPreferences();
          final service = PushNotificationService(
            authService: mockAuthService,
            nostrClient: mockNostrClient,
            notificationService: mockNotificationService,
            environmentConfig: placeholderEnvironment,
            getToken: () async => testToken,
          );

          await service.updatePreferences(prefs);

          verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
          verifyNever(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          );
          service.dispose();
        },
      );
      test('completes without error when preferences publish receives no OK response', () async {
        const prefs = NotificationPreferences();

        when(() => mockNostrSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);

        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((_) async => fakeEvent);

        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: const [],
            rejectedBy: const {},
            noResponseFrom: [testEnvironment.relayUrl],
          ),
        );

        final service = buildService();
        await expectLater(service.updatePreferences(prefs), completes);
        service.dispose();
      });

      test(
        'completes without error when preferences publish is rejected',
        () async {
          const prefs = NotificationPreferences();

          when(() => mockNostrSigner.nip44Encrypt(any(), any()))
              .thenAnswer((_) async => encryptedPayload);

          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((_) async => fakeEvent);

          when(
            () => mockNostrClient.publishEventAwaitOk(
              fakeEvent,
              targetRelays: [testEnvironment.relayUrl],
              timeout: pushPublishTimeout,
            ),
          ).thenAnswer(
            (_) async => PublishOutcome(
              eventId: fakeEvent.id,
              acceptedBy: const [],
              rejectedBy: {testEnvironment.relayUrl: 'blocked'},
              noResponseFrom: const [],
            ),
          );

          final service = buildService();
          await expectLater(service.updatePreferences(prefs), completes);
          service.dispose();
        },
      );

      test(
        'drops preferences update when session changes after signing',
        () async {
          const prefs = NotificationPreferences();
          var current = true;
          when(() => mockNostrSigner.nip44Encrypt(any(), any()))
              .thenAnswer((_) async => encryptedPayload);

          final fakeEvent = _FakeEvent();
          when(
            () => mockAuthService.createAndSignEvent(
              kind: PushNotificationService.pushPreferencesKind,
              content: encryptedPayload,
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((_) async {
            current = false;
            return fakeEvent;
          });

          final service = buildService(isCurrent: () => current);
          await service.updatePreferences(prefs);

          verifyNever(() => mockNostrClient.publishEvent(any()));
          service.dispose();
        },
      );

      // Kind 3083 is a regular kind: every distinct signed event a relay
      // stores stays stored, so re-signing a retry leaves duplicates (#8380).
      group('after an attempt no relay confirmed', () {
        const prefs = NotificationPreferences(commentsEnabled: false);
        late _MockEvent first;
        late _MockEvent second;
        late _MockEvent third;

        setUp(() {
          first = _eventWithId('first-preferences-event-id');
          second = _eventWithId('second-preferences-event-id');
          third = _eventWithId('third-preferences-event-id');
        });

        test(
          're-sends the same signed event instead of signing a new one',
          () async {
            final published = stubSignAndPublish(
              PushNotificationService.pushPreferencesKind,
              [first, second],
              [silentOutcome, acceptedOutcome],
            );
            final service = buildService();

            expect(await service.updatePreferences(prefs), isFalse);
            expect(await service.updatePreferences(prefs), isTrue);

            expect(published, [same(first), same(first)]);
            service.dispose();
          },
        );

        test('signs a new event when the preferences changed since', () async {
          final published = stubSignAndPublish(
            PushNotificationService.pushPreferencesKind,
            [first, second],
            [silentOutcome, acceptedOutcome],
          );
          final service = buildService();

          await service.updatePreferences(prefs);
          await service.updatePreferences(
            const NotificationPreferences(likesEnabled: false),
          );

          expect(published, [same(first), same(second)]);
          service.dispose();
        });

        // Re-sending the first event here would be confirmed as a duplicate
        // while the push service kept the newer choice.
        test(
          'signs a new event for an earlier choice after a newer one was '
          'confirmed',
          () async {
            final published = stubSignAndPublish(
              PushNotificationService.pushPreferencesKind,
              [first, second, third],
              [silentOutcome, acceptedOutcome, acceptedOutcome],
            );
            final service = buildService();

            await service.updatePreferences(prefs);
            await service.updatePreferences(
              const NotificationPreferences(likesEnabled: false),
            );
            await service.updatePreferences(prefs);

            expect(published, [same(first), same(second), same(third)]);
            service.dispose();
          },
        );

        test(
          'signs a new event after the relay refused the kept one',
          () async {
            final published = stubSignAndPublish(
              PushNotificationService.pushPreferencesKind,
              [first, second],
              [silentOutcome, refusedOutcome, acceptedOutcome],
            );
            final service = buildService();

            await service.updatePreferences(prefs);
            await service.updatePreferences(prefs);
            await service.updatePreferences(prefs);

            expect(published, [same(first), same(first), same(second)]);
            service.dispose();
          },
        );

        test('signs a new event when the signed-in account changed', () async {
          const otherPubkey =
              '0987654321fedcba0987654321fedcba0987654321fedcba0987654321fedcba';
          final published = stubSignAndPublish(
            PushNotificationService.pushPreferencesKind,
            [first, second],
            [silentOutcome, acceptedOutcome],
          );
          final service = buildService();

          await service.updatePreferences(prefs);
          when(() => mockAuthService.currentIdentity).thenReturn(
            BunkerNostrIdentity(
              pubkey: otherPubkey,
              remoteSigner: mockNostrSigner,
            ),
          );
          await service.updatePreferences(prefs);

          expect(published, [same(first), same(second)]);
          service.dispose();
        });
      });

      group('monotonic created_at across same-second preference changes', () {
        test(
          'same-second opt-in then opt-out stamps strictly increasing createdAt',
          () async {
            final fixedNow = DateTime.utc(2026, 11, 25, 15);
            final stampedCreatedAts = <int>[];
            final persistedByPubkey = <String, int>{};
            var eventCounter = 0;

            when(
              () => mockAuthService.createAndSignEvent(
                kind: PushNotificationService.pushPreferencesKind,
                content: any(named: 'content'),
                tags: any(named: 'tags'),
                createdAt: any(named: 'createdAt'),
              ),
            ).thenAnswer((invocation) async {
              final createdAt = invocation.namedArguments[#createdAt] as int;
              stampedCreatedAts.add(createdAt);
              return _eventWithId(
                'pref-${++eventCounter}',
                createdAt: createdAt,
              );
            });
            when(
              () => mockNostrClient.publishEventAwaitOk(
                any(),
                targetRelays: any(named: 'targetRelays'),
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer(
              (invocation) async => acceptedOutcome(
                invocation.positionalArguments.single as Event,
              ),
            );

            final service = buildService(
              now: () => fixedNow,
              readLastPreferencesCreatedAt: (pubkey) async =>
                  persistedByPubkey[pubkey],
              writeLastPreferencesCreatedAt: (pubkey, createdAt) async {
                persistedByPubkey[pubkey] = createdAt;
              },
            );

            expect(
              await service.updatePreferences(
                const NotificationPreferences(directMessagesEnabled: true),
              ),
              isTrue,
            );
            expect(
              await service.updatePreferences(
                const NotificationPreferences(),
              ),
              isTrue,
            );

            expect(stampedCreatedAts, hasLength(2));
            expect(stampedCreatedAts[1], stampedCreatedAts[0] + 1);
            expect(persistedByPubkey[testPubkey], stampedCreatedAts[1]);
            service.dispose();
          },
        );

        test(
          'uncertain publish advances floor for a different update while retrying identical request reuses the kept event',
          () async {
            final fixedNow = DateTime.utc(2026, 11, 25, 15, 1);
            final stampedCreatedAts = <int>[];
            final persistedByPubkey = <String, int>{};
            final outcomes = <PublishOutcome Function(Event)>[
              silentOutcome,
              acceptedOutcome,
              acceptedOutcome,
            ];
            var eventCounter = 0;

            when(
              () => mockAuthService.createAndSignEvent(
                kind: PushNotificationService.pushPreferencesKind,
                content: any(named: 'content'),
                tags: any(named: 'tags'),
                createdAt: any(named: 'createdAt'),
              ),
            ).thenAnswer((invocation) async {
              final createdAt = invocation.namedArguments[#createdAt] as int;
              stampedCreatedAts.add(createdAt);
              return _eventWithId(
                'pref-${++eventCounter}',
                createdAt: createdAt,
              );
            });
            when(
              () => mockNostrClient.publishEventAwaitOk(
                any(),
                targetRelays: any(named: 'targetRelays'),
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer(
              (invocation) async => outcomes.removeAt(0)(
                invocation.positionalArguments.single as Event,
              ),
            );

            final service = buildService(
              now: () => fixedNow,
              readLastPreferencesCreatedAt: (pubkey) async =>
                  persistedByPubkey[pubkey],
              writeLastPreferencesCreatedAt: (pubkey, createdAt) async {
                persistedByPubkey[pubkey] = createdAt;
              },
            );

            const optIn = NotificationPreferences(directMessagesEnabled: true);
            const optOut = NotificationPreferences();
            expect(await service.updatePreferences(optIn), isFalse);
            expect(await service.updatePreferences(optIn), isTrue);
            expect(await service.updatePreferences(optOut), isTrue);

            expect(stampedCreatedAts, hasLength(2));
            expect(stampedCreatedAts[1], stampedCreatedAts[0] + 1);
            service.dispose();
          },
        );

        test(
          'rejected publish does not advance monotonic floor and fresh service respects persisted floor',
          () async {
            final fixedNow = DateTime.utc(2026, 11, 25, 15, 2);
            final stampedCreatedAts = <int>[];
            final persistedByPubkey = <String, int>{};
            final outcomes = <PublishOutcome Function(Event)>[
              refusedOutcome,
              acceptedOutcome,
              acceptedOutcome,
            ];
            var eventCounter = 0;

            when(
              () => mockAuthService.createAndSignEvent(
                kind: PushNotificationService.pushPreferencesKind,
                content: any(named: 'content'),
                tags: any(named: 'tags'),
                createdAt: any(named: 'createdAt'),
              ),
            ).thenAnswer((invocation) async {
              final createdAt = invocation.namedArguments[#createdAt] as int;
              stampedCreatedAts.add(createdAt);
              return _eventWithId(
                'pref-${++eventCounter}',
                createdAt: createdAt,
              );
            });
            when(
              () => mockNostrClient.publishEventAwaitOk(
                any(),
                targetRelays: any(named: 'targetRelays'),
                timeout: any(named: 'timeout'),
              ),
            ).thenAnswer(
              (invocation) async => outcomes.removeAt(0)(
                invocation.positionalArguments.single as Event,
              ),
            );

            final service1 = buildService(
              now: () => fixedNow,
              readLastPreferencesCreatedAt: (pubkey) async =>
                  persistedByPubkey[pubkey],
              writeLastPreferencesCreatedAt: (pubkey, createdAt) async {
                persistedByPubkey[pubkey] = createdAt;
              },
            );

            expect(
              await service1.updatePreferences(
                const NotificationPreferences(directMessagesEnabled: true),
              ),
              isFalse,
            );
            expect(persistedByPubkey, isEmpty);

            expect(
              await service1.updatePreferences(
                const NotificationPreferences(directMessagesEnabled: true),
              ),
              isTrue,
            );
            expect(stampedCreatedAts[1], stampedCreatedAts[0]);
            expect(persistedByPubkey[testPubkey], stampedCreatedAts[1]);
            service1.dispose();

            final service2 = buildService(
              now: () => fixedNow,
              readLastPreferencesCreatedAt: (pubkey) async =>
                  persistedByPubkey[pubkey],
              writeLastPreferencesCreatedAt: (pubkey, createdAt) async {
                persistedByPubkey[pubkey] = createdAt;
              },
            );
            expect(
              await service2.updatePreferences(const NotificationPreferences()),
              isTrue,
            );
            expect(stampedCreatedAts[2], stampedCreatedAts[1] + 1);
            service2.dispose();
          },
        );
      });
    });

    group('fetchPublishedPreferences', () {
      const choices = '{"kinds":[1,3,16,34236],"campaignsEnabled":true}';
      const synced =
          '{"kinds":[1,3,7,16,34236],"campaignsEnabled":false,'
          '"deliveryMode":"instant"}';
      final november = DateTime.utc(2026, 11).millisecondsSinceEpoch ~/ 1000;
      final december20 =
          DateTime.utc(2026, 12, 20).millisecondsSinceEpoch ~/ 1000;
      late List<String> decrypted;

      /// The relay holds one record per entry, by `created_at`. A record's
      /// content is its plaintext.
      void relayHolds(
        Map<int, String> records, {
        bool timedOut = false,
        bool authRestricted = false,
      }) {
        when(
          () => mockNostrClient.readEvents(
            any(),
            // Only the relay the preferences are published to.
            tempRelays: [testEnvironment.relayUrl],
            relayTypes: const [RelayType.temp],
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        ).thenAnswer((invocation) async {
          final events = <String, Event>{};
          for (final filter
              in invocation.positionalArguments.first as List<Filter>) {
            final until = filter.until;
            final page = [
              for (final MapEntry(key: createdAt, value: content)
                  in records.entries)
                if (until == null || createdAt <= until)
                  Event(
                    testPubkey,
                    PushNotificationService.pushPreferencesKind,
                    [
                      ['p', configuredPushServicePubkey],
                    ],
                    content,
                    createdAt: createdAt,
                  ),
            ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            events.addAll({
              for (final event in page.take(filter.limit!)) event.id: event,
            });
          }
          return QueryResult(
            events: events.values.toList(),
            endedBy: timedOut ? QueryEnd.deadline : QueryEnd.complete,
            authRestrictedRelays: [
              if (authRestricted) testEnvironment.relayUrl,
            ],
          );
        });
        decrypted = [];
        when(
          () => mockNostrSigner.nip44Decrypt(
            configuredPushServicePubkey,
            any(),
          ),
        ).thenAnswer((invocation) async {
          final content = invocation.positionalArguments.last as String;
          decrypted.add(content);
          return content;
        });
      }

      test('returns the choices of the newest record', () async {
        relayHolds({november: '{"kinds":[7]}', november + 1: choices});

        final read = await buildService().fetchPublishedPreferences();

        expect(
          read,
          equals(
            const NotificationPreferences(
              likesEnabled: false,
              campaignsEnabled: true,
            ),
          ),
        );
        expect(decrypted, equals([choices]));
      });

      test('passes over any number of records from apps that sync', () async {
        relayHolds({
          november: choices,
          for (var i = 0; i < 25; i++) december20 + i: synced,
        });

        final read = await buildService().fetchPublishedPreferences();

        expect(read?.likesEnabled, isFalse);
        expect(
          decrypted,
          hasLength(PushNotificationService.ticketReadLimit + 1),
        );
      });

      test('finds a choice between records from apps that sync', () async {
        relayHolds({
          november: '{"kinds":[1,3,7,16,34236]}',
          december20: choices,
          december20 + 1: synced,
        });

        final read = await buildService().fetchPublishedPreferences();

        expect(read?.likesEnabled, isFalse);
      });

      test('passes over records that only carry DM push tickets', () async {
        relayHolds({november: choices, november + 1: '{"dmTicketHashes":[]}'});

        final read = await buildService().fetchPublishedPreferences();

        expect(read?.likesEnabled, isFalse);
      });

      test('keeps new posts on for an app too old to know them', () async {
        final july = DateTime.utc(2026, 7).millisecondsSinceEpoch ~/ 1000;
        relayHolds({july: '{"kinds":[1,7,16]}'});

        final read = await buildService().fetchPublishedPreferences();

        expect(
          read,
          equals(const NotificationPreferences(followsEnabled: false)),
        );
      });

      test('keeps new posts off when the app could turn them off', () async {
        // 1.0.19 to 1.0.22 had the switch but sent no campaignsEnabled.
        final september = DateTime.utc(2026, 9).millisecondsSinceEpoch ~/ 1000;
        relayHolds({september: '{"kinds":[1,3,7,16]}'});

        final read = await buildService().fetchPublishedPreferences();

        expect(
          read,
          equals(const NotificationPreferences(newPostsEnabled: false)),
        );
      });

      test('returns the defaults when apps that sync sent every record, or '
          'there is none', () async {
        relayHolds({december20: synced});
        expect(
          await buildService().fetchPublishedPreferences(),
          equals(const NotificationPreferences()),
        );

        relayHolds({});
        expect(
          await buildService().fetchPublishedPreferences(),
          equals(const NotificationPreferences()),
        );
      });

      test('returns null when the relay does not answer', () async {
        relayHolds({november: choices}, timedOut: true);

        expect(await buildService().fetchPublishedPreferences(), isNull);
        expect(decrypted, isEmpty);
      });

      test(
        'an auth-restricted answer cannot establish default choices',
        () async {
          relayHolds({}, authRestricted: true);

          expect(await buildService().fetchPublishedPreferences(), isNull);
        },
      );

      test('needs one answer from the relay', () async {
        relayHolds({november: choices, december20: synced});

        final read = await buildService().fetchPublishedPreferences();

        expect(read?.likesEnabled, isFalse);
        verify(
          () => mockNostrClient.readEvents(
            any(),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            useCache: any(named: 'useCache'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          ),
        ).called(1);
      });

      test('returns null when the login is replaced while a record is '
          'decrypted', () async {
        relayHolds({november: choices});
        final replacement = _MockLocalIdentity();
        when(
          () => mockNostrSigner.nip44Decrypt(any(), any()),
        ).thenAnswer((_) async {
          when(() => mockAuthService.currentIdentity).thenReturn(replacement);
          return choices;
        });

        expect(await buildService().fetchPublishedPreferences(), isNull);
        expect(mockAuthService.currentIdentity, same(replacement));
      });

      test('throws when a record cannot be decrypted', () async {
        relayHolds({november: choices});
        when(
          () => mockNostrSigner.nip44Decrypt(any(), any()),
        ).thenAnswer((_) async => null);

        await expectLater(
          buildService().fetchPublishedPreferences(),
          throwsFormatException,
        );
      });
    });

    group('handleForegroundMessage', () {
      test('displays a local notification carrying the normalized tap '
          'payload', () async {
        when(
          () => mockNotificationService.sendLocal(
            title: any(named: 'title'),
            body: any(named: 'body'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) async {});

        const data = {
          'title': 'New comment',
          'body': 'alice commented',
          'type': 'comment',
          'eventId': 'comment_event',
          'referencedEventId': 'video_event',
          'senderPubkey': 'alice_hex',
        };

        final service = buildService();
        await service.handleForegroundMessage(data);

        final payload =
            verify(
                  () => mockNotificationService.sendLocal(
                    title: 'New comment',
                    body: 'alice commented',
                    payload: captureAny(named: 'payload'),
                  ),
                ).captured.single
                as String;
        // The foreground banner attaches exactly the shared payload shape.
        expect(jsonDecode(payload), equals(localNotificationTapPayload(data)));
        expect((jsonDecode(payload) as Map)['notificationType'], 'comment');
        service.dispose();
      });

      test(
        'preserves senderPubkey for a follow (no referencedEventId)',
        () async {
          when(
            () => mockNotificationService.sendLocal(
              title: any(named: 'title'),
              body: any(named: 'body'),
              payload: any(named: 'payload'),
            ),
          ).thenAnswer((_) async {});

          const data = {
            'title': 'New follower',
            'body': 'bob started following you',
            'type': 'follow',
            'eventId': 'contact_event',
            'senderPubkey': 'bob_hex',
          };

          final service = buildService();
          await service.handleForegroundMessage(data);

          final payload =
              verify(
                    () => mockNotificationService.sendLocal(
                      title: any(named: 'title'),
                      body: any(named: 'body'),
                      payload: captureAny(named: 'payload'),
                    ),
                  ).captured.single
                  as String;
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          expect(decoded['notificationType'], 'follow');
          expect(decoded['senderPubkey'], 'bob_hex');
          expect(decoded['referencedEventId'], isNull);
          service.dispose();
        },
      );

      test('uses default app name as title when title is missing', () async {
        when(
          () => mockNotificationService.sendLocal(
            title: any(named: 'title'),
            body: any(named: 'body'),
            payload: any(named: 'payload'),
          ),
        ).thenAnswer((_) async {});

        final service = buildService();
        await service.handleForegroundMessage({
          'body': 'Someone liked your video',
        });

        verify(
          () => mockNotificationService.sendLocal(
            title: 'Divine',
            body: 'Someone liked your video',
            payload: any(named: 'payload'),
          ),
        ).called(1);
        service.dispose();
      });

      test('does not send notification when body is missing', () async {
        final service = buildService();
        await service.handleForegroundMessage({'title': 'New Like'});

        verifyNever(
          () => mockNotificationService.sendLocal(
            title: any(named: 'title'),
            body: any(named: 'body'),
            payload: any(named: 'payload'),
          ),
        );
        service.dispose();
      });
    });

    group('registerToken', () {
      test('publishes provided refreshed token through environment relay OK publish', () async {
        when(() => mockNostrSigner.nip44Encrypt(any(), any()))
            .thenAnswer((_) async => encryptedPayload);
        when(() => mockAuthService.currentIdentity).thenReturn(
          KeycastNostrIdentity(pubkey: testPubkey, rpcSigner: mockNostrSigner),
        );

        final fakeEvent = _FakeEvent();
        when(
          () => mockAuthService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => fakeEvent);

        when(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: fakeEvent.id,
            acceptedBy: [testEnvironment.relayUrl],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );

        final service = buildService();

        await service.registerToken(testPubkey, 'new-refreshed-token');

        final registrationCapture = verify(
          () => mockNostrSigner.nip44Encrypt(
            testEnvironment.pushServicePubkey,
            captureAny(),
          ),
        );
        registrationCapture.called(1);
        final registrationJson = jsonDecode(
          registrationCapture.captured.single as String,
        ) as Map<String, dynamic>;
        expect(registrationJson['token'], 'new-refreshed-token');
        expect(
          registrationJson['timezoneOffsetMinutes'],
          testTimeZoneOffsetMinutes,
        );

        verify(
          () => mockNostrClient.publishEventAwaitOk(
            fakeEvent,
            targetRelays: [testEnvironment.relayUrl],
            timeout: pushPublishTimeout,
          ),
        ).called(1);

        service.dispose();
      });

      test(
        'drops refreshed token registration when session is stale',
        () async {
          when(() => mockAuthService.currentIdentity).thenReturn(
            KeycastNostrIdentity(
              pubkey: testPubkey,
              rpcSigner: mockNostrSigner,
            ),
          );
          final service = buildService(isCurrent: () => false);

          await service.registerToken(testPubkey, 'new-refreshed-token');

          verifyNever(() => mockNostrSigner.nip44Encrypt(any(), any()));
          service.dispose();
        },
      );
    });

    group('dispose', () {
      test('completes without errors', () {
        final service = buildService();
        expect(service.dispose, returnsNormally);
      });
    });
  });
}
