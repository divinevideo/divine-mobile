// ABOUTME: Tests for SupporterCubit — tier loading, subscribe, restore, failures.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/supporter/supporter_cubit.dart';
import 'package:openvine/blocs/supporter/supporter_state.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';

class _FakeRepository extends Fake implements SupporterRepository {
  _FakeRepository(this._controller);

  final StreamController<SupporterEntitlement> _controller;

  /// Typed validator so tests can configure fakes directly.
  @override
  final _FakeValidator validator = _FakeValidator();

  @override
  SupporterEntitlement get current => SupporterEntitlement.inactive;

  @override
  bool get hasServerClient => refreshCompleter != null;

  @override
  SupporterAccountSnapshot? get snapshot => accountSnapshot;

  SupporterAccountSnapshot? accountSnapshot;
  Object? updateRecognitionError;
  Object? purchaseError;
  Completer<SupporterEntitlement>? purchaseCompleter;
  Completer<SupporterAccountSnapshot>? refreshCompleter;
  int purchaseCalls = 0;
  SupporterTier? lastQuotedTier;

  @override
  Future<SupporterAccountSnapshot> refreshFromServer() async {
    final snapshot = await refreshCompleter!.future;
    _controller.add(snapshot.entitlement);
    return snapshot;
  }

  @override
  Stream<SupporterEntitlement> get changes => _controller.stream;

  StreamController<SupporterEntitlement>? settledController;

  @override
  Stream<SupporterEntitlement> get settledPurchases =>
      (settledController ??= StreamController<SupporterEntitlement>.broadcast())
          .stream;

  void emitSettled(SupporterEntitlement entitlement) {
    (settledController ??= StreamController<SupporterEntitlement>.broadcast())
        .add(entitlement);
  }

  @override
  Future<SupporterAccountSnapshot> updateRecognition({
    required bool haloVisible,
    required bool discoveryVisible,
    required bool foundingHistoryVisible,
  }) async {
    throw updateRecognitionError!;
  }

  @override
  Future<SupporterEntitlement> purchase(
    String productId, {
    SupporterTier? quotedTier,
    bool Function()? canOpenStore,
  }) async {
    purchaseCalls++;
    lastQuotedTier = quotedTier;
    if (purchaseError != null) throw purchaseError!;
    return purchaseCompleter?.future ?? validator.purchase(productId);
  }

  @override
  Future<SupporterEntitlement> restorePurchases() =>
      validator.restorePurchases();
}

class _FakeValidator extends Fake implements EntitlementValidator {
  List<SupporterTier> products = const [];
  Completer<List<SupporterTier>>? fetchCompleter;
  Object? fetchError;
  Object? purchaseError;
  SupporterEntitlement purchaseResult = SupporterEntitlement.inactive;
  Object? restoreError;
  Stream<EntitlementLifecycleChange> lifecycleStream = const Stream.empty();

  @override
  void startListening() {}

  @override
  Stream<EntitlementLifecycleChange> get lifecycleChanges => lifecycleStream;

  @override
  Future<List<SupporterTier>> fetchProducts() async {
    if (fetchError != null) throw fetchError!;
    if (fetchCompleter != null) return fetchCompleter!.future;
    return products;
  }

  @override
  Future<SupporterEntitlement> purchase(
    String productId, {
    SupporterTier? quotedTier,
    String? capturedPubkey,
    String? attemptId,
    bool Function()? canOpenStore,
  }) async {
    if (purchaseError != null) throw purchaseError!;
    return purchaseResult;
  }

  @override
  Future<SupporterEntitlement> restorePurchases({
    String? capturedPubkey,
    String? attemptId,
    bool silent = false,
  }) async {
    if (restoreError != null) throw restoreError!;
    return SupporterEntitlement.inactive;
  }

  @override
  Stream<SupporterPurchaseProof> get purchaseProofChanges =>
      const Stream.empty();

  @override
  Future<void> completePurchase(SupporterPurchaseProof proof) async {}
}

