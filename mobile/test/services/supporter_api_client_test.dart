// ABOUTME: Contract tests for the NIP-98 authenticated supporter Worker client.
// ABOUTME: Verifies canonical response mapping and typed failure boundaries.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/supporter_api_client.dart';

class _MockHttpClient extends Mock implements http.Client {}

void main() {
  late _MockHttpClient httpClient;
  late List<({String url, HttpMethod method, String? payload})> authCalls;

  SupporterApiClient buildClient() => SupporterApiClient(
    baseUri: Uri.parse('https://supporters.test'),
    httpClient: httpClient,
    authHeaderProvider: ({required url, required method, payload}) async {
      authCalls.add((url: url, method: method, payload: payload));
      return (
        authorizationHeader: 'Nostr test-token',
        pubkey:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
    },
  );

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://supporters.test/fallback'));
  });

  setUp(() {
    httpClient = _MockHttpClient();
    authCalls = [];
  });

  tearDown(() => httpClient.close());

  group('public recognition', () {
    const pubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    for (final visible in [true, false]) {
      test('returns $visible without calling the signer', () async {
        when(() => httpClient.get(any(), headers: any(named: 'headers')))
            .thenAnswer(
              (_) async => http.Response(
                jsonEncode({
                  'supporters': visible
                      ? [
                          {'pubkey': pubkey, 'haloVisible': true},
                        ]
                      : [],
                }),
                200,
              ),
            );
        expect(await buildClient().fetchPublicRecognition(pubkey), visible);
        expect(authCalls, isEmpty);
        final request =
            verify(
                  () => httpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(request.path, '/v1/public/supporters');
        expect(request.queryParameters, {'pubkeys': pubkey});
      });
    }
    test(
      'hides recognition on errors or a response for another account',
      () async {
        when(() => httpClient.get(any(), headers: any(named: 'headers')))
            .thenAnswer((_) async => http.Response('{"supporters":[]}', 503));
        expect(await buildClient().fetchPublicRecognition(pubkey), isFalse);

        // A 200 that names some other account must not badge this one.
        final other = 'b' * 64;
        when(
          () => httpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"supporters":[{"pubkey":"$other","haloVisible":true}]}',
            200,
          ),
        );
        expect(await buildClient().fetchPublicRecognition(pubkey), isFalse);
        expect(authCalls, isEmpty);
      },
    );

    test('hides recognition the account has not made visible', () async {
      when(
        () => httpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer(
        (_) async => http.Response(
          '{"supporters":[{"pubkey":"$pubkey","haloVisible":false}]}',
          200,
        ),
      );
      expect(await buildClient().fetchPublicRecognition(pubkey), isFalse);
    });
  });

  group('SupporterApiClient methods', () {
    test('does not extend expired billing grace', () {
      final past = DateTime.now().toUtc().subtract(const Duration(days: 1));
      final snapshot = SupporterAccountSnapshot.fromJson({
        'status': 'grace',
        'entitlement': {
          'isActive': true,
          'expirationDate': past
              .subtract(const Duration(days: 3))
              .toIso8601String(),
        },
        'graceThroughAt': past.toIso8601String(),
      });
      expect(snapshot.entitlement.isSupporter, isFalse);
    });

    test('preserves supporter status until billing grace ends', () {
      final paidThrough = DateTime.now().toUtc().subtract(
        const Duration(days: 1),
      );
      final graceThrough = DateTime.now().toUtc().add(const Duration(days: 3));
      final snapshot = SupporterAccountSnapshot.fromJson({
        'status': 'grace',
        'entitlement': {
          'productId': 'divine.supporter.monthly',
          'source': 'app_store',
          'isActive': true,
          'expirationDate': paidThrough.toIso8601String(),
        },
        'paidThroughAt': paidThrough.toIso8601String(),
        'graceThroughAt': graceThrough.toIso8601String(),
      });

      expect(snapshot.entitlement.isSupporter, isTrue);
      expect(snapshot.entitlement.expirationDate, graceThrough);
      expect(snapshot.paidThrough, paidThrough);
    });

    test('parses confirmation.isActive from /v1/me snapshots', () {
      final active = SupporterAccountSnapshot.fromJson({
        'status': 'none',
        'entitlement': {'isActive': false},
        'confirmation': {'isActive': true},
      });
      expect(active.entitlement.isSupporter, isFalse);
      expect(active.confirmationActive, isTrue);

      final absent = SupporterAccountSnapshot.fromJson({
        'status': 'none',
        'entitlement': {'isActive': false},
      });
      expect(absent.confirmationActive, isFalse);

      final malformed = SupporterAccountSnapshot.fromJson({
        'status': 'none',
        'entitlement': {'isActive': false},
        'confirmation': {'isActive': 'yes'},
      });
      expect(malformed.confirmationActive, isFalse);
    });

    test(
      'fetchMe signs the exact Worker URL and maps canonical state',
      () async {
        when(
          () => httpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode({
              'status': 'grace',
              'entitlement': {
                'productId': 'divine.supporter.annual',
                'source': 'server',
                'purchaseDate': '2026-07-01T00:00:00.000Z',
                'expirationDate': '2026-08-01T00:00:00.000Z',
                'isActive': true,
              },
              'paidThroughAt': '2026-08-01T00:00:00.000Z',
              'graceThroughAt': '2026-08-08T00:00:00.000Z',
              'recognition': {
                'haloVisible': true,
                'discoveryVisible': false,
                'foundingHistoryVisible': false,
              },
              'foundingSupporter': false,
              'experimentalTrials': ['supporter_showcase'],
            }),
            200,
          ),
        );

        final snapshot = await buildClient().fetchMe(
          expectedPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        );

        expect(snapshot.status, SupporterServerStatus.grace);
        expect(snapshot.entitlement.productId, 'divine.supporter.annual');
        expect(snapshot.haloVisible, isTrue);
        expect(snapshot.experimentalTrials, ['supporter_showcase']);
        expect(authCalls.single.url, 'https://supporters.test/v1/me');
        expect(authCalls.single.method, HttpMethod.get);
        verify(
          () => httpClient.get(any(), headers: any(named: 'headers')),
        ).called(1);
      },
    );

    for (final existingOwnerOnly in [false, true]) {
      test(
        'signs the exact proof and endpoint (existingOwnerOnly=$existingOwnerOnly)',
        () async {
          late String requestBody;
          late Uri requestUri;
          when(
            () => httpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((invocation) async {
            requestUri = invocation.positionalArguments.first as Uri;
            requestBody = invocation.namedArguments[#body] as String;
            return http.Response(
              jsonEncode({
                'status': 'active',
                'entitlement': {
                  'productId': 'divine.supporter.monthly',
                  'source': 'server',
                  'isActive': true,
                },
                'recognition': {},
              }),
              200,
            );
          });

          final proof = {'signed_payload': 'opaque-proof-material'};
          await buildClient().claimPurchase(
            SupporterPurchaseClaim(
              store: 'apple',
              productId: 'divine.supporter.monthly',
              idempotencyKey: 'attempt-1234567890',
              proof: proof,
            ),
            existingOwnerOnly: existingOwnerOnly,
            expectedPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          );

          expect(jsonDecode(requestBody), {
            'store': 'apple',
            'product_id': 'divine.supporter.monthly',
            'idempotency_key': 'attempt-1234567890',
            'proof': proof,
          });
          final endpoint = existingOwnerOnly ? 'restore' : 'claim';
          expect(
            requestUri.toString(),
            'https://supporters.test/v1/purchases/$endpoint',
          );
          expect(authCalls.single.url, requestUri.toString());
          expect(authCalls.single.method, HttpMethod.post);
          expect(authCalls.single.payload, requestBody);
        },
      );
    }

    test('rejects a claim signed by a different account', () async {
      final client = SupporterApiClient(
        baseUri: Uri.parse('https://supporters.test'),
        httpClient: httpClient,
        authHeaderProvider: ({required url, required method, payload}) async =>
            (
              authorizationHeader: 'Nostr stale-token',
              pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
            ),
      );

      await expectLater(
        client.claimPurchase(
          const SupporterPurchaseClaim(
            store: 'apple',
            productId: 'divine.supporter.monthly',
            idempotencyKey: 'attempt-1234567890',
            proof: {'signed_payload': 'opaque-proof-material'},
          ),
          expectedPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
        throwsA(
          isA<SupporterApiException>().having(
            (error) => error.kind,
            'kind',
            SupporterApiFailureKind.unauthorized,
          ),
        ),
      );
      verifyNever(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      );
    });

    test(
      'rejects reads and preference writes signed by another account',
      () async {
        final client = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          httpClient: httpClient,
          authHeaderProvider:
              ({required url, required method, payload}) async => (
                authorizationHeader: 'Nostr stale-token',
                pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
              ),
        );
        const expectedPubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

        await expectLater(
          client.fetchMe(expectedPubkey: expectedPubkey),
          throwsA(isA<SupporterApiException>()),
        );
        await expectLater(
          client.updateRecognition(
            expectedPubkey: expectedPubkey,
            haloVisible: true,
            discoveryVisible: false,
            foundingHistoryVisible: false,
          ),
          throwsA(isA<SupporterApiException>()),
        );
        verifyNever(
          () => httpClient.get(any(), headers: any(named: 'headers')),
        );
        verifyNever(
          () => httpClient.patch(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        );
      },
    );

    test('maps ownership conflict to a typed API failure', () async {
      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'ownership_conflict'},
          }),
          409,
        ),
      );

      await expectLater(
        buildClient().claimPurchase(
          const SupporterPurchaseClaim(
            store: 'google',
            productId: 'divine.supporter.annual',
            idempotencyKey: 'attempt-1234567890',
            proof: {'purchase_token': 'opaque'},
          ),
          expectedPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
        throwsA(
          isA<SupporterApiException>().having(
            (error) => error.kind,
            'kind',
            SupporterApiFailureKind.ownershipConflict,
          ),
        ),
      );
    });

    test('treats a claim already in progress as retryable', () async {
      when(
        () => httpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'claim_in_progress'},
          }),
          409,
        ),
      );

      await expectLater(
        buildClient().claimPurchase(
          const SupporterPurchaseClaim(
            store: 'apple',
            productId: 'divine.supporter.monthly',
            idempotencyKey: 'attempt-1234567890',
            proof: {'signed_payload': 'opaque-proof-material'},
          ),
          expectedPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
        throwsA(
          isA<SupporterApiException>().having(
            (error) => error.kind,
            'kind',
            SupporterApiFailureKind.unavailable,
          ),
        ),
      );
    });
  });
}
