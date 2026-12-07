import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:models/models.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';

const _owner =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _other =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _one = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _two = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _three =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

const _four =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _five =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

VideoEvent _video(String id, {String pubkey = _owner}) => VideoEvent(
  id: id,
  pubkey: pubkey,
  createdAt: 1767312000,
  content: '',
  timestamp: DateTime.utc(2026, 1, 2),
  videoUrl: 'https://media.example.org/video.mp4',
);

void main() {
  group(YearInReviewRepository, () {
    test(
      'signs the exact request and keeps the server rank and null metrics',
      () async {
        const baseUrl = 'https://api.example.org';
        final extras = List.generate(
          5,
          (index) => index.toRadixString(16).padLeft(64, 'f'),
        );
        final topTen = [_one, _two, _three, _four, _five, ...extras];
        final expected = Uri.parse(
          '$baseUrl/api/users/$_owner/year-in-review?year=2026',
        );
        final repository = YearInReviewRepository(
          baseUri: Uri.parse(baseUrl),
          client: MockClient((request) async {
            expect(request.url, expected);
            expect(request.headers['Authorization'], 'Nostr test');
            expect(request.followRedirects, isFalse);
            return http.Response(
              jsonEncode({
                'period_start': '2026-01-01T00:00:00Z',
                'period_end': '2026-12-06T00:00:00Z',
                'posts': 12,
                'unique_viewers': null,
                'comments': 28,
                'likes': 56,
                'video_ids': topTen,
              }),
              200,
            );
          }),
          authorize: (uri, owner) async {
            expect(uri, expected);
            expect(owner, _owner);
            return 'Nostr test';
          },
          loadVideos: (ids) async {
            expect(ids, topTen);
            return [
              ...extras.reversed.map(_video),
              _video(_three),
              _video(_one),
              _video(_two, pubkey: _other),
              _video(_four).copyWith(warnLabels: ['trusted-warning']),
              _video(_five).copyWith(contentWarningLabels: ['creator-warning']),
            ];
          },
        );
        final recap = await repository.load(owner: _owner, year: 2026);
        expect(recap.uniqueViewers, isNull);
        expect(recap.posts, 12);
        expect(recap.lastDay, DateTime.utc(2026, 12, 5));
        expect(recap.videos.map((video) => video.id), [
          _one,
          _three,
          ...extras,
        ]);
      },
    );

    test('does not load media after an authentication failure', () async {
      final repository = YearInReviewRepository(
        baseUri: Uri.parse('https://api.example.org'),
        client: MockClient((_) async => http.Response('', 401)),
        authorize: (_, _) async => 'Nostr test',
        loadVideos: (ids) async => throw StateError('unexpected media read'),
      );
      await expectLater(
        repository.load(owner: _owner, year: 2026),
        throwsA(isA<YearInReviewLoadException>()),
      );
    });
  });
}
