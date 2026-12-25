// ABOUTME: Covers the authenticated read of a current profile event ID.
// ABOUTME: Rejects unavailable and malformed version confirmations.

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('getCurrentProfileVersion', () {
    const origin = 'https://api.example.com';
    const authorization = 'Nostr test-auth';
    final pubkey = 'a' * 64;
    final eventId = 'b' * 64;

    test('authenticates the exact request and returns the event ID', () async {
      final client = FunnelcakeApiClient(
        baseUrl: origin,
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url,
            Uri.parse('$origin/api/users/$pubkey/profile-version'),
          );
          expect(request.headers['authorization'], authorization);
          return http.Response('{"event_id":"$eventId"}', 200);
        }),
      );
      addTearDown(client.dispose);

      expect(
        client.currentProfileVersionUri(pubkey: pubkey),
        Uri.parse('$origin/api/users/$pubkey/profile-version'),
      );
      expect(
        await client.getCurrentProfileVersion(
          pubkey: pubkey,
          authorization: authorization,
        ),
        eventId,
      );
    });

    test('reports a missing profile without accepting it', () async {
      final client = FunnelcakeApiClient(
        baseUrl: origin,
        httpClient: MockClient((_) async => http.Response('', 404)),
      );
      addTearDown(client.dispose);

      expect(
        await client.getCurrentProfileVersion(
          pubkey: pubkey,
          authorization: authorization,
        ),
        isNull,
      );
    });

    test('reports a replica disagreement as a failed check', () async {
      final client = FunnelcakeApiClient(
        baseUrl: origin,
        httpClient: MockClient((_) async => http.Response('', 503)),
      );
      addTearDown(client.dispose);

      await expectLater(
        client.getCurrentProfileVersion(
          pubkey: pubkey,
          authorization: authorization,
        ),
        throwsA(
          isA<FunnelcakeApiException>().having(
            (error) => error.statusCode,
            'status',
            503,
          ),
        ),
      );
    });

    test('rejects a malformed event ID in a successful response', () async {
      final client = FunnelcakeApiClient(
        baseUrl: origin,
        httpClient: MockClient(
          (_) async => http.Response('{"event_id":"invalid"}', 200),
        ),
      );
      addTearDown(client.dispose);

      await expectLater(
        client.getCurrentProfileVersion(
          pubkey: pubkey,
          authorization: authorization,
        ),
        throwsA(isA<FunnelcakeException>()),
      );
    });
  });
}
