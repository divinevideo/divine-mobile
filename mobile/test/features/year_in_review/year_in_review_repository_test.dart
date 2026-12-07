import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:models/models.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';

import '../../helpers/test_pubkeys.dart';

const String _owner = syntheticTestPubkey;
const String _other = syntheticOtherTestPubkey;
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

const Map<String, Object?> _validBody = {
  'period_start': '2026-01-01T00:00:00Z',
  'period_end': '2026-12-06T00:00:00Z',
  'posts': 12,
  'unique_viewers': 40,
  'comments': 28,
  'likes': 56,
  'video_ids': [_one],
};

YearInReviewRepository _repositoryReturning(
  Map<String, Object?> body, {
  Future<List<VideoEvent>> Function(List<String> ids)? loadVideos,
}) => YearInReviewRepository(
  baseUri: Uri.parse('https://api.example.org'),
  client: MockClient((_) async => http.Response(jsonEncode(body), 200)),
  authorize: (_, _) async => 'Nostr test',
  loadVideos: loadVideos ?? (ids) async => [for (final id in ids) _video(id)],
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

    group('load', () {
      test('fails with 401 and sends nothing when it cannot sign', () async {
        var requests = 0;
        final repository = YearInReviewRepository(
          baseUri: Uri.parse('https://api.example.org'),
          client: MockClient((_) async {
            requests++;
            return http.Response(jsonEncode(_validBody), 200);
          }),
          authorize: (_, _) async => null,
          loadVideos: (_) async => throw StateError('unexpected media read'),
        );

        await expectLater(
          repository.load(owner: _owner, year: 2026),
          throwsA(
            isA<YearInReviewLoadException>().having(
              (failure) => failure.statusCode,
              'statusCode',
              401,
            ),
          ),
        );
        expect(requests, 0);
      });

      test('loads and returns a repeated video once', () async {
        List<String>? requested;
        final repository = _repositoryReturning(
          {
            ..._validBody,
            'video_ids': [_one, _two, _one],
          },
          loadVideos: (ids) async {
            requested = ids;
            return [_video(_two), _video(_one)];
          },
        );

        final recap = await repository.load(owner: _owner, year: 2026);

        expect(requested, [_one, _two]);
        expect(recap.videos.map((video) => video.id), [_one, _two]);
      });

      test('leaves out an archived Vine', () async {
        final repository = _repositoryReturning(
          {
            ..._validBody,
            'video_ids': [_one, _two],
          },
          loadVideos: (_) async => [
            _video(_one).copyWith(isVerifiedArchive: true),
            _video(_two),
          ],
        );

        final recap = await repository.load(owner: _owner, year: 2026);

        expect(recap.videos.map((video) => video.id), [_two]);
      });

      test('leaves out a video that moderation labelled', () async {
        final repository = _repositoryReturning(
          {
            ..._validBody,
            'video_ids': [_one, _two],
          },
          loadVideos: (_) async => [
            _video(_one).copyWith(moderationLabels: ['nudity']),
            _video(_two),
          ],
        );

        final recap = await repository.load(owner: _owner, year: 2026);

        expect(recap.videos.map((video) => video.id), [_two]);
      });

      test('leaves out a video whose clips credit another creator', () async {
        final repository = _repositoryReturning(
          {
            ..._validBody,
            'video_ids': [_one, _two, _three],
          },
          loadVideos: (_) async => [
            _video(_one).copyWith(
              clipSourceCredits: const [ClipSourceCredit(authorPubkey: _other)],
            ),
            _video(_two).copyWith(
              clipSourceCredits: const [ClipSourceCredit(authorPubkey: _owner)],
            ),
            _video(_three),
          ],
        );

        final recap = await repository.load(owner: _owner, year: 2026);

        expect(recap.videos.map((video) => video.id), [_two, _three]);
      });

      group('rejects a malformed response', () {
        test('loads the unmodified response these cases change', () async {
          final recap = await _repositoryReturning(
            _validBody,
          ).load(owner: _owner, year: 2026);

          expect(recap.posts, 12);
          expect(recap.videos.map((video) => video.id), [_one]);
        });

        final cases = <String, Map<String, Object?>>{
          'with a period that does not start on January 1': {
            'period_start': '2026-01-02T00:00:00Z',
          },
          'with a period that ends after the year': {
            'period_end': '2027-01-02T00:00:00Z',
          },
          'with more than ten ranked videos': {
            'video_ids': [
              for (var index = 0; index <= yearInReviewHighlightLimit; index++)
                index.toRadixString(16).padLeft(64, 'a'),
            ],
          },
          'with a video ID that is not lowercase hex': {
            'video_ids': ['z' * 64],
          },
          'with a negative metric': {'likes': -1},
          'with a date that is not in UTC': {
            'period_end': '2026-12-06T00:00:00',
          },
        };
        for (final MapEntry(key: description, value: change) in cases.entries) {
          test(description, () async {
            final repository = _repositoryReturning({..._validBody, ...change});

            await expectLater(
              repository.load(owner: _owner, year: 2026),
              throwsFormatException,
            );
          });
        }
      });
    });
  });
}
