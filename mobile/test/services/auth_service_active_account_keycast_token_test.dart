// ABOUTME: Tests AuthService.activeAccountKeycastToken: the Keycast bearer token
// ABOUTME: is only handed out for the account a caller is acting for.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, Nip19, generatePrivateKey;
import 'package:openvine/models/known_account.dart';
import 'package:openvine/services/auth/account_session_store.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/auth_service_test_harness.dart';

class _MockUserDataCleanupService extends Mock
    implements UserDataCleanupService {}

class _MockKeycastOAuth extends Mock implements KeycastOAuth {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthService activeAccountKeycastToken', () {
    const accessToken = 'test-access-token';
    const otherAccountPubkey =
        'cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd';

    late _MockUserDataCleanupService cleanupService;
    late _MockKeycastOAuth oauthClient;
    late AuthServiceChannelMocks channelMocks;

    setUp(() {
      cleanupService = _MockUserDataCleanupService();
      oauthClient = _MockKeycastOAuth();
      stubUserDataCleanupSuccess(cleanupService);
      channelMocks = AuthServiceChannelMocks.install();
      SharedPreferences.setMockInitialValues({kKnownAccountsKey: '[]'});
    });

    tearDown(AuthServiceChannelMocks.remove);

    Future<(AuthService, String)> signedInAuthService() async {
      final privateKeyHex = generatePrivateKey();
      final pubkeyHex = SecureKeyContainer.fromPrivateKeyHex(
        privateKeyHex,
      ).publicKeyHex;
      final authService = buildTestAuthService(
        cleanupService: cleanupService,
        oauthClient: oauthClient,
      );
      addTearDown(authService.dispose);
      await ignoringDiscoveryErrors(
        () => authService.importFromNsec(Nip19.encodePrivateKey(privateKeyHex)),
      );
      expect(authService.currentPublicKeyHex, pubkeyHex);
      return (authService, pubkeyHex);
    }

    void stubSessionFor(String owner) {
      when(oauthClient.getStoredSession).thenAnswer(
        (_) async => KeycastSession(
          bunkerUrl: 'https://bunker.example.com',
          accessToken: accessToken,
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          userPubkey: owner,
        ),
      );
    }

    test('shares the cold-start Keycast lookup for an imported key', () async {
      final privateKey = generatePrivateKey();
      final owner = SecureKeyContainer.fromPrivateKeyHex(privateKey);
      SharedPreferences.setMockInitialValues({
        kKnownAccountsKey: '[]',
        kAuthenticationSourceKey: AuthenticationSource.importedKeys.code,
        kLastUsedNpubKey: owner.npub,
        'tos_accepted': true,
      });
      channelMocks.secureStorage['nostr_primary_key'] =
          'privateKeyHex:$privateKey|publicKeyHex:${owner.publicKeyHex}'
          '|npub:${owner.npub}';
      final client = KeycastOAuth(
        config: const OAuthConfig(
          serverUrl: 'https://bunker.example.com',
          clientId: 'test',
          redirectUri: 'divine://callback',
        ),
        storage: SecureKeycastStorage(const FlutterSecureStorage()),
        httpClient: MockClient(
          (_) async => throw StateError('Unexpected HTTP'),
        ),
      );
      addTearDown(client.close);
      final authService = buildTestAuthService(
        cleanupService: cleanupService,
        oauthClient: client,
      );
      addTearDown(authService.dispose);
      await ignoringDiscoveryErrors(authService.initialize);
      expect(
        authService.authenticationSource,
        AuthenticationSource.importedKeys,
      );
      expect(authService.currentPublicKeyHex, owner.publicKeyHex);

      final tokens = await Future.wait([
        authService.activeAccountKeycastToken(),
        authService.activeAccountKeycastToken(forAccount: owner.publicKeyHex),
      ]);

      expect(tokens, [null, null]);
      expect(
        channelMocks.secureStorageReads.where(
          (key) => key == 'keycast_session' || key == 'keycast_refresh_token',
        ),
        ['keycast_session'],
      );

      await KeycastSession(
        bunkerUrl: 'https://bunker.example.com',
        userPubkey: owner.publicKeyHex,
        accessToken: accessToken,
      ).save();
      expect(await authService.activeAccountKeycastToken(), accessToken);
    });

