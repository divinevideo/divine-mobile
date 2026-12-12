// ABOUTME: Which platforms manage adult-content settings on the website, and
// ABOUTME: what that means for an 18+ confirmation saved on the device.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/age_verification_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/account_status_viewer.dart';
import '../helpers/test_provider_overrides.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  group('an 18+ confirmation saved on the device', () {
    const savedOnDevice = {
      'adult_content_verified_${AccountStatusViewer.pubkey}': true,
    };

    for (final (platform, honored) in [
      (TargetPlatform.iOS, false),
      (TargetPlatform.macOS, false),
      (TargetPlatform.android, true),
    ]) {
      test('gives $honored on ${platform.name} without a synced one', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: (_) async => notProtectedMinorResponse(),
          synced: const {},
          preferences: savedOnDevice,
        );
        await viewer.loadAccountSettings();
        expect(viewer.age.isAwaitingAccountStatus, isTrue);
        await viewer.settle();

        expect(viewer.age.isAwaitingAccountStatus, isFalse);
        expect(viewer.age.isAdultContentVerified, honored);
      });

      test('gives $honored on ${platform.name} before account settings '
          'load', () async {
        final viewer = await openAccountStatusViewer(
          platform: platform,
          keycast: (_) async => notProtectedMinorResponse(),
          preferences: savedOnDevice,
        );
        expect(viewer.age.isAwaitingAccountStatus, isTrue);
        await viewer.settle();

        expect(viewer.age.isAwaitingAccountStatus, isFalse);
        expect(viewer.age.isAdultContentVerified, honored);

        // The synced confirmation counts once it has loaded.
        await viewer.loadAccountSettings();
        expect(viewer.age.isAdultContentVerified, isTrue);
      });
    }
  });

  group('the in-app 18+ dialog', () {
    for (final (platform, dialog) in [
      (TargetPlatform.iOS, findsNothing),
      (TargetPlatform.macOS, findsNothing),
      (TargetPlatform.android, findsOneWidget),
    ]) {
      testWidgets('is offered only where allowed: ${platform.name}', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final service = AgeVerificationService(
          preferences: await SharedPreferences.getInstance(),
          currentPubkeyHex: () => AccountStatusViewer.pubkey,
        );
        addTearDown(service.dispose);
        await tester.pumpWidget(
          testMaterialApp(home: const SizedBox.shrink(key: Key('home'))),
        );
        // Reset before the end-of-test check, which runs before tear-downs,
        // so a failure here cannot leave the override to later tests.
        debugDefaultTargetPlatformOverride = platform;
        try {
          unawaited(
            service.verifyAdultContentAccess(
              tester.element(find.byKey(const Key('home'))),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(AgeVerificationDialog), dialog);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }
  });
}
