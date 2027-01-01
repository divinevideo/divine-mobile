// ABOUTME: Screen-scoped Cubit for the Divine supporter screen.
// ABOUTME: Loads tiers, drives subscribe/restore, and maps store exceptions.

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/supporter/supporter_reportable_sites.dart';
import 'package:openvine/blocs/supporter/supporter_state.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:unified_logger/unified_logger.dart';

typedef SupporterAnalyticsSink = FutureOr<void> Function(String event);

enum _SupporterPurchaseOutcome {
  succeeded('supporter_subscribe_succeeded'),
  cancelled('supporter_subscribe_cancelled'),
  offerChanged('supporter_subscribe_offer_changed'),
  failed('supporter_subscribe_failed');

  const _SupporterPurchaseOutcome(this.eventName);

  final String eventName;

  static _SupporterPurchaseOutcome fromError(Object error) =>
      error is PurchaseFailedException && error.responseCode == 'cancelled'
      ? cancelled
      : failed;
}

class SupporterCubit extends Cubit<SupporterState> {
  /// Creates a [SupporterCubit].
  ///
  /// [repository] owns the validator and cached entitlement.
  /// [trackEvent] is an optional analytics sink (e.g.
  /// `analyticsEventSinkProvider`); pass `_noopAnalytics` when unavailable.
  SupporterCubit({
    required SupporterRepository repository,
    SupporterAnalyticsSink trackEvent = _noopAnalytics,
  }) : _repository = repository,
       _trackEvent = trackEvent,
       super(
         SupporterState(
           entitlement: repository.current,
           snapshot: repository.snapshot,
         ),
       );

  final SupporterRepository _repository;
  final SupporterAnalyticsSink _trackEvent;

  StreamSubscription<SupporterEntitlement>? _entitlementSub;
  StreamSubscription<EntitlementLifecycleChange>? _lifecycleSub;
  StreamSubscription<SupporterEntitlement>? _settledPurchaseSub;
  int _foregroundOperationRevision = 0;

  /// Begin listening to the repository's entitlement stream. Call from the
  /// screen's `initState` so external purchase updates (renewals, restores)
  /// reflect in the UI.
  void start({bool loadStore = true}) {
    _entitlementSub ??= _repository.changes.listen(
      (entitlement) {
        if (entitlement.isSupporter) {
          _finishPurchaseAnalytics(_SupporterPurchaseOutcome.succeeded);
        }
        _emit(
          state.copyWith(
            awaitingPurchaseConfirmation:
                !entitlement.isSupporter && state.awaitingPurchaseConfirmation,
            entitlement: entitlement,
            snapshot: _repository.snapshot,
            status: entitlement.isSupporter
                ? SupporterStatus.active
                : state.status,
            clearFailure: entitlement.isSupporter,
          ),
        );
      },
      onError: _handleEntitlementError,
    );
    _lifecycleSub ??= _repository.validator.lifecycleChanges.listen(
      (change) {
        // Divine Confirmation makes nobody a Supporter, so nothing would end
        // the wait here.
        if (confirmationProductIds.contains(change.productId)) return;
        _emit(
          state.copyWith(
            status: change.lifecycle == EntitlementLifecycle.pending
                ? SupporterStatus.pending
                : SupporterStatus.confirming,
            clearFailure: true,
          ),
        );
      },
    );
    _settledPurchaseSub ??= _repository.settledPurchases.listen(
      _handleSettledPurchase,
      onError: _handleEntitlementError,
    );
    if (loadStore) {
      unawaited(loadTiers());
      if (_repository.hasServerClient) unawaited(_refreshFromServer());
    }
  }

