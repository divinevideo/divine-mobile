// ABOUTME: Client-first EntitlementValidator backed by the in_app_purchase
// ABOUTME: plugin (StoreKit on iOS/macOS, Google Play Billing on Android).

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:iap_repository/src/entitlement_validator.dart';
import 'package:iap_repository/src/exceptions.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';
import 'package:models/models.dart';

/// The store product IDs Divine treats as supporter tiers, each with the
/// billing period it renews on.
///
/// These must exist in App Store Connect and the Google Play Console for real
/// purchases to work. If the store is available but returns no products,
/// [InAppPurchaseValidator.fetchProducts] returns an empty list.
///
/// All three plans grant the same entitlement; only the billing period and the
/// founding window differ. Neither store guarantees the order it returns
/// products in, so [InAppPurchaseValidator.fetchProducts] lists tiers in the
/// order they are declared here.
@visibleForTesting
const Map<String, SupporterBillingPeriod> supporterProducts =
    <String, SupporterBillingPeriod>{
      'divine.supporter.monthly': SupporterBillingPeriod.monthly,
      'divine.supporter.annual': SupporterBillingPeriod.annual,
      'divine.supporter.founding.annual': SupporterBillingPeriod.annual,
    };

/// The product ids in [supporterProducts], in display order.
@visibleForTesting
Set<String> get supporterProductIds => supporterProducts.keys.toSet();

// TODO(confirmation): provisional id (#8278). Neither store has a Divine
// Confirmation product yet, and its id and packaging are still open
// (divinevideo/divine-supporters#22), so the store reports it as not found
// and the purchase screen shows it as unavailable until one exists.
/// The store product IDs Divine sells Divine Confirmation under.
///
/// Kept apart from [supporterProducts] so the Supporter screen never lists
/// it as a plan; [InAppPurchaseValidator.fetchConfirmationProducts] asks for
/// these alone. Unlike the supporter plans, the billing period comes from
/// the store's own product details.
@visibleForTesting
const Set<String> confirmationProductIds = <String>{
  'divine.confirmation.annual',
};

/// The error StoreKit raises, instead of opening checkout, while the same
/// product still has an unfinished transaction.
const _unfinishedPurchaseCode = 'storekit_duplicate_product_object';

/// How `in_app_purchase_android` names Google Play's `BILLING_UNAVAILABLE`
/// in a failed purchase's error message: the build was not installed by Play
/// (a Zapstore or GitHub APK), or this Play account cannot buy.
const _playBillingUnavailable = 'BillingResponse.billingUnavailable';

/// Reported when the store itself fails a restore (StoreKit finds an
/// entitlement it cannot verify, or Google Play cannot query purchases).
const _storeRestoreFailure = 'The store could not restore purchases.';

/// [EntitlementValidator] backed by the `in_app_purchase` plugin.
///
/// Purchase results arrive asynchronously on [InAppPurchase.purchaseStream];
/// [purchase] bridges that into a single Future using a [Completer]. This keeps
/// the public surface Future-based while still honoring the store's delivery
/// model.
class InAppPurchaseValidator implements EntitlementValidator {
  /// Creates an [InAppPurchaseValidator].
  ///
  /// [store] is injectable for tests; production code passes
  /// [InAppPurchase.instance].
  InAppPurchaseValidator({
    InAppPurchase? store,
    @visibleForTesting Set<String>? productIds,
  }) : _store = store ?? InAppPurchase.instance,
       _productIds = productIds ?? supporterProductIds;

  final InAppPurchase _store;
  final Set<String> _productIds;

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final StreamController<SupporterEntitlement> _entitlementController =
      StreamController<SupporterEntitlement>.broadcast();
  final StreamController<EntitlementLifecycle> _lifecycleController =
      StreamController<EntitlementLifecycle>.broadcast();
  final StreamController<SupporterPurchaseProof> _proofController =
      StreamController<SupporterPurchaseProof>.broadcast();

  /// Pending purchase listeners keyed by product id, awaiting the matching
  /// result on the purchase stream.
  final Map<String, _PendingPurchase> _pendingPurchases = {};
  final Map<String, PurchaseDetails> _unacknowledgedPurchases = {};
  _RestoreContext? _restoreContext;

