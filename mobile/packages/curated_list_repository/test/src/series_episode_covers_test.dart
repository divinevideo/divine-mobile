// ABOUTME: Tests reading the covers of a discovered series' episodes, and how
// ABOUTME: long a lookup is served again without another read.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  final creator = 'a' * 64;
  final guest = 'd' * 64;
  final blocked = 'e' * 64;

  String urlOf(String id) => 'https://cdn.example/$id.jpg';

  VideoEvent video(String id, {String? pubkey, bool hasThumbnail = true}) =>
      VideoEvent(
        id: id,
        pubkey: pubkey ?? creator,
        createdAt: 1778120000,
        content: '',
        timestamp: DateTime.utc(2026, 5, 7),
        thumbnailUrl: hasThumbnail ? urlOf(id) : null,
      );

  List<DiscoveredSeriesEpisode> episodes(List<String> ids) => [
    for (final (index, id) in ids.indexed)
      DiscoveredSeriesEpisode(
        number: index + 1,
        videoId: id,
        thumbnailUrl: 'https://cdn.example/index-$id.jpg',
      ),
  ];

  group('CuratedListRepository.readSeriesEpisodeCovers', () {
    late List<List<String>> reads;
    late Map<String, VideoEvent> videos;
    late Set<String> contentFiltered;
    late Set<String> hiddenByPolicy;
    late Object policy;
    late CuratedListRepository repository;

    CuratedListRepository createRepository({CuratedListVideosReader? reader}) =>
        CuratedListRepository(
          nostrClient: _MockNostrClient(),
          funnelcakeApiClient: _MockFunnelcakeApiClient(),
          blockFilter: (pubkey) => pubkey == blocked,
          videoFilter: (video) => hiddenByPolicy.contains(video.id),
          videosReader: reader,
          videoPolicy: () => policy,
        );

    setUp(() {
      reads = [];
      videos = {
        for (final id in ['e1', 'e2']) id: video(id),
      };
      contentFiltered = {};
      hiddenByPolicy = {};
      policy = Object();
      repository = createRepository(
        reader: (ids, {required onContentFiltered}) async {
          reads.add(ids);
          ids.where(contentFiltered.contains).forEach(onContentFiltered);
          return [
            for (final id in ids)
              if (!contentFiltered.contains(id)) ?videos[id],
          ];
        },
      );
    });

    Future<SeriesEpisodeCovers> read(List<String> ids, {String? author}) =>
        repository.readSeriesEpisodeCovers(
          author: author ?? creator,
          episodes: episodes(ids),
        );

    SeriesEpisodeCovers? cached(List<String> ids) =>
        repository.cachedSeriesEpisodeCovers(
          author: creator,
          episodes: episodes(ids),
        );

    group('what it finds', () {
      test("uses the videos' covers, not the index's", () async {
        final covers = await read(['e1', 'e2']);

        expect(
          covers,
          equals(
            SeriesEpisodeCovers(
              thumbnailUrls: {'e1': urlOf('e1'), 'e2': urlOf('e2')},
            ),
          ),
        );
        expect(reads, [
          ['e1', 'e2'],
        ]);
      });

      test('matches the creator whatever the case of their pubkey', () async {
        final covers = await read(['e1'], author: creator.toUpperCase());

        expect(covers.thumbnailUrls, contains('e1'));
      });

      test('hides an episode by anyone but the creator', () async {
        videos['e2'] = video('e2', pubkey: guest);

        final covers = await read(['e1', 'e2']);

        expect(covers.thumbnailUrls.keys, ['e1']);
        expect(covers.hiddenVideoIds, {'e2'});
      });

      test('hides an episode the preview policy hides', () async {
        hiddenByPolicy = {'e2'};

        final covers = await read(['e1', 'e2']);

        expect(covers.thumbnailUrls.keys, ['e1']);
        expect(covers.hiddenVideoIds, {'e2'});
      });

      test('hides an episode the reader reports as filtered', () async {
        contentFiltered = {'e2'};

        final covers = await read(['e1', 'e2']);

        expect(covers.thumbnailUrls.keys, ['e1']);
        expect(covers.hiddenVideoIds, {'e2'});
      });

      test('hides the episodes of a blocked creator', () async {
        videos['e1'] = video('e1', pubkey: blocked);

        final covers = await read(['e1'], author: blocked);

        expect(covers.thumbnailUrls, isEmpty);
        expect(covers.hiddenVideoIds, {'e1'});
      });

      test('does not hide an episode that could not be read', () async {
        videos.remove('e2');

        final covers = await read(['e1', 'e2']);

        expect(covers.thumbnailUrls.keys, ['e1']);
        expect(covers.hiddenVideoIds, isEmpty);
      });

      test('does not hide an episode whose video has no thumbnail', () async {
        videos['e2'] = video('e2', hasThumbnail: false);

        final covers = await read(['e1', 'e2']);

        expect(covers.thumbnailUrls.keys, ['e1']);
        expect(covers.hiddenVideoIds, isEmpty);
      });

      test('reads only the episodes the index has a cover for', () async {
        await repository.readSeriesEpisodeCovers(
          author: creator,
          episodes: [
            ...episodes(['e1']),
            const DiscoveredSeriesEpisode(number: 2, videoId: 'e2'),
          ],
        );

        expect(reads, [
          ['e1'],
        ]);
      });

      test('reads nothing when the index has no cover at all', () async {
        const bare = [DiscoveredSeriesEpisode(number: 1, videoId: 'e1')];

        expect(
          await repository.readSeriesEpisodeCovers(
            author: creator,
            episodes: bare,
          ),
          const SeriesEpisodeCovers(),
        );
        expect(
          repository.cachedSeriesEpisodeCovers(author: creator, episodes: bare),
          const SeriesEpisodeCovers(),
        );
        expect(reads, isEmpty);
      });

      test('finds no covers without a reader', () async {
        repository = createRepository();

        expect(await read(['e1']), const SeriesEpisodeCovers());
      });

      test('passes on a failed read and does not keep it', () async {
        repository = createRepository(
          reader: (ids, {required onContentFiltered}) async =>
              throw Exception('relays unreachable'),
        );

        await expectLater(read(['e1']), throwsException);
        expect(cached(['e1']), isNull);
      });
    });

    group('what it keeps', () {
      test('serves a lookup again without another read', () async {
        contentFiltered = {'e2'};
        expect(cached(['e1', 'e2']), isNull);

        final first = await read(['e1', 'e2']);
        expect(first.hiddenVideoIds, {'e2'});

        expect(cached(['e1', 'e2']), first);
        expect(await read(['e1', 'e2']), first);
        expect(reads, hasLength(1));
      });

      test('reads again when the series has another episode', () async {
        await read(['e1']);

        expect(cached(['e1', 'e2']), isNull);
      });

      test(
        'reads again after the policy changes and clears prior entries',
        () async {
          await read(['e1']);
          await read(['e2']);
          final previousPolicy = policy;
          policy = Object();
          hiddenByPolicy = {'e1'};

          expect(cached(['e1']), isNull);
          // Changing policy clears every prior entry, even ones not re-queried.
          policy = previousPolicy;
          expect(cached(['e2']), isNull);

          policy = Object();
          expect((await read(['e1'])).hiddenVideoIds, {'e1'});
          expect(reads, hasLength(3));
        },
      );

      test(
        'fails closed and does not cache when policy returns null',
        () async {
          Object? nullablePolicy = Object();
          repository = CuratedListRepository(
            nostrClient: _MockNostrClient(),
            funnelcakeApiClient: _MockFunnelcakeApiClient(),
            blockFilter: (pubkey) => pubkey == blocked,
            videoFilter: (video) => hiddenByPolicy.contains(video.id),
            videosReader: (ids, {required onContentFiltered}) async {
              reads.add(ids);
              return [for (final id in ids) ?videos[id]];
            },
            videoPolicy: () => nullablePolicy,
          );

          await read(['e1']);
          expect(cached(['e1']), isNotNull);

          nullablePolicy = null;
          expect(cached(['e1']), isNull);
          await read(['e1']);
          expect(cached(['e1']), isNull);
        },
      );

      test(
        'clears cached covers on clearSeriesEpisodeCovers and dispose',
        () async {
          await read(['e1']);
          expect(cached(['e1']), isNotNull);

          repository.clearSeriesEpisodeCovers();
          expect(cached(['e1']), isNull);

          await read(['e1']);
          expect(cached(['e1']), isNotNull);

          await repository.dispose();
          expect(cached(['e1']), isNull);
        },
      );

      test(
        'normalizes author case in cache key and separates null from "null"',
        () async {
          await read(['e1'], author: creator.toUpperCase());
          expect(cached(['e1']), isNotNull);
          expect(reads, hasLength(1));

          videos['e1'] = video('e1', pubkey: 'null');
          final withLiteralNull = await read(['e1'], author: 'null');
          final withAbsentAuthor = await repository.readSeriesEpisodeCovers(
            author: null,
            episodes: episodes(['e1']),
          );
          expect(withLiteralNull.thumbnailUrls, contains('e1'));
          expect(withAbsentAuthor.hiddenVideoIds, {'e1'});
        },
      );

      test(
        'does not keep a read the policy changed under and filters live',
        () async {
          final answer = Completer<List<VideoEvent>>();
          repository = createRepository(
            reader: (ids, {required onContentFiltered}) => answer.future,
          );

          final pending = read(['e1']);
          policy = Object();
          hiddenByPolicy = {'e1'};
          answer.complete([video('e1')]);
          final result = await pending;

          expect(result.thumbnailUrls, isEmpty);
          expect(result.hiddenVideoIds, {'e1'});
          expect(cached(['e1']), isNull);
        },
      );

      test('does not keep a read that left an episode unanswered', () async {
        videos.remove('e2');
        await read(['e1', 'e2']);
        expect(cached(['e1', 'e2']), isNull);

        videos['e2'] = video('e2');
        final covers = await read(['e1', 'e2']);

        expect(covers.thumbnailUrls.keys, ['e1', 'e2']);
      });

      test('reads again once the lookup is too old', () async {
        final start = DateTime.utc(2026, 12, 14);
        await withClock(Clock.fixed(start), () => read(['e1']));

        final lastMoment = start
            .add(kSeriesEpisodeCoversTtl)
            .subtract(const Duration(seconds: 1));
        expect(
          withClock(Clock.fixed(lastMoment), () => cached(['e1'])),
          isNotNull,
        );
        expect(
          withClock(
            Clock.fixed(start.add(kSeriesEpisodeCoversTtl)),
            () => cached(['e1']),
          ),
          isNull,
        );
      });

      test('drops the least recently used lookup past its limit', () async {
        final ids = [
          for (var i = 0; i <= kMaxCachedSeriesEpisodeCovers; i++) 'v$i',
        ];
        for (final id in ids) {
          videos[id] = video(id);
        }
        for (final id in ids.take(kMaxCachedSeriesEpisodeCovers)) {
          await read([id]);
        }
        // Used again, so the second lookup is now the oldest.
        expect(cached([ids.first]), isNotNull);

        await read([ids.last]);

        expect(cached([ids.first]), isNotNull);
        expect(cached([ids[1]]), isNull);
        expect(cached([ids.last]), isNotNull);
      });
    });
  });
}
