// ABOUTME: Tests for ConfirmationPurchaseCubit: loading the store product,
// ABOUTME: buying and restoring Divine Confirmation, and the access re-reads.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/verify/confirmation_purchase_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:profile_repository/profile_repository.dart';

const _product = SupporterTier(
  productId: 'divine.confirmation.test',
  title: 'Divine Confirmation',
  // The store's localized string; the app never computes a price.
  price: 'localized-store-price',
  billingPeriod: SupporterBillingPeriod.annual,
);

/// [_product] after the store changed its price.
const _repricedProduct = SupporterTier(
  productId: 'divine.confirmation.test',
  title: 'Divine Confirmation',
  price: 'new-localized-store-price',
  billingPeriod: SupporterBillingPeriod.annual,
);

const _activeSupporter = SupporterEntitlement(
  productId: 'divine.supporter.monthly',
  source: EntitlementSource.server,
);

const ConfirmationAccess _has = ConfirmationAccess.has;
const ConfirmationAccess _hasNot = ConfirmationAccess.hasNot;

/// Started, with the product loaded and the verifier saying "has not".
const _ready = ConfirmationPurchaseState(
  status: ConfirmationPurchaseStatus.ready,
  product: _product,
  access: _hasNot,
);

ConfirmationPurchaseState _at(
  ConfirmationPurchaseStatus status, {
  ConfirmationAccess access = _hasNot,
  ConfirmationPurchaseFailure? failure,
}) => _ready.copyWith(status: status, access: access, failure: failure);

final Matcher _reportedStateError = isA<Reportable<Object>>().having(
  (error) => error.unwrap(),
  'unwrap',
  isA<StateError>(),
);

/// A store failure that took no payment.
const _storeError = PurchaseFailedException('error', 'The store failed.');

const _refusal = SupporterApiException(
  SupporterApiFailureKind.requestFailed,
  'The supporter request could not be completed.',
  statusCode: 400,
);

class _FakeValidator extends Fake implements EntitlementValidator {
  List<SupporterTier> products = const [_product];
  Object? fetchError;
  int fetchCalls = 0;
  final lifecycle = StreamController<EntitlementLifecycleChange>.broadcast();

  @override
  Future<List<SupporterTier>> fetchConfirmationProducts() async {
    fetchCalls++;
    if (fetchError != null) throw fetchError!;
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

  final purchased = <String>[];
  final quoted = <SupporterTier?>[];

  /// When set, what the repository waits on before the store can open.
  Completer<void>? beforeStore;
  bool unfinishedPurchase = false;
  bool claimInFlight = false;

  @override
  bool hasUnfinishedPurchase(Set<String> productIds) => unfinishedPurchase;

  @override
  bool hasClaimInFlight(String productId) => claimInFlight;
  Completer<SupporterEntitlement>? purchaseCompleter;
  Object? purchaseError;
  SupporterEntitlement purchaseResult = SupporterEntitlement.inactive;

  int restoreCalls = 0;
  Completer<SupporterEntitlement>? restoreCompleter;
  Object? restoreError;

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
    // Returns before the store for a Supporter, as the real one does.
    if (purchaseResult.isSupporter) return purchaseResult;
    await beforeStore?.future;
    if (canOpenStore != null && !canOpenStore()) {
      throw const PurchaseFailedException('cancelled', 'Never opened.');
    }
    purchased.add(productId);
    quoted.add(quotedTier);
    if (purchaseError != null) throw purchaseError!;
    return purchaseCompleter?.future ?? purchaseResult;
  }

  @override
  Future<SupporterEntitlement> restorePurchases() async {
    restoreCalls++;
    if (restoreError != null) throw restoreError!;
    return restoreCompleter?.future ?? SupporterEntitlement.inactive;
  }

  Future<void> closeStreams() async {
    await changesController.close();
    await settledController.close();
    await restoredController.close();
    await validator.lifecycle.close();
  }
}

/// An access reader answering from [answers] in turn, repeating the last
/// one, and recording whether each read asked for a fresh answer.
class _AccessReader {
  _AccessReader(this.answers);

  final List<ConfirmationAccess> answers;
  final reads = <bool>[];
  Object? error;

  Future<ConfirmationAccess> call({bool refresh = false}) async {
    reads.add(refresh);
    if (error != null) throw error!;
    return answers[(reads.length - 1).clamp(0, answers.length - 1)];
  }
}

/// The check that may ask the signer, answering from [answers] in turn and
/// repeating the last one. Buying asks it first, and a settled claim again.
class _AccessCheck {
  _AccessCheck(this.answers);

  final List<ConfirmationAccess> answers;
  int calls = 0;
  Object? error;
  Completer<ConfirmationAccess>? completer;

  Future<ConfirmationAccess> call() async {
    calls++;
    if (error != null) throw error!;
    if (completer case final completer?) return completer.future;
    return answers[(calls - 1).clamp(0, answers.length - 1)];
  }
}

