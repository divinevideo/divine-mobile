// ABOUTME: Tests for FeatureFlag enum defining available feature flags
// ABOUTME: Validates enum properties, uniqueness, and metadata consistency

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/services/build_configuration.dart';

void main() {
  group('FeatureFlag enum', () {
    test('should have display names', () {
      expect(FeatureFlag.debugTools.displayName, equals('Debug Tools'));
    });

    test('should have descriptions', () {
      expect(FeatureFlag.debugTools.description, isNotEmpty);
    });

    test('should have unique names', () {
      final names = FeatureFlag.values.map((f) => f.name).toSet();
      expect(names.length, equals(FeatureFlag.values.length));
    });

    test('should have unique display names', () {
      final displayNames = FeatureFlag.values.map((f) => f.displayName).toSet();
      expect(displayNames.length, equals(FeatureFlag.values.length));
    });

    test('integratedApps flag should have correct metadata', () {
      expect(FeatureFlag.integratedApps.displayName, equals('Integrated Apps'));
      expect(FeatureFlag.integratedApps.description, isNotEmpty);
      expect(FeatureFlag.integratedApps.description.length, greaterThan(10));
    });

    test('should provide meaningful descriptions', () {
      for (final flag in FeatureFlag.values) {
        expect(
          flag.description.length,
          greaterThan(10),
          reason: 'Flag ${flag.name} should have meaningful description',
        );
      }
    });

    test('no longer carries an appearance flag', () {
      // Light mode graduated: appearance is a plain user setting now, so
      // neither the picker nor media chrome is gated. A reintroduced flag
      // here would mean the ungating regressed.
      expect(
        FeatureFlag.values.map((flag) => flag.name),
        isNot(anyElement(anyOf('lightMode', 'adaptiveMediaChrome'))),
      );
    });

    test('keeps the B2 playback canary internal and off by default', () {
      final flag = FeatureFlag.values.firstWhere(
        (flag) => flag.name == 'b2PlaybackCanary',
      );
      expect(flag.isInternal, isTrue);
      expect(const BuildConfiguration().getDefault(flag), isFalse);
    });

    test(
      'keeps server-selected Bunny playback internal and off by default',
      () {
        final flag = FeatureFlag.values.firstWhere(
          (flag) => flag.name == 'bunnyPlayback',
        );
        expect(flag.isInternal, isTrue);
        expect(const BuildConfiguration().getDefault(flag), isFalse);
        expect(
          const BuildConfiguration().getEnvironmentKey(flag),
          'FF_BUNNY_PLAYBACK',
        );
      },
    );

    test('keeps the Bunny playback canary internal and off by default', () {
      final flag = FeatureFlag.values.firstWhere(
        (flag) => flag.name == 'bunnyPlaybackCanary',
      );
      expect(flag.isInternal, isTrue);
      expect(const BuildConfiguration().getDefault(flag), isFalse);
    });

    test('should classify staged rollout flags as internal', () {
      expect(
        FeatureFlag.communityContentWarnings.audience,
        FeatureFlagAudience.internal,
      );
      expect(FeatureFlag.feedTuning.audience, FeatureFlagAudience.internal);
      expect(
        FeatureFlag.postPublishConfirmationExperiment.audience,
        FeatureFlagAudience.internal,
      );
      expect(
        FeatureFlag.postPublishConfirmationTreatment.audience,
        FeatureFlagAudience.internal,
      );
      // Group messaging is not ready to turn on for everyone (#8269), so the
      // switch stays out of the user-facing list until it is.
      expect(FeatureFlag.groupMessages.audience, FeatureFlagAudience.internal);
      // The Concord chat POC is for reviewers only (#10094).
      expect(FeatureFlag.concordChat.audience, FeatureFlagAudience.internal);
    });

    test('videoSeries is internal and on by default', () {
      expect(FeatureFlag.videoSeries.audience, FeatureFlagAudience.internal);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.videoSeries),
        isTrue,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(FeatureFlag.videoSeries),
        'FF_VIDEO_SERIES',
      );
    });

    test('thirtyDaysOfDivine is internal and off by default', () {
      // The quest service is not deployed yet (#11627), so the quest reads
      // and reports nothing until it is switched on.
      expect(FeatureFlag.thirtyDaysOfDivine.isInternal, isTrue);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.thirtyDaysOfDivine),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.thirtyDaysOfDivine,
        ),
        'FF_THIRTY_DAYS_OF_DIVINE',
      );
    });

    test('sixtySecondSeries is internal and off by default', () {
      // Turned on once a 60s series has been posted end to end and its run of
      // posts checked in followers' feeds.
      expect(
        FeatureFlag.sixtySecondSeries.audience,
        FeatureFlagAudience.internal,
      );
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.sixtySecondSeries),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.sixtySecondSeries,
        ),
        'FF_SIXTY_SECOND_SERIES',
      );
    });

    test('desktopLayout is internal and off by default', () {
      // The desktop layout covers a few screens only, so nobody gets it
      // until every screen has one.
      expect(FeatureFlag.desktopLayout.audience, FeatureFlagAudience.internal);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.desktopLayout),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.desktopLayout,
        ),
        'FF_DESKTOP_LAYOUT',
      );
    });

    test('dmPushNotify is internal and off by default', () {
      // The relay endpoint that sends the alert is not live yet, so asking
      // for one would only spend a request the relay cannot serve.
      expect(FeatureFlag.dmPushNotify.isInternal, isTrue);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.dmPushNotify),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(FeatureFlag.dmPushNotify),
        'FF_DM_PUSH_NOTIFY',
      );
    });

    test('dmTypingSend is internal and off by default', () {
      // Sending typing signals waits on a relay that serves them only to the
      // person they are for, so no build sends one unless it asks to.
      expect(FeatureFlag.dmTypingSend.isInternal, isTrue);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.dmTypingSend),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(FeatureFlag.dmTypingSend),
        'FF_DM_TYPING_SEND',
      );
    });

    test('dmPushTicketIssuance is internal and off by default', () {
      // The kill switch: a build issues and registers no ticket unless it
      // asks to.
      expect(FeatureFlag.dmPushTicketIssuance.isInternal, isTrue);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.dmPushTicketIssuance),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.dmPushTicketIssuance,
        ),
        'FF_DM_PUSH_TICKET_ISSUANCE',
      );
    });

    test('dmPushTicketHandoff is internal and off by default', () {
      // Other NIP-17 clients' handling of the hidden handoff rumor is not
      // verified yet, so a build hands no ticket over unless it asks to.
      expect(FeatureFlag.dmPushTicketHandoff.isInternal, isTrue);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.dmPushTicketHandoff),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.dmPushTicketHandoff,
        ),
        'FF_DM_PUSH_TICKET_HANDOFF',
      );
    });

    test('confirmationSignIn is internal and off by default', () {
      expect(
        FeatureFlag.confirmationSignIn.audience,
        FeatureFlagAudience.internal,
      );
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.confirmationSignIn),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.confirmationSignIn,
        ),
        'FF_CONFIRMATION_SIGN_IN',
      );
    });

    test('seriesPlayer is internal and on by default', () {
      expect(FeatureFlag.seriesPlayer.audience, FeatureFlagAudience.internal);
      expect(
        const BuildConfiguration().getDefault(FeatureFlag.seriesPlayer),
        isTrue,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(FeatureFlag.seriesPlayer),
        'FF_SERIES_PLAYER',
      );
    });

    test('seriesContinuousPlayback is internal and off by default', () {
      expect(
        FeatureFlag.seriesContinuousPlayback.audience,
        FeatureFlagAudience.internal,
      );
      expect(
        const BuildConfiguration().getDefault(
          FeatureFlag.seriesContinuousPlayback,
        ),
        isFalse,
      );
      expect(
        const BuildConfiguration().getEnvironmentKey(
          FeatureFlag.seriesContinuousPlayback,
        ),
        'FF_SERIES_CONTINUOUS_PLAYBACK',
      );
    });

    test('should leave user-facing flags visible to users', () {
      expect(FeatureFlag.blueskyPublishing.audience, FeatureFlagAudience.user);
    });
  });
}
