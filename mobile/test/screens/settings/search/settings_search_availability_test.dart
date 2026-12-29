import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/post_live_activity_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/screens/settings/search/settings_search_availability.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockActivityRepository extends Mock
    implements PostLiveActivityRepository {}

class _FixedNostrSession extends NostrSession {
  _FixedNostrSession(this._readiness);

  final NostrSessionReadiness _readiness;

  @override
  NostrSessionReadiness build() => _readiness;
}

bool _requirementHolds(
  SettingsSearchRequirement requirement,
  List<Override> overrides,
) {
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  return container.read(settingsSearchRequirementProvider(requirement));
}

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
                settingsSearchRequirementProvider(
                  SettingsSearchRequirement.typingIndicators,
                ).overrideWithValue(false),
                isDeveloperModeEnabledProvider.overrideWithValue(false),
                isProtectedMinorProvider.overrideWithValue(false),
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
              SettingsSearchRequirement.typingIndicators,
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
              settingsSearchRequirementProvider(
                SettingsSearchRequirement.typingIndicators,
              ).overrideWithValue(false),
              isDeveloperModeEnabledProvider.overrideWithValue(true),
              isProtectedMinorProvider.overrideWithValue(false),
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
    group('post Live Activity', () {
      for (final (supported, enabled, source, visible) in [
        (false, true, AuthenticationSource.importedKeys, false),
        (true, false, AuthenticationSource.importedKeys, false),
        (true, true, AuthenticationSource.amber, false),
        (true, true, AuthenticationSource.importedKeys, true),
      ]) {
        test('supported=$supported enabled=$enabled signer=$source', () {
          final auth = _MockAuthService();
          when(() => auth.authenticationSource).thenReturn(source);
          const item = SettingsSearchItem.notificationSettingsLiveActivity;
          expect(
            _requirementHolds(item.requirement, [
              postLiveActivityRepositoryProvider.overrideWithValue(
                supported ? _MockActivityRepository() : null,
              ),
              isFeatureEnabledProvider(FeatureFlag.postLiveActivity)
                  .overrideWithValue(enabled),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              authServiceProvider.overrideWithValue(auth),
            ]),
            visible,
          );
        });
      }
    });

    group('credentials', () {
      for (final (source, offered) in [
        (AuthenticationSource.divineOAuth, true),
        (AuthenticationSource.importedKeys, false),
        (AuthenticationSource.bunker, false),
      ]) {
        test('is ${offered ? '' : 'not '}offered to a signed-in $source '
            'account', () {
          final auth = _MockAuthService();
          when(() => auth.authenticationSource).thenReturn(source);

          expect(
            _requirementHolds(SettingsSearchRequirement.credentials, [
              authServiceProvider.overrideWithValue(auth),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
            ]),
            offered,
          );
        });
      }
    });

    group('crossposting', () {
      for (final (availability, offered) in [
        (CrosspostingAvailability.native, true),
        (CrosspostingAvailability.webOnly, true),
        (CrosspostingAvailability.unavailable, false),
      ]) {
        test('is ${offered ? '' : 'not '}offered when $availability', () {
          expect(
            _requirementHolds(SettingsSearchRequirement.crossposting, [
              crosspostingAvailabilityProvider.overrideWithValue(availability),
            ]),
            offered,
          );
        });
      }
    });

    group('direct messages', () {
      final pubkey = testPubkeyFromSeed(1);
      for (final (readiness, offered) in [
        (const NostrSessionReadiness.signedOut(), false),
        (NostrSessionReadiness.identityKnown(pubkey: pubkey), true),
        (NostrSessionReadiness.tearingDown(pubkey: pubkey), false),
      ]) {
        test('is ${offered ? '' : 'not '}offered while ${readiness.phase}', () {
          expect(
            _requirementHolds(SettingsSearchRequirement.directMessages, [
              nostrSessionProvider.overrideWith(
                () => _FixedNostrSession(readiness),
              ),
            ]),
            offered,
          );
        });
      }
    });

    for (final isProtectedMinor in [false, true]) {
      test(
        'the delivery choice is ${isProtectedMinor ? 'not ' : ''}offered '
        'to ${isProtectedMinor ? 'a protected minor' : 'other accounts'}',
        () {
          expect(
            _requirementHolds(
              SettingsSearchItem.notificationSettingsDelivery.requirement,
              [
                isProtectedMinorProvider.overrideWithValue(isProtectedMinor),
              ],
            ),
            !isProtectedMinor,
          );
        },
      );
    }

    group('typing indicators', () {
      final account = testPubkeyFromSeed(1);

      bool offeredFor({
        required String? signedInAccount,
        bool restricted = false,
        AuthenticationSource source = AuthenticationSource.importedKeys,
      }) {
        final auth = _MockAuthService();
        when(() => auth.authenticationSource).thenReturn(source);
        return _requirementHolds(SettingsSearchRequirement.typingIndicators, [
          authServiceProvider.overrideWithValue(auth),
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAccountIdProvider.overrideWithValue(signedInAccount),
          isDmRestrictedProvider.overrideWithValue(restricted),
        ]);
      }

      for (final (signedInAccount, restricted, offered) in [
        (account, false, true),
        (null, false, false),
        ('', false, false),
        (account, true, false),
      ]) {
        test(
          'is ${offered ? '' : 'not '}offered for account '
          '${signedInAccount == null
              ? 'none'
              : signedInAccount.isEmpty
              ? 'empty'
              : 'signed in'}'
          '${restricted ? ' that is DM-restricted' : ''}',
          () {
            expect(
              offeredFor(
                signedInAccount: signedInAccount,
                restricted: restricted,
              ),
              offered,
            );
          },
        );
      }

      for (final (source, offered) in [
        (AuthenticationSource.importedKeys, true),
        (AuthenticationSource.automatic, true),
        (AuthenticationSource.divineOAuth, true),
        (AuthenticationSource.amber, false),
        (AuthenticationSource.bunker, false),
        (AuthenticationSource.nip07, false),
      ]) {
        test('is ${offered ? '' : 'not '}offered for an account signed in '
            'with ${source.name}', () {
          expect(offeredFor(signedInAccount: account, source: source), offered);
        });
      }
    });
  });
}
