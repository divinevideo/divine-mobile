// ABOUTME: Pins when the shared Find people repository is rebuilt.
// ABOUTME: RPC transitions only swap it when remote-signing readiness changes.

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/find_people_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

class _SignedInNostrSession extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      const NostrSessionReadiness.identityKnown(pubkey: _viewer);
}

const _viewer =
    '79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';

void main() {
  group('findPeopleRepositoryProvider', () {
    late _MockAuthService authService;
    late StreamController<AuthRpcCapability> capabilities;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      capabilities = StreamController<AuthRpcCapability>.broadcast();
      authService = _MockAuthService();
      when(
        () => authService.authRpcCapability,
      ).thenReturn(AuthRpcCapability.unavailable);
      when(
        () => authService.authRpcCapabilityStream,
      ).thenAnswer((_) => capabilities.stream);
      when(() => authService.currentPublicKeyHex).thenReturn(_viewer);

      final follows = _MockFollowRepository();
      when(
        () => follows.followingStream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => follows.isFollowing(any())).thenReturn(false);

      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          nostrSessionProvider.overrideWith(_SignedInNostrSession.new),
          followRepositoryProvider.overrideWithValue(follows),
          contentBlocklistRepositoryProvider.overrideWithValue(
            ContentBlocklistRepository(),
          ),
          contentPolicyEngineProvider.overrideWithValue(
            ContentPolicyEngine.defaultRules(),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
          funnelcakeApiClientProvider.overrideWithValue(
            _MockFunnelcakeApiClient(),
          ),
          nip98AuthServiceProvider.overrideWithValue(_MockNip98AuthService()),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await capabilities.close();
    });

    Future<void> emitCapability(AuthRpcCapability capability) async {
      capabilities.add(capability);
      await pumpEventQueue();
    }

    test('keeps the same repository while an RPC upgrade starts', () async {
      final subscription = container.listen(
        findPeopleRepositoryProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final before = subscription.read();

      await emitCapability(AuthRpcCapability.upgrading);

      expect(
        container.read(currentAuthRpcCapabilityProvider),
        equals(AuthRpcCapability.upgrading),
      );
      expect(subscription.read(), same(before));
    });

    test('rebuilds the repository once remote signing is ready', () async {
      final subscription = container.listen(
        findPeopleRepositoryProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await emitCapability(AuthRpcCapability.upgrading);
      final beforeReady = subscription.read();
      await emitCapability(AuthRpcCapability.rpcReady);

      expect(
        container.read(currentAuthRpcCapabilityProvider),
        equals(AuthRpcCapability.rpcReady),
      );
      expect(subscription.read(), isNot(same(beforeReady)));
    });
  });
}