  bool _listening = false;

  @override
  void startListening() => _ensureListening();

  void _ensureListening() {
    if (_listening) return;
    _listening = true;
    _subscription = _store.purchaseStream.listen(
      _handlePurchaseStream,
      onError: _handleStreamError,
    );
  }

  void _handleStreamError(Object _, StackTrace stackTrace) {
    const exception = PurchaseFailedException(
      null,
      'The store purchase stream failed. Please try again.',
    );
    for (final pending in _pendingPurchases.values) {
      if (pending.completer != null && !pending.completer!.isCompleted) {
        pending.completer!.completeError(exception, stackTrace);
      }
    }
    _pendingPurchases.clear();
    _entitlementController.addError(exception, stackTrace);
  }

  void _handlePurchaseStream(List<PurchaseDetails> purchases) {
    purchases.forEach(_processPurchase);
  }

  Future<void> _processPurchase(PurchaseDetails purchase) async {
    final pending =
        _pendingPurchases.remove(purchase.productID) ??
        _takeUnnamedCheckoutResult(purchase);
    final context = pending == null && _restoreContext != null
        ? _PurchaseContext(
            capturedPubkey: _restoreContext!.capturedPubkey,
            attemptId: _restoreContext!.attemptId,
            silent: _restoreContext!.silent,
          )
        : pending;
    switch (purchase.status) {
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        if (context != null && !context.silent) {
          _lifecycleController.add(EntitlementLifecycle.confirming);
        }
        final proof = _proofFromPurchase(purchase, context);
        _unacknowledgedPurchases[proof.attemptId] = purchase;
        _proofController.add(proof);
        // A store result is not a Divine entitlement. The repository will
        // emit the canonical response after Worker verification.
        pending?.completer?.complete(SupporterEntitlement.inactive);
      case PurchaseStatus.error:
        final exception = purchase.error?.message == _playBillingUnavailable
            ? const StoreUnavailableException()
            : PurchaseFailedException(
                purchase.error?.code,
                purchase.error?.message ?? 'Purchase failed.',
              );
        pending?.completer?.completeError(exception);
        if (context?.silent != true) {
          _entitlementController.addError(exception);
        }
      case PurchaseStatus.canceled:
        const exception = PurchaseFailedException(
          'cancelled',
          'Purchase was cancelled.',
        );
        pending?.completer?.completeError(exception);
      case PurchaseStatus.pending:
        // Still pending parental approval / payment settlement; keep waiting
        // for the same completer on the next stream event.
        if (pending != null) {
          _pendingPurchases[purchase.productID] = pending;
        }
        if (context != null && !context.silent) {
          _lifecycleController.add(EntitlementLifecycle.pending);
        }
    }
  }

  /// Google Play reports a checkout that ended without a purchase (cancelled,
  /// or failed before one existed) with an empty product id, so it can only
  /// belong to the one purchase in flight.
  _PendingPurchase? _takeUnnamedCheckoutResult(PurchaseDetails purchase) {
    if (purchase.productID.isNotEmpty || _pendingPurchases.length != 1) {
      return null;
    }
    return switch (purchase.status) {
      PurchaseStatus.canceled || PurchaseStatus.error =>
        _pendingPurchases.remove(_pendingPurchases.keys.single),
      _ => null,
    };
  }

  bool get _isAppleStorePlatform =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  SupporterPurchaseProof _proofFromPurchase(
    PurchaseDetails purchase,
    _PurchaseContext? context,
  ) {
    final transactionId = purchase.purchaseID;
    final proofIdentity = transactionId == null || transactionId.isEmpty
        ? purchase.verificationData.serverVerificationData
        : transactionId;
    final proofDigest = sha256.convert(utf8.encode(proofIdentity));
    final attemptId = 'store-${purchase.productID}:$proofDigest';
    return SupporterPurchaseProof(
      attemptId: attemptId,
      store: _isAppleStorePlatform ? 'apple' : 'google',
      productId: purchase.productID,
      serverVerificationData: purchase.verificationData.serverVerificationData,
      localVerificationData: purchase.verificationData.localVerificationData,
      transactionId: transactionId,
      capturedPubkey: context?.capturedPubkey,
      silent: context?.silent ?? false,
    );
  }

