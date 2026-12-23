// ABOUTME: Exercises creator analytics paging through the real HTTP parser.
// ABOUTME: Covers legacy arrays and server-provided pagination metadata.

import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openvine/features/creator_analytics/creator_analytics_repository.dart';

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const int _pageSize = FunnelcakeCreatorAnalyticsRepository.authorVideosPageSize;

Map<String, Object> _row(int index) => {
  'id': 'video-$index',
  'pubkey': _pubkey,
  'kind': 34236,
  'created_at': 1739350000 - index,
  'video_url': 'https://example.com/$index.mp4',
  'views': 2,
};

http.Response _page(List<Map<String, Object>> rows, {required bool hasMore}) =>
    http.Response(
      jsonEncode({
        'data': rows,
        'pagination': {'has_more': hasMore},
      }),
      200,
    );

Future<CreatorAnalyticsSnapshot> _load(
  http.Response Function(String sort, int offset) page,
) {
  final client = FunnelcakeApiClient(
    baseUrl: 'https://example.com',
    retryBaseDelay: Duration.zero,
    httpClient: MockClient((request) async {
      final uri = request.url;
      if (uri.path == '/api/videos/stats/bulk') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'stats': {
              for (final id in body['event_ids'] as List<dynamic>)
                id: {'views': 2, 'unique_viewers': 1},
            },
          }),
          200,
        );
      }
      if (uri.path == '/api/v2/videos/by-authors') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['authors'], [_pubkey]);
        expect(body['limit'], _pageSize);
        return page(body['sort'] as String, body['offset'] as int);
      }
      return switch (uri.path) {
        '/api/users/$_pubkey/video-stats' => http.Response('', 404),
        '/api/users/$_pubkey/social' => http.Response('{}', 200),
        _ => fail('Unexpected request: $uri'),
      };
    }),
  );
  addTearDown(client.dispose);
  return FunnelcakeCreatorAnalyticsRepository(client)
      .fetchCreatorAnalytics(_pubkey);
}

