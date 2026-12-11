// ABOUTME: How AgeVerificationService treats an account whose protected-minor
// ABOUTME: status is unknown, as distinct from a known protected minor.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/widgets/age_verification_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';

const _pubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';

void main() {
  late SharedPreferences preferences;
  var protectedMinor = false;
  var cleared = false;
  String? pubkey = _pubkey;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    protectedMinor = false;
    cleared = false;
    pubkey = _pubkey;
  });

  AgeVerificationService createService() {
    final service = AgeVerificationService(
      preferences: preferences,
      isProtectedMinor: () => protectedMinor,
      hasProtectedMinorClearance: () => cleared,
      currentPubkeyHex: () => pubkey,
    );
    addTearDown(service.dispose);
    return service;
  }

  group('isAwaitingAccountStatus', () {
    test('is true only for a signed-in account whose status is unknown', () {
      final service = createService();
      expect(service.isAwaitingAccountStatus, isTrue);

      protectedMinor = true;
      expect(service.isAwaitingAccountStatus, isFalse);

      protectedMinor = false;
      pubkey = null;
      expect(service.isAwaitingAccountStatus, isFalse);

      pubkey = _pubkey;
      cleared = true;
      expect(service.isAwaitingAccountStatus, isFalse);
    });
  });

  group('verifyAdultContentAccess', () {
    testWidgets('asks only once the account status is known', (tester) async {
      final service = createService();
      late BuildContext context;
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (builderContext) {
              context = builderContext;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final early = service.verifyAdultContentAccess(context);
      await tester.pumpAndSettle();
      expect(find.byType(AgeVerificationDialog), findsNothing);
      expect(await early, isFalse);

      cleared = true;
      final later = service.verifyAdultContentAccess(context);
      await tester.pumpAndSettle();
      expect(find.byType(AgeVerificationDialog), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(AgeVerificationDialog)),
      ).pop(false);
      await tester.pumpAndSettle();
      expect(await later, isFalse);
    });
  });
}
