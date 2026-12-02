// ABOUTME: Tests that signing out while the first client is still dialling
// ABOUTME: relays (its key cache not yet filled) still ends the session.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/nostr_signature_verification_policy.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/relay_statistics_service.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAppDbClient extends Mock implements AppDbClient {}

class _MockRelayStatisticsService extends Mock
    implements RelayStatisticsService {}

class _MockSecureKeyContainer extends Mock implements SecureKeyContainer {}

void main() {
  group('NostrService sign-out before the first key refresh', () {
    final pubkeyA = 'a' * 64;

    late _MockAuthService auth;
    late StreamController<AuthState> authStream;
    late Completer<void> dialling;
    late List<_MockNostrClient> clients;
    late bool keyCachedAtCreation;

    setUpAll(() => registerFallbackValue(<String>[]));

    NostrIdentity identity(String pubkey) {
      final keys = _MockSecureKeyContainer();
      when(() => keys.publicKeyHex).thenReturn(pubkey);
      when(() => keys.isDisposed).thenReturn(false);
      return LocalNostrIdentity(keyContainer: keys);
    }

    // Models NostrClient: the key cache is '' until initialize() runs its
    // first stage, which refreshes it from the signer.
    NostrClient factory({
      NostrSigner? signer,
      RelayStatisticsService? statisticsService,
      EnvironmentConfig? environmentConfig,
      AppDbClient? dbClient,
    }) {
      final client = _MockNostrClient();
      final signerKey = signer is NostrIdentity ? signer.pubkey : '';
      var cached = keyCachedAtCreation ? signerKey : '';
      when(() => client.publicKey).thenAnswer((_) => cached);
      when(() => client.hasKeys).thenAnswer((_) => cached.isNotEmpty);
      when(client.ensureUserRemovedRelaysLoaded).thenAnswer((_) async {});
      when(() => client.addRelays(any())).thenAnswer((_) async {
        if (signerKey.isNotEmpty) await dialling.future;
        return 0;
      });
      when(client.initialize).thenAnswer((_) async {
        cached = signerKey;
      });
      when(client.dispose).thenAnswer((_) async {});
      clients.add(client);
      return client;
    }

    setUp(() {
      auth = _MockAuthService();
      authStream = StreamController<AuthState>.broadcast();
      dialling = Completer<void>();
      clients = [];
      keyCachedAtCreation = false;

      final identityA = identity(pubkeyA);
      when(() => auth.currentIdentity).thenReturn(identityA);
      when(() => auth.currentPublicKeyHex).thenReturn(pubkeyA);
      when(() => auth.currentNpub).thenReturn(null);
      when(
        () => auth.userRelays,
      ).thenReturn(const [DiscoveredRelay(url: 'wss://relay.example')]);
      when(() => auth.authStateStream).thenAnswer((_) => authStream.stream);
    });

    tearDown(() async {
      if (!dialling.isCompleted) dialling.complete();
      await authStream.close();
    });

    ProviderContainer createContainer() {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          relayStatisticsServiceProvider.overrideWithValue(
            _MockRelayStatisticsService(),
          ),
          currentEnvironmentProvider.overrideWithValue(
            EnvironmentConfig.production,
          ),
          appDbClientProvider.overrideWithValue(_MockAppDbClient()),
          nostrClientFactoryProvider.overrideWithValue(factory),
          nostrSignatureVerificationPolicyProvider.overrideWithValue(
            NostrSignatureVerificationPolicy.nonDivineRelays,
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<ProviderContainer> signInThenSignOutWhileDialling() async {
      final container = createContainer();
      final signedInClient = container.read(nostrServiceProvider);
      expect(container.read(nostrSessionProvider).pubkey, equals(pubkeyA));
      await pumpEventQueue();

      when(() => auth.currentIdentity).thenReturn(null);
      when(() => auth.currentPublicKeyHex).thenReturn(null);
      authStream.add(AuthState.unauthenticated);
      await pumpEventQueue();

      dialling.complete();
      await pumpEventQueue();
      expect(clients.first, same(signedInClient));
      return container;
    }

    test(
      'ends the session when the key was already cached (control)',
      () async {
        keyCachedAtCreation = true;

        final container = await signInThenSignOutWhileDialling();

        expect(
          container.read(nostrSessionProvider).phase,
          NostrSessionPhase.signedOut,
        );
        expect(container.read(nostrServiceProvider).publicKey, isEmpty);
      },
    );

    test('ends the session when the key cache was still empty', () async {
      final container = await signInThenSignOutWhileDialling();

      expect(
        container.read(nostrSessionProvider).phase,
        NostrSessionPhase.signedOut,
      );
      expect(container.read(nostrServiceProvider).publicKey, isEmpty);
    });

    test(
      'withdraws the owner while a queued login is still dialling',
      () async {
        when(() => auth.currentIdentity).thenReturn(null);
        when(() => auth.currentPublicKeyHex).thenReturn(null);
        final container = createContainer()..read(nostrServiceProvider);
        await pumpEventQueue();

        final identityA = identity(pubkeyA);
        when(() => auth.currentIdentity).thenReturn(identityA);
        when(() => auth.currentPublicKeyHex).thenReturn(pubkeyA);
        authStream.add(AuthState.authenticated);
        await pumpEventQueue();
        expect(
          container.read(nostrSessionProvider).signedInPubkey,
          equals(pubkeyA),
        );

        when(() => auth.currentIdentity).thenReturn(null);
        when(() => auth.currentPublicKeyHex).thenReturn(null);
        authStream.add(AuthState.unauthenticated);
        await pumpEventQueue();

        // The login handler is still awaiting relays, so the queued sign-out
        // has not run yet; the session must not name the departing owner.
        expect(dialling.isCompleted, isFalse);
        expect(container.read(nostrSessionProvider).signedInPubkey, isNull);

        dialling.complete();
        await pumpEventQueue();
        expect(
          container.read(nostrSessionProvider).phase,
          NostrSessionPhase.signedOut,
        );
      },
    );

    test(
      'does not revive the retired login when the same account signs back in',
      () async {
        when(() => auth.currentIdentity).thenReturn(null);
        when(() => auth.currentPublicKeyHex).thenReturn(null);
        final container = createContainer()..read(nostrServiceProvider);
        await pumpEventQueue();

        final firstIdentity = identity(pubkeyA);
        when(() => auth.currentIdentity).thenReturn(firstIdentity);
        when(() => auth.currentPublicKeyHex).thenReturn(pubkeyA);
        authStream.add(AuthState.authenticated);
        await pumpEventQueue();
        final retiredLogin = container.read(nostrServiceProvider);

        when(() => auth.currentIdentity).thenReturn(null);
        when(() => auth.currentPublicKeyHex).thenReturn(null);
        authStream.add(AuthState.unauthenticated);
        await pumpEventQueue();

        // Sign-out disposed the first identity's keys; this one is fresh.
        final freshIdentity = identity(pubkeyA);
        when(() => auth.currentIdentity).thenReturn(freshIdentity);
        when(() => auth.currentPublicKeyHex).thenReturn(pubkeyA);
        authStream.add(AuthState.authenticated);
        await pumpEventQueue();

        dialling.complete();
        await pumpEventQueue();

        final session = container.read(nostrSessionProvider);
        expect(session.isReadyForActiveClient, isTrue);
        expect(session.client, same(container.read(nostrServiceProvider)));
        expect(session.client, isNot(same(retiredLogin)));
      },
    );
  });
}
