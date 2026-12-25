import 'package:account_state_repository/account_state_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

const String _testPubkey = syntheticTestPubkey;

class _MockNostrClient extends Mock implements NostrClient {}

void main() {
  group('Apple Guideline 1.2 web-only NSFW policy', () {
    late SharedPreferences preferences;
    late AccountPreferenceStore store;
    late AccountStateRepository repository;
    String? currentPubkey;
    var protectedMinor = false;
    var revokedCount = 0;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      currentPubkey = _testPubkey;
      protectedMinor = false;
      revokedCount = 0;
      debugUsesWebOnlyNsfwControlsOverride = true;

      repository = AccountStateRepository(
        nostrClient: _MockNostrClient(),
        sharedPreferences: preferences,
        pubkey: _testPubkey,
        signer: () => LocalNostrSigner('1'.padLeft(64, '0')),
        namespace: 'divine/preferences/v1',
      );
      store = AccountPreferenceStore(preferences);
      await store.bind(repository);
    });

    tearDown(() async {
      debugUsesWebOnlyNsfwControlsOverride = null;
      store.dispose();
      await repository.close();
    });

    test(
      'blocks in-app adult verification and adult filter mutations',
      () async {
        final ageService = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          accountPreferences: store,
          isProtectedMinor: () => protectedMinor,
          currentPubkeyHex: () => currentPubkey,
        );
        final filterService = ContentFilterService(
          ageVerificationService: ageService,
          accountPreferences: store,
        );
        addTearDown(() {
          filterService.dispose();
          ageService.dispose();
        });
        await ageService.initialize();
        await filterService.initialize();

        expect(await ageService.setAdultContentVerified(true), isFalse);
        expect(ageService.isAdultContentVerified, isFalse);

        await filterService.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );
        expect(
          filterService.getPreference(ContentLabel.nudity),
          ContentFilterPreference.hide,
        );

        // Non-NSFW filters remain configurable in-app.
        await filterService.setPreference(
          ContentLabel.spoiler,
          ContentFilterPreference.show,
        );
        expect(
          filterService.getPreference(ContentLabel.spoiler),
          ContentFilterPreference.show,
        );
      },
    );

    test('honors synced web adult verification and NSFW filter preferences '
        'only for logged-in non-minor accounts', () async {
      final ageService = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: preferences,
        accountPreferences: store,
        isProtectedMinor: () => protectedMinor,
        currentPubkeyHex: () => currentPubkey,
        onAdultMediaAccessRevoked: () async {
          revokedCount++;
        },
      );
      final filterService = ContentFilterService(
        ageVerificationService: ageService,
        accountPreferences: store,
      );
      addTearDown(() {
        filterService.dispose();
        ageService.dispose();
      });
      await ageService.initialize();
      await filterService.initialize();

      // Simulate synced web preference update arriving via AccountStateRepository.
      await repository.setValues({
        'adult_content_verified': true,
        'content_filter/nudity': 'warn',
        'content_filter/sexual': 'show',
      });
      await pumpEventQueue();

      expect(ageService.isAdultContentVerified, isTrue);
      expect(
        filterService.getPreference(ContentLabel.nudity),
        ContentFilterPreference.warn,
      );
      expect(
        filterService.getPreference(ContentLabel.sexual),
        ContentFilterPreference.show,
      );

      // Even when enabled via web, iOS cannot disable or enable NSFW in-app.
      await filterService.setPreference(
        ContentLabel.nudity,
        ContentFilterPreference.hide,
      );
      expect(
        filterService.getPreference(ContentLabel.nudity),
        ContentFilterPreference.warn,
      );

      // Logged-out viewers can never see NSFW content.
      currentPubkey = null;
      expect(ageService.isAdultContentVerified, isFalse);
      expect(
        filterService.getPreference(ContentLabel.nudity),
        ContentFilterPreference.hide,
      );

      // Protected minors can never see NSFW content even if synced.
      currentPubkey = _testPubkey;
      protectedMinor = true;
      expect(ageService.isAdultContentVerified, isFalse);
      expect(
        filterService.getPreference(ContentLabel.sexual),
        ContentFilterPreference.hide,
      );

      // Revoking on web revokes local adult caches immediately.
      protectedMinor = false;
      await repository.setValues({
        'adult_content_verified': false,
        'content_filter/nudity': 'hide',
        'content_filter/sexual': 'hide',
      });
      await pumpEventQueue();
      expect(ageService.isAdultContentVerified, isFalse);
      expect(revokedCount, greaterThanOrEqualTo(1));
    });

    test('an unverified choice to show drug use does not take effect once the '
        'website verifies the viewer', () async {
      final ageService = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: preferences,
        accountPreferences: store,
        currentPubkeyHex: () => currentPubkey,
      );
      final filterService = ContentFilterService(
        ageVerificationService: ageService,
        accountPreferences: store,
      );
      addTearDown(() {
        filterService.dispose();
        ageService.dispose();
      });
      await ageService.initialize();
      await filterService.initialize();

      await filterService.setPreference(
        ContentLabel.drugs,
        ContentFilterPreference.show,
      );
      await repository.setValues({'adult_content_verified': true});
      await pumpEventQueue();

      expect(ageService.isAdultContentVerified, isTrue);
      expect(
        filterService.getPreference(ContentLabel.drugs),
        ContentFilterPreference.hide,
      );
    });

    test('identifies canonical, aliased, and fallback NSFW labels', () {
      expect(hasNsfwLabels(const ['nudity']), isTrue);
      expect(hasNsfwLabels(const ['sexual']), isTrue);
      expect(hasNsfwLabels(const ['porn']), isTrue);
      expect(hasNsfwLabels(const ['nsfw']), isTrue);
      expect(hasNsfwLabels(const ['custom-unrecognized-warning']), isTrue);
      expect(hasNsfwLabels(const ['content-warning']), isFalse);
      expect(hasNsfwLabels(const ['spoiler', 'flashing-lights']), isFalse);
      expect(hasNsfwHashtag(const ['NSFW']), isTrue);
      expect(hasNsfwHashtag(const ['adult']), isTrue);
      expect(hasNsfwHashtag(const ['comedy', 'music']), isFalse);
    });
  });

  group('usesWebOnlyNsfwControls', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    for (final platform in TargetPlatform.values) {
      final webOnly =
          platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
      test('is $webOnly on ${platform.name}', () {
        debugDefaultTargetPlatformOverride = platform;
        expect(usesWebOnlyNsfwControls, webOnly);
      });
    }
  });
}
