import 'dart:async';
import 'dart:convert';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const pubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const auth = {'Authorization': 'Nostr token'};

  FunnelcakeApiClient clientAnswering(
    FutureOr<http.Response> Function(http.Request) answer, {
    Duration timeout = const Duration(seconds: 5),
  }) => FunnelcakeApiClient(
    baseUrl: 'https://api.example.com',
    httpClient: MockClient((request) async => answer(request)),
    timeout: timeout,
  );

  group('FunnelcakeApiClient private videos', () {
    group('privateVideosUri', () {
      test('has no query without a page', () {
        final client = clientAnswering((_) => http.Response('', 500));
        expect(
          client.privateVideosUri(pubkey: pubkey).toString(),
          equals('https://api.example.com/api/users/$pubkey/private-videos'),
        );
      });

      test('carries the page size and the cursor', () {
        final client = clientAnswering((_) => http.Response('', 500));
        expect(
          client
              .privateVideosUri(pubkey: pubkey, limit: 20, cursor: '7')
              .queryParameters,
          equals({'limit': '20', 'cursor': '7'}),
        );
      });
    });

    group('private posts', () {
      test('sends the signed event as it was signed', () async {
        late http.Request sent;
        final client = clientAnswering((request) {
          sent = request;
          return http.Response('{"d_tag":"clip","event_id":"one"}', 200);
        });
        final uri = client.privatePostsUri(pubkey: pubkey);

        await client.keepPrivatePost(
          requestUri: uri,
          body: '{"id":"one"}',
          authHeaders: auth,
        );

        expect(sent.method, equals('PUT'));
        expect(
          sent.url.toString(),
          equals('https://api.example.com/api/users/$pubkey/private-posts'),
        );
        expect(sent.body, equals('{"id":"one"}'));
        expect(sent.headers['Authorization'], equals('Nostr token'));
        expect(sent.headers['Content-Type'], startsWith('application/json'));
      });

      test('forgets the post named in the path', () async {
        late http.Request sent;
        final client = clientAnswering((request) {
          sent = request;
          return http.Response('{"d_tag":"a/b"}', 200);
        });

        await client.forgetPrivatePost(
          requestUri: client.privatePostsUri(pubkey: pubkey, dTag: 'a/b'),
          authHeaders: auth,
        );

        expect(sent.method, equals('DELETE'));
        expect(sent.url.toString(), endsWith('/private-posts/a%2Fb'));
      });
    });

    group('getPrivateVideos', () {
      test('sends the signed request and parses the page', () async {
        late http.Request sent;
        final client = clientAnswering((request) {
          sent = request;
          return http.Response(
            jsonEncode({
              'videos': [
                {
                  'event': {'id': 'one'},
                  'hidden_at': 1798500000,
                  'stats': {
                    'reactions': 12,
                    'comments': 3,
                    'reposts': 1,
                    'views': 480,
                  },
                },
                {
                  'event': {'id': 'two'},
                  'posted': false,
                },
              ],
              'next_cursor': '42',
            }),
            200,
          );
        });
        final uri = client.privateVideosUri(pubkey: pubkey, limit: 2);

        final page = await client.getPrivateVideos(
          requestUri: uri,
          authHeaders: auth,
        );

        expect(sent.method, equals('GET'));
        expect(sent.url, equals(uri));
        expect(sent.headers['Authorization'], equals('Nostr token'));
        expect(
          page.videos.map((entry) => entry.isPosted),
          equals([true, false]),
        );
        expect(page.nextCursor, equals('42'));
        expect(page.videos.map((v) => v.event['id']), equals(['one', 'two']));
        expect(page.videos.first.hiddenAt, equals(1798500000));
        expect(page.videos.first.stats.reactions, equals(12));
        expect(page.videos.first.stats.comments, equals(3));
        expect(page.videos.first.stats.reposts, equals(1));
        expect(page.videos.first.stats.views, equals(480));
        expect(page.videos.last.stats.views, equals(0));
      });

      for (final body in ['{}', '{"videos":[{}]}', 'not json']) {
        test('refuses the malformed answer $body', () async {
          final client = clientAnswering((_) => http.Response(body, 200));
          await expectLater(
            client.getPrivateVideos(
              requestUri: client.privateVideosUri(pubkey: pubkey),
              authHeaders: auth,
            ),
            throwsA(isA<FunnelcakeException>()),
          );
        });
      }
    });

    group('setPrivateVideo', () {
      test('puts the signed body and returns when it takes effect', () async {
        late http.Request sent;
        final client = clientAnswering((request) {
          sent = request;
          return http.Response(
            '{"d_tag":"clip","private":true,"effective_within_seconds":10}',
            200,
          );
        });
        final body = FunnelcakeApiClient.buildPrivateVideoBody(
          dTag: 'clip',
          isPrivate: true,
        );

        final effectiveWithin = await client.setPrivateVideo(
          requestUri: client.privateVideosUri(pubkey: pubkey),
          body: body,
          authHeaders: auth,
        );

        expect(sent.method, equals('PUT'));
        expect(sent.body, equals('{"d_tag":"clip","private":true}'));
        expect(sent.headers['Authorization'], equals('Nostr token'));
        expect(effectiveWithin, equals(const Duration(seconds: 10)));
      });

      test('reports the status of a refusal', () async {
        final client = clientAnswering((_) => http.Response('{}', 409));
        await expectLater(
          client.setPrivateVideo(
            requestUri: client.privateVideosUri(pubkey: pubkey),
            body: '{}',
            authHeaders: auth,
          ),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              409,
            ),
          ),
        );
      });

      test('reports a request that takes too long', () async {
        final client = clientAnswering(
          (_) => Completer<http.Response>().future,
          timeout: const Duration(milliseconds: 5),
        );
        await expectLater(
          client.setPrivateVideo(
            requestUri: client.privateVideosUri(pubkey: pubkey),
            body: '{}',
            authHeaders: auth,
          ),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('needs a configured API', () async {
        final client = FunnelcakeApiClient(baseUrl: '');
        await expectLater(
          client.setPrivateVideo(
            requestUri: Uri.parse('https://api.example.com'),
            body: '{}',
            authHeaders: auth,
          ),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
      });
    });
  });
}
