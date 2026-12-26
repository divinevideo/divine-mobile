// ABOUTME: Tests for SupporterTier, the store-backed supporter offer model.

import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  group(SupporterTier, () {
    const annual = SupporterTier(
      productId: 'divine.supporter.annual',
      title: 'Annual Supporter',
      price: r'$69.99',
      currencyCode: 'USD',
      billingPeriod: SupporterBillingPeriod.annual,
    );

    test('refuses a numeric price without its currency', () {
      SupporterTier priced(String? currencyCode) => SupporterTier(
        productId: 'divine.supporter.annual',
        title: 'Annual Supporter',
        price: r'$69.99',
        amount: 69.99,
        currencyCode: currencyCode,
      );

      expect(() => priced(null), throwsA(isA<AssertionError>()));
      expect(priced('USD').currencyCode, 'USD');
    });

    group('toJson', () {
      test('names the billing period when it is known', () {
        expect(annual.toJson()['billingPeriod'], equals('annual'));
      });

      test('carries the numeric price only when the store gave one', () {
        const priced = SupporterTier(
          productId: 'divine.supporter.annual',
          title: 'Annual Supporter',
          price: r'$69.99',
          amount: 69.99,
          currencyCode: 'USD',
        );
        expect(priced.toJson()['amount'], equals(69.99));
        expect(annual.toJson(), isNot(contains('amount')));
      });

      test('omits the billing period when it is unknown', () {
        const tier = SupporterTier(
          productId: 'divine.supporter.unknown',
          title: 'Supporter',
          price: r'$1.00',
        );
        expect(tier.toJson(), isNot(contains('billingPeriod')));
      });
    });

    test('names the price and Play offer in toString', () {
      const tier = SupporterTier(
        productId: 'divine.supporter.annual',
        title: 'Annual Supporter',
        price: r'$69.99',
        amount: 69.99,
        currencyCode: 'USD',
        playOffer: SupporterPlayOffer(
          basePlanId: 'annual',
          pricingPhases: [],
        ),
      );
      expect(
        tier.toString(),
        allOf(
          contains('amount: 69.99'),
          contains('currencyCode: USD'),
          contains('basePlanId: annual'),
        ),
      );
    });

    group('equality', () {
      test('differs by numeric price alone', () {
        const priced = SupporterTier(
          productId: 'divine.supporter.annual',
          title: 'Annual Supporter',
          price: r'$69.99',
          amount: 69.99,
          currencyCode: 'USD',
          billingPeriod: SupporterBillingPeriod.annual,
        );
        expect(annual, isNot(equals(priced)));
      });

      test('differs by Play offer alone', () {
        const offered = SupporterTier(
          productId: 'divine.supporter.annual',
          title: 'Annual Supporter',
          price: r'$69.99',
          currencyCode: 'USD',
          billingPeriod: SupporterBillingPeriod.annual,
          playOffer: SupporterPlayOffer(
            basePlanId: 'annual',
            pricingPhases: [],
          ),
        );
        expect(annual, isNot(equals(offered)));
        expect(annual.hashCode, isNot(equals(offered.hashCode)));
      });

      test('differs by billing period alone', () {
        const monthly = SupporterTier(
          productId: 'divine.supporter.annual',
          title: 'Annual Supporter',
          price: r'$69.99',
          currencyCode: 'USD',
          billingPeriod: SupporterBillingPeriod.monthly,
        );
        expect(annual, isNot(equals(monthly)));
        expect(annual.hashCode, isNot(equals(monthly.hashCode)));
      });
    });
  });

  group(SupporterPlayOffer, () {
    SupporterPlayOffer offer({int openingMicros = 0, String? offerId}) =>
        SupporterPlayOffer(
          basePlanId: 'monthly',
          offerId: offerId,
          pricingPhases: [
            (
              priceAmountMicros: openingMicros,
              currencyCode: 'USD',
              billingPeriod: 'P7D',
              billingCycleCount: 1,
              recurrenceMode: 'finiteRecurring',
            ),
          ],
        );

    test('equals another offer with the same pricing phases', () {
      expect(offer(), equals(offer()));
      expect(offer().hashCode, equals(offer().hashCode));
    });

    test('differs by a pricing phase alone', () {
      expect(offer(), isNot(equals(offer(openingMicros: 990000))));
    });

    test('differs by offer id alone', () {
      expect(offer(), isNot(equals(offer(offerId: 'trial'))));
    });
  });
}
