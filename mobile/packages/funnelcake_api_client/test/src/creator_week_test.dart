// ABOUTME: Pins closed UTC weeks and exact owner selection in creator stats.
// ABOUTME: A cursor can return the next creator when the owner has no row.

import 'dart:convert';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const owner =
      '1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef';
  const previous =
      '1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdee';
  const start = '2026-12-21T00:00:00Z';
  const end = '2026-12-28T00:00:00Z';
  final now = DateTime.utc(2027, 1, 3, 23, 59);
  const counts = {
    'pubkey': owner,
    'views': 110,
    'unique_viewers': 27,
    'loops': 150.5,
    'reactions': 18,
    'comments': 3,
    'reposts': 1,
  };

  Future<CreatorWeek?> load(
    Map<String, Object?> row, {
    String from = start,
  }) async {
    final client = FunnelcakeApiClient(
      baseUrl: 'https://api.example.com',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/awards/creator-period-stats');
        expect(request.url.queryParameters, {
          'start': start,
          'end': end,
          'after': previous,
          'limit': '1',
        });
        return http.Response(
          jsonEncode({
            'start': from,
            'end': end,
            'entries': [row],
          }),
          200,
        );
      }),
    );
    return client.getCreatorWeek(pubkey: owner, now: now);
  }

  group('getCreatorWeek', () {
    test(
      'reads one closed week, including the period distinct count',
      () async {
        final week = await load(counts);
        expect(week?.views, 110);
        expect(week?.viewers, 27);
        expect(week?.loops, 150.5);
        expect(week?.reactors, 18);
        expect(week?.commenters, 3);
        expect(week?.reposters, 1);
        expect(week?.start, DateTime.parse(start));
      },
    );

    test('hides another owner, wrong week or invalid counts', () async {
      expect(await load({...counts, 'pubkey': previous}), isNull);
      expect(await load(counts, from: end), isNull);
      expect(await load({...counts, 'views': -1}), isNull);
      expect(await load({...counts, 'loops': null}), isNull);
    });
  });
}
