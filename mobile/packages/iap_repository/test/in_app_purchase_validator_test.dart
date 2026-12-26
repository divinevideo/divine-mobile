// ABOUTME: Tests for InAppPurchaseValidator store interactions + stream bridge.
// ABOUTME: Mocks InAppPurchase via mocktail and drives the purchase stream.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';

class _MockInAppPurchase extends Mock implements InAppPurchase {}

class _FakePurchaseParam extends Fake implements PurchaseParam {}

class _FakePurchaseDetails extends Fake implements PurchaseDetails {}

PurchaseDetails _purchase(
  String productId, {
  PurchaseStatus status = PurchaseStatus.purchased,
  bool pendingComplete = false,
  String? purchaseID,
  IAPError? error,
}) {
  final details = PurchaseDetails(
    productID: productId,
    purchaseID: purchaseID,
    status: status,
    transactionDate: '0',
    verificationData: PurchaseVerificationData(
      localVerificationData: '',
      serverVerificationData: '',
      source: 'test',
    ),
  )..pendingCompletePurchase = pendingComplete;
  if (error != null) details.error = error;
  return details;
}

/// A minimal fake [ProductDetails] for tests.
ProductDetails _product(
  String id, {
  String price = r'$4.99',
  double rawPrice = 4.99,
  String currencyCode = 'USD',
}) {
  return ProductDetails(
    id: id,
    title: 'Divine Supporter',
    description: 'Keep Divine running',
    price: price,
    rawPrice: rawPrice,
    currencyCode: currencyCode,
  );
}

/// Stands in for the store's localized price string, which the app shows as
/// given and never computes.
const _storePrice = 'localized-store-price';

/// A Divine Confirmation product as the store would describe it.
ProductDetails _confirmationProduct() {
  return ProductDetails(
    id: confirmationProductIds.single,
    title: 'Divine Confirmation',
    description: 'Link accounts by signing in',
    price: _storePrice,
    rawPrice: 0,
    currencyCode: 'XXX',
  );
}

/// Confirmation as StoreKit 2 describes it, renewing every [value] [unit]s.
ProductDetails _appStoreConfirmation(
  int value,
  SK2SubscriptionPeriodUnit unit,
) {
  return AppStoreProduct2Details.fromSK2Product(
    SK2Product(
      id: confirmationProductIds.single,
      displayName: 'Divine Confirmation',
      displayPrice: _storePrice,
      description: 'Link accounts by signing in',
      price: 0,
      type: SK2ProductType.autoRenewable,
      priceLocale: SK2PriceLocale(currencyCode: 'XXX', currencySymbol: ''),
      subscription: SK2SubscriptionInfo(
        subscriptionGroupID: 'confirmation',
        promotionalOffers: const [],
        subscriptionPeriod: SK2SubscriptionPeriod(value: value, unit: unit),
      ),
    ),
  );
}

/// Confirmation as Google Play describes one offer, with a pricing phase per
/// ISO 8601 period in [periods], in order.
ProductDetails _playConfirmation(List<String> periods) {
  return GooglePlayProductDetails.fromProductDetails(
    ProductDetailsWrapper(
      description: 'Link accounts by signing in',
      name: 'Divine Confirmation',
      productId: confirmationProductIds.single,
      productType: ProductType.subs,
      title: 'Divine Confirmation (Divine)',
      subscriptionOfferDetails: [
        SubscriptionOfferDetailsWrapper(
          basePlanId: 'base',
          offerTags: const [],
          offerIdToken: 'offer-token',
          pricingPhases: [
            for (final period in periods)
              PricingPhaseWrapper(
                billingCycleCount: 0,
                billingPeriod: period,
                formattedPrice: _storePrice,
                priceAmountMicros: 0,
                priceCurrencyCode: 'XXX',
                recurrenceMode: RecurrenceMode.infiniteRecurring,
              ),
          ],
        ),
      ],
    ),
  ).single;
}

/// What both store plugins return when a product query fails.
ProductDetailsResponse _failedQuery() => ProductDetailsResponse(
  productDetails: const [],
  notFoundIDs: const ['divine.supporter.monthly'],
  error: IAPError(source: 'test', code: 'error', message: 'Query failed.'),
);

