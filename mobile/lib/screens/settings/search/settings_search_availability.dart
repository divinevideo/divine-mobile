import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/post_live_activity_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/utils/nostr_apps_platform_support.dart';

/// Individual checks keep ordinary Settings pages independent of unrelated
/// services.
final ProviderFamily<bool, SettingsSearchRequirement>
settingsSearchRequirementProvider = Provider.autoDispose
    .family<bool, SettingsSearchRequirement>((
      ref,
      requirement,
    ) {
      return switch (requirement) {
        SettingsSearchRequirement.always => true,
        SettingsSearchRequirement.authenticated =>
          ref.watch(currentAuthStateProvider) == AuthState.authenticated,
        SettingsSearchRequirement.mobile =>
          !kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.iOS ||
                  defaultTargetPlatform == TargetPlatform.android),
        SettingsSearchRequirement.crossposting =>
          ref.watch(crosspostingAvailabilityProvider) !=
              CrosspostingAvailability.unavailable,
        SettingsSearchRequirement.bluesky => ref.watch(
          isFeatureEnabledProvider(FeatureFlag.blueskyPublishing),
        ),
        SettingsSearchRequirement.developer => ref.watch(
          isDeveloperModeEnabledProvider,
        ),
        SettingsSearchRequirement.sandbox => nostrAppsSandboxSupported,
        SettingsSearchRequirement.advancedRelays => ref.watch(
          isFeatureEnabledProvider(FeatureFlag.advancedRelaySettings),
        ),
        SettingsSearchRequirement.credentials =>
          ref.watch(currentAuthStateProvider) == AuthState.authenticated &&
              ref.watch(authServiceProvider).authenticationSource ==
                  AuthenticationSource.divineOAuth,
        // Mirrors whether accountPreferenceSyncProvider can bind, without
        // creating the repository or starting preference synchronization for
        // a search.
        SettingsSearchRequirement.directMessages => ref.watch(
          nostrSessionProvider.select(
            (session) =>
                session.pubkey != null &&
                session.phase != NostrSessionPhase.tearingDown,
          ),
        ),
        SettingsSearchRequirement.newPosts => ref.watch(
          isFeatureEnabledProvider(FeatureFlag.newPostNotifications),
        ),
        SettingsSearchRequirement.postLiveActivity =>
          ref.watch(postLiveActivitySettingsRepositoryProvider) != null,
        SettingsSearchRequirement.deliveryChoice => !ref.watch(
          isProtectedMinorProvider,
        ),
        // The same answer that shows the Messages section of Privacy & safety.
        SettingsSearchRequirement.typingIndicators => ref.watch(
          dmTypingAvailableProvider,
        ),
      };
    });

/// Search watches all visibility conditions only while a query is active.
final Provider<Set<SettingsSearchRequirement>>
settingsSearchAvailabilityProvider =
    Provider.autoDispose<Set<SettingsSearchRequirement>>(
      (ref) => {
        for (final requirement in SettingsSearchRequirement.values)
          if (ref.watch(settingsSearchRequirementProvider(requirement)))
            requirement,
      },
    );