  /// Saves explicit public recognition consent, preserving other preferences.
  Future<void> setPublicRecognition(bool visible) async {
    final snapshot = state.snapshot;
    if (snapshot == null || state.savingRecognition) return;
    _emit(state.copyWith(requestedHaloVisible: visible, clearFailure: true));
    try {
      await _repository.updateRecognition(
        haloVisible: visible,
        discoveryVisible: snapshot.discoveryVisible,
        foundingHistoryVisible: snapshot.foundingHistoryVisible,
      );
      _emit(
        state.copyWith(
          snapshot: _repository.snapshot,
          clearRequestedHaloVisible: true,
        ),
      );
    } on SupporterApiException catch (error) {
      _emitApiFailure(error);
      _emit(state.copyWith(clearRequestedHaloVisible: true));
    } on Object catch (error, stackTrace) {
      // A failure outside the typed contract, such as a signer error, must
      // still end the save, or the recognition toggle stays disabled.
      addError(
        Reportable(error, context: SupporterReportableSites.setRecognition),
        stackTrace,
      );
      _emit(
        state.copyWith(
          status: SupporterStatus.error,
          failure: SupporterFailure.unknown,
          clearRequestedHaloVisible: true,
        ),
      );
    }
  }

  /// Fetch the available supporter tiers from the store.
  Future<void> loadTiers() => _loadTiers();

  /// Fetches the plans. After a checkout the store did not start, pass its
  /// [checkoutFailure]: the stale plans are dropped first, and the failure is
  /// reported once fresh ones arrive. With no plans to show, it only reports
  /// that the purchase did not happen.
  Future<void> _loadTiers({SupporterFailure? checkoutFailure}) async {
    final afterCheckout = checkoutFailure != null;
    _emit(
      state.copyWith(
        status: SupporterStatus.loading,
        tiers: afterCheckout ? const [] : null,
        awaitingPurchaseConfirmation: afterCheckout ? false : null,
        clearFailure: true,
      ),
    );
    try {
      final tiers = await _repository.validator.fetchProducts();
      if (isClosed) return;
      _emit(
        state.copyWith(
          tiers: tiers,
          failure: afterCheckout && tiers.isEmpty
              ? SupporterFailure.purchaseFailed
              : checkoutFailure,
          status: state.status == SupporterStatus.loading
              ? SupporterStatus.idle
              : state.status,
        ),
      );
    } on EntitlementException catch (e) {
      _emit(
        state.copyWith(
          status: SupporterStatus.error,
          failure: afterCheckout
              ? SupporterFailure.purchaseFailed
              : SupporterFailure.fromMessage(e.message),
        ),
      );
    } on Object catch (error, stackTrace) {
      addError(
        Reportable(error, context: SupporterReportableSites.loadTiers),
        stackTrace,
      );
      _emit(
        state.copyWith(
          status: SupporterStatus.error,
          failure: afterCheckout
              ? SupporterFailure.purchaseFailed
              : SupporterFailure.unknown,
        ),
      );
    }
  }

  /// Picks the plan the purchase button buys.
  void selectTier(String productId) =>
      _emit(state.copyWith(selectedProductId: productId));

