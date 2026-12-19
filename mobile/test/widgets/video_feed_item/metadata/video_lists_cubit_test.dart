// ABOUTME: Unit tests for VideoListsCubit: the lists it reads, thumbnails for
// ABOUTME: the shown ones, completeness, a failed read, and close mid-read.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

const _video = CuratedListVideo(
  eventId: 'f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0f0',
  address: '34236:0000000000000000000000000000000000000000000000000000000000000001:d',
);

CuratedList _list(String id, {List<String> thumbnailUrls = const []}) =>
    CuratedList(
      id: id,
      name: id,
      pubkey:
          '0000000000000000000000000000000000000000000000000000000000000002',
      videoEventIds: [_video.address!],
      createdAt: DateTime.utc(2026, 11),
      updatedAt: DateTime.utc(2026, 11),
      thumbnailUrls: thumbnailUrls,
    );

CuratedList _withThumbnail(String id) =>
    _list(id, thumbnailUrls: ['https://cdn.example/$id.jpg']);

void main() {
  group(VideoListsCubit, () {
    late _MockCuratedListRepository repository;

    setUp(() {
      repository = _MockCuratedListRepository();
    });

    void answerLists(List<CuratedList> lists, {bool isComplete = true}) {
      when(() => repository.fetchPublicListsHolding(_video)).thenAnswer(
        (_) async => ListsHoldingVideo(lists: lists, isComplete: isComplete),
      );
    }

    test('starts loading with no lists', () {
      answerLists(const []);
      final cubit = VideoListsCubit(repository: repository, video: _video);
      addTearDown(cubit.close);

      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.lists, isEmpty);
    });

    test('emits the chosen cover for an unchanged list', () async {
      final episode = VideoEvent(
        id: _video.eventId,
        pubkey:
            '0000000000000000000000000000000000000000000000000000000000000001',
        createdAt: 1778000000,
        timestamp: DateTime.utc(2026),
        content: '',
        addressableDTag: 'd',
        eventKind: 34236,
        thumbnailUrl: 'https://example.com/cover.jpg',
      );
      final list = _list('series').copyWith(
        pubkey: episode.pubkey,
        thumbnailEventId: episode.addressableId,
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      answerLists([list]);
      when(() => repository.resolveListCovers([list])).thenAnswer(
        (_) async => (lists: [list], covers: {_video.address!: episode}),
      );
      final cubit = VideoListsCubit(repository: repository, video: _video);
      addTearDown(cubit.close);
      await pumpEventQueue();
      expect(cubit.state.covers[list.coverEpisode], same(episode));
    });

    blocTest<VideoListsCubit, VideoListsState>(
      'emits the lists, then the lists with their first thumbnail',
      setUp: () {
        answerLists([_list('a'), _list('b')]);
        when(
          () => repository.resolveListCovers([
            _list('a'),
            _list('b'),
          ]),
        ).thenAnswer(
          (_) async => (
            lists: [_withThumbnail('a'), _list('b')],
            covers: const <String, VideoEvent>{},
          ),
        );
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => [
        VideoListsState(lists: [_list('a'), _list('b')], isLoading: false),
        VideoListsState(
          lists: [_withThumbnail('a'), _list('b')],
          isLoading: false,
        ),
      ],
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'resolves thumbnails only for the first thumbnailCount lists',
      setUp: () {
        answerLists([_list('a'), _list('b'), _list('c')]);
        when(
          () => repository.resolveListCovers([
            _list('a'),
            _list('b'),
          ]),
        ).thenAnswer(
          (_) async => (
            lists: [_withThumbnail('a'), _withThumbnail('b')],
            covers: const <String, VideoEvent>{},
          ),
        );
      },
      build: () => VideoListsCubit(
        repository: repository,
        video: _video,
        thumbnailCount: 2,
      ),
      skip: 1,
      expect: () => [
        VideoListsState(
          lists: [_withThumbnail('a'), _withThumbnail('b'), _list('c')],
          isLoading: false,
        ),
      ],
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'keeps a read that may have missed lists marked incomplete',
      setUp: () {
        answerLists([_list('a')], isComplete: false);
        when(
          () => repository.resolveListCovers(
            any(),
          ),
        ).thenAnswer((invocation) async {
          return (
            lists: invocation.positionalArguments.single as List<CuratedList>,
            covers: const <String, VideoEvent>{},
          );
        });
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => [
        VideoListsState(
          lists: [_list('a')],
          isComplete: false,
          isLoading: false,
        ),
      ],
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'ends loading and resolves no thumbnails when no list holds the video',
      setUp: () => answerLists(const []),
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => const [VideoListsState(isLoading: false)],
      verify: (_) => verifyNever(
        () => repository.resolveListCovers(
          any(),
        ),
      ),
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'keeps the lists when resolving thumbnails throws, and reports it',
      setUp: () {
        answerLists([_list('a')]);
        when(
          () => repository.resolveListCovers(
            any(),
          ),
        ).thenThrow(StateError('resolver broke'));
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => [
        VideoListsState(lists: [_list('a')], isLoading: false),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'ends loading when the read throws, and reports it',
      setUp: () {
        when(
          () => repository.fetchPublicListsHolding(_video),
        ).thenAnswer((_) async => throw StateError('read broke'));
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => const [VideoListsState(isLoading: false)],
      errors: () => [isA<Reportable<Object>>()],
    );

    test('emits nothing once closed while the read runs', () async {
      final read = Completer<ListsHoldingVideo>();
      when(
        () => repository.fetchPublicListsHolding(_video),
      ).thenAnswer((_) => read.future);
      final cubit = VideoListsCubit(repository: repository, video: _video);
      final states = <VideoListsState>[];
      final subscription = cubit.stream.listen(states.add);

      await cubit.close();
      read.complete(ListsHoldingVideo(lists: [_list('a')], isComplete: true));
      await pumpEventQueue();

      expect(read.isCompleted, isTrue);
      expect(states, isEmpty);
      await subscription.cancel();
    });
  });
}
