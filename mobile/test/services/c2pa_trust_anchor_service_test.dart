// ABOUTME: Tests for fetching and caching the ProofSign C2PA trust anchors.

import 'dart:async';

import 'package:cache_sync/cache_sync.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openvine/services/c2pa_trust_anchor_service.dart';

class _InMemoryCacheDao implements CacheDao {
  final Map<String, String> store = {};

  @override
  Future<CacheEntry?> readEntry(String key) async {
    final payload = store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: false);
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    store[key] = payload;
  }

  @override
  Future<void> delete(String key) async => store.remove(key);

  @override
  Future<void> deletePrefix(String prefix) async =>
      store.removeWhere((key, _) => key.startsWith(prefix));

  @override
  Future<int> totalPayloadBytes() async =>
      store.values.fold<int>(0, (sum, value) => sum + value.length);

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

const _certificate =
    '-----BEGIN CERTIFICATE-----\n'
    'MIIB0zCCAXmgAwIBAgIUAAAA\n'
    '-----END CERTIFICATE-----';

const _bundle =
    '# ProofSign current iOS signer\n'
    '$_certificate\n'
    '\n'
    '# ProofSign current Android signer\n'
    '$_certificate\n';

final Uri _anchorsUrl = Uri.parse(
  'https://proofsign.divine.video/.well-known/c2pa-trust-anchors.pem',
);

void main() {
  group(C2paTrustAnchorService, () {
    late DateTime now;
    late int requests;

    setUp(() async {
      await CacheSync.init(dao: _InMemoryCacheDao());
      now = DateTime(2026, 9, 28, 12);
      requests = 0;
    });

    C2paTrustAnchorService createService({http.Response Function()? respond}) {
      return C2paTrustAnchorService(
        now: () => now,
        httpClient: MockClient((request) async {
          requests++;
          expect(request.url, equals(_anchorsUrl));
          return (respond ?? () => http.Response(_bundle, 200))();
        }),
      );
    }

    group('load', () {
      test(
        'fetches the bundle and strips everything but certificates',
        () async {
          final anchors = await createService().load();

          expect(anchors, isNotNull);
          expect(anchors!.isFresh, isTrue);
          expect(anchors.pem, equals('$_certificate\n$_certificate\n'));
        },
      );

      test(
        'serves a bundle younger than the refresh interval from cache',
        () async {
          await createService().load();
          now = now.add(const Duration(minutes: 30));

          final anchors = await createService().load();

          expect(requests, equals(1));
          expect(anchors!.isFresh, isFalse);
        },
      );

      test('refetches a cached bundle when forced', () async {
        await createService().load();

        final anchors = await createService().load(forceRefresh: true);

        expect(requests, equals(2));
        expect(anchors!.isFresh, isTrue);
      });

      test(
        'falls back to a stale cached bundle when the fetch fails',
        () async {
          await createService().load();
          now = now.add(const Duration(days: 2));

          final anchors = await createService(
            respond: () => http.Response('unavailable', 503),
          ).load();

          expect(anchors, isNotNull);
          expect(anchors!.isFresh, isFalse);
        },
      );

      test('drops a cached bundle older than the stale limit', () async {
        await createService().load();
        now = now.add(const Duration(days: 8));

        final anchors = await createService(
          respond: () => http.Response('unavailable', 503),
        ).load();

        expect(anchors, isNull);
      });

      test(
        'does not trust a bundle cached under a clock that ran ahead',
        () async {
          await createService().load();
          now = now.subtract(const Duration(days: 30));

          final anchors = await createService(
            respond: () => http.Response('unavailable', 503),
          ).load();

          expect(requests, equals(2));
          expect(anchors, isNull);
        },
      );

      test('asks once more when the first attempt hangs', () {
        fakeAsync((async) {
          final service = C2paTrustAnchorService(
            now: () => now,
            httpClient: MockClient((request) {
              requests++;
              // The first connection after a quiet spell hangs; the next
              // answers at once.
              return requests == 1
                  ? Completer<http.Response>().future
                  : Future.value(http.Response(_bundle, 200));
            }),
          );
          C2paTrustAnchors? anchors;

          unawaited(service.load().then((value) => anchors = value));
          async.elapse(C2paTrustAnchorService.attemptTimeout);

          expect(requests, equals(2));
          expect(anchors!.isFresh, isTrue);
        });
      });

      group('refetch interval', () {
        test('reuses a request made moments ago as fresh', () async {
          final service = createService();
          await service.load(forceRefresh: true);
          now = now.add(const Duration(seconds: 30));

          final anchors = await service.load(forceRefresh: true);

          expect(requests, equals(1));
          expect(anchors!.isFresh, isTrue);
        });

        test('waits no second time right after a request failed', () async {
          await createService().load();
          now = now.add(const Duration(days: 2));
          final service = createService(
            respond: () => http.Response('unavailable', 503),
          );
          await service.load();

          final anchors = await service.load(forceRefresh: true);

          expect(requests, equals(2));
          expect(anchors, isNotNull);
          expect(anchors!.isFresh, isFalse);
        });

        group('forgetFailedRequest', () {
          test('asks again at once after a failed request', () async {
            var fail = true;
            final service = createService(
              respond: () => fail
                  ? http.Response('unavailable', 503)
                  : http.Response(_bundle, 200),
            );
            expect(await service.load(), isNull);
            fail = false;
            now = now.add(const Duration(seconds: 10));

            service.forgetFailedRequest();
            final anchors = await service.load();

            expect(requests, equals(2));
            expect(anchors!.isFresh, isTrue);
          });

          test('keeps a bundle fetched moments ago', () async {
            final service = createService();
            await service.load(forceRefresh: true);
            now = now.add(const Duration(seconds: 10));

            service.forgetFailedRequest();
            final anchors = await service.load(forceRefresh: true);

            expect(requests, equals(1));
            expect(anchors!.isFresh, isTrue);
          });
        });

        test('asks again once the interval has passed', () async {
          final service = createService(
            respond: () => http.Response('unavailable', 503),
          );
          await service.load();
          now = now.add(C2paTrustAnchorService.refetchInterval);

          await service.load();

          expect(requests, equals(2));
        });

        test('shares a request that is still running', () async {
          final response = Completer<http.Response>();
          final service = C2paTrustAnchorService(
            now: () => now,
            httpClient: MockClient((request) {
              requests++;
              return response.future;
            }),
          );

          final first = service.load();
          final second = service.load();
          response.complete(http.Response(_bundle, 200));

          expect((await first)!.isFresh, isTrue);
          expect((await second)!.isFresh, isTrue);
          expect(requests, equals(1));
        });
      });

      test('rejects a response without a certificate', () async {
        final anchors = await createService(
          respond: () => http.Response('<html>landing page</html>', 200),
        ).load();

        expect(anchors, isNull);
      });
    });
  });
}