  @override
  Future<bool> get isAvailable => _store.isAvailable();

  @override
  Future<List<SupporterTier>> fetchProducts() => _fetchTiers(_productIds);

  @override
  Future<List<SupporterTier>> fetchConfirmationProducts() =>
      _fetchTiers(confirmationProductIds);

  Future<List<SupporterTier>> _fetchTiers(Set<String> productIds) async {
    if (!await _store.isAvailable()) {
      throw const StoreUnavailableException();
    }
    if (productIds.isEmpty) return const <SupporterTier>[];
    final response = await _store.queryProductDetails(productIds);
    final displayOrder = productIds.toList();
    return response.productDetails.map(_tierFromProduct).toList()..sort(
      (a, b) => displayOrder
          .indexOf(a.productId)
          .compareTo(displayOrder.indexOf(b.productId)),
    );
  }

  SupporterTier _tierFromProduct(ProductDetails product) => SupporterTier(
    productId: product.id,
    title: _planName(product),
    price: product.price,
    currencyCode: product.currencyCode,
    description: product.description,
    billingPeriod:
        supporterProducts[product.id] ??
        (confirmationProductIds.contains(product.id)
            ? _storeBillingPeriod(product)
            : null),
  );

  /// The renewal period the store reports for [product], or null when it
  /// reports none Divine can name, so the label shows no period rather than
  /// a guess. StoreKit 1 product details carry none here: the app never
  /// re-enables StoreKit 1 over the plugin's StoreKit 2 default.
  SupporterBillingPeriod? _storeBillingPeriod(ProductDetails product) {
    return switch (product) {
      AppStoreProduct2Details(:final sk2Product) => switch (sk2Product
          .subscription
          ?.subscriptionPeriod) {
        SK2SubscriptionPeriod(
          value: 1,
          unit: SK2SubscriptionPeriodUnit.month,
        ) =>
          SupporterBillingPeriod.monthly,
        SK2SubscriptionPeriod(value: 1, unit: SK2SubscriptionPeriodUnit.year) =>
          SupporterBillingPeriod.annual,
        _ => null,
      },
      GooglePlayProductDetails() => _playBillingPeriod(product),
      _ => null,
    };
  }

  /// Play lists one product details per offer and prices it from the offer's
  /// first pricing phase, so a period is named only when that phase is the
  /// whole offer. Behind an introductory phase, no one period fits the price
  /// shown.
  SupporterBillingPeriod? _playBillingPeriod(GooglePlayProductDetails product) {
    final index = product.subscriptionIndex;
    final offers = product.productDetails.subscriptionOfferDetails;
    if (index == null || offers == null || index >= offers.length) return null;
    final phases = offers[index].pricingPhases;
    if (phases.length != 1) return null;
    return switch (phases.single.billingPeriod) {
      'P1M' => SupporterBillingPeriod.monthly,
      'P1Y' => SupporterBillingPeriod.annual,
      _ => null,
    };
  }

  /// Google Play appends the app name to a product's title ("Divine Supporter
  /// (Divine)"); its `name` is the plan alone. StoreKit titles carry no suffix.
  String _planName(ProductDetails product) =>
      product is GooglePlayProductDetails
      ? product.productDetails.name
      : product.title;

