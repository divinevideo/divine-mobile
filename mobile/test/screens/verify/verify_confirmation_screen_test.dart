// ABOUTME: Widget tests for the Divine Confirmation purchase screen: the
// ABOUTME: offer, the states a purchase passes through, and the way back.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/features/confirmation/confirmation_access_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/screens/verify/verify_confirmation_screen.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:openvine/widgets/subscription_terms.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod/misc.dart' show Override;

import '../../helpers/l10n.dart';

const _product = SupporterTier(
  productId: 'divine.confirmation.test',
  title: 'Divine Confirmation',
  // The store's localized string; the app never computes a price.
  price: 'localized-store-price',
  billingPeriod: SupporterBillingPeriod.annual,
);

class _FakeValidator extends Fake implements EntitlementValidator {
  List<SupporterTier> products = const [_product];
  int fetchCalls = 0;
  final lifecycle = StreamController<EntitlementLifecycleChange>.broadcast();

  @override
  Future<List<SupporterTier>> fetchConfirmationProducts() async {
    fetchCalls++;
    return products;
  }

  @override
  Stream<EntitlementLifecycleChange> get lifecycleChanges => lifecycle.stream;
}

class _FakeRepository extends Fake implements SupporterRepository {
  @override
  final _FakeValidator validator = _FakeValidator();

  final changesController = StreamController<SupporterEntitlement>.broadcast();
  final settledController = StreamController<SupporterEntitlement>.broadcast();
  final restoredController = StreamController<String>.broadcast();

  @override
  Stream<String> get claimedRestores => restoredController.stream;
  Completer<SupporterEntitlement>? purchaseCompleter;
  Object? purchaseError;
  SupporterEntitlement purchaseResult = SupporterEntitlement.inactive;
  bool unfinishedPurchase = false;

  @override
  bool hasUnfinishedPurchase(Set<String> productIds) => unfinishedPurchase;

  @override
  bool hasClaimInFlight(String productId) => false;

  @override
  Stream<SupporterEntitlement> get changes => changesController.stream;

  @override
  Stream<SupporterEntitlement> get settledPurchases => settledController.stream;

  @override
  Future<SupporterEntitlement> purchase(
    String productId, {
    SupporterTier? quotedTier,
    bool Function()? canOpenStore,
  }) async {
    if (purchaseResult.isSupporter) return purchaseResult;
    if (canOpenStore != null && !canOpenStore()) {
      throw const PurchaseFailedException('cancelled', 'Never opened.');
    }
    if (purchaseError != null) throw purchaseError!;
    return purchaseCompleter?.future ?? purchaseResult;
  }

  @override
  Future<SupporterEntitlement> restorePurchases() async =>
      SupporterEntitlement.inactive;

  Future<void> closeStreams() async {
    await changesController.close();
    await settledController.close();
    await restoredController.close();
    await validator.lifecycle.close();
  }
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final buyLabel = l10n.supporterTierAnnualLabel(
    _product.title,
    _product.price,
  );

  late _FakeRepository repository;
  late ConfirmationAccess access;
  // When set, access reads wait on it instead of answering [access].
  Completer<ConfirmationAccess>? accessCompleter;
  // The answer to the check buying makes, when it differs from [access].
  ConfirmationAccess? checkedAccess;

  setUp(() {
    repository = _FakeRepository();
    access = ConfirmationAccess.hasNot;
    accessCompleter = null;
    checkedAccess = null;
  });

  tearDown(() => repository.closeStreams());

  List<Override> overrides({bool canBuy = true}) => [
    supporterStoreBillingAvailableProvider.overrideWithValue(canBuy),
    supporterRepositoryProvider.overrideWithValue(repository),
    confirmationAccessReaderProvider.overrideWithValue(
      ({bool refresh = false}) =>
          accessCompleter?.future ?? Future.value(access),
    ),
    confirmationAccessCheckProvider.overrideWithValue(
      () async => checkedAccess ?? access,
    ),
  ];

