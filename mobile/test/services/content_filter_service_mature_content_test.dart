// ABOUTME: Content filters on an Apple storefront after the in-app 18+
// ABOUTME: confirmation: mature categories unlock, NSFW stays web-only (#12046).

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';

void main() {
  late AgeVerificationService ageService;
  late ContentFilterService contentFilterService;

  setUp(() async {
    debugUsesWebOnlyNsfwControlsOverride = true;
    SharedPreferences.setMockInitialValues({});
    final pubkey = testPubkeyFromSeed(1);
    ageService = AgeVerificationService(
      hasProtectedMinorClearance: () => true,
      preferences: await SharedPreferences.getInstance(),
      currentPubkeyHex: () => pubkey,
    );
    contentFilterService = ContentFilterService(
      ageVerificationService: ageService,
    );
    await contentFilterService.initialize();
  });

  tearDown(() {
    contentFilterService.dispose();
    ageService.dispose();
    debugUsesWebOnlyNsfwControlsOverride = null;
  });

  group(ContentFilterService, () {
    group('setPreference on an Apple storefront', () {
      test('keeps alcohol hidden before the in-app 18+ confirmation', () async {
        await contentFilterService.setPreference(
          ContentLabel.alcohol,
          ContentFilterPreference.show,
        );

        expect(
          contentFilterService.getPreference(ContentLabel.alcohol),
          ContentFilterPreference.hide,
        );
      });

      test(
        'lets an adult show alcohol after the in-app confirmation',
        () async {
          await ageService.setMatureContentVerified(true);

          await contentFilterService.setPreference(
            ContentLabel.alcohol,
            ContentFilterPreference.show,
          );

          expect(
            contentFilterService.getPreference(ContentLabel.alcohol),
            ContentFilterPreference.show,
          );
        },
      );

      test('keeps nudity hidden after the in-app confirmation', () async {
        await ageService.setMatureContentVerified(true);

        await contentFilterService.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );

        expect(
          contentFilterService.getPreference(ContentLabel.nudity),
          ContentFilterPreference.hide,
        );
      });
    });

    group('unlockAdultCategories after the in-app confirmation', () {
      test(
        'promotes hidden mature categories to warn while leaving drugs and '
        'NSFW hidden',
        () async {
          final viewer = await createSyncedViewer(
            pubkey: testPubkeyFromSeed(2),
          );
          await viewer.filters.lockAdultCategories();
          expect(
            viewer.filters.allPreferences[ContentLabel.tobacco],
            ContentFilterPreference.hide,
          );

          // Calling unlock before mature confirmation must not write warn.
          await viewer.filters.unlockAdultCategories();

          await viewer.age.setMatureContentVerified(true);
          for (final label in const [
            ContentLabel.alcohol,
            ContentLabel.tobacco,
            ContentLabel.profanity,
            ContentLabel.gambling,
          ]) {
            expect(
              viewer.filters.getPreference(label),
              ContentFilterPreference.hide,
              reason:
                  '${label.value} must still be hide after an unverified '
                  'unlockAdultCategories call',
            );
          }

          await viewer.filters.unlockAdultCategories();

          for (final label in const [
            ContentLabel.alcohol,
            ContentLabel.tobacco,
            ContentLabel.profanity,
            ContentLabel.gambling,
          ]) {
            expect(
              viewer.filters.getPreference(label),
              ContentFilterPreference.warn,
              reason: '${label.value} should promote from hide to warn',
            );
          }
          for (final label in const [
            ContentLabel.drugs,
            ContentLabel.nudity,
            ContentLabel.sexual,
          ]) {
            expect(
              viewer.filters.getPreference(label),
              ContentFilterPreference.hide,
              reason: '${label.value} should stay hidden',
            );
          }
        },
      );
    });

    group('lockAdultCategories on an Apple storefront', () {
      test(
        'hides the mature categories again while preserving web-managed NSFW',
        () async {
          final viewer = await createSyncedViewer(
            pubkey: testPubkeyFromSeed(3),
          );
          await viewer.receive({
            'adult_content_verified': true,
            'content_filter/nudity': ContentFilterPreference.show.name,
            'content_filter/sexual': ContentFilterPreference.warn.name,
            'content_filter/gambling': ContentFilterPreference.show.name,
          });
          expect(
            viewer.filters.getPreference(ContentLabel.nudity),
            ContentFilterPreference.show,
          );
          expect(
            viewer.filters.getPreference(ContentLabel.sexual),
            ContentFilterPreference.warn,
          );
          expect(
            viewer.filters.getPreference(ContentLabel.gambling),
            ContentFilterPreference.show,
          );

          await viewer.filters.lockAdultCategories();

          expect(
            viewer.filters.allPreferences[ContentLabel.gambling],
            ContentFilterPreference.hide,
          );
          expect(
            viewer.filters.getPreference(ContentLabel.nudity),
            ContentFilterPreference.show,
          );
          expect(
            viewer.filters.getPreference(ContentLabel.sexual),
            ContentFilterPreference.warn,
          );
        },
      );
    });
  });
}
