// ABOUTME: Tests for SeriesShelfCubit: reading a creator's series, then their
// ABOUTME: episodes for the cover and how far the viewer got in each.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_shelf/series_shelf_cubit.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

final String _creator = testPubkeyFromSeed(1);

CuratedList _series(String id, List<String> dTags) => CuratedList(
  id: id,
  name: 'Series $id',
  pubkey: _creator,
  videoEventIds: [for (final dTag in dTags) '34236:$_creator:$dTag'],
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  preservedTags: const [
    ['series', 'true'],
  ],
);

VideoEvent _episode(String dTag) => VideoEvent(
  id: '$dTag-event',
  pubkey: _creator,
  createdAt: 1778000000,
  content: '',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/$dTag.mp4',
  rawTags: {'d': dTag},
);

void main() {
  group(SeriesShelfCubit, () {
    late _MockCuratedListRepository curatedListRepository;
    late _MockVideosRepository videosRepository;
    late Map<String, DateTime> lastSeen;

    final story = _series('story', ['s-1', 's-2', 's-3', 's-4']);
    final diary = _series('diary', ['d-1', 'd-2']);
    final storyEpisodes = [for (var i = 1; i <= 4; i++) _episode('s-$i')];
    final diaryEpisodes = [_episode('d-1'), _episode('d-2')];

    SeriesShelfCubit buildCubit() => SeriesShelfCubit(
      curatedListRepository: curatedListRepository,
      videosRepository: videosRepository,
      lastSeenAt: (videoId) => lastSeen[videoId],
      creatorPubkey: _creator,
    );

    void answerSeries(List<CuratedList> series) => when(
      () => curatedListRepository.fetchPublicSeriesBy(_creator),
    ).thenAnswer((_) async => series);

    void answerEpisodes(List<VideoEvent> episodes) => when(
      () => videosRepository.getVideosForList(any(), includeFeedShape: false),
    ).thenAnswer((_) async => episodes);

    setUp(() {
      curatedListRepository = _MockCuratedListRepository();
      videosRepository = _MockVideosRepository();
      lastSeen = {};
    });

    group('load', () {
      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'shows the series before their episodes are read, then how far the '
        'viewer got',
        setUp: () {
          answerSeries([story, diary]);
          answerEpisodes([...storyEpisodes, ...diaryEpisodes]);
          lastSeen = {
            's-1-event': DateTime.utc(2026, 12),
            's-3-event': DateTime.utc(2026, 12, 2),
          };
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const SeriesShelfState(status: SeriesShelfStatus.loading),
          SeriesShelfState(
            status: SeriesShelfStatus.loaded,
            series: [
              SeriesShelfSeries(list: story),
              SeriesShelfSeries(list: diary),
            ],
          ),
          isA<SeriesShelfState>().having(
            (state) => state.episodes,
            'episodes',
            hasLength(6),
          ),
          isA<SeriesShelfState>().having(
            (state) => state.series,
            'series',
            [
              SeriesShelfSeries(
                list: story,
                furthestWatchedEpisode: 3,
                coverEpisode: storyEpisodes.first,
              ),
              SeriesShelfSeries(
                list: diary,
                coverEpisode: diaryEpisodes.first,
              ),
            ],
          ),
        ],
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        "reads every series' episodes at once",
        setUp: () {
          answerSeries([story, diary]);
          answerEpisodes(const []);
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        verify: (_) {
          verify(
            () => videosRepository.getVideosForList([
              ...story.seriesEpisodes,
              ...diary.seriesEpisodes,
            ], includeFeedShape: false),
          ).called(1);
        },
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'reads no episodes when the creator has no series',
        setUp: () => answerSeries(const []),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => const [
          SeriesShelfState(status: SeriesShelfStatus.loading),
          SeriesShelfState(status: SeriesShelfStatus.loaded),
        ],
        verify: (_) => verifyNever(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: any(named: 'includeFeedShape'),
          ),
        ),
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'fails when the series cannot be read',
        setUp: () => when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenThrow(const PublicCuratedListReadUnavailableException()),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => const [
          SeriesShelfState(status: SeriesShelfStatus.loading),
          SeriesShelfState(status: SeriesShelfStatus.failure),
        ],
        errors: () => [isA<PublicCuratedListReadUnavailableException>()],
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'keeps the series up when their episodes cannot be read',
        setUp: () {
          answerSeries([story]);
          when(
            () => videosRepository.getVideosForList(
              any(),
              includeFeedShape: false,
            ),
          ).thenThrow(Exception('offline'));
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const SeriesShelfState(status: SeriesShelfStatus.loading),
          SeriesShelfState(
            status: SeriesShelfStatus.loaded,
            series: [SeriesShelfSeries(list: story)],
          ),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'leaves out an episode that did not resolve without renumbering',
        setUp: () {
          answerSeries([story]);
          // Episode 2 is missing; episode 4 was watched.
          answerEpisodes([
            storyEpisodes[0],
            storyEpisodes[2],
            storyEpisodes[3],
          ]);
          lastSeen = {'s-4-event': DateTime.utc(2026, 12)};
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        verify: (cubit) => expect(
          cubit.state.series.single.furthestWatchedEpisode,
          equals(4),
        ),
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'emits nothing once closed while the series are read',
        setUp: () => answerSeries([story]),
        build: buildCubit,
        act: (cubit) async {
          final load = cubit.load();
          await cubit.close();
          await load;
        },
        expect: () => const [
          SeriesShelfState(status: SeriesShelfStatus.loading),
        ],
        verify: (_) => verifyNever(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: any(named: 'includeFeedShape'),
          ),
        ),
      );

      test(
        'ignores a late result from an older load when a newer refresh finishes '
        'first',
        () async {
          final firstLoad = Completer<List<CuratedList>>();
          final secondLoad = Completer<List<CuratedList>>();
          var call = 0;
          when(
            () => curatedListRepository.fetchPublicSeriesBy(_creator),
          ).thenAnswer((_) {
            call++;
            return call == 1 ? firstLoad.future : secondLoad.future;
          });
          answerEpisodes(diaryEpisodes);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          final first = cubit.load();
          final second = cubit.load();

          secondLoad.complete([diary]);
          await second;
          expect(
            cubit.state.series.map((entry) => entry.list.id),
            equals(['diary']),
          );

          firstLoad.complete([story]);
          await first;
          expect(
            cubit.state.series.map((entry) => entry.list.id),
            equals(['diary']),
          );
          expect(
            cubit.state.series.single.coverEpisode?.id,
            equals('d-1-event'),
          );
        },
      );
    });

    group('the cover', () {
      final chosen = story.copyWith(thumbnailEventId: '34236:$_creator:s-3');

      Future<String?> coverOf(CuratedList series, List<VideoEvent> read) async {
        answerSeries([series]);
        answerEpisodes(read);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        return cubit.state.series.single.coverEpisode?.id;
      }

      test('is the episode the creator chose', () async {
        expect(await coverOf(chosen, storyEpisodes), equals('s-3-event'));
      });

      test('is the first episode when the chosen one cannot be read', () async {
        expect(
          await coverOf(chosen, [storyEpisodes[0], storyEpisodes[1]]),
          equals('s-1-event'),
        );
      });
    });

    group('refreshProgress', () {
      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'picks up an episode watched since the episodes were read',
        setUp: () {
          answerSeries([story]);
          answerEpisodes(storyEpisodes);
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          lastSeen = {'s-2-event': DateTime.utc(2026, 12, 3)};
          cubit.refreshProgress();
        },
        skip: 4,
        expect: () => [
          isA<SeriesShelfState>().having(
            (state) => state.series.single.furthestWatchedEpisode,
            'furthestWatchedEpisode',
            2,
          ),
        ],
      );

      blocTest<SeriesShelfCubit, SeriesShelfState>(
        'does nothing before the episodes are read',
        build: buildCubit,
        act: (cubit) => cubit.refreshProgress(),
        expect: () => const <SeriesShelfState>[],
      );
    });

    group(SeriesShelfSeries, () {
      test('counts episodes in the series order', () {
        expect(SeriesShelfSeries(list: story).episodeCount, equals(4));
      });

      test('has progress only once an episode was watched', () {
        expect(SeriesShelfSeries(list: story).progress, isNull);
        expect(
          SeriesShelfSeries(list: story, furthestWatchedEpisode: 1).progress,
          equals(0.25),
        );
      });
    });
  });
}
