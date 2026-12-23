// ABOUTME: Exercises creator analytics paging through the real HTTP parser.
// ABOUTME: Covers legacy arrays and server-provided pagination metadata.

import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openvine/features/creator_analytics/creator_analytics_repository.dart';

const _pubkey = 'creator';
const int _pageSize = FunnelcakeCreatorAnalyticsRepository.authorVideosPageSize;

Map<String, Object> _row(int index) => {
  'id': 'video-$index',
  'pubkey': _pubkey,
  'kind': 34236,
  'created_at': 1739350000 - index,
  'video_url': 'https://example.com/$index.mp4',
  'views': 2,
};

Future<CreatorAnalyticsSnapshot> _load(
  http.Response Function(Uri uri, int offset) page,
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
      return switch (uri.path) {
        '/api/users/$_pubkey/video-stats' => http.Response('', 404),
        '/api/users/$_pubkey/social' => http.Response('{}', 200),
        '/api/users/$_pubkey/videos' => page(
          uri,
          int.parse(uri.queryParameters['offset']!),
        ),
        _ => fail('Unexpected request: $uri'),
      };
    }),
  );
  addTearDown(client.dispose);
  return FunnelcakeCreatorAnalyticsRepository(client)
      .fetchCreatorAnalytics(_pubkey);
}

void main() {
  test('continues past a full legacy page with one unusable row', () async {
    final snapshot = await _load((uri, offset) {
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

  test('honors an explicit end even on a full page', () async {
    final offsets = <int>[];
    await _load((uri, offset) {
      offsets.add(offset);
      return http.Response(
        jsonEncode({
          'data': List.generate(_pageSize, _row),
          'pagination': {'has_more': false},
        }),
        200,
      );
    });

    expect(offsets, [0]);
  });
}