void main() {
  group(FunnelcakeCreatorAnalyticsRepository, () {
    test('keeps live feed views when bulk stats lag behind', () async {
      final snapshot = await _load(
        (_, _) => _page([
          {..._row(0), 'views': 20},
          _row(1)..remove('views'),
        ], hasMore: false),
      );

      final videos = snapshot.videos;
      expect(videos.map(extractVideoViews), [20, 2]);
      expect(videos.map(extractUniqueViewers), [1, 1]);
    });

    test(
      'reports a connection issue when the first page cannot resolve the host',
      () async {
        await expectLater(
          _load(
            (_, _) => throw const SocketException(
              "Failed host lookup: 'example.com'",
            ),
          ),
          throwsA(
            isA<CreatorAnalyticsLoadException>().having(
              (error) => error.kind,
              'kind',
              CreatorAnalyticsFailureKind.connectionIssue,
            ),
          ),
        );
      },
    );

    test(
      'keeps distinct kinds, case and whitespace in video addresses',
      () async {
        final snapshot = await _load(
          (_, _) => _page([
            {..._row(0), 'kind': 34235, 'd_tag': 'same'},
            {..._row(1), 'kind': 34236, 'd_tag': 'same'},
            {..._row(2), 'kind': 34236, 'd_tag': 'Same'},
            {..._row(3), 'kind': 34236, 'd_tag': 'same '},
          ], hasMore: false),
        );

        expect(
          snapshot.videos.map((video) => video.id),
          unorderedEquals(['video-0', 'video-1', 'video-2', 'video-3']),
        );
        expect(snapshot.videos.map(extractVideoViews).nonNulls.sum, 8);
      },
    );

    test('continues past a full legacy page with one unusable row', () async {
      final snapshot = await _load((_, offset) {
        final rows = switch (offset) {
          0 => [
            ...List.generate(_pageSize - 1, _row),
            {..._row(_pageSize - 1), 'video_url': ''},
          ],
          _pageSize => [_row(_pageSize)],
          _ => [],
        };
        return http.Response(jsonEncode(rows), 200);
      });

      expect(
        snapshot.videos.map((video) => video.id),
        contains('video-$_pageSize'),
      );
      expect(snapshot.videos, hasLength(_pageSize));
      expect(
        snapshot.videos.map(extractVideoViews).nonNulls.sum,
        2 * _pageSize,
      );
      expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
      expect(snapshot.diagnostics.failedSources, isEmpty);
    });

    test(
      'an old edit cannot displace a recent post before a page failure',
      () async {
        const now = 1739350000;
        const day = Duration.secondsPerDay;
        final oldEdit = {
          ..._row(_pageSize + 1),
          'created_at': now,
          'published_at': now - 60 * day,
        };
        final recent = [
          for (var i = 0; i <= _pageSize; i++)
            {..._row(i), 'created_at': now - day - i},
        ];
        final sorts = <String?>[];
        final snapshot = await _load((sort, offset) {
          sorts.add(sort);
          if (offset == _pageSize) return http.Response('', 500);
          // Default ordering puts today's edit first. Publication ordering
          // keeps it behind all of yesterday's posts.
          final rows = sort == 'published'
              ? [...recent, oldEdit]
              : [oldEdit, ...recent];
          return http.Response(
            jsonEncode(rows.skip(offset).take(_pageSize).toList()),
            200,
          );
        });

        expect(snapshot.diagnostics.videoCatalogTruncated, isTrue);
        expect(
          snapshot.diagnostics.failedSources,
          contains(AnalyticsDataSource.authorVideos),
        );
        expect(
          snapshot.videos.where((v) => v.createdAt >= now - 28 * day),
          hasLength(_pageSize),
        );
        expect(sorts, everyElement('published'));
      },
    );

    test(
      'raw tags cannot override the publication date used to page a range',
      () async {
        const now = 1739350000;
        final snapshot = await _load((_, offset) {
          if (offset > 0) return http.Response('', 500);
          return _page([
            for (var i = 0; i < _pageSize; i++)
              {
                ..._row(i),
                'published_at': now - i,
                if (i <= 2)
                  'tags': [
                    // The server normalizes invalid dates to creation time.
                    ['published_at', if (i == 2) '0x566D6B00' else '0'],
                    if (i == 1) ['published_at', '1450000000'],
                  ],
              },
          ], hasMore: true);
        });

        expect(snapshot.diagnostics.videoCatalogTruncated, isTrue);
        expect(
          snapshot.videos.where(
            (v) => v.createdAt >= now - 28 * Duration.secondsPerDay,
          ),
          hasLength(_pageSize),
        );
      },
    );

    test(
      'rejects a malformed first page instead of showing zero posts',
      () async {
        await expectLater(
          _load((_, _) => http.Response('{}', 200)),
          throwsA(isA<CreatorAnalyticsLoadException>()),
        );
      },
    );

    test(
      'a malformed later page leaves a visible gap in the catalog',
      () async {
        final snapshot = await _load(
          (_, offset) => switch (offset) {
            0 => _page(List.generate(_pageSize, _row), hasMore: true),
            _pageSize => http.Response('{"data":null}', 200),
            _ => _page([_row(offset)], hasMore: false),
          },
        );
        expect(snapshot.videos, hasLength(_pageSize));
        expect(snapshot.diagnostics.videoCatalogTruncated, isTrue);
        expect(
          snapshot.diagnostics.failedSources,
          contains(AnalyticsDataSource.authorVideos),
        );
      },
    );

    test('accepts a valid empty catalog', () async {
      final snapshot = await _load((_, _) => _page([], hasMore: false));
      expect(snapshot.videos, isEmpty);
      expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
      expect(snapshot.diagnostics.failedSources, isEmpty);
    });

    test('keeps both videos tied across a page boundary', () async {
      // The v2 feed orders these two posts by ID after their timestamps tie.
      final rows = [
        ...List.generate(_pageSize - 1, _row),
        for (final i in [_pageSize, _pageSize - 1])
          {..._row(i), 'created_at': 1739350000 - _pageSize},
      ];
      final snapshot = await _load(
        (_, offset) => _page(
          rows.skip(offset).take(_pageSize).toList(),
          hasMore: offset + _pageSize < rows.length,
        ),
      );

      expect(snapshot.videos, hasLength(_pageSize + 1));
      expect(
        snapshot.videos.map(extractVideoViews).nonNulls.sum,
        2 * (_pageSize + 1),
      );
    });

    test('does not report missing videos at exactly the catalog cap', () async {
      const cap =
          _pageSize * FunnelcakeCreatorAnalyticsRepository.authorVideosMaxPages;
      final snapshot = await _load(
        (_, offset) => _page(
          List.generate(_pageSize, (i) => _row(offset + i)),
          hasMore: offset + _pageSize < cap,
        ),
      );

      expect(snapshot.videos, hasLength(cap));
      expect(snapshot.diagnostics.videoCatalogTruncated, isFalse);
    });

    test('honors an explicit end even on a full page', () async {
      final offsets = <int>[];
      await _load((_, offset) {
        offsets.add(offset);
        return _page(List.generate(_pageSize, _row), hasMore: false);
      });

      expect(offsets, [0]);
    });
  });
}
