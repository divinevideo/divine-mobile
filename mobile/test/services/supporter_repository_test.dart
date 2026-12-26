// ABOUTME: Tests for SupporterRepository caching + stream bridging.
// ABOUTME: Uses a fake EntitlementValidator to drive entitlement changes.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// A controllable fake validator that emits on a stream we own.
class _FakeValidator implements EntitlementValidator {
  _FakeValidator(this._controller);

  final StreamController<SupporterEntitlement> _controller;
  final StreamController<SupporterPurchaseProof> proofController =
      StreamController<SupporterPurchaseProof>.broadcast();
  List<SupporterTier> products = const [];
  SupporterEntitlement purchaseResult = SupporterEntitlement.inactive;
  int restoreCallCount = 0;
  String? restoredPubkey;
  bool? restoredSilently;
  int purchaseCallCount = 0;
  SupporterTier? lastQuotedTier;
  int completePurchaseCallCount = 0;
  Completer<void>? completionObserved;
  void Function()? onRestore;
  Object? completionError;
  Object? restoreError;
  Object? purchaseError;
  Completer<void>? restoreCompleter;

  @override
  void startListening() {}

  @override
  Future<bool> get isAvailable async => true;

  @override
  Future<List<SupporterTier>> fetchProducts() async => products;

  @override
  Future<List<SupporterTier>> fetchConfirmationProducts() async => const [];

  @override
  Future<SupporterEntitlement> purchase(
    String productId, {
    SupporterTier? quotedTier,
    String? capturedPubkey,
    String? attemptId,
    bool Function()? canOpenStore,
  }) async {
    if (canOpenStore != null && !canOpenStore()) {
      throw const PurchaseFailedException('cancelled', 'Never opened.');
    }
    purchaseCallCount++;
    lastQuotedTier = quotedTier;
    if (purchaseError != null) throw purchaseError!;
    return purchaseResult;
  }

  @override
  Future<SupporterEntitlement> restorePurchases({
    String? capturedPubkey,
    String? attemptId,
    bool silent = false,
  }) async {
    restoreCallCount++;
    restoredPubkey = capturedPubkey;
    restoredSilently = silent;
    if (restoreError != null) throw restoreError!;
    onRestore?.call();
    await restoreCompleter?.future;
    return purchaseResult;
  }

  @override
  Stream<SupporterEntitlement> get entitlementChanges => _controller.stream;

  @override
  Stream<EntitlementLifecycleChange> get lifecycleChanges =>
      const Stream.empty();

  @override
  Stream<SupporterPurchaseProof> get purchaseProofChanges =>
      proofController.stream;

  @override
  Future<void> completePurchase(SupporterPurchaseProof proof) async {
    completePurchaseCallCount++;
    if (completionError != null) throw completionError!;
    completionObserved?.complete();
  }

  void emit(SupporterEntitlement e) => _controller.add(e);

  void emitError(Object error, [StackTrace? stackTrace]) =>
      _controller.addError(error, stackTrace);

  @override
  void dispose() {
    unawaited(proofController.close());
  }
}

