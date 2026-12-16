// ABOUTME: Tests for SupporterState's plan choice and annual savings.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/supporter/supporter_state.dart';

void main() {
  group(SupporterState, () {
    SupporterTier annual({double? amount = 49.99, String? currency = 'USD'}) =>
        SupporterTier(
          productId: 'annual',
          title: 'Annual Supporter',
          price: r'$49.99',
          amount: amount,
          currencyCode: currency,
          billingPeriod: SupporterBillingPeriod.annual,
        );
    SupporterTier monthly({double? amount = 4.99, String? currency = 'USD'}) =>
        SupporterTier(
          productId: 'monthly',
          title: 'Monthly Supporter',
          price: r'$4.99',
          amount: amount,
          currencyCode: currency,
          billingPeriod: SupporterBillingPeriod.monthly,
        );

    group('selectedTier', () {
      test('is the first plan until one is picked', () {
        final state = SupporterState(tiers: [annual(), monthly()]);
        expect(state.selectedTier, equals(annual()));
        expect(
          state.copyWith(selectedProductId: 'monthly').selectedTier,
          equals(monthly()),
        );
      });

      test('falls back when the picked plan is no longer offered', () {
        final state = SupporterState(
          tiers: [annual()],
          selectedProductId: 'monthly',
        );
        expect(state.selectedTier, equals(annual()));
      });

      test('is null without plans', () {
        expect(const SupporterState().selectedTier, isNull);
      });
    });

    group('savingsPercent', () {
      test('rounds down so it never overstates', () {
        // Twelve months cost 59.88; 49.99 is 16.5% less.
        final state = SupporterState(tiers: [annual(), monthly()]);
        expect(state.savingsPercent(annual()), equals(16));
      });

      test('does not lose a point to rounding when the saving is exact', () {
        for (final (year, percent) in [(54.0, 10), (48.0, 20)]) {
          final plan = annual(amount: year);
          final state = SupporterState(tiers: [plan, monthly(amount: 5)]);
          expect(state.savingsPercent(plan), equals(percent));
        }
      });

      test('does not overstate savings for three-decimal prices', () {
        final plan = annual(amount: 18.028, currency: 'KWD');
        final state = SupporterState(
          tiers: [
            plan,
            monthly(amount: 2.003, currency: 'KWD'),
          ],
        );
        expect(state.savingsPercent(plan), 24);
      });

      test('is null for the monthly plan', () {
        final state = SupporterState(tiers: [annual(), monthly()]);
        expect(state.savingsPercent(monthly()), isNull);
      });

      test('is null when there is nothing to compare with', () {
        for (final (plan, other) in [
          (annual(), null),
          (annual(amount: null), monthly()),
          (annual(), monthly(amount: null)),
          (annual(), monthly(amount: 0)),
          (annual(currency: 'EUR'), monthly()),
          (annual(currency: null), monthly(currency: null)),
          // A free first year is an offer, not the plan's price.
          (annual(amount: 0), monthly()),
        ]) {
          final state = SupporterState(tiers: [plan, ?other]);
          expect(state.savingsPercent(plan), isNull);
        }
      });

      test('is null when a year costs no less than twelve months', () {
        final plan = annual(amount: 59.88);
        final state = SupporterState(tiers: [plan, monthly()]);
        expect(state.savingsPercent(plan), isNull);
      });
    });
  });
}