  Future<void> pumpPage(WidgetTester tester, {bool canBuy = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(canBuy: canBuy),
        child: buildLocalizedWidget(const VerifyConfirmationPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the page over a stand-in for the screen that offered it.
  Future<void> pushPage(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('offering screen')),
          routes: [
            GoRoute(
              path: 'confirmation',
              builder: (_, _) => const VerifyConfirmationPage(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(),
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: router,
        ),
      ),
    );
    unawaited(router.push('/confirmation'));
    await tester.pumpAndSettle();
  }

  DivineButton button(WidgetTester tester, String label) =>
      tester.widget<DivineButton>(find.widgetWithText(DivineButton, label));

  // The hero title repeats the app bar title, so look in the body only.
  Finder inBody(String text) =>
      find.descendant(of: find.byType(ListView), matching: find.text(text));

  group(VerifyConfirmationPage, () {
    group('renders', () {
      testWidgets('the pitch', (tester) async {
        await pumpPage(tester);

        expect(inBody(l10n.verifyConfirmationTitle), findsOneWidget);
        expect(find.text(l10n.verifyConfirmationHeroBody), findsOneWidget);
        expect(find.text(l10n.verifyConfirmationIncludedTitle), findsOneWidget);
        expect(
          find.text(l10n.verifyConfirmationIncludedCheckmark),
          findsOneWidget,
        );
        expect(
          find.text(l10n.verifyConfirmationIncludedSignIn),
          findsOneWidget,
        );
      });

      testWidgets("a buy button with the store's price and period", (
        tester,
      ) async {
        await pumpPage(tester);

        expect(button(tester, buyLabel).onPressed, isNotNull);
      });

      testWidgets('restore and the subscription terms beside the offer', (
        tester,
      ) async {
        await pumpPage(tester);

        expect(
          button(tester, l10n.supporterRestorePurchases).onPressed,
          isNotNull,
        );
        expect(find.byType(SubscriptionTerms), findsOneWidget);
      });

      testWidgets('unavailable, with only restore, while the store has no '
          'Confirmation product', (tester) async {
        repository.validator.products = const [];

        await pumpPage(tester);

        expect(find.text(l10n.verifyConfirmationUnavailable), findsOneWidget);
        expect(find.text(buyLabel), findsNothing);
        expect(
          button(tester, l10n.supporterRestorePurchases).onPressed,
          isNotNull,
        );
        expect(find.byType(SubscriptionTerms), findsNothing);
        // The pitch still renders; only the offer is gated.
        expect(inBody(l10n.verifyConfirmationTitle), findsOneWidget);
      });

      for (final (name, products) in [
        ('beside the offer', const [_product]),
        ('without a product to sell', const <SupporterTier>[]),
      ]) {
        testWidgets('a pointer to restore for an unfinished purchase, '
            '$name', (tester) async {
          repository
            ..unfinishedPurchase = true
            ..validator.products = products;

          await pumpPage(tester);

          expect(
            find.text(l10n.verifyConfirmationUnfinishedPurchase),
            findsOneWidget,
          );
        });
      }

      testWidgets('no pointer to restore without an unfinished purchase', (
        tester,
      ) async {
        await pumpPage(tester);

        expect(
          find.text(l10n.verifyConfirmationUnfinishedPurchase),
          findsNothing,
        );
      });

      testWidgets('the store note on a build no store can bill [P1]', (
        tester,
      ) async {
        await pumpPage(tester, canBuy: false);

        expect(find.text(l10n.verifyConfirmationStoreOnly), findsOneWidget);
        expect(find.text(l10n.supporterRestorePurchases), findsNothing);
        expect(repository.validator.fetchCalls, 0);
      });

      testWidgets('someone who has Confirmation is told so, with no offer', (
        tester,
      ) async {
        access = ConfirmationAccess.has;

        await pumpPage(tester);

        expect(
          find.text(l10n.verifyConfirmationAlreadyHave),
          findsOneWidget,
        );
        expect(find.text(buyLabel), findsNothing);
        expect(find.text(l10n.supporterRestorePurchases), findsNothing);
        expect(find.byType(SubscriptionTerms), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('buying shows checkout progress and disables the offer', (
        tester,
      ) async {
        repository.purchaseCompleter = Completer();
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pump();

        expect(find.text(l10n.supporterPreparingCheckout), findsOneWidget);
        expect(button(tester, buyLabel).onPressed, isNull);
        expect(
          button(tester, l10n.supporterRestorePurchases).onPressed,
          isNull,
        );
      });

      testWidgets('shows a purchase waiting for approval', (tester) async {
        repository.purchaseCompleter = Completer();
        await pumpPage(tester);
        await tester.tap(find.text(buyLabel));
        await tester.pump();

        repository.validator.lifecycle.add((
          lifecycle: EntitlementLifecycle.pending,
          productId: _product.productId,
        ));
        await tester.pump();

        expect(find.text(l10n.supporterPurchasePending), findsOneWidget);
      });

      testWidgets('shows Divine confirming once the store finishes', (
        tester,
      ) async {
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pump();
        await tester.pump();

        expect(
          find.text(l10n.verifyConfirmationPurchaseConfirming),
          findsOneWidget,
        );
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      });

      testWidgets('a late "has" answer does not replace an open checkout', (
        tester,
      ) async {
        accessCompleter = Completer();
        checkedAccess = ConfirmationAccess.hasNot;
        repository.purchaseCompleter = Completer();
        await pumpPage(tester);
        await tester.tap(find.text(buyLabel));
        await tester.pump();

        accessCompleter!.complete(ConfirmationAccess.has);
        await tester.pump();

        expect(find.text(l10n.supporterPreparingCheckout), findsOneWidget);
        expect(find.text(l10n.verifyConfirmationAlreadyHave), findsNothing);
      });

      testWidgets('restoring Confirmation refreshes the open profile', (
        tester,
      ) async {
        await pumpPage(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(VerifyConfirmationPage)),
          listen: false,
        );
        final profile = container.listen(
          ownConfirmationAccessProvider,
          (_, _) {},
        );
        addTearDown(profile.close);
        await tester.pumpAndSettle();
        expect(profile.read().value, ConfirmationAccess.hasNot);

        access = ConfirmationAccess.has;
        await tester.tap(find.text(l10n.supporterRestorePurchases));
        await tester.pumpAndSettle();

        expect(find.text(l10n.verifyConfirmationAlreadyHave), findsOneWidget);
        expect(profile.read().value, ConfirmationAccess.has);
      });

      testWidgets('a purchase the verifier confirms goes back to the screen '
          'that offered it', (tester) async {
        await pushPage(tester);
        await tester.tap(find.text(buyLabel));
        await tester.pump();
        await tester.pump();

        access = ConfirmationAccess.has;
        repository.settledController.add(SupporterEntitlement.inactive);
        await tester.pumpAndSettle();

        expect(find.byType(VerifyConfirmationPage), findsNothing);
        expect(find.text('offering screen'), findsOneWidget);
        expect(find.text(l10n.verifyConfirmationPurchased), findsOneWidget);
      });

      testWidgets('a purchase the verifier does not yet confirm stays open, '
          'saying so, with nothing to buy', (tester) async {
        await pushPage(tester);
        await tester.tap(find.text(buyLabel));
        await tester.pump();
        await tester.pump();

        repository.settledController.add(SupporterEntitlement.inactive);
        await tester.pumpAndSettle();

        expect(find.byType(VerifyConfirmationPage), findsOneWidget);
        expect(
          find.text(l10n.verifyConfirmationReceivedNotActive),
          findsOneWidget,
        );
        expect(find.text(buyLabel), findsNothing);
        expect(find.text(l10n.supporterRestorePurchases), findsNothing);
        expect(find.text(l10n.verifyConfirmationPurchased), findsNothing);
      });

      testWidgets('a Supporter the verifier does not yet confirm is told it '
          'is not active, with nothing to buy', (tester) async {
        repository.purchaseResult = const SupporterEntitlement(
          productId: 'divine.supporter.monthly',
          source: EntitlementSource.server,
        );
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.verifyConfirmationIncludedNotActive),
          findsOneWidget,
        );
        expect(find.text(buyLabel), findsNothing);
        expect(find.text(l10n.supporterRestorePurchases), findsNothing);
        expect(find.widgetWithText(DivineButton, l10n.commonBack), findsOne);
      });

      testWidgets('checking again on a received purchase goes back once the '
          'verifier confirms it', (tester) async {
        await pushPage(tester);
        await tester.tap(find.text(buyLabel));
        await tester.pump();
        await tester.pump();
        repository.settledController.add(SupporterEntitlement.inactive);
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.profileSetupCheckAgain));
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.verifyConfirmationReceivedNotActive),
          findsOneWidget,
        );

        checkedAccess = ConfirmationAccess.has;
        await tester.tap(find.text(l10n.profileSetupCheckAgain));
        await tester.pumpAndSettle();

        expect(find.text('offering screen'), findsOneWidget);
        expect(find.text(l10n.verifyConfirmationPurchased), findsOneWidget);
      });

      testWidgets('buying when Confirmation turns out to be held says so', (
        tester,
      ) async {
        access = ConfirmationAccess.unknown;
        checkedAccess = ConfirmationAccess.has;
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pumpAndSettle();

        expect(find.text(l10n.verifyConfirmationAlreadyHave), findsOneWidget);
        expect(find.text(buyLabel), findsNothing);
      });

      testWidgets('buying while Divine cannot tell says nothing was charged', (
        tester,
      ) async {
        access = ConfirmationAccess.unknown;
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.verifyConfirmationErrorServiceUnavailable),
          findsOneWidget,
        );
        expect(button(tester, buyLabel).onPressed, isNotNull);
      });

