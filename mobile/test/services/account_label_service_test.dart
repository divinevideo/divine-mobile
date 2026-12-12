// ABOUTME: Tests account-label persistence and Kind 1985 publication.
// ABOUTME: Pins the storage key shared with account cleanup.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:openvine/constants/nostr_event_kinds.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/account_label_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(_FakeEvent());
    registerFallbackValue(Duration.zero);
  });

  group(AccountLabelService, () {
    late _MockAuthService authService;
    late _MockNostrClient nostrClient;
    late AccountLabelService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      authService = _MockAuthService();
      nostrClient = _MockNostrClient();
      service = AccountLabelService(
        authService: authService,
        nostrClient: nostrClient,
      );
      when(() => authService.currentPublicKeyHex).thenReturn(null);
    });

    test(
      'initialize loads persisted defaults before initialized resolves',
      () async {
        SharedPreferences.setMockInitialValues({
          AccountLabelService.accountLabelStorageKey: 'nudity,violence',
        });
        service = AccountLabelService(
          authService: authService,
          nostrClient: nostrClient,
        );

        await service.initialize();
        await service.initialized;

        expect(service.accountLabels, {
          ContentLabel.nudity,
          ContentLabel.violence,
        });
        expect(service.defaultVideoLabels, service.accountLabels);
        expect(service.hasAccountLabels, isTrue);
      },
    );

    test('persists labels and publishes a self-label event', () async {
      const pubkey =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      final event = Event(pubkey, NostrEventKinds.label, const [], '');
      when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
      when(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => event);
      when(
        () => nostrClient.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer(
        (_) async => PublishOutcome(
          eventId: event.id,
          acceptedBy: const ['wss://relay.example.com'],
          rejectedBy: const {},
          noResponseFrom: const [],
        ),
      );

      await service.setAccountLabels({
        ContentLabel.nudity,
        ContentLabel.violence,
      });

      final prefs = await SharedPreferences.getInstance();
      expect(
        ContentLabel.fromCsv(
          prefs.getString(AccountLabelService.accountLabelStorageKey),
        ),
        {ContentLabel.nudity, ContentLabel.violence},
      );
      final call = verify(
        () => authService.createAndSignEvent(
          kind: captureAny(named: 'kind'),
          content: captureAny(named: 'content'),
          tags: captureAny(named: 'tags'),
        ),
      ).captured;
      expect(call[0], NostrEventKinds.label);
      expect(call[1], isEmpty);
      expect(
        call[2],
        containsAll(<List<String>>[
          ['L', 'content-warning'],
          ['l', 'nudity', 'content-warning'],
          ['l', 'violence', 'content-warning'],
          ['p', pubkey, 'wss://relay.divine.video'],
        ]),
      );
      verify(
        () => nostrClient.publishEventAwaitOk(
          event,
          targetRelays: any(named: 'targetRelays'),
          timeout: any(named: 'timeout'),
          canPublish: any(named: 'canPublish'),
        ),
      ).called(1);
    });

    test('clearing labels removes persistence without publishing', () async {
      SharedPreferences.setMockInitialValues({
        AccountLabelService.accountLabelStorageKey: 'nudity',
      });

      await service.setAccountLabels({});

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.containsKey(AccountLabelService.accountLabelStorageKey),
        isFalse,
      );
      expect(service.buildProfileTags(), isEmpty);
      verifyNever(
        () => authService.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
        ),
      );
    });

    group('publish confirmation (#11979)', () {
      const pubkey =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const relay = 'wss://relay.example.com';
      final event = Event(pubkey, NostrEventKinds.label, const [], '');

      setUp(() async {
        // The capture buffer is process-global and the merged test run
        // shares one isolate, so the lines must not outlive this test.
        await LogCaptureService().clearAllLogs();
        when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
        when(
          () => authService.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => event);
        // A socket always takes the frame here, so that alone must not be
        // reported as published.
        when(
          () => nostrClient.publishEvent(any()),
        ).thenAnswer((_) async => PublishSuccess(event: event));
      });

      tearDown(() => LogCaptureService().clearAllLogs());

      void relayAnswers({
        List<String> acceptedBy = const [],
        Map<String, String> rejectedBy = const {},
      }) {
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer(
          (_) async => PublishOutcome(
            eventId: event.id,
            acceptedBy: acceptedBy,
            rejectedBy: rejectedBy,
            noResponseFrom: const [],
          ),
        );
      }

      List<LogEntry> serviceLogs() => LogCaptureService()
          .getRecentLogs()
          .where((entry) => entry.name == 'AccountLabelService')
          .toList();

      test('only allows a delayed send in the originating session', () async {
        relayAnswers(acceptedBy: [relay]);
        await service.setAccountLabels({ContentLabel.nudity});

        final captured = verify(
          () => nostrClient.publishEventAwaitOk(
            event,
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
            canPublish: captureAny(named: 'canPublish'),
          ),
        ).captured.single;
        expect(captured, isA<bool Function()>());
        final canPublish = captured as bool Function();
        expect(canPublish(), isTrue);

        when(() => authService.currentPublicKeyHex).thenReturn('b' * 64);
        expect(canPublish(), isFalse);

        when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
        service.dispose();
        expect(canPublish(), isFalse);
      });

      test('does not report labels no relay accepted as published', () async {
        const privateRelay = '$relay/route?tenant=fixture-route';
        relayAnswers(rejectedBy: const {privateRelay: 'blocked: injected'});

        await service.setAccountLabels({ContentLabel.nudity});

        final logs = serviceLogs();
        expect(
          logs.where((entry) => entry.message.contains('Published')),
          isEmpty,
        );
        final warnings = logs
            .where((entry) => entry.level == LogLevel.warning)
            .toList();
        expect(warnings, hasLength(1));
        expect(
          warnings.single.message,
          allOf(
            contains('blocked'),
            contains(event.id),
            isNot(contains('fixture-route')),
          ),
        );
      });

      test('logs a publish that threw with its error kept out of the '
          'message', () async {
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenThrow(StateError('socket gone'));

        await service.setAccountLabels({ContentLabel.nudity});

        final errors = serviceLogs()
            .where((entry) => entry.level == LogLevel.error)
            .toList();
        expect(errors, hasLength(1));
        expect(errors.single.message, isNot(contains('socket gone')));
        expect(errors.single.error, contains('socket gone'));
        expect(errors.single.stackTrace, isNotNull);
      });

      test('reports labels published once a relay accepts them', () async {
        relayAnswers(acceptedBy: const [relay]);

        await service.setAccountLabels({ContentLabel.nudity});

        expect(
          serviceLogs().where(
            (entry) => entry.message.contains(
              'Published account labels: nudity',
            ),
          ),
          hasLength(1),
        );
      });
    });
  });
}