  /// Begin a purchase for [productId].
  ///
  /// Pass [quotedTier], the plan on screen, so checkout buys it at that price
  /// and offer. If either changed in the store since it was shown, or the
  /// store does not return the plan, the plans reload and no purchase starts.
  Future<void> subscribe(String productId, {SupporterTier? quotedTier}) async {
    if (state.isBusy) return;
    _foregroundOperationRevision++;
    _emit(
      state.copyWith(
        status: SupporterStatus.purchasing,
        clearFailure: true,
        awaitingPurchaseConfirmation: true,
      ),
    );
    _recordEvent('supporter_subscribe_tapped');
    try {
      final entitlement = await _repository.purchase(
        productId,
        quotedTier: quotedTier,
      );
      if (isClosed) return;
      if (entitlement.isSupporter) {
        _finishPurchaseAnalytics(_SupporterPurchaseOutcome.succeeded);
      }
      // Canonical updates may arrive before the store future completes.
      if (!entitlement.isSupporter && !state.awaitingPurchaseConfirmation) {
        return;
      }
      _emit(
        state.copyWith(
          awaitingPurchaseConfirmation: !entitlement.isSupporter,
          entitlement: entitlement,
          status: entitlement.isSupporter
              ? SupporterStatus.active
              : SupporterStatus.confirming,
          clearFailure: true,
        ),
      );
    } on StoreOfferChangedException {
      _finishPurchaseAnalytics(_SupporterPurchaseOutcome.offerChanged);
      if (!isClosed) {
        await _loadTiers(checkoutFailure: SupporterFailure.offerChanged);
      }
    } on StoreProductNotFoundException {
      _finishPurchaseAnalytics(_SupporterPurchaseOutcome.failed);
      if (!isClosed) {
        await _loadTiers(checkoutFailure: SupporterFailure.purchaseFailed);
      }
    } on EntitlementException catch (e) {
      _finishPurchaseAnalytics(_SupporterPurchaseOutcome.fromError(e));
      _emit(
        state.copyWith(
          awaitingPurchaseConfirmation: false,
          status: SupporterStatus.idle,
          failure: SupporterFailure.fromMessage(e.message),
        ),
      );
    } on SupporterApiException catch (error) {
      _finishPurchaseAnalytics(_SupporterPurchaseOutcome.failed);
      _emitApiFailure(error);
    } on Object catch (error, stackTrace) {
      // A failure outside the typed contract must still end checkout, or the
      // plan buttons stay disabled behind the progress indicator.
      _finishPurchaseAnalytics(_SupporterPurchaseOutcome.failed);
      addError(
        Reportable(error, context: SupporterReportableSites.subscribe),
        stackTrace,
      );
      _emit(
        state.copyWith(
          awaitingPurchaseConfirmation: false,
          status: SupporterStatus.idle,
          failure: SupporterFailure.unknown,
        ),
      );
    }
  }

  /// Restore previous purchases tied to the store account.
  Future<void> restore() async {
    if (state.isBusy) return;
    _foregroundOperationRevision++;
    _emit(
      state.copyWith(status: SupporterStatus.restoring, clearFailure: true),
    );
    _recordEvent('supporter_restore_tapped');
    try {
      await _repository.restorePurchases();
      // The restored entitlement arrives on the repository stream; reset to idle
      // and let the stream listener surface the active status.
      if (isClosed) return;
      _emit(state.copyWith(status: SupporterStatus.idle));
      _recordEvent('supporter_restore_completed');
    } on EntitlementException catch (e) {
      _emit(
        state.copyWith(
          status: SupporterStatus.idle,
          failure: SupporterFailure.fromMessage(e.message),
        ),
      );
      _recordEvent('supporter_restore_failed');
    } on Object catch (error, stackTrace) {
      addError(
        Reportable(error, context: SupporterReportableSites.restore),
        stackTrace,
      );
      _emit(
        state.copyWith(
          status: SupporterStatus.idle,
          failure: SupporterFailure.unknown,
        ),
      );
      _recordEvent('supporter_restore_failed');
    }
  }

  void _finishPurchaseAnalytics(_SupporterPurchaseOutcome outcome) {
    if (!state.awaitingPurchaseConfirmation) return;
    _recordEvent(outcome.eventName);
  }

  void _recordEvent(String event) => unawaited(_sendEvent(event));

  Future<void> _sendEvent(String event) async {
    try {
      await _trackEvent(event);
    } on Object {
      Log.warning(
        'Supporter analytics delivery failed (event=$event)',
        name: 'SupporterCubit',
        category: LogCategory.system,
      );
    }
  }

  /// Recheck time-limited access when acting on an unlocked control.
  /// Crossing the expiry date alone produces no repository event.
  bool checkSupporterAccess() {
    if (state.isSupporter) return true;
    _emit(state.copyWith(entitlement: SupporterEntitlement.inactive));
    return false;
  }

  /// Dismiss the current failure banner.
  void dismissError() {
    _emit(state.copyWith(clearFailure: true));
  }

