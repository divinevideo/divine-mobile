// ABOUTME: State for the Divine supporter screen.
// ABOUTME: Tracks tiers, current entitlement, and purchase/restore lifecycle.

import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:openvine/services/supporter_api_client.dart';

enum SupporterStatus {
  idle,
  loading,
  purchasing,
  pending,
  confirming,
  restoring,
  active,
  error,
}

/// Typed reason for a supporter-screen failure, mapped from validator
/// exceptions so the UI can show specific copy.
enum SupporterFailure {
  storeUnavailable,
  purchaseFailed,

  /// The store's price or offer changed before checkout, so nothing started.
  offerChanged,
  purchasePending,
  restoreFailed,
  ownershipConflict,
  verificationUnavailable,
  unknown;

  static SupporterFailure fromMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('unavailable')) return SupporterFailure.storeUnavailable;
    if (lower.contains('pending')) return SupporterFailure.purchasePending;
    if (lower.contains('restore')) return SupporterFailure.restoreFailed;
    if (lower.contains('cancel') || lower.contains('fail')) {
      return SupporterFailure.purchaseFailed;
    }
    return SupporterFailure.unknown;
  }
}

class SupporterState extends Equatable {
  const SupporterState({
    this.snapshot,
    this.requestedHaloVisible,
    this.tiers = const [],
    this.selectedProductId,
    this.entitlement = SupporterEntitlement.inactive,
    this.status = SupporterStatus.idle,
    this.failure,
    this.awaitingPurchaseConfirmation = false,
  });

  final SupporterAccountSnapshot? snapshot;

  /// The public recognition being saved, shown until the save settles so the
  /// setting flips as soon as it is changed. Null when nothing is saving.
  final bool? requestedHaloVisible;

  /// Purchasable supporter tiers loaded from the store.
  final List<SupporterTier> tiers;

  /// The plan the person picked, or null until they pick one.
  final String? selectedProductId;

  /// The current supporter entitlement.
  final SupporterEntitlement entitlement;

  final SupporterStatus status;
  final SupporterFailure? failure;

  /// Whether a user-initiated purchase still awaits canonical verification.
  final bool awaitingPurchaseConfirmation;

  bool get isSupporter => entitlement.isSupporter;

  /// True when the user has an active standalone Divine Confirmation plan
  /// without a Supporter membership, so upgrading requires cancelling the
  /// separate Confirmation subscription in store settings to avoid double
  /// billing.
  bool get hasStandaloneConfirmation =>
      !isSupporter && (snapshot?.confirmationActive ?? false);
  bool get savingRecognition => requestedHaloVisible != null;

  /// Whether supporter status shows publicly, including a change still saving.
  bool get haloVisible =>
      requestedHaloVisible ?? snapshot?.haloVisible ?? false;
  bool get isConfirmedInactive =>
      snapshot?.status == SupporterServerStatus.expired;
  bool get isBusy =>
      status == SupporterStatus.purchasing ||
      status == SupporterStatus.pending ||
      status == SupporterStatus.confirming ||
      status == SupporterStatus.restoring ||
      status == SupporterStatus.loading;
  bool get hasTiers => tiers.isNotEmpty;

  /// The plan checkout would buy: the one picked, or the first on offer.
  SupporterTier? get selectedTier {
    for (final tier in tiers) {
      if (tier.productId == selectedProductId) return tier;
    }
    return tiers.firstOrNull;
  }

  /// How much less [tier] costs than a year of the monthly plan, as a whole
  /// percentage rounded down so it never overstates.
  ///
  /// Null when there is nothing to compare: [tier] is not annual, the store
  /// gave no price or currency, the two plans are priced in different
  /// currencies, or the annual plan saves nothing.
  int? savingsPercent(SupporterTier tier) {
    final annual = tier.amount;
    final currency = tier.currencyCode;
    if (tier.billingPeriod != SupporterBillingPeriod.annual ||
        annual == null ||
        annual <= 0 ||
        currency == null ||
        currency.isEmpty) {
      return null;
    }
    for (final other in tiers) {
      final monthly = other.amount;
      if (other.billingPeriod != SupporterBillingPeriod.monthly ||
          other.currencyCode != currency ||
          monthly == null ||
          monthly <= 0) {
        continue;
      }
      // Keep the store's micro-unit precision before rounding the percentage.
      const priceScale = 1000000;
      final yearly = (monthly * priceScale).round() * 12;
      if (yearly == 0) continue;
      final percent = (yearly - (annual * priceScale).round()) * 100 ~/ yearly;
      return percent > 0 ? percent : null;
    }
    return null;
  }

  SupporterState copyWith({
    SupporterAccountSnapshot? snapshot,
    bool? requestedHaloVisible,
    bool clearRequestedHaloVisible = false,
    List<SupporterTier>? tiers,
    String? selectedProductId,
    SupporterEntitlement? entitlement,
    SupporterStatus? status,
    SupporterFailure? failure,
    bool clearFailure = false,
    bool? awaitingPurchaseConfirmation,
  }) {
    return SupporterState(
      snapshot: snapshot ?? this.snapshot,
      requestedHaloVisible: clearRequestedHaloVisible
          ? null
          : requestedHaloVisible ?? this.requestedHaloVisible,
      awaitingPurchaseConfirmation:
          awaitingPurchaseConfirmation ?? this.awaitingPurchaseConfirmation,
      tiers: tiers ?? this.tiers,
      selectedProductId: selectedProductId ?? this.selectedProductId,
      entitlement: entitlement ?? this.entitlement,
      status: status ?? this.status,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }

  @override
  List<Object?> get props => [
    snapshot,
    requestedHaloVisible,
    tiers,
    selectedProductId,
    entitlement,
    status,
    failure,
    awaitingPurchaseConfirmation,
  ];
}
