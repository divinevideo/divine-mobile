import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/screens/settings/search/settings_search_availability.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/services/auth_service.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  group('Settings search availability', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final signedIn in [false, true]) {
      for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
        test(
          'mirrors platform, authentication, and hidden-feature gates ($signedIn, $platform)',
          () {
            debugDefaultTargetPlatformOverride = platform;
            final auth = _MockAuthService();
            when(() => auth.authenticationSource)
                .thenReturn(AuthenticationSource.divineOAuth);
            final container = ProviderContainer(
              overrides: [
                authServiceProvider.overrideWithValue(auth),
                currentAuthStateProvider.overrideWithValue(
                  signedIn
                      ? AuthState.authenticated
                      : AuthState.unauthenticated,
                ),
                crosspostingAvailabilityProvider.overrideWithValue(
                  CrosspostingAvailability.unavailable,
                ),
                settingsSearchRequirementProvider(
                  SettingsSearchRequirement.directMessages,
                ).overrideWithValue(false),
                isDeveloperModeEnabledProvider.overrideWithValue(false),
                for (final flag in [
                  FeatureFlag.blueskyPublishing,
                  FeatureFlag.advancedRelaySettings,
                  FeatureFlag.newPostNotifications,
                ])
                  isFeatureEnabledProvider(flag).overrideWithValue(false),
              ],
            );
            addTearDown(container.dispose);
            final available = container.read(
              settingsSearchAvailabilityProvider,
            );
            expect(
              available.contains(SettingsSearchRequirement.authenticated),
              signedIn,
            );
            expect(
              available.contains(SettingsSearchRequirement.credentials),
              signedIn,
            );
            expect(
              available.contains(SettingsSearchRequirement.mobile),
              platform == TargetPlatform.android,
            );
            for (final hidden in [
              SettingsSearchRequirement.crossposting,
              SettingsSearchRequirement.bluesky,
              SettingsSearchRequirement.developer,
              SettingsSearchRequirement.advancedRelays,
              SettingsSearchRequirement.directMessages,
              SettingsSearchRequirement.newPosts,
            ]) {
              expect(available, isNot(contains(hidden)));
            }
            container.updateOverrides([
              authServiceProvider.overrideWithValue(auth),
              currentAuthStateProvider.overrideWithValue(
                signedIn ? AuthState.authenticated : AuthState.unauthenticated,
              ),
              crosspostingAvailabilityProvider.overrideWithValue(
                CrosspostingAvailability.unavailable,
              ),
              settingsSearchRequirementProvider(
                SettingsSearchRequirement.directMessages,
              ).overrideWithValue(false),
              isDeveloperModeEnabledProvider.overrideWithValue(true),
              isFeatureEnabledProvider(FeatureFlag.blueskyPublishing)
                  .overrideWithValue(true),
              isFeatureEnabledProvider(FeatureFlag.advancedRelaySettings)
                  .overrideWithValue(true),
              isFeatureEnabledProvider(FeatureFlag.newPostNotifications)
                  .overrideWithValue(true),
            ]);
            final refreshed = container.read(
              settingsSearchAvailabilityProvider,
            );
            expect(
              refreshed,
              containsAll([
                SettingsSearchRequirement.developer,
                SettingsSearchRequirement.bluesky,
                SettingsSearchRequirement.advancedRelays,
                SettingsSearchRequirement.newPosts,
              ]),
            );
          },
        );
      }
    }
  });
}