  void _emit(SupporterState nextState) {
    if (!isClosed) emit(nextState);
  }

  /// Ends checkout when a user-initiated purchase claim has settled.
  ///
  /// The [SupporterRepository.changes] stream also carries routine refreshes
  /// and recognition edits, so a non-supporter value there is not proof the
  /// purchase failed. [SupporterRepository.settledPurchases] only reports the
  /// claim, and only an in-flight foreground purchase is affected, so a
  /// background recovery or a restore never fails a checkout the user is
  /// watching.
  void _handleSettledPurchase(SupporterEntitlement entitlement) {
    if (isClosed || !state.awaitingPurchaseConfirmation) return;
    if (entitlement.isSupporter) {
      _finishPurchaseAnalytics(_SupporterPurchaseOutcome.succeeded);
      _emit(
        state.copyWith(
          awaitingPurchaseConfirmation: false,
          entitlement: entitlement,
          snapshot: _repository.snapshot,
          status: SupporterStatus.active,
          clearFailure: true,
        ),
      );
      return;
    }
    _finishPurchaseAnalytics(_SupporterPurchaseOutcome.failed);
    // The store already completed this purchase: report that Divine could not
    // confirm it, not a generic failure that invites buying again.
    _emit(
      state.copyWith(
        awaitingPurchaseConfirmation: false,
        entitlement: entitlement,
        snapshot: _repository.snapshot,
        status: SupporterStatus.error,
        failure: SupporterFailure.verificationUnavailable,
      ),
    );
  }

  void _handleEntitlementError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    _finishPurchaseAnalytics(_SupporterPurchaseOutcome.fromError(error));
    if (error is SupporterApiException) {
      _emitApiFailure(error);
    } else if (error is EntitlementException) {
      _emit(
        state.copyWith(
          awaitingPurchaseConfirmation: false,
          status: SupporterStatus.error,
          failure: SupporterFailure.fromMessage(error.message),
        ),
      );
    } else {
      addError(
        Reportable(error, context: SupporterReportableSites.purchaseUpdate),
        stackTrace,
      );
      _emit(
        state.copyWith(
          awaitingPurchaseConfirmation: false,
          status: SupporterStatus.error,
          failure: SupporterFailure.unknown,
        ),
      );
    }
  }

  Future<void> _refreshFromServer() async {
    final revision = _foregroundOperationRevision;
    try {
      final snapshot = await _repository.refreshFromServer();
      // The screen's initial refresh must not reset a purchase or restore
      // that the user started while that request was in flight.
      if (isClosed || revision != _foregroundOperationRevision) return;
      _emit(
        state.copyWith(
          entitlement: _repository.current,
          snapshot: snapshot,
          status: snapshot.entitlement.isSupporter
              ? SupporterStatus.active
              : SupporterStatus.idle,
          clearFailure: true,
        ),
      );
    } on SupporterApiException catch (error) {
      if (isClosed || revision != _foregroundOperationRevision) return;
      _emitApiFailure(error);
    }
  }

  void _emitApiFailure(SupporterApiException error) {
    if (isClosed) return;
    final failure = switch (error.kind) {
      SupporterApiFailureKind.ownershipConflict =>
        SupporterFailure.ownershipConflict,
      SupporterApiFailureKind.unavailable =>
        SupporterFailure.verificationUnavailable,
      _ => SupporterFailure.unknown,
    };
    _emit(
      state.copyWith(
        awaitingPurchaseConfirmation: false,
        status: SupporterStatus.error,
        failure: failure,
      ),
    );
  }

  @override
  Future<void> close() async {
    final entitlementCancelled = _entitlementSub?.cancel();
    final lifecycleCancelled = _lifecycleSub?.cancel();
    final settledCancelled = _settledPurchaseSub?.cancel();
    await super.close();
    await entitlementCancelled;
    await lifecycleCancelled;
    await settledCancelled;
  }

  static void _noopAnalytics(String _) {}
}
