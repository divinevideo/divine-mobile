// ABOUTME: Tests when the account's private videos repository is rebuilt.
// ABOUTME: A signer change must not replace it in the middle of a switch.

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/services/nip98_auth_service.dart';

import '../helpers/test_pubkeys.dart';

class _MockApiClient extends Mock implements FunnelcakeApiClient {}

class _MockMediaService extends Mock implements BlossomUploadService {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

class _Session extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: testPubkeyFromSeed(1));

  void switchTo(String pubkey) =>
      state = NostrSessionReadiness.identityKnown(pubkey: pubkey);
}

class _Capability extends CurrentAuthRpcCapability {
  @override
  AuthRpcCapability build() => AuthRpcCapability.unavailable;

  void set(AuthRpcCapability value) => state = value;
}

void main() {
  group('privateVideosRepositoryProvider', () {
    test('survives a signer change, but not an account switch', () {
      final session = _Session();
      final signer = _Capability();
      final container = ProviderContainer(
        overrides: [
          isFeatureEnabledProvider(
            FeatureFlag.privateVideos,
          ).overrideWithValue(true),
          nostrSessionProvider.overrideWith(() => session),
          currentAuthRpcCapabilityProvider.overrideWith(() => signer),
          currentEnvironmentProvider.overrideWithValue(
            EnvironmentConfig.production,
          ),
          funnelcakeApiClientProvider.overrideWithValue(_MockApiClient()),
          blossomUploadServiceProvider.overrideWithValue(_MockMediaService()),
          nip98AuthServiceProvider.overrideWithValue(_MockNip98AuthService()),
        ],
      );
      addTearDown(container.dispose);
      container
        ..listen(privateVideosRepositoryProvider, (_, _) {})
        ..listen(currentAuthRpcCapabilityProvider, (_, _) {});
      final first = container.read(privateVideosRepositoryProvider);
      expect(first, isNotNull);

      signer.set(AuthRpcCapability.rpcReady);
      expect(container.read(privateVideosRepositoryProvider), same(first));

      session.switchTo(testPubkeyFromSeed(2));
      expect(
        container.read(privateVideosRepositoryProvider),
        isNot(same(first)),
      );
    });
  });
}
