import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/watch_history/watch_history_cubit.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockSeenVideosService extends Mock implements SeenVideosService {}

class _MockVideosRepository extends Mock implements VideosRepository {}

void main() {
  group(WatchHistoryCubit, () {
    late _MockSeenVideosService seenVideosService;
    late _MockVideosRepository videosRepository;
    late StreamController<String> removedVideoIds;

    /// IDs asked for, one entry per request.
    late List<List<String>> requests;

    setUpAll(() => registerFallbackValue(_video('any')));

    setUp(() {
      seenVideosService = _MockSeenVideosService();
      videosRepository = _MockVideosRepository();
      removedVideoIds = StreamController<String>.broadcast();
      addTearDown(removedVideoIds.close);
      requests = [];
      when(seenVideosService.initialize).thenAnswer((_) async {});
      when(
        () => videosRepository.removedVideoIds,
      ).thenAnswer((_) => removedVideoIds.stream);
    });

    WatchHistoryCubit buildCubit({
      bool Function(String videoId)? isVideoBroken,
    }) {
      final cubit = WatchHistoryCubit(
        seenVideosService: seenVideosService,
        videosRepository: videosRepository,
        isVideoBroken: isVideoBroken ?? (_) => false,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    /// The service builds a new list on every call.
    void watched(List<String> ids) => when(
      seenVideosService.getSeenVideoIdsByRecency,
    ).thenAnswer((_) => [...ids]);

    void answerWith(
      FutureOr<List<VideoEvent>> Function(List<String> ids) answer,
    ) =>
        when(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: false,
            requireApi: true,
          ),
        ).thenAnswer((invocation) async {
          final ids = invocation.positionalArguments.single as List<String>;
          requests.add(ids);
          return answer(ids);
        });

    /// The only videos the repository now calls blocked.
    void block(Set<String> ids) =>
        when(() => videosRepository.isBlocked(any())).thenAnswer(
          (call) => ids.contains(
            (call.positionalArguments.single as VideoEvent).id,
          ),
        );

    List<String> shownIds(WatchHistoryCubit cubit) => [
      for (final video in cubit.state.videos) video.id,
    ];

    group('load', () {
      test('shows the first page in the order it was watched', () async {
        final ids = _ids(50);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();

        await cubit.load();

        expect(cubit.state.status, WatchHistoryStatus.loaded);
        expect(shownIds(cubit), ids.take(WatchHistoryCubit.pageSize));
        expect(cubit.state.hasMore, isTrue);
        expect(requests, hasLength(1));
      });

      test('settles as empty without a request when nothing was '
          'watched', () async {
        watched([]);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();

        await cubit.load();

        expect(cubit.state.status, WatchHistoryStatus.loaded);
        expect(cubit.state.canClear, isFalse);
        expect(requests, isEmpty);
      });

      test('reads past any number of videos that are gone', () async {
        final ids = _ids(300);
        watched(ids);
        // Only the oldest page is left, such as after blocking a creator.
        final left = ids.skip(8 * WatchHistoryCubit.pageSize).toList();
        answerWith((page) => page.where(left.contains).map(_video).toList());
        final cubit = buildCubit();

        await cubit.load();

        expect(shownIds(cubit), left);
        expect(cubit.state.hasMore, isFalse);
      });

      test('fails instead of looking empty when offline', () async {
        watched(_ids(3));
        answerWith((_) => throw const VideoApiReadUnavailableException());
        final cubit = buildCubit();

        await cubit.load();

        expect(cubit.state.status, WatchHistoryStatus.failure);
        expect(cubit.state.canClear, isTrue);
      });

      test('reads past videos the grid hides as broken', () async {
        final ids = _ids(WatchHistoryCubit.pageSize + 4);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final broken = ids.take(WatchHistoryCubit.pageSize).toSet();
        final cubit = buildCubit(isVideoBroken: broken.contains);

        await cubit.load();

        expect(shownIds(cubit), ids.skip(WatchHistoryCubit.pageSize));
      });

      test('recovers when retried after an offline start', () async {
        final ids = _ids(3);
        watched(ids);
        answerWith((_) => throw const VideoApiReadUnavailableException());
        final cubit = buildCubit();
        await cubit.load();
        answerWith((ids) => ids.map(_video).toList());

        await cubit.load();

        expect(cubit.state.status, WatchHistoryStatus.loaded);
        expect(shownIds(cubit), ids);
      });

      test('finishes a refresh that found nothing new', () async {
        watched(_ids(50));
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();

        await cubit.load();

        expect(cubit.state.isRefreshing, isFalse);
        await cubit.loadMore();
        expect(cubit.state.videos, hasLength(50));
      });

      test('keeps the videos on screen when a refresh fails', () async {
        final ids = _ids(3);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();
        answerWith((_) => throw const VideoApiReadUnavailableException());

        await cubit.load();

        expect(cubit.state.status, WatchHistoryStatus.loaded);
        expect(shownIds(cubit), ids);
        expect(cubit.state.isRefreshing, isFalse);
        expect(cubit.state.loadFailures, 1);
      });
    });

    group('loadMore', () {
      test('appends the next page until the history ends', () async {
        final ids = _ids(50);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();

        await cubit.loadMore();

        expect(shownIds(cubit), ids);
        expect(cubit.state.hasMore, isFalse);
      });

      test('asks for the same page again after a failure', () async {
        final ids = _ids(50);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();
        answerWith((_) => throw const VideoApiReadUnavailableException());
        await cubit.loadMore();
        expect(cubit.state.loadFailures, 1);
        expect(cubit.state.isLoadingMore, isFalse);

        answerWith((ids) => ids.map(_video).toList());
        await cubit.loadMore();

        expect(shownIds(cubit), ids);
      });

      test('shows a video edited after it was watched once', () async {
        final ids = _ids(50);
        watched(ids);
        answerWith(
          (page) => [for (final id in page) _video(id, dTag: _dTag(ids, id))],
        );
        final cubit = buildCubit();
        await cubit.load();

        await cubit.loadMore();

        // The last ID is an older revision of the first one.
        expect(shownIds(cubit), ids.take(49));
      });

      test('drops a page that arrives after the history was cleared', () async {
        watched(_ids(50));
        answerWith((ids) => ids.map(_video).toList());
        when(seenVideosService.clearSeenVideos).thenAnswer((_) async {});
        final cubit = buildCubit();
        await cubit.load();
        final page = Completer<List<VideoEvent>>();
        answerWith((_) => page.future);
        final loading = cubit.loadMore();

        await cubit.clear();
        page.complete([_video(_ids(1).single)]);
        await loading;

        expect(cubit.state.videos, isEmpty);
      });
    });

    group('clear', () {
      test('deletes the history and empties the screen', () async {
        watched(_ids(3));
        answerWith((ids) => ids.map(_video).toList());
        when(seenVideosService.clearSeenVideos).thenAnswer((_) async {});
        final cubit = buildCubit();
        await cubit.load();

        await cubit.clear();

        verify(seenVideosService.clearSeenVideos).called(1);
        expect(cubit.state.videos, isEmpty);
        expect(cubit.state.canClear, isFalse);
      });

      test('keeps the videos and reports it when deleting fails', () async {
        final ids = _ids(3);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        when(seenVideosService.clearSeenVideos).thenThrow(Exception('locked'));
        final cubit = buildCubit();
        await cubit.load();

        await cubit.clear();

        expect(shownIds(cubit), ids);
        expect(cubit.state.clearFailures, 1);
      });
    });

    group('applyBlocklist', () {
      test('drops blocked videos at once and keeps order and depth', () async {
        final ids = _ids(100);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();
        await cubit.loadMore();
        // Watching from the player reorders the stored history.
        watched(ids.reversed.toList());
        final blocked = ids.take(30).toSet();
        final reread = Completer<void>();
        answerWith((ids) async {
          await reread.future;
          return [
            for (final id in ids)
              if (!blocked.contains(id)) _video(id),
          ];
        });

        block(blocked);

        final applying = cubit.applyBlocklist();
        final visible = ids.take(2 * WatchHistoryCubit.pageSize).skip(30);
        expect(shownIds(cubit), visible);
        reread.complete();
        await applying;

        expect(shownIds(cubit), visible);
        expect(cubit.state.isRefreshing, isFalse);
        expect(cubit.state.hasMore, isTrue);
      });

      test('brings back the videos of a creator blocked and then '
          'unblocked', () async {
        final ids = _ids(3);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();
        // Blocking announces the creator's cached videos as removed.
        answerWith((ids) => ids.skip(1).map(_video).toList());
        removedVideoIds.add(ids[0]);
        block({ids[0]});
        await cubit.applyBlocklist();
        expect(shownIds(cubit), ids.skip(1));
        answerWith((ids) => ids.map(_video).toList());
        block({});

        await cubit.applyBlocklist();

        expect(shownIds(cubit), ids);
      });
    });

    group('removedVideoIds', () {
      test('takes a deleted video off the screen', () async {
        final ids = _ids(3);
        watched(ids);
        answerWith((ids) => ids.map(_video).toList());
        final cubit = buildCubit();
        await cubit.load();

        removedVideoIds.add(ids[1]);
        await pumpEventQueue();

        expect(shownIds(cubit), [ids[0], ids[2]]);
      });

      test('neither shows nor counts videos removed while they were '
          'loading', () async {
        final ids = _ids(WatchHistoryCubit.pageSize + 4);
        watched(ids);
        final page = Completer<void>();
        answerWith((ids) async {
          await page.future;
          return ids.map(_video).toList();
        });
        final cubit = buildCubit();
        final loading = cubit.load();
        await pumpEventQueue();

        ids.take(20).forEach(removedVideoIds.add);
        await pumpEventQueue();
        page.complete();
        await loading;

        expect(shownIds(cubit), ids.skip(20));
      });
    });
  });
}

List<String> _ids(int count) => [
  for (var i = 0; i < count; i++) i.toRadixString(16).padLeft(64, '0'),
];

/// Gives the last of [ids] the address of the first.
String _dTag(List<String> ids, String id) => id == ids.last ? ids.first : id;

VideoEvent _video(String id, {String? dTag}) => VideoEvent(
  id: id,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  videoUrl: 'https://example.com/$id.mp4',
  addressableDTag: dTag ?? id,
);
