// ABOUTME: State for the Divine Confirmation purchase screen: the store
// ABOUTME: product, where checkout or restore stands, and the access answer.

part of 'confirmation_purchase_cubit.dart';

/// Where the Divine Confirmation purchase screen stands.
enum ConfirmationPurchaseStatus {
  /// Asking the store for the Confirmation product.
  loading,

  /// Nothing to buy: no store can bill this build, or the store has no
  /// Confirmation product.
  unavailable,

  /// The product is loaded and can be bought.
  ready,

  /// Opening the store's checkout, or waiting on it.
  purchasing,

  /// The store is waiting for approval or for payment to settle.
  pending,

  /// The store finished; Divine is confirming the purchase.
  confirming,

  /// Restoring earlier purchases.
  restoring,

  /// Divine accepted the purchase and the verifier confirms Confirmation.
  success,

  /// Divine accepted the purchase, but the verifier doesn't confirm
  /// Confirmation yet. A later "has" answer turns this into [success].
  receivedNotActive,

  /// Checkout ended without opening the store because the account is a
  /// Supporter, taken to include Confirmation (see the TODO in
  /// [ConfirmationPurchaseCubit.buy]), but the verifier doesn't confirm it
  /// yet. Nothing is offered to buy; a later "has" answer clears it.
  includedNotActive,
}

/// Why a checkout or restore ended without Confirmation.
enum ConfirmationPurchaseFailure {
  /// The user closed the store's checkout.
  cancelled,

  /// The store failed the purchase.
  purchaseFailed,

  /// The store changed the price or offer after it was shown, so checkout did
  /// not start and nothing was charged.
  offerChanged,

  /// The store became unavailable.
  storeUnavailable,

  /// The store still holds an unfinished purchase of the product.
  purchasePending,

  /// The store purchase belongs to another Divine account.
  ownershipConflict,

  /// Divine couldn't be asked first, or couldn't say whether the user already
  /// has Confirmation, so the store never opened and nothing was charged.
  serviceUnavailable,

  /// The store took the purchase, but Divine couldn't be reached to accept
  /// it (a 5xx or a dropped connection). Restoring later can still claim it.
  notConfirmed,

  /// The store took the purchase, but Divine refused it (a 400, such as a
  /// product it doesn't accept). The store's redelivery replays the same
  /// refusal, so it points to support.
  refused,

  /// The store failed the restore.
  restoreFailed,

  /// A failure outside the store and Divine contracts.
  unknown,
}

/// State of [ConfirmationPurchaseCubit].
class ConfirmationPurchaseState extends Equatable {
  /// Creates a [ConfirmationPurchaseState].
  const ConfirmationPurchaseState({
    this.status = ConfirmationPurchaseStatus.loading,
    this.product,
    this.access = ConfirmationAccess.unknown,
    this.failure,
    this.hasUnfinishedPurchase = false,
    this.hasUnclaimedPurchase = false,
    this.isRechecking = false,
  });

  /// Where the screen stands.
  final ConfirmationPurchaseStatus status;

  /// The store's Confirmation product, with its localized price, or null
  /// when there is none to buy.
  final SupporterTier? product;

  /// The verifier's latest answer on whether the user holds Confirmation.
  final ConfirmationAccess access;

  /// Why the last checkout or restore failed, until dismissed.
  final ConfirmationPurchaseFailure? failure;

  /// Whether this account had started a purchase that was never claimed when
  /// the screen opened, such as one the store approved after the app closed.
  /// Only a restore can finish it.
  final bool hasUnfinishedPurchase;

  /// Whether the store took a purchase while this screen was open that Divine
  /// couldn't accept. Buying again could charge twice, so only a restore is
  /// offered.
  final bool hasUnclaimedPurchase;

  /// Whether the verifier is being asked again about a "not active yet"
  /// status.
  final bool isRechecking;

  /// Whether a checkout is open, from tapping buy until Divine settles it
  /// and the verifier answers.
  bool get inCheckout =>
      status == ConfirmationPurchaseStatus.purchasing ||
      status == ConfirmationPurchaseStatus.pending ||
      status == ConfirmationPurchaseStatus.confirming;

  /// Whether the verifier says the user holds Confirmation.
  ///
  /// [ConfirmationAccess.unknown] is not holding it: unlike the upsell, which
  /// stays hidden on a guess, this screen was opened to buy, and buying asks
  /// the verifier again before the store opens.
  bool get hasConfirmation => access == ConfirmationAccess.has;

  /// Whether the buy control works.
  bool get canBuy =>
      product != null &&
      status == ConfirmationPurchaseStatus.ready &&
      !hasConfirmation &&
      !hasUnclaimedPurchase;

  /// Whether the restore control works, on a build a store can bill. It
  /// doesn't need a product: an earlier purchase can outlive the store's
  /// offer, or a failed query for it.
  bool get canRestore =>
      (status == ConfirmationPurchaseStatus.ready ||
          status == ConfirmationPurchaseStatus.unavailable) &&
      !hasConfirmation;

  /// Whether asking the verifier again can move a "not active yet" status on.
  bool get canRecheck =>
      !isRechecking &&
      (status == ConfirmationPurchaseStatus.receivedNotActive ||
          status == ConfirmationPurchaseStatus.includedNotActive);

  /// Returns a copy with the given fields replaced. [clearFailure] drops
  /// [failure].
  ConfirmationPurchaseState copyWith({
    ConfirmationPurchaseStatus? status,
    SupporterTier? product,
    ConfirmationAccess? access,
    ConfirmationPurchaseFailure? failure,
    bool clearFailure = false,
    bool? hasUnfinishedPurchase,
    bool? hasUnclaimedPurchase,
    bool? isRechecking,
  }) {
    return ConfirmationPurchaseState(
      status: status ?? this.status,
      product: product ?? this.product,
      access: access ?? this.access,
      failure: clearFailure ? null : failure ?? this.failure,
      hasUnfinishedPurchase:
          hasUnfinishedPurchase ?? this.hasUnfinishedPurchase,
      hasUnclaimedPurchase: hasUnclaimedPurchase ?? this.hasUnclaimedPurchase,
      isRechecking: isRechecking ?? this.isRechecking,
    );
  }

  @override
  List<Object?> get props => [
    status,
    product,
    access,
    failure,
    hasUnfinishedPurchase,
    hasUnclaimedPurchase,
    isRechecking,
  ];
}