void main() {
  late _MockInAppPurchase store;
  late InAppPurchaseValidator validator;

  setUpAll(() {
    registerFallbackValue(_FakePurchaseParam());
    registerFallbackValue(_FakePurchaseDetails());
  });

  setUp(() {
    store = _MockInAppPurchase();
    validator = InAppPurchaseValidator(
      store: store,
      productIds: const {'divine.supporter.monthly'},
    );
  });

  tearDown(() {
    validator.dispose();
  });

  group('supporterProducts', () {
    test('covers every plan Divine sells with its billing period', () {
      expect(
        supporterProducts,
        equals(<String, SupporterBillingPeriod>{
          'divine.supporter.monthly': SupporterBillingPeriod.monthly,
          'divine.supporter.annual': SupporterBillingPeriod.annual,
          'divine.supporter.founding.annual': SupporterBillingPeriod.annual,
        }),
      );
    });

    test('supporterProductIds lists the same plans in display order', () {
      expect(
        supporterProductIds.toList(),
        equals(<String>[
          'divine.supporter.annual',
          'divine.supporter.founding.annual',
          'divine.supporter.monthly',
        ]),
      );
    });
  });

  group('confirmationProductIds', () {
    test('are separate from the supporter plans', () {
      expect(confirmationProductIds, isNotEmpty);
      expect(confirmationProductIds.intersection(supporterProductIds), isEmpty);
    });
  });

  group(InAppPurchaseValidator, () {
    test('isAvailable delegates to the store', () async {
      when(store.isAvailable).thenAnswer((_) async => true);
      expect(await validator.isAvailable, isTrue);

      when(store.isAvailable).thenAnswer((_) async => false);
      expect(await validator.isAvailable, isFalse);
    });

    group('fetchProducts', () {
      test('throws StoreUnavailableException when store unavailable', () async {
        when(store.isAvailable).thenAnswer((_) async => false);
        await expectLater(
          validator.fetchProducts(),
          throwsA(isA<StoreUnavailableException>()),
        );
      });

      test('maps ProductDetails to SupporterTier', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [_product('divine.supporter.monthly')],
            notFoundIDs: [],
          ),
        );
        final tiers = await validator.fetchProducts();
        expect(tiers, hasLength(1));
        expect(tiers.single.productId, 'divine.supporter.monthly');
        expect(tiers.single.title, 'Divine Supporter');
        expect(tiers.single.price, r'$4.99');
        expect(tiers.single.currencyCode, 'USD');
      });

      test('names a Google Play tier without the app-name suffix', () async {
        final product = GooglePlayProductDetails.fromProductDetails(
          const ProductDetailsWrapper(
            description: 'Keep Divine running',
            name: 'Divine Supporter',
            oneTimePurchaseOfferDetails: OneTimePurchaseOfferDetailsWrapper(
              formattedPrice: 'CHF 5.70',
              priceAmountMicros: 5700000,
              priceCurrencyCode: 'CHF',
            ),
            productId: 'divine.supporter.monthly',
            productType: ProductType.inapp,
            title: 'Divine Supporter (Divine)',
          ),
        ).single;
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [product],
            notFoundIDs: [],
          ),
        );

        final tiers = await validator.fetchProducts();

        expect(tiers.single.title, 'Divine Supporter');
      });

      test('shows only the first offer that checkout can buy', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [
              _product('divine.supporter.monthly'),
              _product('divine.supporter.monthly', price: r'$1.99'),
            ],
            notFoundIDs: [],
          ),
        );

        final tiers = await validator.fetchProducts();

        expect(tiers.single.price, r'$4.99');
      });

      test('uses the Play subscription renewal price after a trial', () async {
        final product = GooglePlayProductDetails.fromProductDetails(
          const ProductDetailsWrapper(
            description: 'Keep Divine running',
            name: 'Divine Supporter',
            productId: 'divine.supporter.monthly',
            productType: ProductType.subs,
            title: 'Divine Supporter (Divine)',
            subscriptionOfferDetails: [
              SubscriptionOfferDetailsWrapper(
                basePlanId: 'monthly',
                offerId: 'trial',
                offerTags: [],
                offerIdToken: 'trial-offer',
                pricingPhases: [
                  PricingPhaseWrapper(
                    billingCycleCount: 1,
                    billingPeriod: 'P7D',
                    formattedPrice: 'Free',
                    priceAmountMicros: 0,
                    priceCurrencyCode: 'CHF',
                    recurrenceMode: RecurrenceMode.finiteRecurring,
                  ),
                  PricingPhaseWrapper(
                    billingCycleCount: 0,
                    billingPeriod: 'P1M',
                    formattedPrice: 'CHF 5.70',
                    priceAmountMicros: 5700000,
                    priceCurrencyCode: 'CHF',
                    recurrenceMode: RecurrenceMode.infiniteRecurring,
                  ),
                ],
              ),
            ],
          ),
        ).single;
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [product],
            notFoundIDs: [],
          ),
        );

        final tier = (await validator.fetchProducts()).single;

        expect(tier.price, 'CHF 5.70');
        expect(tier.amount, 5.70);
        expect(tier.currencyCode, 'CHF');
      });

      test('gives no amount when a Play offer never renews', () async {
        final product = GooglePlayProductDetails.fromProductDetails(
          const ProductDetailsWrapper(
            description: 'Keep Divine running',
            name: 'Divine Supporter',
            productId: 'divine.supporter.annual',
            productType: ProductType.subs,
            title: 'Divine Supporter (Divine)',
            subscriptionOfferDetails: [
              SubscriptionOfferDetailsWrapper(
                basePlanId: 'annual-prepaid',
                offerTags: [],
                offerIdToken: 'prepaid-offer',
                pricingPhases: [
                  PricingPhaseWrapper(
                    billingCycleCount: 1,
                    billingPeriod: 'P1Y',
                    formattedPrice: 'CHF 57.00',
                    priceAmountMicros: 57000000,
                    priceCurrencyCode: 'CHF',
                    recurrenceMode: RecurrenceMode.finiteRecurring,
                  ),
                ],
              ),
            ],
          ),
        ).single;
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [product],
            notFoundIDs: [],
          ),
        );

        final tier = (await validator.fetchProducts()).single;

        expect(tier.price, product.price);
        expect(tier.amount, isNull);
        expect(tier.currencyCode, 'CHF');
      });

      test('returns empty when no products found', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: const [],
            notFoundIDs: ['divine.supporter.monthly'],
          ),
        );
        expect(await validator.fetchProducts(), isEmpty);
      });

      test('throws StoreUnavailableException when the query fails', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(
          () => store.queryProductDetails(any()),
        ).thenAnswer((_) async => _failedQuery());

        await expectLater(
          validator.fetchProducts(),
          throwsA(isA<StoreUnavailableException>()),
        );
      });

      test('keeps declaration order and tags each billing period', () async {
        validator.dispose();
        validator = InAppPurchaseValidator(store: store);
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [
              _product('divine.supporter.founding.annual'),
              _product('divine.supporter.monthly'),
              _product('divine.supporter.annual'),
            ],
            notFoundIDs: [],
          ),
        );
        final tiers = await validator.fetchProducts();
        expect(
          tiers.map((tier) => tier.productId).toList(),
          equals(<String>[
            'divine.supporter.annual',
            'divine.supporter.founding.annual',
            'divine.supporter.monthly',
          ]),
        );
        expect(
          tiers.map((tier) => tier.billingPeriod).toList(),
          equals(<SupporterBillingPeriod>[
            SupporterBillingPeriod.annual,
            SupporterBillingPeriod.annual,
            SupporterBillingPeriod.monthly,
          ]),
        );
      });

      test('leaves the billing period unset for an unknown product', () async {
        validator.dispose();
        validator = InAppPurchaseValidator(
          store: store,
          productIds: const {'divine.supporter.unknown'},
        );
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [_product('divine.supporter.unknown')],
            notFoundIDs: [],
          ),
        );
        final tiers = await validator.fetchProducts();
        expect(tiers.single.billingPeriod, isNull);
      });

      test('never asks the store for Divine Confirmation', () async {
        validator.dispose();
        validator = InAppPurchaseValidator(store: store);
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async =>
              ProductDetailsResponse(productDetails: const [], notFoundIDs: []),
        );

        await validator.fetchProducts();

        final asked =
            verify(
                  () => store.queryProductDetails(captureAny()),
                ).captured.single
                as Set<String>;
        expect(asked, equals(supporterProductIds));
        expect(asked.intersection(confirmationProductIds), isEmpty);
      });
    });

    group('fetchConfirmationProducts', () {
      test('throws StoreUnavailableException when store unavailable', () async {
        when(store.isAvailable).thenAnswer((_) async => false);
        await expectLater(
          validator.fetchConfirmationProducts(),
          throwsA(isA<StoreUnavailableException>()),
        );
      });

      test('asks the store for Confirmation only and keeps its localized '
          'price', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [_confirmationProduct()],
            notFoundIDs: [],
          ),
        );

        final products = await validator.fetchConfirmationProducts();

        final asked =
            verify(
                  () => store.queryProductDetails(captureAny()),
                ).captured.single
                as Set<String>;
        expect(asked, equals(confirmationProductIds));
        expect(products.single.productId, confirmationProductIds.single);
        expect(products.single.title, 'Divine Confirmation');
        expect(products.single.price, _storePrice);
      });

      Future<SupporterBillingPeriod?> periodOf(ProductDetails product) async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [product],
            notFoundIDs: [],
          ),
        );
        final products = await validator.fetchConfirmationProducts();
        return products.single.billingPeriod;
      }

      test('names no billing period the store does not report', () async {
        expect(await periodOf(_confirmationProduct()), isNull);
      });

      test('reads a yearly App Store period', () async {
        expect(
          await periodOf(
            _appStoreConfirmation(1, SK2SubscriptionPeriodUnit.year),
          ),
          SupporterBillingPeriod.annual,
        );
      });

      test('reads a monthly App Store period', () async {
        expect(
          await periodOf(
            _appStoreConfirmation(1, SK2SubscriptionPeriodUnit.month),
          ),
          SupporterBillingPeriod.monthly,
        );
      });

      test(
        'names no App Store period that is neither a month nor a year',
        () async {
          expect(
            await periodOf(
              _appStoreConfirmation(6, SK2SubscriptionPeriodUnit.month),
            ),
            isNull,
          );
        },
      );

      test('reads the Google Play base plan period', () async {
        expect(
          await periodOf(_playConfirmation(const ['P1Y'])),
          SupporterBillingPeriod.annual,
        );
      });

      test('reads the Google Play renewal period behind an introductory '
          'phase', () async {
        // The price shown is the renewal phase's, so its period fits it.
        expect(
          await periodOf(_playConfirmation(const ['P1M', 'P1Y'])),
          SupporterBillingPeriod.annual,
        );
      });

      test('throws StoreUnavailableException when the query fails', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(
          () => store.queryProductDetails(any()),
        ).thenAnswer((_) async => _failedQuery());

        await expectLater(
          validator.fetchConfirmationProducts(),
          throwsA(isA<StoreUnavailableException>()),
        );
      });

      test('is empty while the store has no Confirmation product', () async {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: const [],
            notFoundIDs: confirmationProductIds.toList(),
          ),
        );

        expect(await validator.fetchConfirmationProducts(), isEmpty);
      });
    });

    group('purchase', () {
      List<GooglePlayProductDetails> playOffers(
        List<(String, String, int)> offers,
      ) => GooglePlayProductDetails.fromProductDetails(
        ProductDetailsWrapper(
          description: 'Keep Divine running',
          name: 'Divine Supporter',
          productId: 'divine.supporter.monthly',
          productType: ProductType.subs,
          title: 'Divine Supporter',
          subscriptionOfferDetails: [
            for (final (id, token, price) in offers)
              SubscriptionOfferDetailsWrapper(
                basePlanId: id,
                offerTags: const [],
                offerIdToken: token,
                pricingPhases: [
                  PricingPhaseWrapper(
                    billingCycleCount: 0,
                    billingPeriod: 'P1M',
                    formattedPrice: 'USD ${price / 1000000}',
                    priceAmountMicros: price,
                    priceCurrencyCode: 'USD',
                    recurrenceMode: RecurrenceMode.infiniteRecurring,
                  ),
                ],
              ),
          ],
        ),
      );

      setUp(() {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(
          () => store.purchaseStream,
        ).thenAnswer((_) => const Stream<List<PurchaseDetails>>.empty());
      });

      test(
        'uses the fresh token for the quoted offer after reordering',
        () async {
          var offers = playOffers([
            ('monthly', 'old', 4990000),
            ('alternative', 'different', 6990000),
          ]);
          when(() => store.queryProductDetails(any())).thenAnswer(
            (_) async =>
                ProductDetailsResponse(productDetails: offers, notFoundIDs: []),
          );
          when(
            () => store.buyNonConsumable(
              purchaseParam: any(named: 'purchaseParam'),
            ),
          ).thenAnswer((_) async => false);

          final quote = (await validator.fetchProducts()).single;
          offers = playOffers([
            ('alternative', 'different', 6990000),
            ('monthly', 'fresh', 4990000),
          ]);

          await expectLater(
            validator.purchase(quote.productId, quotedTier: quote),
            throwsA(isA<PurchaseFailedException>()),
          );

          final param =
              verify(
                    () => store.buyNonConsumable(
                      purchaseParam: captureAny(named: 'purchaseParam'),
                    ),
                  ).captured.single
                  as PurchaseParam;
          final selected = param.productDetails as GooglePlayProductDetails;
          expect(selected.offerToken, 'fresh');
        },
      );

      test('refuses a quote for a different product', () async {
        const annual = SupporterTier(
          productId: 'divine.supporter.annual',
          title: 'Divine Supporter',
          price: r'$49.99',
        );

        await expectLater(
          validator.purchase('divine.supporter.monthly', quotedTier: annual),
          throwsA(isA<AssertionError>()),
        );
        verifyNever(store.isAvailable);
      });

      test('asks whether the store may open after its last wait, and '
          'opens nothing on a no', () async {
        var queried = false;
        when(() => store.queryProductDetails(any())).thenAnswer((_) async {
          queried = true;
          return ProductDetailsResponse(
            productDetails: [_product('divine.supporter.monthly')],
            notFoundIDs: [],
          );
        });
        bool? askedAfterQuery;

        await expectLater(
          validator.purchase(
            'divine.supporter.monthly',
            canOpenStore: () {
              askedAfterQuery = queried;
              return false;
            },
          ),
          throwsA(
            isA<PurchaseFailedException>().having(
              (error) => error.responseCode,
              'responseCode',
              'cancelled',
            ),
          ),
        );

        expect(askedAfterQuery, isTrue);
        verifyNever(
          () => store.buyNonConsumable(
            purchaseParam: any(named: 'purchaseParam'),
          ),
        );
      });

      test('does not open checkout if the quoted pricing changed', () async {
        var offers = playOffers([('monthly', 'old', 4990000)]);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async =>
              ProductDetailsResponse(productDetails: offers, notFoundIDs: []),
        );

        final quote = (await validator.fetchProducts()).single;
        offers = playOffers([('monthly', 'fresh', 5990000)]);

        await expectLater(
          validator.purchase(quote.productId, quotedTier: quote),
          throwsA(isA<StoreOfferChangedException>()),
        );
        verifyNever(
          () => store.buyNonConsumable(
            purchaseParam: any(named: 'purchaseParam'),
          ),
        );
      });

      group('with a quoted tier', () {
        late ProductDetailsResponse response;

        ProductDetailsResponse found(ProductDetails product) =>
            ProductDetailsResponse(
              productDetails: [product],
              notFoundIDs: const [],
            );

        /// Quotes [quoted], then buys it once the store answers [fresh].
        Future<SupporterEntitlement> buyAfterChange({
          required ProductDetails quoted,
          required ProductDetailsResponse fresh,
        }) async {
          response = found(quoted);
          final quote = (await validator.fetchProducts()).single;
          response = fresh;
          return validator.purchase(quote.productId, quotedTier: quote);
        }

        void verifyCheckoutNeverOpened() => verifyNever(
          () => store.buyNonConsumable(
            purchaseParam: any(named: 'purchaseParam'),
          ),
        );

        ProductDetails introOffer(
          PricingPhaseWrapper opening, {
          String token = 'old',
        }) => GooglePlayProductDetails.fromProductDetails(
          ProductDetailsWrapper(
            description: 'Keep Divine running',
            name: 'Divine Supporter',
            productId: 'divine.supporter.monthly',
            productType: ProductType.subs,
            title: 'Divine Supporter',
            subscriptionOfferDetails: [
              SubscriptionOfferDetailsWrapper(
                basePlanId: 'monthly',
                offerId: 'intro',
                offerTags: const [],
                offerIdToken: token,
                pricingPhases: [
                  opening,
                  const PricingPhaseWrapper(
                    billingCycleCount: 0,
                    billingPeriod: 'P1M',
                    formattedPrice: r'$4.99',
                    priceAmountMicros: 4990000,
                    priceCurrencyCode: 'USD',
                    recurrenceMode: RecurrenceMode.infiniteRecurring,
                  ),
                ],
              ),
            ],
          ),
        ).single;

        PricingPhaseWrapper opening({
          int micros = 990000,
          String period = 'P1M',
          int cycles = 3,
        }) => PricingPhaseWrapper(
          billingCycleCount: cycles,
          billingPeriod: period,
          formattedPrice: 'USD ${micros / 1000000}',
          priceAmountMicros: micros,
          priceCurrencyCode: 'USD',
          recurrenceMode: RecurrenceMode.finiteRecurring,
        );

        setUp(() {
          when(
            () => store.queryProductDetails(any()),
          ).thenAnswer((_) async => response);
          when(
            () => store.buyNonConsumable(
              purchaseParam: any(named: 'purchaseParam'),
            ),
          ).thenAnswer((_) async => false);
        });

        test('opens checkout when a StoreKit plan is unchanged', () async {
          final product = _product('divine.supporter.monthly');

          await expectLater(
            buyAfterChange(quoted: product, fresh: found(product)),
            throwsA(isA<PurchaseFailedException>()),
          );

          verify(
            () => store.buyNonConsumable(
              purchaseParam: any(named: 'purchaseParam'),
            ),
          ).called(1);
        });

        for (final (name, changed) in [
          (
            'price',
            _product(
              'divine.supporter.monthly',
              price: r'$5.99',
              rawPrice: 5.99,
            ),
          ),
          (
            'formatted price alone',
            _product('divine.supporter.monthly', price: r'US$4.99'),
          ),
          (
            'currency',
            _product('divine.supporter.monthly', currencyCode: 'CAD'),
          ),
        ]) {
          test('refuses checkout when the StoreKit $name changed', () async {
            await expectLater(
              buyAfterChange(
                quoted: _product('divine.supporter.monthly'),
                fresh: found(changed),
              ),
              throwsA(isA<StoreOfferChangedException>()),
            );
            verifyCheckoutNeverOpened();
          });
        }

        test('refuses checkout when the store returns no details', () async {
          await expectLater(
            buyAfterChange(
              quoted: _product('divine.supporter.monthly'),
              fresh: ProductDetailsResponse(
                productDetails: const [],
                notFoundIDs: const ['divine.supporter.monthly'],
              ),
            ),
            throwsA(isA<StoreProductNotFoundException>()),
          );
          verifyCheckoutNeverOpened();
        });

        test(
          'reports a failed query as a purchase that never started',
          () async {
            await expectLater(
              buyAfterChange(
                quoted: _product('divine.supporter.monthly'),
                fresh: _failedQuery(),
              ),
              throwsA(
                isA<PurchaseFailedException>().having(
                  (error) => error.responseCode,
                  'responseCode',
                  'not_started',
                ),
              ),
            );
            verifyCheckoutNeverOpened();
          },
        );

        test('opens checkout when only the Play offer token changed', () async {
          await expectLater(
            buyAfterChange(
              quoted: introOffer(opening()),
              fresh: found(introOffer(opening(), token: 'fresh')),
            ),
            throwsA(isA<PurchaseFailedException>()),
          );

          final param =
              verify(
                    () => store.buyNonConsumable(
                      purchaseParam: captureAny(named: 'purchaseParam'),
                    ),
                  ).captured.single
                  as PurchaseParam;
          final bought = param.productDetails as GooglePlayProductDetails;
          expect(bought.offerToken, 'fresh');
        });

        for (final (name, changed) in [
          ('price', opening(micros: 1990000)),
          ('period', opening(period: 'P1W')),
          ('length', opening(cycles: 1)),
        ]) {
          test('refuses checkout when the Play opening $name changed '
              'and the renewal did not', () async {
            await expectLater(
              buyAfterChange(
                quoted: introOffer(opening()),
                fresh: found(introOffer(changed)),
              ),
              throwsA(isA<StoreOfferChangedException>()),
            );
            verifyCheckoutNeverOpened();
          });
        }
      });

      void stubStoreRefusesPurchase(PlatformException refusal) {
        when(store.isAvailable).thenAnswer((_) async => true);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [_product('divine.supporter.monthly')],
            notFoundIDs: const [],
          ),
        );
        when(
          () => store.purchaseStream,
        ).thenAnswer((_) => const Stream<List<PurchaseDetails>>.empty());
        when(
          () => store.buyNonConsumable(
            purchaseParam: any(named: 'purchaseParam'),
          ),
        ).thenAnswer((_) async => throw refusal);
      }

      test('throws StoreUnavailableException when store unavailable', () async {
        when(store.isAvailable).thenAnswer((_) async => false);
        await expectLater(
          validator.purchase('divine.supporter.monthly'),
          throwsA(isA<StoreUnavailableException>()),
        );
      });

      test(
        'throws PurchasePendingException when the store still holds an '
        'unfinished purchase of the plan',
        () async {
          stubStoreRefusesPurchase(
            PlatformException(
              code: 'storekit_duplicate_product_object',
              message:
                  'There is a pending transaction for the same product '
                  'identifier.',
              details: 'divine.supporter.monthly',
            ),
          );
          await expectLater(
            validator.purchase('divine.supporter.monthly'),
            throwsA(isA<PurchasePendingException>()),
          );
        },
      );

      test(
        'throws PurchaseFailedException with the store code when the store '
        'purchase call throws',
        () async {
          stubStoreRefusesPurchase(
            PlatformException(code: 'storekit2_failed_to_fetch_product'),
          );
          await expectLater(
            validator.purchase('divine.supporter.monthly'),
            throwsA(
              isA<PurchaseFailedException>().having(
                (error) => error.responseCode,
                'responseCode',
                'storekit2_failed_to_fetch_product',
              ),
            ),
          );
        },
      );

      test(
        'throws PurchaseFailedException when store fails to start',
        () async {
          when(store.isAvailable).thenAnswer((_) async => true);
          when(() => store.queryProductDetails(any())).thenAnswer(
            (_) async => ProductDetailsResponse(
              productDetails: [_product('divine.supporter.monthly')],
              notFoundIDs: const [],
            ),
          );
          when(
            () => store.buyNonConsumable(
              purchaseParam: any(named: 'purchaseParam'),
            ),
          ).thenAnswer((_) async => false);
          when(
            () => store.purchaseStream,
          ).thenAnswer((_) => const Stream<List<PurchaseDetails>>.empty());
          await expectLater(
            validator.purchase('divine.supporter.monthly'),
            throwsA(
              isA<PurchaseFailedException>().having(
                (error) => error.responseCode,
                'responseCode',
                'not_started',
              ),
            ),
          );
        },
      );
    });

    group('purchase stream outcomes', () {
      late StreamController<List<PurchaseDetails>> streamController;

      setUp(() {
        // Broadcast so the validator's subscription and the test can both
        // listen.
        streamController = StreamController<List<PurchaseDetails>>.broadcast();
        when(store.isAvailable).thenAnswer((_) async => true);
        when(
          () => store.purchaseStream,
        ).thenAnswer((_) => streamController.stream);
        when(() => store.queryProductDetails(any())).thenAnswer(
          (_) async => ProductDetailsResponse(
            productDetails: [_product('divine.supporter.monthly')],
            notFoundIDs: const [],
          ),
        );
        when(
          () => store.buyNonConsumable(
            purchaseParam: any(named: 'purchaseParam'),
          ),
        ).thenAnswer((_) async => true);
        when(() => store.completePurchase(any())).thenAnswer((_) async {});
      });

      tearDown(() => streamController.close());

      // Flushes pending microtasks so purchase() finishes its internal awaits
      // (queryProductDetails + buyNonConsumable) before we inject a stream
      // event.
      Future<void> pumpMicrotasks({int iterations = 5}) async {
        for (var i = 0; i < iterations; i++) {
          await Future<void>.delayed(Duration.zero);
        }
      }

      test(
        'startListening exposes proof without granting entitlement',
        () async {
          validator.startListening();
          final emitted = validator.purchaseProofChanges.first;
          streamController.add([_purchase('divine.supporter.monthly')]);

          final proof = await emitted;
          expect(proof.productId, 'divine.supporter.monthly');
          expect(proof.capturedPubkey, isNull);
        },
      );

      test(
        'purchase future completes with a typed failure when the stream errors',
        () async {
          final future = validator.purchase('divine.supporter.monthly');
          await pumpMicrotasks();
          streamController.addError(StateError('store stream failed'));

          await expectLater(future, throwsA(isA<PurchaseFailedException>()));
        },
      );

      test('purchased status resolves proof-only result', () async {
        final future = validator.purchase('divine.supporter.monthly');
        final proofFuture = validator.purchaseProofChanges.first;
        await pumpMicrotasks();
        streamController.add([
          _purchase(
            'divine.supporter.monthly',
            pendingComplete: true,
          ),
        ]);
        final result = await future.timeout(const Duration(seconds: 1));
        expect(result, SupporterEntitlement.inactive);
        final proof = await proofFuture;
        await validator.completePurchase(proof);
        verify(() => store.completePurchase(any())).called(1);
      });

      test('restored status resolves proof-only result', () async {
        final future = validator.purchase('divine.supporter.monthly');
        await pumpMicrotasks();
        streamController.add([
          _purchase(
            'divine.supporter.monthly',
            status: PurchaseStatus.restored,
          ),
        ]);
        final result = await future.timeout(const Duration(seconds: 1));
        expect(result, SupporterEntitlement.inactive);
      });

      test(
        'a purchase the store refused does not claim later deliveries of '
        'the plan',
        () async {
          when(
            () => store.buyNonConsumable(
              purchaseParam: any(named: 'purchaseParam'),
            ),
          ).thenAnswer(
            (_) async => throw PlatformException(
              code: 'storekit_duplicate_product_object',
            ),
          );
          final lifecycle = <EntitlementLifecycleChange>[];
          validator.lifecycleChanges.listen(lifecycle.add);
          await expectLater(
            validator.purchase(
              'divine.supporter.monthly',
              capturedPubkey: 'captured-pubkey',
            ),
            throwsException,
          );

          final proofFuture = validator.purchaseProofChanges.first;
          streamController.add([_purchase('divine.supporter.monthly')]);
          final proof = await proofFuture;

          expect(proof.capturedPubkey, isNull);
          expect(lifecycle, isEmpty);
        },
      );

      test('error status rejects with PurchaseFailedException', () async {
        final future = validator.purchase('divine.supporter.monthly');
        await pumpMicrotasks();
        streamController.add([
          _purchase('divine.supporter.monthly', status: PurchaseStatus.error),
        ]);
        await expectLater(future, throwsA(isA<PurchaseFailedException>()));
      });

      test(
        'Play billing unavailable rejects with StoreUnavailableException',
        () async {
          // Google Play reports a build it did not install (Zapstore, a GitHub
          // APK) this way. It is not a purchase the store can later deliver.
          final future = validator.purchase('divine.supporter.monthly');
          await pumpMicrotasks();
          streamController.add([
            _purchase(
              '',
              status: PurchaseStatus.error,
              error: IAPError(
                source: 'google_play',
                code: 'purchase_error',
                message: 'BillingResponse.billingUnavailable',
              ),
            ),
          ]);
          await expectLater(future, throwsA(isA<StoreUnavailableException>()));
        },
      );

      test('canceled status rejects with PurchaseFailedException', () async {
        final future = validator.purchase('divine.supporter.monthly');
        await pumpMicrotasks();
        streamController.add([
          _purchase(
            'divine.supporter.monthly',
            status: PurchaseStatus.canceled,
          ),
        ]);
        await expectLater(
          future,
          throwsA(
            isA<PurchaseFailedException>().having(
              (error) => error.responseCode,
              'responseCode',
              'cancelled',
            ),
          ),
        );
      });

      test(
        'a Google Play cancel without a product id ends the purchase in '
        'flight',
        () async {
          final future = validator.purchase('divine.supporter.monthly');
          await pumpMicrotasks();
          streamController.add([
            _purchase('', status: PurchaseStatus.canceled),
          ]);

          await expectLater(
            future.timeout(const Duration(seconds: 1)),
            throwsA(
              isA<PurchaseFailedException>().having(
                (error) => error.responseCode,
                'responseCode',
                'cancelled',
              ),
            ),
          );
        },
      );

      test(
        'a Google Play failure without a product id fails the purchase in '
        'flight',
        () async {
          final future = validator.purchase('divine.supporter.monthly');
          await pumpMicrotasks();
          streamController.add([_purchase('', status: PurchaseStatus.error)]);

          await expectLater(
            future.timeout(const Duration(seconds: 1)),
            throwsA(isA<PurchaseFailedException>()),
          );
        },
      );

      test(
        'pending status keeps the purchase unresolved until purchased',
        () async {
          final future = validator.purchase('divine.supporter.monthly');
          await pumpMicrotasks();
          streamController.add([
            _purchase(
              'divine.supporter.monthly',
              status: PurchaseStatus.pending,
            ),
          ]);
          await pumpMicrotasks();
          // Then resolve with a purchased event.
          streamController.add([
            _purchase('divine.supporter.monthly'),
          ]);
          final result = await future.timeout(const Duration(seconds: 1));
          expect(result, SupporterEntitlement.inactive);
        },
      );

      test('store events do not emit an unverified entitlement', () async {
        final emitted = <SupporterEntitlement>[];
        validator.entitlementChanges.listen(emitted.add);

        final future = validator.purchase('divine.supporter.monthly');
        await pumpMicrotasks();
        streamController.add([
          _purchase('divine.supporter.monthly'),
        ]);
        await future.timeout(const Duration(seconds: 1));

        streamController.add([
          _purchase(
            'divine.supporter.monthly',
            status: PurchaseStatus.pending,
          ),
        ]);
        await pumpMicrotasks();

        expect(emitted, isEmpty);
      });

      test(
        'passive renewal delivers proof without interactive progress',
        () async {
          final lifecycle = <EntitlementLifecycleChange>[];
          validator.lifecycleChanges.listen(lifecycle.add);
          validator.startListening();
          final proofFuture = validator.purchaseProofChanges.first;
          streamController.add([
            _purchase('divine.supporter.monthly', purchaseID: 'renewal-123'),
          ]);
          final proof = await proofFuture;
          expect(proof.transactionId, 'renewal-123');
          expect(proof.capturedPubkey, isNull);
          expect(lifecycle, isEmpty);
        },
      );

      test('an attempt that ended early does not lose a newer one', () async {
        final firstQuery = Completer<ProductDetailsResponse>();
        final response = ProductDetailsResponse(
          productDetails: [_product('divine.supporter.monthly')],
          notFoundIDs: [],
        );
        var queries = 0;
        when(
          () => store.queryProductDetails(any()),
        ).thenAnswer(
          (_) => queries++ == 0 ? firstQuery.future : Future.value(response),
        );
        final proofs = <SupporterPurchaseProof>[];
        validator.purchaseProofChanges.listen(proofs.add);

        final ended = expectLater(
          validator.purchase(
            'divine.supporter.monthly',
            canOpenStore: () => false,
          ),
          throwsA(isA<PurchaseFailedException>()),
        );
        await pumpMicrotasks();
        final newer = validator.purchase(
          'divine.supporter.monthly',
          capturedPubkey: 'buyer',
        );
        await pumpMicrotasks();
        firstQuery.complete(response);
        await ended;

        streamController.add([_purchase('divine.supporter.monthly')]);
        await newer.timeout(const Duration(seconds: 1));

        expect(proofs.single.capturedPubkey, 'buyer');
      });

      test('emits pending and confirming lifecycle states', () async {
        final emitted = <EntitlementLifecycleChange>[];
        validator.lifecycleChanges.listen(emitted.add);

        final future = validator.purchase('divine.supporter.monthly');
        await pumpMicrotasks();
        streamController.add([
          _purchase(
            'divine.supporter.monthly',
            status: PurchaseStatus.pending,
          ),
        ]);
        await pumpMicrotasks();
        streamController.add([
          _purchase('divine.supporter.monthly'),
        ]);
        await future.timeout(const Duration(seconds: 1));

        expect(
          emitted,
          equals([
            (
              lifecycle: EntitlementLifecycle.pending,
              productId: 'divine.supporter.monthly',
            ),
            (
              lifecycle: EntitlementLifecycle.confirming,
              productId: 'divine.supporter.monthly',
            ),
          ]),
        );
      });

      test('purchaseProofChanges emits on purchase', () async {
        final emitted = <SupporterPurchaseProof>[];
        validator.purchaseProofChanges.listen(emitted.add);
        final future = validator.purchase('divine.supporter.monthly');
        await pumpMicrotasks();
        streamController.add([
          _purchase('divine.supporter.monthly'),
        ]);
        await future.timeout(const Duration(seconds: 1));
        expect(emitted, hasLength(1));
        expect(emitted.single.productId, 'divine.supporter.monthly');
      });

      test(
        'proof attempt id includes the transaction id when present',
        () async {
          final proofFuture = validator.purchaseProofChanges.first;
          final future = validator.purchase(
            'divine.supporter.monthly',
            attemptId: 'attempt-1',
          );
          await pumpMicrotasks();
          streamController.add([
            _purchase('divine.supporter.monthly', purchaseID: 'tx-1'),
          ]);
          await future.timeout(const Duration(seconds: 1));
          final proof = await proofFuture;
          expect(
            proof.attemptId,
            startsWith('store-divine.supporter.monthly:'),
          );
        },
      );

      test(
        'restored delivery after restore uses the restore context',
        () async {
          when(() => store.restorePurchases()).thenAnswer((_) async {
            streamController.add([
              _purchase(
                'divine.supporter.monthly',
                status: PurchaseStatus.restored,
              ),
            ]);
          });
          final proofFuture = validator.purchaseProofChanges.first;
          await validator.restorePurchases(
            capturedPubkey: 'captured-pubkey',
            attemptId: 'restore-1',
          );
          final proof = await proofFuture.timeout(
            const Duration(seconds: 1),
          );
          expect(
            proof.attemptId,
            startsWith('store-divine.supporter.monthly:'),
          );
          expect(proof.capturedPubkey, 'captured-pubkey');
        },
      );

      test(
        'repeated delivery without a transaction id uses a stable proof key',
        () async {
          when(() => store.restorePurchases()).thenAnswer((_) async {});

          await validator.restorePurchases(attemptId: 'restore-1');
          final firstProof = validator.purchaseProofChanges.first;
          streamController.add([
            _purchase(
              'divine.supporter.monthly',
              status: PurchaseStatus.restored,
            ),
          ]);
          final firstAttemptId = (await firstProof).attemptId;

          await validator.restorePurchases(attemptId: 'restore-2');
          final secondProof = validator.purchaseProofChanges.first;
          streamController.add([
            _purchase(
              'divine.supporter.monthly',
              status: PurchaseStatus.restored,
            ),
          ]);

          expect(firstAttemptId, (await secondProof).attemptId);
        },
      );

      for (final (platform, expectedStore, finishesRestored) in [
        (TargetPlatform.iOS, 'apple', true),
        (TargetPlatform.macOS, 'apple', true),
        (TargetPlatform.android, 'google', false),
      ]) {
        test(
          'reports the right store identifier for purchases on $platform',
          () async {
            debugDefaultTargetPlatformOverride = platform;
            addTearDown(() => debugDefaultTargetPlatformOverride = null);
            final purchase = _purchase(
              'divine.supporter.monthly',
              purchaseID: 'purchase-123',
            );
            validator.startListening();
            final proofFuture = validator.purchaseProofChanges.first;
            streamController.add([purchase]);
            final proof = await proofFuture;

            expect(proof.store, expectedStore);
          },
        );

        test(
          'completes verified restored transactions appropriately on $platform',
          () async {
            debugDefaultTargetPlatformOverride = platform;
            addTearDown(() => debugDefaultTargetPlatformOverride = null);
            final purchase = _purchase(
              'divine.supporter.monthly',
              status: PurchaseStatus.restored,
              purchaseID: '12345',
            );
            when(
              () => store.completePurchase(purchase),
            ).thenAnswer((_) async {});
            validator.startListening();
            final proofFuture = validator.purchaseProofChanges.first;
            streamController.add([purchase]);
            final proof = await proofFuture;
            verifyNever(() => store.completePurchase(purchase));

            await validator.completePurchase(proof);
            await validator.completePurchase(proof);

            if (finishesRestored) {
              verify(() => store.completePurchase(purchase)).called(1);
            } else {
              verifyNever(() => store.completePurchase(purchase));
            }
          },
        );
      }

      test(
        'silent restore does not emit interactive lifecycle state',
        () async {
          when(() => store.restorePurchases()).thenAnswer((_) async {
            streamController.add([
              _purchase(
                'divine.supporter.monthly',
                status: PurchaseStatus.restored,
              ),
            ]);
          });
          final lifecycle = <EntitlementLifecycleChange>[];
          validator.lifecycleChanges.listen(lifecycle.add);

          final proofFuture = validator.purchaseProofChanges.first;
          await validator.restorePurchases(silent: true);
          final proof = await proofFuture;

          expect(proof.silent, isTrue);
          expect(lifecycle, isEmpty);
        },
      );

      test(
        'silent restore context does not affect later store errors',
        () async {
          when(() => store.restorePurchases()).thenAnswer((_) async {});
          await validator.restorePurchases(silent: true);
          final errorFuture = expectLater(
            validator.entitlementChanges,
            emitsError(isA<PurchaseFailedException>()),
          );

          streamController.add([
            _purchase('divine.supporter.monthly', status: PurchaseStatus.error),
          ]);

          await errorFuture;
        },
      );

      test(
        'purchase falls back to a placeholder product when the store '
        'returns no details',
        () async {
          when(() => store.queryProductDetails(any())).thenAnswer(
            (_) async => ProductDetailsResponse(
              productDetails: const [],
              notFoundIDs: ['divine.supporter.monthly'],
            ),
          );
          final future = validator.purchase('divine.supporter.monthly');
          await pumpMicrotasks();
          streamController.add([
            _purchase('divine.supporter.monthly'),
          ]);
          await future.timeout(const Duration(seconds: 1));
          final captured = verify(
            () => store.buyNonConsumable(
              purchaseParam: captureAny(named: 'purchaseParam'),
            ),
          ).captured;
          final param = captured.single as PurchaseParam;
          expect(param.productDetails.id, 'divine.supporter.monthly');
          expect(param.productDetails.price, isEmpty);
        },
      );
    });

    group('restorePurchases', () {
      test('throws StoreUnavailableException when store unavailable', () async {
        when(store.isAvailable).thenAnswer((_) async => false);
        await expectLater(
          validator.restorePurchases(),
          throwsA(isA<StoreUnavailableException>()),
        );
      });

      final storeRestoreFailures = <String, Exception>{
        'StoreKit': PlatformException(code: 'storekit2_restore_failed'),
        'Google Play': InAppPurchaseException(
          source: 'google_play',
          code: 'restore_transactions_failed',
        ),
      };
      for (final MapEntry(key: storeName, value: failure)
          in storeRestoreFailures.entries) {
        test(
          'throws RestoreFailedException when $storeName fails to restore',
          () async {
            when(store.isAvailable).thenAnswer((_) async => true);
            when(
              () => store.purchaseStream,
            ).thenAnswer((_) => const Stream<List<PurchaseDetails>>.empty());
            when(
              () => store.restorePurchases(),
            ).thenAnswer((_) async => throw failure);

            await expectLater(
              validator.restorePurchases(),
              throwsA(isA<RestoreFailedException>()),
            );
          },
        );
      }

      test(
        'resolves inactive and calls restorePurchases on the store',
        () async {
          when(store.isAvailable).thenAnswer((_) async => true);
          when(
            () => store.purchaseStream,
          ).thenAnswer((_) => const Stream<List<PurchaseDetails>>.empty());
          when(() => store.restorePurchases()).thenAnswer((_) async {});
          final result = await validator.restorePurchases();
          expect(result, equals(SupporterEntitlement.inactive));
          verify(() => store.restorePurchases()).called(1);
        },
      );
    });

    test('dispose closes the entitlement stream', () async {
      when(
        () => store.purchaseStream,
      ).thenAnswer((_) => const Stream<List<PurchaseDetails>>.empty());
      // Trigger listener subscription then dispose.
      validator.entitlementChanges.listen((_) {});
      validator.dispose();
      // Re-create to avoid tearDown double-dispose.
      validator = InAppPurchaseValidator(store: store);
    });
  });
}