      testWidgets('back from "already have it" returns to the screen that '
          'offered it', (tester) async {
        access = ConfirmationAccess.has;
        await pushPage(tester);

        await tester.tap(find.widgetWithText(DivineButton, l10n.commonBack));
        await tester.pumpAndSettle();

        expect(find.byType(VerifyConfirmationPage), findsNothing);
        expect(find.text('offering screen'), findsOneWidget);
      });

      testWidgets('a cancelled checkout says nothing was charged, and the '
          'note can be dismissed', (tester) async {
        repository.purchaseError = const PurchaseFailedException(
          'cancelled',
          'Purchase was cancelled.',
        );
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pumpAndSettle();
        expect(find.text(l10n.supporterErrorPurchaseFailed), findsOneWidget);
        expect(button(tester, buyLabel).onPressed, isNotNull);

        final dismiss = find.bySemanticsLabel(l10n.supporterDismissError);
        await tester.ensureVisible(dismiss);
        await tester.pumpAndSettle();
        await tester.tap(dismiss);
        await tester.pumpAndSettle();
        expect(find.text(l10n.supporterErrorPurchaseFailed), findsNothing);
      });

      for (final (name, kind, statusCode, message) in [
        (
          'refusing',
          SupporterApiFailureKind.requestFailed,
          400,
          l10n.verifyConfirmationErrorRefused,
        ),
        (
          'failing to answer',
          SupporterApiFailureKind.unavailable,
          503,
          l10n.verifyConfirmationErrorNotConfirmed,
        ),
      ]) {
        testWidgets('Divine $name a purchase the store took says so', (
          tester,
        ) async {
          await pumpPage(tester);
          await tester.tap(find.text(buyLabel));
          await tester.pump();
          await tester.pump();

          repository.changesController.addError(
            SupporterApiException(
              kind,
              'The supporter request could not be completed.',
              statusCode: statusCode,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(message), findsOneWidget);
          expect(find.text(buyLabel), findsNothing);
          expect(
            button(tester, l10n.supporterRestorePurchases).onPressed,
            isNotNull,
          );

          await tester.tap(find.bySemanticsLabel(l10n.supporterDismissError));
          await tester.pumpAndSettle();
          expect(find.text(buyLabel), findsNothing);
          expect(
            find.text(l10n.verifyConfirmationUnfinishedPurchase),
            findsOneWidget,
          );
        });
      }

      testWidgets('Divine unreachable before checkout says nothing was '
          'charged', (tester) async {
        repository.purchaseError = const SupporterApiException(
          SupporterApiFailureKind.unavailable,
          'Supporter verification is not configured.',
        );
        await pumpPage(tester);

        await tester.tap(find.text(buyLabel));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.verifyConfirmationErrorServiceUnavailable),
          findsOneWidget,
        );
      });
    });
  });
}
