// ABOUTME: Unit tests for VideoListsCubit: the lists it reads for the info
// ABOUTME: sheet, their thumbnails, a failed read, and close mid-read.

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

void main() {
  group(VideoListsCubit, () {
    late _MockCuratedListRepository repository;

    setUp(() {
      repository = _MockCuratedListRepository();
    });

    blocTest<VideoListsCubit, VideoListsState>(
      'emits the lists, then the lists with their first thumbnail',
      setUp: () {
        when(
          () => repository.fetchPublicListsHolding(_video),
        ).thenAnswer((_) async => [_list('a'), _list('b')]);
        when(
          () => repository.resolveListThumbnails(
            [_list('a'), _list('b')],
            maxThumbnails: 1,
          ),
        ).thenAnswer(
          (_) async => [
            _list('a', thumbnailUrls: ['https://cdn.example/a.jpg']),
            _list('b'),
          ],
        );
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => [
        VideoListsState(lists: [_list('a'), _list('b')]),
        VideoListsState(
          lists: [
            _list('a', thumbnailUrls: ['https://cdn.example/a.jpg']),
            _list('b'),
          ],
        ),
      ],
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'stays empty and resolves no thumbnails when no list holds the video',
      setUp: () {
        when(
          () => repository.fetchPublicListsHolding(_video),
        ).thenAnswer((_) async => const []);
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => const <VideoListsState>[],
      verify: (_) => verifyNever(
        () => repository.resolveListThumbnails(
          any(),
          maxThumbnails: any(named: 'maxThumbnails'),
        ),
      ),
    );

    blocTest<VideoListsCubit, VideoListsState>(
      'keeps the lists when resolving thumbnails throws, and reports it',
      setUp: () {
        when(
          () => repository.fetchPublicListsHolding(_video),
        ).thenAnswer((_) async => [_list('a')]);
        when(
          () => repository.resolveListThumbnails(
            any(),
            maxThumbnails: any(named: 'maxThumbnails'),
          ),
        ).thenThrow(StateError('resolver broke'));
      },
      build: () => VideoListsCubit(repository: repository, video: _video),
      expect: () => [
        VideoListsState(lists: [_list('a')]),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (error) => error.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );

    test('emits nothing once closed while the read runs', () async {
      final read = Completer<List<CuratedList>>();
      when(
        () => repository.fetchPublicListsHolding(_video),
      ).thenAnswer((_) => read.future);
      final cubit = VideoListsCubit(repository: repository, video: _video);
      final states = <VideoListsState>[];
      final subscription = cubit.stream.listen(states.add);

      await cubit.close();
      read.complete([_list('a')]);
      await pumpEventQueue();

      expect(read.isCompleted, isTrue);
      expect(states, isEmpty);
      await subscription.cancel();
    });
  });
}