void main() {
  late StreamController<SupporterEntitlement> controller;

  setUp(() {
    controller = StreamController<SupporterEntitlement>.broadcast();
  });

  tearDown(() => controller.close());

  group('loadTiers', () {
    blocTest<SupporterCubit, SupporterState>(
      'loadTiers emits loading then tiers',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.products = [
          const SupporterTier(
            productId: 'divine.supporter.monthly',
            title: 'Supporter',
            price: r'$4.99',
          ),
        ];
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.loadTiers(),
      expect: () => [
        isA<SupporterState>().having(
          (s) => s.status,
          'status',
          SupporterStatus.loading,
        ),
        isA<SupporterState>()
            .having((s) => s.tiers, 'tiers', hasLength(1))
            .having((s) => s.status, 'status', SupporterStatus.idle),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'loadTiers maps StoreUnavailableException to failure',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.products = [];
        repo.validator.fetchError = const StoreUnavailableException();
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.loadTiers(),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.error)
            .having(
              (s) => s.failure,
              'failure',
              SupporterFailure.storeUnavailable,
            ),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'loadTiers stops loading when the store fails outside the typed '
      'contract',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.fetchError = StateError('store channel closed');
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.loadTiers(),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.error)
            .having((s) => s.failure, 'failure', SupporterFailure.unknown)
            .having((s) => s.isBusy, 'isBusy', isFalse),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );
  });

  group('subscribe', () {
    blocTest<SupporterCubit, SupporterState>(
      'ends checkout when the purchase fails outside the typed contract',
      build: () => SupporterCubit(
        repository: _FakeRepository(controller)
          ..purchaseError = StateError('store channel closed'),
      ),
      act: (cubit) => cubit.subscribe('divine.supporter.monthly'),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.idle)
            .having((s) => s.failure, 'failure', SupporterFailure.unknown)
            .having((s) => s.isBusy, 'isBusy', isFalse)
            .having(
              (s) => s.awaitingPurchaseConfirmation,
              'awaitingPurchaseConfirmation',
              isFalse,
            ),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'maps a plan the store already holds unfinished to a pending failure',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.purchaseError = const PurchasePendingException();
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.subscribe('divine.supporter.annual'),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.idle)
            .having(
              (s) => s.failure,
              'failure',
              SupporterFailure.purchasePending,
            )
            .having((s) => s.isBusy, 'isBusy', isFalse),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'maps unavailable verification to a non-busy error',
      build: () {
        final repo = _FakeRepository(controller)
          ..purchaseError = const SupporterApiException(
            SupporterApiFailureKind.unavailable,
            'Supporter verification is not configured.',
          );
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.subscribe('divine.supporter.monthly'),
      expect: () => [
        isA<SupporterState>().having(
          (s) => s.status,
          'status',
          SupporterStatus.purchasing,
        ),
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.error)
            .having(
              (s) => s.failure,
              'failure',
              SupporterFailure.verificationUnavailable,
            )
            .having((s) => s.isBusy, 'isBusy', isFalse),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'subscribe emits purchasing then active on success',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.purchaseResult = SupporterEntitlement(
          productId: 'divine.supporter.monthly',
          source: EntitlementSource.appStore,
          purchaseDate: DateTime.utc(2030),
        );
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.subscribe('divine.supporter.monthly'),
      expect: () => [
        isA<SupporterState>().having(
          (s) => s.status,
          'status',
          SupporterStatus.purchasing,
        ),
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.active)
            .having((s) => s.isSupporter, 'isSupporter', isTrue),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'subscribe maps PurchaseFailedException to failure',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.purchaseError = const PurchaseFailedException(
          'cancel',
          'cancelled',
        );
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.subscribe('divine.supporter.monthly'),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.idle)
            .having(
              (s) => s.failure,
              'failure',
              SupporterFailure.purchaseFailed,
            ),
      ],
    );

    test('hands the plan on screen to checkout', () async {
      const annual = SupporterTier(
        productId: 'divine.supporter.annual',
        title: 'Supporter',
        price: r'$49.99',
      );
      final repo = _FakeRepository(controller);
      final cubit = SupporterCubit(repository: repo);
      addTearDown(cubit.close);

      await cubit.subscribe(annual.productId, quotedTier: annual);

      expect(repo.lastQuotedTier, same(annual));
    });

    group('when the store did not open checkout', () {
      const quoted = SupporterTier(
        productId: 'divine.supporter.monthly',
        title: 'Supporter',
        price: r'$4.99',
      );

      /// Buys [quoted], which the store refuses with [refusal], and returns the
      /// resulting cubit with its analytics events. The plans then reload as
      /// [reloaded], or fail with [reloadError].
      Future<(SupporterCubit, List<String>)> buy({
        required Object refusal,
        List<SupporterTier> reloaded = const [],
        Object? reloadError,
      }) async {
        final repo = _FakeRepository(controller)..purchaseError = refusal;
        repo.validator.products = [quoted];
        final events = <String>[];
        final cubit = SupporterCubit(repository: repo, trackEvent: events.add);
        addTearDown(cubit.close);
        await cubit.loadTiers();
        repo.validator
          ..products = reloaded
          ..fetchError = reloadError;

        await cubit.subscribe(quoted.productId, quotedTier: quoted);

        expect(cubit.state.isBusy, isFalse);
        expect(cubit.state.awaitingPurchaseConfirmation, isFalse);
        return (cubit, events);
      }

      test('a missing plan that reloads unchanged is a failure', () async {
        final (cubit, events) = await buy(
          refusal: const StoreProductNotFoundException(),
          reloaded: [quoted],
        );

        expect(cubit.state.selectedTier, quoted);
        expect(cubit.state.failure, SupporterFailure.purchaseFailed);
        expect(events, [
          'supporter_subscribe_tapped',
          'supporter_subscribe_failed',
        ]);
      });

      test('a missing plan with nothing to reload is a failure', () async {
        final (cubit, events) = await buy(
          refusal: const StoreProductNotFoundException(),
        );

        expect(cubit.state.hasTiers, isFalse);
        expect(cubit.state.failure, SupporterFailure.purchaseFailed);
        expect(events, [
          'supporter_subscribe_tapped',
          'supporter_subscribe_failed',
        ]);
      });

      test('a missing plan whose reload fails is a failure', () async {
        final (cubit, events) = await buy(
          refusal: const StoreProductNotFoundException(),
          reloadError: const StoreUnavailableException(),
        );

        expect(cubit.state.hasTiers, isFalse);
        expect(cubit.state.failure, SupporterFailure.purchaseFailed);
        expect(events, [
          'supporter_subscribe_tapped',
          'supporter_subscribe_failed',
        ]);
      });

      test('a changed plan is not announced without plans to check', () async {
        final (cubit, events) = await buy(
          refusal: const StoreOfferChangedException(),
        );

        expect(cubit.state.hasTiers, isFalse);
        expect(cubit.state.failure, SupporterFailure.purchaseFailed);
        expect(events, [
          'supporter_subscribe_tapped',
          'supporter_subscribe_offer_changed',
        ]);
      });
    });

    test('refreshes changed prices without retrying checkout', () async {
      const previous = SupporterTier(
        productId: 'divine.supporter.monthly',
        title: 'Supporter',
        price: r'$4.99',
      );
      const updated = SupporterTier(
        productId: 'divine.supporter.monthly',
        title: 'Supporter',
        price: r'$5.99',
      );
      final repo = _FakeRepository(controller)
        ..purchaseError = const StoreOfferChangedException();
      repo.validator.products = [previous];
      final events = <String>[];
      final cubit = SupporterCubit(
        repository: repo,
        trackEvent: events.add,
      );
      addTearDown(cubit.close);
      await cubit.loadTiers();
      expect(cubit.state.selectedTier, previous);
      repo.validator.products = [updated];

      await cubit.subscribe(previous.productId, quotedTier: previous);

      expect(cubit.state.selectedTier, updated);
      expect(cubit.state.awaitingPurchaseConfirmation, isFalse);
      expect(cubit.state.failure, SupporterFailure.offerChanged);
      expect(repo.purchaseCalls, 1);
      expect(events, [
        'supporter_subscribe_tapped',
        'supporter_subscribe_offer_changed',
      ]);
    });
  });

  group('restore', () {
    blocTest<SupporterCubit, SupporterState>(
      'restore emits restoring then idle on success',
      build: () {
        final repo = _FakeRepository(controller);
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.restore(),
      expect: () => [
        isA<SupporterState>().having(
          (s) => s.status,
          'status',
          SupporterStatus.restoring,
        ),
        isA<SupporterState>().having(
          (s) => s.status,
          'status',
          SupporterStatus.idle,
        ),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'restore maps RestoreFailedException to failure',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.restoreError = const RestoreFailedException();
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.restore(),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.idle)
            .having(
              (s) => s.failure,
              'failure',
              SupporterFailure.restoreFailed,
            ),
      ],
    );

    blocTest<SupporterCubit, SupporterState>(
      'ends restore when the store fails outside the typed contract',
      build: () {
        final repo = _FakeRepository(controller);
        repo.validator.restoreError = StateError('store channel closed');
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.restore(),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.status, 'status', SupporterStatus.idle)
            .having((s) => s.failure, 'failure', SupporterFailure.unknown)
            .having((s) => s.isBusy, 'isBusy', isFalse),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );
  });

  group('setPublicRecognition', () {
    blocTest<SupporterCubit, SupporterState>(
      'stops saving when the save fails outside the typed contract',
      build: () {
        final repo = _FakeRepository(controller)
          ..accountSnapshot = const SupporterAccountSnapshot(
            entitlement: SupporterEntitlement(
              productId: 'divine.supporter.monthly',
              source: EntitlementSource.server,
            ),
            status: SupporterServerStatus.active,
          )
          ..updateRecognitionError = StateError('signer unavailable');
        return SupporterCubit(repository: repo);
      },
      act: (cubit) => cubit.setPublicRecognition(true),
      skip: 1,
      expect: () => [
        isA<SupporterState>()
            .having((s) => s.savingRecognition, 'savingRecognition', isFalse)
            .having((s) => s.failure, 'failure', SupporterFailure.unknown),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );
  });

  group('SupporterFailure.fromMessage', () {
    test('SupporterFailure.fromMessage maps known substrings', () {
      expect(
        SupporterFailure.fromMessage('Store is unavailable.'),
        SupporterFailure.storeUnavailable,
      );
      expect(
        SupporterFailure.fromMessage('Purchase is pending.'),
        SupporterFailure.purchasePending,
      );
      expect(
        SupporterFailure.fromMessage('No subscription to restore.'),
        SupporterFailure.restoreFailed,
      );
      expect(
        SupporterFailure.fromMessage('Purchase was cancelled.'),
        SupporterFailure.purchaseFailed,
      );
      expect(
        SupporterFailure.fromMessage('something unexpected'),
        SupporterFailure.unknown,
      );
    });
  });

  group('close safety', () {
    test(
      'does not emit after close when tier loading completes late',
      () async {
        final repo = _FakeRepository(controller);
        final completer = Completer<List<SupporterTier>>();
        repo.validator.fetchCompleter = completer;
        final cubit = SupporterCubit(repository: repo);

        final load = cubit.loadTiers();
        await pumpEventQueue();
        await cubit.close();
        completer.complete(const <SupporterTier>[]);

        await expectLater(load, completes);
      },
    );
  });

  group('purchase lifecycle', () {
    for (final refreshFails in [false, true]) {
      test(
        'late account refresh ${refreshFails ? 'failure' : 'success'} '
        'does not interrupt checkout or allow a duplicate purchase',
        () async {
          final refresh = Completer<SupporterAccountSnapshot>();
          final purchase = Completer<SupporterEntitlement>();
          final repo = _FakeRepository(controller)
            ..refreshCompleter = refresh
            ..purchaseCompleter = purchase;
          final cubit = SupporterCubit(repository: repo);
          addTearDown(cubit.close);
          cubit.start();
          await pumpEventQueue();
          expect(cubit.state.status, SupporterStatus.idle);

          final pending = cubit.subscribe('divine.supporter.monthly');
          expect(cubit.state.status, SupporterStatus.purchasing);
          expect(repo.purchaseCalls, 1);

          if (refreshFails) {
            refresh.completeError(
              const SupporterApiException(
                SupporterApiFailureKind.unavailable,
                'Account refresh unavailable',
              ),
            );
          } else {
            refresh.complete(
              const SupporterAccountSnapshot(
                entitlement: SupporterEntitlement.inactive,
                status: SupporterServerStatus.expired,
              ),
            );
          }
          await pumpEventQueue();

          expect(cubit.state.status, SupporterStatus.purchasing);
          expect(cubit.state.failure, isNull);
          expect(cubit.state.awaitingPurchaseConfirmation, isTrue);
          await cubit.subscribe('divine.supporter.annual');
          expect(repo.purchaseCalls, 1);

          purchase.complete(SupporterEntitlement.inactive);
          await pending;
          expect(cubit.state.status, SupporterStatus.confirming);
        },
      );
    }

    test('late store completion does not overwrite verified status', () async {
      final events = <String>[];
      final repo = _FakeRepository(controller)
        ..purchaseCompleter = Completer<SupporterEntitlement>();
      final cubit = SupporterCubit(repository: repo, trackEvent: events.add);
      addTearDown(cubit.close);
      cubit.start();
      await pumpEventQueue();
      final purchase = cubit.subscribe('divine.supporter.monthly');
      controller.add(
        const SupporterEntitlement(
          productId: 'divine.supporter.monthly',
          source: EntitlementSource.server,
        ),
      );
      await pumpEventQueue();
      repo.purchaseCompleter!.complete(SupporterEntitlement.inactive);
      await purchase;

      expect(cubit.state.isSupporter, isTrue);
      expect(cubit.state.status, SupporterStatus.active);
      expect(
        events.where((event) => event == 'supporter_subscribe_succeeded'),
        hasLength(1),
      );
    });

    test('records success only after canonical activation', () async {
      final events = <String>[];
      final repo = _FakeRepository(controller);
      final cubit = SupporterCubit(repository: repo, trackEvent: events.add);
      addTearDown(cubit.close);
      cubit.start();
      await pumpEventQueue();

      await cubit.subscribe('divine.supporter.monthly');

      expect(cubit.state.status, SupporterStatus.confirming);
      expect(events, ['supporter_subscribe_tapped']);

      controller.add(
        const SupporterEntitlement(
          productId: 'divine.supporter.monthly',
          source: EntitlementSource.server,
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.isSupporter, isTrue);
      expect(events, [
        'supporter_subscribe_tapped',
        'supporter_subscribe_succeeded',
      ]);
    });

    test(
      'ends confirmation when a settled claim granted no entitlement',
      () async {
        final repo = _FakeRepository(controller);
        final cubit = SupporterCubit(repository: repo);
        addTearDown(cubit.close);
        cubit.start();
        await pumpEventQueue();

        await cubit.subscribe('divine.supporter.monthly');
        expect(cubit.state.status, SupporterStatus.confirming);
        expect(cubit.state.awaitingPurchaseConfirmation, isTrue);

        repo.emitSettled(SupporterEntitlement.inactive);
        await pumpEventQueue();

        expect(cubit.state.status, SupporterStatus.error);
        expect(
          cubit.state.failure,
          SupporterFailure.verificationUnavailable,
        );
        expect(cubit.state.awaitingPurchaseConfirmation, isFalse);
        expect(cubit.state.isBusy, isFalse);
      },
    );

    test(
      'a settled claim that granted access ends confirmation as active',
      () async {
        final repo = _FakeRepository(controller);
        final cubit = SupporterCubit(repository: repo);
        addTearDown(cubit.close);
        cubit.start();
        await pumpEventQueue();

        await cubit.subscribe('divine.supporter.monthly');
        expect(cubit.state.status, SupporterStatus.confirming);

        repo.emitSettled(
          const SupporterEntitlement(
            productId: 'divine.supporter.monthly',
            source: EntitlementSource.server,
          ),
        );
        await pumpEventQueue();

        expect(cubit.state.status, SupporterStatus.active);
        expect(cubit.state.isSupporter, isTrue);
        expect(cubit.state.awaitingPurchaseConfirmation, isFalse);
      },
    );

    test(
      'a settled claim does not disturb a screen with no checkout',
      () async {
        final repo = _FakeRepository(controller);
        final cubit = SupporterCubit(repository: repo);
        addTearDown(cubit.close);
        cubit.start();
        await pumpEventQueue();

        repo.emitSettled(SupporterEntitlement.inactive);
        await pumpEventQueue();

        expect(cubit.state.status, isNot(SupporterStatus.error));
        expect(cubit.state.failure, isNull);
      },
    );

    test('records failed verification instead of purchase success', () async {
      final events = <String>[];
      final cubit = SupporterCubit(
        repository: _FakeRepository(controller),
        trackEvent: events.add,
      );
      addTearDown(cubit.close);
      cubit.start();
      await pumpEventQueue();
      await cubit.subscribe('divine.supporter.monthly');
      controller.addError(
        const SupporterApiException(
          SupporterApiFailureKind.unavailable,
          'Verification unavailable.',
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.isBusy, isFalse);
      expect(events, [
        'supporter_subscribe_tapped',
        'supporter_subscribe_failed',
      ]);
    });

    test('records cancelled purchase separately from failure', () async {
      final events = <String>[];
      final repo = _FakeRepository(controller)
        ..validator.purchaseError = const PurchaseFailedException(
          'cancelled',
          'Purchase was cancelled.',
        );
      final cubit = SupporterCubit(repository: repo, trackEvent: events.add);
      addTearDown(cubit.close);

      await cubit.subscribe('divine.supporter.monthly');
      await pumpEventQueue();

      expect(cubit.state.status, SupporterStatus.idle);
      expect(events, [
        'supporter_subscribe_tapped',
        'supporter_subscribe_cancelled',
      ]);
    });

    test('records non-cancelled store error as subscribe failure', () async {
      final events = <String>[];
      final repo = _FakeRepository(controller)
        ..validator.purchaseError = const PurchaseFailedException(
          'billing_error',
          'Store checkout failed.',
        );
      final cubit = SupporterCubit(repository: repo, trackEvent: events.add);
      addTearDown(cubit.close);

      await cubit.subscribe('divine.supporter.monthly');
      await pumpEventQueue();

      expect(cubit.state.status, SupporterStatus.idle);
      expect(events, [
        'supporter_subscribe_tapped',
        'supporter_subscribe_failed',
      ]);
    });

    test('analytics failures cannot prevent a purchase', () async {
      final repo = _FakeRepository(controller);
      repo.validator.purchaseResult = const SupporterEntitlement(
        productId: 'divine.supporter.monthly',
        source: EntitlementSource.server,
      );
      final cubit = SupporterCubit(
        repository: repo,
        trackEvent: (_) => throw StateError('Analytics unavailable'),
      );
      addTearDown(cubit.close);

      await cubit.subscribe('divine.supporter.monthly');

      expect(cubit.state.isSupporter, isTrue);
    });

    test(
      'surfaces verification failure received from the proof stream',
      () async {
        final repo = _FakeRepository(controller);
        final cubit = SupporterCubit(repository: repo);
        addTearDown(cubit.close);

        cubit.start();
        await pumpEventQueue();
        controller.addError(
          const SupporterApiException(
            SupporterApiFailureKind.unavailable,
            'Supporter verification is not configured.',
          ),
        );
        await pumpEventQueue();

        expect(cubit.state.status, SupporterStatus.error);
        expect(
          cubit.state.failure,
          SupporterFailure.verificationUnavailable,
        );
        expect(cubit.state.isBusy, isFalse);
      },
    );

    blocTest<SupporterCubit, SupporterState>(
      'ends confirmation when a purchase update fails outside the typed '
      'contract',
      build: () => SupporterCubit(repository: _FakeRepository(controller)),
      act: (cubit) async {
        cubit.start();
        await pumpEventQueue();
        await cubit.subscribe('divine.supporter.monthly');
        expect(cubit.state.status, SupporterStatus.confirming);

        controller.addError(StateError('store acknowledgement failed'));
        await pumpEventQueue();
      },
      verify: (cubit) {
        expect(cubit.state.status, SupporterStatus.error);
        expect(cubit.state.failure, SupporterFailure.unknown);
        expect(cubit.state.isBusy, isFalse);
      },
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );

    test('a Divine Confirmation purchase approved late does not freeze the '
        'screen', () async {
      final lifecycle =
          StreamController<EntitlementLifecycleChange>.broadcast();
      addTearDown(lifecycle.close);
      final repo = _FakeRepository(controller);
      repo.validator.lifecycleStream = lifecycle.stream;
      final cubit = SupporterCubit(repository: repo);
      addTearDown(cubit.close);
      cubit.start();
      await pumpEventQueue();
      final before = cubit.state;

      lifecycle.add((
        lifecycle: EntitlementLifecycle.confirming,
        productId: confirmationProductIds.first,
      ));
      await pumpEventQueue();

      expect(cubit.state, before);
      expect(cubit.state.isBusy, isFalse);
    });

    test('surfaces pending and confirming purchase lifecycle', () async {
      final lifecycle =
          StreamController<EntitlementLifecycleChange>.broadcast();
      addTearDown(lifecycle.close);
      final repo = _FakeRepository(controller);
      repo.validator.lifecycleStream = lifecycle.stream;
      final cubit = SupporterCubit(repository: repo);
      addTearDown(cubit.close);

      cubit.start();
      lifecycle.add((
        lifecycle: EntitlementLifecycle.pending,
        productId: 'divine.supporter.monthly',
      ));
      await pumpEventQueue();
      expect(cubit.state.status, SupporterStatus.pending);

      lifecycle.add((
        lifecycle: EntitlementLifecycle.confirming,
        productId: 'divine.supporter.monthly',
      ));
      await pumpEventQueue();
      expect(cubit.state.status, SupporterStatus.confirming);
    });
  });
}
