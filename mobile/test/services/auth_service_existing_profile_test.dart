// ABOUTME: Tests that AuthService hands the kind-0 its post-sign-in profile
// ABOUTME: check verifies to the onExistingProfileDiscovered callback.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Event, EventKind, generatePrivateKey, getPublicKey;
import 'package:openvine/models/known_account.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_web_socket_channel.dart';
import 'support/auth_service_test_harness.dart';

class _MockUserDataCleanupService extends Mock
    implements UserDataCleanupService {}

class _MockRelayDiscoveryService extends Mock
    implements RelayDiscoveryService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(AuthService, () {
    late _MockUserDataCleanupService cleanupService;

    setUp(() {
      cleanupService = _MockUserDataCleanupService();
      stubUserDataCleanupSuccess(cleanupService);
      AuthServiceChannelMocks.install();
      SharedPreferences.setMockInitialValues({kKnownAccountsKey: '[]'});
    });

    tearDown(AuthServiceChannelMocks.remove);

    group('onExistingProfileDiscovered', () {
      test(
        'receives the kind-0 the profile check verifies after sign-in',
        () async {
          final privateKey = generatePrivateKey();
          final discovery = _MockRelayDiscoveryService();
          when(() => discovery.discoverRelays(any())).thenAnswer(
            (_) async => RelayDiscoveryResult.failure('No network in tests'),
          );
          when(() => discovery.clearCache(any())).thenAnswer((_) async {});
          final channelFactory = FakeWebSocketChannelFactory();
          final discovered = Completer<Event>();
          final authService = AuthService(
            backgroundActivityManager: BackgroundActivityManager(),
            userDataCleanupService: cleanupService,
            keyStorage: SecureKeyStorage(
              securityConfig: SecurityConfig.desktop,
            ),
            flutterSecureStorage: const FlutterSecureStorage(),
            relayDiscoveryService: discovery,
            profileCheckIndexerUrl: 'wss://indexer.test.divine.video',
            profileCheckChannelFactory: channelFactory,
            onExistingProfileDiscovered: (event) async {
              discovered.complete(event);
            },
          );
          addTearDown(authService.dispose);

          final result = await authService.importFromHex(privateKey);
          expect(result.success, isTrue);

          final channel = await channelFactory.firstChannel;
          await pumpEventQueue();
          // The REQ is sent once the listener is attached.
          expect(channel.sentFrames, isNotEmpty);
          final kind0 = Event(
            getPublicKey(privateKey),
            EventKind.metadata,
            const <List<String>>[],
            '{"name":"alice"}',
          )..sign(privateKey);
          channel.simulateMessage(
            jsonEncode(<dynamic>['EVENT', 'sub', kind0.toJson()]),
          );

          final event = await discovered.future.timeout(
            const Duration(seconds: 5),
          );
          expect(event.id, equals(kind0.id));
        },
      );
    });
  });
}