  @override
  Future<SupporterEntitlement> purchase(
    String productId, {
    String? capturedPubkey,
    String? attemptId,
  }) async {
    if (!await _store.isAvailable()) {
      throw const StoreUnavailableException();
    }
    _ensureListening();

    final completer = Completer<SupporterEntitlement>();
    _pendingPurchases[productId] = _PendingPurchase(
      completer: completer,
      capturedPubkey: capturedPubkey,
      attemptId: attemptId ?? 'store-${DateTime.now().microsecondsSinceEpoch}',
    );

    final bool initiated;
    try {
      final productDetails = await _store.queryProductDetails({productId});
      final product = productDetails.productDetails.isEmpty
          ? null
          : productDetails.productDetails.first;

      initiated = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(
          productDetails: product ?? _placeholderProduct(productId),
        ),
      );
    } on PlatformException catch (error) {
      // The store ended this attempt with an error instead of a result. Drop
      // it, so a late delivery of the plan is handled as a background
      // purchase rather than as this checkout.
      _pendingPurchases.remove(productId);
      throw _purchaseFailure(error);
    }
    if (!initiated) {
      _pendingPurchases.remove(productId);
      throw const PurchaseFailedException(
        'not_started',
        'Store did not start the purchase.',
      );
    }
    return completer.future;
  }

  EntitlementException _purchaseFailure(PlatformException error) {
    if (error.code == _unfinishedPurchaseCode) {
      return const PurchasePendingException();
    }
    return PurchaseFailedException(error.code, 'The store purchase failed.');
  }

  /// A fallback [ProductDetails] used only to satisfy [PurchaseParam] when the
  /// product was fetched by id at purchase time but the store didn't return
  /// its details. The store will reject the purchase if the id is invalid.
  ProductDetails _placeholderProduct(String productId) {
    return ProductDetails(
      id: productId,
      title: 'Divine Supporter',
      description: '',
      price: '',
      rawPrice: 0,
      currencyCode: '',
    );
  }

  @override
  Future<SupporterEntitlement> restorePurchases({
    String? capturedPubkey,
    String? attemptId,
    bool silent = false,
  }) async {
    if (!await _store.isAvailable()) {
      throw const StoreUnavailableException();
    }
    _ensureListening();
    _restoreContext = _RestoreContext(
      capturedPubkey: capturedPubkey,
      attemptId:
          attemptId ?? 'restore-${DateTime.now().microsecondsSinceEpoch}',
      silent: silent,
    );
    try {
      await _store.restorePurchases();
    } on PlatformException {
      throw const RestoreFailedException(_storeRestoreFailure);
    } on InAppPurchaseException {
      throw const RestoreFailedException(_storeRestoreFailure);
    } finally {
      _restoreContext = null;
    }

    // Restored purchases are delivered on the purchase stream. We resolve to
    // inactive synchronously and rely on the stream + repository cache to
    // surface any restored entitlement, keeping restore non-blocking.
    return SupporterEntitlement.inactive;
  }

  @override
  Stream<SupporterEntitlement> get entitlementChanges =>
      _entitlementController.stream;

  @override
  Stream<SupporterPurchaseProof> get purchaseProofChanges =>
      _proofController.stream;

  @override
  Future<void> completePurchase(SupporterPurchaseProof proof) async {
    final purchase = _unacknowledgedPurchases[proof.attemptId];
    if (purchase == null) return;
    // StoreKit 2 sets pendingCompletePurchase=false for restored transactions,
    // including those redelivered after a crash before finishTransaction.
    final restoredApplePurchase =
        _isAppleStorePlatform && purchase.status == PurchaseStatus.restored;
    if (!purchase.pendingCompletePurchase && !restoredApplePurchase) return;
    await _store.completePurchase(purchase);
    _unacknowledgedPurchases.remove(proof.attemptId);
  }

  @override
  Stream<EntitlementLifecycle> get lifecycleChanges =>
      _lifecycleController.stream;

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _listening = false;
    unawaited(_entitlementController.close());
    unawaited(_lifecycleController.close());
    unawaited(_proofController.close());
  }
}

class _PurchaseContext {
  const _PurchaseContext({
    required this.capturedPubkey,
    required this.attemptId,
    this.completer,
    this.silent = false,
  });

  final Completer<SupporterEntitlement>? completer;
  final String? capturedPubkey;
  final String attemptId;
  final bool silent;
}

typedef _PendingPurchase = _PurchaseContext;

class _RestoreContext {
  const _RestoreContext({
    required this.capturedPubkey,
    required this.attemptId,
    required this.silent,
  });

  final String? capturedPubkey;
  final String attemptId;
  final bool silent;
}
