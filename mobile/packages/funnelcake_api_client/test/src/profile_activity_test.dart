import 'dart:convert';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group('getProfileActivity', () {
    final author = 'a' * 64;
    final raw = <String, dynamic>{
      'id': 'b' * 64,
      'pubkey': author,
      'content': '+',
      'kind': 7,
      'created_at': 100,
      'tags': [
        ['e', 'c' * 64],
      ],
      'sig': 'd' * 128,
    };
    FunnelcakeApiClient client(MockClientHandler handler) =>
        FunnelcakeApiClient(
          baseUrl: 'https://example.test',
          httpClient: MockClient(handler),
        );

    test('reads one raw reaction page with a bounded limit', () async {
      final api = client((request) async {
        expect(request.url.path, '/api/users/$author/activity/7');
        expect(request.url.queryParameters, {'limit': '500'});
        return http.Response(
          jsonEncode({
            'events': [raw],
            'next_cursor': null,
          }),
          200,
        );
      });
      final page = await api.getProfileActivity(
        author,
        ProfileActivity.reactions,
        limit: 500,
      );
      expect(page.events.single.toJson(), raw);
      expect(page.nextCursor, isNull);
    });

    test('continues a mixed comment page with an opaque cursor', () async {
      final api = client((request) async {
        expect(request.url.path, '/api/users/$author/activity/comments');
        expect(request.url.queryParameters, {
          'limit': '50',
          'cursor': 'opaque+token',
        });
        return http.Response(
          jsonEncode({
            'events': [
              {...raw, 'kind': 1111},
              {...raw, 'id': 'f' * 64, 'kind': 34236},
            ],
            'next_cursor': 'next',
          }),
          200,
        );
      });
      final page = await api.getProfileActivity(
        author,
        ProfileActivity.comments,
        limit: 50,
        cursor: 'opaque+token',
      );
      expect(page.events.map((e) => e.kind), [1111, 34236]);
      expect(page.nextCursor, 'next');
    });

    for (final status in [200, 401, 403, 404, 503]) {
      test(
        'distinguishes unavailable and hidden pages ($status)',
        () async {
          final api = client((request) async {
            expect(request.url.path, '/api/users/$author/activity/16');
            expect(request.url.queryParameters, {
              'limit': '50',
              'until': '100',
            });
            return http.Response('{"events":[],"next_cursor":null}', status);
          });
          final request = api.getProfileActivity(
            author,
            ProfileActivity.reposts,
            limit: 50,
            until: 100,
          );
          if (status == 404 || status == 503) {
            await expectLater(request, throwsA(isA<FunnelcakeApiException>()));
          } else {
            final page = await request;
            expect(page.events, isEmpty);
            expect(page.visibilityDenied, status == 401 || status == 403);
          }
        },
      );
    }

    test(
      'rejects partial, malformed, out of scope and stalled pages',
      () async {
        for (final body in [
          'bad json',
          '{}',
          '{"events":[{}]}',
          for (final invalid in [
            {...raw, 'pubkey': 'f' * 64},
            {...raw, 'kind': 16},
            {...raw, 'created_at': 101},
            {...raw, 'sig': null},
            {...raw, 'created_at': -1},
            {...raw, 'id': 'z' * 64},
            {...raw, 'sig': 'z' * 128},
          ])
            jsonEncode({
              'events': [raw, invalid],
              'next_cursor': null,
            }),
        ]) {
          final api = client((_) async => http.Response(body, 200));
          await expectLater(
            api.getProfileActivity(
              author,
              ProfileActivity.reactions,
              limit: 5,
              until: 100,
            ),
            throwsA(isA<FunnelcakeException>()),
          );
        }
        final overflow = client(
          (_) async => http.Response(
            jsonEncode({
              'events': [
                {...raw, 'created_at': 10000000000000},
              ],
            }),
            200,
          ),
        );
        await expectLater(
          overflow.getProfileActivity(
            author,
            ProfileActivity.reactions,
            limit: 5,
          ),
          throwsA(isA<FunnelcakeException>()),
        );
        final stalled = client(
          (_) async =>
              http.Response('{"events":[],"next_cursor":"again"}', 200),
        );
        await expectLater(
          stalled.getProfileActivity(
            author,
            ProfileActivity.comments,
            limit: 5,
            cursor: 'again',
          ),
          throwsA(isA<FunnelcakeException>()),
        );
        final api = client((_) async => throw http.ClientException('offline'));
        await expectLater(
          api.getProfileActivity(author, ProfileActivity.comments, limit: 5),
          throwsA(isA<FunnelcakeException>()),
        );
      },
    );
  });
}
