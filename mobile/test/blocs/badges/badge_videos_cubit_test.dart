import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/badges/badge_videos_cubit.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockBadgeVideoPager extends Mock implements BadgeVideoPager {}

void main() {
  group(BadgeVideosCubit, () {
    late _MockBadgeRepository badgeRepository;
    late _MockVideosRepository videosRepository;
    late _MockBadgeVideoPager pager;

    setUp(() {
      badgeRepository = _MockBadgeRepository();
      videosRepository = _MockVideosRepository();
      pager = _MockBadgeVideoPager();
      when(
        () => badgeRepository.loadAcceptedHolders(_coordinate),
      ).thenAnswer((_) async => {'holder'});
      when(
        () => videosRepository.createBadgeVideoPager({'holder'}),
      ).thenReturn(pager);
    });

    BadgeVideosCubit buildCubit() => BadgeVideosCubit(
      badgeRepository: badgeRepository,
      videosRepository: videosRepository,
      coordinate: _coordinate,
    );

    group('load', () {
      test('keeps eligible preview tiles while reconciling holders', () async {
        final preview = _video('preview');
        final removed = _video('removed').copyWith(pubkey: 'removed-holder');
        final replacement = Completer<List<VideoEvent>>();
        final fullPager = _MockBadgeVideoPager();
        when(
          () => videosRepository.createBadgeVideoPager({
            preview.pubkey,
            removed.pubkey,
          }),
        ).thenReturn(pager);
        when(pager.loadMore).thenAnswer((_) async => [preview, removed]);
        when(() => pager.hasMore).thenReturn(true);
        when(() => videosRepository.createBadgeVideoPager({preview.pubkey}))
            .thenReturn(fullPager);
        when(fullPager.loadMore).thenAnswer((_) => replacement.future);
        when(() => fullPager.hasMore).thenReturn(false);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.loadForHolders({preview.pubkey, removed.pubkey});
        final refreshing = cubit.loadForHolders({preview.pubkey});
        expect(cubit.state.status, BadgeVideosStatus.loaded);
        expect(cubit.state.videos, [preview]);
        expect(cubit.state.hasMore, isFalse);
        replacement.complete([_video('current')]);
        await refreshing;
        expect(cubit.state.videos.single.id, 'current');
      });

      test('first video page failure replaces the loading spinner with retry state', () async {
        when(pager.loadMore).thenThrow(Exception('video page unavailable'));
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.loadForHolders({'holder'});
        expect(cubit.state.status, BadgeVideosStatus.failure);
        expect(cubit.state.isLoadingMore, isFalse);
      });

      test(
        'holder refresh invalidates an old page before the read completes',
        () async {
          final page = Completer<List<VideoEvent>>();
          final holders = Completer<Set<String>>();
          var pages = 0;
          when(pager.loadMore).thenAnswer((_) async {
            if (pages++ == 0) return [_video('old')];
            return page.future;
          });
          when(() => pager.hasMore).thenReturn(true);
          when(
            () => badgeRepository.loadAcceptedHolders(_coordinate),
          ).thenAnswer((_) => holders.future);
          final cubit = buildCubit();
          addTearDown(cubit.close);
          await cubit.loadForHolders({'holder'});
          final paging = cubit.loadMore();
          final refresh = cubit.load();
          page.completeError(Exception('obsolete page failed'));
          await paging;
          final duringRead = cubit.state;
          holders.complete({});
          await refresh;
          expect(duringRead.status, BadgeVideosStatus.loading);
          expect(duringRead.loadMoreFailures, 0);
        },
      );

      test(
        'newer holder read wins when overlapping reads finish out of order',
        () async {
          final oldRead = Completer<Set<String>>();
          final newRead = Completer<Set<String>>();
          var reads = 0;
          when(
            () => badgeRepository.loadAcceptedHolders(_coordinate),
          ).thenAnswer((_) => reads++ == 0 ? oldRead.future : newRead.future);
          when(pager.loadMore).thenAnswer((_) async => [_video('old')]);
          when(() => pager.hasMore).thenReturn(false);
          final freshPager = _MockBadgeVideoPager();
          when(freshPager.loadMore).thenAnswer((_) async => [_video('fresh')]);
          when(() => freshPager.hasMore).thenReturn(false);
          when(
            () => videosRepository.createBadgeVideoPager({'fresh-holder'}),
          ).thenReturn(freshPager);
          final cubit = buildCubit();
          addTearDown(cubit.close);
          final oldLoad = cubit.load();
          final newLoad = cubit.load();
          newRead.complete({'fresh-holder'});
          await newLoad;
          oldRead.complete({'holder'});
          await oldLoad;
          expect(cubit.state.videos.map((v) => v.id), ['fresh']);
          verifyNever(() => videosRepository.createBadgeVideoPager({'holder'}));
        },
      );

      test(
        'obsolete holder read failure cannot replace a newer loaded page',
        () async {
          final oldRead = Completer<Set<String>>();
          var reads = 0;
          when(
            () => badgeRepository.loadAcceptedHolders(_coordinate),
          ).thenAnswer((_) async => reads++ == 0 ? oldRead.future : {'holder'});
          when(pager.loadMore).thenAnswer((_) async => [_video('fresh')]);
          when(() => pager.hasMore).thenReturn(false);
          final cubit = buildCubit();
          addTearDown(cubit.close);
          final oldLoad = cubit.load();
          await cubit.load();
          oldRead.completeError(
            const BadgeReadIncompleteException('obsolete read'),
          );
          await oldLoad;
          expect(cubit.state.status, BadgeVideosStatus.loaded);
          expect(cubit.state.videos.map((v) => v.id), ['fresh']);
        },
      );

      test('ignores a stale preview page after final holders load', () async {
        final previewPager = _MockBadgeVideoPager();
        final finalPager = _MockBadgeVideoPager();
        final previewResult = Completer<List<VideoEvent>>();
        when(
          () => videosRepository.createBadgeVideoPager({'preview'}),
        ).thenReturn(previewPager);
        when(
          () => videosRepository.createBadgeVideoPager({'final'}),
        ).thenReturn(finalPager);
        when(previewPager.loadMore).thenAnswer(
          (_) => previewResult.future,
        );
        when(finalPager.loadMore).thenAnswer(
          (_) async => [_video('final')],
        );
        when(() => finalPager.hasMore).thenReturn(false);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final previewLoad = cubit.loadForHolders({'preview'});
        await cubit.loadForHolders({'final'});
        previewResult.complete([_video('preview')]);
        await previewLoad;

        expect(cubit.state.videos.map((video) => video.id), ['final']);
      });

      blocTest<BadgeVideosCubit, BadgeVideosState>(
        'uses a supplied holder snapshot without reading the badge again',
        setUp: () {
          when(() => pager.loadMore()).thenAnswer((_) async => [_video('a')]);
          when(() => pager.hasMore).thenReturn(false);
        },
        build: buildCubit,
        act: (cubit) => cubit.loadForHolders({'holder'}),
        expect: () => [
          const BadgeVideosState(status: BadgeVideosStatus.loading),
          BadgeVideosState(
            status: BadgeVideosStatus.loaded,
            videos: [_video('a')],
          ),
        ],
        verify: (_) => verifyNever(
          () => badgeRepository.loadAcceptedHolders(_coordinate),
        ),
      );

      blocTest<BadgeVideosCubit, BadgeVideosState>(
        'loads the first page of holder videos',
        setUp: () {
          when(() => pager.loadMore()).thenAnswer((_) async => [_video('a')]);
          when(() => pager.hasMore).thenReturn(true);
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        expect: () => [
          const BadgeVideosState(status: BadgeVideosStatus.loading),
          BadgeVideosState(
            status: BadgeVideosStatus.loaded,
            videos: [_video('a')],
            hasMore: true,
          ),
        ],
      );

      blocTest<BadgeVideosCubit, BadgeVideosState>(
        'fails when the holders cannot be fully loaded',
        setUp: () {
          when(
            () => badgeRepository.loadAcceptedHolders(_coordinate),
          ).thenThrow(
            const BadgeReadIncompleteException(
              'Badge holders could not be fully loaded',
            ),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.load(),
        errors: () => [isA<BadgeReadIncompleteException>()],
        expect: () => const [
          BadgeVideosState(status: BadgeVideosStatus.loading),
          BadgeVideosState(status: BadgeVideosStatus.failure),
        ],
      );
    });

    group('loadMore', () {
      test('replacement ignores an obsolete pager failure', () async {
        final pending = Completer<List<VideoEvent>>();
        var loads = 0;
        when(pager.loadMore).thenAnswer((_) async {
          if (loads++ == 0) return [_video('old')];
          return pending.future;
        });
        when(() => pager.hasMore).thenReturn(true);
        final replacement = _MockBadgeVideoPager();
        when(replacement.loadMore).thenAnswer((_) async => [_video('new')]);
        when(() => replacement.hasMore).thenReturn(false);
        when(
          () => videosRepository.createBadgeVideoPager({'new-holder'}),
        ).thenReturn(replacement);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.loadForHolders({'holder'});
        final loadMore = cubit.loadMore();
        await cubit.loadForHolders({'new-holder'});
        pending.completeError(Exception('old request failed'));
        await loadMore;
        expect(cubit.state.videos.map((v) => v.id), ['new']);
        expect(cubit.state.loadMoreFailures, 0);
      });

      blocTest<BadgeVideosCubit, BadgeVideosState>(
        'appends the next page',
        setUp: () {
          var page = 0;
          when(() => pager.loadMore()).thenAnswer(
            (_) async => [_video(page++ == 0 ? 'a' : 'b')],
          );
          when(() => pager.hasMore).thenAnswer((_) => page < 2);
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.loadMore();
        },
        skip: 2,
        expect: () => [
          BadgeVideosState(
            status: BadgeVideosStatus.loaded,
            videos: [_video('a')],
            hasMore: true,
            isLoadingMore: true,
          ),
          BadgeVideosState(
            status: BadgeVideosStatus.loaded,
            videos: [_video('a'), _video('b')],
          ),
        ],
      );

      blocTest<BadgeVideosCubit, BadgeVideosState>(
        'counts a failed page without dropping loaded videos',
        setUp: () {
          var page = 0;
          when(() => pager.loadMore()).thenAnswer((_) async {
            if (page++ > 0) throw Exception('by-authors unavailable');
            return [_video('a')];
          });
          when(() => pager.hasMore).thenReturn(true);
        },
        build: buildCubit,
        act: (cubit) async {
          await cubit.load();
          await cubit.loadMore();
        },
        skip: 3,
        errors: () => [isA<Exception>()],
        expect: () => [
          BadgeVideosState(
            status: BadgeVideosStatus.loaded,
            videos: [_video('a')],
            hasMore: true,
            loadMoreFailures: 1,
          ),
        ],
      );

      blocTest<BadgeVideosCubit, BadgeVideosState>(
        'does nothing before the first page loads',
        build: buildCubit,
        act: (cubit) => cubit.loadMore(),
        expect: () => const <BadgeVideosState>[],
        verify: (_) => verifyNever(() => pager.loadMore()),
      );
    });
  });
}

const _coordinate = BadgeCoordinate(
  pubkey: '0000000000000000000000000000000000000000000000000000000000000065',
  identifier: 'scene-stealer',
);

VideoEvent _video(String id) => VideoEvent(
  id: id,
  pubkey: '0000000000000000000000000000000000000000000000000000000000000066',
  createdAt: 1000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000 * 1000),
  videoUrl: 'https://example.com/$id.mp4',
);