void main() {
  late _FakeRepository repository;
  late _AccessReader access;
  late _AccessCheck check;

  setUp(() {
    repository = _FakeRepository();
    access = _AccessReader([_hasNot]);
    check = _AccessCheck([_hasNot]);
  });

  tearDown(() => repository.closeStreams());

  ConfirmationPurchaseCubit build() => ConfirmationPurchaseCubit(
    repository: repository,
    readConfirmationAccess: access.call,
    checkConfirmationAccess: () => check(),
  );

  /// Starts [cubit] and lets its first reads land.
  Future<void> start(ConfirmationPurchaseCubit cubit) async {
    cubit.start(loadStore: true);
    await pumpEventQueue();
  }

  /// Starts [cubit], taps buy, and lets the store answer.
  Future<void> buy(ConfirmationPurchaseCubit cubit) async {
    await start(cubit);
    unawaited(cubit.buy());
    await pumpEventQueue();
  }

  Future<void> settle() async {
    repository.settledController.add(SupporterEntitlement.inactive);
    await pumpEventQueue();
  }

  group(ConfirmationPurchaseCubit, () {
    group('start', () {
      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'reads the remembered access answer, then loads the product',
        build: build,
        act: start,
        expect: () => [
          const ConfirmationPurchaseState(access: _hasNot),
          _ready,
        ],
        verify: (_) => expect(access.reads, equals([false])),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'is unavailable while the store has no Confirmation product',
        setUp: () => repository.validator.products = const [],
        build: build,
        act: start,
        expect: () => [
          const ConfirmationPurchaseState(access: _hasNot),
          const ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.unavailable,
            access: _hasNot,
          ),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'is unavailable when the store cannot be reached',
        setUp: () =>
            repository.validator.fetchError = const StoreUnavailableException(),
        build: build,
        act: start,
        expect: () => [
          const ConfirmationPurchaseState(access: _hasNot),
          const ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.unavailable,
            access: _hasNot,
          ),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'reports an unexpected store failure and is unavailable',
        setUp: () => repository.validator.fetchError = StateError('broken'),
        build: build,
        act: start,
        expect: () => [
          const ConfirmationPurchaseState(access: _hasNot),
          const ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.unavailable,
            access: _hasNot,
          ),
        ],
        errors: () => [_reportedStateError],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'does not ask the store on a build no store can bill',
        build: build,
        act: (cubit) async {
          cubit.start(loadStore: false);
          await pumpEventQueue();
        },
        expect: () => [
          const ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.unavailable,
          ),
          const ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.unavailable,
            access: _hasNot,
          ),
        ],
        verify: (_) => expect(repository.validator.fetchCalls, 0),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'has Confirmation when the verifier says so',
        setUp: () => access = _AccessReader([_has]),
        build: build,
        act: start,
        expect: () => [
          const ConfirmationPurchaseState(access: _has),
          _ready.copyWith(access: _has),
        ],
        verify: (cubit) {
          expect(cubit.state.hasConfirmation, isTrue);
          expect(cubit.state.canBuy, isFalse);
        },
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a failed access read leaves the answer unknown',
        setUp: () => access.error = Exception('signer unavailable'),
        build: build,
        act: start,
        expect: () => [
          const ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.ready,
            product: _product,
          ),
        ],
        verify: (cubit) => expect(cubit.state.canBuy, isTrue),
      );
    });

    group('buy', () {
      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'opens checkout for the loaded product',
        setUp: () => repository.purchaseCompleter = Completer(),
        build: build,
        seed: () => _ready,
        act: buy,
        expect: () => [_at(ConfirmationPurchaseStatus.purchasing)],
        verify: (_) => expect(repository.quoted, equals([_product])),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'waits for Divine once the store finishes',
        build: build,
        seed: () => _ready,
        act: buy,
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.confirming),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'succeeds once the verifier confirms a claim Divine accepted',
        setUp: () => check = _AccessCheck([_hasNot, _has]),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          await settle();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.confirming),
          _at(ConfirmationPurchaseStatus.confirming, access: _has),
          _at(ConfirmationPurchaseStatus.success, access: _has),
        ],
        verify: (_) {
          expect(access.reads, equals([false]));
          expect(check.calls, 2);
        },
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a claim Divine accepted that the verifier does not yet confirm is '
        'received, not success',
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          await settle();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.confirming),
          _at(ConfirmationPurchaseStatus.receivedNotActive),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a received purchase succeeds when a later read confirms it',
        setUp: () => access = _AccessReader([_hasNot, _has]),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          await settle();
          repository.changesController.add(SupporterEntitlement.inactive);
          await pumpEventQueue();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.confirming),
          _at(ConfirmationPurchaseStatus.receivedNotActive),
          _at(ConfirmationPurchaseStatus.success, access: _has),
        ],
      );

      test('an unknown settlement answer is received, not success', () async {
        check = _AccessCheck([_hasNot, ConfirmationAccess.unknown]);
        final cubit = build();
        addTearDown(cubit.close);

        await buy(cubit);
        await settle();

        expect(
          cubit.state.status,
          ConfirmationPurchaseStatus.receivedNotActive,
        );
        expect(cubit.state.access, _hasNot);
        expect(cubit.state.canBuy, isFalse);
      });

      test(
        'a remembered has cannot make an unknown settlement succeed',
        () async {
          final initialAccess = Completer<ConfirmationAccess>();
          check = _AccessCheck([_hasNot, ConfirmationAccess.unknown]);
          final cubit = ConfirmationPurchaseCubit(
            repository: repository,
            readConfirmationAccess: ({bool refresh = false}) =>
                initialAccess.future,
            checkConfirmationAccess: check.call,
          );
          addTearDown(cubit.close);
          await buy(cubit);
          initialAccess.complete(_has);
          await pumpEventQueue();
          expect(cubit.state.access, _has);
          expect(cubit.state.status, ConfirmationPurchaseStatus.confirming);

          await settle();

          expect(
            cubit.state.status,
            ConfirmationPurchaseStatus.receivedNotActive,
          );
          expect(cubit.state.access, _has);
          expect(cubit.state.canBuy, isFalse);
        },
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a claim settling before the store returns still succeeds',
        setUp: () {
          repository.purchaseCompleter = Completer();
          check = _AccessCheck([_hasNot, _has]);
        },
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          await settle();
          repository.purchaseCompleter!.complete(SupporterEntitlement.inactive);
          await pumpEventQueue();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.confirming),
          _at(ConfirmationPurchaseStatus.confirming, access: _has),
          _at(ConfirmationPurchaseStatus.success, access: _has),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a settled claim outside a checkout changes nothing',
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          await settle();
        },
        expect: () => const <ConfirmationPurchaseState>[],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'shows the store waiting for approval',
        setUp: () => repository.purchaseCompleter = Completer(),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          repository.validator.lifecycle.add((
            lifecycle: EntitlementLifecycle.pending,
            productId: _product.productId,
          ));
          await pumpEventQueue();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.pending),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        // A restore reports each restored purchase as confirming.
        'ignores store updates outside a checkout',
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          repository.validator.lifecycle.add((
            lifecycle: EntitlementLifecycle.confirming,
            productId: _product.productId,
          ));
          await pumpEventQueue();
        },
        expect: () => const <ConfirmationPurchaseState>[],
      );

      for (final (name, error, failure) in [
        (
          'a cancelled checkout',
          const PurchaseFailedException('cancelled', 'Purchase was cancelled.'),
          ConfirmationPurchaseFailure.cancelled,
        ),
        (
          'a failed checkout',
          const PurchaseFailedException('declined', 'The purchase failed.'),
          ConfirmationPurchaseFailure.purchaseFailed,
        ),
        (
          'a store that became unavailable',
          const StoreUnavailableException(),
          ConfirmationPurchaseFailure.storeUnavailable,
        ),
        (
          'an unfinished earlier purchase',
          const PurchasePendingException(),
          ConfirmationPurchaseFailure.purchasePending,
        ),
        (
          'Divine unreachable before the store opens',
          const SupporterApiException(
            SupporterApiFailureKind.unavailable,
            'Supporter verification is not configured.',
          ),
          ConfirmationPurchaseFailure.serviceUnavailable,
        ),
        (
          'an unfinished purchase owned by another account',
          const SupporterApiException(
            SupporterApiFailureKind.ownershipConflict,
            'An unfinished store purchase belongs to another Divine account.',
          ),
          ConfirmationPurchaseFailure.ownershipConflict,
        ),
      ]) {
        blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
          '$name returns to the offer, naming why',
          setUp: () => repository.purchaseError = error,
          build: build,
          seed: () => _ready,
          act: buy,
          expect: () => [
            _at(ConfirmationPurchaseStatus.purchasing),
            _at(ConfirmationPurchaseStatus.ready, failure: failure),
          ],
        );
      }

      for (final (name, error, failure) in [
        (
          'a changed price or offer',
          const StoreOfferChangedException(),
          ConfirmationPurchaseFailure.offerChanged,
        ),
        (
          'a product the store no longer returns',
          const StoreProductNotFoundException(),
          ConfirmationPurchaseFailure.purchaseFailed,
        ),
      ]) {
        blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
          '$name loads the product again, naming why',
          setUp: () => repository.purchaseError = error,
          build: build,
          seed: () => _ready,
          act: (cubit) async {
            await start(cubit);
            repository.validator.products = const [_repricedProduct];
            await cubit.buy();
          },
          expect: () => [
            _at(ConfirmationPurchaseStatus.purchasing),
            const ConfirmationPurchaseState(access: _hasNot),
            ConfirmationPurchaseState(
              status: ConfirmationPurchaseStatus.ready,
              product: _repricedProduct,
              access: _hasNot,
              failure: failure,
            ),
          ],
        );

        blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
          '$name offers nothing when the store then has no product',
          setUp: () => repository.purchaseError = error,
          build: build,
          seed: () => _ready,
          act: (cubit) async {
            await start(cubit);
            repository.validator.products = const [];
            await cubit.buy();
          },
          expect: () => [
            _at(ConfirmationPurchaseStatus.purchasing),
            const ConfirmationPurchaseState(access: _hasNot),
            const ConfirmationPurchaseState(
              status: ConfirmationPurchaseStatus.unavailable,
              access: _hasNot,
              failure: ConfirmationPurchaseFailure.purchaseFailed,
            ),
          ],
        );
      }

      for (final (name, error, failure) in [
        (
          'Divine refusing the product',
          _refusal,
          ConfirmationPurchaseFailure.refused,
        ),
        (
          'Divine failing to answer',
          const SupporterApiException(
            SupporterApiFailureKind.unavailable,
            'Supporter verification is unavailable. Try again later.',
            statusCode: 503,
          ),
          ConfirmationPurchaseFailure.notConfirmed,
        ),
        (
          'a dropped connection',
          const SupporterApiException(
            SupporterApiFailureKind.requestFailed,
            'The supporter request could not be completed.',
          ),
          ConfirmationPurchaseFailure.notConfirmed,
        ),
        (
          'a purchase bound to another account',
          const SupporterApiException(
            SupporterApiFailureKind.ownershipConflict,
            'This store purchase belongs to another Divine account.',
          ),
          ConfirmationPurchaseFailure.ownershipConflict,
        ),
      ]) {
        blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
          '$name after the store took the purchase ends checkout, naming why',
          build: build,
          seed: () => _ready,
          act: (cubit) async {
            await buy(cubit);
            repository.changesController.addError(error);
            await pumpEventQueue();
          },
          expect: () => [
            _at(ConfirmationPurchaseStatus.purchasing),
            _at(ConfirmationPurchaseStatus.confirming),
            _at(ConfirmationPurchaseStatus.ready, failure: failure).copyWith(
              hasUnclaimedPurchase:
                  failure != ConfirmationPurchaseFailure.ownershipConflict,
            ),
          ],
          verify: (cubit) {
            expect(
              cubit.state.canBuy,
              failure == ConfirmationPurchaseFailure.ownershipConflict,
            );
            expect(cubit.state.canRestore, isTrue);
          },
        );
      }

      test('a payment Divine could not accept keeps Buy away once the '
          'message is dismissed', () async {
        final cubit = build();
        addTearDown(cubit.close);
        await buy(cubit);
        repository.changesController.addError(_refusal);
        await pumpEventQueue();

        cubit.dismissError();

        expect(cubit.state.canBuy, isFalse);
        expect(cubit.state.canRestore, isTrue);
      });

      test("another product's update does not touch this checkout", () async {
        repository.purchaseCompleter = Completer();
        final cubit = build();
        addTearDown(cubit.close);
        await buy(cubit);

        repository.validator.lifecycle.add((
          lifecycle: EntitlementLifecycle.confirming,
          productId: 'divine.supporter.monthly',
        ));
        await pumpEventQueue();

        expect(cubit.state, _at(ConfirmationPurchaseStatus.purchasing));
      });

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'reports an unexpected checkout failure',
        setUp: () => repository.purchaseError = StateError('broken'),
        build: build,
        seed: () => _ready,
        act: buy,
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(
            ConfirmationPurchaseStatus.ready,
            failure: ConfirmationPurchaseFailure.unknown,
          ),
        ],
        errors: () => [_reportedStateError],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        // The repository returns before opening the store for a Supporter.
        'a Supporter is not charged and, once the verifier agrees, has '
        'Confirmation',
        setUp: () {
          repository.purchaseResult = _activeSupporter;
          access = _AccessReader([_hasNot, _has]);
        },
        build: build,
        seed: () => _ready,
        act: buy,
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.purchasing, access: _has),
          _at(ConfirmationPurchaseStatus.ready, access: _has),
        ],
        verify: (cubit) {
          expect(access.reads, equals([false, true]));
          expect(cubit.state.hasConfirmation, isTrue);
        },
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a Supporter the verifier does not yet confirm is told it is not '
        'active, with nothing to buy',
        setUp: () => repository.purchaseResult = _activeSupporter,
        build: build,
        seed: () => _ready,
        act: buy,
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.includedNotActive),
        ],
        verify: (cubit) {
          expect(cubit.state.hasConfirmation, isFalse);
          expect(cubit.state.canBuy, isFalse);
        },
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        '"not active yet" clears when a later read says has',
        setUp: () {
          repository.purchaseResult = _activeSupporter;
          access = _AccessReader([_hasNot, _hasNot, _has]);
        },
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          repository.changesController.add(SupporterEntitlement.inactive);
          await pumpEventQueue();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.includedNotActive),
          _at(ConfirmationPurchaseStatus.ready, access: _has),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        '"not active yet" holds while later reads still say has not',
        setUp: () => repository.purchaseResult = _activeSupporter,
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          repository.changesController.add(SupporterEntitlement.inactive);
          await pumpEventQueue();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.purchasing),
          _at(ConfirmationPurchaseStatus.includedNotActive),
        ],
        verify: (_) => expect(access.reads, equals([false, true, true])),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'does nothing while a checkout is open',
        setUp: () => repository.purchaseCompleter = Completer(),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          await cubit.buy();
        },
        expect: () => [_at(ConfirmationPurchaseStatus.purchasing)],
        verify: (_) => expect(repository.purchased, hasLength(1)),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'does nothing without a product',
        setUp: () => repository.validator.products = const [],
        build: build,
        act: (cubit) async {
          await start(cubit);
          await cubit.buy();
        },
        skip: 2,
        expect: () => const <ConfirmationPurchaseState>[],
        verify: (_) => expect(repository.purchased, isEmpty),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'does nothing for someone who has Confirmation',
        setUp: () => access = _AccessReader([_has]),
        build: build,
        seed: () => _ready.copyWith(access: _has),
        act: (cubit) async {
          await start(cubit);
          await cubit.buy();
        },
        expect: () => const <ConfirmationPurchaseState>[],
        verify: (_) => expect(repository.purchased, isEmpty),
      );

      group('asks the verifier before opening the store', () {
        test('someone who already has Confirmation is not charged', () async {
          access = _AccessReader([ConfirmationAccess.unknown]);
          check = _AccessCheck([_has]);
          final cubit = build();
          addTearDown(cubit.close);

          await buy(cubit);

          expect(repository.purchased, isEmpty);
          expect(cubit.state, _ready.copyWith(access: _has));
          expect(cubit.state.hasConfirmation, isTrue);
        });

        for (final (name, setUpCheck) in [
          (
            'an unknown answer',
            () => check = _AccessCheck([ConfirmationAccess.unknown, _hasNot]),
          ),
          (
            'a failed check',
            () => check.error = Exception('signer unavailable'),
          ),
        ]) {
          test('$name opens nothing, and can be tried again', () async {
            setUpCheck();
            repository.purchaseCompleter = Completer();
            final cubit = build();
            addTearDown(cubit.close);

            await buy(cubit);

            expect(repository.purchased, isEmpty);
            expect(
              cubit.state,
              _at(
                ConfirmationPurchaseStatus.ready,
                failure: ConfirmationPurchaseFailure.serviceUnavailable,
              ),
            );

            check.error = null;
            unawaited(cubit.buy());
            await pumpEventQueue();

            expect(repository.purchased, hasLength(1));
            expect(cubit.state, _at(ConfirmationPurchaseStatus.purchasing));
          });
        }

        test('the store waits for the answer', () async {
          check.completer = Completer();
          repository.purchaseCompleter = Completer();
          final cubit = build();
          addTearDown(cubit.close);

          await buy(cubit);

          expect(cubit.state.status, ConfirmationPurchaseStatus.purchasing);
          expect(repository.purchased, isEmpty);

          check.completer!.complete(_hasNot);
          await pumpEventQueue();

          expect(repository.purchased, hasLength(1));
        });

        test('leaving before the answer opens nothing', () async {
          check.completer = Completer();
          final cubit = build();
          await buy(cubit);

          await cubit.close();
          check.completer!.complete(_hasNot);
          await pumpEventQueue();

          expect(repository.purchased, isEmpty);
        });

        test('a checkout that ended while waiting does not open the store '
            'behind the next one', () async {
          final firstAnswer = check.completer = Completer();
          repository.purchaseCompleter = Completer();
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_storeError);
          await pumpEventQueue();
          expect(cubit.state.canBuy, isTrue);

          check.completer = null;
          unawaited(cubit.buy());
          await pumpEventQueue();
          firstAnswer.complete(_hasNot);
          await pumpEventQueue();

          expect(repository.purchased, hasLength(1));
        });
      });

      test(
        'a signer that has to ask still sees the purchase succeed',
        () async {
          // Reads that can't prompt never get an answer from these signers.
          access = _AccessReader([ConfirmationAccess.unknown]);
          check = _AccessCheck([_hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);

          await buy(cubit);
          await settle();

          expect(repository.purchased, hasLength(1));
          expect(cubit.state.status, ConfirmationPurchaseStatus.success);
        },
      );

      group('a store failure after Divine accepted the claim', () {
        test('does not end the confirmation', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          check.completer = Completer();
          await settle();

          repository.changesController.addError(
            const PurchaseFailedException('error', 'Not acknowledged.'),
          );
          await pumpEventQueue();
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          check.completer!.complete(_has);
          await pumpEventQueue();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('says nothing over a received purchase', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          await settle();

          repository.changesController.addError(
            const PurchaseFailedException('error', 'Not acknowledged.'),
          );
          await pumpEventQueue();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.receivedNotActive),
          );
        });
      });

      group('an error from something else during a checkout', () {
        test('does not lose the purchase', () async {
          check = _AccessCheck([_hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_storeError);
          await pumpEventQueue();
          expect(cubit.state.inCheckout, isFalse);

          await settle();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('does not let a second buy charge once the first is '
            'accepted', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_storeError);
          await pumpEventQueue();
          final answer = check.completer = Completer();
          unawaited(cubit.buy());
          await pumpEventQueue();

          await settle();
          answer.complete(_hasNot);
          await pumpEventQueue();

          expect(repository.purchased, hasLength(1));
          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.receivedNotActive),
          );
        });

        test('does not open the store a second time while the first claim is '
            'still in flight', () async {
          check = _AccessCheck([_hasNot, _hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.claimInFlight = true;
          repository.changesController.addError(_storeError);
          await pumpEventQueue();

          await cubit.buy();
          expect(repository.purchased, hasLength(1));
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          repository.claimInFlight = false;
          await settle();
          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('allows buying again after an ownershipConflict ends the '
            'claim', () async {
          check = _AccessCheck([_hasNot, _hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(
            const SupporterApiException(
              SupporterApiFailureKind.ownershipConflict,
              'Owned by another account.',
            ),
          );
          await pumpEventQueue();
          expect(cubit.state.canBuy, isTrue);

          await cubit.buy();
          expect(repository.purchased, hasLength(2));
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          await settle();
          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('allows buying again after restoring an expired unaccepted '
            'purchase', () async {
          check = _AccessCheck([_hasNot, _hasNot, _hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_refusal);
          await pumpEventQueue();
          expect(cubit.state.canBuy, isFalse);

          await cubit.restore();
          repository.restoredController.add(_product.productId);
          await pumpEventQueue();
          expect(cubit.state.canBuy, isTrue);

          await cubit.buy();
          expect(repository.purchased, hasLength(2));
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          await settle();
          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('settles the first claim on claimedRestores even after Restore '
            'was tapped before a second buy', () async {
          check = _AccessCheck([_hasNot, _hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.claimInFlight = true;
          repository.changesController.addError(_storeError);
          await pumpEventQueue();

          await cubit.restore();
          await cubit.buy();
          expect(repository.purchased, hasLength(1));
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          repository.claimInFlight = false;
          repository.restoredController.add(_product.productId);
          await pumpEventQueue();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('settles a restored claim when Restore then Buy runs on a fresh '
            'screen while the claim is in flight', () async {
          check = _AccessCheck([_hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          await cubit.restore();
          repository.claimInFlight = true;

          await cubit.buy();
          expect(repository.purchased, isEmpty);
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          repository.claimInFlight = false;
          repository.restoredController.add(_product.productId);
          await pumpEventQueue();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('settles an in-flight claim found by Buy on a reopened '
            'screen', () async {
          check = _AccessCheck([_hasNot, _has]);
          repository.claimInFlight = true;
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);

          await cubit.buy();
          expect(repository.purchased, isEmpty);
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          repository.claimInFlight = false;
          await settle();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('settles the first purchase even when its claim lands on '
            'claimedRestores', () async {
          check = _AccessCheck([_hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_storeError);
          await pumpEventQueue();

          repository.restoredController.add(_product.productId);
          await pumpEventQueue();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.success, access: _has),
          );
        });

        test('ends confirming if the first store purchase fails after a '
            'second buy waited on it', () async {
          final store = repository.purchaseCompleter = Completer();
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          unawaited(cubit.buy());
          await pumpEventQueue();
          repository.changesController.addError(_storeError);
          await pumpEventQueue();

          await cubit.buy();
          expect(repository.purchased, hasLength(1));
          expect(cubit.state, _at(ConfirmationPurchaseStatus.confirming));

          store.completeError(
            const PurchaseFailedException('cancelled', 'Cancelled.'),
          );
          await pumpEventQueue();

          expect(
            cubit.state,
            _at(
              ConfirmationPurchaseStatus.ready,
              failure: ConfirmationPurchaseFailure.cancelled,
            ),
          );
        });
      });

      test('a claim settling after the store failed this checkout is not '
          "this screen's", () async {
        repository.purchaseError = const PurchaseFailedException(
          'declined',
          'The purchase failed.',
        );
        final cubit = build();
        addTearDown(cubit.close);
        await buy(cubit);

        await settle();

        expect(
          cubit.state,
          _at(
            ConfirmationPurchaseStatus.ready,
            failure: ConfirmationPurchaseFailure.purchaseFailed,
          ),
        );
      });

      group('while Divine is asked before the store opens', () {
        test('leaving opens nothing', () async {
          repository.beforeStore = Completer();
          final cubit = build();
          await buy(cubit);

          await cubit.close();
          repository.beforeStore!.complete();
          await pumpEventQueue();

          expect(repository.purchased, isEmpty);
        });

        test('a checkout an error ended opens nothing, and keeps saying '
            'why', () async {
          repository.beforeStore = Completer();
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_storeError);
          await pumpEventQueue();

          repository.beforeStore!.complete();
          await pumpEventQueue();

          expect(repository.purchased, isEmpty);
          expect(
            cubit.state,
            _at(
              ConfirmationPurchaseStatus.ready,
              failure: ConfirmationPurchaseFailure.purchaseFailed,
            ),
          );
        });

        test('an ended checkout does not end the one after it', () async {
          repository.purchaseCompleter = Completer();
          final first = repository.beforeStore = Completer();
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_storeError);
          await pumpEventQueue();

          repository.beforeStore = null;
          unawaited(cubit.buy());
          await pumpEventQueue();
          first.complete();
          await pumpEventQueue();

          expect(repository.purchased, hasLength(1));
          expect(cubit.state, _at(ConfirmationPurchaseStatus.purchasing));
        });
      });

      test('a checkout finishing after close emits nothing', () async {
        repository.purchaseCompleter = Completer();
        final cubit = build();
        await buy(cubit);

        await cubit.close();
        repository.purchaseCompleter!.complete(SupporterEntitlement.inactive);
        await pumpEventQueue();

        expect(cubit.state.status, ConfirmationPurchaseStatus.purchasing);
      });
    });

    group('recheck', () {
      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a received purchase succeeds once the verifier says has',
        setUp: () => check = _AccessCheck([_has]),
        build: build,
        seed: () => _at(ConfirmationPurchaseStatus.receivedNotActive),
        act: (cubit) => cubit.recheck(),
        expect: () => [
          _at(
            ConfirmationPurchaseStatus.receivedNotActive,
          ).copyWith(isRechecking: true),
          _at(
            ConfirmationPurchaseStatus.success,
            access: _has,
          ).copyWith(isRechecking: true),
          _at(ConfirmationPurchaseStatus.success, access: _has),
        ],
      );

      test("a Supporter's included Confirmation shows as held once the "
          'verifier says has', () async {
        repository.purchaseResult = _activeSupporter;
        check = _AccessCheck([_hasNot, _has]);
        final cubit = build();
        addTearDown(cubit.close);
        await buy(cubit);
        expect(
          cubit.state.status,
          ConfirmationPurchaseStatus.includedNotActive,
        );

        await cubit.recheck();

        expect(cubit.state, _ready.copyWith(access: _has));
      });

      for (final (name, setUpCheck) in [
        ('has not', () => check = _AccessCheck([_hasNot])),
        ('cannot say', () => check.error = Exception('signer unavailable')),
      ]) {
        test('stays, and can be tried again, while the verifier '
            '$name', () async {
          setUpCheck();
          final cubit = build()
            ..emit(_at(ConfirmationPurchaseStatus.receivedNotActive));
          addTearDown(cubit.close);

          await cubit.recheck();

          expect(
            cubit.state,
            _at(ConfirmationPurchaseStatus.receivedNotActive),
          );
          expect(cubit.state.canRecheck, isTrue);
        });
      }

      test('asks once at a time, and only while not active', () async {
        final cubit = build()..emit(_ready);
        addTearDown(cubit.close);
        await cubit.recheck();
        expect(check.calls, 0);

        check.completer = Completer();
        cubit.emit(_at(ConfirmationPurchaseStatus.receivedNotActive));
        unawaited(cubit.recheck());
        await cubit.recheck();
        expect(check.calls, 1);
      });
    });

    group('an unfinished purchase', () {
      test('is noted when the screen opens', () async {
        repository.unfinishedPurchase = true;
        final cubit = build();
        addTearDown(cubit.close);

        await start(cubit);

        expect(cubit.state, _ready.copyWith(hasUnfinishedPurchase: true));
      });

      test('is no longer noted once a restore was tried', () async {
        repository.unfinishedPurchase = true;
        final cubit = build();
        addTearDown(cubit.close);
        await start(cubit);

        await cubit.restore();

        expect(cubit.state, _ready);
      });

      test('is still noted after the product is loaded again', () async {
        repository
          ..unfinishedPurchase = true
          ..purchaseError = const StoreOfferChangedException();
        final cubit = build();
        addTearDown(cubit.close);

        await buy(cubit);

        expect(cubit.state.hasUnfinishedPurchase, isTrue);
      });
    });

    group('restore', () {
      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'restores, then asks the verifier afresh',
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          await cubit.restore();
        },
        expect: () => [_at(ConfirmationPurchaseStatus.restoring), _ready],
        verify: (_) {
          expect(repository.restoreCalls, 1);
          expect(access.reads, equals([false, true]));
        },
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'shows Confirmation a restore brought back',
        setUp: () => access = _AccessReader([_hasNot, _has]),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          await cubit.restore();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.restoring),
          _ready,
          _ready.copyWith(access: _has),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'names a restore the store failed',
        setUp: () => repository.restoreError = const RestoreFailedException(),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          await cubit.restore();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.restoring),
          _at(
            ConfirmationPurchaseStatus.ready,
            failure: ConfirmationPurchaseFailure.restoreFailed,
          ),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'reports an unexpected restore failure',
        setUp: () => repository.restoreError = StateError('broken'),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          await cubit.restore();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.restoring),
          _at(
            ConfirmationPurchaseStatus.ready,
            failure: ConfirmationPurchaseFailure.unknown,
          ),
        ],
        errors: () => [_reportedStateError],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a restored claim Divine refuses names the refusal',
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          await cubit.restore();
          repository.changesController.addError(_refusal);
          await pumpEventQueue();
        },
        expect: () => [
          _at(ConfirmationPurchaseStatus.restoring),
          _ready,
          _at(
            ConfirmationPurchaseStatus.ready,
            failure: ConfirmationPurchaseFailure.refused,
          ).copyWith(hasUnclaimedPurchase: true),
        ],
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'works when the store has no Confirmation product to sell',
        setUp: () => repository.validator.products = const [],
        build: build,
        act: (cubit) async {
          await start(cubit);
          await cubit.restore();
        },
        skip: 2,
        expect: () => const [
          ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.restoring,
            access: _hasNot,
          ),
          ConfirmationPurchaseState(
            status: ConfirmationPurchaseStatus.unavailable,
            access: _hasNot,
          ),
        ],
        verify: (_) => expect(repository.restoreCalls, 1),
      );

      group('for a signer that has to ask', () {
        setUp(() => access = _AccessReader([ConfirmationAccess.unknown]));

        Future<void> restored() async {
          repository.restoredController.add(_product.productId);
          await pumpEventQueue();
        }

        test('shows what it brought back', () async {
          check = _AccessCheck([_has]);
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          await cubit.restore();
          expect(check.calls, 0);

          await restored();

          expect(cubit.state, _ready.copyWith(access: _has));
        });

        test('shows a payment Divine first could not accept', () async {
          check = _AccessCheck([_hasNot, _has]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_refusal);
          await pumpEventQueue();
          await cubit.restore();

          await restored();

          expect(cubit.state.hasConfirmation, isTrue);
          expect(cubit.state.failure, isNull);
        });

        test('keeps Buy away while the verifier cannot say, and brings it '
            'back once it says has not', () async {
          check = _AccessCheck([
            _hasNot,
            ConfirmationAccess.unknown,
            _hasNot,
          ]);
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_refusal);
          await pumpEventQueue();
          await cubit.restore();

          await restored();
          expect(cubit.state.status, ConfirmationPurchaseStatus.ready);
          expect(cubit.state.canBuy, isFalse);

          await restored();
          expect(cubit.state.canBuy, isTrue);
        });

        test('asks once for several restored purchases', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          await cubit.restore();
          final answer = check.completer = Completer();
          repository.restoredController
            ..add('divine.supporter.monthly')
            ..add(_product.productId);
          await pumpEventQueue();
          answer.complete(_has);
          await pumpEventQueue();

          expect(check.calls, 1);
          expect(cubit.state.hasConfirmation, isTrue);
        });

        test('asks again about one restored while the verifier said has '
            'not', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          await cubit.restore();
          final first = check.completer = Completer();
          repository.restoredController.add('divine.supporter.monthly');
          await pumpEventQueue();
          repository.restoredController.add(_product.productId);
          await pumpEventQueue();

          check.completer = Completer()..complete(_has);
          first.complete(_hasNot);
          await pumpEventQueue();

          expect(check.calls, 2);
          expect(cubit.state, _ready.copyWith(access: _has));
        });

        test("another product's restore does not bring Buy back after an "
            'unaccepted payment', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await buy(cubit);
          repository.changesController.addError(_refusal);
          await pumpEventQueue();
          await cubit.restore();

          repository.restoredController.add('divine.supporter.monthly');
          await pumpEventQueue();

          expect(cubit.state.access, _hasNot);
          expect(cubit.state.canBuy, isFalse);
        });

        test('does not ask about a purchase nobody restored here', () async {
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);

          await restored();

          expect(check.calls, 0);
        });

        test('does not ask during a checkout', () async {
          repository.purchaseCompleter = Completer();
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          await cubit.restore();
          unawaited(cubit.buy());
          await pumpEventQueue();

          await restored();

          expect(check.calls, 1);
          expect(cubit.state.status, ConfirmationPurchaseStatus.purchasing);
        });
      });

      test('does nothing on a build no store can bill', () async {
        final cubit = build();
        addTearDown(cubit.close);
        cubit.start(loadStore: false);
        await pumpEventQueue();

        await cubit.restore();

        expect(repository.restoreCalls, 0);
      });

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'is not offered to a Supporter told it is not active yet',
        build: build,
        seed: () => _at(ConfirmationPurchaseStatus.includedNotActive),
        act: (cubit) => cubit.restore(),
        expect: () => const <ConfirmationPurchaseState>[],
        verify: (_) => expect(repository.restoreCalls, 0),
      );
    });

    group('account changes', () {
      for (final (previous, answer, expected) in [
        (_has, ConfirmationAccess.unknown, _has),
        (_hasNot, ConfirmationAccess.unknown, _hasNot),
        (
          ConfirmationAccess.unknown,
          ConfirmationAccess.unknown,
          ConfirmationAccess.unknown,
        ),
        (_has, _hasNot, _hasNot),
      ]) {
        test('access $previous followed by $answer keeps $expected', () async {
          access = _AccessReader([previous, answer]);
          final cubit = build();
          addTearDown(cubit.close);
          await start(cubit);
          expect(cubit.state.access, previous);

          repository.changesController.add(SupporterEntitlement.inactive);
          await pumpEventQueue();

          expect(cubit.state.access, expected);
          expect(cubit.state.canBuy, expected != _has);
        });
      }

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'a claim landing later asks the verifier afresh',
        setUp: () => access = _AccessReader([_hasNot, _has]),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          repository.changesController.add(SupporterEntitlement.inactive);
          await pumpEventQueue();
        },
        expect: () => [_ready.copyWith(access: _has)],
        verify: (_) => expect(access.reads, equals([false, true])),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        // Checkout refreshes the account first, which lands here too.
        'updates during a checkout do not re-read access',
        setUp: () => repository.purchaseCompleter = Completer(),
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await buy(cubit);
          repository.changesController.add(SupporterEntitlement.inactive);
          await pumpEventQueue();
        },
        expect: () => [_at(ConfirmationPurchaseStatus.purchasing)],
        verify: (_) => expect(access.reads, equals([false])),
      );

      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'reports an unexpected update failure',
        build: build,
        seed: () => _ready,
        act: (cubit) async {
          await start(cubit);
          repository.changesController.addError(StateError('broken'));
          await pumpEventQueue();
        },
        expect: () => [
          _at(
            ConfirmationPurchaseStatus.ready,
            failure: ConfirmationPurchaseFailure.unknown,
          ),
        ],
        errors: () => [_reportedStateError],
      );
    });

    group('dismissError', () {
      blocTest<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        'clears the failure',
        build: build,
        seed: () => _at(
          ConfirmationPurchaseStatus.ready,
          failure: ConfirmationPurchaseFailure.storeUnavailable,
        ),
        act: (cubit) => cubit.dismissError(),
        expect: () => [_ready],
      );
    });
  });
}
