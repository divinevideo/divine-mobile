// ABOUTME: Tests that a client can be used and closed from different error zones.
// ABOUTME: Covers the app's client factory and the wrapper it relies on.

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openvine/observability/network/zone_bound_http_client.dart';
import 'package:openvine/providers/service_providers.dart';

/// Makes every connection attempt hang until it is cancelled, like one stuck
/// on a stalled network.
class _StalledConnectOverrides extends HttpOverrides {
  final connectStarted = Completer<void>();

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, proxyHost, proxyPort) async {
          final attempt = Completer<Socket>();
          if (!connectStarted.isCompleted) connectStarted.complete();
          return ConnectionTask.fromSocket(attempt.future, () {
            if (attempt.isCompleted) return;
            attempt.completeError(
              const SocketException('Connection attempt cancelled'),
            );
          });
        };
}

void main() {
  final url = Uri.parse('https://api-relay-prod.divine.video/v1/status');

  group('instrumentedHttpClientFactoryProvider', () {
    test('closing a client while a request from another error zone is '
        'connecting fails that request and nothing else', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final overrides = _StalledConnectOverrides();
      final client = HttpOverrides.runWithHttpOverrides(
        () => container.read(instrumentedHttpClientFactoryProvider)(),
        overrides,
      );
      final leaked = <Object>[];

      // go_router runs a redirect like this, and a provider rebuilt by a
      // read there starts its request inside that zone.
      late Future<Object?> outcome;
      runZonedGuarded(() {
        outcome = client
            .get(url)
            .then<Object?>(
              (response) => response,
              onError: (Object error) => error,
            );
      }, (error, _) => leaked.add(error));
      await overrides.connectStarted.future;
      // HttpClient registers the attempt for cancellation only once the
      // factory's future has resolved.
      await pumpEventQueue();

      client.close();

      expect(await outcome, isA<http.ClientException>());
      await pumpEventQueue();
      expect(leaked, isEmpty);
    });

    test('closing a client created and used in another error zone fails its '
        'connecting request and nothing else', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final overrides = _StalledConnectOverrides();
      final leaked = <Object>[];

      // The provider that owns the client can also be built by the redirect.
      late http.Client client;
      late Future<Object?> outcome;
      runZonedGuarded(() {
        client = HttpOverrides.runWithHttpOverrides(
          () => container.read(instrumentedHttpClientFactoryProvider)(),
          overrides,
        );
        outcome = client
            .get(url)
            .then<Object?>(
              (response) => response,
              onError: (Object error) => error,
            );
      }, (error, _) => leaked.add(error));
      await overrides.connectStarted.future;
      await pumpEventQueue();

      client.close();

      expect(await outcome, isA<http.ClientException>());
      await pumpEventQueue();
      expect(leaked, isEmpty);
    });
  });

  group(ZoneBoundHttpClient, () {
    test('returns the response to a request made from another error '
        'zone', () async {
      final client = ZoneBoundHttpClient(
        MockClient((request) async => http.Response(request.url.path, 200)),
      );
      final leaked = <Object>[];

      late Future<http.Response> response;
      runZonedGuarded(() {
        response = client.get(url);
      }, (error, _) => leaked.add(error));

      expect((await response).body, url.path);
      expect(leaked, isEmpty);
    });

    test('runs a request from another error zone in the zone it was created '
        'in', () async {
      final home = Zone.current;
      Zone? sentIn;
      final client = ZoneBoundHttpClient(
        MockClient((request) async {
          sentIn = Zone.current;
          return http.Response('', 200);
        }),
      );

      late Future<http.Response> response;
      runZonedGuarded(() {
        response = client.get(url);
      }, (_, _) {});
      await response;

      expect(sentIn, same(home));
    });
  });
}
