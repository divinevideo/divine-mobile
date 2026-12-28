// ABOUTME: Tests for FeatureFlagService managing feature flag state and persistence
// ABOUTME: Validates initialization, flag management, persistence, and state notifications

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/services/build_configuration.dart';
import 'package:openvine/features/feature_flags/services/feature_flag_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  group('B2 canary device preference', () {
    test('persists internal opt in and opt out while keeping non-developer devices off', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      FeatureFlagService create({bool internal = true}) => FeatureFlagService(
        prefs,
        const BuildConfiguration(),
        canOverrideInternalFlags: () => internal,
      );
      final first = create();
      addTearDown(first.dispose);
      await first.initialize();
      expect(first.isEnabled(FeatureFlag.b2PlaybackCanary), isFalse);
      await first.setFlag(FeatureFlag.b2PlaybackCanary, true);
      final restarted = create();
      addTearDown(restarted.dispose);
      await restarted.initialize();
      expect(restarted.isEnabled(FeatureFlag.b2PlaybackCanary), isTrue);
      final publicDevice = create(internal: false);
      addTearDown(publicDevice.dispose);
      await publicDevice.initialize();
      expect(publicDevice.isEnabled(FeatureFlag.b2PlaybackCanary), isFalse);
      await restarted.setFlag(FeatureFlag.b2PlaybackCanary, false);
      final disabled = create();
      addTearDown(disabled.dispose);
      await disabled.initialize();
      expect(disabled.isEnabled(FeatureFlag.b2PlaybackCanary), isFalse);
    });
  });

  group('FeatureFlagService', () {
    late _MockSharedPreferences mockPrefs;
    late FeatureFlagService service;

    setUp(() {
      mockPrefs = _MockSharedPreferences();

      // Set up default stubs for all flags
      for (final flag in FeatureFlag.values) {
        when(() => mockPrefs.getBool('ff_${flag.name}')).thenReturn(null);
        when(
          () => mockPrefs.setBool('ff_${flag.name}', any()),
        ).thenAnswer((_) async => true);
        when(
          () => mockPrefs.remove('ff_${flag.name}'),
        ).thenAnswer((_) async => true);
        when(() => mockPrefs.containsKey('ff_${flag.name}')).thenReturn(false);
      }

      service = FeatureFlagService(mockPrefs, const BuildConfiguration());
    });

    group('initialization', () {
      test('reports stored values loaded only once initialized', () async {
        expect(service.isLoaded, isFalse);

        await service.initialize();

        expect(service.isLoaded, isTrue);
      });

      test('should load saved flags from preferences', () async {
        when(() => mockPrefs.getBool('ff_accountSwitching')).thenReturn(true);

        await service.initialize();

        expect(service.isEnabled(FeatureFlag.accountSwitching), isTrue);
        expect(service.isEnabled(FeatureFlag.integratedApps), isFalse);
      });

      test('should use build defaults when no saved preference', () async {
        when(() => mockPrefs.getBool(any())).thenReturn(null);

        await service.initialize();

        expect(
          service.isEnabled(FeatureFlag.debugTools),
          equals(const BuildConfiguration().getDefault(FeatureFlag.debugTools)),
        );
      });

      test('should prefer user settings over build defaults', () async {
        // Build default is true, user set to false
        when(() => mockPrefs.getBool('ff_blueskyPublishing')).thenReturn(false);

        await service.initialize();

        expect(service.isEnabled(FeatureFlag.blueskyPublishing), isFalse);
      });

      test(
        'ignores persisted internal flag overrides when internal access is off',
        () async {
          when(
            () => mockPrefs.getBool('ff_communityContentWarnings'),
          ).thenReturn(true);
          when(
            () => mockPrefs.containsKey('ff_communityContentWarnings'),
          ).thenReturn(true);

          await service.initialize();

          expect(
            service.isEnabled(FeatureFlag.communityContentWarnings),
            isFalse,
          );
          expect(
            service.hasUserOverride(FeatureFlag.communityContentWarnings),
            isFalse,
          );
          // Ignored, not deleted — the choice is honoured again if the flag is
          // promoted back to a user audience or internal access is restored.
          verifyNever(() => mockPrefs.remove('ff_communityContentWarnings'));
        },
      );

      test(
        'preserves internal flag overrides when internal access is on',
        () async {
          service = FeatureFlagService(
            mockPrefs,
            const BuildConfiguration(),
            canOverrideInternalFlags: () => true,
          );
          when(
            () => mockPrefs.getBool('ff_communityContentWarnings'),
          ).thenReturn(true);
          when(
            () => mockPrefs.containsKey('ff_communityContentWarnings'),
          ).thenReturn(true);

          await service.initialize();

          expect(
            service.isEnabled(FeatureFlag.communityContentWarnings),
            isTrue,
          );
          expect(
            service.hasUserOverride(FeatureFlag.communityContentWarnings),
            isTrue,
          );
          verifyNever(() => mockPrefs.remove('ff_communityContentWarnings'));
        },
      );

      test(
        'keeps user-facing flag overrides when internal access is off',
        () async {
          when(
            () => mockPrefs.getBool('ff_blueskyPublishing'),
          ).thenReturn(false);
          when(
            () => mockPrefs.containsKey('ff_blueskyPublishing'),
          ).thenReturn(true);

          await service.initialize();

          expect(service.isEnabled(FeatureFlag.blueskyPublishing), isFalse);
          expect(
            service.hasUserOverride(FeatureFlag.blueskyPublishing),
            isTrue,
          );
          verifyNever(() => mockPrefs.remove('ff_blueskyPublishing'));
        },
      );
    });

    group('flag management', () {
      test('should save flag changes to preferences', () async {
        await service.setFlag(FeatureFlag.blueskyPublishing, true);

        verify(() => mockPrefs.setBool('ff_blueskyPublishing', true)).called(1);
      });

      test(
        'should not persist internal flags when internal access is off',
        () async {
          await service.setFlag(FeatureFlag.communityContentWarnings, true);

          verifyNever(
            () => mockPrefs.setBool('ff_communityContentWarnings', true),
          );
          verifyNever(() => mockPrefs.remove('ff_communityContentWarnings'));
          expect(
            service.isEnabled(FeatureFlag.communityContentWarnings),
            isFalse,
          );
        },
      );

      test(
        'should persist internal flags when internal access is on',
        () async {
          service = FeatureFlagService(
            mockPrefs,
            const BuildConfiguration(),
            canOverrideInternalFlags: () => true,
          );

          await service.setFlag(FeatureFlag.communityContentWarnings, true);

          verify(
            () => mockPrefs.setBool('ff_communityContentWarnings', true),
          ).called(1);
          expect(
            service.isEnabled(FeatureFlag.communityContentWarnings),
            isTrue,
          );
        },
      );

      test('should reset flag to build default', () async {
        when(
          () => mockPrefs.remove('ff_blueskyPublishing'),
        ).thenAnswer((_) async => true);

        await service.setFlag(FeatureFlag.blueskyPublishing, false);
        await service.resetFlag(FeatureFlag.blueskyPublishing);

        verify(() => mockPrefs.remove('ff_blueskyPublishing')).called(1);
        expect(
          service.isEnabled(FeatureFlag.blueskyPublishing),
          equals(
            const BuildConfiguration().getDefault(
              FeatureFlag.blueskyPublishing,
            ),
          ),
        );
      });

      test('should reset all flags', () async {
        when(() => mockPrefs.remove(any())).thenAnswer((_) async => true);

        await service.setFlag(FeatureFlag.blueskyPublishing, true);
        await service.setFlag(FeatureFlag.accountSwitching, true);

        await service.resetAllFlags();

        for (final flag in FeatureFlag.values) {
          if (flag.isInternal || !service.isAvailable(flag)) {
            verifyNever(() => mockPrefs.remove('ff_${flag.name}'));
          } else {
            verify(() => mockPrefs.remove('ff_${flag.name}')).called(1);
          }
        }
      });

      test(
        'preserves internal flag overrides when resetting all without access',
        () async {
          when(
            () => mockPrefs.getBool('ff_communityContentWarnings'),
          ).thenReturn(true);
          when(
            () => mockPrefs.containsKey('ff_communityContentWarnings'),
          ).thenReturn(true);

          await service.initialize();
          await service.resetAllFlags();

          verifyNever(() => mockPrefs.remove('ff_communityContentWarnings'));
          expect(
            service.isEnabled(FeatureFlag.communityContentWarnings),
            isFalse,
          );
          expect(
            service.hasUserOverride(FeatureFlag.communityContentWarnings),
            isFalse,
          );
        },
      );
    });

    group('state queries', () {
      test('exposes user and internal flag metadata', () {
        final bluesky = service.getFlagMetadata(
          FeatureFlag.blueskyPublishing,
        );
        final contentWarnings = service.getFlagMetadata(
          FeatureFlag.communityContentWarnings,
        );

        expect(bluesky.flag.displayName, equals('Bluesky Publishing'));
        expect(
          contentWarnings.flag.displayName,
          equals('Community Content Warnings'),
        );
        expect(bluesky.isEnabled, isTrue);
        expect(contentWarnings.isEnabled, isFalse);
      });

      test('should identify user overrides', () async {
        when(
          () => mockPrefs.containsKey('ff_blueskyPublishing'),
        ).thenReturn(true);

        expect(service.hasUserOverride(FeatureFlag.blueskyPublishing), isTrue);
        expect(service.hasUserOverride(FeatureFlag.accountSwitching), isFalse);
      });

      test('should provide flag metadata', () {
        final metadata = service.getFlagMetadata(FeatureFlag.blueskyPublishing);

        expect(metadata.flag, equals(FeatureFlag.blueskyPublishing));
        expect(metadata.isEnabled, isTrue);
        expect(metadata.hasUserOverride, isFalse);
        expect(metadata.buildDefault, isTrue);
      });
    });

    group('state management', () {
      test('should return current state', () {
        final state = service.currentState;
        expect(state, isNotNull);

        // Should have values for all flags
        for (final flag in FeatureFlag.values) {
          expect(state.allFlags.containsKey(flag), isTrue);
        }
      });

      test('should update state when flags change', () async {
        final initialState = service.currentState;

        await service.setFlag(FeatureFlag.blueskyPublishing, false);

        final newState = service.currentState;
        expect(newState, isNot(equals(initialState)));
        expect(newState.isEnabled(FeatureFlag.blueskyPublishing), isFalse);
      });
    });

    // featureFlagStateProvider publishes these notifications to its state, so
    // a mutation that updates state without notifying leaves every consumer of
    // isFeatureEnabledProvider showing the previous value.
    group('change notification', () {
      late int notifications;

      setUp(() {
        notifications = 0;
        service.addListener(() => notifications++);
      });

      test('notifies listeners when a flag is set', () async {
        await service.setFlag(FeatureFlag.blueskyPublishing, false);

        expect(notifications, equals(1));
      });

      test('notifies listeners when a flag is reset', () async {
        await service.setFlag(FeatureFlag.blueskyPublishing, false);
        notifications = 0;
        await service.resetFlag(FeatureFlag.blueskyPublishing);

        expect(notifications, equals(1));
      });

      test('notifies listeners when all flags are reset', () async {
        await service.resetAllFlags();

        expect(notifications, equals(1));
      });

      test('notifies listeners when persisted overrides are loaded', () async {
        await service.initialize();

        expect(notifications, equals(1));
      });

      // The refusal path mutates state too: it resolves the flag back to its
      // build default, so it owes consumers the same notification.
      test(
        'notifies listeners when an internal flag write is refused',
        () async {
          await service.setFlag(FeatureFlag.communityContentWarnings, true);

          expect(notifications, equals(1));
        },
      );
    });
  });
}
