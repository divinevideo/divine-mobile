// ABOUTME: Drives buying Divine Confirmation through the store and the
// ABOUTME: divine-supporters claim, and re-reads access from the verifier.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/verify/confirmation_purchase_reportable_sites.dart';
import 'package:openvine/blocs/verify/confirmation_requirement.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';

part 'confirmation_purchase_state.dart';

/// Buys Divine Confirmation.
///
/// The store sells it and divine-supporters accepts the purchase, through the
/// same [SupporterRepository] claim path as a Supporter membership. Whether
/// the user holds Confirmation is only ever the verifier's answer. Buying
/// asks through a [ConfirmationAccessCheck], which may ask the signer: the
/// store opens only once the verifier says they don't hold it, so nobody pays
/// twice, and a checkout succeeds once the verifier confirms it. So may the
/// checks after a restore and after the user taps to check again. Everything
/// else reads through a [ConfirmationAccessReader], which never prompts. That
/// includes the screen behind this one, holding a sign-in to approve, when it
/// re-checks on return: for a signer that has to ask, it gets the "has" this
/// screen just got.
class ConfirmationPurchaseCubit extends Cubit<ConfirmationPurchaseState>
    with CloseGuardedEmit<ConfirmationPurchaseState> {
  /// Creates a [ConfirmationPurchaseCubit].
  ConfirmationPurchaseCubit({
    required SupporterRepository repository,
    required ConfirmationAccessReader readConfirmationAccess,
    required ConfirmationAccessCheck checkConfirmationAccess,
  }) : _repository = repository,
       _readConfirmationAccess = readConfirmationAccess,
       _checkConfirmationAccess = checkConfirmationAccess,
       super(const ConfirmationPurchaseState());

  final SupporterRepository _repository;
  final ConfirmationAccessReader _readConfirmationAccess;
  final ConfirmationAccessCheck _checkConfirmationAccess;

  StreamSubscription<SupporterEntitlement>? _changesSub;
  StreamSubscription<EntitlementLifecycleChange>? _lifecycleSub;
  StreamSubscription<SupporterEntitlement>? _settledSub;
  StreamSubscription<String>? _restoredSub;

  /// Whether a store can bill this build, so there can be purchases to
  /// restore even while it has no product to sell.
  bool _storeCanBill = false;

  /// Identifies the checkout [buy] started, so one that ended while it waited
  /// on the verifier can't open the store behind a later one.
  Object? _checkout;

  /// Whether this screen opened the store and its claim is still to settle.
  /// It outlives [ConfirmationPurchaseState.inCheckout]: an error from
  /// something else, such as a late restore's claim, can end the checkout on
  /// screen while the purchase behind it goes through.
  bool _awaitingClaim = false;

  /// The checkout currently inside the store sheet (after `canOpenStore`
  /// allowed it to open and before `_repository.purchase` returned).
  Object? _storeInFlight;

  /// Whether divine-supporters accepted this screen's purchase. Only the
  /// verifier's answer can change how it ends after that.
  bool _claimSettled = false;

  /// Whether the user asked this screen for a restore, so a restored purchase
  /// may ask the signer.
  bool _restoreAsked = false;

  /// Whether [_handleRestored] is waiting on the verifier. Purchases restored
  /// meanwhile wait in [_uncheckedRestores], so the signer isn't asked for
  /// each one at once.
  bool _checkingRestored = false;

  /// Product IDs of restored purchases the verifier wasn't asked about yet.
  final _uncheckedRestores = <String>{};

  /// Listens for checkout and claim updates, reads whether the user holds
  /// Confirmation, and with [loadStore] asks the store for the product.
  /// Without it, as on a build no store can bill, there is nothing to buy.
  void start({required bool loadStore}) {
    _storeCanBill = loadStore;
    _changesSub ??= _repository.changes.listen(
      _handleAccountChange,
      onError: _handleUpdateError,
    );
    _lifecycleSub ??= _repository.validator.lifecycleChanges.listen(
      _handleLifecycle,
    );
    _settledSub ??= _repository.settledPurchases.listen(
      _handleSettled,
      onError: _handleUpdateError,
    );
    _restoredSub ??= _repository.claimedRestores.listen(_handleRestored);
    if (_repository.hasUnfinishedPurchase(confirmationProductIds)) {
      emit(state.copyWith(hasUnfinishedPurchase: true));
    }
    // Both handle their own failures.
    unawaited(_readAccess(refresh: false));
    if (loadStore) {
      unawaited(_loadProduct());
    } else {
      emit(state.copyWith(status: ConfirmationPurchaseStatus.unavailable));
    }
  }

  /// Opens the store's checkout for the loaded product, at the price shown,
  /// once the verifier says the user doesn't already hold Confirmation.
  ///
  /// The store can't tell: it only knows its own account's purchases, not one
  /// made in the other store. Without a clear answer nothing opens, and the
  /// user can try again.
  ///
  /// If the store changed the price or offer since, or no longer returns the
  /// product, it is loaded again and no purchase starts.
  Future<void> buy() async {
    final product = state.product;
    if (product == null || !state.canBuy || _claimSettled) return;
    emit(
      state.copyWith(
        status: ConfirmationPurchaseStatus.purchasing,
        clearFailure: true,
      ),
    );
    final checkout = _checkout = Object();
    try {
      final held = await _takeAccess(_checkConfirmationAccess);
      if (!_isOpen(checkout)) return;
      switch (held) {
        case ConfirmationAccess.hasNot:
          break;
        case ConfirmationAccess.has:
          emitIfOpen(state.copyWith(status: _restingStatus));
          return;
        case ConfirmationAccess.unknown || null:
          _endCheckout(ConfirmationPurchaseFailure.serviceUnavailable);
          return;
      }
      if (_storeInFlight != null ||
          _repository.hasClaimInFlight(product.productId)) {
        // The store sheet or claim for this product is still in flight. Wait
        // for it instead of replacing the open checkout or opening the store
        // again, and accept its settlement when it lands.
        _awaitingClaim = true;
        emitIfOpen(
          state.copyWith(status: ConfirmationPurchaseStatus.confirming),
        );
        return;
      }
      final entitlement = await _openStore(product, checkout);
      if (entitlement == null) return;
      // Divine may have settled the claim before the store's future returned.
      if (!_isOpen(checkout)) return;
      if (entitlement.isSupporter) {
        // TODO(#8278): assumes a Supporter membership includes Confirmation;
        // revisit with the packaging decision. SupporterRepository.purchase
        // returns before opening the store for a Supporter, so nothing was
        // charged; whether they hold it is still the verifier's call.
        final access = await _readAccess(refresh: true);
        if (isClosed || !state.inCheckout) return;
        emit(
          state.copyWith(
            status: access == ConfirmationAccess.has
                ? _restingStatus
                : ConfirmationPurchaseStatus.includedNotActive,
          ),
        );
        return;
      }
      emitIfOpen(state.copyWith(status: ConfirmationPurchaseStatus.confirming));
    } on StoreOfferChangedException {
      if (_claimSettled) return;
      await _loadProduct(
        checkoutFailure: ConfirmationPurchaseFailure.offerChanged,
      );
    } on StoreProductNotFoundException {
      if (_claimSettled) return;
      await _loadProduct(
        checkoutFailure: ConfirmationPurchaseFailure.purchaseFailed,
      );
    } on EntitlementException catch (error) {
      _endCheckout(_storeFailure(error));
    } on SupporterApiException catch (error) {
      // Thrown before the store opens: Divine couldn't be asked first.
      _endCheckout(
        error.kind == SupporterApiFailureKind.ownershipConflict
            ? ConfirmationPurchaseFailure.ownershipConflict
            : ConfirmationPurchaseFailure.serviceUnavailable,
      );
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(
        Reportable(error, context: ConfirmationPurchaseReportableSites.buy),
        stackTrace,
      );
      _endCheckout(ConfirmationPurchaseFailure.unknown);
    }
  }

  /// Whether [checkout] is still the one on screen, with nothing settled yet.
  bool _isOpen(Object checkout) =>
      !isClosed &&
      state.inCheckout &&
      !_claimSettled &&
      identical(checkout, _checkout);

  /// Opens the store for [product], unless [checkout] ended or the user left
  /// before it could. Returns null when it did, or when a newer checkout took
  /// over, so this one's failure doesn't end that one.
  Future<SupporterEntitlement?> _openStore(
    SupporterTier product,
    Object checkout,
  ) async {
    var endedEarly = false;
    try {
      return await _repository.purchase(
        product.productId,
        quotedTier: product,
        canOpenStore: () {
          if (_isOpen(checkout) &&
              _storeInFlight == null &&
              !_repository.hasClaimInFlight(product.productId)) {
            _storeInFlight = checkout;
            _awaitingClaim = true;
            return true;
          }
          endedEarly = true;
          return false;
        },
      );
    } on Object catch (error) {
      if (identical(_storeInFlight, checkout)) {
        _storeInFlight = null;
        _awaitingClaim = false;
        if (!identical(checkout, _checkout)) {
          _endCheckout(
            error is EntitlementException
                ? _storeFailure(error)
                : ConfirmationPurchaseFailure.unknown,
          );
          return null;
        }
      }
      if (endedEarly || _claimSettled || !identical(checkout, _checkout)) {
        return null;
      }
      _awaitingClaim = false;
      rethrow;
    } finally {
      if (identical(_storeInFlight, checkout)) {
        _storeInFlight = null;
      }
    }
  }

  /// Asks the verifier again, once a purchase it doesn't confirm yet, or a
  /// Supporter's included Confirmation, was shown as not active. The signer
  /// may ask to approve it. A "has" answer moves on as in [_readAccess].
  Future<void> recheck() async {
    if (!state.canRecheck) return;
    emit(state.copyWith(isRechecking: true));
    await _takeAccess(_checkConfirmationAccess);
    emitIfOpen(state.copyWith(isRechecking: false));
  }

  /// Asks the store to restore earlier purchases, which are claimed the way a
  /// checkout's is, then asks the verifier again.
  ///
  /// A claim that lands after the store returns asks again through
  /// [_handleRestored].
  Future<void> restore() async {
    if (!_storeCanBill || !state.canRestore) return;
    _restoreAsked = true;
    emit(
      state.copyWith(
        status: ConfirmationPurchaseStatus.restoring,
        clearFailure: true,
      ),
    );
    try {
      await _repository.restorePurchases();
      // Restore has been tried now, so there is no need to go on pointing to
      // it. A claim that fails from here says so itself.
      if (!emitIfOpen(
        state.copyWith(status: _restingStatus, hasUnfinishedPurchase: false),
      )) {
        return;
      }
      await _readAccess(refresh: true);
    } on EntitlementException catch (error) {
      emitIfOpen(
        state.copyWith(status: _restingStatus, failure: _storeFailure(error)),
      );
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(
        Reportable(error, context: ConfirmationPurchaseReportableSites.restore),
        stackTrace,
      );
      emit(
        state.copyWith(
          status: _restingStatus,
          failure: ConfirmationPurchaseFailure.unknown,
        ),
      );
    }
  }

  /// Dismisses the failure banner.
  void dismissError() => emit(state.copyWith(clearFailure: true));

  /// Asks the store for the product. After a checkout the store did not
  /// start, pass its [checkoutFailure]: the stale product is dropped first,
  /// and the failure is reported once a fresh one arrives. With nothing to
  /// show, it only reports that the purchase did not happen.
  Future<void> _loadProduct({
    ConfirmationPurchaseFailure? checkoutFailure,
  }) async {
    if (isClosed) return;
    final afterCheckout = checkoutFailure != null;
    if (afterCheckout) {
      emit(
        ConfirmationPurchaseState(
          access: state.access,
          hasUnfinishedPurchase: state.hasUnfinishedPurchase,
          hasUnclaimedPurchase: state.hasUnclaimedPurchase,
        ),
      );
    }
    final emptyFailure = afterCheckout
        ? ConfirmationPurchaseFailure.purchaseFailed
        : null;
    try {
      final products = await _repository.validator.fetchConfirmationProducts();
      emitIfOpen(
        state.copyWith(
          status: products.isEmpty
              ? ConfirmationPurchaseStatus.unavailable
              : ConfirmationPurchaseStatus.ready,
          product: products.firstOrNull,
          failure: products.isEmpty ? emptyFailure : checkoutFailure,
        ),
      );
    } on EntitlementException catch (error) {
      Log.info(
        'Divine Confirmation is unavailable from the store '
        '(failure=${error.kind})',
        name: 'ConfirmationPurchaseCubit',
        category: LogCategory.system,
      );
      emitIfOpen(
        state.copyWith(
          status: ConfirmationPurchaseStatus.unavailable,
          failure: emptyFailure,
        ),
      );
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(
        Reportable(
          error,
          context: ConfirmationPurchaseReportableSites.loadProduct,
        ),
        stackTrace,
      );
      emit(
        state.copyWith(
          status: ConfirmationPurchaseStatus.unavailable,
          failure: emptyFailure,
        ),
      );
    }
  }

  /// Reads access and takes the answer, returning it, or null when the read
  /// failed. An unknown answer keeps the last definite answer for display,
  /// rather than turning a known "has" back into an offer to buy. Callers
  /// still receive the fresh answer, so a checkout cannot succeed on the
  /// remembered answer alone.
  ///
  /// A "has" answer also ends a "not active yet" status: a received purchase
  /// becomes [ConfirmationPurchaseStatus.success], and a Supporter's
  /// included Confirmation shows as held.
  Future<ConfirmationAccess?> _readAccess({required bool refresh}) =>
      _takeAccess(() => _readConfirmationAccess(refresh: refresh));

  /// [_readAccess], getting the answer from [ask].
  Future<ConfirmationAccess?> _takeAccess(
    Future<ConfirmationAccess> Function() ask,
  ) async {
    final ConfirmationAccess access;
    try {
      access = await ask();
    } on Object catch (error) {
      // Only the type: a signer's message can name the account.
      Log.warning(
        'Confirmation access read failed: ${error.runtimeType}',
        name: 'ConfirmationPurchaseCubit',
        category: LogCategory.system,
      );
      return null;
    }
    final status = access == ConfirmationAccess.has
        ? switch (state.status) {
            ConfirmationPurchaseStatus.receivedNotActive =>
              ConfirmationPurchaseStatus.success,
            ConfirmationPurchaseStatus.includedNotActive => _restingStatus,
            _ => null,
          }
        : null;
    emitIfOpen(
      state.copyWith(
        access: access == ConfirmationAccess.unknown ? state.access : access,
        status: status,
      ),
    );
    return access;
  }

  /// Divine accepted a purchase the user restored here. They are waiting to
  /// see it, so unlike [_handleAccountChange] this may ask the signer: one
  /// that can't sign without asking would otherwise never show it, and the
  /// screen would go on offering what they just restored.
  Future<void> _handleRestored(String productId) async {
    if (state.hasConfirmation) return;
    if (_awaitingClaim &&
        productId == state.product?.productId &&
        (!_restoreAsked ||
            state.status == ConfirmationPurchaseStatus.confirming)) {
      await _handleSettled(SupporterEntitlement.inactive);
      return;
    }
    if (!_restoreAsked) return;
    if (_checkingRestored) {
      _uncheckedRestores.add(productId);
      return;
    }
    if (!state.canRestore &&
        state.status != ConfirmationPurchaseStatus.restoring) {
      return;
    }
    emitIfOpen(
      state.copyWith(
        status: ConfirmationPurchaseStatus.restoring,
        clearFailure: true,
      ),
    );
    _checkingRestored = true;
    _uncheckedRestores.add(productId);
    final checkoutBeforeRestore = _checkout;
    // A "has not" may be older than a purchase restored while it was asked
    // for, so ask again about that one. Any other answer is the last word: it
    // is held, or the signer or verifier can't say.
    ConfirmationAccess? access;
    var thisProduct = false;
    do {
      thisProduct |= _uncheckedRestores.contains(state.product?.productId);
      _uncheckedRestores.clear();
      access = await _takeAccess(_checkConfirmationAccess);
      if (isClosed) return;
    } while (access == ConfirmationAccess.hasNot &&
        _uncheckedRestores.isNotEmpty);
    _uncheckedRestores.clear();
    _checkingRestored = false;
    if (thisProduct && identical(checkoutBeforeRestore, _checkout)) {
      _awaitingClaim = false;
    }
    emitIfOpen(
      state.copyWith(
        status: state.status == ConfirmationPurchaseStatus.restoring
            ? _restingStatus
            : null,
        // Accepted, and still not held: it has run out, so it can be bought.
        // Another product's claim says nothing about this one's payment.
        hasUnclaimedPurchase: access == ConfirmationAccess.hasNot && thisProduct
            ? false
            : null,
      ),
    );
  }

  /// A claim landed (a restore's or a renewal's) or the account was
  /// refreshed, either of which may change Confirmation. A checkout refreshes
  /// the account as it starts, and ends through [_handleSettled], so it
  /// doesn't ask here.
  void _handleAccountChange(SupporterEntitlement _) {
    if (isClosed ||
        state.inCheckout ||
        state.status == ConfirmationPurchaseStatus.success) {
      return;
    }
    unawaited(_readAccess(refresh: true));
  }

  /// Only this screen's checkout: a restore reports each restored purchase
  /// as confirming too, and another product's late approval lands here as
  /// well.
  void _handleLifecycle(EntitlementLifecycleChange change) {
    if (!state.inCheckout || _claimSettled) return;
    if (change.productId != state.product?.productId) return;
    emitIfOpen(
      state.copyWith(
        status: change.lifecycle == EntitlementLifecycle.pending
            ? ConfirmationPurchaseStatus.pending
            : ConfirmationPurchaseStatus.confirming,
      ),
    );
  }

  /// divine-supporters accepted the checkout's claim. The value is the
  /// Supporter entitlement, which says nothing about Confirmation, so the
  /// checkout stays confirming until the verifier answers. It counts even
  /// after an error took the checkout off the screen: the user paid.
  Future<void> _handleSettled(SupporterEntitlement _) async {
    if (!_awaitingClaim) return;
    _awaitingClaim = false;
    _claimSettled = true;
    emitIfOpen(
      state.copyWith(
        status: ConfirmationPurchaseStatus.confirming,
        clearFailure: true,
        hasUnclaimedPurchase: false,
      ),
    );
    final access = await _takeAccess(_checkConfirmationAccess);
    if (isClosed || state.status != ConfirmationPurchaseStatus.confirming) {
      return;
    }
    emit(
      state.copyWith(
        status: access == ConfirmationAccess.has
            ? ConfirmationPurchaseStatus.success
            : ConfirmationPurchaseStatus.receivedNotActive,
      ),
    );
  }

  /// A claim divine-supporters refused, or a store failure, from a checkout
  /// or a restore.
  ///
  /// Once Divine accepted this screen's purchase, what's left is the store's
  /// acknowledgement, which background recovery retries. Its failure is not
  /// the purchase's, so it neither ends the confirmation nor shows.
  void _handleUpdateError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    final failure = switch (error) {
      SupporterApiException(kind: SupporterApiFailureKind.ownershipConflict) =>
        ConfirmationPurchaseFailure.ownershipConflict,
      SupporterApiException(statusCode: 400) =>
        ConfirmationPurchaseFailure.refused,
      SupporterApiException() => ConfirmationPurchaseFailure.notConfirmed,
      EntitlementException() => _storeFailure(error),
      _ => null,
    };
    if (failure == null) {
      addError(
        Reportable(
          error,
          context: ConfirmationPurchaseReportableSites.purchaseUpdate,
        ),
        stackTrace,
      );
    }
    if (_claimSettled) return;
    emit(
      state.copyWith(
        status: state.inCheckout ? _restingStatus : null,
        failure: failure ?? ConfirmationPurchaseFailure.unknown,
        // The store took a payment for these, so don't offer to take another.
        hasUnclaimedPurchase:
            failure == ConfirmationPurchaseFailure.notConfirmed ||
                failure == ConfirmationPurchaseFailure.refused
            ? true
            : null,
      ),
    );
  }

  void _endCheckout(ConfirmationPurchaseFailure failure) {
    if (_claimSettled) return;
    emitIfOpen(state.copyWith(status: _restingStatus, failure: failure));
  }

  ConfirmationPurchaseStatus get _restingStatus => state.product == null
      ? ConfirmationPurchaseStatus.unavailable
      : ConfirmationPurchaseStatus.ready;

  static ConfirmationPurchaseFailure _storeFailure(
    EntitlementException error,
  ) => switch (error) {
    PurchaseFailedException(responseCode: 'cancelled') =>
      ConfirmationPurchaseFailure.cancelled,
    PurchaseFailedException() || StoreProductNotFoundException() =>
      ConfirmationPurchaseFailure.purchaseFailed,
    StoreOfferChangedException() => ConfirmationPurchaseFailure.offerChanged,
    StoreUnavailableException() => ConfirmationPurchaseFailure.storeUnavailable,
    PurchasePendingException() => ConfirmationPurchaseFailure.purchasePending,
    RestoreFailedException() => ConfirmationPurchaseFailure.restoreFailed,
  };

  @override
  Future<void> close() async {
    final cancels = [
      _changesSub?.cancel(),
      _lifecycleSub?.cancel(),
      _settledSub?.cancel(),
      _restoredSub?.cancel(),
    ];
    await super.close();
    await Future.wait(cancels.nonNulls);
  }
}
