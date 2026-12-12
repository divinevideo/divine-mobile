// ABOUTME: Content filters on an Apple storefront after the in-app 18+
// ABOUTME: confirmation: mature categories unlock, NSFW stays web-only (#12046).

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      test('promotes the mature categories to a warning', () async {
        await ageService.setMatureContentVerified(true);

        await contentFilterService.unlockAdultCategories();

        expect(
          contentFilterService.getPreference(ContentLabel.tobacco),
          ContentFilterPreference.warn,
        );
      });
    });

    group('lockAdultCategories on an Apple storefront', () {
      test('hides the mature categories again', () async {
        await ageService.setMatureContentVerified(true);
        await contentFilterService.setPreference(
          ContentLabel.gambling,
          ContentFilterPreference.show,
        );

        await contentFilterService.lockAdultCategories();

        expect(
          contentFilterService.allPreferences[ContentLabel.gambling],
          ContentFilterPreference.hide,
        );
      });
    });
  });
}