    test(
      'returns the token for the signed-in account it was asked for',
      () async {
        final (authService, pubkeyHex) = await signedInAuthService();
        stubSessionFor(pubkeyHex);

        expect(
          await authService.activeAccountKeycastToken(forAccount: pubkeyHex),
          accessToken,
        );
      },
    );

    // Work started for one account can still be running after another signs
    // in. Handing it the new account's token would answer, or act, for the
    // wrong account.
    test(
      'returns nothing when asked for an account that is not signed in',
      () async {
        final (authService, pubkeyHex) = await signedInAuthService();
        stubSessionFor(pubkeyHex);

        expect(
          await authService.activeAccountKeycastToken(
            forAccount: otherAccountPubkey,
          ),
          isNull,
        );
        verifyNever(oauthClient.getStoredSession);
      },
    );

    test(
      'returns nothing when the active account changes during token lookup',
      () async {
        final (authService, pubkeyHex) = await signedInAuthService();
        final pendingSession = Completer<KeycastSession?>();
        when(
          oauthClient.getStoredSession,
        ).thenAnswer((_) => pendingSession.future);

        final tokenFuture = authService.activeAccountKeycastToken(
          forAccount: pubkeyHex,
        );
        await ignoringDiscoveryErrors(
          () => authService.importFromNsec(
            Nip19.encodePrivateKey(generatePrivateKey()),
          ),
        );
        expect(authService.currentPublicKeyHex, isNot(pubkeyHex));
        pendingSession.complete(
          KeycastSession(
            bunkerUrl: 'https://bunker.example.com',
            accessToken: accessToken,
            expiresAt: DateTime.now().add(const Duration(hours: 1)),
            userPubkey: pubkeyHex,
          ),
        );

        expect(await tokenFuture, isNull);
      },
    );

    group('refresh of an expired session', () {
      void stubExpiredSessionFor(String owner) {
        when(oauthClient.getStoredSession).thenAnswer(
          (_) async => KeycastSession(
            bunkerUrl: 'https://bunker.example.com',
            accessToken: 'expired-access-token',
            expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
            userPubkey: owner,
          ),
        );
      }

      void stubRefreshMintingFor(String owner) {
        when(
          () => oauthClient.refreshSession(
            userPubkey: any(named: 'userPubkey'),
          ),
        ).thenAnswer(
          (_) async => KeycastSession(
            bunkerUrl: 'https://bunker.example.com',
            accessToken: accessToken,
            expiresAt: DateTime.now().add(const Duration(hours: 1)),
            userPubkey: owner,
          ),
        );
      }

      test('refreshes a session stored for the signed-in account', () async {
        final (authService, pubkeyHex) = await signedInAuthService();
        stubExpiredSessionFor(pubkeyHex);
        stubRefreshMintingFor(pubkeyHex);

        expect(
          await authService.activeAccountKeycastToken(forAccount: pubkeyHex),
          accessToken,
        );
        verify(
          () => oauthClient.refreshSession(userPubkey: pubkeyHex),
        ).called(1);
      });

      // A refresh stamps the expected owner onto the session it mints, so
      // the owner check after it cannot catch another account's token.
      test(
        'does not refresh a session another account left in storage',
        () async {
          final (authService, pubkeyHex) = await signedInAuthService();
          stubExpiredSessionFor(otherAccountPubkey);
          stubRefreshMintingFor(pubkeyHex);

          expect(
            await authService.activeAccountKeycastToken(forAccount: pubkeyHex),
            isNull,
          );
          verifyNever(
            () => oauthClient.refreshSession(
              userPubkey: any(named: 'userPubkey'),
            ),
          );
        },
      );
    });

