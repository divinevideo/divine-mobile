// ABOUTME: The in-app 18+ confirmation for the non-NSFW age-restricted
// ABOUTME: categories, which Apple storefronts keep apart from NSFW (#12046).

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  final pubkey = testPubkeyFromSeed(1);

  Future<AgeVerificationService> buildService({
    bool clearance = true,
    bool protectedMinor = false,
    Map<String, Object> initialValues = const {},
    String? Function()? currentPubkeyHex,
  }) async {
    SharedPreferences.setMockInitialValues(initialValues);
    final service = AgeVerificationService(
      hasProtectedMinorClearance: () => clearance,
      isProtectedMinor: () => protectedMinor,
      preferences: await SharedPreferences.getInstance(),
      currentPubkeyHex: currentPubkeyHex ?? () => pubkey,
    );
    addTearDown(service.dispose);
    return service;
  }

  tearDown(() => debugUsesWebOnlyNsfwControlsOverride = null);

  group(AgeVerificationService, () {
    group('setMatureContentVerified on an Apple storefront', () {
      setUp(() => debugUsesWebOnlyNsfwControlsOverride = true);

      test('unlocks mature content without unlocking NSFW', () async {
        final service = await buildService();

        expect(await service.setMatureContentVerified(true), isTrue);

        expect(service.isMatureContentVerified, isTrue);
        expect(service.isAdultContentVerified, isFalse);
      });

      test('can be withdrawn', () async {
        final service = await buildService();
        await service.setMatureContentVerified(true);

        expect(await service.setMatureContentVerified(false), isTrue);

        expect(service.isMatureContentVerified, isFalse);
      });

      test('is not saved before the account status is known', () async {
        final service = await buildService(clearance: false);

        expect(await service.setMatureContentVerified(true), isFalse);

        expect(service.isMatureContentVerified, isFalse);
      });

      test('is not saved with no account signed in', () async {
        final service = await buildService(currentPubkeyHex: () => null);

        expect(await service.setMatureContentVerified(true), isFalse);

        expect(service.isMatureContentVerified, isFalse);
      });

      test('belongs to the account that gave it', () async {
        var current = pubkey;
        final service = await buildService(currentPubkeyHex: () => current);
        await service.setMatureContentVerified(true);

        current = testPubkeyFromSeed(2);

        expect(service.isMatureContentVerified, isFalse);
      });

      test('is removed with the account', () async {
        expect(
          AgeVerificationService.accountKeys(pubkey),
          contains('mature_content_verified_$pubkey'),
        );
      });

      test(
        'ignores a saved confirmation for a protected minor and rejects writes',
        () async {
          final service = await buildService(
            protectedMinor: true,
            initialValues: {'mature_content_verified_$pubkey': true},
          );

          expect(service.isMatureContentVerified, isFalse);
          expect(await service.setMatureContentVerified(true), isFalse);
          expect(service.isMatureContentVerified, isFalse);
        },
      );

      test(
        'ignores a saved confirmation while account status is unknown',
        () async {
          final service = await buildService(
            clearance: false,
            initialValues: {'mature_content_verified_$pubkey': true},
          );

          expect(service.isMatureContentVerified, isFalse);
        },
      );

      test(
        'refreshEffectiveVerification notifies when mature confirmation '
        'changes with account status without revoking adult media',
        () async {
          var clearance = false;
          var changedCount = 0;
          var revokedCount = 0;
          SharedPreferences.setMockInitialValues({
            'mature_content_verified_$pubkey': true,
          });
          final service = AgeVerificationService(
            hasProtectedMinorClearance: () => clearance,
            preferences: await SharedPreferences.getInstance(),
            currentPubkeyHex: () => pubkey,
            onAdultContentVerificationChanged: () => changedCount++,
            onAdultMediaAccessRevoked: () async => revokedCount++,
          );
          addTearDown(service.dispose);

          expect(service.isMatureContentVerified, isFalse);

          clearance = true;
          service.refreshEffectiveVerification();
          expect(service.isMatureContentVerified, isTrue);
          expect(changedCount, 1);
          expect(revokedCount, 0);

          clearance = false;
          service.refreshEffectiveVerification();
          expect(service.isMatureContentVerified, isFalse);
          expect(changedCount, 2);
          expect(revokedCount, 0);
        },
      );
    });

    group('setMatureContentVerified elsewhere', () {
      setUp(() => debugUsesWebOnlyNsfwControlsOverride = false);

      test('is the adult-content confirmation', () async {
        final service = await buildService();

        expect(await service.setMatureContentVerified(true), isTrue);

        expect(service.isAdultContentVerified, isTrue);
        expect(service.isMatureContentVerified, isTrue);
      });
    });
  });
}
