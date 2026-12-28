// ABOUTME: Tests for FunnelcakeApiClient HTTP client.
// ABOUTME: Tests API calls, error handling, and edge cases.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/aid.dart';
import 'package:test/test.dart';

class MockHttpClient extends Mock implements http.Client {}

class FakeUri extends Fake implements Uri {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeUri());
  });

  group('FunnelcakeApiClient', () {
    late MockHttpClient mockHttpClient;
    late FunnelcakeApiClient client;

    const testBaseUrl = 'https://api.example.com';
    const testPubkey =
        '1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef';

    setUp(() {
      mockHttpClient = MockHttpClient();
      client = FunnelcakeApiClient(
        baseUrl: testBaseUrl,
        httpClient: mockHttpClient,
      );
    });

    tearDown(() {
      client.dispose();
    });

    group('constructor', () {
      test('can be instantiated with required parameters', () {
        final apiClient = FunnelcakeApiClient(baseUrl: testBaseUrl);
        expect(apiClient, isNotNull);
        apiClient.dispose();
      });

      test('removes trailing slash from baseUrl', () {
        final apiClient = FunnelcakeApiClient(
          baseUrl: '$testBaseUrl/',
          httpClient: mockHttpClient,
        );
        expect(apiClient.baseUrl, equals(testBaseUrl));
        apiClient.dispose();
      });

      test('preserves baseUrl without trailing slash', () {
        expect(client.baseUrl, equals(testBaseUrl));
      });
    });

    group('isAvailable', () {
      test('returns true when baseUrl is configured', () {
        expect(client.isAvailable, isTrue);
      });

      test('returns false when baseUrl is empty', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );
        expect(emptyClient.isAvailable, isFalse);
        emptyClient.dispose();
      });
    });

    group('getTrendingVideos', () {
      const validResponseBody =
          '''
[
  {
    "id": "abc123def456",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "trending-1",
    "title": "Trending Video",
    "content": "A trending video",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 500,
    "comments": 50,
    "reposts": 25,
    "engagement_score": 575,
    "trending_score": 9.5
  }
]
''';

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final videos = await client.getTrendingVideos();

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('abc123def456'));
        expect(videos.first.title, equals('Trending Video'));
        expect(videos.first.reactions, equals(500));
      });

      test('constructs correct URL with sort=trending', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getTrendingVideos();

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos'));
        expect(uri.queryParameters['sort'], equals('trending'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters['nsfw'], equals('show'));
        expect(
          uri.queryParameters['moderation_profile'],
          equals(FunnelcakeApiClient.defaultModerationProfile),
        );
      });

      test('includes before parameter when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getTrendingVideos(before: 1700000000);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['before'], equals('1700000000'));
      });

      test('constructs correct URL with custom limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getTrendingVideos(limit: 25);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['limit'], equals('25'));
      });

      test('filters out videos with empty id', () async {
        const responseWithEmptyId =
            '''
[
  {
    "id": "",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test",
    "title": "Invalid",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyId, 200));

        final videos = await client.getTrendingVideos();

        expect(videos, isEmpty);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          emptyClient.getTrendingVideos,
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getTrendingVideos(),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(500),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getTrendingVideos(),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getTrendingVideos(),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch trending videos'),
            ),
          ),
        );
      });
    });

    group('getRecentVideos', () {
      const validResponseBody =
          '''
[
  {
    "id": "recent123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "recent-1",
    "title": "Recent Video",
    "content": "A recent video",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 10,
    "comments": 2,
    "reposts": 1,
    "engagement_score": 13
  }
]
''';

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final videos = await client.getRecentVideos();

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('recent123'));
        expect(videos.first.title, equals('Recent Video'));
      });

      test('constructs New-feed URL with sort=published', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getRecentVideos();

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/v2/videos'));
        expect(uri.queryParameters['sort'], equals('published'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters['nsfw'], equals('show'));
        expect(
          uri.queryParameters['moderation_profile'],
          equals(FunnelcakeApiClient.defaultModerationProfile),
        );
      });

      test('includes before parameter when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getRecentVideos(before: 1700000000);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['before'], equals('1700000000'));
      });

      test('preserves the opaque publication cursor', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"data": [], "pagination": '
            '{"has_more": true, "next_cursor": "p:next-page"}}',
            200,
          ),
        );

        final page = await client.getRecentVideosPage(cursor: 'p:current-page');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;
        final uri = captured.single as Uri;
        expect(uri.queryParameters['cursor'], 'p:current-page');
        expect(page.hasMore, isTrue);
        expect(page.nextCursor, 'p:next-page');
      });

      test('asks for new creators only when newCreatorsOnly is set', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getRecentVideosPage(newCreatorsOnly: true);

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.queryParameters['creators'], equals('new'));
        expect(uri.queryParameters['sort'], equals('published'));
      });

      test('leaves the creators filter off by default', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getRecentVideosPage();

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.queryParameters.containsKey('creators'), isFalse);
      });

      test('constructs correct URL with custom limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getRecentVideos(limit: 10);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['limit'], equals('10'));
      });

      test('filters out videos with empty videoUrl', () async {
        const responseWithEmptyUrl =
            '''
[
  {
    "id": "abc123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test",
    "title": "Invalid",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyUrl, 200));

        final videos = await client.getRecentVideos();

        expect(videos, isEmpty);
      });

      // Callers page this feed by comparing the row count against the limit
      // they asked for. Dropping the malformed row without reporting it made
      // a full server page look like the end of the feed.
      test(
        'reports the server row count alongside the filtered videos',
        () async {
          const responseWithOneBadRow =
              '''
[
  {
    "id": "good123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "good",
    "title": "Valid",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/good.mp4",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  },
  {
    "id": "bad456",
    "pubkey": "$testPubkey",
    "created_at": 1699999999,
    "kind": 34236,
    "d_tag": "bad",
    "title": "Invalid",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  }
]
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(responseWithOneBadRow, 200));

          final page = await client.getRecentVideosPage(limit: 2);

          expect(page.videos, hasLength(1));
          expect(page.serverItemCount, equals(2));
          expect(
            page.rawVideoKeys,
            containsAll(<String>[
              'good123',
              '34236:$testPubkey:good',
              'bad456',
              '34236:$testPubkey:bad',
            ]),
          );
          expect(page.newestRawPublication, equals(1700000000));
        },
      );

      test(
        'preserves exclusion keys and newest publication from newer rows '
        'dropped for missing video_url',
        () async {
          const responseWithNewerDroppedRow =
              '''
{
  "data": [
    {
      "id": "HIDDEN_NO_URL",
      "pubkey": "$testPubkey",
      "created_at": 1700000500,
      "published_at": 1700000500,
      "kind": 34236,
      "d_tag": "Hidden-DTag",
      "title": "Hidden",
      "thumbnail": "",
      "video_url": "",
      "reactions": 0,
      "comments": 0,
      "reposts": 0,
      "engagement_score": 0
    },
    {
      "id": "playable123",
      "pubkey": "$testPubkey",
      "created_at": 1700000100,
      "published_at": 1700000100,
      "kind": 34236,
      "d_tag": "playable",
      "title": "Playable",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/playable.mp4",
      "reactions": 0,
      "comments": 0,
      "reposts": 0,
      "engagement_score": 0
    }
  ],
  "pagination": {
    "has_more": false
  }
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(responseWithNewerDroppedRow, 200),
          );

          final page = await client.getRecentVideosPage(limit: 2);

          expect(page.videos.map((v) => v.id), equals(['playable123']));
          expect(page.serverItemCount, equals(2));
          expect(
            page.rawVideoKeys,
            containsAll(<String>[
              'hidden_no_url',
              '34236:$testPubkey:hidden-dtag',
              'playable123',
              '34236:$testPubkey:playable',
            ]),
          );
          expect(page.rejectedRawVideos, [
            (
              id: 'hidden_no_url',
              feedDedupKey: '34236:$testPubkey:hidden-dtag',
              createdAt: 1700000500,
            ),
          ]);
          expect(page.newestRawPublication, equals(1700000500));
        },
      );

      test('leaves hasMore null for the bare-list response shape', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final page = await client.getRecentVideosPage();

        expect(page.hasMore, isNull);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          emptyClient.getRecentVideos,
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getRecentVideos(),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(500),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getRecentVideos(),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getRecentVideos(),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch recent videos'),
            ),
          ),
        );
      });
    });

    group('getLeaderboardVideos', () {
      const responseBody =
          '''
{
  "period": "week",
  "entries": [
    {
      "id": "abc123",
      "pubkey": "$testPubkey",
      "kind": 34236,
      "d_tag": "leader-1",
      "title": "Top of the Week",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "author_name": "Alice",
      "author_avatar": "https://example.com/alice.jpg",
      "views": 50000,
      "unique_viewers": 25000,
      "loops": 37500
    }
  ]
}
''';

      test('returns parsed videos from the entries field', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseBody, 200));

        final videos = await client.getLeaderboardVideos(
          period: LeaderboardPeriod.week,
        );

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('abc123'));
        expect(videos.first.title, equals('Top of the Week'));
        expect(videos.first.views, equals(50000));
        // The leaderboard's `loops` is a live count, not the Vine archive.
        expect(videos.first.loops, isNull);
      });

      test(
        'constructs URL /api/leaderboard/videos?period=week&limit=50',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response('{"period":"week","entries":[]}', 200),
          );

          await client.getLeaderboardVideos(period: LeaderboardPeriod.week);

          final captured = verify(
            () => mockHttpClient.get(
              captureAny(),
              headers: any(named: 'headers'),
            ),
          ).captured;
          final uri = captured.first as Uri;
          expect(uri.path, equals('/api/leaderboard/videos'));
          expect(uri.queryParameters['period'], equals('week'));
          expect(uri.queryParameters['limit'], equals('50'));
          expect(uri.queryParameters.containsKey('offset'), isFalse);
        },
      );

      test('passes period=alltime when period is alltime', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"period":"alltime","entries":[]}', 200),
        );

        await client.getLeaderboardVideos(period: LeaderboardPeriod.alltime);

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;
        expect(uri.queryParameters['period'], equals('alltime'));
      });

      test('passes day (not today) on the wire', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"period":"day","entries":[]}', 200),
        );

        await client.getLeaderboardVideos(period: LeaderboardPeriod.day);

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;
        expect(uri.queryParameters['period'], equals('day'));
      });

      test('includes offset when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"period":"week","entries":[]}', 200),
        );

        await client.getLeaderboardVideos(
          period: LeaderboardPeriod.week,
          limit: 25,
          offset: 50,
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;
        expect(uri.queryParameters['limit'], equals('25'));
        expect(uri.queryParameters['offset'], equals('50'));
      });

      test('filters out entries with empty id or video_url', () async {
        const bodyWithJunk =
            '''
{
  "period": "week",
  "entries": [
    {"id": "", "pubkey": "$testPubkey", "kind": 34236, "title": "no id",
     "thumbnail": "x", "video_url": "https://x", "d_tag": "x"},
    {"id": "no-url", "pubkey": "$testPubkey", "kind": 34236,
     "title": "empty url",
     "thumbnail": "x", "video_url": "", "d_tag": "x"},
    {"id": "good", "pubkey": "$testPubkey", "kind": 34236, "title": "valid",
     "thumbnail": "x", "video_url": "https://x", "d_tag": "x"}
  ]
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(bodyWithJunk, 200));

        final videos = await client.getLeaderboardVideos(
          period: LeaderboardPeriod.week,
        );

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('good'));
      });

      test('returns empty list when entries field is missing', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"period":"week"}', 200));

        final videos = await client.getLeaderboardVideos(
          period: LeaderboardPeriod.week,
        );

        expect(videos, isEmpty);
      });

      test(
        'returns empty list when response body is not a JSON object',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[]', 200));

          final videos = await client.getLeaderboardVideos(
            period: LeaderboardPeriod.week,
          );

          expect(videos, isEmpty);
        },
      );

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () =>
              emptyClient.getLeaderboardVideos(period: LeaderboardPeriod.week),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on non-200 status', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('boom', 502));

        expect(
          () => client.getLeaderboardVideos(period: LeaderboardPeriod.week),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(502),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on TimeoutException', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('slow'));

        expect(
          () => client.getLeaderboardVideos(period: LeaderboardPeriod.week),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getVideosByAuthors', () {
      for (final failure in [503, 429, 'transport']) {
        test('retries idempotent author POST after $failure', () async {
          var attempts = 0;
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) async {
            if (attempts++ == 0) {
              if (failure == 'transport') throw const SocketException('reset');
              return http.Response('', failure as int);
            }
            return http.Response(
              '{"data":[],"pagination":{"has_more":false}}',
              200,
            );
          });
          final page = await client.getVideosByAuthors(authors: [testPubkey]);
          expect(page.videos, isEmpty);
          expect(page.hasMore, isFalse);
          expect(attempts, 2);
        });
      }

      test(
        'posts 200 full authors at a fixed URL and preserves legacy pagination',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => throw StateError('Author chunks must use JSON POST'),
          );
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer(
            (_) async => http.Response('''
{
  "data": [{
    "id": "feed123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "feed-1",
    "title": "Feed Video",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0,
    "moderation_labels": ["violence"]
  }],
  "pagination": {"has_more": true, "next_cursor": "t:1700000000"}
}
''', 200),
          );

          final authors = List.generate(
            200,
            (index) => (index + 1).toRadixString(16).padLeft(64, '0'),
          );
          final page = await client.getVideosByAuthors(
            authors: authors,
            limit: 25,
            offset: 50,
            before: 1700000100,
          );

          final captured = verify(
            () => mockHttpClient.post(
              captureAny(),
              headers: captureAny(named: 'headers'),
              body: captureAny(named: 'body'),
            ),
          ).captured;
          final uri = captured[0] as Uri;
          final headers = captured[1] as Map<String, String>;
          final body = jsonDecode(captured[2] as String);
          expect(uri.toString(), '$testBaseUrl/api/v2/videos/by-authors');
          expect(uri.queryParameters, isEmpty);
          expect(headers['Content-Type'], 'application/json');
          expect(headers['Accept'], 'application/json');
          expect(body, {
            'authors': authors,
            'sort': 'recent',
            'limit': 25,
            'offset': 50,
            'before': 1700000100,
            'nsfw': 'show',
            'moderation_profile': FunnelcakeApiClient.defaultModerationProfile,
          });
          verifyNever(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          );
          expect(page.videos.single.moderationLabels, ['violence']);
          expect(page.hasMore, isTrue);
          expect(page.nextCursor, 't:1700000000');
        },
      );

      test(
        'keeps opaque cursor and requested sort exact in the JSON body',
        () async {
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) async => http.Response('[]', 200));
          const cursor = 't:1700000000|event/+?cursor==%opaque';
          final page = await client.getVideosByAuthors(
            authors: [testPubkey],
            sort: 'popular',
            limit: 100,
            offset: 200,
            before: 1700000100,
            cursor: cursor,
          );
          final captured = verify(
            () => mockHttpClient.post(
              captureAny(),
              headers: any(named: 'headers'),
              body: captureAny(named: 'body'),
            ),
          ).captured;
          expect(
            captured[0].toString(),
            '$testBaseUrl/api/v2/videos/by-authors',
          );
          expect(jsonDecode(captured[1] as String), {
            'authors': [testPubkey],
            'sort': 'popular',
            'limit': 100,
            'offset': 200,
            'before': 1700000100,
            'cursor': cursor,
            'nsfw': 'show',
            'moderation_profile': FunnelcakeApiClient.defaultModerationProfile,
          });
          expect(page.videos, isEmpty);
          expect(page.serverItemCount, 0);
        },
      );

      test('preserves defaults and omits absent pagination fields', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response('[]', 200));
        await client.getVideosByAuthors(authors: [testPubkey]);
        final body =
            verify(
                  () => mockHttpClient.post(
                    any(),
                    headers: any(named: 'headers'),
                    body: captureAny(named: 'body'),
                  ),
                ).captured.single
                as String;
        expect(jsonDecode(body), {
          'authors': [testPubkey],
          'sort': 'recent',
          'limit': 50,
          'offset': 0,
          'nsfw': 'show',
          'moderation_profile': FunnelcakeApiClient.defaultModerationProfile,
        });
      });

      for (final authorCount in [0, 201]) {
        test('rejects $authorCount authors before making a request', () async {
          await expectLater(
            client.getVideosByAuthors(
              authors: List.filled(authorCount, testPubkey),
            ),
            throwsA(isA<FunnelcakeException>()),
          );
          verifyZeroInteractions(mockHttpClient);
        });
      }

      for (final statusCode in [404, 503]) {
        test('surfaces POST $statusCode without GET fallback', () async {
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) async => http.Response('unavailable', statusCode));
          await expectLater(
            client.getVideosByAuthors(authors: [testPubkey]),
            throwsA(
              isA<FunnelcakeApiException>().having(
                (error) => error.statusCode,
                'statusCode',
                statusCode,
              ),
            ),
          );
          verify(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).called(statusCode == 503 ? FunnelcakeApiClient.maxGetAttempts : 1);
          verifyNever(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          );
        });
      }

      test('preserves typed POST timeout failures', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => throw TimeoutException('controlled timeout'));
        await expectLater(
          client.getVideosByAuthors(authors: [testPubkey]),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getBadgeHolderPreview', () {
      test(
        'reads the first indexed award page and encodes the d tag',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              '{"holders":["$testPubkey"],"next_cursor":"more"}',
              200,
            ),
          );

          final holders = await client.getBadgeHolderPreview(
            creatorPubkey: testPubkey,
            dTag: 'art/day',
          );

          final uri =
              verify(
                    () => mockHttpClient.get(
                      captureAny(),
                      headers: any(named: 'headers'),
                    ),
                  ).captured.single
                  as Uri;
          expect(uri.pathSegments, [
            'api',
            'badges',
            testPubkey,
            'art/day',
            'holders',
          ]);
          expect(uri.queryParameters['limit'], '10');
          expect(holders, [testPubkey]);
        },
      );

      test('reports a non-string holder as a malformed response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"holders":["$testPubkey",{"pubkey":"$testPubkey"}]}',
            200,
          ),
        );

        await expectLater(
          client.getBadgeHolderPreview(
            creatorPubkey: testPubkey,
            dTag: 'art/day',
          ),
          throwsA(isA<FunnelcakeException>()),
        );
      });
    });

    group('getHomeFeed', () {
      const validFeedResponse =
          '''
{
  "videos": [
    {
      "id": "feed123",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "feed-1",
      "title": "Feed Video",
      "content": "A feed video",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 42,
      "comments": 5,
      "reposts": 3,
      "engagement_score": 50
    }
  ],
  "next_cursor": "1699999000",
  "has_more": true
}
''';

      test('returns feed response on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validFeedResponse, 200));

        final result = await client.getHomeFeed(pubkey: testPubkey);

        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('feed123'));
        expect(result.nextCursor, equals(1699999000));
        expect(result.hasMore, isTrue);
      });

      test('constructs correct URL with default params', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"videos": [], "has_more": false}', 200),
        );

        await client.getHomeFeed(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/feed'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters['sort'], equals('recent'));
        expect(uri.queryParameters.containsKey('nsfw'), isFalse);
        expect(uri.queryParameters.containsKey('moderation_profile'), isFalse);
        expect(uri.queryParameters.containsKey('content_safety'), isFalse);
        expect(uri.queryParameters.containsKey('exclude_label'), isFalse);
        expect(uri.queryParameters.containsKey('before'), isFalse);
      });

      test('includes before and sort params when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"videos": [], "has_more": false}', 200),
        );

        await client.getHomeFeed(
          pubkey: testPubkey,
          sort: 'trending',
          before: 1700000000,
        );

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['sort'], equals('trending'));
        expect(uri.queryParameters['before'], equals('1700000000'));
      });

      test('parses next_cursor as string', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"videos": [], "next_cursor": "1699999000", "has_more": true}',
            200,
          ),
        );

        final result = await client.getHomeFeed(pubkey: testPubkey);

        expect(result.nextCursor, equals(1699999000));
        expect(result.hasMore, isTrue);
      });

      test('parses next_cursor as int', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"videos": [], "next_cursor": 1699999000, "has_more": true}',
            200,
          ),
        );

        final result = await client.getHomeFeed(pubkey: testPubkey);

        expect(result.nextCursor, equals(1699999000));
      });

      test('handles null next_cursor', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"videos": [], "has_more": false}', 200),
        );

        final result = await client.getHomeFeed(pubkey: testPubkey);

        expect(result.nextCursor, isNull);
        expect(result.hasMore, isFalse);
      });

      test('filters out videos with empty id or videoUrl', () async {
        const responseWithInvalid =
            '''
{
  "videos": [
    {
      "id": "",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "test",
      "title": "Invalid",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 0,
      "comments": 0,
      "reposts": 0,
      "engagement_score": 0
    }
  ],
  "has_more": false
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithInvalid, 200));

        final result = await client.getHomeFeed(pubkey: testPubkey);

        expect(result.videos, isEmpty);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getHomeFeed(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getHomeFeed(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getHomeFeed(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test(
        'throws FunnelcakeApiException on other error status codes',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response('Internal Server Error', 500),
          );

          expect(
            () => client.getHomeFeed(pubkey: testPubkey),
            throwsA(
              isA<FunnelcakeApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                equals(500),
              ),
            ),
          );
        },
      );

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getHomeFeed(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getHomeFeed(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch home feed'),
            ),
          ),
        );
      });

      // Envelope shape tolerance (divine-funnelcake#238 / issue #3521)
      test('returns feed from legacy {videos} shape', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validFeedResponse, 200));

        final result = await client.getHomeFeed(pubkey: testPubkey);
        expect(result.videos, hasLength(1));
        expect(result.hasMore, isTrue);
        expect(result.nextCursor, equals(1699999000));
      });

      test('returns feed from {data, pagination} envelope shape', () async {
        const envelope =
            '''
{
  "data": [
    {
      "id": "feed-env-1",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "env-feed",
      "title": "Envelope Feed Video",
      "content": "",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/feed.mp4",
      "reactions": 5,
      "comments": 1,
      "reposts": 0,
      "engagement_score": 6
    }
  ],
  "pagination": {"has_more": true, "next_cursor": "1699998000"}
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(envelope, 200));

        final result = await client.getHomeFeed(pubkey: testPubkey);
        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('feed-env-1'));
        expect(result.hasMore, isTrue);
        expect(result.nextCursor, equals(1699998000));
      });
    });

    group('getPinnedVideosByAuthor', () {
      const pinnedBody =
          '''
{
  "coordinates": [
    "34236:$testPubkey:second",
    "34236:$testPubkey:gone",
    "34236:$testPubkey:first"
  ],
  "videos": [
    {
      "id": "second-id",
      "pubkey": "$testPubkey",
      "created_at": 1700000100,
      "kind": 34236,
      "d_tag": "second",
      "title": "Second",
      "content": "",
      "thumbnail": "https://example.com/second.jpg",
      "video_url": "https://example.com/second.mp4",
      "reactions": 3,
      "comments": 0,
      "reposts": 0,
      "engagement_score": 3
    },
    {
      "id": "first-id",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "first",
      "title": "First",
      "content": "",
      "thumbnail": "https://example.com/first.jpg",
      "video_url": "https://example.com/first.mp4",
      "reactions": 1,
      "comments": 0,
      "reposts": 0,
      "engagement_score": 1
    }
  ]
}
''';

      test('returns the pinned coordinates and videos in pin order', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(pinnedBody, 200));

        final result = await client.getPinnedVideosByAuthor(pubkey: testPubkey);

        expect(result.coordinates, [
          '34236:$testPubkey:second',
          '34236:$testPubkey:gone',
          '34236:$testPubkey:first',
        ]);
        expect(result.videos.map((video) => video.id), [
          'second-id',
          'first-id',
        ]);
        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, '/api/users/$testPubkey/pinned-videos');
      });

      test('returns empty lists when the creator pins nothing', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"coordinates": [], "videos": []}', 200),
        );

        final result = await client.getPinnedVideosByAuthor(pubkey: testPubkey);

        expect(result.coordinates, isEmpty);
        expect(result.videos, isEmpty);
      });

      test('throws FunnelcakeNotFoundException when the route is missing', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getPinnedVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException on a server error', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Unavailable', 503));

        expect(
          () => client.getPinnedVideosByAuthor(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              503,
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException when the request times out', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(TimeoutException('slow'));

        expect(
          () => client.getPinnedVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('wraps a malformed body in FunnelcakeException', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        expect(
          () => client.getPinnedVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test('throws for an empty pubkey or an unconfigured client', () {
        final unconfigured = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );
        addTearDown(unconfigured.dispose);

        expect(
          () => client.getPinnedVideosByAuthor(pubkey: ''),
          throwsA(isA<FunnelcakeException>()),
        );
        expect(
          () => unconfigured.getPinnedVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
      });
    });

    group('getVideosByAuthor', () {
      const validResponseBody =
          '''
[
  {
    "id": "abc123def456",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test-video-1",
    "title": "Test Video",
    "content": "A test video description",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 100,
    "comments": 10,
    "reposts": 5,
    "engagement_score": 115
  }
]
''';

      test('parses v2 envelope pagination metadata', () async {
        const envelope =
            '''
{
  "data": [
    {
      "id": "abc123def456",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "test-video-1",
      "title": "Test Video",
      "content": "A test video description",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 100,
      "comments": 10,
      "reposts": 5,
      "engagement_score": 115
    }
  ],
  "pagination": {"has_more": true, "next_offset": 50}
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(envelope, 200));

        final result = await client.getVideosByAuthor(pubkey: testPubkey);

        expect(result.videos, hasLength(1));
        expect(result.nextOffset, 50);
        expect(result.hasMore, isTrue);
      });

      test(
        'returns null pagination metadata for legacy array responses',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(validResponseBody, 200));

          final result = await client.getVideosByAuthor(pubkey: testPubkey);

          expect(result.nextOffset, isNull);
          expect(result.hasMore, isNull);
        },
      );

      test(
        'counts the rows of a page, with those dropped for no media URL',
        () async {
          final row =
              (jsonDecode(validResponseBody) as List).first
                  as Map<String, dynamic>;
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              jsonEncode([
                row,
                {...row, 'id': 'no-media', 'video_url': ''},
              ]),
              200,
            ),
          );

          final result = await client.getVideosByAuthor(pubkey: testPubkey);

          expect(result.videos, hasLength(1));
          expect(result.rowCount, equals(2));
        },
      );

      test(
        'names the oldest signed time of a page, also on a row dropped for '
        'no media URL',
        () async {
          final row =
              (jsonDecode(validResponseBody) as List).first
                  as Map<String, dynamic>;
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              jsonEncode([
                {...row, 'created_at': 1700000300},
                {...row, 'created_at': 1700000100, 'video_url': ''},
                {...row, 'created_at': 1700000200},
              ]),
              200,
            ),
          );

          final result = await client.getVideosByAuthor(pubkey: testPubkey);

          expect(result.oldestCreatedAt, equals(1700000100));
        },
      );

      test('names no oldest signed time when no row carries one', () async {
        final row =
            (jsonDecode(validResponseBody) as List).first
                as Map<String, dynamic>;
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            jsonEncode([
              {...row}..remove('created_at'),
            ]),
            200,
          ),
        );

        final result = await client.getVideosByAuthor(pubkey: testPubkey);

        expect(result.videos, hasLength(1));
        expect(result.oldestCreatedAt, isNull);
      });

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            validResponseBody,
            200,
            headers: {'x-total-count': '42'},
          ),
        );

        final result = await client.getVideosByAuthor(pubkey: testPubkey);

        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('abc123def456'));
        expect(result.videos.first.pubkey, equals(testPubkey));
        expect(result.videos.first.title, equals('Test Video'));
        expect(result.videos.first.reactions, equals(100));
        expect(result.totalCount, equals(42));
      });

      test(
        'getWatchingVideosPage parses v2 envelope pagination metadata',
        () async {
          const envelope =
              '''
{
  "data": [
    {
      "id": "watching-env-1",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "watching-env-1",
      "title": "Watching Video",
      "content": "",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 5,
      "comments": 1,
      "reposts": 0,
      "engagement_score": 6
    }
  ],
  "pagination": {"has_more": true, "next_cursor": "1699998000"}
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelope, 200));

          final result = await client.getWatchingVideosPage();

          expect(result.videos, hasLength(1));
          expect(result.videos.first.id, 'watching-env-1');
          expect(result.nextCursor, 1699998000);
          expect(result.hasMore, isTrue);
        },
      );

      test(
        'parses total_views but not total_loops from author videos response',
        () async {
          const responseWithLoopMetrics =
              '''
[
  {
    "id": "abc123def456",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test-video-1",
    "title": "Test Video",
    "content": "A test video description",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "total_loops": 42.0,
    "total_views": 100.0,
    "reactions": 100,
    "comments": 10,
    "reposts": 5,
    "engagement_score": 115
  }
]
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              responseWithLoopMetrics,
              200,
              headers: {'x-total-count': '42'},
            ),
          );

          final result = await client.getVideosByAuthor(pubkey: testPubkey);
          final video = result.videos.single.toVideoEvent();

          // total_loops is a live Divine count: only the views are kept, so a
          // native video's total is not loops plus views (#9554).
          expect(video.originalLoops, isNull);
          expect(video.rawTags['views'], equals('100'));
          expect(video.totalLoops, equals(100));
        },
      );

      test('constructs correct URL with default limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByAuthor(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/videos'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters['nsfw'], equals('show'));
        expect(
          uri.queryParameters['moderation_profile'],
          equals(FunnelcakeApiClient.defaultModerationProfile),
        );
      });

      test('constructs correct URL with custom limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByAuthor(pubkey: testPubkey, limit: 100);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['limit'], equals('100'));
      });

      test('includes offset parameter when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByAuthor(pubkey: testPubkey, offset: 50);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['offset'], equals('50'));
      });

      test('sends correct headers', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByAuthor(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(any(), headers: captureAny(named: 'headers')),
        ).captured;
        final headers = captured.whereType<Map<String, String>>().first;
        expect(headers['Accept'], 'application/json');
        expect(
          headers['User-Agent'],
          matches(RegExp(r'^Divine-Mobile/\S+ \(\w[\w.]*\)$')),
        );
        expect(headers['User-Agent'], isNot('OpenVine-Mobile/1.0'));
        expect(
          headers['X-Divine-Platform'],
          matches(RegExp(r'^[a-z][a-z0-9_]*$')),
        );
      });

      test(
        'wires the appVersion constructor parameter into the header',
        () async {
          final versionedClient = FunnelcakeApiClient(
            baseUrl: 'https://api.divine.video',
            httpClient: mockHttpClient,
            appVersion: '1.0.20',
          );
          addTearDown(versionedClient.dispose);

          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[]', 200));

          await versionedClient.getVideosByAuthor(pubkey: testPubkey);

          final captured = verify(
            () => mockHttpClient.get(
              any(),
              headers: captureAny(named: 'headers'),
            ),
          ).captured;
          final headers = captured.whereType<Map<String, String>>().last;
          expect(
            headers['User-Agent'],
            matches(RegExp(r'^Divine-Mobile/1\.0\.20 \(\w[\w.]*\)$')),
          );
        },
      );

      test('filters out videos with empty id', () async {
        const responseWithEmptyId =
            '''
[
  {
    "id": "",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test",
    "title": "Invalid Video",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyId, 200));

        final result = await client.getVideosByAuthor(pubkey: testPubkey);

        expect(result.videos, isEmpty);
      });

      test('filters out videos with empty videoUrl', () async {
        const responseWithEmptyUrl =
            '''
[
  {
    "id": "abc123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test",
    "title": "Invalid Video",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyUrl, 200));

        final result = await client.getVideosByAuthor(pubkey: testPubkey);

        expect(result.videos, isEmpty);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException on an answer without a list', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"error": "busy"}', 200));

        await expectLater(
          client.getVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getVideosByAuthor(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test(
        'throws FunnelcakeApiException on other error status codes',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response('Internal Server Error', 500),
          );

          expect(
            () => client.getVideosByAuthor(pubkey: testPubkey),
            throwsA(
              isA<FunnelcakeApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                equals(500),
              ),
            ),
          );
        },
      );

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideosByAuthor(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getVideosByAuthor(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch author videos'),
            ),
          ),
        );
      });
    });

    group('searchProfiles', () {
      const validProfileResponse =
          '''
[
  {
    "pubkey": "$testPubkey",
    "name": "testuser",
    "display_name": "Test User",
    "about": "A test profile",
    "picture": "https://example.com/avatar.jpg",
    "nip05": "testuser@example.com",
    "created_at": 1700000000,
    "event_id": "event123"
  }
]
''';

      test('returns profiles on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validProfileResponse, 200));

        final profiles = await client.searchProfiles(query: 'test');

        expect(profiles, hasLength(1));
        expect(profiles.first.pubkey, equals(testPubkey));
        expect(profiles.first.name, equals('testuser'));
        expect(profiles.first.displayName, equals('Test User'));
        expect(profiles.first.nip05, equals('testuser@example.com'));
      });

      test('constructs correct URL with default limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: 'test');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/search/profiles'));
        expect(uri.queryParameters['q'], equals('test'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters.containsKey('offset'), isFalse);
      });

      test('constructs correct URL with custom limit and offset', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: 'test', limit: 25, offset: 10);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['limit'], equals('25'));
        expect(uri.queryParameters['offset'], equals('10'));
      });

      test('trims whitespace from query', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: '  test  ');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['q'], equals('test'));
      });

      test('filters out profiles with empty pubkey', () async {
        const responseWithEmptyPubkey = '''
[
  {
    "pubkey": "",
    "name": "invalid",
    "display_name": "Invalid User"
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyPubkey, 200));

        final profiles = await client.searchProfiles(query: 'test');

        expect(profiles, isEmpty);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.searchProfiles(query: 'test'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when query is empty', () {
        expect(
          () => client.searchProfiles(query: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Search query cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeException when query is only whitespace', () {
        expect(
          () => client.searchProfiles(query: '   '),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Search query cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.searchProfiles(query: 'test'),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(500),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.searchProfiles(query: 'test'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.searchProfiles(query: 'test'),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to search profiles'),
            ),
          ),
        );
      });

      test('includes sort_by query param when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: 'test', sortBy: 'followers');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['sort_by'], equals('followers'));
      });

      test('includes has_videos query param when true', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: 'test', hasVideos: true);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['has_videos'], equals('true'));
      });

      test('omits has_videos when false (default)', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: 'test');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('has_videos'), isFalse);
      });

      test('omits sort_by when not provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(query: 'test');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('sort_by'), isFalse);
      });

      test('constructs URL with all params', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchProfiles(
          query: 'test',
          limit: 25,
          offset: 50,
          sortBy: 'followers',
          hasVideos: true,
        );

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['q'], equals('test'));
        expect(uri.queryParameters['limit'], equals('25'));
        expect(uri.queryParameters['offset'], equals('50'));
        expect(uri.queryParameters['sort_by'], equals('followers'));
        expect(uri.queryParameters['has_videos'], equals('true'));
      });

      test('handles pubkey as byte array', () async {
        // Funnelcake sometimes returns IDs as ASCII byte arrays
        const byteArrayResponse = '''
[
  {
    "pubkey": [49, 50, 51, 52, 53, 54, 55, 56],
    "name": "testuser"
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(byteArrayResponse, 200));

        final profiles = await client.searchProfiles(query: 'test');

        expect(profiles, hasLength(1));
        expect(profiles.first.pubkey, equals('12345678'));
      });
    });

    group('getCollabVideos', () {
      const collabAuthorPubkey =
          'abcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890';
      const validCollabResponse =
          '''
[
  {
    "id": "collab123def456",
    "pubkey": "$collabAuthorPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "collab-video-1",
    "title": "Collab Video",
    "content": "A collab video",
    "tags": [["p", "$testPubkey", "", "Collaborator"]],
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 50,
    "comments": 5,
    "reposts": 2,
    "engagement_score": 57
  }
]
''';

      test(
        'returns confirmed collaborator videos on successful response',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(validCollabResponse, 200));

          final (:videos, nextOffset: _) = await client.getCollabVideos(
            pubkey: testPubkey,
          );

          expect(videos, hasLength(1));
          expect(videos.first.id, equals('collab123def456'));
          expect(videos.first.title, equals('Collab Video'));
          expect(videos.first.pubkey, equals(collabAuthorPubkey));
          expect(videos.first.collaboratorPubkeys, equals([testPubkey]));
        },
      );

      test('constructs correct URL with default limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getCollabVideos(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/collabs'));
        expect(uri.queryParameters['limit'], equals('50'));
      });

      test('asks for the rows after the offset', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getCollabVideos(pubkey: testPubkey, offset: 100);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['offset'], equals('100'));
      });

      group('nextOffset', () {
        void answerWith(Object body) => when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(jsonEncode(body), 200));

        Map<String, Object> row({String videoUrl = 'https://a.example/v'}) => {
          'id': 'collab',
          'pubkey': collabAuthorPubkey,
          'created_at': 1700000000,
          'kind': 34236,
          'video_url': videoUrl,
        };

        test('counts the rows of a full page, dropped ones too', () async {
          answerWith([row(), row(videoUrl: '')]);

          final page = await client.getCollabVideos(
            pubkey: testPubkey,
            limit: 2,
            offset: 4,
          );

          expect(page.videos, hasLength(1));
          expect(page.nextOffset, equals(6));
        });

        test('is null after a short page', () async {
          answerWith([row()]);

          final page = await client.getCollabVideos(
            pubkey: testPubkey,
            limit: 2,
          );

          expect(page.nextOffset, isNull);
        });

        test('follows the server when it says whether there is more', () async {
          answerWith({
            'data': [row(), row()],
            'pagination': {'has_more': false},
          });

          final page = await client.getCollabVideos(
            pubkey: testPubkey,
            limit: 2,
          );

          expect(page.videos, hasLength(2));
          expect(page.nextOffset, isNull);
        });
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getCollabVideos(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getCollabVideos(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getCollabVideos(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test(
        'throws FunnelcakeApiException on other error status codes',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response('Internal Server Error', 500),
          );

          expect(
            () => client.getCollabVideos(pubkey: testPubkey),
            throwsA(
              isA<FunnelcakeApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                equals(500),
              ),
            ),
          );
        },
      );

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getCollabVideos(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('filters out videos with empty id', () async {
        const responseWithEmptyId =
            '''
[
  {
    "id": "",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "test",
    "title": "Invalid",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 0,
    "comments": 0,
    "reposts": 0,
    "engagement_score": 0
  }
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyId, 200));

        final (:videos, nextOffset: _) = await client.getCollabVideos(
          pubkey: testPubkey,
        );

        expect(videos, isEmpty);
      });
    });

    group('searchHashtags', () {
      const validHashtagResponse = '''
[
  {"hashtag": "bitcoin", "video_count": 156},
  {"hashtag": "nostr", "video_count": 89}
]
''';

      test('returns hashtags on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validHashtagResponse, 200));

        final hashtags = await client.searchHashtags(query: 'bit');

        expect(hashtags, hasLength(2));
        expect(hashtags.first, equals('bitcoin'));
        expect(hashtags.last, equals('nostr'));
      });

      test('parses response using tag field as fallback', () async {
        const tagFieldResponse = '''
[
  {"tag": "bitcoin", "score": 95.2}
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(tagFieldResponse, 200));

        final hashtags = await client.searchHashtags(query: 'bit');

        expect(hashtags, equals(['bitcoin']));
      });

      test('handles plain string response format', () async {
        const stringResponse = '["bitcoin", "nostr"]';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(stringResponse, 200));

        final hashtags = await client.searchHashtags(query: 'bit');

        expect(hashtags, equals(['bitcoin', 'nostr']));
      });

      // A lone surrogate in a chip label throws out of Flutter's paragraph
      // builder, and the plain-string branch bypasses HashtagSearchResult.
      // fromJson, so it needs the same normalization as the mapped one.
      test('normalizes malformed UTF-16 in both response shapes', () async {
        const malformedResponse = r'["bit\ud83dcoin", {"tag": "no\ud83dstr"}]';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(malformedResponse, 200));

        final hashtags = await client.searchHashtags(query: 'bit');

        expect(hashtags, equals(['bit�coin', 'no�str']));
      });

      test('constructs correct URL with query parameter', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchHashtags(query: 'bitcoin');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/hashtags/trending'));
        expect(uri.queryParameters['q'], equals('bitcoin'));
        expect(uri.queryParameters['limit'], equals('20'));
      });

      test('constructs correct URL without query when query is null', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchHashtags();

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('q'), isFalse);
        expect(uri.queryParameters['limit'], equals('20'));
      });

      test(
        'constructs correct URL without query when query is empty',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[]', 200));

          await client.searchHashtags(query: '');

          final captured = verify(
            () => mockHttpClient.get(
              captureAny(),
              headers: any(named: 'headers'),
            ),
          ).captured;

          final uri = captured.first as Uri;
          expect(uri.queryParameters.containsKey('q'), isFalse);
        },
      );

      test('passes query through without normalization', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchHashtags(query: 'Bitcoin');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['q'], equals('Bitcoin'));
      });

      test('constructs correct URL with custom limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchHashtags(query: 'test', limit: 50);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['limit'], equals('50'));
      });

      test('filters out empty hashtag names', () async {
        const responseWithEmpty = '''
[
  {"hashtag": "bitcoin"},
  {"hashtag": ""},
  {"hashtag": "nostr"}
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmpty, 200));

        final hashtags = await client.searchHashtags(query: 'test');

        expect(hashtags, equals(['bitcoin', 'nostr']));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.searchHashtags(query: 'test'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.searchHashtags(query: 'test'),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(500),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.searchHashtags(query: 'test'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.searchHashtags(query: 'test'),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to search hashtags'),
            ),
          ),
        );
      });

      test('constructs correct URL with offset parameter', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchHashtags(query: 'test', offset: 10);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['offset'], equals('10'));
      });

      test('omits offset from URL when offset is zero', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchHashtags(query: 'test');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('offset'), isFalse);
      });
    });

    group('getVideosByLoops', () {
      const validResponseBody =
          '''
[
  {
    "id": "loops123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "loops-1",
    "title": "Viral Video",
    "content": "",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 100,
    "comments": 10,
    "reposts": 5,
    "engagement_score": 115
  }
]
''';

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final videos = await client.getVideosByLoops();

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('loops123'));
      });

      test('constructs correct URL with sort=loops', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByLoops();

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos'));
        expect(uri.queryParameters['sort'], equals('loops'));
        expect(uri.queryParameters['limit'], equals('50'));
      });

      test('includes before parameter when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByLoops(before: 1700000000);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['before'], equals('1700000000'));
      });

      test('filters out videos with empty id', () async {
        const responseWithEmptyId =
            '''
[{"id": "", "pubkey": "$testPubkey", "created_at": 1700000000,
  "kind": 34236, "d_tag": "t", "title": "X", "thumbnail": "",
  "video_url": "https://example.com/v.mp4",
  "reactions": 0, "comments": 0, "reposts": 0, "engagement_score": 0}]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmptyId, 200));

        final videos = await client.getVideosByLoops();

        expect(videos, isEmpty);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          emptyClient.getVideosByLoops,
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getVideosByLoops(),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(500),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideosByLoops(),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getVideosByLoops(),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch videos by loops'),
            ),
          ),
        );
      });
    });

    group('getVideosByHashtagPage', () {
      const validRow =
          '''
  {
    "id": "hash123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "hash-1",
    "title": "Hashtag Video",
    "content": "",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 50,
    "comments": 5,
    "reposts": 2,
    "engagement_score": 57
  }
''';
      const validResponseBody = '[$validRow]';

      test(
        'passes the v2 cursor through even when no rows are usable',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              '{"data":[{}],"pagination":'
              '{"has_more":true,"next_cursor":"o:75"}}',
              200,
            ),
          );

          final page = await client.getVideosByHashtagPage(
            hashtag: '#Loops',
            cursor: 'o:50',
          );

          expect(page.videos, isEmpty);
          expect(page.nextCursor, 'o:75');
          final uri =
              verify(
                    () => mockHttpClient.get(
                      captureAny(),
                      headers: any(named: 'headers'),
                    ),
                  ).captured.single
                  as Uri;
          expect(uri.path, '/api/v2/videos');
          expect(uri.queryParameters, containsPair('tag', 'loops'));
          expect(uri.queryParameters, containsPair('sort', 'trending'));
          expect(uri.queryParameters, containsPair('cursor', 'o:50'));
          expect(uri.queryParameters, containsPair('limit', '50'));
        },
      );

      test(
        'returns no next cursor when has_more is false despite a next_cursor',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              '{"data":[$validRow],"pagination":'
              '{"has_more":false,"next_cursor":"o:100"}}',
              200,
            ),
          );

          final page = await client.getVideosByHashtagPage(hashtag: 'flutter');

          expect(page.videos, hasLength(1));
          expect(page.nextCursor, isNull);
        },
      );

      test(
        'returns no next cursor when has_more is false despite a next_offset',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              '{"data":[$validRow],"pagination":'
              '{"has_more":false,"next_offset":100}}',
              200,
            ),
          );

          final page = await client.getVideosByHashtagPage(hashtag: 'flutter');

          expect(page.videos, hasLength(1));
          expect(page.nextCursor, isNull);
        },
      );

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final page = await client.getVideosByHashtagPage(hashtag: 'flutter');

        expect(page.videos, hasLength(1));
        expect(page.videos.first.id, equals('hash123'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getVideosByHashtagPage(hashtag: 'test'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when hashtag is empty', () {
        expect(
          () => client.getVideosByHashtagPage(hashtag: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Hashtag cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeException when hashtag is just #', () {
        expect(
          () => client.getVideosByHashtagPage(hashtag: '#'),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Hashtag cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getVideosByHashtagPage(hashtag: 'test'),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(500),
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideosByHashtagPage(hashtag: 'test'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getVideosByHashtagPage(hashtag: 'test'),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch videos by hashtag'),
            ),
          ),
        );
      });
    });

    group('getClassicVideosByHashtag', () {
      test('constructs URL with sort=loops', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getClassicVideosByHashtag(hashtag: 'comedy');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['tag'], equals('comedy'));
        expect(uri.queryParameters['sort'], equals('loops'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getClassicVideosByHashtag(hashtag: 'test'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when hashtag is empty', () {
        expect(
          () => client.getClassicVideosByHashtag(hashtag: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Hashtag cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getClassicVideosByHashtag(hashtag: 'test'),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getClassicVideosByHashtag(hashtag: 'test'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('searchVideos', () {
      const validResponseBody =
          '''
{
  "data": [
    {
      "id": "search123",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "search-1",
      "title": "Search Result",
      "content": "",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 10,
      "comments": 1,
      "reposts": 0,
      "engagement_score": 11
    }
  ],
  "pagination": {
    "next_cursor": "o:1",
    "has_more": true
  }
}
''';

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final result = await client.searchVideos(query: 'flutter');

        expect(result, isA<VideoSearchResponse>());
        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('search123'));
        expect(result.hasMore, isTrue);
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchVideos(query: 'dart');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/v2/search'));
        expect(uri.queryParameters['q'], equals('dart'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters['sort'], equals('trending'));
        expect(uri.queryParameters['type'], equals('video'));
      });

      test('includes custom sort query parameter', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchVideos(query: 'dart', sort: 'recent');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['sort'], equals('recent'));
        expect(uri.queryParameters['type'], equals('video'));
      });

      test('uses v2 cursor pagination for offsets', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchVideos(query: 'dart', offset: 50);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['cursor'], equals('o:50'));
        expect(uri.queryParameters.containsKey('offset'), isFalse);
      });

      test('trims whitespace from query', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.searchVideos(query: '  flutter  ');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['q'], equals('flutter'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.searchVideos(query: 'test'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when query is empty', () {
        expect(
          () => client.searchVideos(query: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Search query cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeException when query is only whitespace', () {
        expect(
          () => client.searchVideos(query: '   '),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Search query cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.searchVideos(query: 'test'),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.searchVideos(query: 'test'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.searchVideos(query: 'test'),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to search videos'),
            ),
          ),
        );
      });

      test(
        'includes cursor query parameter when offset is greater than 0',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[]', 200));

          await client.searchVideos(query: 'flutter', offset: 20);

          final captured = verify(
            () => mockHttpClient.get(
              captureAny(),
              headers: any(named: 'headers'),
            ),
          ).captured;

          final uri = captured.first as Uri;
          expect(uri.queryParameters['cursor'], equals('o:20'));
          expect(uri.queryParameters.containsKey('offset'), isFalse);
        },
      );

      test('parses X-Total-Count header into totalCount', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            validResponseBody,
            200,
            headers: {'x-total-count': '42'},
          ),
        );

        final result = await client.searchVideos(query: 'flutter');

        expect(result.totalCount, equals(42));
        expect(result.videos, hasLength(1));
      });

      test(
        'defaults totalCount to videos length when header is missing',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(validResponseBody, 200));

          final result = await client.searchVideos(query: 'flutter');

          expect(result.totalCount, equals(result.videos.length));
        },
      );
    });

    group('getV2PopularVideos', () {
      test(
        'classic mode requests monthly popular imported Vine videos',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[]', 200));

          await client.getV2PopularVideos(
            variant: PopularVideosVariant.classic,
          );

          final uri =
              verify(
                    () => mockHttpClient.get(
                      captureAny(),
                      headers: any(named: 'headers'),
                    ),
                  ).captured.single
                  as Uri;
          expect(uri.path, equals('/api/v2/videos'));
          expect(uri.queryParameters['sort'], equals('popular'));
          expect(uri.queryParameters['period'], equals('month'));
          expect(uri.queryParameters['platform'], equals('vine'));
          expect(uri.queryParameters.containsKey('exclude_platform'), isFalse);
        },
      );

      test('native mode requests now-popular non-Vine videos', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getV2PopularVideos(variant: PopularVideosVariant.native);

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/v2/videos'));
        expect(uri.queryParameters['sort'], equals('popular'));
        expect(uri.queryParameters['period'], equals('now'));
        expect(uri.queryParameters['exclude_platform'], equals('vine'));
        expect(uri.queryParameters.containsKey('platform'), isFalse);
      });

      test(
        'page mode sends opaque cursor and returns pagination metadata',
        () async {
          const envelope =
              '''
{
  "data": [
    {
      "id": "abc123def456",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "test-video-1",
      "title": "Test Video",
      "content": "A test video description",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 100,
      "comments": 10,
      "reposts": 5,
      "engagement_score": 115
    }
  ],
  "pagination": {"has_more": true, "next_cursor": "o:4"}
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelope, 200));

          final result = await client.getV2PopularVideosPage(
            variant: PopularVideosVariant.native,
            limit: 2,
            cursor: 'o:2',
          );

          expect(result.videos, hasLength(1));
          expect(result.nextCursor, equals('o:4'));
          expect(result.hasMore, isTrue);

          final uri =
              verify(
                    () => mockHttpClient.get(
                      captureAny(),
                      headers: any(named: 'headers'),
                    ),
                  ).captured.single
                  as Uri;
          expect(uri.path, equals('/api/v2/videos'));
          expect(uri.queryParameters['cursor'], equals('o:2'));
          expect(uri.queryParameters.containsKey('before'), isFalse);
        },
      );

      test('sends viewer language and country hints', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getV2PopularVideosPage(
          variant: PopularVideosVariant.native,
          preferredLanguages: const ['pt', 'en'],
          viewerCountry: 'BR',
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.queryParameters['preferred_languages'], equals('pt,en'));
        expect(uri.queryParameters['viewer_country'], equals('BR'));
      });
    });

    group('getClassicVines', () {
      const validResponseBody =
          '''
[
  {
    "id": "vine123",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "vine-1",
    "title": "Classic Vine",
    "content": "",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 1000,
    "comments": 100,
    "reposts": 50,
    "engagement_score": 1150
  }
]
''';

      test('returns videos on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final videos = await client.getClassicVines();

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('vine123'));
      });

      test('constructs correct URL with defaults', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getClassicVines();

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos'));
        expect(uri.queryParameters['classic'], equals('true'));
        expect(uri.queryParameters['platform'], equals('vine'));
        expect(uri.queryParameters['sort'], equals('loops'));
      });

      test('includes offset when sort is not recent and offset > 0', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getClassicVines(offset: 50);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['offset'], equals('50'));
      });

      test(
        'includes before when sort is recent and before is provided',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[]', 200));

          await client.getClassicVines(sort: 'recent', before: 1700000000);

          final captured = verify(
            () => mockHttpClient.get(
              captureAny(),
              headers: any(named: 'headers'),
            ),
          ).captured;

          final uri = captured.first as Uri;
          expect(uri.queryParameters['before'], equals('1700000000'));
          expect(uri.queryParameters.containsKey('offset'), isFalse);
        },
      );

      test('handles wrapped object response format', () async {
        const wrappedResponse =
            '''
{"videos": [
  {
    "id": "vine456",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "vine-2",
    "title": "Wrapped Vine",
    "content": "",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 50,
    "comments": 5,
    "reposts": 2,
    "engagement_score": 57
  }
]}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(wrappedResponse, 200));

        final videos = await client.getClassicVines();

        expect(videos, hasLength(1));
        expect(videos.first.id, equals('vine456'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          emptyClient.getClassicVines,
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getClassicVines(),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getClassicVines(),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('fetchTrendingHashtags', () {
      const validResponseBody = '''
[
  {"hashtag": "bitcoin", "video_count": 156, "unique_creators": 42},
  {"hashtag": "nostr", "video_count": 89, "unique_creators": 20}
]
''';

      test('returns hashtags on successful response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final hashtags = await client.fetchTrendingHashtags();

        expect(hashtags, hasLength(2));
        expect(hashtags.first.tag, equals('bitcoin'));
        expect(hashtags.first.videoCount, equals(156));
        expect(hashtags.last.tag, equals('nostr'));
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.fetchTrendingHashtags(limit: 10);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/hashtags/trending'));
        expect(uri.queryParameters['limit'], equals('10'));
      });

      test('filters out hashtags with empty tag', () async {
        const responseWithEmpty = '''
[{"hashtag": "bitcoin", "video_count": 10}, {"hashtag": "", "video_count": 5}]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithEmpty, 200));

        final hashtags = await client.fetchTrendingHashtags();

        expect(hashtags, hasLength(1));
        expect(hashtags.first.tag, equals('bitcoin'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          emptyClient.fetchTrendingHashtags,
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.fetchTrendingHashtags(),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.fetchTrendingHashtags(),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.fetchTrendingHashtags(),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch trending hashtags'),
            ),
          ),
        );
      });
    });

    group('getVideoStats', () {
      const testEventId =
          'abcdef1234567890abcdef1234567890'
          'abcdef1234567890abcdef1234567890';

      test('returns video stats on successful response', () async {
        const validResponse =
            '''
{
  "id": "$testEventId",
  "pubkey": "$testPubkey",
  "created_at": 1700000000,
  "kind": 34236,
  "d_tag": "test",
  "title": "Test Video",
  "content": "",
  "thumbnail": "https://example.com/thumb.jpg",
  "video_url": "https://example.com/video.mp4",
  "reactions": 100,
  "comments": 10,
  "reposts": 5,
  "engagement_score": 115
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final stats = await client.getVideoStats(testEventId);

        expect(stats, isNotNull);
        expect(stats!.id, equals(testEventId));
        expect(stats.reactions, equals(100));
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        await client.getVideoStats(testEventId);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos/$testEventId/stats'));
      });

      test('returns null on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        final stats = await client.getVideoStats(testEventId);

        expect(stats, isNull);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getVideoStats(testEventId),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when event ID is empty', () {
        expect(
          () => client.getVideoStats(''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Event ID cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getVideoStats(testEventId),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideoStats(testEventId),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getPollResults', () {
      const pollId =
          'cccccccccccccccccccccccccccccccc'
          'cccccccccccccccccccccccccccccccc';

      test('reads the votes per answer', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"poll_id": "$pollId", "poll_type": "singlechoice", '
            '"options": [{"id": "0", "votes": 3}, {"id": "1", "votes": 0}], '
            '"voters": 3}',
            200,
          ),
        );

        final tally = await client.getPollResults(pollId);

        expect(tally.votes, equals({'0': 3, '1': 0}));
        expect(tally.voters, equals(3));
        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/polls/$pollId/results'));
      });

      test('throws FunnelcakeNotFoundException for an unknown poll', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"error": "nope"}', 404));

        await expectLater(
          client.getPollResults(pollId),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException when the request fails', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"error": "boom"}', 500));

        await expectLater(
          client.getPollResults(pollId),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              500,
            ),
          ),
        );
      });

      test('throws FunnelcakeException for an unreadable answer', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('not json', 200));

        await expectLater(
          client.getPollResults(pollId),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test('throws FunnelcakeException for an empty poll id', () async {
        await expectLater(
          client.getPollResults(''),
          throwsA(isA<FunnelcakeException>()),
        );
        verifyNever(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        );
      });

      test(
        'throws FunnelcakeNotConfiguredException without a base URL',
        () async {
          final emptyClient = FunnelcakeApiClient(
            baseUrl: '',
            httpClient: mockHttpClient,
          );
          addTearDown(emptyClient.dispose);

          await expectLater(
            emptyClient.getPollResults(pollId),
            throwsA(isA<FunnelcakeNotConfiguredException>()),
          );
        },
      );
    });

    group('getVideoResponses', () {
      const responsesJson =
          '''
{
  "data": [
    {
      "id": "abc123def456",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "reply-1",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4"
    },
    {"id": "", "video_url": ""}
  ],
  "total": 42,
  "pagination": {"has_more": true}
}
''';

      Uri capturedUri() =>
          verify(
                () => mockHttpClient.get(
                  captureAny(),
                  headers: any(named: 'headers'),
                ),
              ).captured.single
              as Uri;

      test('reads the replies and how many there are in all', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responsesJson, 200));

        final page = await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.replies,
          limit: 5,
        );

        expect(page.total, equals(42));
        expect(page.videos.map((v) => v.id), equals(['abc123def456']));
        final uri = capturedUri();
        expect(uri.path, equals('/api/videos/root-d/responses'));
        expect(
          uri.queryParameters,
          equals({'type': 'replies', 'limit': '5'}),
        );
      });

      test('keeps each row as the server sent it, beside its video', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '''
{
  "data": [
    {
      "id": "abc123def456",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "reply-1",
      "content": "",
      "tags": [["E", "root-event"], ["summary", "A summary"]],
      "video_url": "https://example.com/video.mp4"
    },
    {"id": "", "video_url": ""}
  ],
  "total": 1,
  "pagination": {"has_more": false}
}
''',
            200,
          ),
        );

        final page = await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.replies,
        );

        expect(page.rows, hasLength(1));
        expect(page.rows.single['content'], equals(''));
        expect(
          page.rows.single['tags'],
          equals([
            ['E', 'root-event'],
            ['summary', 'A summary'],
          ]),
        );
      });

      test('keeps the event of a row that nests it beside its stats', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '''
{
  "data": [
    {
      "event": {
        "id": "abc123def456",
        "pubkey": "$testPubkey",
        "created_at": 1700000000,
        "kind": 34236,
        "content": "caption",
        "tags": [["E", "root-event"]],
        "video_url": "https://example.com/video.mp4"
      },
      "stats": {"reactions": 3}
    }
  ],
  "total": 1
}
''',
            200,
          ),
        );

        final page = await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.replies,
        );

        // The row's event, whichever shape the server sent it in.
        expect(page.rows.single['id'], equals('abc123def456'));
        expect(page.rows.single['content'], equals('caption'));
        expect(page.rows.single.containsKey('stats'), isFalse);
      });

      test('says whether the server has more than this page', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responsesJson, 200));

        final more = await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.replies,
        );

        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"data": []}', 200));

        final last = await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.replies,
        );

        expect(more.hasMore, isTrue);
        expect(last.hasMore, isFalse);
      });

      test('asks for a chain by its hashtag', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responsesJson, 200));

        await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.joined,
          hashtag: 'desksetup',
        );

        expect(
          capturedUri().queryParameters,
          equals({'type': 'joined', 'limit': '20', 'tag': 'desksetup'}),
        );
      });

      test('counts the rows of a page that names no total', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"data": [{}, {}]}', 200));

        final page = await client.getVideoResponses(
          videoId: 'root-d',
          type: VideoResponseType.replies,
        );

        expect(page.total, equals(2));
        expect(page.videos, isEmpty);
      });

      test('throws FunnelcakeNotFoundException while it is missing', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"error": "nope"}', 404));

        await expectLater(
          client.getVideoResponses(
            videoId: 'root-d',
            type: VideoResponseType.replies,
          ),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException when the request fails', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"error": "boom"}', 500));

        await expectLater(
          client.getVideoResponses(
            videoId: 'root-d',
            type: VideoResponseType.replies,
          ),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              500,
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException when it times out', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(TimeoutException('slow'));

        await expectLater(
          client.getVideoResponses(
            videoId: 'root-d',
            type: VideoResponseType.replies,
          ),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException for an unreadable answer', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('not json', 200));

        await expectLater(
          client.getVideoResponses(
            videoId: 'root-d',
            type: VideoResponseType.replies,
          ),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test('asks nothing without a video or a chain hashtag', () async {
        await expectLater(
          client.getVideoResponses(
            videoId: '',
            type: VideoResponseType.replies,
          ),
          throwsA(isA<FunnelcakeException>()),
        );
        await expectLater(
          client.getVideoResponses(
            videoId: 'root-d',
            type: VideoResponseType.joined,
          ),
          throwsA(isA<FunnelcakeException>()),
        );
        verifyNever(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        );
      });

      test(
        'throws FunnelcakeNotConfiguredException without a base URL',
        () async {
          final emptyClient = FunnelcakeApiClient(
            baseUrl: '',
            httpClient: mockHttpClient,
          );
          addTearDown(emptyClient.dispose);

          await expectLater(
            emptyClient.getVideoResponses(
              videoId: 'root-d',
              type: VideoResponseType.replies,
            ),
            throwsA(isA<FunnelcakeNotConfiguredException>()),
          );
        },
      );
    });

    group('getVideoLikers', () {
      const testEventId =
          'abcdef1234567890abcdef1234567890'
          'abcdef1234567890abcdef1234567890';
      const addressableId = '34236:$testPubkey:d-tag';

      const likersResponse = '''
{
  "data": [
    {"pubkey": "liker1", "created_at": 1700000100, "event_id": "reaction1"},
    {"pubkey": "liker2", "created_at": 1700000000, "event_id": "reaction2"}
  ],
  "pagination": {"next_cursor": null, "has_more": false}
}
''';

      test('returns liker pubkeys in server order', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        final likers = await client.getVideoLikers(testEventId);

        expect(likers.pubkeys, equals(['liker1', 'liker2']));
        expect(likers.hasMore, isFalse);
      });

      test('keeps a punctuated d tag in one path segment', () async {
        // A d tag decoded from an untrusted naddr1 is arbitrary UTF-8.
        // Interpolated raw, 'a?b' made the path /api/videos/a — the
        // video-details endpoint — and the 200 it answers reduces to an
        // empty liker list, so the screen said "No likes yet".
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers('a?b/c#d');

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;

        expect(
          uri.pathSegments,
          equals(['api', 'videos', 'a?b/c#d', 'likers']),
        );
        expect(uri.path, equals('/api/videos/a%3Fb%2Fc%23d/likers'));
      });

      test('constructs correct URL with the server-max limit', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers(testEventId);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos/$testEventId/likers'));
        expect(
          uri.queryParameters['limit'],
          equals('${FunnelcakeApiClient.maxVideoLikersLimit}'),
        );
        expect(uri.queryParameters.containsKey('a'), isFalse);
      });

      test('sends the addressable coordinate as the a parameter', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers(testEventId, addressableId: addressableId);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['a'], equals(addressableId));
      });

      test('omits the a parameter when the coordinate is blank', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers(testEventId, addressableId: '');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('a'), isFalse);
      });

      test('sends the cursor when continuing a page', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers(testEventId, cursor: 'eyJvZmZzZXQiOjUwMH0');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['cursor'], equals('eyJvZmZzZXQiOjUwMH0'));
      });

      test('omits the cursor on the first page', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers(testEventId);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('cursor'), isFalse);
      });

      test('omits the cursor when it is blank', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(likersResponse, 200));

        await client.getVideoLikers(testEventId, cursor: '');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters.containsKey('cursor'), isFalse);
      });

      test('surfaces the cursor for the next page', () async {
        const pagedResponse = '''
{
  "data": [{"pubkey": "liker1", "created_at": 1700000100, "event_id": "r1"}],
  "pagination": {"next_cursor": "eyJvZmZzZXQiOjUwMH0", "has_more": true}
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(pagedResponse, 200));

        final likers = await client.getVideoLikers(testEventId);

        expect(likers.hasMore, isTrue);
        expect(likers.nextCursor, equals('eyJvZmZzZXQiOjUwMH0'));
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Video not found', 404));

        expect(
          () => client.getVideoLikers(testEventId),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getVideoLikers(testEventId),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when event ID is empty', () {
        expect(
          () => client.getVideoLikers(''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Event ID cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getVideoLikers(testEventId),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideoLikers(testEventId),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getVideoViews', () {
      const testEventId =
          'abcdef1234567890abcdef1234567890'
          'abcdef1234567890abcdef1234567890';

      test('returns view count from views key', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"views": 1500}', 200));

        final views = await client.getVideoViews(testEventId);

        expect(views, equals(1500));
      });

      test('returns view count from view_count key', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"view_count": 2000}', 200));

        final views = await client.getVideoViews(testEventId);

        expect(views, equals(2000));
      });

      test('parses unique viewers separately from total views', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"views": 120, "unique_viewers": 45}',
            200,
          ),
        );

        final stats = await client.getVideoViewStats(testEventId);

        expect(stats.views, 120);
        expect(stats.uniqueViewers, 45);
      });

      test('does not use unique viewers as the view count', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"unique_viewers": 45}', 200),
        );

        expect(await client.getVideoViews(testEventId), 0);
      });

      test('parses numeric strings and decimal count values', () {
        final stats = VideoViewStats.fromJson(const {
          'views': 120.8,
          'unique_views': '45',
        });

        expect(stats.views, 120);
        expect(stats.uniqueViewers, 45);
      });

      test('leaves malformed count values unavailable', () {
        final stats = VideoViewStats.fromJson(const {
          'views': 'not a count',
          'unique_viewers': <String>[],
        });

        expect(stats.views, isNull);
        expect(stats.uniqueViewers, isNull);
      });

      test('returns 0 on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        final views = await client.getVideoViews(testEventId);

        expect(views, equals(0));
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        await client.getVideoViews(testEventId);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos/$testEventId/views'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getVideoViews(testEventId),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when event ID is empty', () {
        expect(
          () => client.getVideoViews(''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Event ID cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getVideoViews(testEventId),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideoViews(testEventId),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getVideoEvent', () {
      const testVideoId =
          'e96357668c72c8923340b0ecf4bfacea505172c4190e9953e603124c67175f3b';
      const testEventId =
          'e46ff7d0d71d6c8114b58728afa43f08d6286fd9a704683af799fd8f855586c2';

      test('returns raw event from wrapped response', () async {
        const validResponse =
            '''
{
  "event": {
    "id": "$testEventId",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "tags": [["d", "$testVideoId"], ["url", "https://example.com/video.mp4"]],
    "content": "",
    "sig": "sig"
  },
  "stats": {
    "reactions": 1
  }
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final event = await client.getVideoEvent(testVideoId);

        expect(event, isNotNull);
        expect(event!.id, equals(testEventId));
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        await client.getVideoEvent(testVideoId);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/videos/$testVideoId'));
      });

      test('keeps a punctuated d tag in one path segment', () async {
        // An addressable reference carries no event id, so the route
        // lookup's `eventId ?? stableId` falls through to a d tag decoded
        // from an untrusted naddr1, which is arbitrary UTF-8.
        // Interpolated raw, 'a?b/c#d' asked for /api/videos/a with the rest
        // as a query and fragment, so a different video answered.
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        await client.getVideoEvent('a?b/c#d');

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;

        expect(uri.pathSegments, equals(['api', 'videos', 'a?b/c#d']));
        expect(uri.path, equals('/api/videos/a%3Fb%2Fc%23d'));
        expect(uri.query, isEmpty);
        expect(uri.fragment, isEmpty);
      });

      test('returns null on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        final event = await client.getVideoEvent(testVideoId);

        expect(event, isNull);
      });
    });

    group('getEvent', () {
      const eventId =
          'e46ff7d0d71d6c8114b58728afa43f08d6286fd9a704683af799fd8f855586c2';

      void answer(String body, int status) => when(
        () => mockHttpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response(body, status));

      String eventJson(String id) =>
          '{"id": "$id", "pubkey": "$testPubkey", "created_at": 1700000000, '
          '"kind": 1063, "tags": [["title", "Kazoo"]], "content": "", '
          '"sig": "sig"}';

      test('returns the event and asks for it by id', () async {
        answer(eventJson(eventId), 200);

        final event = await client.getEvent(eventId);

        expect(event?.id, equals(eventId));
        expect(event?.kind, equals(1063));
        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/event/$eventId'));
      });

      test('returns null on 404', () async {
        answer('{"error": "Event not found"}', 404);

        expect(await client.getEvent(eventId), isNull);
      });

      test('throws on any other status', () async {
        answer('{"error": "Bad request"}', 400);

        await expectLater(
          client.getEvent(eventId),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              400,
            ),
          ),
        );
      });

      for (final (name, body) in [
        ('another event', eventJson('0' * 64)),
        ('no event', '[]'),
        ('no JSON', '<html>'),
      ]) {
        test('throws when a 200 carries $name', () async {
          answer(body, 200);

          await expectLater(
            client.getEvent(eventId),
            throwsA(isA<FunnelcakeException>()),
          );
        });
      }

      test('throws for an empty id without asking', () async {
        await expectLater(
          client.getEvent(''),
          throwsA(isA<FunnelcakeException>()),
        );
        verifyNever(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        );
      });

      test('throws when the request times out', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(TimeoutException('slow'));

        await expectLater(
          client.getEvent(eventId),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getVideoRevisions', () {
      final oldId = 'a' * 64;
      final newId = 'b' * 64;

      void answer(String body, int status) => when(
        () => mockHttpClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => http.Response(body, status));

      test('returns the versions in the order the server lists them', () async {
        answer(
          '{"revisions": {"$oldId": ["$oldId", "$newId"]}, "missing": []}',
          200,
        );

        expect(
          await client.getVideoRevisions(oldId),
          equals([oldId, newId]),
        );
        final sent = verify(
          () => mockHttpClient.post(
            captureAny(),
            headers: any(named: 'headers'),
            body: captureAny(named: 'body'),
          ),
        ).captured;
        expect((sent[0] as Uri).path, equals('/api/videos/revisions/bulk'));
        expect(
          jsonDecode(sent[1] as String),
          equals({
            'event_ids': [oldId],
          }),
        );
      });

      test('returns nothing for an id that is not a video', () async {
        answer('{"revisions": {}, "missing": ["$oldId"]}', 200);

        expect(await client.getVideoRevisions(oldId), isEmpty);
      });

      for (final (name, body, status) in [
        ('a server error', '{"error": "Internal server error"}', 500),
        ('no revisions', '{"missing": []}', 200),
        ('a revision list of another shape', '{"revisions": {"ID": 1}}', 200),
        ('ids that are not text', '{"revisions": {"ID": [1]}}', 200),
        ('no JSON', '<html>', 200),
      ]) {
        test('throws when the answer is $name', () async {
          answer(body.replaceFirst('ID', oldId), status);

          await expectLater(
            client.getVideoRevisions(oldId),
            throwsA(isA<FunnelcakeException>()),
          );
        });
      }

      test('throws for an empty id without asking', () async {
        await expectLater(
          client.getVideoRevisions(''),
          throwsA(isA<FunnelcakeException>()),
        );
        verifyNever(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        );
      });

      test('throws when the request times out', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenThrow(TimeoutException('slow'));

        await expectLater(
          client.getVideoRevisions(oldId),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getVideoComments', () {
      const testVideoId =
          'feedfeedfeedfeedfeedfeedfeedfeed'
          'feedfeedfeedfeedfeedfeedfeedfeed';
      const validResponse =
          '''
{
  "data": [
    {
      "id": "comment1",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 1111,
      "content": "First",
      "sig": "sig1",
      "tags": [["E", "$testVideoId"], ["e", "$testVideoId"]],
      "author_name": "Tester",
      "author_avatar": "https://example.com/avatar.jpg",
      "reply_to_event_id": null,
      "reply_to_pubkey": null
    },
    {
      "id": "comment2",
      "pubkey": "$testPubkey",
      "created_at": 1700000010,
      "kind": 1111,
      "content": "Reply",
      "sig": "sig2",
      "tags": [["E", "$testVideoId"], ["e", "comment1"]],
      "author_name": null,
      "author_avatar": null,
      "reply_to_event_id": "comment1",
      "reply_to_pubkey": "$testPubkey"
    }
  ],
  "pagination": {
    "next_cursor": "o:102",
    "has_more": true
  }
}
''';

      test('returns parsed comments response on success', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final response = await client.getVideoComments(videoId: testVideoId);

        expect(response, isNotNull);
        expect(response!.total, equals(2));
        expect(response.hasMore, isTrue);
        expect(response.hasExactTotal, isFalse);
        expect(response.comments, hasLength(2));
        expect(response.comments.first.id, equals('comment1'));
        expect(response.comments.first.authorName, equals('Tester'));
        expect(
          response.comments.first.authorAvatar,
          equals('https://example.com/avatar.jpg'),
        );
        expect(response.comments.last.replyToEventId, equals('comment1'));
        expect(response.comments.last.replyToPubkey, equals(testPubkey));
      });

      test('constructs correct URL with query parameters', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        await client.getVideoComments(
          videoId: testVideoId,
          sort: 'oldest',
          limit: 50,
          offset: 100,
        );

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/v2/videos/$testVideoId/comments'));
        expect(uri.queryParameters['sort'], equals('oldest'));
        expect(uri.queryParameters['limit'], equals('50'));
        expect(uri.queryParameters['offset'], equals('100'));
        expect(uri.queryParameters['include'], equals('votes'));
      });

      test('omits include param when includeVotes is false', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        await client.getVideoComments(
          videoId: testVideoId,
          includeVotes: false,
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;
        expect(uri.queryParameters.containsKey('include'), isFalse);
      });

      test('parses upvotes and downvotes when returned by REST', () async {
        const responseWithVotes =
            '''
{
  "data": [
    {
      "id": "comment1",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 1111,
      "content": "Voted",
      "sig": "sig1",
      "tags": [["E", "$testVideoId"]],
      "upvotes": 12,
      "downvotes": 3
    },
    {
      "id": "comment2",
      "pubkey": "$testPubkey",
      "created_at": 1700000010,
      "kind": 1111,
      "content": "Unknown votes",
      "sig": "sig2",
      "tags": [["E", "$testVideoId"]]
    }
  ],
  "pagination": {"has_more": false}
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithVotes, 200));

        final response = await client.getVideoComments(videoId: testVideoId);

        expect(response!.comments.first.upvotes, equals(12));
        expect(response.comments.first.downvotes, equals(3));
        expect(response.comments.last.upvotes, isNull);
        expect(response.comments.last.downvotes, isNull);
      });

      test('includes _cb param when cacheBustToken is set (#5854)', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        await client.getVideoComments(
          videoId: testVideoId,
          cacheBustToken: '1700000000123456',
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;
        expect(uri.queryParameters['_cb'], equals('1700000000123456'));
      });

      test('omits _cb param by default so reads stay edge-cacheable', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        await client.getVideoComments(videoId: testVideoId);

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;
        expect(uri.queryParameters.containsKey('_cb'), isFalse);
      });

      test('derives pagination lower-bound total from v2 has_more', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final response = await client.getVideoComments(
          videoId: testVideoId,
          limit: 50,
          offset: 100,
        );

        expect(response, isNotNull);
        expect(response!.comments, hasLength(2));
        expect(response.total, equals(102));
        expect(response.hasMore, isTrue);
        expect(response.hasExactTotal, isFalse);
      });

      test('returns null on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        final response = await client.getVideoComments(videoId: testVideoId);

        expect(response, isNull);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getVideoComments(videoId: testVideoId),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when video ID is empty', () {
        expect(
          () => client.getVideoComments(videoId: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Video ID cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getVideoComments(videoId: testVideoId),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getVideoComments(videoId: testVideoId),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getUserProfile', () {
      group('isOgDiviner', () {
        final cases = <String, Map<String, dynamic>>{
          'true': {'is_og_diviner': true},
          'false': {'is_og_diviner': false},
          'absent': {},
          'null': {'is_og_diviner': null},
          'string': {'is_og_diviner': 'true'},
          'number': {'is_og_diviner': 1},
          'object': {'is_og_diviner': <String, dynamic>{}},
          'list': {'is_og_diviner': <dynamic>[]},
        };
        for (final entry in cases.entries) {
          for (final hasProfile in [true, false]) {
            test('parses ${entry.key} with hasProfile=$hasProfile', () async {
              final body = jsonEncode({
                ...entry.value,
                'profile': hasProfile ? {'name': 'test'} : null,
              });
              when(
                () => mockHttpClient.get(any(), headers: any(named: 'headers')),
              ).thenAnswer((_) async => http.Response(body, 200));

              final result = await client.getUserProfile(testPubkey);

              expect(
                result,
                hasProfile
                    ? isA<UserProfileFound>()
                    : isA<UserProfileNotPublished>(),
              );
              final value = entry.value['is_og_diviner'];
              expect(result!.isOgDiviner, value is bool ? value : null);
            });
          }
        }

        test('vanished suppresses a positive wire flag', () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              jsonEncode({
                'profile': null,
                'has_vanish_request': true,
                'is_og_diviner': true,
              }),
              200,
            ),
          );

          final result = await client.getUserProfile(testPubkey);

          expect(result, isA<UserProfileVanished>());
          expect(result!.isOgDiviner, isFalse);
        });
      });

      test('returns UserProfileFound on successful response', () async {
        const validResponse = '''
{
  "profile": {
    "name": "testuser",
    "display_name": "Test User",
    "about": "A test profile",
    "picture": "https://example.com/avatar.jpg",
    "nip05": "test@example.com",
    "profile_updated": "2023-11-14T22:13:20Z"
  }
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(result, isA<UserProfileFound>());
        final found = result! as UserProfileFound;
        expect(found.profile.pubkey, equals(testPubkey));
        expect(found.profile.name, equals('testuser'));
        expect(found.profile.displayName, equals('Test User'));
        // The original Nostr Kind 0 timestamp is carried through (#3141).
        expect(
          found.profile.createdAt,
          equals(DateTime.utc(2023, 11, 14, 22, 13, 20)),
        );
      });

      test(
        'includes social, stats, and engagement in UserProfileFound',
        () async {
          const responseWithStats = '''
{
  "profile": {
    "name": "testuser",
    "display_name": "Test User"
  },
  "social": {
    "follower_count": 42,
    "following_count": 10
  },
  "stats": {
    "video_count": 5,
    "reaction_count": 20
  },
  "engagement": {
    "total_reactions": 100,
    "total_loops": 50.5,
    "total_views": 200
  }
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(responseWithStats, 200));

          final result = await client.getUserProfile(testPubkey);

          expect(result, isA<UserProfileFound>());
          final found = result! as UserProfileFound;
          expect(found.profile.name, equals('testuser'));

          // Social
          expect(found.social, isNotNull);
          expect(found.social!.followerCount, equals(42));
          expect(found.social!.followingCount, equals(10));

          // Stats
          expect(found.stats, isNotNull);
          expect(found.stats!.videoCount, equals(5));

          // Engagement
          expect(found.engagement, isNotNull);
          expect(found.engagement!.totalReactions, equals(100));
          expect(found.engagement!.totalLoops, equals(50.5));
        },
      );

      test(
        'returns UserProfileNotPublished when profile is null, includes stats',
        () async {
          const noProfileWithStats = '''
{
  "profile": null,
  "social": {
    "follower_count": 15,
    "following_count": 3
  },
  "stats": {
    "video_count": 8
  },
  "engagement": {
    "total_reactions": 500,
    "total_loops": 120.0,
    "total_views": 300
  }
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(noProfileWithStats, 200));

          final result = await client.getUserProfile(testPubkey);

          expect(result, isA<UserProfileNotPublished>());
          final notPublished = result! as UserProfileNotPublished;
          expect(notPublished.pubkey, equals(testPubkey));

          // Stats should be preserved even for UserProfileNotPublished
          expect(notPublished.social, isNotNull);
          expect(notPublished.social!.followerCount, equals(15));

          expect(notPublished.engagement, isNotNull);
          expect(notPublished.engagement!.totalReactions, equals(500));
          expect(notPublished.engagement!.totalLoops, equals(120.0));
        },
      );

      test(
        'returns UserProfileNotPublished when profile has no name fields',
        () async {
          const noNameResponse = '''
{"profile": {"about": "just about"}}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(noNameResponse, 200));

          final result = await client.getUserProfile(testPubkey);

          expect(result, isA<UserProfileNotPublished>());
          expect(
            (result! as UserProfileNotPublished).pubkey,
            equals(testPubkey),
          );
        },
      );

      test('returns UserProfileNotPublished when profile is null', () async {
        const nullProfileResponse = '{"profile": null}';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(nullProfileResponse, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(result, isA<UserProfileNotPublished>());
        expect((result! as UserProfileNotPublished).pubkey, equals(testPubkey));
      });

      test('a vanish request with no profile is vanished', () async {
        // Both the pending and the completed-with-nothing-republished states
        // reach the client this way: the server suppresses the Kind 0 for the
        // first and erased it for the second.
        const vanishedResponse =
            '{"has_vanish_request": true, "profile": null}';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(vanishedResponse, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(result, isA<UserProfileVanished>());
        expect((result! as UserProfileVanished).pubkey, equals(testPubkey));
      });

      test('ignores the legacy deleted field', () async {
        const legacyDeletedResponse = '{"deleted": true, "profile": null}';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(legacyDeletedResponse, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(result, isA<UserProfileNotPublished>());
      });

      test('a vanish request alongside a served profile is live', () async {
        // `has_vanish_request` is historical and never goes false again, so a
        // completed vanish that republished a Kind 0 still carries it while
        // the server serves the account as live. Hiding on the flag alone
        // would erase that account from every device permanently.
        const vanishedWithProfile =
            '{"has_vanish_request": true, "profile": {"name": "meylis", '
            '"display_name": "meylis.divine"}}';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(vanishedWithProfile, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(
          result,
          isA<UserProfileFound>(),
          reason:
              'the server serves a republished account as live, and the '
              'client must not hide it on the historical flag alone',
        );
      });

      test('no vanish request with a null profile is not vanished', () async {
        // The discriminator: a user who never published a Kind 0 looks
        // identical on the wire apart from this flag, and must not be treated
        // as deleted.
        const notPublishedResponse =
            '{"has_vanish_request": false, "profile": null}';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(notPublishedResponse, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(result, isA<UserProfileNotPublished>());
      });

      test('a missing vanish-request field is not vanished', () async {
        // Servers that predate the field must keep the previous behaviour.
        const legacyResponse = '{"profile": null}';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(legacyResponse, 200));

        final result = await client.getUserProfile(testPubkey);

        expect(result, isA<UserProfileNotPublished>());
      });

      test('returns null on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        final profile = await client.getUserProfile(testPubkey);

        expect(profile, isNull);
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        await client.getUserProfile(testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getUserProfile(testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getUserProfile(''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getUserProfile(testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getUserProfile(testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getSocialCounts', () {
      test('returns counts on successful response', () async {
        const validResponse =
            '''
{"pubkey": "$testPubkey", "follower_count": 100, "following_count": 50}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final counts = await client.getSocialCounts(testPubkey);

        expect(counts, isNotNull);
        expect(counts!.followerCount, equals(100));
        expect(counts.followingCount, equals(50));
      });

      test('returns null on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        final counts = await client.getSocialCounts(testPubkey);

        expect(counts, isNull);
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        await client.getSocialCounts(testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/social'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getSocialCounts(testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getSocialCounts(''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getSocialCounts(testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getSocialCounts(testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('searchSounds', () {
      Uri requestedUri() =>
          verify(
                () => mockHttpClient.get(
                  captureAny(),
                  headers: any(named: 'headers'),
                ),
              ).captured.single
              as Uri;

      test('asks the v2 sound search and keeps its ranking', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"data": [ '
            '{"id": "coolness", "pubkey": "$testPubkey", '
            '"title": "Coolness lol", "created_at": 1780000000, '
            '"usage_count": 3, "tags": ["funny"]}, '
            '{"id": "cool-beat", "pubkey": "$testPubkey", '
            '"title": "Cool beat", "created_at": 1790000000, '
            '"usage_count": 40} '
            '], "pagination": {"next_cursor": "25", "has_more": true}}',
            200,
          ),
        );

        final page = await client.searchSounds(query: 'coalness', limit: 25);

        expect(page.sounds.map((sound) => sound.id), ['coolness', 'cool-beat']);
        expect(page.sounds.first.usageCount, 3);
        expect(page.nextCursor, '25');
        final uri = requestedUri();
        expect(uri.path, '/api/v2/search/sounds');
        expect(uri.queryParameters, {'q': 'coalness', 'limit': '25'});
      });

      test('asks for the page after cursor', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"data": [], "pagination": {"has_more": false}}',
            200,
          ),
        );

        final page = await client.searchSounds(
          query: '  piano  ',
          cursor: '50',
        );

        expect(page.hasMore, isFalse);
        expect(requestedUri().queryParameters, {
          'q': 'piano',
          'limit': '50',
          'cursor': '50',
        });
      });

      test(
        'narrows the search to a kind as the server classified it',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('{"data": []}', 200));

          await client.searchSounds(query: 'rain', kind: SoundKind.effect);
          final effects = requestedUri().queryParameters;
          await client.searchSounds(query: 'rain', kind: SoundKind.music);
          final music = requestedUri().queryParameters;

          expect(effects['kind'], 'sfx');
          expect(music['kind'], 'music');
        },
      );

      test('orders equally good matches as asked', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"data": []}', 200));

        await client.searchSounds(query: 'rain', sort: SoundListSort.recent);
        final recent = requestedUri().queryParameters;
        await client.searchSounds(query: 'rain', sort: SoundListSort.trending);
        final trending = requestedUri().queryParameters;

        expect(recent['sort'], 'recent');
        expect(trending['sort'], 'trending');
      });

      test('narrows the search to creators', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"data": []}', 200));

        await client.searchSounds(query: 'rain', authors: const ['a', 'b']);

        expect(requestedUri().queryParameters['authors'], 'a,b');
      });

      test('refuses more creators than the server takes', () {
        expect(
          () => client.searchSounds(
            query: 'rain',
            authors: List.filled(
              FunnelcakeApiClient.maxSoundListAuthors + 1,
              'a',
            ),
          ),
          throwsArgumentError,
        );
      });

      test('treats an empty cursor as the first page', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"data": []}', 200));

        await client.searchSounds(query: 'piano', cursor: '');

        expect(requestedUri().queryParameters, isNot(contains('cursor')));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.searchSounds(query: 'piano'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws a FunnelcakeException for a blank query', () {
        expect(
          () => client.searchSounds(query: '   '),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              'Search query cannot be empty',
            ),
          ),
        );
        verifyNever(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        );
      });

      test('throws FunnelcakeApiException when search is unavailable', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"error": "Sound search is temporarily unavailable"}',
            503,
          ),
        );

        expect(
          () => client.searchSounds(query: 'piano'),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              503,
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(TimeoutException('slow'));

        expect(
          () => client.searchSounds(query: 'piano'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('wraps a malformed body in a FunnelcakeException', () async {
        for (final body in const ['[]', 'not json', '{"data": "nope"}']) {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(body, 200));

          await expectLater(
            () => client.searchSounds(query: 'piano'),
            throwsA(isA<FunnelcakeException>()),
            reason: body,
          );
        }
      });
    });

    group('searchLists', () {
      Uri requestedUri() =>
          verify(
                () => mockHttpClient.get(
                  captureAny(),
                  headers: any(named: 'headers'),
                ),
              ).captured.single
              as Uri;

      void answer(String body, [int status = 200]) {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(body, status));
      }

      test('asks the v2 list search and keeps its ranking', () async {
        answer(
          '{"data": [ '
          '{"kind": 30005, "pubkey": "$testPubkey", "d_tag": "music", '
          '"title": "Music", "item_count": 12, "updated_at": 1764330677}, '
          '{"kind": 30005, "pubkey": "$testPubkey", "d_tag": "musicians", '
          '"title": "Musicians", "item_count": 3, "updated_at": 1779334404} '
          '], "pagination": {"next_cursor": "o:2", "has_more": true}}',
        );

        final page = await client.searchLists(
          query: '  music  ',
          kind: PublicListKind.videos,
          limit: 2,
        );

        expect(page.cards.map((card) => card.dTag), ['music', 'musicians']);
        expect(page.cards.first.itemCount, 12);
        expect(page.nextCursor, 'o:2');
        final uri = requestedUri();
        expect(uri.path, '/api/v2/search/lists');
        expect(uri.queryParameters, {
          'q': 'music',
          'kind': '30005',
          'limit': '2',
        });
      });

      test('searches both kinds a page at a time', () async {
        answer('{"data": [], "pagination": {"has_more": false}}');

        final page = await client.searchLists(query: 'cats', cursor: 'o:25');

        expect(page.cards, isEmpty);
        expect(requestedUri().queryParameters, {
          'q': 'cats',
          'limit': '25',
          'cursor': 'o:25',
        });
      });

      test('treats an empty cursor as the first page', () async {
        answer('{"data": []}');

        await client.searchLists(query: 'cats', cursor: '');

        expect(requestedUri().queryParameters, isNot(contains('cursor')));
      });

      test('refuses a page size the server does not take', () {
        for (final limit in [0, FunnelcakeApiClient.maxListSearchLimit + 1]) {
          expect(
            () => client.searchLists(query: 'cats', limit: limit),
            throwsArgumentError,
            reason: '$limit',
          );
        }
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.searchLists(query: 'cats'),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws a FunnelcakeException for a blank query', () {
        expect(
          () => client.searchLists(query: '   '),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              'Search query cannot be empty',
            ),
          ),
        );
        verifyNever(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        );
      });

      test('throws FunnelcakeApiException for a rejected request', () {
        answer('{"error": "q is required"}', 400);

        expect(
          () => client.searchLists(query: 'cats'),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              400,
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(TimeoutException('slow'));

        expect(
          () => client.searchLists(query: 'cats'),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('wraps a malformed body in a FunnelcakeException', () async {
        for (final body in const ['[]', 'not json', '{"data": "nope"}']) {
          answer(body);

          await expectLater(
            () => client.searchLists(query: 'cats'),
            throwsA(isA<FunnelcakeException>()),
            reason: body,
          );
        }
      });
    });

    group('discoverLists', () {
      Uri requestedUri() =>
          verify(
                () => mockHttpClient.get(
                  captureAny(),
                  headers: any(named: 'headers'),
                ),
              ).captured.single
              as Uri;

      void answer(String body, [int status = 200]) {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(body, status));
      }

      test('asks the discover index for one kind, in its order', () async {
        answer(
          '{"data": [ '
          '{"kind": 30000, "pubkey": "$testPubkey", "d_tag": "crew", '
          '"title": "Crew", "member_count": 7, "members": ["$testPubkey"], '
          '"updated_at": 1779334404}, '
          '{"kind": 30000, "pubkey": "$testPubkey", "d_tag": "pals", '
          '"title": "Pals", "member_count": 2, "updated_at": 1764330677} '
          '], "pagination": {"next_cursor": "o:2", "has_more": true}}',
        );

        final page = await client.discoverLists(
          kind: PublicListKind.people,
          limit: 2,
        );

        expect(page.cards.map((card) => card.dTag), ['crew', 'pals']);
        expect(page.cards.first.memberCount, 7);
        expect(page.cards.first.members, [testPubkey]);
        expect(page.nextCursor, 'o:2');
        final uri = requestedUri();
        expect(uri.path, '/api/v2/lists/discover');
        expect(uri.queryParameters, {'kind': '30000', 'limit': '2'});
      });

      test('continues from the cursor of the page before', () async {
        answer('{"data": [], "pagination": {"has_more": false}}');

        await client.discoverLists(
          kind: PublicListKind.videos,
          cursor: 'o:25',
        );

        expect(requestedUri().queryParameters, {
          'kind': '30005',
          'limit': '25',
          'cursor': 'o:25',
        });
      });

      test('asks for series only, or for lists that are not series', () async {
        for (final filter in PublicListSeriesFilter.values) {
          answer('{"data": [], "pagination": {"has_more": false}}');

          await client.discoverLists(
            kind: PublicListKind.videos,
            series: filter,
          );

          expect(requestedUri().queryParameters, {
            'kind': '30005',
            'limit': '25',
            'series': filter.value,
          }, reason: filter.name);
        }
      });

      test('asks for an order when one is given', () async {
        for (final sort in PublicListSort.values) {
          answer('{"data": [], "pagination": {"has_more": false}}');

          await client.discoverLists(
            kind: PublicListKind.videos,
            series: PublicListSeriesFilter.only,
            sort: sort,
          );

          expect(requestedUri().queryParameters, {
            'kind': '30005',
            'limit': '25',
            'series': 'only',
            'sort': sort.value,
          }, reason: sort.name);
        }
      });

      test(
        'asks for lists made in Divine, of either kind, on every page',
        () async {
          for (final kind in PublicListKind.values) {
            for (final cursor in [null, 'o:30']) {
              answer('{"data": [], "pagination": {"has_more": false}}');

              await client.discoverLists(
                kind: kind,
                cursor: cursor,
                client: PublicListClientFilter.divine,
              );

              expect(requestedUri().queryParameters, {
                'kind': kind.value.toString(),
                'limit': '25',
                'cursor': ?cursor,
                'client': 'divine',
              }, reason: '${kind.name} at $cursor');
            }
          }
        },
      );

      test('refuses a series filter on people lists', () {
        expect(
          () => client.discoverLists(
            kind: PublicListKind.people,
            series: PublicListSeriesFilter.only,
          ),
          throwsArgumentError,
        );
      });

      test('refuses a page size the server does not take', () {
        for (final limit in [0, FunnelcakeApiClient.maxListSearchLimit + 1]) {
          expect(
            () => client.discoverLists(
              kind: PublicListKind.videos,
              limit: limit,
            ),
            throwsArgumentError,
            reason: '$limit',
          );
        }
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.discoverLists(kind: PublicListKind.videos),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException for a rejected request', () {
        answer('{"error": "kind must be 30000 or 30005"}', 400);

        expect(
          () => client.discoverLists(kind: PublicListKind.videos),
          throwsA(
            isA<FunnelcakeApiException>()
                .having((e) => e.statusCode, 'statusCode', 400)
                .having(
                  (e) => e.message,
                  'message',
                  'Failed to discover lists',
                ),
          ),
        );
      });
    });

    group('getListItemDetails', () {
      Uri requestedUri() =>
          verify(
                () => mockHttpClient.get(
                  captureAny(),
                  headers: any(named: 'headers'),
                ),
              ).captured.single
              as Uri;

      void answer(String body, [int status = 200]) {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(body, status));
      }

      test('fetches hydrated video items with moderation parameters', () async {
        final videoId = '1' * 64;
        final authorPubkey = '2' * 64;
        answer(
          '{"data": [ '
          '{"position": 5, "id": "$videoId", "pubkey": "$authorPubkey", '
          '"author_pubkey": "$authorPubkey", "kind": 34236, "d_tag": "clip-1", '
          '"title": "Classic Clip", "video_url": "https://media.example/1.mp4", '
          '"thumbnail": "https://media.example/1.jpg", "created_at": 1371871069}, '
          '{"position": 6, "id": "", "video_url": "https://media.example/2.mp4"}'
          ' ], "pagination": {"next_cursor": "o:25", "has_more": true}}',
        );

        final page = await client.getListItemDetails(
          pubkey: testPubkey.toUpperCase(),
          dTag: 'starter_list',
          kind: PublicListKind.videos,
          cursor: 'o:0',
        );

        expect(page.videos, hasLength(1));
        expect(page.videos.first.id, videoId);
        expect(page.videos.first.pubkey, authorPubkey);
        expect(page.videos.first.videoUrl, 'https://media.example/1.mp4');
        expect(page.nextCursor, 'o:25');
        expect(page.hasMore, isTrue);

        final uri = requestedUri();
        expect(uri.path, '/api/v2/lists/$testPubkey/starter_list/items');
        expect(uri.queryParameters, {
          'include': 'details',
          'limit': '25',
          'kind': '30005',
          'cursor': 'o:0',
          'nsfw': 'show',
          'moderation_profile': FunnelcakeApiClient.defaultModerationProfile,
        });
      });

      test(
        'rejects invalid limits and coordinates before requesting',
        () async {
          for (final limit in [
            0,
            FunnelcakeApiClient.maxListItemDetailsLimit + 1,
          ]) {
            expect(
              () => client.getListItemDetails(
                pubkey: testPubkey,
                dTag: 'starter',
                limit: limit,
              ),
              throwsArgumentError,
            );
          }
          expect(
            () => client.getListItemDetails(pubkey: ' ', dTag: 'starter'),
            throwsA(isA<FunnelcakeException>()),
          );
          await expectLater(
            client.getListItemDetails(pubkey: 'invalid', dTag: 'starter'),
            throwsA(isA<FunnelcakeException>()),
          );
          expect(
            () => client.getListItemDetails(pubkey: testPubkey, dTag: ' '),
            throwsA(isA<FunnelcakeException>()),
          );
          expect(
            () => client.getListItemDetails(pubkey: testPubkey, dTag: '.'),
            throwsA(isA<FunnelcakeException>()),
          );
          expect(
            () => client.getListItemDetails(pubkey: testPubkey, dTag: '..'),
            throwsA(isA<FunnelcakeException>()),
          );
          verifyNever(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          );
        },
      );

      test('throws FunnelcakeException on malformed 200 envelope', () {
        answer('{"data": "not-a-list"}');

        expect(
          () => client.getListItemDetails(pubkey: testPubkey, dTag: 'starter'),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test(
        'normalizes empty next_cursor and skips malformed item rows',
        () async {
          final videoId = '3' * 64;
          final authorPubkey = '4' * 64;
          answer(
            '{"data": [ '
            '{"id": "$videoId", "pubkey": "$authorPubkey", '
            '"video_url": "https://media.example/3.mp4", "created_at": 100}, '
            '{"id": ["not-an-int"], "video_url": "https://media.example/bad.mp4"}'
            ' ], "pagination": {"next_cursor": ""}}',
          );

          final page = await client.getListItemDetails(
            pubkey: testPubkey,
            dTag: 'starter',
          );

          expect(page.videos, hasLength(1));
          expect(page.videos.first.id, videoId);
          expect(page.nextCursor, isNull);
          expect(page.hasMore, isFalse);
        },
      );

      test('throws FunnelcakeNotConfiguredException when unavailable', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getListItemDetails(
            pubkey: testPubkey,
            dTag: 'starter',
          ),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeNotFoundException on 404', () {
        answer('{"error": "List not found"}', 404);

        expect(
          () => client.getListItemDetails(pubkey: testPubkey, dTag: 'missing'),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException on non-200 status', () {
        answer('{"error": "bad request"}', 400);

        expect(
          () => client.getListItemDetails(pubkey: testPubkey, dTag: 'starter'),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              400,
            ),
          ),
        );
      });
    });

    group('listSounds', () {
      Uri requestedUri() =>
          verify(
                () => mockHttpClient.get(
                  captureAny(),
                  headers: any(named: 'headers'),
                ),
              ).captured.single
              as Uri;

      void answer(String body, [int status = 200]) {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(body, status));
      }

      test('lists the newest sounds of a kind, a page at a time', () async {
        answer(
          '{"data": [{"id": "boom", "usage_count": 2}], '
          '"pagination": {"next_cursor": "o:50", "has_more": true}}',
        );

        final page = await client.listSounds(
          kind: SoundKind.effect,
          limit: 25,
          cursor: 'o:25',
        );

        expect(page.sounds.single.id, 'boom');
        expect(page.nextCursor, 'o:50');
        final uri = requestedUri();
        expect(uri.path, '/api/v2/search/sounds');
        expect(uri.queryParameters, {
          'sort': 'recent',
          'kind': 'sfx',
          'limit': '25',
          'cursor': 'o:25',
        });
      });

      test('ranks by trend and narrows to creators', () async {
        answer('{"data": []}');

        await client.listSounds(
          sort: SoundListSort.trending,
          authors: const ['a', 'b'],
          kind: SoundKind.music,
        );

        expect(requestedUri().queryParameters, {
          'sort': 'trending',
          'authors': 'a,b',
          'kind': 'music',
          'limit': '50',
        });
      });

      test('lists every kind without one', () async {
        answer('{"data": []}');

        await client.listSounds(cursor: '');

        expect(requestedUri().queryParameters, {
          'sort': 'recent',
          'limit': '50',
        });
      });

      test('refuses more creators than the server takes', () {
        expect(
          () => client.listSounds(
            authors: List.filled(
              FunnelcakeApiClient.maxSoundListAuthors + 1,
              'a',
            ),
          ),
          throwsArgumentError,
        );
        verifyNever(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        );
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          emptyClient.listSounds,
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeApiException when the index is down', () {
        answer('{"error": "unavailable"}', 503);

        expect(
          client.listSounds,
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              503,
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(TimeoutException('slow'));

        expect(
          client.listSounds,
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('wraps a malformed body in a FunnelcakeException', () async {
        for (final body in const ['[]', 'not json', '{"data": "nope"}']) {
          answer(body);

          await expectLater(
            client.listSounds,
            throwsA(isA<FunnelcakeException>()),
            reason: body,
          );
        }
      });
    });

    group('getUserVideoStats', () {
      void stubResponse(String body, int status) => when(
        () => mockHttpClient.get(any(), headers: any(named: 'headers')),
      ).thenAnswer((_) async => http.Response(body, status));

      test('parses every video with its counters', () async {
        stubResponse('''
{"videos": [
  {"id": "newest", "title": "Newest", "published_at": 1780000000,
   "views": 20, "unique_viewers": 9, "reactions": 3, "comments": 2,
   "reposts": 1, "embedded_likes": 40, "embedded_comments": 5, "embedded_reposts": 0},
  {"id": "oldest", "title": "", "published_at": 1770000000}
], "has_more": true}
''', 200);

        final stats = await client.getUserVideoStats(pubkey: testPubkey);

        final newest = stats.videos.first;
        expect(newest.id, equals('newest'));
        expect(newest.title, equals('Newest'));
        expect(newest.publishedAt, equals(1780000000));
        expect(newest.views, equals(20));
        expect(newest.uniqueViewers, equals(9));
        expect(newest.reactions, equals(3));
        expect(newest.comments, equals(2));
        expect(newest.reposts, equals(1));
        expect(newest.hasArchiveCounts, isTrue);
        expect(newest.embeddedLikes, 40);
        expect(newest.embeddedComments, 5);
        expect(newest.embeddedReposts, 0);
        final oldest = stats.videos.last;
        expect(oldest.hasArchiveCounts, isFalse);
        expect(oldest.id, equals('oldest'));
        expect(oldest.title, isEmpty);
        expect(oldest.views, equals(0));
        expect(stats.hasMore, isTrue);
        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/video-stats'));
      });

      test('throws $FunnelcakeNotFoundException on 404', () async {
        stubResponse('Not found', 404);

        await expectLater(
          client.getUserVideoStats(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws $FunnelcakeApiException on other error codes', () async {
        stubResponse('Forbidden', 403);

        await expectLater(
          client.getUserVideoStats(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              equals(403),
            ),
          ),
        );
      });

      test('throws $FunnelcakeException on an unexpected body', () async {
        stubResponse('[]', 200);

        await expectLater(
          client.getUserVideoStats(pubkey: testPubkey),
          throwsA(isA<FunnelcakeException>()),
        );
      });
    });

    group('getUserSounds', () {
      test('parses every sound with its usage count', () async {
        const validResponse =
            '''
[
  {"id": "sound-a", "pubkey": "$testPubkey", "title": "Test sound",
   "created_at": 1780000000, "usage_count": 12, "kind": 1063},
  {"id": "sound-b", "pubkey": "$testPubkey", "title": "Original sound",
   "created_at": 1780100000, "usage_count": 1}
]
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final sounds = await client.getUserSounds(pubkey: testPubkey);

        expect(
          sounds,
          equals([
            SoundStats(
              id: 'sound-a',
              pubkey: testPubkey,
              title: 'Test sound',
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                1780000000000,
                isUtc: true,
              ),
              usageCount: 12,
            ),
            SoundStats(
              id: 'sound-b',
              pubkey: testPubkey,
              title: 'Original sound',
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                1780100000000,
                isUtc: true,
              ),
              usageCount: 1,
            ),
          ]),
        );
      });

      test('requests the user sounds path with limit and offset', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getUserSounds(pubkey: testPubkey, limit: 100, offset: 20);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/sounds'));
        expect(uri.queryParameters, equals({'limit': '100', 'offset': '20'}));
      });

      test('omits offset on the first page', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getUserSounds(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters, equals({'limit': '50'}));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getUserSounds(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getUserSounds(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getUserSounds(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeApiException>().having(
              (e) => e.statusCode,
              'statusCode',
              500,
            ),
          ),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getUserSounds(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException when the body is not a list', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"error": "nope"}', 200));

        expect(
          () => client.getUserSounds(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch user sounds'),
            ),
          ),
        );
      });

      test('keeps the transport failure as the exception cause', () async {
        const failure = SocketException('Failed host lookup');
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw failure);

        expect(
          () => client.getUserSounds(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.cause,
              'cause',
              same(failure),
            ),
          ),
        );
      });
    });

    group('getFollowers', () {
      test('returns paginated pubkeys on success', () async {
        const validResponse = '''
{"followers": ["abc", "def"], "total": 50, "has_more": true}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getFollowers(pubkey: testPubkey);

        expect(result.pubkeys, equals(['abc', 'def']));
        expect(result.total, equals(50));
        expect(result.hasMore, isTrue);
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"followers": [], "total": 0}', 200),
        );

        await client.getFollowers(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/followers'));
        expect(uri.queryParameters['limit'], equals('100'));
      });

      test('sends the trimmed search query as q', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"followers": [], "total": 0}', 200),
        );

        await client.getFollowers(pubkey: testPubkey, query: '  ali  ');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        expect((captured.first as Uri).queryParameters['q'], equals('ali'));
      });

      test('omits q for a blank query', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"followers": [], "total": 0}', 200),
        );

        await client.getFollowers(pubkey: testPubkey, query: '   ');

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        expect(
          (captured.first as Uri).queryParameters.containsKey('q'),
          isFalse,
        );
      });

      test('includes offset when > 0', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"followers": [], "total": 0}', 200),
        );

        await client.getFollowers(pubkey: testPubkey, offset: 50);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.queryParameters['offset'], equals('50'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getFollowers(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getFollowers(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getFollowers(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getFollowers(pubkey: testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getFollowers(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      // Envelope shape tolerance (divine-funnelcake#238 / issue #3521)
      test('returns followers from legacy {followers} shape', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"followers": ["$testPubkey"], "total": 1, "has_more": false}',
            200,
          ),
        );

        final result = await client.getFollowers(pubkey: testPubkey);
        expect(result.pubkeys, hasLength(1));
        expect(result.hasMore, isFalse);
      });

      test(
        'returns followers from {data, pagination} envelope shape',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              '{"data": ["$testPubkey"], '
              '"pagination": {"has_more": true, "next_cursor": "50"}}',
              200,
            ),
          );

          final result = await client.getFollowers(pubkey: testPubkey);
          expect(result.pubkeys, hasLength(1));
          expect(result.pubkeys.first, equals(testPubkey));
          expect(result.hasMore, isTrue);
        },
      );
    });

    group('getFollowing', () {
      test('returns paginated pubkeys on success', () async {
        const validResponse = '''
{"following": ["xyz"], "total": 10, "has_more": false}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getFollowing(pubkey: testPubkey);

        expect(result.pubkeys, equals(['xyz']));
        expect(result.total, equals(10));
        expect(result.hasMore, isFalse);
      });

      test('constructs correct URL', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response('{"following": [], "total": 0}', 200),
        );

        await client.getFollowing(pubkey: testPubkey);

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/following'));
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getFollowing(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getFollowing(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getFollowing(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getFollowing(pubkey: testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getFollowing(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      // Envelope shape tolerance (divine-funnelcake#238 / issue #3521)
      test('returns following from legacy {following} shape', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async => http.Response(
            '{"following": ["$testPubkey"], "total": 1, "has_more": false}',
            200,
          ),
        );

        final result = await client.getFollowing(pubkey: testPubkey);
        expect(result.pubkeys, hasLength(1));
        expect(result.hasMore, isFalse);
      });

      test(
        'returns following from {data, pagination} envelope shape',
        () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer(
            (_) async => http.Response(
              '{"data": ["$testPubkey"], '
              '"pagination": {"has_more": true, "next_cursor": "100"}}',
              200,
            ),
          );

          final result = await client.getFollowing(pubkey: testPubkey);
          expect(result.pubkeys, hasLength(1));
          expect(result.pubkeys.first, equals(testPubkey));
          expect(result.hasMore, isTrue);
        },
      );
    });

    group('getRecommendations', () {
      const validResponse =
          '''
{
  "videos": [
    {
      "id": "rec123",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "rec-1",
      "title": "Recommended",
      "content": "",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/video.mp4",
      "reactions": 200,
      "comments": 20,
      "reposts": 10,
      "engagement_score": 230
    }
  ],
  "source": "personalized"
}
''';

      for (final variant in ['treatment', 'control']) {
        test('respects the $variant arm for Home placements', () async {
          final response = validResponse.replaceFirst(
            '"source"',
            '"runway_video_ids":["rec123"],"cold_start":true,'
                '"exploration_variant":"$variant","source"',
          );
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(response, 200));
          final result = await client.getRecommendations(pubkey: testPubkey);
          expect(
            result.videos.single.homePlacement,
            variant == 'treatment' ? (cold: true, runway: true) : null,
          );
        });
      }

      test('returns recommendations on success', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getRecommendations(pubkey: testPubkey);

        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('rec123'));
        expect(result.source, equals('personalized'));
        expect(result.isPersonalized, isTrue);
      });

      test('constructs correct URL with params', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async =>
              http.Response('{"videos": [], "source": "popular"}', 200),
        );

        await client.getRecommendations(
          pubkey: testPubkey,
          limit: 10,
          fallback: 'recent',
          category: 'comedy',
        );

        final captured = verify(
          () =>
              mockHttpClient.get(captureAny(), headers: any(named: 'headers')),
        ).captured;

        final uri = captured.first as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/recommendations'));
        expect(uri.queryParameters['limit'], equals('10'));
        expect(uri.queryParameters['fallback'], equals('recent'));
        expect(uri.queryParameters['category'], equals('comedy'));
      });

      test('sends recommendations cursor for paginated requests', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async =>
              http.Response('{"videos": [], "source": "popular"}', 200),
        );

        await client.getRecommendations(
          pubkey: testPubkey,
          cursor: 'rec-page-2',
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/recommendations'));
        expect(uri.queryParameters['cursor'], equals('rec-page-2'));
      });

      test('sends session seed when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async =>
              http.Response('{"videos": [], "source": "popular"}', 200),
        );

        await client.getRecommendations(
          pubkey: testPubkey,
          cursor: 'rec-page-2',
          seed: 'session-seed-1',
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/recommendations'));
        expect(uri.queryParameters['cursor'], equals('rec-page-2'));
        expect(uri.queryParameters['seed'], equals('session-seed-1'));
      });

      test('omits session seed when not provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async =>
              http.Response('{"videos": [], "source": "popular"}', 200),
        );

        await client.getRecommendations(pubkey: testPubkey);

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.queryParameters.containsKey('seed'), isFalse);
      });

      test('sends viewer language and country hints', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer(
          (_) async =>
              http.Response('{"videos": [], "source": "popular"}', 200),
        );

        await client.getRecommendations(
          pubkey: testPubkey,
          preferredLanguages: const ['pt'],
          viewerCountry: 'BR',
        );

        final uri =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.single
                as Uri;
        expect(uri.path, equals('/api/users/$testPubkey/recommendations'));
        expect(uri.queryParameters['preferred_languages'], equals('pt'));
        expect(uri.queryParameters['viewer_country'], equals('BR'));
      });

      test('defaults source to unknown when missing', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('{"videos": []}', 200));

        final result = await client.getRecommendations(pubkey: testPubkey);

        expect(result.source, equals('unknown'));
      });

      test('filters invalid videos', () async {
        const responseWithInvalid =
            '''
{
  "videos": [
    {"id": "", "pubkey": "$testPubkey", "created_at": 1700000000,
     "kind": 34236, "d_tag": "t", "title": "X", "thumbnail": "",
     "video_url": "https://example.com/v.mp4",
     "reactions": 0, "comments": 0, "reposts": 0,
     "engagement_score": 0}
  ],
  "source": "popular"
}
''';
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(responseWithInvalid, 200));

        final result = await client.getRecommendations(pubkey: testPubkey);

        expect(result.videos, isEmpty);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getRecommendations(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkey is empty', () {
        expect(
          () => client.getRecommendations(pubkey: ''),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkey cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeNotFoundException on 404', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Not found', 404));

        expect(
          () => client.getRecommendations(pubkey: testPubkey),
          throwsA(isA<FunnelcakeNotFoundException>()),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getRecommendations(pubkey: testPubkey),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getRecommendations(pubkey: testPubkey),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getRecommendations(pubkey: testPubkey),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch recommendations'),
            ),
          ),
        );
      });

      // Envelope shape tolerance (divine-funnelcake#238 / issue #3521)
      test('returns videos from legacy {videos} shape (pre-#238)', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getRecommendations(pubkey: testPubkey);
        expect(result.videos, hasLength(1));
        expect(result.videos.first.id, equals('rec123'));
        expect(result.source, equals('personalized'));
      });

      test(
        'returns videos from post-#238 {data, pagination} envelope shape',
        () async {
          const envelopeResponse =
              '''
{
  "data": [
    {
      "id": "rec-env-1",
      "pubkey": "$testPubkey",
      "created_at": 1700000000,
      "kind": 34236,
      "d_tag": "rec-env",
      "title": "Envelope Rec",
      "content": "",
      "thumbnail": "https://example.com/thumb.jpg",
      "video_url": "https://example.com/env.mp4",
      "reactions": 100,
      "comments": 10,
      "reposts": 5,
      "engagement_score": 115
    }
  ],
  "pagination": {"has_more": true, "next_cursor": "opaque-1"},
  "source": "personalized"
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelopeResponse, 200));

          final result = await client.getRecommendations(pubkey: testPubkey);
          expect(result.videos, hasLength(1));
          expect(result.videos.first.id, equals('rec-env-1'));
          expect(result.source, equals('personalized'));
          expect(result.hasMore, isTrue);
          expect(result.nextCursor, equals('opaque-1'));
        },
      );

      test('includes seed_video_id query param when provided', () async {
        Uri? capturedUri;
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((invocation) async {
          capturedUri = invocation.positionalArguments.first as Uri;
          return http.Response('{"videos":[],"source":"personalized"}', 200);
        });

        await client.getRecommendations(
          pubkey: testPubkey,
          seedVideoId: 'seed-vid-123',
        );

        expect(capturedUri?.queryParameters['seed_video_id'], 'seed-vid-123');
      });
    }); // end group('getRecommendations')

    group('getBulkProfiles', () {
      group('isOgDiviner', () {
        final cases = <String, Map<String, dynamic>>{
          'true': {'is_og_diviner': true},
          'false': {'is_og_diviner': false},
          'absent': {},
          'null': {'is_og_diviner': null},
          'string': {'is_og_diviner': 'true'},
          'number': {'is_og_diviner': 1},
          'object': {'is_og_diviner': <String, dynamic>{}},
          'list': {'is_og_diviner': <dynamic>[]},
        };
        for (final entry in cases.entries) {
          for (final hasProfile in [true, false]) {
            test('parses ${entry.key} with hasProfile=$hasProfile', () async {
              final body = jsonEncode({
                'users': [
                  {
                    'pubkey': 'synthetic-pubkey',
                    ...entry.value,
                    'profile': hasProfile ? {'name': 'test'} : null,
                  },
                ],
              });
              when(
                () => mockHttpClient.post(
                  any(),
                  headers: any(named: 'headers'),
                  body: any(named: 'body'),
                ),
              ).thenAnswer((_) async => http.Response(body, 200));

              final response = await client.getBulkProfiles([
                'synthetic-pubkey',
              ]);
              final result = response.profiles['synthetic-pubkey'];

              expect(
                result,
                hasProfile
                    ? isA<UserProfileFound>()
                    : isA<UserProfileNotPublished>(),
              );
              final value = entry.value['is_og_diviner'];
              expect(result!.isOgDiviner, value is bool ? value : null);
            });
          }
        }

        test('vanished suppresses a positive wire flag', () async {
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer(
            (_) async => http.Response(
              jsonEncode({
                'users': [
                  {
                    'pubkey': 'synthetic-pubkey',
                    'profile': null,
                    'has_vanish_request': true,
                    'is_og_diviner': true,
                  },
                ],
              }),
              200,
            ),
          );

          final response = await client.getBulkProfiles(['synthetic-pubkey']);
          final result = response.profiles['synthetic-pubkey'];

          expect(result, isA<UserProfileVanished>());
          expect(result!.isOgDiviner, isFalse);
        });
      });

      test('returns profiles on success', () async {
        const validResponse = '''
{
  "users": [
    {
      "pubkey": "pub1",
      "profile": {"name": "Alice", "display_name": "Alice A"}
    },
    {
      "pubkey": "pub2",
      "profile": {"name": "Bob"}
    }
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getBulkProfiles(['pub1', 'pub2']);

        expect(result.profiles, hasLength(2));
        expect(result.profiles['pub1'], isA<UserProfileFound>());
        expect(
          (result.profiles['pub1']! as UserProfileFound).profile.name,
          equals('Alice'),
        );
        expect(result.profiles['pub2'], isA<UserProfileFound>());
        expect(
          (result.profiles['pub2']! as UserProfileFound).profile.name,
          equals('Bob'),
        );
      });

      test('sends correct POST body', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response('{"users": []}', 200));

        await client.getBulkProfiles(['pub1', 'pub2']);

        final captured = verify(
          () => mockHttpClient.post(
            captureAny(),
            headers: any(named: 'headers'),
            body: captureAny(named: 'body'),
          ),
        ).captured;

        final uri = captured[0] as Uri;
        expect(uri.path, equals('/api/users/bulk'));

        final body = captured[1] as String;
        expect(body, contains('"pubkeys"'));
        expect(body, contains('pub1'));
      });

      test('filters out entries without pubkey', () async {
        const responseWithInvalid = '''
{
  "users": [
    {"pubkey": "", "profile": {"name": "No Key"}},
    {"pubkey": "pub1", "profile": {"name": "Valid"}}
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(responseWithInvalid, 200));

        final result = await client.getBulkProfiles(['pub1']);

        expect(result.profiles, hasLength(1));
        expect(result.profiles['pub1'], isA<UserProfileFound>());
        expect(
          (result.profiles['pub1']! as UserProfileFound).profile.name,
          equals('Valid'),
        );
      });

      test(
        'returns UserProfileNotPublished for users with null profile',
        () async {
          const response = '''
{
  "users": [
    {"pubkey": "pub1", "profile": null},
    {"pubkey": "pub2", "profile": {"name": "Valid"}}
  ]
}
''';
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) async => http.Response(response, 200));

          final result = await client.getBulkProfiles(['pub1', 'pub2']);

          expect(result.profiles, hasLength(2));
          expect(result.profiles['pub1'], isA<UserProfileNotPublished>());
          expect(result.profiles['pub2'], isA<UserProfileFound>());
          expect(
            (result.profiles['pub2']! as UserProfileFound).profile.name,
            equals('Valid'),
          );
        },
      );

      test(
        'returns UserProfileVanished for has_vanish_request with null profile',
        () async {
          const response = '''
{
  "users": [
    {"pubkey": "pub1", "has_vanish_request": true, "profile": null}
  ]
}
''';
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) async => http.Response(response, 200));

          final result = await client.getBulkProfiles(['pub1']);

          expect(result.profiles, hasLength(1));
          expect(result.profiles['pub1'], isA<UserProfileVanished>());
        },
      );

      test('returns UserProfileFound for has_vanish_request with populated '
          'profile', () async {
        const response = '''
{
  "users": [
    {
      "pubkey": "pub1",
      "has_vanish_request": true,
      "profile": {"name": "Restored", "display_name": "Restored User"}
    }
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(response, 200));

        final result = await client.getBulkProfiles(['pub1']);

        expect(result.profiles, hasLength(1));
        expect(result.profiles['pub1'], isA<UserProfileFound>());
        expect(
          (result.profiles['pub1']! as UserProfileFound).profile.name,
          equals('Restored'),
        );
      });

      test(
        'returns UserProfileNotPublished for users with all-null profile',
        () async {
          const response = '''
{
  "users": [
    {
      "pubkey": "pub1",
      "profile": {"name": null, "display_name": null, "about": null}
    }
  ]
}
''';
          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((_) async => http.Response(response, 200));

          final result = await client.getBulkProfiles(['pub1']);

          expect(result.profiles, hasLength(1));
          expect(result.profiles['pub1'], isA<UserProfileNotPublished>());
        },
      );

      test('a vanish request with no profile is vanished', () async {
        // The bulk handler strips a *pending* request upstream, so the only
        // way the flag reaches this parser is a completed vanish that has
        // post-boundary activity but no republished Kind 0.
        const response = '''
{
  "users": [
    {"pubkey": "pub1", "has_vanish_request": true, "profile": null},
    {"pubkey": "pub2", "profile": {"name": "Valid"}}
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(response, 200));

        final result = await client.getBulkProfiles(['pub1', 'pub2']);

        expect(result.profiles['pub1'], isA<UserProfileVanished>());
        expect(result.profiles['pub2'], isA<UserProfileFound>());
      });

      test('a vanish request alongside a served profile is live', () async {
        // Same reconciliation as getUserProfile: the flag is historical, so a
        // republished account still carries it and must not be hidden.
        const response = '''
{
  "users": [
    {
      "pubkey": "pub1",
      "has_vanish_request": true,
      "profile": {"name": "Republished"}
    }
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(response, 200));

        final result = await client.getBulkProfiles(['pub1']);

        expect(result.profiles['pub1'], isA<UserProfileFound>());
        expect(
          (result.profiles['pub1']! as UserProfileFound).profile.name,
          equals('Republished'),
        );
      });

      test('sends correct headers for POST', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response('{"users": []}', 200));

        await client.getBulkProfiles(['pub1']);

        final captured = verify(
          () => mockHttpClient.post(
            any(),
            headers: captureAny(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).captured;
        final headers = captured.whereType<Map<String, String>>().first;
        expect(headers['Content-Type'], 'application/json');
        expect(
          headers['User-Agent'],
          matches(RegExp(r'^Divine-Mobile/\S+ \(\w[\w.]*\)$')),
        );
        expect(headers['User-Agent'], isNot('OpenVine-Mobile/1.0'));
        expect(
          headers['X-Divine-Platform'],
          matches(RegExp(r'^[a-z][a-z0-9_]*$')),
        );
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getBulkProfiles(['pub1']),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when pubkeys list is empty', () {
        expect(
          () => client.getBulkProfiles([]),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Pubkeys list cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getBulkProfiles(['pub1']),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getBulkProfiles(['pub1']),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getBulkProfiles(['pub1']),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch bulk profiles'),
            ),
          ),
        );
      });

      test(
        'sends a single POST request at maxProfilesPerBulkRequest',
        () async {
          final pubkeys = List.generate(
            FunnelcakeApiClient.maxProfilesPerBulkRequest,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final requestSizes = <int>[];

          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((invocation) async {
            final decoded =
                jsonDecode(invocation.namedArguments[#body] as String)
                    as Map<String, dynamic>;
            final batch = (decoded['pubkeys'] as List).cast<String>();
            requestSizes.add(batch.length);
            return http.Response(
              jsonEncode({
                'users': [
                  for (final pk in batch)
                    {
                      'pubkey': pk,
                      'profile': {'name': 'User $pk'},
                    },
                ],
              }),
              200,
            );
          });

          final result = await client.getBulkProfiles(pubkeys);

          expect(requestSizes, [FunnelcakeApiClient.maxProfilesPerBulkRequest]);
          expect(result.profiles, hasLength(pubkeys.length));
        },
      );

      test(
        'splits pubkeys at maxProfilesPerBulkRequest + 1 into two requests',
        () async {
          final pubkeys = List.generate(
            FunnelcakeApiClient.maxProfilesPerBulkRequest + 1,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final requestSizes = <int>[];

          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((invocation) async {
            final body =
                jsonDecode(invocation.namedArguments[#body] as String)
                    as Map<String, dynamic>;
            final batch = (body['pubkeys'] as List<dynamic>).cast<String>();
            requestSizes.add(batch.length);
            return http.Response(
              jsonEncode({
                'users': [
                  for (final pk in batch)
                    {
                      'pubkey': pk,
                      'profile': {'name': 'user_$pk'},
                    },
                ],
              }),
              200,
            );
          });

          final result = await client.getBulkProfiles(pubkeys);

          expect(requestSizes, [
            FunnelcakeApiClient.maxProfilesPerBulkRequest,
            1,
          ]);
          expect(result.profiles, hasLength(pubkeys.length));
        },
      );

      test(
        'keeps a later chunk from overwriting a pubkey it did not request',
        () async {
          final pubkeys = List.generate(
            FunnelcakeApiClient.maxProfilesPerBulkRequest + 1,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final erased = pubkeys.first;

          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((invocation) async {
            final body =
                jsonDecode(invocation.namedArguments[#body] as String)
                    as Map<String, dynamic>;
            final batch = (body['pubkeys'] as List<dynamic>).cast<String>();
            final firstChunk = batch.contains(erased);
            return http.Response(
              jsonEncode({
                'users': [
                  for (final pk in batch)
                    if (pk == erased)
                      {
                        'pubkey': pk,
                        'profile': null,
                        'has_vanish_request': true,
                      }
                    else
                      {
                        'pubkey': pk,
                        'profile': {'name': 'user_$pk'},
                      },
                  // The second chunk also answers for a pubkey that only the
                  // first chunk asked about.
                  if (!firstChunk)
                    {
                      'pubkey': erased,
                      'profile': {'name': 'stale'},
                    },
                ],
              }),
              200,
            );
          });

          final result = await client.getBulkProfiles(pubkeys);

          expect(result.profiles[erased], isA<UserProfileVanished>());
          expect(result.profiles, hasLength(pubkeys.length));
        },
      );

      test(
        'chunks pubkeys exceeding maxProfilesPerBulkRequest and merges '
        'responses',
        () async {
          final pubkeys = List.generate(
            250,
            (i) => i.toRadixString(16).padLeft(64, '0'),
          );
          final requestBatches = <List<String>>[];

          when(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          ).thenAnswer((invocation) async {
            final decoded =
                jsonDecode(invocation.namedArguments[#body] as String)
                    as Map<String, dynamic>;
            final batch = (decoded['pubkeys'] as List).cast<String>();
            requestBatches.add(batch);
            return http.Response(
              jsonEncode({
                'users': [
                  for (final pk in batch)
                    {
                      'pubkey': pk,
                      'profile': {'name': 'User $pk'},
                    },
                ],
              }),
              200,
            );
          });

          final result = await client.getBulkProfiles(pubkeys);

          expect(requestBatches.map((b) => b.length).toList(), [100, 100, 50]);
          expect(result.profiles, hasLength(250));
          for (final pk in pubkeys) {
            expect(result.profiles[pk], isA<UserProfileFound>());
          }
        },
      );

      test('deduplicates pubkeys before chunking', () async {
        final unique = List.generate(
          75,
          (i) => i.toRadixString(16).padLeft(64, '0'),
        );
        final duplicated = [...unique, ...unique];
        final requestBatches = <List<String>>[];

        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          final decoded =
              jsonDecode(invocation.namedArguments[#body] as String)
                  as Map<String, dynamic>;
          final batch = (decoded['pubkeys'] as List).cast<String>();
          requestBatches.add(batch);
          return http.Response(
            jsonEncode({
              'users': [
                for (final pk in batch)
                  {
                    'pubkey': pk,
                    'profile': {'name': 'User $pk'},
                  },
              ],
            }),
            200,
          );
        });

        final result = await client.getBulkProfiles(duplicated);

        expect(requestBatches, hasLength(1));
        expect(requestBatches.single, equals(unique));
        expect(result.profiles, hasLength(75));
      });

      test('accepts canonical rows for mixed-case duplicate pubkeys', () async {
        final canonical = 'a' * 64;
        final requests = <List<String>>[];
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          final body =
              jsonDecode(invocation.namedArguments[#body] as String)
                  as Map<String, dynamic>;
          requests.add((body['pubkeys'] as List).cast<String>());
          return http.Response(
            jsonEncode({
              'users': [
                {
                  'pubkey': canonical,
                  'profile': {'name': 'Creator'},
                },
              ],
            }),
            200,
          );
        });

        final result = await client.getBulkProfiles([
          canonical.toUpperCase(),
          canonical,
        ]);

        expect(
          requests,
          equals([
            [canonical],
          ]),
        );
        expect(result.profiles[canonical], isA<UserProfileFound>());
      });

      test('bounds concurrent chunk requests for large batches', () async {
        final pubkeys = List.generate(
          500,
          (i) => i.toRadixString(16).padLeft(64, '0'),
        );
        var inFlight = 0;
        var peakInFlight = 0;
        final requestSizes = <int>[];

        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          inFlight++;
          if (inFlight > peakInFlight) peakInFlight = inFlight;
          await Future<void>.microtask(() {});
          final decoded =
              jsonDecode(invocation.namedArguments[#body] as String)
                  as Map<String, dynamic>;
          final batch = (decoded['pubkeys'] as List).cast<String>();
          requestSizes.add(batch.length);
          inFlight--;
          return http.Response(
            jsonEncode({
              'users': [
                for (final pk in batch)
                  {
                    'pubkey': pk,
                    'profile': {'name': 'User $pk'},
                  },
              ],
            }),
            200,
          );
        });

        final result = await client.getBulkProfiles(pubkeys);

        expect(requestSizes, [100, 100, 100, 100, 100]);
        expect(peakInFlight, equals(4));
        expect(result.profiles, hasLength(500));
      });

      test('propagates exception when any chunk fails', () async {
        final pubkeys = List.generate(
          250,
          (i) => i.toRadixString(16).padLeft(64, '0'),
        );
        var callCount = 0;

        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((invocation) async {
          callCount++;
          if (callCount == 2) {
            return http.Response('Internal Server Error', 500);
          }
          final decoded =
              jsonDecode(invocation.namedArguments[#body] as String)
                  as Map<String, dynamic>;
          final batch = (decoded['pubkeys'] as List).cast<String>();
          return http.Response(
            jsonEncode({
              'users': [
                for (final pk in batch)
                  {
                    'pubkey': pk,
                    'profile': {'name': 'User $pk'},
                  },
              ],
            }),
            200,
          );
        });

        await expectLater(
          () => client.getBulkProfiles(pubkeys),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });
    });

    group('getVideosByIds', () {
      final verifiedId = 'a' * 64;
      final uncheckedId = 'b' * 64;

      void stubPost(http.Response response) {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => response);
      }

      test('returns each row with its archive verdict', () async {
        stubPost(
          http.Response(
            jsonEncode({
              'videos': [
                {
                  'id': verifiedId,
                  'pubkey': 'c' * 64,
                  'created_at': 1458771798,
                  'kind': 34236,
                  'd_tag': 'vine-1',
                  'verified_archive': true,
                  'archive_provenance_available': true,
                },
                {
                  'id': uncheckedId,
                  'pubkey': 'c' * 64,
                  'created_at': 1772932336,
                  'kind': 34236,
                  'd_tag': 'vine-2',
                  'verified_archive': false,
                  'archive_provenance_available': false,
                },
              ],
              'missing': ['d' * 64],
            }),
            200,
          ),
        );

        final rows = await client.getVideosByIds([
          verifiedId,
          uncheckedId,
          'd' * 64,
        ]);

        expect(rows.map((row) => row.id), [verifiedId, uncheckedId]);
        expect(rows.first.isVerifiedArchive, isTrue);
        expect(rows.last.isArchiveVerificationUnknown, isTrue);
      });

      test('asks for exact coordinates in a single bulk request', () async {
        stubPost(http.Response('{"videos":[]}', 200));
        await client.getVideosByCoordinates([
          const AId(kind: 34235, pubkey: testPubkey, dTag: 'series:one'),
        ]);
        final captured = verify(
          () => mockHttpClient.post(
            captureAny(),
            headers: any(named: 'headers'),
            body: captureAny(named: 'body'),
          ),
        ).captured;
        expect((captured.first as Uri).path, '/api/videos/bulk');
        expect(jsonDecode(captured.last as String), {
          'coordinates': [
            {'kind': 34235, 'pubkey': testPubkey, 'd_tag': 'series:one'},
          ],
        });
      });

      test(
        'rejects an empty or oversized coordinate batch before HTTP',
        () async {
          const address = AId(kind: 34235, pubkey: testPubkey, dTag: 'clip');
          for (final batch in [<AId>[], List.filled(101, address)]) {
            await expectLater(
              client.getVideosByCoordinates(batch),
              throwsA(isA<FunnelcakeException>()),
            );
            verifyNever(
              () => mockHttpClient.post(
                any(),
                headers: any(named: 'headers'),
                body: any(named: 'body'),
              ),
            );
          }
        },
      );

      test('requires a configured endpoint for coordinates', () {
        final offline = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );
        addTearDown(offline.dispose);
        expect(
          () => offline.getVideosByCoordinates([]),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
      });

      test('asks the bulk videos endpoint for the ids', () async {
        stubPost(http.Response('{"videos": []}', 200));

        await client.getVideosByIds([verifiedId]);

        final captured = verify(
          () => mockHttpClient.post(
            captureAny(),
            headers: any(named: 'headers'),
            body: captureAny(named: 'body'),
          ),
        ).captured;
        expect((captured[0] as Uri).path, equals('/api/videos/bulk'));
        expect(
          jsonDecode(captured[1] as String),
          equals({
            'event_ids': [verifiedId],
          }),
        );
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );
        addTearDown(emptyClient.dispose);

        expect(
          () => emptyClient.getVideosByIds([verifiedId]),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );
      });

      test('throws FunnelcakeException for an empty list', () {
        expect(
          () => client.getVideosByIds([]),
          throwsA(isA<FunnelcakeException>()),
        );
        verifyNever(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        );
      });

      test(
        'throws FunnelcakeException for more ids than one request takes',
        () {
          expect(
            () => client.getVideosByIds(
              List.generate(
                FunnelcakeApiClient.maxVideosPerBulkRequest + 1,
                (index) => index.toRadixString(16).padLeft(64, '0'),
              ),
            ),
            throwsA(isA<FunnelcakeException>()),
          );
          verifyNever(
            () => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            ),
          );
        },
      );

      test('throws FunnelcakeApiException on error status codes', () async {
        stubPost(http.Response('Internal Server Error', 500));

        await expectLater(
          client.getVideosByIds([verifiedId]),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        await expectLater(
          client.getVideosByIds([verifiedId]),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on a malformed body', () async {
        stubPost(http.Response('not json', 200));

        await expectLater(
          client.getVideosByIds([verifiedId]),
          throwsA(isA<FunnelcakeException>()),
        );
      });
    });

    group('getBulkVideoStats', () {
      test('returns stats from list format response', () async {
        const validResponse = '''
{
  "stats": [
    {"event_id": "ev1", "reactions": 10, "comments": 5, "reposts": 2},
    {"event_id": "ev2", "reactions": 20, "comments": 10, "reposts": 4}
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(validResponse, 200));

        final result = await client.getBulkVideoStats(['ev1', 'ev2']);

        expect(result.stats, hasLength(2));
        expect(result.stats['ev1']?.reactions, equals(10));
        expect(result.stats['ev2']?.reactions, equals(20));
      });

      test('returns stats from map format response', () async {
        const mapResponse = '''
{
  "stats": {
    "ev1": {"reactions": 10, "comments": 5, "reposts": 2},
    "ev2": {"reactions": 20, "comments": 10, "reposts": 4}
  }
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(mapResponse, 200));

        final result = await client.getBulkVideoStats(['ev1', 'ev2']);

        expect(result.stats, hasLength(2));
        expect(result.stats['ev1']?.reactions, equals(10));
      });

      test('sends correct POST body', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response('{"stats": []}', 200));

        await client.getBulkVideoStats(['ev1', 'ev2']);

        final captured = verify(
          () => mockHttpClient.post(
            captureAny(),
            headers: any(named: 'headers'),
            body: captureAny(named: 'body'),
          ),
        ).captured;

        final uri = captured[0] as Uri;
        expect(uri.path, equals('/api/videos/stats/bulk'));

        final body = captured[1] as String;
        expect(body, contains('"event_ids"'));
        expect(body, contains('ev1'));
      });

      test('filters out entries with empty event ID', () async {
        const responseWithEmpty = '''
{
  "stats": [
    {"event_id": "", "reactions": 10, "comments": 5, "reposts": 2},
    {"event_id": "ev1", "reactions": 20, "comments": 10, "reposts": 4}
  ]
}
''';
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response(responseWithEmpty, 200));

        final result = await client.getBulkVideoStats(['ev1']);

        expect(result.stats, hasLength(1));
        expect(result.stats.containsKey('ev1'), isTrue);
      });

      test('throws FunnelcakeNotConfiguredException when not available', () {
        final emptyClient = FunnelcakeApiClient(
          baseUrl: '',
          httpClient: mockHttpClient,
        );

        expect(
          () => emptyClient.getBulkVideoStats(['ev1']),
          throwsA(isA<FunnelcakeNotConfiguredException>()),
        );

        emptyClient.dispose();
      });

      test('throws FunnelcakeException when eventIds list is empty', () {
        expect(
          () => client.getBulkVideoStats([]),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Event IDs list cannot be empty'),
            ),
          ),
        );
      });

      test('throws FunnelcakeApiException on error status codes', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => http.Response('Internal Server Error', 500));

        expect(
          () => client.getBulkVideoStats(['ev1']),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getBulkVideoStats(['ev1']),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });

      test('throws FunnelcakeException on network error', () async {
        when(
          () => mockHttpClient.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          ),
        ).thenThrow(Exception('Network error'));

        expect(
          () => client.getBulkVideoStats(['ev1']),
          throwsA(
            isA<FunnelcakeException>().having(
              (e) => e.message,
              'message',
              contains('Failed to fetch bulk video stats'),
            ),
          ),
        );
      });
    });

    group('dispose', () {
      test('does not close externally provided httpClient', () {
        client.dispose();

        verifyNever(() => mockHttpClient.close());
      });

      test('closes internally created httpClient', () {
        // Create client without providing httpClient
        final internalClient = FunnelcakeApiClient(baseUrl: testBaseUrl);
        // We can't verify the internal client is closed, but we can verify
        // the method doesn't throw
        expect(internalClient.dispose, returnsNormally);
      });
    });

    group('getCategories', () {
      const validResponseBody = '''
[
  {"name": "music", "video_count": 1500},
  {"name": "comedy", "video_count": 900}
]
''';

      test('returns categories on success', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final categories = await client.getCategories();

        expect(categories, hasLength(2));
        expect(categories[0], isA<VideoCategory>());
        expect(categories[0].name, equals('music'));
        expect(categories[0].videoCount, equals(1500));
        expect(categories[1].name, equals('comedy'));
      });

      test('includes query parameter when provided', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        await client.getCategories(query: 'mus');

        final captured =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;

        expect(captured.queryParameters['q'], equals('mus'));
      });

      test(
        'throws FunnelcakeNotConfiguredException when unavailable',
        () async {
          final emptyClient = FunnelcakeApiClient(
            baseUrl: '',
            httpClient: mockHttpClient,
          );

          expect(
            emptyClient.getCategories,
            throwsA(isA<FunnelcakeNotConfiguredException>()),
          );

          emptyClient.dispose();
        },
      );

      test('throws FunnelcakeApiException on non-200 response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Server error', 500));

        expect(
          () => client.getCategories(),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });

      test('throws FunnelcakeTimeoutException on timeout', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => throw TimeoutException('Request timed out'));

        expect(
          () => client.getCategories(),
          throwsA(isA<FunnelcakeTimeoutException>()),
        );
      });
    });

    group('getVideosByCategory', () {
      const validResponseBody =
          '''
[
  {
    "id": "cat_video_1",
    "pubkey": "$testPubkey",
    "created_at": 1700000000,
    "kind": 34236,
    "d_tag": "cat_video_1",
    "title": "Music Video",
    "thumbnail": "https://example.com/thumb.jpg",
    "video_url": "https://example.com/video.mp4",
    "reactions": 10,
    "comments": 5,
    "reposts": 2,
    "engagement_score": 17
  }
]
''';

      test('returns videos on success', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response(validResponseBody, 200));

        final videos = await client.getVideosByCategory(category: 'music');

        expect(videos, hasLength(1));
        expect(videos.first.title, equals('Music Video'));
      });

      test('includes category and sort in query params', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('[]', 200));

        await client.getVideosByCategory(category: 'Music', sort: 'loops');

        final captured =
            verify(
                  () => mockHttpClient.get(
                    captureAny(),
                    headers: any(named: 'headers'),
                  ),
                ).captured.first
                as Uri;

        expect(captured.queryParameters['category'], equals('music'));
        expect(captured.queryParameters['sort'], equals('loops'));
      });

      test('throws FunnelcakeException when category is empty', () async {
        expect(
          () => client.getVideosByCategory(category: ''),
          throwsA(isA<FunnelcakeException>()),
        );
      });

      test(
        'throws FunnelcakeNotConfiguredException when unavailable',
        () async {
          final emptyClient = FunnelcakeApiClient(
            baseUrl: '',
            httpClient: mockHttpClient,
          );

          expect(
            () => emptyClient.getVideosByCategory(category: 'music'),
            throwsA(isA<FunnelcakeNotConfiguredException>()),
          );

          emptyClient.dispose();
        },
      );

      test('throws FunnelcakeApiException on non-200 response', () async {
        when(
          () => mockHttpClient.get(any(), headers: any(named: 'headers')),
        ).thenAnswer((_) async => http.Response('Error', 500));

        expect(
          () => client.getVideosByCategory(category: 'music'),
          throwsA(isA<FunnelcakeApiException>()),
        );
      });
    });
    // -------------------------------------------------------------------------
    // Envelope shape tolerance tests (divine-funnelcake#238 / issue #3521)
    //
    // Each representative parser must handle BOTH the legacy raw-array shape
    // (current production) AND the new {data, pagination} envelope shape
    // (post-flag-flip) without throwing or returning empty.
    // -------------------------------------------------------------------------

    group('envelope shape tolerance', () {
      const videoJson =
          '''
{
  "id": "envvideo01",
  "pubkey": "$testPubkey",
  "created_at": 1700000000,
  "kind": 34236,
  "d_tag": "env-video",
  "title": "Envelope Video",
  "content": "Test",
  "thumbnail": "https://example.com/thumb.jpg",
  "video_url": "https://example.com/video.mp4",
  "reactions": 10,
  "comments": 2,
  "reposts": 1,
  "engagement_score": 13
}
''';

      group('_unwrapListResponse via getTrendingVideos', () {
        test('raw-array shape returns items correctly', () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[$videoJson]', 200));

          final videos = await client.getTrendingVideos();
          expect(videos, hasLength(1));
          expect(videos.first.id, equals('envvideo01'));
        });

        test(
          '{data, pagination} envelope shape returns items correctly',
          () async {
            const envelope =
                '''
{
  "data": [$videoJson],
  "pagination": {
    "has_more": true,
    "next_cursor": "1699999999"
  }
}
''';
            when(
              () => mockHttpClient.get(any(), headers: any(named: 'headers')),
            ).thenAnswer((_) async => http.Response(envelope, 200));

            final videos = await client.getTrendingVideos();
            expect(videos, hasLength(1));
            expect(videos.first.id, equals('envvideo01'));
          },
        );

        test(
          'envelope with next_offset instead of next_cursor returns items',
          () async {
            const envelope =
                '''
{
  "data": [$videoJson],
  "pagination": {
    "has_more": true,
    "next_offset": 50
  }
}
''';
            when(
              () => mockHttpClient.get(any(), headers: any(named: 'headers')),
            ).thenAnswer((_) async => http.Response(envelope, 200));

            final videos = await client.getTrendingVideos();
            expect(videos, hasLength(1));
          },
        );

        test(
          'unrecognised shape returns empty list without throwing',
          () async {
            when(
              () => mockHttpClient.get(any(), headers: any(named: 'headers')),
            ).thenAnswer(
              (_) async => http.Response('{"unexpected": "shape"}', 200),
            );

            final videos = await client.getTrendingVideos();
            expect(videos, isEmpty);
          },
        );

        test(
          'unrecognised shape logs a warning while staying non-throwing',
          () async {
            final originalLogger = FunnelcakeApiClient.warningLogger;
            addTearDown(
              () => FunnelcakeApiClient.warningLogger = originalLogger,
            );

            final warnings = <String>[];
            FunnelcakeApiClient.warningLogger = warnings.add;

            when(
              () => mockHttpClient.get(any(), headers: any(named: 'headers')),
            ).thenAnswer(
              (_) async => http.Response('{"unexpected": "shape"}', 200),
            );

            // Behavior contract: still returns empty, never throws.
            final videos = await client.getTrendingVideos();
            expect(videos, isEmpty);

            // Observability contract: the regression is surfaced exactly once
            // with a non-sensitive shape description (counts, not body/keys).
            expect(warnings, hasLength(1));
            expect(
              warnings.single,
              allOf(
                contains('Unrecognised funnelcake list response shape'),
                contains(
                  'Map(keyCount: 1, structuralKeys: [], unknownKeyCount: 1)',
                ),
                isNot(contains('unexpected')),
              ),
            );
          },
        );
      });

      group('searchVideos envelope shape', () {
        test('envelope returns videos, uses length for totalCount', () async {
          const envelope =
              '''
{
  "data": [$videoJson],
  "pagination": {
    "has_more": false,
    "next_cursor": null
  }
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelope, 200));

          final result = await client.searchVideos(query: 'test');
          expect(result.videos, hasLength(1));
          // X-Total-Count header is absent; fallback to videos.length.
          expect(result.totalCount, equals(1));
        });

        test('raw-array shape still returns videos', () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[$videoJson]', 200));

          final result = await client.searchVideos(query: 'test');
          expect(result.videos, hasLength(1));
        });
      });

      group('fetchTrendingHashtags envelope shape', () {
        const hashtagJson = '''{"tag": "funny", "count": 42}''';

        test('{data, pagination} envelope returns hashtags', () async {
          const envelope =
              '''
{
  "data": [$hashtagJson],
  "pagination": {"has_more": false, "next_cursor": null}
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelope, 200));

          final hashtags = await client.fetchTrendingHashtags();
          expect(hashtags, hasLength(1));
          expect(hashtags.first.tag, equals('funny'));
        });

        test('raw-array shape returns hashtags', () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[$hashtagJson]', 200));

          final hashtags = await client.fetchTrendingHashtags();
          expect(hashtags, hasLength(1));
          expect(hashtags.first.tag, equals('funny'));
        });
      });

      group('searchProfiles envelope shape', () {
        const profileJson =
            '''
{
  "pubkey": "$testPubkey",
  "name": "Alice",
  "display_name": "Alice",
  "about": "",
  "picture": "",
  "nip05": "",
  "follower_count": 0,
  "following_count": 0,
  "video_count": 1
}
''';

        test('{data, pagination} envelope returns profiles', () async {
          const envelope =
              '''
{
  "data": [$profileJson],
  "pagination": {"has_more": false, "next_cursor": null}
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelope, 200));

          final profiles = await client.searchProfiles(query: 'alice');
          expect(profiles, hasLength(1));
          expect(profiles.first.pubkey, equals(testPubkey));
        });

        test('raw-array shape returns profiles', () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[$profileJson]', 200));

          final profiles = await client.searchProfiles(query: 'alice');
          expect(profiles, hasLength(1));
        });
      });

      group('getCategories envelope shape', () {
        const categoryJson =
            '{"name": "comedy", "display_name": "Comedy", "video_count": 100}';

        test('{data, pagination} envelope returns categories', () async {
          const envelope =
              '''
{
  "data": [$categoryJson],
  "pagination": {"has_more": false, "next_cursor": null}
}
''';
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response(envelope, 200));

          final categories = await client.getCategories();
          expect(categories, hasLength(1));
          expect(categories.first.name, equals('comedy'));
        });

        test('raw-array shape returns categories', () async {
          when(
            () => mockHttpClient.get(any(), headers: any(named: 'headers')),
          ).thenAnswer((_) async => http.Response('[$categoryJson]', 200));

          final categories = await client.getCategories();
          expect(categories, hasLength(1));
        });
      }); // end group('getCategories envelope shape')
    }); // end group('envelope shape tolerance')
  }); // end group('FunnelcakeApiClient')

  group('Exceptions', () {
    test('FunnelcakeException has correct toString', () {
      const exception = FunnelcakeException('Test error');
      expect(exception.toString(), equals('FunnelcakeException: Test error'));
    });

    test('FunnelcakeException preserves wrapped cause', () {
      const cause = FormatException('bad response');
      const exception = FunnelcakeException('Test error', cause: cause);

      expect(exception.cause, same(cause));
      expect(
        exception.toString(),
        equals(
          'FunnelcakeException: Test error '
          '(cause: FormatException: bad response)',
        ),
      );
    });

    test('FunnelcakeNotConfiguredException has correct message', () {
      const exception = FunnelcakeNotConfiguredException();
      expect(exception.message, equals('Funnelcake API not configured'));
    });

    test('FunnelcakeApiException includes status code', () {
      const exception = FunnelcakeApiException(
        message: 'Test error',
        statusCode: 500,
        url: 'https://example.com',
      );
      expect(exception.statusCode, equals(500));
      expect(exception.url, equals('https://example.com'));
      expect(
        exception.toString(),
        equals(
          'FunnelcakeApiException: Test error '
          '(status: 500, url: https://example.com)',
        ),
      );
    });

    test('FunnelcakeNotFoundException has correct resource message', () {
      final exception = FunnelcakeNotFoundException(
        resource: 'Video',
        url: 'https://example.com',
      );
      expect(exception.message, equals('Video not found'));
      expect(exception.statusCode, equals(404));
    });

    test('FunnelcakeTimeoutException includes URL when provided', () {
      const exceptionWithUrl = FunnelcakeTimeoutException(
        'https://example.com',
      );
      expect(
        exceptionWithUrl.message,
        equals('Request timed out for https://example.com'),
      );

      const exceptionWithoutUrl = FunnelcakeTimeoutException();
      expect(exceptionWithoutUrl.message, equals('Request timed out'));
    });
  }); // end group('Exceptions')
} // end main
