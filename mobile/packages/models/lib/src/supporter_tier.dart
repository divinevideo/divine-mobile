// ABOUTME: Typed model describing a Divine supporter subscription tier.
// ABOUTME: Maps an in-app purchase product to a human-readable support offer.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// How often a supporter subscription renews.
enum SupporterBillingPeriod {
  /// Renews every month.
  monthly,

  /// Renews every year.
  annual,
}

/// One step of what a Play offer charges, such as a trial, an introductory
/// price or the renewal.
typedef SupporterPlayPricingPhase = ({
  int priceAmountMicros,
  String currencyCode,
  String billingPeriod,
  int billingCycleCount,
  String recurrenceMode,
});

/// The identity and full pricing of a Play subscription offer.
///
/// It leaves out Play's offer token, which changes between queries while the
/// offer stays the same.
class SupporterPlayOffer extends Equatable {
  /// Creates a [SupporterPlayOffer].
  const SupporterPlayOffer({
    required this.basePlanId,
    required this.pricingPhases,
    this.offerId,
  });

  /// The base plan the offer belongs to.
  final String basePlanId;

  /// The discounted offer, or `null` for the base plan itself.
  final String? offerId;

  /// What the offer charges, in the order Play applies it.
  final List<SupporterPlayPricingPhase> pricingPhases;

  @override
  List<Object?> get props => [basePlanId, offerId, pricingPhases];

  @override
  String toString() =>
      'SupporterPlayOffer(basePlanId: $basePlanId, offerId: $offerId, '
      'pricingPhases: $pricingPhases)';
}

/// A purchasable supporter tier, backed by a StoreKit / Play Billing product.
///
/// The [productId] is the platform-specific SKU configured in App Store
/// Connect and the Google Play Console. [price] and [currencyCode] come from
/// the store's localized price for that product so we never hard-code amounts.
@immutable
class SupporterTier {
  const SupporterTier({
    required this.productId,
    required this.title,
    required this.price,
    this.amount,
    this.currencyCode,
    this.description,
    this.billingPeriod,
    this.playOffer,
  }) : assert(
         amount == null || currencyCode != null,
         'A numeric price needs its currency',
       );

  /// Platform-specific product identifier (SKU) from the store console.
  final String productId;

  /// Human-readable title shown to the user (from the store product).
  final String title;

  /// Localized display price as returned by the store (e.g. "$4.99").
  final String price;

  /// The same price as a number in [currencyCode], when the store gives one.
  /// Requires [currencyCode].
  ///
  /// Only for comparing plans: show [price], which the store formats.
  final double? amount;

  /// ISO 4217 currency code for the localized price, when known.
  final String? currencyCode;

  /// Optional marketing description of the tier.
  final String? description;

  /// How often the tier renews, or `null` when the period is not known.
  ///
  /// The UI only names a billing period when this is set, so an unknown
  /// product is never shown with a period it does not have.
  final SupporterBillingPeriod? billingPeriod;

  /// The exact Play offer represented by this tier, when applicable.
  final SupporterPlayOffer? playOffer;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'title': title,
    'price': price,
    if (amount != null) 'amount': amount,
    if (currencyCode != null) 'currencyCode': currencyCode,
    if (description != null) 'description': description,
    if (billingPeriod != null) 'billingPeriod': billingPeriod!.name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SupporterTier &&
          runtimeType == other.runtimeType &&
          productId == other.productId &&
          title == other.title &&
          price == other.price &&
          amount == other.amount &&
          currencyCode == other.currencyCode &&
          description == other.description &&
          billingPeriod == other.billingPeriod &&
          playOffer == other.playOffer;

  @override
  int get hashCode => Object.hash(
    productId,
    title,
    price,
    amount,
    currencyCode,
    description,
    billingPeriod,
    playOffer,
  );

  @override
  String toString() =>
      'SupporterTier(productId: $productId, title: $title, price: $price, '
      'amount: $amount, currencyCode: $currencyCode, '
      'billingPeriod: ${billingPeriod?.name}, playOffer: $playOffer)';
}
