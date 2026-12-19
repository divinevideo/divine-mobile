// ABOUTME: Tests for SeriesDiscoveryCubit: the first page and its completion,
// ABOUTME: refresh, paging, failures, stale loads and watched episodes.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_cubit.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

final String _author = testPubkeyFromSeed(1);

DiscoveredSeries _series(String id, {List<String> episodeIds = const []}) =>
    DiscoveredSeries(
      list: CuratedList(
        id: id,
        name: 'Series $id',
        pubkey: _author,
        videoEventIds: const [],
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      episodeCount: episodeIds.length,
      episodes: [
        for (final (index, videoId) in episodeIds.indexed)
          DiscoveredSeriesEpisode(number: index + 1, videoId: videoId),
      ],
    );

SeriesDiscoveryPage _page(
  List<DiscoveredSeries> series, {
  String? nextCursor,
}) => SeriesDiscoveryPage(series: series, nextCursor: nextCursor);

List<String> _ids(SeriesDiscoveryState state) => [
  for (final found in state.series) found.list.id,
];

void main() {
  group(SeriesDiscoveryCubit, () {
    late _MockCuratedListRepository repository;
    late Map<String, DateTime> lastSeen;

    setUp(() {
      repository = _MockCuratedListRepository();
      lastSeen = {};
    });

    SeriesDiscoveryCubit buildCubit() => SeriesDiscoveryCubit(
      curatedListRepository: repository,
      lastSeenAt: (videoId) => lastSeen[videoId],
    );

    void answerFirstPage(Stream<SeriesDiscoveryPage> Function() next) {
      when(
        () => repository.discoverSeries(limit: any(named: 'limit')),
      ).thenAnswer((_) => next());
    }

    void answerPage(
      String cursor,
      Stream<SeriesDiscoveryPage> Function() next,
    ) {
      when(
        () => repository.discoverSeries(
          cursor: cursor,
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) => next());
    }

    group('order', () {
      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'reads the first page and the next one in the order it was given',
        setUp: () {
          when(
            () => repository.discoverSeries(
              limit: any(named: 'limit'),
              order: SeriesDiscoveryOrder.popular,
            ),
          ).thenAnswer(
            (_) => Stream.value(_page([_series('loved')], nextCursor: 'c1')),
          );
          when(
            () => repository.discoverSeries(
              cursor: 'c1',
              limit: any(named: 'limit'),
              order: SeriesDiscoveryOrder.popular,
            ),
          ).thenAnswer((_) => Stream.value(_page([_series('liked')])));
        },
        build: () => SeriesDiscoveryCubit(
          curatedListRepository: repository,
          lastSeenAt: (videoId) => lastSeen[videoId],
          order: SeriesDiscoveryOrder.popular,
        ),
        act: (cubit) async {
          await cubit.load();
          await cubit.loadMore();
        },
        verify: (cubit) {
          expect(_ids(cubit.state), ['loved', 'liked']);
          verifyNever(
            () => repository.discoverSeries(
              cursor: any(named: 'cursor'),
              limit: any(named: 'limit'),
            ),
          );
        },
      );
    });

    group('load', () {
      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'shows the summary page, then its completed series',
        setUp: () {
          lastSeen['e1'] = DateTime(2026);
          answerFirstPage(
            () => Stream.fromIterable([
              _page([
                _series('a', episodeIds: ['e1', 'e2']),
              ], nextCursor: 'c'),
              _page([
                _series('a', episodeIds: ['e1', 'e2']),
                _series('b'),
              ], nextCursor: 'c'),
            ]),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const SeriesDiscoveryState(status: SeriesDiscoveryStatus.loading),
          isA<SeriesDiscoveryState>()
              .having((s) => s.status, 'status', SeriesDiscoveryStatus.success)
              .having(_ids, 'series', ['a'])
              .having((s) => s.nextCursor, 'nextCursor', 'c')
              .having((s) => s.watchedVideoIds, 'watched', {'e1'}),
          isA<SeriesDiscoveryState>().having(_ids, 'series', ['a', 'b']),
        ],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'emits an empty first page when no series exists',
        setUp: () => answerFirstPage(() => Stream.value(_page(const []))),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const SeriesDiscoveryState(status: SeriesDiscoveryStatus.loading),
          const SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [[]],
          ),
        ],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'fails when the first page cannot be read',
        setUp: () => answerFirstPage(
          () => Stream.error(const PublicCuratedListReadUnavailableException()),
        ),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const SeriesDiscoveryState(status: SeriesDiscoveryStatus.loading),
          const SeriesDiscoveryState(status: SeriesDiscoveryStatus.failure),
        ],
        errors: () => [isA<PublicCuratedListReadUnavailableException>()],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'keeps the summary when completing it fails',
        setUp: () => answerFirstPage(() async* {
          yield _page([_series('a')]);
          throw Exception('relays unreachable');
        }),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        skip: 2,
        expect: () => const <SeriesDiscoveryState>[],
        verify: (cubit) {
          expect(cubit.state.status, SeriesDiscoveryStatus.success);
          expect(_ids(cubit.state), ['a']);
        },
        errors: () => [isA<Exception>()],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'a refresh keeps what is shown until the new page arrives',
        setUp: () => answerFirstPage(() => Stream.value(_page([_series('b')]))),
        seed: () => SeriesDiscoveryState(
          status: SeriesDiscoveryStatus.success,
          pages: [
            [_series('a')],
            [_series('c')],
          ],
          nextCursor: 'old',
        ),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          isA<SeriesDiscoveryState>()
              .having(_ids, 'series', ['b'])
              .having((s) => s.nextCursor, 'nextCursor', isNull),
        ],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'a failed refresh keeps what is shown',
        setUp: () => answerFirstPage(() => Stream.error(Exception('offline'))),
        seed: () => SeriesDiscoveryState(
          status: SeriesDiscoveryStatus.success,
          pages: [
            [_series('a')],
          ],
        ),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => const <SeriesDiscoveryState>[],
        errors: () => [isA<Exception>()],
      );

      test('drops pages of a load that a newer one replaced', () async {
        final stale = StreamController<SeriesDiscoveryPage>();
        var calls = 0;
        answerFirstPage(
          () => calls++ == 0
              ? stale.stream
              : Stream.value(_page([_series('fresh')])),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final first = cubit.load();
        await cubit.load();
        stale.add(_page([_series('stale')]));
        await stale.close();
        await first;

        expect(_ids(cubit.state), ['fresh']);
      });

      test('the completed first page replaces its summary and keeps the '
          'next page read meanwhile', () async {
        final first = StreamController<SeriesDiscoveryPage>();
        answerFirstPage(() => first.stream);
        answerPage(
          'c1',
          () => Stream.value(_page([_series('b')], nextCursor: 'c2')),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final loading = cubit.load();
        first.add(_page([_series('a'), _series('gone')], nextCursor: 'c1'));
        await pumpEventQueue();
        await cubit.loadMore();
        expect(cubit.state.nextCursor, 'c2');

        first.add(_page([_series('a')], nextCursor: 'c1'));
        await first.close();
        await loading;

        expect(cubit.state.pages, hasLength(2));
        expect(_ids(cubit.state), ['a', 'b']);
        expect(cubit.state.nextCursor, 'c2');
      });

      test(
        'the completed first page leaves a failed next page failed',
        () async {
          final first = StreamController<SeriesDiscoveryPage>();
          answerFirstPage(() => first.stream);
          answerPage('c1', () => Stream.error(Exception('offline')));
          final cubit = buildCubit();
          addTearDown(cubit.close);

          final loading = cubit.load();
          first.add(_page([_series('a')], nextCursor: 'c1'));
          await pumpEventQueue();
          await cubit.loadMore();
          expect(cubit.state.loadMoreFailed, isTrue);

          first.add(_page([_series('a')], nextCursor: 'c1'));
          await first.close();
          await loading;

          expect(cubit.state.loadMoreFailed, isTrue);
        },
      );

      test('drops a next page asked for during a refresh once the refresh '
          'lands', () async {
        var loads = 0;
        final refreshed = StreamController<SeriesDiscoveryPage>();
        final stale = StreamController<SeriesDiscoveryPage>();
        answerFirstPage(
          () => loads++ == 0
              ? Stream.value(_page([_series('a')], nextCursor: 'c1'))
              : refreshed.stream,
        );
        answerPage(
          'c1',
          () => Stream.value(_page([_series('b')], nextCursor: 'c2')),
        );
        answerPage('c2', () => stale.stream);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.loadMore();

        final refreshing = cubit.load();
        final paging = cubit.loadMore();
        refreshed.add(_page([_series('fresh')], nextCursor: 'n1'));
        await refreshed.close();
        await refreshing;
        stale.add(_page([_series('old')], nextCursor: 'c3'));
        await stale.close();
        await paging;

        expect(_ids(cubit.state), ['fresh']);
        expect(cubit.state.nextCursor, 'n1');
        expect(cubit.state.isLoadingMore, isFalse);
      });

      test('a failed refresh lets go of the next page it replaced', () async {
        var loads = 0;
        final stale = StreamController<SeriesDiscoveryPage>();
        answerFirstPage(
          () => loads++ == 0
              ? Stream.value(_page([_series('a')], nextCursor: 'c1'))
              : Stream.error(Exception('offline')),
        );
        answerPage('c1', () => stale.stream);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        final paging = cubit.loadMore();
        await pumpEventQueue();
        await cubit.load();
        stale.add(_page([_series('b')], nextCursor: 'c2'));
        await stale.close();
        await paging;

        expect(cubit.state.isLoadingMore, isFalse);
        expect(_ids(cubit.state), ['a']);
      });

      test(
        'a failed refresh also drops a next page asked for during it',
        () async {
          var loads = 0;
          final refresh = StreamController<SeriesDiscoveryPage>();
          final more = StreamController<SeriesDiscoveryPage>();
          answerFirstPage(
            () => loads++ == 0
                ? Stream.value(_page([_series('a')], nextCursor: 'c1'))
                : refresh.stream,
          );
          answerPage('c1', () => more.stream);
          final cubit = buildCubit();
          addTearDown(cubit.close);
          await cubit.load();

          final refreshing = cubit.load();
          final paging = cubit.loadMore();
          refresh.addError(Exception('offline'));
          await refresh.close();
          await refreshing;
          expect(cubit.state.isLoadingMore, isFalse);

          more.add(_page([_series('b')], nextCursor: 'c2'));
          await more.close();
          await paging;

          expect(_ids(cubit.state), ['a']);
          expect(cubit.state.nextCursor, 'c1');
        },
      );

      test('a next page that fails after a refresh replaced it is '
          'ignored', () async {
        var loads = 0;
        final stale = StreamController<SeriesDiscoveryPage>();
        answerFirstPage(
          () => Stream.value(
            loads++ == 0
                ? _page([_series('a')], nextCursor: 'c1')
                : _page([_series('fresh')]),
          ),
        );
        answerPage('c1', () => stale.stream);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        final paging = cubit.loadMore();
        await pumpEventQueue();
        await cubit.load();
        stale.addError(Exception('offline'));
        await stale.close();
        await paging;

        expect(cubit.state.loadMoreFailed, isFalse);
        expect(_ids(cubit.state), ['fresh']);
      });

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'a refresh clears a failed next page',
        setUp: () => answerFirstPage(
          () => Stream.value(_page([_series('b')], nextCursor: 'n1')),
        ),
        seed: () => SeriesDiscoveryState(
          status: SeriesDiscoveryStatus.success,
          pages: [
            [_series('a')],
          ],
          nextCursor: 'c1',
          loadMoreFailed: true,
        ),
        build: buildCubit,
        act: (cubit) => cubit.load(),
        verify: (cubit) {
          expect(cubit.state.loadMoreFailed, isFalse);
          expect(cubit.state.nextCursor, 'n1');
        },
      );

      test('a page arriving after close is dropped', () async {
        final pages = StreamController<SeriesDiscoveryPage>();
        answerFirstPage(() => pages.stream);
        final cubit = buildCubit();
        final loading = cubit.load();
        await cubit.close();
        pages.add(_page([_series('late')]));
        await pages.close();
        await loading;
        expect(cubit.state.status, SeriesDiscoveryStatus.loading);
      });
    });

    group('loadMore', () {
      final firstPage = SeriesDiscoveryState(
        status: SeriesDiscoveryStatus.success,
        pages: [
          [_series('a')],
        ],
        nextCursor: 'c1',
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'appends the next page and its completion',
        setUp: () => answerPage(
          'c1',
          () => Stream.fromIterable([
            _page([_series('b')], nextCursor: 'c2'),
            _page([_series('b'), _series('c')], nextCursor: 'c2'),
          ]),
        ),
        seed: () => firstPage,
        build: buildCubit,
        act: (cubit) => cubit.loadMore(),
        expect: () => [
          firstPage.copyWith(isLoadingMore: true),
          isA<SeriesDiscoveryState>()
              .having(_ids, 'series', ['a', 'b'])
              .having((s) => s.nextCursor, 'nextCursor', 'c2')
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
          isA<SeriesDiscoveryState>().having(_ids, 'series', ['a', 'b', 'c']),
        ],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'shows a series that moved to a later page once',
        setUp: () => answerPage(
          'c1',
          () => Stream.value(_page([_series('a'), _series('b')])),
        ),
        seed: () => firstPage,
        build: buildCubit,
        act: (cubit) => cubit.loadMore(),
        verify: (cubit) => expect(_ids(cubit.state), ['a', 'b']),
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'stops asking after a failure until retried',
        setUp: () {
          var calls = 0;
          answerPage(
            'c1',
            () => calls++ == 0
                ? Stream.error(Exception('offline'))
                : Stream.value(_page([_series('b')])),
          );
        },
        seed: () => firstPage,
        build: buildCubit,
        act: (cubit) async {
          await cubit.loadMore();
          await cubit.loadMore();
          await cubit.retryLoadMore();
        },
        expect: () => [
          firstPage.copyWith(isLoadingMore: true),
          firstPage.copyWith(loadMoreFailed: true),
          firstPage,
          firstPage.copyWith(isLoadingMore: true),
          isA<SeriesDiscoveryState>()
              .having(_ids, 'series', ['a', 'b'])
              .having((s) => s.hasMore, 'hasMore', isFalse),
        ],
        errors: () => [isA<Exception>()],
        verify: (_) => verify(
          () => repository.discoverSeries(
            cursor: 'c1',
            limit: any(named: 'limit'),
          ),
        ).called(2),
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'does nothing after the last page',
        seed: () => firstPage.copyWith(nextCursor: () => null),
        build: buildCubit,
        act: (cubit) => cubit.loadMore(),
        expect: () => const <SeriesDiscoveryState>[],
      );

      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'does nothing while a page is on its way',
        seed: () => firstPage.copyWith(isLoadingMore: true),
        build: buildCubit,
        act: (cubit) => cubit.loadMore(),
        expect: () => const <SeriesDiscoveryState>[],
      );

      test('drops a page a refresh replaced', () async {
        final more = StreamController<SeriesDiscoveryPage>();
        answerPage('c1', () => more.stream);
        var loads = 0;
        answerFirstPage(
          () => Stream.value(
            loads++ == 0
                ? _page([_series('a')], nextCursor: 'c1')
                : _page([_series('fresh')]),
          ),
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        final paging = cubit.loadMore();
        await cubit.load();
        more.add(_page([_series('stale')]));
        await more.close();
        await paging;

        expect(_ids(cubit.state), ['fresh']);
      });

      test('the completed page keeps the page read after it', () async {
        final second = StreamController<SeriesDiscoveryPage>();
        answerFirstPage(
          () => Stream.value(_page([_series('a')], nextCursor: 'c1')),
        );
        answerPage('c1', () => second.stream);
        answerPage('c2', () => Stream.value(_page([_series('c')])));
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        final paging = cubit.loadMore();
        second.add(_page([_series('b'), _series('gone')], nextCursor: 'c2'));
        await pumpEventQueue();
        await cubit.loadMore();
        expect(_ids(cubit.state), ['a', 'b', 'gone', 'c']);

        second.add(_page([_series('b')], nextCursor: 'c2'));
        await second.close();
        await paging;

        expect(_ids(cubit.state), ['a', 'b', 'c']);
        expect(cubit.state.hasMore, isFalse);
      });
    });

    group('refreshProgress', () {
      blocTest<SeriesDiscoveryCubit, SeriesDiscoveryState>(
        'marks episodes watched since the page arrived',
        seed: () => SeriesDiscoveryState(
          status: SeriesDiscoveryStatus.success,
          pages: [
            [
              _series('a', episodeIds: ['e1', 'e2']),
            ],
          ],
        ),
        build: buildCubit,
        act: (cubit) {
          lastSeen['e2'] = DateTime(2026);
          cubit.refreshProgress();
        },
        expect: () => [
          isA<SeriesDiscoveryState>().having(
            (s) => s.watchedVideoIds,
            'watched',
            {'e2'},
          ),
        ],
      );
    });
  });

  group(SeriesDiscoveryState, () {
    group('nextEpisodeNumberOf', () {
      final found = _series('a', episodeIds: ['e1', 'e2', 'e3']);

      test('is the first episode not watched', () {
        expect(
          const SeriesDiscoveryState(
            watchedVideoIds: {'e1', 'e3'},
          ).nextEpisodeNumberOf(found),
          2,
        );
      });

      test('is null once every previewed episode is watched', () {
        expect(
          const SeriesDiscoveryState(
            watchedVideoIds: {'e1', 'e2', 'e3'},
          ).nextEpisodeNumberOf(found),
          isNull,
        );
      });
    });
  });
}
