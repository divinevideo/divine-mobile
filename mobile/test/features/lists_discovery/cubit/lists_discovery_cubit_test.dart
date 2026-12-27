// ABOUTME: Tests for ListsDiscoveryCubit: independent column loading,
// ABOUTME: own and blocked list exclusion, cursor paging, close guard.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_discovery_cubit.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockPeopleListsRepository extends Mock
    implements PeopleListsRepository {}

final String _viewer = 'f' * 64;
final String _author = 'a' * 64;

CuratedListSearchResult _videoList(
  String id, {
  String? pubkey,
  List<String> thumbnailUrls = const [],
}) => CuratedListSearchResult(
  CuratedList(
    id: id,
    name: 'List $id',
    pubkey: pubkey ?? _author,
    videoEventIds: const ['v1'],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    thumbnailUrls: thumbnailUrls,
  ),
);

PeopleListSearchResult _peopleList(String id) => PeopleListSearchResult(
  ownerPubkey: _author,
  list: UserList(
    id: id,
    name: 'People $id',
    pubkeys: [_author],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
);

List<String> _ids(List<CuratedListSearchResult> results) => [
  for (final result in results) result.list.id,
];

void main() {
  group('relay read budget', () {
    test('people-list reads wait as long as video-list reads', () {
      // Both columns of the Explore Lists tab read on the first query after
      // launch, while the startup syncs hold the relay pool. One budget for
      // both, or one column times out where the other waits.
      expect(
        kPublicPeopleListsRelayReadTimeout,
        equals(kPublicCuratedListsRelayReadTimeout),
      );
    });
  });

  group(ListsDiscoveryCubit, () {
    late _MockCuratedListRepository curatedRepository;
    late _MockPeopleListsRepository peopleRepository;

    setUp(() {
      curatedRepository = _MockCuratedListRepository();
      peopleRepository = _MockPeopleListsRepository();
    });

    ListsDiscoveryCubit buildCubit({
      ListsDiscoveryState? seed,
      bool Function(String)? blockFilter,
      bool videoInitializationFailed = false,
      bool excludeSeries = false,
    }) => ListsDiscoveryCubit(
      curatedListRepository: curatedRepository,
      peopleListsRepository: peopleRepository,
      viewerPubkey: _viewer,
      seed: seed,
      blockFilter: blockFilter,
      videoInitializationFailed: videoInitializationFailed,
      excludeSeries: excludeSeries,
    );

    /// Answers every video page with [next]'s lists, and no next page.
    void answerVideos(Stream<List<CuratedListSearchResult>> Function() next) {
      when(
        () => curatedRepository.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          cursor: any(named: 'cursor'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: any(named: 'excludeSeries'),
        ),
      ).thenAnswer(
        (_) => next().map((lists) => CuratedListDiscoveryPage(lists: lists)),
      );
    }

    /// Answers the video page at each cursor (null for the first) with the
    /// stream [pages] holds for it.
    void answerVideoPages(
      Map<String?, Stream<CuratedListDiscoveryPage> Function()> pages,
    ) {
      when(
        () => curatedRepository.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          cursor: any(named: 'cursor'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: any(named: 'excludeSeries'),
        ),
      ).thenAnswer(
        (invocation) => pages[invocation.namedArguments[#cursor]]!(),
      );
    }

    /// Answers every people page with [next]'s lists, and no next page.
    void answerPeople(
      Future<List<PeopleListSearchResult>> Function() next,
    ) {
      when(
        () => peopleRepository.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          cursor: any(named: 'cursor'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer(
        (_) => next().then((lists) => PeopleListDiscoveryPage(lists: lists)),
      );
    }

    /// Answers the people page at each cursor (null for the first) with what
    /// [pages] holds for it.
    void answerPeoplePages(
      Map<String?, Future<PeopleListDiscoveryPage> Function()> pages,
    ) {
      when(
        () => peopleRepository.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          cursor: any(named: 'cursor'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer(
        (invocation) => pages[invocation.namedArguments[#cursor]]!(),
      );
    }

    void verifyNoVideoDiscovery() => verifyNever(
      () => curatedRepository.discoverLists(
        onlyMadeInDivine: true,
        limit: any(named: 'limit'),
        relayLimit: any(named: 'relayLimit'),
        excludeAuthor: any(named: 'excludeAuthor'),
        maxThumbnails: any(named: 'maxThumbnails'),
      ),
    );

    group('series', () {
      setUp(() {
        answerVideos(() => Stream.value([_videoList('video')]));
        answerPeople(() async => const []);
      });

      test('asks for video lists without series when told to', () async {
        final cubit = buildCubit(excludeSeries: true);
        addTearDown(cubit.close);
        await cubit.load();
        verify(
          () => curatedRepository.discoverLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            excludeAuthor: any(named: 'excludeAuthor'),
            maxThumbnails: any(named: 'maxThumbnails'),
            excludeSeries: true,
          ),
        ).called(1);
      });

      test('keeps series among video lists by default', () async {
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        verify(
          () => curatedRepository.discoverLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            excludeAuthor: any(named: 'excludeAuthor'),
            maxThumbnails: any(named: 'maxThumbnails'),
          ),
        ).called(1);
      });
    });

    group('discovery visibility policy', () {
      setUp(() {
        answerVideos(() => const Stream.empty());
        answerPeople(() async => [_peopleList('crew')]);
      });

      test('loads people and video discovery together', () async {
        answerVideos(() => Stream.value([_videoList('video')]));
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        expect(_ids(cubit.state.videoLists), ['video']);
        expect(cubit.state.peopleLists.single.list.id, 'crew');
      });

      test(
        'failed video initialization keeps independent people query usable',
        () async {
          final cubit = buildCubit(videoInitializationFailed: true);
          addTearDown(cubit.close);
          await cubit.load();
          expect(cubit.state.videoInitializationFailed, isTrue);
          expect(cubit.state.videoStatus, ListsDiscoveryColumnStatus.failure);
          expect(cubit.state.peopleLists.single.list.id, 'crew');
          verifyNoVideoDiscovery();
        },
      );

      test('filters blocked authors', () async {
        final blocked = 'b' * 64;
        final eligible = [
          for (var i = 0; i < 5; i++) _videoList('eligible-$i'),
        ];
        answerVideos(
          () => Stream.value([
            _videoList('blocked', pubkey: blocked),
            ...eligible,
          ]),
        );
        final cubit = buildCubit(blockFilter: (author) => author == blocked);
        addTearDown(cubit.close);
        await cubit.load();
        expect(cubit.state.videoLists, eligible);
      });

      test(
        'a block refresh removes cards a superseded load cannot revive',
        () async {
          var blocked = false;
          final firstLoad = StreamController<List<CuratedListSearchResult>>();
          var calls = 0;
          answerVideos(
            () => calls++ == 0
                ? firstLoad.stream
                : Stream.value([_videoList('visible')]),
          );
          final cubit = buildCubit(blockFilter: (_) => blocked);
          addTearDown(cubit.close);
          final first = cubit.load();
          firstLoad.add([_videoList('visible')]);
          await pumpEventQueue();
          expect(_ids(cubit.state.videoLists), ['visible']);

          blocked = true;
          final refreshed = cubit.load();
          expect(cubit.state.videoLists, isEmpty);
          expect(cubit.state.peopleLists, isEmpty);
          await refreshed;
          firstLoad.add([_videoList('visible')]);
          await firstLoad.close();
          await first;
          expect(cubit.state.videoLists, isEmpty);
          expect(cubit.state.peopleLists, isEmpty);

          blocked = false;
          await cubit.load();
          expect(_ids(cubit.state.videoLists), ['visible']);
          expect(cubit.state.peopleLists.single.list.id, 'crew');
        },
      );
    });

    group('seeded construction', () {
      test('starts with both columns successful without touching relays', () {
        final cubit = buildCubit(
          seed: ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.success,
            peopleStatus: ListsDiscoveryColumnStatus.success,
            videoLists: [_videoList('fixture')],
          ),
        );
        addTearDown(cubit.close);

        expect(
          cubit.state.videoStatus,
          equals(ListsDiscoveryColumnStatus.success),
        );
        expect(
          cubit.state.peopleStatus,
          equals(ListsDiscoveryColumnStatus.success),
        );
        expect(_ids(cubit.state.videoLists), equals(['fixture']));
        verifyZeroInteractions(curatedRepository);
        verifyZeroInteractions(peopleRepository);
      });

      test(
        'refresh keeps seeded fixtures without any dependency calls',
        () async {
          final videos = [_videoList('fixture')];
          final people = [_peopleList('fixture')];
          final cubit = buildCubit(
            seed: ListsDiscoveryState(
              videoStatus: ListsDiscoveryColumnStatus.success,
              peopleStatus: ListsDiscoveryColumnStatus.success,
              videoLists: videos,
              peopleLists: people,
            ),
          );
          addTearDown(cubit.close);
          final seeded = cubit.state;

          await cubit.load();
          await cubit.load();

          expect(cubit.state, seeded);
          expect(cubit.state.videoLists, videos);
          expect(cubit.state.peopleLists, people);
          verifyZeroInteractions(curatedRepository);
          verifyZeroInteractions(peopleRepository);
        },
      );
    });

    group('load', () {
      for (final oldFails in [false, true]) {
        for (final freshFails in [false, true]) {
          test(
            'ignores an older people query after refresh '
            '(old fails: $oldFails, fresh fails: $freshFails)',
            () async {
              answerVideos(() => const Stream.empty());
              final oldQuery = Completer<List<PeopleListSearchResult>>();
              final freshQuery = Completer<List<PeopleListSearchResult>>();
              var calls = 0;
              answerPeople(
                () => calls++ == 0 ? oldQuery.future : freshQuery.future,
              );
              final cubit = buildCubit();
              addTearDown(cubit.close);

              final oldLoad = cubit.load();
              final freshLoad = cubit.load();
              if (freshFails) {
                freshQuery.completeError(Exception('new request failed'));
              } else {
                freshQuery.complete([_peopleList('fresh')]);
              }
              await freshLoad;
              final refreshed = cubit.state;
              expect(
                refreshed.peopleStatus,
                freshFails
                    ? ListsDiscoveryColumnStatus.failure
                    : ListsDiscoveryColumnStatus.success,
              );
              if (!freshFails) {
                expect(refreshed.peopleLists.single.list.id, 'fresh');
              }

              if (oldFails) {
                oldQuery.completeError(Exception('old request failed'));
              } else {
                oldQuery.complete([_peopleList('stale')]);
              }
              await oldLoad;

              expect(cubit.state, refreshed);
            },
          );
        }
      }

      for (final refreshFails in [false, true]) {
        test(
          'a refresh that finds no lists '
          '${refreshFails ? 'retains useful cards on error' : 'clears old cards on success'}',
          () async {
            var calls = 0;
            answerVideos(() {
              if (calls++ == 0) return Stream.value([_videoList('old')]);
              return refreshFails
                  ? Stream.error(Exception('refresh failed'))
                  : Stream.value(const []);
            });
            answerPeople(() async => const []);
            final cubit = buildCubit();
            addTearDown(cubit.close);

            await cubit.load();
            expect(_ids(cubit.state.videoLists), ['old']);
            await cubit.load();

            expect(cubit.state.videoStatus, ListsDiscoveryColumnStatus.success);
            expect(cubit.state.videoListsAwaitingThumbnails, isEmpty);
            if (refreshFails) {
              expect(_ids(cubit.state.videoLists), ['old']);
            } else {
              expect(cubit.state.videoLists, isEmpty);
            }
          },
        );
      }

      test('a failed people refresh keeps the cards already shown, without the '
          'error state', () async {
        answerVideos(() => const Stream.empty());
        var calls = 0;
        answerPeople(() async {
          if (calls++ == 0) return [_peopleList('old')];
          throw Exception('refresh failed');
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state.peopleLists.map((result) => result.list.id), [
          'old',
        ]);
        await cubit.load();

        expect(calls, equals(2));
        expect(cubit.state.peopleStatus, ListsDiscoveryColumnStatus.success);
        expect(cubit.state.peopleLists.map((result) => result.list.id), [
          'old',
        ]);
      });

      test(
        'a failed people refresh with no cards shown reports the error state',
        () async {
          answerVideos(() => const Stream.empty());
          var calls = 0;
          answerPeople(() async {
            if (calls++ == 0) return const <PeopleListSearchResult>[];
            throw Exception('refresh failed');
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();
          expect(cubit.state.peopleStatus, ListsDiscoveryColumnStatus.success);
          expect(cubit.state.peopleLists, isEmpty);
          await cubit.load();

          expect(cubit.state.peopleStatus, ListsDiscoveryColumnStatus.failure);
          expect(cubit.state.peopleLists, isEmpty);
        },
      );

      test('closing ignores a live people query already in flight', () async {
        final videoStream = StreamController<List<CuratedListSearchResult>>();
        answerVideos(() => videoStream.stream);
        final peopleQuery = Completer<List<PeopleListSearchResult>>();
        answerPeople(() => peopleQuery.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final loading = cubit.load();
        await pumpEventQueue();

        await cubit.close();
        final closed = cubit.state;
        // Still loading, so a late result would change it.
        expect(closed.peopleStatus, ListsDiscoveryColumnStatus.loading);
        expect(closed.videoLists, isEmpty);
        peopleQuery.complete([_peopleList('live')]);
        videoStream.add([_videoList('live')]);
        await videoStream.close();
        await loading;

        expect(cubit.state, closed);
      });

      test(
        "asks for the first page of each kind without the viewer's lists",
        () async {
          answerVideos(
            () => Stream.value([
              for (var i = 0; i < kListsDiscoveryPageSize; i++)
                _videoList('video-$i'),
            ]),
          );
          answerPeople(
            () async => [
              for (var i = 0; i < kListsDiscoveryPageSize; i++)
                _peopleList('people-$i'),
            ],
          );

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();

          verify(
            () => curatedRepository.discoverLists(
              onlyMadeInDivine: true,
              limit: kListsDiscoveryPageSize,
              relayLimit: kListsDiscoveryRelayFallbackLimit,
              excludeAuthor: _viewer,
            ),
          ).called(1);
          verify(
            () => peopleRepository.discoverPublicLists(
              onlyMadeInDivine: true,
              limit: kListsDiscoveryPageSize,
              relayLimit: kPublicListsRelayWindow,
              excludeAuthor: _viewer,
            ),
          ).called(1);
          expect(cubit.state.videoLists, hasLength(kListsDiscoveryPageSize));
          expect(cubit.state.peopleLists, hasLength(kListsDiscoveryPageSize));
          expect(cubit.state.hasMoreVideoLists, isFalse);
          expect(cubit.state.hasMorePeopleLists, isFalse);
        },
      );

      test(
        "keeps the repository's order and leaves out the viewer's lists",
        () async {
          answerVideos(
            () => Stream.value([
              _videoList('first'),
              _videoList('mine', pubkey: _viewer),
              _videoList('second'),
            ]),
          );
          answerPeople(() async => [_peopleList('crew')]);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();

          expect(
            cubit.state.videoStatus,
            equals(ListsDiscoveryColumnStatus.success),
          );
          expect(_ids(cubit.state.videoLists), equals(['first', 'second']));
          expect(
            cubit.state.peopleStatus,
            equals(ListsDiscoveryColumnStatus.success),
          );
          expect(cubit.state.peopleLists.single.list.name, 'People crew');
        },
      );

      test(
        'fails only the video column when its stream errors empty',
        () async {
          answerVideos(() => Stream.error(Exception('relay down')));
          answerPeople(() async => [_peopleList('crew')]);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();

          expect(
            cubit.state.videoStatus,
            equals(ListsDiscoveryColumnStatus.failure),
          );
          expect(
            cubit.state.peopleStatus,
            equals(ListsDiscoveryColumnStatus.success),
          );
          expect(cubit.state.peopleLists, hasLength(1));
        },
      );

      test(
        'keeps the lists and stops the shimmer when the stream errors '
        'after data',
        () async {
          final controller = StreamController<List<CuratedListSearchResult>>();
          answerVideos(() => controller.stream);
          answerPeople(() async => const []);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          final load = cubit.load();
          controller.add([_videoList('kept')]);
          await pumpEventQueue();
          controller.addError(Exception('relay hiccup'));
          await controller.close();
          await load;

          expect(
            cubit.state.videoStatus,
            equals(ListsDiscoveryColumnStatus.success),
          );
          expect(_ids(cubit.state.videoLists), equals(['kept']));
          expect(cubit.state.videoListsAwaitingThumbnails, isEmpty);
        },
      );

      test('fails only the people column when its query throws', () async {
        answerVideos(() => Stream.value([_videoList('one')]));
        answerPeople(() async => throw Exception('relay down'));

        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.load();

        expect(
          cubit.state.videoStatus,
          equals(ListsDiscoveryColumnStatus.success),
        );
        expect(cubit.state.videoLists, hasLength(1));
        expect(
          cubit.state.peopleStatus,
          equals(ListsDiscoveryColumnStatus.failure),
        );
      });

      test('marks thumbnails pending until the stream ends', () async {
        final controller = StreamController<List<CuratedListSearchResult>>();
        answerVideos(() => controller.stream);
        answerPeople(() async => const []);

        final cubit = buildCubit();
        addTearDown(cubit.close);

        final load = cubit.load();
        controller.add([_videoList('a')]);
        await pumpEventQueue();

        expect(cubit.state.videoLists, hasLength(1));
        expect(cubit.state.videoListsAwaitingThumbnails, {
          cubit.state.videoLists.single.list.authorScopedId,
        });

        controller.add([
          _videoList('a', thumbnailUrls: const ['https://example.com/t.jpg']),
        ]);
        await controller.close();
        await load;

        expect(cubit.state.videoListsAwaitingThumbnails, isEmpty);
        expect(cubit.state.videoLists.single.list.thumbnailUrls, isNotEmpty);
      });

      test(
        'completes a superseded load future when a refresh cancels it',
        () async {
          final first = StreamController<List<CuratedListSearchResult>>();
          final second = StreamController<List<CuratedListSearchResult>>();
          var call = 0;
          answerVideos(() => call++ == 0 ? first.stream : second.stream);
          answerPeople(() async => const []);

          final cubit = buildCubit();
          addTearDown(cubit.close);

          // BlocProvider.create fires this one and never awaits it.
          var firstDone = false;
          unawaited(cubit.load().then((_) => firstDone = true));
          await pumpEventQueue();

          // RefreshIndicator fires this one and does await it.
          var secondDone = false;
          unawaited(cubit.load().then((_) => secondDone = true));
          await pumpEventQueue();

          second.add([_videoList('fresh')]);
          await second.close();
          await pumpEventQueue();

          expect(secondDone, isTrue);
          expect(
            firstDone,
            isTrue,
            reason:
                'cancel() fires no onDone, so the superseded latch must be '
                'released by the load that supersedes it',
          );
          await first.close();
        },
      );

      test('drops emissions after close without throwing', () async {
        final controller = StreamController<List<CuratedListSearchResult>>();
        answerVideos(() => controller.stream);
        answerPeople(() async => const []);

        final cubit = buildCubit();
        final load = cubit.load();
        await pumpEventQueue();
        await cubit.close();

        controller.add([_videoList('late')]);
        await controller.close();

        await expectLater(load, completes);
        await controller.done;
      });
    });

    group('paging', () {
      CuratedListDiscoveryPage videoPage(
        List<String> ids, {
        String? next,
        String? pubkey,
      }) => CuratedListDiscoveryPage(
        lists: [for (final id in ids) _videoList(id, pubkey: pubkey)],
        nextCursor: next,
      );

      Future<PeopleListDiscoveryPage> peoplePage(
        List<String> ids, {
        String? next,
      }) async => PeopleListDiscoveryPage(
        lists: [for (final id in ids) _peopleList(id)],
        nextCursor: next,
      );

      List<String> peopleIds(ListsDiscoveryState state) => [
        for (final result in state.peopleLists) result.list.id,
      ];

      test(
        'asks both sources for lists made in Divine alone, on every page',
        () async {
          answerVideoPages({
            null: () => Stream.value(videoPage(['a'], next: 'v2')),
            'v2': () => Stream.value(videoPage(['b'])),
          });
          answerPeoplePages({
            null: () => peoplePage(['c'], next: 'p2'),
            'p2': () => peoplePage(['d']),
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();
          await cubit.loadMoreVideoLists();
          await cubit.loadMorePeopleLists();

          expect(_ids(cubit.state.videoLists), ['a', 'b']);
          expect(peopleIds(cubit.state), ['c', 'd']);
          for (final cursor in [null, 'v2']) {
            verify(
              () => curatedRepository.discoverLists(
                limit: kListsDiscoveryPageSize,
                relayLimit: kListsDiscoveryRelayFallbackLimit,
                cursor: cursor,
                excludeAuthor: _viewer,
                onlyMadeInDivine: true,
              ),
            ).called(1);
          }
          for (final cursor in [null, 'p2']) {
            verify(
              () => peopleRepository.discoverPublicLists(
                limit: kListsDiscoveryPageSize,
                relayLimit: kPublicListsRelayWindow,
                cursor: cursor,
                excludeAuthor: _viewer,
                onlyMadeInDivine: true,
              ),
            ).called(1);
          }
        },
      );

      test(
        'appends the next video page at its cursor, without the lists an '
        'earlier page showed',
        () async {
          answerVideoPages({
            null: () => Stream.value(videoPage(['a', 'b'], next: 'p2')),
            'p2': () => Stream.value(videoPage(['b', 'c'], next: 'p3')),
            'p3': () => Stream.value(videoPage(['d'])),
          });
          answerPeople(() async => const []);
          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();
          expect(_ids(cubit.state.videoLists), ['a', 'b']);
          expect(cubit.state.hasMoreVideoLists, isTrue);

          await cubit.loadMoreVideoLists();
          expect(_ids(cubit.state.videoLists), ['a', 'b', 'c']);
          expect(cubit.state.videoNextCursor, 'p3');

          await cubit.loadMoreVideoLists();
          expect(_ids(cubit.state.videoLists), ['a', 'b', 'c', 'd']);
          expect(cubit.state.hasMoreVideoLists, isFalse);
          expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.idle);

          await cubit.loadMoreVideoLists();
          verify(
            () => curatedRepository.discoverLists(
              onlyMadeInDivine: true,
              limit: kListsDiscoveryPageSize,
              relayLimit: kListsDiscoveryRelayFallbackLimit,
              cursor: 'p2',
              excludeAuthor: _viewer,
            ),
          ).called(1);
          verify(
            () => curatedRepository.discoverLists(
              onlyMadeInDivine: true,
              limit: kListsDiscoveryPageSize,
              relayLimit: kListsDiscoveryRelayFallbackLimit,
              cursor: 'p3',
              excludeAuthor: _viewer,
            ),
          ).called(1);
        },
      );

      test(
        'appends the next people page at its cursor, without the lists an '
        'earlier page showed',
        () async {
          answerVideos(Stream.empty);
          answerPeoplePages({
            null: () => peoplePage(['a', 'b'], next: 'p2'),
            'p2': () => peoplePage(['b', 'c']),
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.load();
          expect(peopleIds(cubit.state), ['a', 'b']);
          expect(cubit.state.hasMorePeopleLists, isTrue);

          await cubit.loadMorePeopleLists();
          expect(peopleIds(cubit.state), ['a', 'b', 'c']);
          expect(cubit.state.hasMorePeopleLists, isFalse);

          await cubit.loadMorePeopleLists();
          verify(
            () => peopleRepository.discoverPublicLists(
              onlyMadeInDivine: true,
              limit: kListsDiscoveryPageSize,
              relayLimit: kPublicListsRelayWindow,
              cursor: 'p2',
              excludeAuthor: _viewer,
            ),
          ).called(1);
        },
      );

      test('keeps the previous cap for relay fallback people lists', () async {
        answerVideos(Stream.empty);
        answerPeople(
          () async => [
            for (var i = 0; i < 60; i++) _peopleList('list-$i'),
          ],
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        expect(peopleIds(cubit.state), [
          for (var i = 0; i < 50; i++) 'list-$i',
        ]);
        expect(cubit.state.hasMorePeopleLists, isFalse);
      });

      test('asks for a page only once while it loads', () async {
        final second = Completer<PeopleListDiscoveryPage>();
        answerVideos(Stream.empty);
        answerPeoplePages({
          null: () => peoplePage(['a'], next: 'p2'),
          'p2': () => second.future,
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        final loading = cubit.loadMorePeopleLists();
        expect(cubit.state.peopleMoreStatus, ListsDiscoveryMoreStatus.loading);
        await cubit.loadMorePeopleLists();
        second.complete(await peoplePage(['b']));
        await loading;

        expect(peopleIds(cubit.state), ['a', 'b']);
        verify(
          () => peopleRepository.discoverPublicLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            cursor: 'p2',
            excludeAuthor: any(named: 'excludeAuthor'),
          ),
        ).called(1);
      });

      test(
        'keeps the cards when a later page fails, and asks again only on '
        'a retry',
        () async {
          var failures = 1;
          answerPeople(() async => const []);
          answerVideoPages({
            null: () => Stream.value(videoPage(['a'], next: 'p2')),
            'p2': () => failures-- > 0
                ? Stream.error(Exception('index down'))
                : Stream.value(videoPage(['b'])),
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);
          await cubit.load();

          await cubit.loadMoreVideoLists();
          expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.failure);
          expect(_ids(cubit.state.videoLists), ['a']);
          expect(cubit.state.videoNextCursor, 'p2');

          await cubit.loadMoreVideoLists();
          expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.failure);

          await cubit.loadMoreVideoLists(retry: true);
          expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.idle);
          expect(_ids(cubit.state.videoLists), ['a', 'b']);
        },
      );

      test(
        'reports a failed later people page and keeps its cursor',
        () async {
          answerVideos(Stream.empty);
          answerPeoplePages({
            null: () => peoplePage(['a'], next: 'p2'),
            'p2': () async => throw Exception('index down'),
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);
          await cubit.load();

          await cubit.loadMorePeopleLists();

          expect(
            cubit.state.peopleMoreStatus,
            ListsDiscoveryMoreStatus.failure,
          );
          expect(cubit.state.peopleStatus, ListsDiscoveryColumnStatus.success);
          expect(peopleIds(cubit.state), ['a']);
          expect(cubit.state.peopleNextCursor, 'p2');
        },
      );

      test(
        "goes on to the next page when the viewer's own lists fill one",
        () async {
          answerPeople(() async => const []);
          answerVideoPages({
            null: () =>
                Stream.value(videoPage(['mine'], pubkey: _viewer, next: 'p2')),
            'p2': () => Stream.value(videoPage(['theirs'])),
          });
          final states = <ListsDiscoveryState>[];
          final cubit = buildCubit();
          addTearDown(cubit.close);
          final subscription = cubit.stream.listen(states.add);
          addTearDown(subscription.cancel);

          await cubit.load();
          await pumpEventQueue();

          expect(_ids(cubit.state.videoLists), ['theirs']);
          expect(cubit.state.videoStatus, ListsDiscoveryColumnStatus.success);
          expect(
            states.where(
              (state) =>
                  state.videoStatus == ListsDiscoveryColumnStatus.success &&
                  state.videoLists.isEmpty,
            ),
            isEmpty,
            reason: 'an empty first page must not read as "no lists"',
          );
        },
      );

      test('can continue after a run of empty people pages', () async {
        answerVideos(Stream.empty);
        answerPeoplePages({
          for (var i = 0; i < kListsDiscoveryMaxEmptyPages; i++)
            if (i == 0)
              null: () => peoplePage([], next: 'p1')
            else
              'p$i': () => peoplePage([], next: 'p${i + 1}'),
          'p$kListsDiscoveryMaxEmptyPages': () => peoplePage(['visible']),
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.load();

        expect(cubit.state.peopleStatus, ListsDiscoveryColumnStatus.success);
        expect(cubit.state.peopleLists, isEmpty);
        expect(cubit.state.peopleMoreStatus, ListsDiscoveryMoreStatus.paused);
        verify(
          () => peopleRepository.discoverPublicLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            cursor: any(named: 'cursor'),
            excludeAuthor: any(named: 'excludeAuthor'),
          ),
        ).called(kListsDiscoveryMaxEmptyPages);

        await cubit.loadMorePeopleLists();
        expect(peopleIds(cubit.state), ['visible']);
        expect(cubit.state.hasMorePeopleLists, isFalse);
      });

      test('pauses video paging after consecutive duplicate pages', () async {
        answerPeople(() async => const []);
        answerVideoPages({
          null: () => Stream.value(videoPage(['a'], next: 'p1')),
          for (var i = 1; i <= kListsDiscoveryMaxEmptyPages; i++)
            'p$i': () => Stream.value(videoPage(['a'], next: 'p${i + 1}')),
          'p${kListsDiscoveryMaxEmptyPages + 1}': () =>
              Stream.value(videoPage(['b'])),
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.loadMoreVideoLists();

        expect(_ids(cubit.state.videoLists), ['a']);
        expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.paused);
        expect(
          cubit.state.videoNextCursor,
          'p${kListsDiscoveryMaxEmptyPages + 1}',
        );

        await cubit.loadMoreVideoLists();
        expect(_ids(cubit.state.videoLists), ['a', 'b']);
        expect(cubit.state.hasMoreVideoLists, isFalse);
      });

      test('can retry people discovery after an empty first page', () async {
        answerVideos(Stream.empty);
        var failures = 1;
        answerPeoplePages({
          null: () => peoplePage([], next: 'p2'),
          'p2': () async {
            if (failures-- > 0) throw Exception('index down');
            return peoplePage(['visible']);
          },
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        expect(cubit.state.peopleMoreStatus, ListsDiscoveryMoreStatus.failure);
        expect(cubit.state.peopleNextCursor, 'p2');
        await cubit.loadMorePeopleLists(retry: true);

        expect(peopleIds(cubit.state), ['visible']);
        expect(cubit.state.peopleStatus, ListsDiscoveryColumnStatus.success);
      });

      test('can retry video discovery after an empty first page', () async {
        answerPeople(() async => const []);
        var failures = 1;
        answerVideoPages({
          null: () => Stream.value(videoPage([], next: 'p2')),
          'p2': () => failures-- > 0
              ? Stream.error(Exception('index down'))
              : Stream.value(videoPage(['visible'])),
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();

        expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.failure);
        expect(cubit.state.videoNextCursor, 'p2');
        await cubit.loadMoreVideoLists(retry: true);

        expect(_ids(cubit.state.videoLists), ['visible']);
        expect(cubit.state.videoStatus, ListsDiscoveryColumnStatus.success);
      });

      test(
        'completes and drops the cards of an earlier page while a later '
        'one shows',
        () async {
          final first = StreamController<CuratedListDiscoveryPage>();
          answerPeople(() async => const []);
          answerVideoPages({
            null: () => first.stream,
            'p2': () => Stream.value(videoPage(['c'])),
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);

          final load = cubit.load();
          first.add(videoPage(['a', 'b'], next: 'p2'));
          await pumpEventQueue();
          await cubit.loadMoreVideoLists();
          expect(_ids(cubit.state.videoLists), ['a', 'b', 'c']);
          final firstPageKeys = {
            for (final result in cubit.state.videoLists.take(2))
              result.list.authorScopedId,
          };
          expect(cubit.state.videoListsAwaitingThumbnails, firstPageKeys);

          // The first page completes from relays: b turned out private.
          first.add(
            CuratedListDiscoveryPage(
              lists: [
                _videoList(
                  'a',
                  thumbnailUrls: const ['https://example.com/a.jpg'],
                ),
              ],
              nextCursor: 'p2',
            ),
          );
          await first.close();
          await load;

          expect(_ids(cubit.state.videoLists), ['a', 'c']);
          expect(
            cubit.state.videoLists.first.list.thumbnailUrls,
            isNotEmpty,
          );
          expect(cubit.state.videoListsAwaitingThumbnails, isEmpty);
          expect(cubit.state.hasMoreVideoLists, isFalse);
        },
      );

      test('a refresh starts over from the first page', () async {
        answerPeople(() async => const []);
        var firstPages = 0;
        answerVideoPages({
          null: () {
            final id = firstPages++ == 0 ? 'a' : 'fresh';
            return Stream.value(videoPage([id], next: 'p2'));
          },
          'p2': () => Stream.value(videoPage(['b'])),
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.loadMoreVideoLists();
        expect(_ids(cubit.state.videoLists), ['a', 'b']);

        await cubit.load();

        expect(_ids(cubit.state.videoLists), ['fresh']);
        expect(cubit.state.videoNextCursor, 'p2');
      });

      test('a refresh drops the pages of the load it replaces', () async {
        final stale = StreamController<CuratedListDiscoveryPage>();
        answerPeople(() async => const []);
        var firstPages = 0;
        answerVideoPages({
          null: () {
            final id = firstPages++ == 0 ? 'a' : 'fresh';
            return Stream.value(videoPage([id], next: 'p2'));
          },
          'p2': () => stale.stream,
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.load();
        final staleMore = cubit.loadMoreVideoLists();
        await pumpEventQueue();

        await cubit.load();
        stale.add(videoPage(['stale']));
        await stale.close();
        await staleMore;

        expect(_ids(cubit.state.videoLists), ['fresh']);
        expect(cubit.state.videoMoreStatus, ListsDiscoveryMoreStatus.idle);
      });

      test('does not page a seeded gallery', () async {
        final cubit = buildCubit(
          seed: const ListsDiscoveryState(
            videoNextCursor: 'p2',
            peopleNextCursor: 'p2',
          ),
        );
        addTearDown(cubit.close);

        await cubit.loadMoreVideoLists();
        await cubit.loadMorePeopleLists();

        verifyZeroInteractions(curatedRepository);
        verifyZeroInteractions(peopleRepository);
      });

      test('does not page video lists whose initialization failed', () async {
        final cubit = buildCubit(
          videoInitializationFailed: true,
          seed: const ListsDiscoveryState(videoNextCursor: 'p2'),
        );
        addTearDown(cubit.close);

        await cubit.loadMoreVideoLists();

        verifyZeroInteractions(curatedRepository);
      });
    });
  });
}