void main() {
  const pubkeyA =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const pubkeyB =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  SupporterApiClient buildApiClient({
    bool active = false,
    String pubkey = pubkeyA,
    int? claimStatus,
    String? claimErrorCode,
    Completer<void>? claimObserved,
  }) {
    return SupporterApiClient(
      baseUri: Uri.parse('https://supporters.test'),
      httpClient: MockClient((request) async {
        if (request.method == 'POST' && claimStatus != null) {
          claimObserved?.complete();
          return http.Response(
            jsonEncode({
              'error': {'code': claimErrorCode},
            }),
            claimStatus,
          );
        }
        return http.Response(
          jsonEncode({
            'status': active ? 'active' : 'inactive',
            'entitlement': {
              if (active) 'productId': 'divine.supporter.monthly',
              'source': 'server',
              'isActive': active,
            },
            'recognition': <String, dynamic>{},
          }),
          200,
        );
      }),
      authHeaderProvider: ({required url, required method, payload}) async =>
          (authorizationHeader: 'Nostr test-token', pubkey: pubkey),
    );
  }

  SharedPreferences.setMockInitialValues({});

  group(SupporterRepository, () {
    late _FakeValidator validator;
    late StreamController<SupporterEntitlement> controller;

    setUp(() {
      // Reset the in-memory SharedPreferences between tests so writes in one
      // test do not leak into the next (the mock persists across getInstance
      // calls within a test process).
      SharedPreferences.setMockInitialValues({});
      controller = StreamController<SupporterEntitlement>.broadcast();
      validator = _FakeValidator(controller);
    });

    tearDown(() async {
      await controller.close();
    });

    test('an older account refresh cannot undo a verified purchase', () async {
      final prefs = await SharedPreferences.getInstance();
      final initialResponse = Completer<http.Response>();
      final initialRequested = Completer<void>();
      var reads = 0;
      http.Response response({required bool active}) => http.Response(
        jsonEncode({
          'status': active ? 'active' : 'expired',
          'entitlement': {
            if (active) 'productId': 'divine.supporter.monthly',
            'source': 'server',
            'isActive': active,
          },
          'recognition': <String, dynamic>{},
        }),
        200,
      );
      final client = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        httpClient: MockClient((request) async {
          if (request.method == 'GET') {
            if (reads++ == 0) {
              initialRequested.complete();
              return initialResponse.future;
            }
            return response(active: false);
          }
          return response(active: true);
        }),
        authHeaderProvider: ({required url, required method, payload}) async =>
            (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
      );
      addTearDown(client.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: client,
      );
      addTearDown(repo.dispose);
      final changes = <SupporterEntitlement>[];
      final subscription = repo.changes.listen(changes.add);
      addTearDown(subscription.cancel);
      final refresh = repo.refreshFromServer();
      await initialRequested.future;
      validator.completionObserved = Completer<void>();
      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'checkout-refresh-race',
          store: 'google',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
        ),
      );
      await validator.completionObserved!.future;
      expect(repo.isSupporter, isTrue);

      initialResponse.complete(response(active: false));
      final snapshot = await refresh;
      await pumpEventQueue();

      expect(snapshot.entitlement.isSupporter, isTrue);
      expect(repo.isSupporter, isTrue);
      expect(changes.map((entitlement) => entitlement.isSupporter), [true]);
      final cached = jsonDecode(
        prefs.getString('divine_supporter_entitlement:$pubkeyA')!,
      ) as Map<String, dynamic>;
      expect(SupporterEntitlement.fromJson(cached).isSupporter, isTrue);

      // A new refresh after the claim still applies a genuine expiry.
      await repo.refreshFromServer();
      await pumpEventQueue();
      expect(repo.isSupporter, isFalse);
      expect(changes.map((entitlement) => entitlement.isSupporter), [
        true,
        false,
      ]);
    });

    test('checkout shares an account refresh already in flight', () async {
      final prefs = await SharedPreferences.getInstance();
      final response = Completer<http.Response>();
      final requested = Completer<void>();
      var reads = 0;
      final client = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        httpClient: MockClient((request) async {
          reads++;
          if (!requested.isCompleted) requested.complete();
          return response.future;
        }),
        authHeaderProvider: ({required url, required method, payload}) async =>
            (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
      );
      addTearDown(client.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: client,
      );
      addTearDown(repo.dispose);
      final refresh = repo.refreshFromServer();
      await requested.future;
      final purchase = repo.purchase('divine.supporter.monthly');
      await pumpEventQueue();
      expect(reads, 1);
      expect(validator.purchaseCallCount, 0);

      response.complete(
        http.Response(
          jsonEncode({
            'status': 'expired',
            'entitlement': {'source': 'server', 'isActive': false},
            'recognition': <String, dynamic>{},
          }),
          200,
        ),
      );
      await refresh;
      await purchase;
      expect(validator.purchaseCallCount, 1);
    });

    test('concurrent server refreshes share one request', () async {
      // The Supporter screen, purchase recovery and a purchase can each ask
      // for a refresh at once; sharing the in-flight read means one signed
      // request, and one prompt for an external signer, instead of several.
      final prefs = await SharedPreferences.getInstance();
      var calls = 0;
      final response = Completer<http.Response>();
      final client = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        authHeaderProvider: ({required url, required method, payload}) async =>
            (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
        httpClient: MockClient((_) {
          calls++;
          return response.future;
        }),
      );
      addTearDown(client.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: client,
      );
      addTearDown(repo.dispose);

      final first = repo.refreshFromServer();
      final second = repo.refreshFromServer();
      response.complete(
        http.Response(
          jsonEncode({
            'status': 'active',
            'entitlement': {'source': 'server', 'isActive': true},
            'recognition': {'haloVisible': false},
          }),
          200,
        ),
      );
      await Future.wait([first, second]);
      expect(calls, 1);
    });

    test(
      'passive refresh finds existing membership once without store restore',
      () async {
        final prefs = await SharedPreferences.getInstance();
        var calls = 0;
        final response = Completer<http.Response>();
        final client = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          authHeaderProvider:
              ({required url, required method, payload}) async =>
                  (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
          httpClient: MockClient((_) {
            calls++;
            return response.future;
          }),
        );
        addTearDown(client.dispose);
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: client,
        );
        addTearDown(repo.dispose);
        final first = repo.refreshIfStale();
        final second = repo.refreshIfStale();
        response.complete(
          http.Response(
            jsonEncode({
              'status': 'active',
              'entitlement': {'source': 'server', 'isActive': true},
              'recognition': {'haloVisible': true, 'discoveryVisible': true},
            }),
            200,
          ),
        );
        await Future.wait([first, second]);
        await repo.refreshIfStale();
        expect(calls, 1);
        expect(repo.isSupporter, isTrue);
        expect(repo.snapshot?.haloVisible, isTrue);
        expect(validator.restoreCallCount, 0);
        await pumpEventQueue();
        final reloaded = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
        );
        final other = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
        );
        addTearDown(reloaded.dispose);
        addTearDown(other.dispose);
        expect(reloaded.isSupporter, isTrue);
        expect(reloaded.snapshot?.haloVisible, isTrue);
        expect(reloaded.snapshot?.discoveryVisible, isTrue);
        expect(other.isSupporter, isFalse);
        expect(other.snapshot, isNull);
      },
    );

    test('recognition-only updates notify listeners and preserve other preferences', () async {
      final prefs = await SharedPreferences.getInstance();
      var visible = false;
      final client = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        authHeaderProvider: ({required url, required method, payload}) async =>
            (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
        httpClient: MockClient((request) async {
          if (request.method == 'PATCH') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            expect(payload['discovery_visible'], isTrue);
            expect(payload['founding_history_visible'], isTrue);
            visible = payload['halo_visible'] as bool;
          }
          return http.Response(
            jsonEncode({
              'status': 'active',
              'entitlement': {'source': 'server', 'isActive': true},
              'recognition': {
                'haloVisible': visible,
                'discoveryVisible': true,
                'foundingHistoryVisible': true,
              },
            }),
            200,
          );
        }),
      );
      addTearDown(client.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: client,
      );
      addTearDown(repo.dispose);
      await repo.refreshFromServer();
      await pumpEventQueue();
      final changed = repo.changes.first;
      await repo.updateRecognition(
        haloVisible: true,
        discoveryVisible: true,
        foundingHistoryVisible: true,
      );
      expect(await changed, repo.current);
      expect(repo.snapshot?.haloVisible, isTrue);
    });

    test('transient and unknown responses preserve known membership', () async {
      final prefs = await SharedPreferences.getInstance();
      var mode = 'active';
      final client = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        authHeaderProvider: ({required url, required method, payload}) async =>
            (authorizationHeader: 'Nostr fixture', pubkey: pubkeyA),
        httpClient: MockClient(
          (_) async => mode == 'failure'
              ? http.Response('{}', 503)
              : http.Response(
                  jsonEncode({
                    'status': mode,
                    'entitlement': {
                      'source': 'server',
                      'isActive': mode == 'active',
                    },
                    'recognition': {'haloVisible': false},
                  }),
                  200,
                ),
        ),
      );
      addTearDown(client.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: client,
      );
      addTearDown(repo.dispose);
      await repo.refreshFromServer();
      expect(repo.isSupporter, isTrue);
      mode = 'failure';
      await expectLater(
        repo.refreshFromServer(),
        throwsA(isA<SupporterApiException>()),
      );
      expect(repo.isSupporter, isTrue);
      mode = 'unknown';
      await repo.refreshFromServer();
      expect(repo.isSupporter, isTrue);
      mode = 'expired';
      await repo.refreshFromServer();
      expect(repo.isSupporter, isFalse);
    });

    for (final mutation in ['recognition', 'claim']) {
      test(
        'newer $mutation wins over an older in-flight status refresh',
        () async {
          final read = Completer<http.Response>();
          final readStarted = Completer<void>();
          Map<String, dynamic> body(bool visible) => {
            'status': mutation == 'recognition' || visible
                ? 'active'
                : 'expired',
            'entitlement': {
              'source': 'server',
              'isActive': mutation == 'recognition' || visible,
            },
            'recognition': {'haloVisible': visible},
          };
          final client = SupporterApiClient(
            baseUri: Uri.parse('https://supporters.test'),
            authHeaderProvider: ({
              required url,
              required method,
              payload,
            }) async => (authorizationHeader: 'Nostr fixture', pubkey: pubkeyA),
            httpClient: MockClient((request) async {
              if (request.method == 'GET') {
                readStarted.complete();
                return read.future;
              }
              return http.Response(jsonEncode(body(true)), 200);
            }),
          );
          addTearDown(client.dispose);
          final repo = SupporterRepository(
            pubkey: pubkeyA,
            validator: validator,
            prefs: await SharedPreferences.getInstance(),
            apiClient: client,
          );
          addTearDown(repo.dispose);
          final refresh = repo.refreshFromServer();
          await readStarted.future;
          if (mutation == 'claim') {
            await repo.claimPurchase(
              const SupporterPurchaseClaim(
                store: 'apple',
                productId: 'divine.supporter.monthly',
                idempotencyKey: 'synthetic-claim',
                proof: {},
              ),
            );
          } else {
            await repo.updateRecognition(
              haloVisible: true,
              discoveryVisible: false,
              foundingHistoryVisible: false,
            );
          }
          expect(repo.isSupporter, isTrue);
          expect(repo.snapshot?.haloVisible, isTrue);
          read.complete(http.Response(jsonEncode(body(false)), 200));
          final result = await refresh;
          expect(repo.snapshot?.haloVisible, isTrue);
          expect(result.haloVisible, isTrue);
          expect(repo.isSupporter, isTrue);
          expect(result.entitlement.isSupporter, isTrue);
        },
      );
    }

    for (final error in <Object>[
      const StoreUnavailableException(),
      const PurchaseFailedException('not_started', 'Store did not start.'),
      const PurchaseFailedException('cancelled', 'Canceled.'),
      const PurchasePendingException(),
      const StoreProductNotFoundException(),
      const StoreOfferChangedException(),
    ]) {
      test('releases pending ownership after $error', () async {
        final prefs = await SharedPreferences.getInstance();
        final clientA = buildApiClient();
        final clientB = buildApiClient(pubkey: pubkeyB);
        addTearDown(clientA.dispose);
        addTearDown(clientB.dispose);
        final repoA = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: clientA,
        );
        validator.purchaseError = error;
        await expectLater(
          repoA.purchase('divine.supporter.monthly'),
          throwsA(same(error)),
        );
        repoA.dispose();
        validator.purchaseError = null;
        final repoB = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
          apiClient: clientB,
        );
        addTearDown(repoB.dispose);
        await repoB.purchase('divine.supporter.monthly');
        expect(validator.purchaseCallCount, 2);
      });
    }

    test(
      'a refused repeat checkout keeps the earlier checkout ownership',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final clientA = buildApiClient();
        final clientB = buildApiClient(pubkey: pubkeyB);
        addTearDown(clientA.dispose);
        addTearDown(clientB.dispose);
        // A's first checkout reaches the store, so its purchase may still be
        // unfinished there when A taps the plan again.
        final repoA = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: clientA,
        );
        await repoA.purchase('divine.supporter.monthly');
        validator.purchaseError = const PurchasePendingException();
        await expectLater(
          repoA.purchase('divine.supporter.monthly'),
          throwsA(isA<PurchasePendingException>()),
        );
        repoA.dispose();
        validator.purchaseError = null;
        final purchasesBefore = validator.purchaseCallCount;

        final repoB = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
          apiClient: clientB,
        );
        addTearDown(repoB.dispose);
        await expectLater(
          repoB.purchase('divine.supporter.monthly'),
          throwsA(
            isA<SupporterApiException>().having(
              (error) => error.kind,
              'kind',
              SupporterApiFailureKind.ownershipConflict,
            ),
          ),
        );
        expect(validator.purchaseCallCount, purchasesBefore);
      },
    );

    test('rejected legacy restore does not block the rightful owner', () async {
      final prefs = await SharedPreferences.getInstance();
      final clientB = buildApiClient(
        pubkey: pubkeyB,
        claimStatus: 409,
        claimErrorCode: 'ownership_conflict',
      );
      final repoB = SupporterRepository(
        pubkey: pubkeyB,
        validator: validator,
        prefs: prefs,
        apiClient: clientB,
      );
      addTearDown(clientB.dispose);
      final errors = <Object>[];
      repoB.changes.listen((_) {}, onError: errors.add);
      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'legacy-proof',
          store: 'apple',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyB,
        ),
      );
      await pumpEventQueue();
      expect(errors, hasLength(1));
      repoB.dispose();
      final clientA = buildApiClient(active: true);
      addTearDown(clientA.dispose);
      final repoA = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: clientA,
      );
      addTearDown(repoA.dispose);
      repoA.changes.listen((_) {}, onError: errors.add);
      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'legacy-proof',
          store: 'apple',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
        ),
      );
      await pumpEventQueue();
      expect(repoA.isSupporter, isTrue);
      expect(validator.completePurchaseCallCount, 1);
      expect(errors, hasLength(1));
    });

    test(
      'failed retry preserves ownership of an earlier unfinished purchase',
      () async {
        final prefs = await SharedPreferences.getInstance();
        const pendingKey =
            'divine_supporter_pending_owner:divine.supporter.monthly';
        await prefs.setString(pendingKey, pubkeyA);
        final client = buildApiClient();
        addTearDown(client.dispose);
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: client,
        );
        addTearDown(repo.dispose);
        validator.purchaseError = const StoreUnavailableException();
        await expectLater(
          repo.purchase('divine.supporter.monthly'),
          throwsA(isA<StoreUnavailableException>()),
        );
        expect(prefs.getString(pendingKey), pubkeyA);
      },
    );

    test(
      'legacy restore stays unbound through transient and ownership failures',
      () async {
        final prefs = await SharedPreferences.getInstance();
        var status = 503;
        final client = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          httpClient: MockClient(
            (request) async => http.Response(
              jsonEncode({
                'error': {
                  'code': status == 409
                      ? 'ownership_conflict'
                      : 'verification_unavailable',
                },
              }),
              status,
            ),
          ),
          authHeaderProvider:
              ({required url, required method, payload}) async =>
                  (authorizationHeader: 'Nostr test-token', pubkey: pubkeyB),
        );
        addTearDown(client.dispose);
        final repo = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
          apiClient: client,
        );
        addTearDown(repo.dispose);
        final errors = <Object>[];
        repo.changes.listen((_) {}, onError: errors.add);
        const proof = SupporterPurchaseProof(
          attemptId: 'legacy-retry-proof',
          store: 'apple',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyB,
        );
        validator.proofController.add(proof);
        await pumpEventQueue();
        expect(errors, hasLength(1));
        status = 409;
        validator.proofController.add(proof);
        await pumpEventQueue();
        expect(errors, hasLength(2));
        expect(
          prefs.getString('divine_supporter_proof_owner:legacy-retry-proof'),
          isNull,
        );
      },
    );

    test('loads inactive when no cache present', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);
      expect(repo.current, equals(SupporterEntitlement.inactive));
      expect(repo.isSupporter, isFalse);
    });

    test('hydrates cached entitlement on construction', () async {
      final cached = SupporterEntitlement(
        productId: 'divine.supporter.monthly',
        source: EntitlementSource.appStore,
        purchaseDate: DateTime.utc(2030),
      ).toJson();
      SharedPreferences.setMockInitialValues({
        'divine_supporter_entitlement:$pubkeyA': jsonEncode(cached),
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);
      expect(repo.current.productId, 'divine.supporter.monthly');
      expect(repo.isSupporter, isTrue);
    });

    test('reports no recoverable evidence without a cache or claim', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);
      expect(repo.hasRecoverableEvidence, isFalse);
    });

    test(
      'a cached non-member lookup is not evidence of a store purchase',
      () async {
        SharedPreferences.setMockInitialValues({
          'divine_supporter_entitlement:$pubkeyA': jsonEncode({
            ...SupporterEntitlement.inactive.toJson(),
            'status': 'expired',
            'recognition': {'haloVisible': false},
          }),
        });
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: await SharedPreferences.getInstance(),
        );
        addTearDown(repo.dispose);
        expect(repo.snapshot?.status, SupporterServerStatus.expired);
        expect(repo.hasRecoverableEvidence, isFalse);
      },
    );

    test('reports recoverable evidence from a cached entitlement', () async {
      final cached = SupporterEntitlement(
        productId: 'divine.supporter.monthly',
        source: EntitlementSource.appStore,
        purchaseDate: DateTime.utc(2030),
      ).toJson();
      SharedPreferences.setMockInitialValues({
        'divine_supporter_entitlement:$pubkeyA': jsonEncode(cached),
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);
      expect(repo.hasRecoverableEvidence, isTrue);
    });

    test('reports recoverable evidence from an interrupted claim', () async {
      SharedPreferences.setMockInitialValues({
        'divine_supporter_pending_owner:divine.supporter.monthly': pubkeyA,
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);
      expect(repo.hasRecoverableEvidence, isTrue);
    });

    test(
      "does not report recoverable evidence for another account's "
      'interrupted claim',
      () async {
        // The pending-owner key is shared device-wide (keyed by productId,
        // not by pubkey) so that an ownership conflict can be detected
        // across accounts. hasRecoverableEvidence must not treat its mere
        // presence as evidence for an unrelated account — otherwise every
        // account on a device inherits pubkeyA's interrupted claim and pays
        // for a background restore it has no stake in.
        SharedPreferences.setMockInitialValues({
          'divine_supporter_pending_owner:divine.supporter.monthly': pubkeyA,
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
        );
        addTearDown(repo.dispose);
        expect(repo.hasRecoverableEvidence, isFalse);
      },
    );

    test('marks expired cached entitlement inactive on load', () async {
      final cached = SupporterEntitlement(
        productId: 'divine.supporter.monthly',
        source: EntitlementSource.appStore,
        purchaseDate: DateTime.utc(2000),
        expirationDate: DateTime.utc(2000, 2),
      ).toJson();
      SharedPreferences.setMockInitialValues({
        'divine_supporter_entitlement:$pubkeyA': jsonEncode(cached),
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);
      expect(repo.isSupporter, isFalse);
    });

    test('updates current and persists when validator emits', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      final emitted = <SupporterEntitlement>[];
      repo.changes.listen(emitted.add);

      validator.emit(
        SupporterEntitlement(
          productId: 'divine.supporter.monthly',
          source: EntitlementSource.playStore,
          purchaseDate: DateTime.utc(2030),
        ),
      );
      // Allow the stream listener to fire.
      await pumpEventQueue();

      expect(repo.isSupporter, isTrue);
      expect(emitted.last.isSupporter, isTrue);

      final stored = prefs.getString('divine_supporter_entitlement:$pubkeyA');
      expect(stored, isNotNull);
      expect(stored, contains('divine.supporter.monthly'));
    });

    test('ignores duplicate emissions', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      var emissions = 0;
      repo.changes.listen((_) => emissions++);

      validator.emit(SupporterEntitlement.inactive);
      validator.emit(SupporterEntitlement.inactive);
      await pumpEventQueue();

      expect(emissions, 0);
    });

    test('forwards validator stream errors to repository listeners', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      const error = StoreUnavailableException();
      final errorFuture = expectLater(
        repo.changes,
        emitsError(isA<StoreUnavailableException>()),
      );
      validator.emitError(error);

      await errorFuture;
    });

    test('clearLocalEntitlement sets inactive and removes cache', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'divine_supporter_entitlement:$pubkeyA',
        jsonEncode(
          SupporterEntitlement(
            productId: 'p',
            source: EntitlementSource.appStore,
            purchaseDate: DateTime.utc(2030),
          ).toJson(),
        ),
      );
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      await repo.clearLocalEntitlement();
      expect(repo.isSupporter, isFalse);
      expect(prefs.getString('divine_supporter_entitlement:$pubkeyA'), isNull);
    });

    test('loads only the cache belonging to the active pubkey', () async {
      final active = SupporterEntitlement(
        productId: 'divine.supporter.monthly',
        source: EntitlementSource.appStore,
        purchaseDate: DateTime.utc(2030),
      );
      SharedPreferences.setMockInitialValues({
        'divine_supporter_entitlement:$pubkeyA': jsonEncode(active.toJson()),
        'divine_supporter_entitlement:$pubkeyB': jsonEncode(
          SupporterEntitlement.inactive.toJson(),
        ),
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyB,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      expect(repo.isSupporter, isFalse);
    });

    test(
      'silently restores configured purchases for the signed-in account',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final apiClient = buildApiClient();
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: apiClient,
        );
        addTearDown(repo.dispose);
        addTearDown(apiClient.dispose);

        await repo.recoverPurchases();

        expect(validator.restoreCallCount, 1);
        expect(validator.restoredPubkey, pubkeyA);
        expect(validator.restoredSilently, isTrue);
      },
    );

    test('coalesces concurrent automatic recovery attempts', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      addTearDown(apiClient.dispose);
      validator.restoreCompleter = Completer<void>();

      final first = repo.recoverPurchases();
      final second = repo.recoverPurchases();
      await pumpEventQueue();

      expect(validator.restoreCallCount, 1);
      validator.restoreCompleter!.complete();
      await Future.wait([first, second]);
    });

    test(
      'skips automatic recovery when no Worker client is configured',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
        );
        addTearDown(repo.dispose);

        await repo.recoverPurchases();

        expect(validator.restoreCallCount, 0);
      },
    );

    test(
      'restores once to acknowledge purchases even when already active',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final apiClient = buildApiClient(active: true);
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: apiClient,
        );
        addTearDown(repo.dispose);
        addTearDown(apiClient.dispose);

        await repo.recoverPurchases();
        await repo.recoverPurchases();

        expect(repo.isSupporter, isTrue);
        expect(validator.restoreCallCount, 1);
      },
    );

    test('does not repeat a successful recovery in the same process', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      addTearDown(apiClient.dispose);

      await repo.recoverPurchases();
      await repo.recoverPurchases();

      expect(validator.restoreCallCount, 1);
    });

    test(
      'retries a failed background restore without surfacing its error',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final apiClient = buildApiClient();
        final repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: apiClient,
        );
        addTearDown(repo.dispose);
        addTearDown(apiClient.dispose);
        validator.restoreError = const StoreUnavailableException();
        final errors = <Object>[];
        repo.changes.listen((_) {}, onError: errors.add);

        await repo.recoverPurchases();
        await repo.recoverPurchases();

        expect(validator.restoreCallCount, 2);
        expect(errors, isEmpty);
      },
    );

    test('does not retry a purchase owned by another account', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'divine_supporter_proof_owner:stable-attempt-1234',
        pubkeyA,
      );
      final claimObserved = Completer<void>();
      final apiClient = buildApiClient(
        claimStatus: 409,
        claimErrorCode: 'ownership_conflict',
        claimObserved: claimObserved,
      );
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      addTearDown(apiClient.dispose);

      await repo.recoverPurchases();
      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'stable-attempt-1234',
          store: 'apple',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
          silent: true,
        ),
      );
      await claimObserved.future;
      await pumpEventQueue();
      await repo.recoverPurchases();

      expect(validator.restoreCallCount, 1);
      expect(validator.completePurchaseCallCount, 0);
    });

    test('retries store acknowledgement after canonical activation', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'divine_supporter_proof_owner:stable-attempt-1234',
        pubkeyA,
      );
      final apiClient = buildApiClient(active: true);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      addTearDown(apiClient.dispose);
      validator.completionError = StateError('Store disconnected');
      const proof = SupporterPurchaseProof(
        attemptId: 'stable-attempt-1234',
        store: 'google',
        productId: 'divine.supporter.monthly',
        serverVerificationData: 'opaque-proof',
        localVerificationData: '',
        capturedPubkey: pubkeyA,
        silent: true,
      );
      validator.proofController.add(proof);
      await pumpEventQueue();
      expect(repo.isSupporter, isTrue);
      expect(validator.completePurchaseCallCount, 1);
      validator.completionError = null;
      validator.completionObserved = Completer<void>();
      validator.onRestore = () => validator.proofController.add(proof);

      await repo.recoverPurchases();
      await validator.completionObserved!.future;

      expect(validator.completePurchaseCallCount, 2);
    });

    test('failed claim during restore remains retryable', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'divine_supporter_proof_owner:stable-attempt-1234',
        pubkeyA,
      );
      final claimObserved = Completer<void>();
      final apiClient = buildApiClient(
        claimStatus: 503,
        claimObserved: claimObserved,
      );
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      addTearDown(apiClient.dispose);
      validator.restoreCompleter = Completer<void>();
      final recovery = repo.recoverPurchases();
      await pumpEventQueue();
      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'stable-attempt-1234',
          store: 'apple',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
          silent: true,
        ),
      );
      await claimObserved.future;
      await pumpEventQueue();
      validator.restoreCompleter!.complete();
      await recovery;
      await repo.recoverPurchases();

      expect(validator.restoreCallCount, 2);
      expect(validator.completePurchaseCallCount, 0);
    });

    test('acknowledges a purchase once after a successful claim', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient(active: true);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      addTearDown(apiClient.dispose);
      validator.completionObserved = Completer<void>();

      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'stable-attempt-1234',
          store: 'google',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
        ),
      );
      await validator.completionObserved!.future;

      expect(validator.completePurchaseCallCount, 1);
      expect(repo.isSupporter, isTrue);
    });

    group('settledPurchases', () {
      const productId = 'divine.supporter.monthly';
      late String readStatus;
      late String claimStatus;
      late List<Completer<void>> heldClaims;
      late SupporterRepository repo;
      late List<SupporterEntitlement> settled;
      late List<String> restored;

      http.Response snapshotResponse(String status) => http.Response(
        jsonEncode({
          'status': status,
          'entitlement': {
            if (status == 'active') 'productId': productId,
            'source': 'server',
            'isActive': status == 'active',
          },
          'recognition': <String, dynamic>{},
        }),
        200,
      );

      SupporterPurchaseProof proof(
        String attemptId, {
        bool silent = false,
        String product = productId,
      }) => SupporterPurchaseProof(
        attemptId: attemptId,
        store: 'apple',
        productId: product,
        serverVerificationData: 'opaque-proof',
        localVerificationData: '',
        capturedPubkey: pubkeyA,
        silent: silent,
      );

      /// Holds the next claim until the returned completer completes.
      Completer<void> holdNextClaim() {
        final hold = Completer<void>();
        heldClaims.add(hold);
        return hold;
      }

      setUp(() async {
        readStatus = 'expired';
        claimStatus = 'expired';
        heldClaims = [];
        final apiClient = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          authHeaderProvider: ({
            required url,
            required method,
            payload,
          }) async => (authorizationHeader: 'Nostr fixture', pubkey: pubkeyA),
          httpClient: MockClient((request) async {
            if (request.method != 'POST') return snapshotResponse(readStatus);
            if (heldClaims.isNotEmpty) {
              await heldClaims.removeAt(0).future;
            }
            return snapshotResponse(claimStatus);
          }),
        );
        addTearDown(apiClient.dispose);
        repo = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: await SharedPreferences.getInstance(),
          apiClient: apiClient,
        );
        addTearDown(repo.dispose);
        settled = [];
        final subscription = repo.settledPurchases.listen(settled.add);
        addTearDown(subscription.cancel);
        restored = [];
        final restores = repo.claimedRestores.listen(restored.add);
        addTearDown(restores.cancel);
      });

      test('a routine refresh does not settle an open checkout', () async {
        await repo.purchase(productId);
        await repo.refreshFromServer();
        await pumpEventQueue();

        expect(settled, isEmpty);

        validator.proofController.add(proof('checkout-after-refresh'));
        await pumpEventQueue();
        expect(settled, hasLength(1));
      });

      test(
        'settles a checkout the Worker verified but did not grant',
        () async {
          await repo.purchase(productId);
          validator.proofController.add(proof('checkout-refused'));
          await pumpEventQueue();

          expect(settled, hasLength(1));
          expect(settled.single.isSupporter, isFalse);
          expect(repo.isSupporter, isFalse);
        },
      );

      test('settles a checkout whose claim granted access', () async {
        claimStatus = 'active';
        await repo.purchase(productId);
        validator.proofController.add(proof('checkout-granted'));
        await pumpEventQueue();

        expect(settled, hasLength(1));
        expect(settled.single.isSupporter, isTrue);
      });

      for (final (open, late) in [
        (productId, confirmationProductIds.first),
        (confirmationProductIds.first, productId),
      ]) {
        test('a late $late does not settle a checkout for $open', () async {
          await repo.purchase(late);
          await repo.purchase(open);

          validator.proofController.add(proof('late', product: late));
          await pumpEventQueue();
          expect(settled, isEmpty);
          expect(restored, [late]);

          validator.proofController.add(proof('checkout', product: open));
          await pumpEventQueue();
          expect(settled, hasLength(1));
          expect(restored, [late]);
        });
      }

      test(
        'reports a claim the user restored, but not a background one',
        () async {
          validator.proofController.add(proof('background', silent: true));
          await pumpEventQueue();
          expect(restored, isEmpty);

          await repo.restorePurchases();
          validator.proofController.add(proof('restored'));
          await pumpEventQueue();
          expect(restored, [productId]);
          expect(settled, isEmpty);
        },
      );

      test(
        'tracks hasClaimInFlight while a foreground claim is pending and '
        'clears it on success or failure',
        () async {
          await repo.purchase(productId);
          final gate = holdNextClaim();
          validator.proofController.add(proof('in-flight-ok'));
          await pumpEventQueue();

          expect(repo.hasClaimInFlight(productId), isTrue);
          expect(
            repo.hasClaimInFlight(confirmationProductIds.first),
            isFalse,
          );

          gate.complete();
          await pumpEventQueue();
          expect(repo.hasClaimInFlight(productId), isFalse);

          // Failure path also clears hasClaimInFlight.
          final errors = <Object>[];
          final errSub = repo.changes.listen((_) {}, onError: errors.add);
          addTearDown(errSub.cancel);
          await repo.purchase(productId);
          final failGate = holdNextClaim();
          validator.proofController.add(proof('in-flight-fail'));
          await pumpEventQueue();
          expect(repo.hasClaimInFlight(productId), isTrue);

          failGate.completeError(
            const SupporterApiException(
              SupporterApiFailureKind.ownershipConflict,
              'Owned by another account.',
            ),
          );
          await pumpEventQueue();
          expect(repo.hasClaimInFlight(productId), isFalse);
          expect(errors, isNotEmpty);
        },
      );

      test('settles a checkout only once', () async {
        await repo.purchase(productId);
        validator.proofController
          ..add(proof('checkout-first'))
          ..add(proof('checkout-second'));
        await pumpEventQueue();

        expect(validator.completePurchaseCallCount, equals(2));
        expect(settled, hasLength(1));
      });

      test('does not settle a silent background claim', () async {
        await repo.purchase(productId);
        validator.proofController.add(proof('background', silent: true));
        await pumpEventQueue();

        expect(validator.completePurchaseCallCount, equals(1));
        expect(settled, isEmpty);
      });

      test('does not settle a claim when no checkout is open', () async {
        validator.proofController.add(proof('no-checkout'));
        await pumpEventQueue();

        expect(validator.completePurchaseCallCount, equals(1));
        expect(settled, isEmpty);
      });

      test('does not settle a checkout the store ended', () async {
        validator.purchaseError = const PurchaseFailedException(
          'cancelled',
          'Purchase was cancelled.',
        );
        await expectLater(
          repo.purchase(productId),
          throwsA(isA<PurchaseFailedException>()),
        );

        validator.proofController.add(proof('late-delivery'));
        await pumpEventQueue();

        expect(validator.completePurchaseCallCount, equals(1));
        expect(settled, isEmpty);
      });

      test(
        'a restore claim finishing mid-checkout does not settle it',
        () async {
          final restoreClaim = holdNextClaim();
          await repo.restorePurchases();
          validator.proofController.add(proof('restored'));
          await pumpEventQueue();
          await repo.purchase(productId);

          restoreClaim.complete();
          await pumpEventQueue();
          expect(validator.completePurchaseCallCount, equals(1));
          expect(settled, isEmpty);

          validator.proofController.add(proof('checkout'));
          await pumpEventQueue();
          expect(settled, hasLength(1));
        },
      );

      test(
        'an earlier checkout claim does not settle a later checkout',
        () async {
          final earlierClaim = holdNextClaim();
          await repo.purchase(productId);
          validator.proofController.add(proof('earlier-checkout'));
          await pumpEventQueue();
          await repo.purchase(productId);

          earlierClaim.complete();
          await pumpEventQueue();
          expect(validator.completePurchaseCallCount, equals(1));
          expect(settled, isEmpty);

          validator.proofController.add(proof('later-checkout'));
          await pumpEventQueue();
          expect(settled, hasLength(1));
        },
      );

      test(
        'settles with known membership when the claim is inconclusive',
        () async {
          await repo.purchase(productId);
          validator.emit(
            const SupporterEntitlement(
              productId: productId,
              source: EntitlementSource.server,
            ),
          );
          await pumpEventQueue();
          expect(repo.isSupporter, isTrue);

          claimStatus = 'unknown';
          validator.proofController.add(proof('checkout-inconclusive'));
          await pumpEventQueue();

          expect(settled, hasLength(1));
          expect(settled.single.isSupporter, isTrue);
          expect(repo.isSupporter, isTrue);
        },
      );
    });

    test('leaves a redelivered proof unacknowledged and surfaces unavailable '
        'when no verification client is configured', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      final errorFuture = expectLater(
        repo.changes,
        emitsError(
          isA<SupporterApiException>().having(
            (error) => error.kind,
            'kind',
            SupporterApiFailureKind.unavailable,
          ),
        ),
      );

      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'stable-attempt-1234',
          store: 'apple',
          productId: 'divine.supporter.monthly',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
        ),
      );

      await errorFuture;
      // The store proof must stay unacknowledged so it can be redelivered once
      // a verification client is configured.
      expect(validator.completePurchaseCallCount, 0);
      expect(repo.isSupporter, isFalse);
    });

    test('logs why the Worker rejected a claim', () async {
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      final prefs = await SharedPreferences.getInstance();
      final client = buildApiClient(
        claimStatus: 400,
        claimErrorCode: 'invalid_proof',
      );
      addTearDown(client.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: client,
      );
      addTearDown(repo.dispose);
      final errorFuture = expectLater(
        repo.changes,
        emitsError(isA<SupporterApiException>()),
      );

      validator.proofController.add(
        const SupporterPurchaseProof(
          attemptId: 'rejected-claim',
          store: 'apple',
          productId: 'divine.supporter.annual',
          serverVerificationData: 'opaque-proof',
          localVerificationData: '',
          capturedPubkey: pubkeyA,
        ),
      );
      await errorFuture;

      final claimFailure = logCapture.getRecentLogs().singleWhere(
        (entry) => entry.message.contains('claim failed'),
      );
      expect(
        claimFailure.message,
        contains('failure=requestFailed, status=400'),
      );
      expect(validator.completePurchaseCallCount, 0);
    });

    test(
      'routes a foreign purchase through owned restore after account switch',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final apiClientA = buildApiClient();
        addTearDown(apiClientA.dispose);
        final original = SupporterRepository(
          pubkey: pubkeyA,
          validator: validator,
          prefs: prefs,
          apiClient: apiClientA,
        );
        await original.purchase('divine.supporter.monthly');
        original.dispose();
        final paths = <String>[];
        final apiClientB = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          httpClient: MockClient((request) async {
            paths.add(request.url.path);
            return http.Response(
              jsonEncode({
                'error': {'code': 'ownership_conflict'},
              }),
              409,
            );
          }),
          authHeaderProvider:
              ({required url, required method, payload}) async =>
                  (authorizationHeader: 'Nostr test-token', pubkey: pubkeyB),
        );
        addTearDown(apiClientB.dispose);
        final switched = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
          apiClient: apiClientB,
        );
        addTearDown(switched.dispose);
        validator.proofController.add(
          const SupporterPurchaseProof(
            attemptId: 'stable-attempt-1234',
            store: 'apple',
            productId: 'divine.supporter.monthly',
            serverVerificationData: 'opaque-proof',
            localVerificationData: '',
            capturedPubkey: pubkeyB,
            silent: true,
          ),
        );
        await pumpEventQueue();

        expect(paths, ['/v1/purchases/restore']);
        expect(switched.isSupporter, isFalse);
        expect(validator.completePurchaseCallCount, 0);
      },
    );

    for (final status in [404, 503]) {
      test(
        'unbound automatic restore uses only the owned endpoint ($status)',
        () async {
          final prefs = await SharedPreferences.getInstance();
          final paths = <String>[];
          final apiClient = SupporterApiClient(
            baseUri: Uri.parse('https://supporters.test'),
            httpClient: MockClient((request) async {
              paths.add(request.url.path);
              return http.Response('{}', status);
            }),
            authHeaderProvider:
                ({required url, required method, payload}) async =>
                    (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
          );
          addTearDown(apiClient.dispose);
          final repo = SupporterRepository(
            pubkey: pubkeyA,
            validator: validator,
            prefs: prefs,
            apiClient: apiClient,
          );
          addTearDown(repo.dispose);
          final errors = <Object>[];
          repo.changes.listen((_) {}, onError: errors.add);
          validator.proofController.add(
            const SupporterPurchaseProof(
              attemptId: 'unbound-legacy-attempt',
              store: 'apple',
              productId: 'divine.supporter.monthly',
              serverVerificationData: 'opaque-proof',
              localVerificationData: '',
              capturedPubkey: pubkeyA,
              silent: true,
            ),
          );
          await pumpEventQueue();
          expect(paths, ['/v1/purchases/restore']);
          expect(validator.completePurchaseCallCount, 0);
          expect(errors, isEmpty);
          expect(
            prefs.getString(
              'divine_supporter_proof_owner:unbound-legacy-attempt',
            ),
            isNull,
          );
        },
      );
    }

    for (final passive in [false, true]) {
      test(
        'recovers a server-owned renewal with a new transaction ID (passive=$passive)',
        () async {
          final prefs = await SharedPreferences.getInstance();
          final paths = <String>[];
          final apiClient = SupporterApiClient(
            baseUri: Uri.parse('https://supporters.test'),
            httpClient: MockClient((request) async {
              paths.add(request.url.path);
              return http.Response(
                jsonEncode({
                  'status': 'active',
                  'entitlement': {
                    'productId': 'divine.supporter.monthly',
                    'source': 'server',
                    'isActive': true,
                  },
                }),
                200,
              );
            }),
            authHeaderProvider:
                ({required url, required method, payload}) async =>
                    (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
          );
          addTearDown(apiClient.dispose);
          final repo = SupporterRepository(
            pubkey: pubkeyA,
            validator: validator,
            prefs: prefs,
            apiClient: apiClient,
          );
          addTearDown(repo.dispose);
          validator.proofController.add(
            SupporterPurchaseProof(
              attemptId: 'new-renewal-transaction',
              store: 'apple',
              productId: 'divine.supporter.monthly',
              serverVerificationData: 'opaque-proof',
              localVerificationData: '',
              capturedPubkey: passive ? null : pubkeyA,
              silent: !passive,
            ),
          );
          await pumpEventQueue();
          expect(paths, ['/v1/purchases/restore']);
          expect(repo.isSupporter, isTrue);
          expect(validator.completePurchaseCallCount, 1);
          expect(
            prefs.getString(
              'divine_supporter_proof_owner:new-renewal-transaction',
            ),
            pubkeyA,
          );
        },
      );
    }

    test('checks authenticated server state before starting billing', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        httpClient: MockClient((_) async => http.Response('', 503)),
        authHeaderProvider: ({required url, required method, payload}) async =>
            (authorizationHeader: 'Nostr test-token', pubkey: pubkeyA),
      );
      addTearDown(apiClient.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);

      await expectLater(
        repo.purchase('divine.supporter.monthly'),
        throwsA(isA<SupporterApiException>()),
      );
      expect(validator.purchaseCallCount, 0);
    });

    test('a checkout that ended before the store opened leaves no '
        'unfinished purchase', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient();
      addTearDown(apiClient.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);

      await expectLater(
        repo.purchase('divine.confirmation.annual', canOpenStore: () => false),
        throwsA(isA<PurchaseFailedException>()),
      );

      expect(validator.purchaseCallCount, 0);
      expect(repo.hasUnfinishedPurchase(confirmationProductIds), isFalse);
    });

    test('a checkout that ended early leaves a newer one its marker', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient();
      addTearDown(apiClient.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);
      final product = confirmationProductIds.first;

      // Both start before either reaches the store.
      final ended = expectLater(
        repo.purchase(product, canOpenStore: () => false),
        throwsA(isA<PurchaseFailedException>()),
      );
      await repo.purchase(product);
      await ended;

      expect(validator.purchaseCallCount, 1);
      expect(repo.hasUnfinishedPurchase(confirmationProductIds), isTrue);
    });

    test('knows its own unfinished purchase of a product', () async {
      SharedPreferences.setMockInitialValues({
        'divine_supporter_pending_owner:divine.confirmation.annual': pubkeyA,
      });
      final prefs = await SharedPreferences.getInstance();
      SupporterRepository repoFor(String pubkey) {
        final repo = SupporterRepository(
          pubkey: pubkey,
          validator: validator,
          prefs: prefs,
        );
        addTearDown(repo.dispose);
        return repo;
      }

      final own = repoFor(pubkeyA);
      expect(own.hasUnfinishedPurchase(confirmationProductIds), isTrue);
      expect(own.hasUnfinishedPurchase(supporterProductIds), isFalse);
      expect(
        repoFor(pubkeyB).hasUnfinishedPurchase(confirmationProductIds),
        isFalse,
      );
    });

    test('hands the plan on screen to the store', () async {
      const annual = SupporterTier(
        productId: 'divine.supporter.annual',
        title: 'Supporter',
        price: r'$49.99',
      );
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient();
      addTearDown(apiClient.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);

      await repo.purchase(annual.productId, quotedTier: annual);

      expect(validator.purchaseCallCount, 1);
      expect(validator.lastQuotedTier, same(annual));
    });

    test('does not charge an already active supporter again', () async {
      final prefs = await SharedPreferences.getInstance();
      final apiClient = buildApiClient(active: true);
      addTearDown(apiClient.dispose);
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: apiClient,
      );
      addTearDown(repo.dispose);

      final entitlement = await repo.purchase('divine.supporter.monthly');

      expect(entitlement.isSupporter, isTrue);
      expect(validator.purchaseCallCount, 0);
    });

    test('refuses to start billing without a verification client', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
      );
      addTearDown(repo.dispose);

      await expectLater(
        repo.purchase('divine.supporter.monthly'),
        throwsA(
          isA<SupporterApiException>().having(
            (error) => error.kind,
            'kind',
            SupporterApiFailureKind.unavailable,
          ),
        ),
      );
      expect(validator.purchaseCallCount, 0);
    });

    test(
      'does not claim another account unfinished redelivery under the pending '
      'account',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final posts = <String>[];
        final clientB = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          httpClient: MockClient((request) async {
            if (request.method == 'POST') posts.add(request.url.path);
            return http.Response(
              jsonEncode({
                'status': 'inactive',
                'entitlement': {
                  'source': 'server',
                  'isActive': false,
                },
                'recognition': <String, dynamic>{},
              }),
              200,
            );
          }),
          authHeaderProvider:
              ({required url, required method, payload}) async =>
                  (authorizationHeader: 'Nostr test-token', pubkey: pubkeyB),
        );
        addTearDown(clientB.dispose);
        final repoB = SupporterRepository(
          pubkey: pubkeyB,
          validator: validator,
          prefs: prefs,
          apiClient: clientB,
        );
        addTearDown(repoB.dispose);

        // B starts a purchase, setting the product-scoped pending marker to B.
        await repoB.purchase('divine.supporter.monthly');
        // Account A's paid-but-unclaimed transaction redelivers during B's
        // automatic recovery. The restore context captures B even though the
        // receipt may belong to another store account, so silent recovery must
        // never treat that captured pubkey as first-time claim authority.
        validator.proofController.add(
          const SupporterPurchaseProof(
            attemptId: 'account-a-unfinished',
            store: 'apple',
            productId: 'divine.supporter.monthly',
            serverVerificationData: 'account-a-receipt',
            localVerificationData: '',
            capturedPubkey: pubkeyB,
            silent: true,
          ),
        );
        await pumpEventQueue();

        // The redelivery must not first-time-claim A's receipt under B. It may
        // only reach the restore endpoint, which the server fails closed.
        expect(posts, isNot(contains('/v1/purchases/claim')));
        expect(repoB.isSupporter, isFalse);
      },
    );

    test('preflight rejects a purchase when another account holds the pending '
        'marker', () async {
      final prefs = await SharedPreferences.getInstance();
      final clientA = buildApiClient();
      final clientB = buildApiClient(pubkey: pubkeyB);
      addTearDown(clientA.dispose);
      addTearDown(clientB.dispose);
      // Account A leaves a pending marker by starting (not finishing) a buy.
      final repoA = SupporterRepository(
        pubkey: pubkeyA,
        validator: validator,
        prefs: prefs,
        apiClient: clientA,
      );
      await repoA.purchase('divine.supporter.monthly');
      repoA.dispose();
      final purchasesBefore = validator.purchaseCallCount;

      final repoB = SupporterRepository(
        pubkey: pubkeyB,
        validator: validator,
        prefs: prefs,
        apiClient: clientB,
      );
      addTearDown(repoB.dispose);
      await expectLater(
        repoB.purchase('divine.supporter.monthly'),
        throwsA(
          isA<SupporterApiException>().having(
            (error) => error.kind,
            'kind',
            SupporterApiFailureKind.ownershipConflict,
          ),
        ),
      );
      // B never reached the store: preflight refused before billing started.
      expect(validator.purchaseCallCount, purchasesBefore);
    });
  });
}
