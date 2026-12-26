// ABOUTME: Overlapping refreshes of one expired Divine login
// ABOUTME: The device must end up holding the token Keycast still accepts

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/services/auth/account_session_store.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';
import 'support/auth_service_test_harness.dart';

class _MockUserDataCleanupService extends Mock
    implements UserDataCleanupService {}

/// Rotates refresh tokens the way Keycast does: each one works once.
class _RotatingKeycast {
  bool reachable = true;

  /// Holds back the answer to a refresh the server has already carried out.
  Completer<void>? answerHeld;
  int _generation = 0;

  int get refreshes => _generation;
  String get currentRefreshToken => 'refresh-$_generation';

  Future<http.Response> respond(http.Request request) async {
    if (!reachable) throw http.ClientException('offline');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    if (body['refresh_token'] != currentRefreshToken) {
      return http.Response(jsonEncode({'error': 'invalid_grant'}), 400);
    }
    _generation++;
    final generation = _generation;
    await answerHeld?.future;
    return http.Response(
      jsonEncode({
        'bunker_url': 'https://keycast.example.invalid',
        'access_token': 'access-$generation',
        'refresh_token': 'refresh-$generation',
        'expires_in': 3600,
      }),
      200,
    );
  }
}

/// Reports each read of the saved session, so a test can start a second
/// caller at an exact point of the first one.
class _ObservedStorage extends FlutterSecureStorage {
  void Function()? onSessionRead;

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    if (key == 'keycast_session') onSessionRead?.call();
    return super.read(key: key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthService overlapping refreshes', () {
    final owner = testPubkeyFromSeed(1);

    late _RotatingKeycast keycast;
    late _ObservedStorage storage;
    late AuthServiceChannelMocks channels;
    late AuthService Function({Duration? startupTimeout}) buildService;

    setUp(() {
      keycast = _RotatingKeycast();
      storage = _ObservedStorage();
      channels = AuthServiceChannelMocks.install();
      final cleanupService = _MockUserDataCleanupService();
      stubUserDataCleanupSuccess(cleanupService);
      SharedPreferences.setMockInitialValues({
        kKnownAccountsKey: '[]',
        kAuthenticationSourceKey: AuthenticationSource.divineOAuth.code,
        kLastUsedNpubKey: SecureKeyContainer.fromPublicKey(owner).npub,
        'tos_accepted': true,
      });
      channels.secureStorage['keycast_session'] = jsonEncode(
        KeycastSession(
          bunkerUrl: 'https://keycast.example.invalid',
          accessToken: 'access-0',
          expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
          refreshToken: keycast.currentRefreshToken,
          userPubkey: owner,
        ).toJson(),
      );
      channels.secureStorage['keycast_refresh_token'] =
          keycast.currentRefreshToken;

      final client = KeycastOAuth(
        config: const OAuthConfig(
          serverUrl: 'https://keycast.example.invalid',
          clientId: 'synthetic-client',
          redirectUri: 'test://callback',
        ),
        storage: SecureKeycastStorage(storage),
        httpClient: MockClient(keycast.respond),
      );
      addTearDown(client.close);
      buildService = ({startupTimeout}) {
        final service = AuthService(
          backgroundActivityManager: BackgroundActivityManager(),
          userDataCleanupService: cleanupService,
          keyStorage: SecureKeyStorage(
            securityConfig: const SecurityConfig(requireHardwareBacked: false),
          ),
          flutterSecureStorage: storage,
          oauthClient: client,
          startupNetworkOperationTimeout: startupTimeout,
        );
        addTearDown(service.dispose);
        return service;
      };
    });

    tearDown(AuthServiceChannelMocks.remove);

    String? savedSessionToken() =>
        (jsonDecode(channels.secureStorage['keycast_session']!)
                as Map<String, dynamic>)['refresh_token']
            as String?;

    test('keep the newest token when a token request overlaps', () async {
      // Offline at launch: the account comes back signed in with an expired
      // login, which the app refreshes once it is online again.
      final authService = buildService();
      keycast.reachable = false;
      await ignoringDiscoveryErrors(authService.initialize);
      await pumpEventQueue();
      keycast.reachable = true;
      expect(authService.isAuthenticated, isTrue);
      expect(authService.hasExpiredOAuthSession, isTrue);
      expect(keycast.refreshes, isZero);

      // Start the second caller while the first makes its last check before
      // refreshing, so its own check lands on the refreshed session.
      // It starts from the test's own zone: storage calls made inside the
      // first caller's credential transaction would join it, not wait for it.
      final outside = Zone.current;
      Future<String?>? token;
      var reads = 0;
      storage.onSessionRead = () {
        reads++;
        if (reads == 2) {
          expect(keycast.refreshes, isZero);
          token = outside.run(authService.getBoundDivineAccessToken);
        }
      };

      final refreshed = await ignoringDiscoveryErrors(
        authService.tryRefreshExpiredSession,
      );
      final accessToken = await token;
      await pumpEventQueue();

      expect(refreshed, isTrue);
      expect(keycast.refreshes, equals(1));
      expect(accessToken, equals('access-1'));
      expect(savedSessionToken(), equals(keycast.currentRefreshToken));
      expect(
        channels.secureStorage['keycast_refresh_token'],
        equals(keycast.currentRefreshToken),
      );
    });

    test('keep the newest token when Keycast answers after startup has '
        'stopped waiting', () async {
      final answerHeld = keycast.answerHeld = Completer<void>();
      final authService = buildService(startupTimeout: Duration.zero);
      // Startup has given up waiting and is about to save the session it
      // loaded, which queues behind the refresh still running.
      final fellBack = authService.authStateStream.firstWhere(
        (state) => state == AuthState.authenticating,
      );

      final launch = ignoringDiscoveryErrors(authService.initialize);
      await fellBack;
      await pumpEventQueue();
      expect(keycast.refreshes, equals(1));
      expect(savedSessionToken(), equals('refresh-0'));
      answerHeld.complete();
      await launch;
      await pumpEventQueue();

      // The signer is set up from the session that refresh stored.
      expect(keycast.refreshes, equals(1));
      expect(authService.hasExpiredOAuthSession, isFalse);
      expect(authService.isAuthenticated, isTrue);
      expect(savedSessionToken(), equals(keycast.currentRefreshToken));
      expect(
        channels.secureStorage['keycast_refresh_token'],
        equals(keycast.currentRefreshToken),
      );
    });
  });
}