    test(
      'binds the live signer to the verified account on unbound OAuth sign-in',
      () async {
        final verifiedPubkey = freshPubkeyHex();
        final nextRefusal = KeycastPolicyRefusals.stream.first;

        await http.runWithClient(
          () async {
            final authService = buildTestAuthService(
              cleanupService: cleanupService,
              oauthClient: oauthClient,
            );
            addTearDown(authService.dispose);

            await ignoringDiscoveryErrors(
              () => authService.signInWithDivineOAuth(
                KeycastSession(
                  bunkerUrl: 'https://bunker.example.com',
                  accessToken: accessToken,
                  expiresAt: DateTime.now().add(const Duration(hours: 1)),
                ),
              ),
            );
            expect(authService.currentPublicKeyHex, verifiedPubkey);

            await expectLater(
              authService.currentIdentity!.signEvent(
                Event(verifiedPubkey, 1059, const [], 'ciphertext'),
              ),
              throwsA(isA<EmailNotConfirmedException>()),
            );
          },
          () => MockClient((request) async {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['method'] == 'get_public_key') {
              return http.Response(jsonEncode({'result': verifiedPubkey}), 200);
            }
            return http.Response(
              jsonEncode({
                'error': 'confirm your email',
                'code': 'EMAIL_NOT_CONFIRMED',
              }),
              403,
            );
          }),
        );

        final refusal = await nextRefusal;
        expect(refusal.kind, KeycastPolicyRefusalKind.emailNotConfirmed);
        expect(refusal.owner, verifiedPubkey);
      },
    );

    test(
      'fails an OAuth sign-in the server refuses and leaves a login kept in '
      'storage alone',
      () async {
        final keptOwner = freshPubkeyHex();
        final keptLogin = {
          'keycast_session': jsonEncode(
            KeycastSession(
              bunkerUrl: 'https://bunker.example.com',
              accessToken: 'kept-access',
              expiresAt: DateTime.now().add(const Duration(hours: 1)),
              userPubkey: keptOwner,
              refreshToken: 'kept-refresh',
              authorizationHandle: 'kept-handle',
            ).toJson(),
          ),
          'keycast_refresh_token': 'kept-refresh',
          'keycast_auth_handle': 'kept-handle',
        };
        channelMocks.secureStorage.addAll(keptLogin);
        final server = MockClient(
          (request) async => switch (request.url.path) {
            '/api/oauth/token' => http.Response(
              jsonEncode({
                'bunker_url': 'https://bunker.example.com',
                'access_token': 'kept-access-2',
                'refresh_token': 'kept-refresh-2',
                'authorization_handle': 'kept-handle-2',
              }),
              200,
            ),
            _ when request.headers['Authorization'] == 'Bearer $accessToken' =>
              http.Response(jsonEncode({'error': 'unauthorized'}), 401),
            _ => http.Response(jsonEncode({'result': keptOwner}), 200),
          },
        );
        final client = KeycastOAuth(
          config: const OAuthConfig(
            serverUrl: 'https://bunker.example.com',
            clientId: 'test',
            redirectUri: 'divine://callback',
          ),
          storage: SecureKeycastStorage(const FlutterSecureStorage()),
          httpClient: server,
        );

        final authService = await http.runWithClient(() async {
          final authService = buildTestAuthService(
            cleanupService: cleanupService,
            oauthClient: client,
          );
          addTearDown(authService.dispose);
          await ignoringDiscoveryErrors(
            () => authService.signInWithDivineOAuth(
              KeycastSession(
                bunkerUrl: 'https://bunker.example.com',
                accessToken: accessToken,
                expiresAt: DateTime.now().add(const Duration(hours: 1)),
                refreshToken: 'new-refresh',
              ),
            ),
          );
          return authService;
        }, () => server);

        expect(authService.authState, AuthState.unauthenticated);
        expect(channelMocks.secureStorage, keptLogin);
      },
    );
  });
}
