// ABOUTME: Tests for VideoSearchBloc - progressive search via
// ABOUTME: VideosRepository.searchVideos() stream.
// ABOUTME: Verifies debounce, clear, progressive emission, and error handling.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_search/video_search_bloc.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/screen_load_recorder.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

const _privateKeyQuery =
    'my key nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';

void main() {
  group(VideoSearchBloc, () {
    late _MockVideosRepository mockVideosRepository;
    late StreamController<List<VideoEvent>> trendingController;
    late Completer<void> trendingSubscribed;
    late Completer<({List<VideoEvent> videos, int totalCount, bool hasMore})>
    loadMoreCompleter;
    late Completer<void> loadMoreStarted;

    const debounceDuration = Duration(milliseconds: 400);
    const rejection = ProofVerificationSummary(status: 'invalid', version: 1);

    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch ~/ 1000;

    setUpAll(() {
      registerFallbackValue(VideoSearchSort.trending);
    });

    VideoEvent createVideo({
      required String id,
      String pubkey =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      String? title,
      String? content,
      List<String> hashtags = const [],
    }) {
      return VideoEvent(
        id: id,
        pubkey: pubkey,
        content: content ?? '',
        title: title,
        createdAt: timestamp,
        timestamp: now,
        hashtags: hashtags,
      );
    }

    setUp(() {
      mockVideosRepository = _MockVideosRepository();

      // Default stub: empty stream
      when(
        () => mockVideosRepository.searchVideos(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          sort: any(named: 'sort'),
          onApiSettled: any(named: 'onApiSettled'),
        ),
      ).thenAnswer((_) => const Stream.empty());
      when(
        () =>
            mockVideosRepository.countVideosLocally(query: any(named: 'query')),
      ).thenAnswer((_) async => 0);
      when(
        () => mockVideosRepository.searchVideosViaApi(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
          sort: any(named: 'sort'),
          onContentFiltered: any(named: 'onContentFiltered'),
        ),
      ).thenAnswer(
        (_) async => (videos: <VideoEvent>[], totalCount: 0, hasMore: false),
      );
      when(
        () => mockVideosRepository.deduplicateVideosPreservingOrder(any()),
      ).thenAnswer((inv) => inv.positionalArguments.first as List<VideoEvent>);
    });

    VideoSearchBloc createBloc() =>
        VideoSearchBloc(videosRepository: mockVideosRepository);

    test('initial state is correct', () async {
      final bloc = createBloc();
      expect(bloc.state.status, VideoSearchStatus.initial);
      expect(bloc.state.query, isEmpty);
      expect(bloc.state.videos, isEmpty);
      expect(bloc.state.resultCount, isNull);
      expect(bloc.state.sort, VideoSearchSort.trending);
      await bloc.close();
    });

    group('VideoSearchQueryChanged', () {
      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits initial state when query is empty',
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('')),
        wait: debounceDuration,
        expect: () => [const VideoSearchState()],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'does not search and resets when the query contains a private key',
        build: createBloc,
        seed: () => const VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'cats',
        ),
        act: (bloc) =>
            bloc.add(const VideoSearchQueryChanged(_privateKeyQuery)),
        wait: debounceDuration,
        expect: () => [const VideoSearchState()],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits initial state when query is whitespace only',
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('   ')),
        wait: debounceDuration,
        expect: () => [const VideoSearchState()],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits initial state when query is a single character',
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('a')),
        wait: debounceDuration,
        expect: () => [const VideoSearchState()],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits [searching, searching(videos), success] '
        'when stream yields results',
        setUp: () {
          final video = createVideo(id: 'v1', title: 'Flutter Tutorial');

          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => Stream.value([video]));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.query, 'query', 'flutter'),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.videos, 'videos', hasLength(1)),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.success)
              .having((s) => s.videos, 'videos', hasLength(1)),
        ],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits progressive searching states then success '
        'when stream yields multiple times',
        setUp: () {
          final localVideo = createVideo(id: 'local-1', title: 'Local');
          final combinedVideos = [
            localVideo,
            createVideo(id: 'relay-1', title: 'Relay'),
          ];

          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer(
            (_) => Stream.fromIterable([
              [localVideo],
              combinedVideos,
            ]),
          );
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.query, 'query', 'flutter'),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.videos, 'videos', hasLength(1)),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.videos, 'videos', hasLength(2)),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.success)
              .having((s) => s.videos, 'videos', hasLength(2)),
        ],
      );

      for (final archiveVerdict in [
        (
          name: 'archive verification',
          replace: (VideoEvent video) =>
              video.copyWith(isVerifiedArchive: true),
          read: (VideoEvent video) => video.isVerifiedArchive,
        ),
        (
          name: 'archive verification availability',
          replace: (VideoEvent video) =>
              video.copyWith(isArchiveVerificationUnknown: true),
          read: (VideoEvent video) => video.isArchiveVerificationUnknown,
        ),
        (
          name: 'archive audio reuse policy',
          replace: (VideoEvent video) =>
              video.copyWith(archiveAudioReuseEnabled: true),
          read: (VideoEvent video) => video.archiveAudioReuseEnabled,
        ),
        (
          name: 'proof verdict',
          replace: (VideoEvent video) =>
              video.copyWith(proofSummary: rejection),
          read: (VideoEvent video) => video.proofSummary == rejection,
        ),
      ]) {
        test(
          'retains same-ID ${archiveVerdict.name} hydration on completion',
          () async {
            final cached = createVideo(id: 'same-video');
            when(
              () => mockVideosRepository.searchVideos(
                query: 'flutter',
                sort: any(named: 'sort'),
                onApiSettled: any(named: 'onApiSettled'),
              ),
            ).thenAnswer(
              (_) => Stream.fromIterable([
                [cached],
                [archiveVerdict.replace(cached)],
              ]),
            );
            final bloc = createBloc();
            addTearDown(bloc.close);
            final completed = bloc.stream.firstWhere(
              (state) => state.status == VideoSearchStatus.success,
            );
            bloc.add(const VideoSearchQueryChanged('flutter'));

            final result = await completed;

            expect(result.videos.single.id, 'same-video');
            expect(archiveVerdict.read(result.videos.single), isTrue);
          },
        );
      }

      blocTest<VideoSearchBloc, VideoSearchState>(
        'stays searching when local cache is empty '
        'until API yields results and stream completes',
        setUp: () {
          final apiVideo = createVideo(id: 'api-1', title: 'API Result');

          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer(
            (_) => Stream.fromIterable([
              <VideoEvent>[], // local cache empty
              [apiVideo], // API returns results
            ]),
          );
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.query, 'query', 'flutter')
              .having((s) => s.videos, 'videos', isEmpty),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.videos, 'videos', isEmpty)
              .having((s) => s.resultCount, 'resultCount', 0),
          // local cache yields [] with an explicit zero count
          // API yields results — still searching
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.videos, 'videos', hasLength(1)),
          // stream done — now success
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.success)
              .having((s) => s.videos, 'videos', hasLength(1)),
        ],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits [searching, searching(empty), success(empty)] '
        'when stream yields empty list',
        setUp: () {
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => Stream.value([]));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.searching,
          ),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.resultCount, 'resultCount', 0)
              .having((s) => s.videos, 'videos', isEmpty),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.success)
              .having((s) => s.videos, 'videos', isEmpty)
              .having((s) => s.resultCount, 'resultCount', 0),
        ],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits [searching, failure] when stream throws',
        setUp: () {
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => Stream.error(Exception('search failed')));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.searching,
          ),
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.failure,
          ),
        ],
        errors: () => [isA<Exception>()],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'debounces rapid query changes and only processes final query',
        setUp: () {
          final video = createVideo(id: 'v1', title: 'Final Result');

          when(
            () => mockVideosRepository.searchVideos(
              query: 'final',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => Stream.value([video]));
        },
        build: createBloc,
        act: (bloc) {
          bloc
            ..add(const VideoSearchQueryChanged('f'))
            ..add(const VideoSearchQueryChanged('fi'))
            ..add(const VideoSearchQueryChanged('fin'))
            ..add(const VideoSearchQueryChanged('fina'))
            ..add(const VideoSearchQueryChanged('final'));
        },
        wait: debounceDuration,
        verify: (bloc) {
          expect(bloc.state.query, 'final');
          verify(
            () => mockVideosRepository.searchVideos(
              query: 'final',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'does not re-search when query has not changed',
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'v1', title: 'Flutter Tutorial')],
        ),
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => <VideoSearchState>[],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        're-searches when same query is dispatched in failure state',
        setUp: () {
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => Stream.value([]));
        },
        build: createBloc,
        seed: () => const VideoSearchState(
          status: VideoSearchStatus.failure,
          query: 'flutter',
        ),
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('flutter')),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.searching,
          ),
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.searching,
          ),
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.success,
          ),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'passes query to repository trimmed',
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchQueryChanged('  flutter  ')),
        wait: debounceDuration,
        verify: (_) {
          verify(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).called(1);
        },
      );

      // #10644: a repeat used to cancel the search it repeated.
      group('with the text of the search under way', () {
        for (final (edit, texts) in [
          ('a letter is typed and deleted', ['flutters', 'flutter']),
          ('a space is added', ['flutter ']),
        ]) {
          test('finishes that search when $edit', () {
            fakeAsync((async) {
              final results = StreamController<List<VideoEvent>>();
              when(
                () => mockVideosRepository.searchVideos(
                  query: 'flutter',
                  sort: any(named: 'sort'),
                  onApiSettled: any(named: 'onApiSettled'),
                ),
              ).thenAnswer((_) => results.stream);
              final bloc = createBloc()
                ..add(const VideoSearchQueryChanged('flutter'));
              async.elapse(debounceDuration);
              results.add([createVideo(id: 'v1')]);
              async.flushMicrotasks();
              expect(bloc.state.status, VideoSearchStatus.searching);
              expect(bloc.state.videos, hasLength(1));

              for (final text in texts) {
                bloc.add(VideoSearchQueryChanged(text));
                async.elapse(const Duration(milliseconds: 100));
              }
              async.elapse(debounceDuration);
              results.add([createVideo(id: 'v1'), createVideo(id: 'v2')]);
              unawaited(results.close());
              async.flushMicrotasks();

              expect(bloc.state.status, VideoSearchStatus.success);
              expect(bloc.state.videos.map((video) => video.id), ['v1', 'v2']);
              verify(
                () => mockVideosRepository.searchVideos(
                  query: any(named: 'query'),
                  sort: any(named: 'sort'),
                  onApiSettled: any(named: 'onApiSettled'),
                ),
              ).called(1);
              unawaited(bloc.close());
              async.flushMicrotasks();
            });
          });
        }
      });
    });

    group('VideoSearchBlocklistChanged', () {
      blocTest<VideoSearchBloc, VideoSearchState>(
        're-runs the current search, bypassing the same-query guard',
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'v1', title: 'Flutter Tutorial')],
        ),
        act: (bloc) => bloc.add(const VideoSearchBlocklistChanged()),
        expect: () => [
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.searching,
          ),
          isA<VideoSearchState>().having(
            (s) => s.status,
            'status',
            VideoSearchStatus.success,
          ),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'does nothing when no search is active',
        build: createBloc,
        act: (bloc) => bloc.add(const VideoSearchBlocklistChanged()),
        expect: () => <VideoSearchState>[],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );
    });

    group('VideoSearchCleared', () {
      blocTest<VideoSearchBloc, VideoSearchState>(
        'resets to initial state',
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'v1', title: 'Flutter')],
        ),
        act: (bloc) => bloc.add(const VideoSearchCleared()),
        expect: () => [const VideoSearchState()],
      );
    });

    group(VideoSearchState, () {
      test('copyWith creates copy with updated values', () {
        const state = VideoSearchState();

        final updated = state.copyWith(
          status: VideoSearchStatus.success,
          query: 'test',
          videos: [],
        );

        expect(updated.status, VideoSearchStatus.success);
        expect(updated.query, 'test');
        expect(updated.videos, isEmpty);
      });

      test('copyWith preserves existing values when not specified', () {
        final state = VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'v1', title: 'Flutter')],
        );

        final updated = state.copyWith(status: VideoSearchStatus.searching);

        expect(updated.status, VideoSearchStatus.searching);
        expect(updated.query, 'flutter');
        expect(updated.videos, hasLength(1));
        expect(updated.resultCount, isNull);
      });

      test('props includes all fields', () {
        final videos = [createVideo(id: 'v1', title: 'Test')];
        final state = VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'test',
          videos: videos,
        );

        expect(state.props, [
          VideoSearchStatus.success,
          'test',
          videos,
          [
            (
              verified: false,
              verificationUnknown: false,
              audioReuse: false,
              proof: null,
            ),
          ],
          -1,
          0,
          -1,
          false,
          false,
          VideoSearchSort.trending,
        ]);
      });

      test('two states with same values are equal', () {
        const state1 = VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
        );
        const state2 = VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
        );

        expect(state1, equals(state2));
      });

      test('two states with different values are not equal', () {
        const state1 = VideoSearchState(query: 'flutter');
        const state2 = VideoSearchState(query: 'dart');

        expect(state1, isNot(equals(state2)));
      });

      test('copyWith updates pagination fields', () {
        const state = VideoSearchState();

        final updated = state.copyWith(
          apiOffset: 50,
          totalApiCount: 120,
          hasMore: true,
          isLoadingMore: true,
        );

        expect(updated.apiOffset, 50);
        expect(updated.totalApiCount, 120);
        expect(updated.hasMore, isTrue);
        expect(updated.isLoadingMore, isTrue);
      });

      test('copyWith can clear totalApiCount to null', () {
        const state = VideoSearchState(totalApiCount: 100);

        final updated = state.copyWith(totalApiCount: null);

        expect(updated.totalApiCount, isNull);
      });

      test('copyWith updates sort', () {
        const state = VideoSearchState();

        final updated = state.copyWith(sort: VideoSearchSort.recent);

        expect(updated.sort, VideoSearchSort.recent);
      });
    });

    group('VideoSearchSortChanged', () {
      blocTest<VideoSearchBloc, VideoSearchState>(
        'updates sort without searching when query is empty',
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoSearchSortChanged(VideoSearchSort.recent)),
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.sort, 'sort', VideoSearchSort.recent)
              .having((s) => s.videos, 'videos', isEmpty),
        ],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.searchVideos(
              query: any(named: 'query'),
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          );
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'reloads current query with selected sort',
        setUp: () {
          final video = createVideo(id: 'recent-1', title: 'Recent Result');
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: VideoSearchSort.recent,
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => Stream.value([video]));
        },
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'old', title: 'Old Result')],
          hasMore: true,
        ),
        act: (bloc) =>
            bloc.add(const VideoSearchSortChanged(VideoSearchSort.recent)),
        wait: debounceDuration,
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.sort, 'sort', VideoSearchSort.recent)
              .having((s) => s.videos, 'videos', isEmpty),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.query, 'query', 'flutter')
              .having((s) => s.sort, 'sort', VideoSearchSort.recent),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.searching)
              .having((s) => s.videos, 'videos', hasLength(1)),
          isA<VideoSearchState>()
              .having((s) => s.status, 'status', VideoSearchStatus.success)
              .having((s) => s.sort, 'sort', VideoSearchSort.recent),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: VideoSearchSort.recent,
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).called(1);
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'ignores stale stream results after sort changes',
        build: createBloc,
        setUp: () {
          trendingSubscribed = Completer<void>();
          trendingController = StreamController<List<VideoEvent>>(
            onListen: trendingSubscribed.complete,
          );
          // Not awaited: close() on a controller nobody listened to never
          // completes, which would hang teardown if the bloc never subscribes.
          addTearDown(() => unawaited(trendingController.close()));

          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: any(named: 'sort'),
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => trendingController.stream);
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: VideoSearchSort.recent,
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer(
            (_) => Stream.value([createVideo(id: 'recent-1', title: 'Recent')]),
          );
        },
        act: (bloc) async {
          bloc.add(const VideoSearchQueryChanged('flutter'));
          await trendingSubscribed.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('trending search was never subscribed'),
          );
          final recent = bloc.stream.firstWhere(
            (s) =>
                s.sort == VideoSearchSort.recent &&
                s.status == VideoSearchStatus.success,
          );
          bloc.add(const VideoSearchSortChanged(VideoSearchSort.recent));
          await recent.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('sort change never reached success'),
          );
          trendingController.add([
            createVideo(id: 'trending-1', title: 'Trending'),
          ]);
          await trendingController.close();
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.sort, VideoSearchSort.recent);
          expect(bloc.state.videos.map((video) => video.id), ['recent-1']);
        },
      );

      // #10644: a repeat used to cancel the search it repeated.
      test('finishes the search when its sort is picked again', () {
        fakeAsync((async) {
          final results = StreamController<List<VideoEvent>>();
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: VideoSearchSort.recent,
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer((_) => results.stream);
          final bloc = createBloc()
            ..add(const VideoSearchQueryChanged('flutter'));
          async.elapse(debounceDuration);

          for (var pick = 0; pick < 2; pick++) {
            bloc.add(const VideoSearchSortChanged(VideoSearchSort.recent));
            async.flushMicrotasks();
          }
          results.add([createVideo(id: 'recent-1')]);
          unawaited(results.close());
          async.flushMicrotasks();

          expect(bloc.state.status, VideoSearchStatus.success);
          expect(bloc.state.videos.map((video) => video.id), ['recent-1']);
          verify(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: VideoSearchSort.recent,
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).called(1);
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });
    });

    group('VideoSearchLoadMore', () {
      blocTest<VideoSearchBloc, VideoSearchState>(
        'fetches next page and appends results',
        setUp: () {
          when(
            () => mockVideosRepository.searchVideosViaApi(
              query: 'flutter',
              offset: 50,
              sort: VideoSearchSort.recent,
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).thenAnswer(
            (_) async => (
              videos: [createVideo(id: 'v2', title: 'Page 2')],
              totalCount: 75,
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'v1', title: 'Page 1')],
          apiOffset: 50,
          hasMore: true,
          sort: VideoSearchSort.recent,
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        expect: () => [
          isA<VideoSearchState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<VideoSearchState>()
              .having((s) => s.videos, 'videos', hasLength(2))
              .having((s) => s.sort, 'sort', VideoSearchSort.recent)
              .having((s) => s.apiOffset, 'apiOffset', 100)
              .having((s) => s.totalApiCount, 'totalApiCount', 75)
              .having((s) => s.hasMore, 'hasMore', isFalse)
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.searchVideosViaApi(
              query: 'flutter',
              offset: 50,
              sort: VideoSearchSort.recent,
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).called(1);
        },
      );

      test(
        'starts load-more at offset 0 after API timeout or fallback search',
        () {
          fakeAsync((async) {
            final relayVideo = createVideo(
              id: 'relay-1',
              title: 'Relay Result',
            );
            final apiVideo = createVideo(id: 'api-1', title: 'API Page 1');

            when(
              () => mockVideosRepository.searchVideos(
                query: 'flutter',
                sort: any(named: 'sort'),
                onApiSettled: any(named: 'onApiSettled'),
              ),
            ).thenAnswer((invocation) async* {
              final onApiSettled =
                  invocation.namedArguments[#onApiSettled]
                      as void Function({required bool answered})?;
              onApiSettled?.call(answered: false);
              yield [relayVideo];
            });

            when(
              () => mockVideosRepository.searchVideosViaApi(
                query: 'flutter',
                onContentFiltered: any(named: 'onContentFiltered'),
              ),
            ).thenAnswer(
              (_) async => (
                videos: [apiVideo, relayVideo],
                totalCount: 120,
                hasMore: true,
              ),
            );

            final bloc = createBloc()
              ..add(const VideoSearchQueryChanged('flutter'));
            async
              ..elapse(debounceDuration)
              ..flushMicrotasks();

            expect(bloc.state.status, VideoSearchStatus.success);
            expect(bloc.state.apiOffset, 0);
            expect(bloc.state.hasMore, isTrue);

            bloc.add(const VideoSearchLoadMore());
            async.flushMicrotasks();

            expect(bloc.state.status, VideoSearchStatus.success);
            expect(bloc.state.videos.map((v) => v.id), ['relay-1', 'api-1']);
            expect(bloc.state.apiOffset, 50);
            expect(bloc.state.totalApiCount, 120);
            expect(bloc.state.hasMore, isTrue);
            verify(
              () => mockVideosRepository.searchVideosViaApi(
                query: 'flutter',
                onContentFiltered: any(named: 'onContentFiltered'),
              ),
            ).called(1);

            unawaited(bloc.close());
            async.flushMicrotasks();
          });
        },
      );

      for (final archiveVerdict in [
        (
          name: 'archive verification',
          replace: (VideoEvent video) =>
              video.copyWith(isVerifiedArchive: true),
          read: (VideoEvent video) => video.isVerifiedArchive,
        ),
        (
          name: 'archive verification availability',
          replace: (VideoEvent video) =>
              video.copyWith(isArchiveVerificationUnknown: true),
          read: (VideoEvent video) => video.isArchiveVerificationUnknown,
        ),
        (
          name: 'archive audio reuse policy',
          replace: (VideoEvent video) =>
              video.copyWith(archiveAudioReuseEnabled: true),
          read: (VideoEvent video) => video.archiveAudioReuseEnabled,
        ),
        (
          name: 'proof verdict',
          replace: (VideoEvent video) =>
              video.copyWith(proofSummary: rejection),
          read: (VideoEvent video) => video.proofSummary == rejection,
        ),
      ]) {
        blocTest<VideoSearchBloc, VideoSearchState>(
          'takes the ${archiveVerdict.name} of a result found again on the '
          'next page',
          setUp: () {
            when(
              () => mockVideosRepository.searchVideosViaApi(
                query: 'flutter',
                offset: 50,
                sort: any(named: 'sort'),
                onContentFiltered: any(named: 'onContentFiltered'),
              ),
            ).thenAnswer(
              (_) async => (
                videos: [archiveVerdict.replace(createVideo(id: 'same'))],
                totalCount: 1,
                hasMore: false,
              ),
            );
          },
          build: createBloc,
          seed: () => VideoSearchState(
            status: VideoSearchStatus.success,
            query: 'flutter',
            videos: [createVideo(id: 'same')],
            apiOffset: 50,
            hasMore: true,
          ),
          act: (bloc) => bloc.add(const VideoSearchLoadMore()),
          skip: 1,
          expect: () => [
            isA<VideoSearchState>().having(
              (s) => archiveVerdict.read(s.videos.single),
              archiveVerdict.name,
              isTrue,
            ),
          ],
        );
      }

      blocTest<VideoSearchBloc, VideoSearchState>(
        'drops the cached copy of a result the next page hides',
        setUp: () {
          when(
            () => mockVideosRepository.searchVideosViaApi(
              query: 'flutter',
              offset: 50,
              sort: any(named: 'sort'),
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).thenAnswer((invocation) async {
            (invocation.namedArguments[#onContentFiltered]
                    as void Function(VideoEvent))
                .call(createVideo(id: 'hidden'));
            return (videos: <VideoEvent>[], totalCount: 1, hasMore: false);
          });
        },
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [
            createVideo(id: 'hidden'),
            createVideo(id: 'kept'),
          ],
          apiOffset: 50,
          hasMore: true,
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        skip: 1,
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.videos.map((v) => v.id), 'videos', ['kept'])
              .having((s) => s.resultCount, 'resultCount', 1),
        ],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'replaces a cached revision with the complete API revision',
        setUp: () {
          when(
            () => mockVideosRepository.deduplicateVideosPreservingOrder(any()),
          ).thenAnswer((inv) {
            final seen = <String>{};
            return (inv.positionalArguments.first as List<VideoEvent>)
                .where((video) => seen.add(video.feedDedupKey))
                .toList();
          });
          when(
            () => mockVideosRepository.searchVideosViaApi(
              query: 'flutter',
              offset: 50,
              sort: any(named: 'sort'),
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).thenAnswer(
            (_) async => (
              videos: [
                createVideo(
                  id: '2' * 64,
                ).copyWith(
                  addressableDTag: 'clip',
                  isVerifiedArchive: true,
                  audioEventId: 'd' * 64,
                ),
              ],
              totalCount: 1,
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [
            createVideo(id: '1' * 64).copyWith(
              addressableDTag: 'clip',
              audioEventId: 'e' * 64,
            ),
          ],
          apiOffset: 50,
          hasMore: true,
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        skip: 1,
        expect: () => [
          isA<VideoSearchState>()
              .having((s) => s.videos.single.id, 'id', '2' * 64)
              .having((s) => s.videos.single.audioEventId, 'audio', 'd' * 64)
              .having(
                (s) => s.videos.single.isVerifiedArchive,
                'isVerifiedArchive',
                isTrue,
              ),
        ],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'drops stale load-more results after sort changes',
        build: createBloc,
        setUp: () {
          loadMoreStarted = Completer<void>();
          loadMoreCompleter =
              Completer<
                ({List<VideoEvent> videos, int totalCount, bool hasMore})
              >();

          when(
            () => mockVideosRepository.searchVideosViaApi(
              query: 'flutter',
              offset: 50,
              sort: any(named: 'sort'),
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).thenAnswer((_) {
            loadMoreStarted.complete();
            return loadMoreCompleter.future;
          });
          when(
            () => mockVideosRepository.searchVideos(
              query: 'flutter',
              sort: VideoSearchSort.recent,
              onApiSettled: any(named: 'onApiSettled'),
            ),
          ).thenAnswer(
            (_) => Stream.value([
              createVideo(id: 'recent-1', title: 'Recent Result'),
            ]),
          );
        },
        seed: () => VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          videos: [createVideo(id: 'old-page-1', title: 'Old Page 1')],
          apiOffset: 50,
          hasMore: true,
        ),
        act: (bloc) async {
          bloc.add(const VideoSearchLoadMore());
          await loadMoreStarted.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('load more never reached the repository'),
          );
          // The seed is already `success`, so wait for the replacement result
          // rather than a status the sort change's first emission satisfies.
          final recent = bloc.stream.firstWhere(
            (s) =>
                s.sort == VideoSearchSort.recent &&
                s.videos.any((video) => video.id == 'recent-1'),
          );
          bloc.add(const VideoSearchSortChanged(VideoSearchSort.recent));
          await recent.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('replacement search never delivered'),
          );
          loadMoreCompleter.complete((
            videos: [createVideo(id: 'old-page-2', title: 'Old Page 2')],
            totalCount: 100,
            hasMore: true,
          ));
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.sort, VideoSearchSort.recent);
          expect(bloc.state.videos.map((video) => video.id), ['recent-1']);
          expect(bloc.state.apiOffset, 50);
          expect(bloc.state.hasMore, isTrue);
        },
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'does nothing when hasMore is false',
        build: createBloc,
        seed: () => const VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        expect: () => <VideoSearchState>[],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'does nothing when already loading more',
        build: createBloc,
        seed: () => const VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          hasMore: true,
          isLoadingMore: true,
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        expect: () => <VideoSearchState>[],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'does nothing when query is empty',
        build: createBloc,
        seed: () => const VideoSearchState(
          status: VideoSearchStatus.success,
          hasMore: true,
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        expect: () => <VideoSearchState>[],
      );

      blocTest<VideoSearchBloc, VideoSearchState>(
        'emits isLoadingMore false on error and reports via addError',
        setUp: () {
          when(
            () => mockVideosRepository.searchVideosViaApi(
              query: 'flutter',
              offset: 50,
              sort: any(named: 'sort'),
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).thenThrow(Exception('network error'));
        },
        build: createBloc,
        seed: () => const VideoSearchState(
          status: VideoSearchStatus.success,
          query: 'flutter',
          apiOffset: 50,
          hasMore: true,
        ),
        act: (bloc) => bloc.add(const VideoSearchLoadMore()),
        expect: () => [
          isA<VideoSearchState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<VideoSearchState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isFalse,
          ),
        ],
        errors: () => [isA<Exception>()],
      );
    });

    group('load telemetry', () {
      late ScreenLoadRecorder recorder;
      late StreamController<List<VideoEvent>> results;

      setUp(() {
        recorder = ScreenLoadRecorder();
        results = StreamController<List<VideoEvent>>();
        when(
          () => mockVideosRepository.searchVideos(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            sort: any(named: 'sort'),
            onApiSettled: any(named: 'onApiSettled'),
          ),
        ).thenAnswer((_) => results.stream);
      });

      VideoSearchBloc createTimedBloc() => VideoSearchBloc(
        videosRepository: mockVideosRepository,
        loadTelemetry: recorder.telemetry(
          AnalyticsSurface.searchResults,
          entryPoint: ScreenLoadEntryPoint.query,
        ),
      );

      /// Runs [body] against a timed bloc under fake time, then closes it.
      void searching(
        void Function(VideoSearchBloc bloc, FakeAsync async) body,
      ) {
        fakeAsync((async) {
          final bloc = createTimedBloc();
          body(bloc, async);
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      }

      void typeQuery(VideoSearchBloc bloc, FakeAsync async, String query) {
        bloc.add(VideoSearchQueryChanged(query));
        async
          ..elapse(debounceDuration)
          ..flushMicrotasks();
      }

      test('completes when the first results show', () {
        searching((bloc, async) {
          typeQuery(bloc, async, 'cats');
          expect(recorder.loads, isEmpty);

          results.add([createVideo(id: 'v1'), createVideo(id: 'v2')]);
          async.flushMicrotasks();

          expect(recorder.results, [SurfaceLoadResult.success]);
          expect(
            recorder.loads.single,
            allOf(
              containsPair(AnalyticsParam.itemCount, 2),
              containsPair(
                AnalyticsParam.entryPoint,
                ScreenLoadEntryPoint.query,
              ),
              containsPair(AnalyticsParam.sortMode, 'trending'),
            ),
          );
          expect(
            recorder.loads.single.values,
            isNot(contains('cats')),
            reason: 'the search text never reaches analytics',
          );
        });
      });

      test('waits for the new query while the old results still show', () {
        searching((bloc, async) {
          typeQuery(bloc, async, 'cats');
          results.add([createVideo(id: 'v1')]);
          async.flushMicrotasks();
          results = StreamController<List<VideoEvent>>();

          typeQuery(bloc, async, 'dogs');
          expect(bloc.state.videos, isNotEmpty);
          expect(recorder.results, [SurfaceLoadResult.success]);

          results.add([createVideo(id: 'v2'), createVideo(id: 'v3')]);
          async.flushMicrotasks();

          expect(recorder.results, [
            SurfaceLoadResult.success,
            SurfaceLoadResult.success,
          ]);
          expect(
            recorder.loads.last,
            containsPair(AnalyticsParam.itemCount, 2),
          );
        });
      });

      test('reports empty when the search finds nothing', () {
        searching((bloc, async) {
          typeQuery(bloc, async, 'cats');

          results.add(const []);
          unawaited(results.close());
          async.flushMicrotasks();

          expect(bloc.state.status, VideoSearchStatus.success);
          expect(recorder.results, [SurfaceLoadResult.empty]);
        });
      });

      test('reports failure when the search fails', () {
        searching((bloc, async) {
          typeQuery(bloc, async, 'cats');

          results.addError(Exception('offline'));
          async.flushMicrotasks();

          expect(bloc.state.status, VideoSearchStatus.failure);
          expect(recorder.results, [SurfaceLoadResult.failure]);
        });
      });

      test('reports dismissed when the query is cleared first', () {
        searching((bloc, async) {
          typeQuery(bloc, async, 'cats');

          bloc.add(const VideoSearchCleared());
          async.flushMicrotasks();

          expect(recorder.results, [SurfaceLoadResult.dismissed]);
        });
      });
    });
  });
}
