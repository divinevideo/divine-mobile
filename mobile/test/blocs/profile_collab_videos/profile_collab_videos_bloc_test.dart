// ABOUTME: Tests for ProfileCollabVideosBloc - fetching and paginating collab
// ABOUTME: videos. Tests confirmed repository fetch and state management.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_collab_videos/profile_collab_videos_bloc.dart';
import 'package:openvine/blocs/profile_shared/profile_snapshot_window.dart';
import 'package:openvine/blocs/profile_shared/profile_tab_page_size.dart';
import 'package:openvine/blocs/profile_shared/profile_video_snapshot.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

/// In-memory [CacheDao] so the bloc's [CacheSync] reads/writes are isolated
/// per test without touching disk.
class _InMemoryCacheDao implements CacheDao {
  final Map<String, String> _store = {};

  /// Keys whose entries read as expired, as a past-TTL row would.
  final Set<String> staleKeys = {};

  /// When set, [write] parks until it completes, holding a fetch handler in the
  /// post-emit snapshot write the way a real disk write does.
  Completer<void>? writeGate;

  @override
  Future<CacheEntry?> readEntry(String key) async {
    final payload = _store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: staleKeys.contains(key));
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    await writeGate?.future;
    _store[key] = payload;
  }

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deletePrefix(String prefix) async =>
      _store.removeWhere((key, _) => key.startsWith(prefix));

  @override
  Future<int> totalPayloadBytes() async =>
      _store.values.fold<int>(0, (sum, v) => sum + v.length);

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

({List<VideoEvent> videos, int? nextOffset}) _page(
  List<VideoEvent> videos, {
  int? nextOffset,
}) => (videos: videos, nextOffset: nextOffset);

void main() {
  group(ProfileCollabVideosBloc, () {
    late _MockVideosRepository mockVideosRepository;
    late _InMemoryCacheDao cacheDao;
    late Set<String> blockedAuthors;

    // 64-character hex pubkeys for testing
    const targetPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const authorPubkey =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    setUp(() async {
      mockVideosRepository = _MockVideosRepository();
      blockedAuthors = {};
      when(() => mockVideosRepository.applyContentPreferences(any()))
          .thenAnswer(
            (call) => [
              for (final video
                  in call.positionalArguments.single as List<VideoEvent>)
                if (!blockedAuthors.contains(video.pubkey)) video,
            ],
          );
      cacheDao = _InMemoryCacheDao();
      await CacheSync.init(dao: cacheDao);
    });

    ProfileCollabVideosBloc createBloc({
      Stream<String>? removedVideoIds,
      bool Function(VideoEvent video)? deletedVideoFilter,
    }) => ProfileCollabVideosBloc(
      videosRepository: mockVideosRepository,
      targetUserPubkey: targetPubkey,
      removedVideoIds: removedVideoIds ?? const Stream<String>.empty(),
      deletedVideoFilter: deletedVideoFilter ?? (_) => false,
    );

    VideoEvent createTestVideo({
      required String id,
      required String pubkey,
      List<String> collaboratorPubkeys = const [],
      int createdAt = 1700000000,
    }) {
      final timestamp = DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);
      return VideoEvent(
        id: id,
        pubkey: pubkey,
        createdAt: createdAt,
        content: '',
        timestamp: timestamp,
        title: 'Test Video $id',
        videoUrl: 'https://example.com/video.mp4',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        vineId: 'vine-$id',
        collaboratorPubkeys: collaboratorPubkeys,
      );
    }

    test('initial state is initial with empty collections', () async {
      final bloc = createBloc();
      expect(bloc.state.status, ProfileCollabVideosStatus.initial);
      expect(bloc.state.videos, isEmpty);
      expect(bloc.state.status, isNot(ProfileCollabVideosStatus.failure));
      expect(bloc.state.isLoadingMore, isFalse);
      expect(bloc.state.hasMoreContent, isTrue);
      expect(bloc.state.nextOffset, isNull);
      await bloc.close();
    });

    group(ProfileCollabVideosState, () {
      test('isLoaded returns true when status is success', () {
        const initialState = ProfileCollabVideosState();
        const successState = ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
        );

        expect(initialState.isLoaded, isFalse);
        expect(successState.isLoaded, isTrue);
      });

      test('isLoading returns true when status is loading', () {
        const initialState = ProfileCollabVideosState();
        const loadingState = ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.loading,
        );

        expect(initialState.isLoading, isFalse);
        expect(loadingState.isLoading, isTrue);
      });

      test('copyWith creates copy with updated values', () {
        const state = ProfileCollabVideosState();
        final updated = state.copyWith(
          status: ProfileCollabVideosStatus.success,
          videos: [
            createTestVideo(
              id: 'v1',
              pubkey: authorPubkey,
              collaboratorPubkeys: [targetPubkey],
            ),
          ],
          hasMoreContent: false,
          nextOffset: 36,
        );

        expect(updated.status, ProfileCollabVideosStatus.success);
        expect(updated.videos, hasLength(1));
        expect(updated.hasMoreContent, isFalse);
        expect(updated.nextOffset, equals(36));
      });

      test('copyWith status resets from failure', () {
        const state = ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.failure,
        );
        final updated = state.copyWith(
          status: ProfileCollabVideosStatus.initial,
        );

        expect(updated.status, ProfileCollabVideosStatus.initial);
      });

      test('props are correct for Equatable', () {
        const state1 = ProfileCollabVideosState();
        const state2 = ProfileCollabVideosState();

        expect(state1, equals(state2));
      });
    });

    group('ProfileCollabVideosFetchRequested', () {
      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'emits [loading, success] when fetch succeeds with collab videos',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => _page([
              createTestVideo(
                id: 'v1',
                pubkey: authorPubkey,
                collaboratorPubkeys: [targetPubkey],
              ),
            ]),
          );
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.status,
            'status',
            ProfileCollabVideosStatus.loading,
          ),
          isA<ProfileCollabVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileCollabVideosStatus.success,
              )
              .having((s) => s.videos, 'videos', hasLength(1))
              .having(
                (s) => s.status,
                'status',
                isNot(ProfileCollabVideosStatus.failure),
              ),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'emits [loading, success] with empty list when no collab videos',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async => _page([]));
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.status,
            'status',
            ProfileCollabVideosStatus.loading,
          ),
          isA<ProfileCollabVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileCollabVideosStatus.success,
              )
              .having((s) => s.videos, 'videos', isEmpty)
              .having((s) => s.hasMoreContent, 'hasMoreContent', isFalse),
        ],
      );

      test('a fetch arriving during the snapshot write still runs', () async {
        when(
          () => mockVideosRepository.getCollabVideos(
            taggedPubkey: targetPubkey,
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => _page([]));
        final bloc = createBloc();
        addTearDown(bloc.close);

        // Park the first fetch in its post-emit snapshot write — the window in
        // which the tab already looks settled but the handler is still busy.
        final writeGate = Completer<void>();
        cacheDao.writeGate = writeGate;
        final firstFetch = Completer<void>();
        bloc.add(ProfileCollabVideosFetchRequested(completer: firstFetch));
        await bloc.stream.firstWhere(
          (state) => state.status == ProfileCollabVideosStatus.success,
        );
        expect(firstFetch.isCompleted, isFalse);

        // A pull landing in that window used to be discarded outright, leaving
        // the RefreshIndicator with nothing left to wait for.
        final secondFetch = Completer<void>();
        bloc.add(ProfileCollabVideosFetchRequested(completer: secondFetch));
        writeGate.complete();

        await Future.wait([firstFetch.future, secondFetch.future]).timeout(
          const Duration(seconds: 1),
          onTimeout: () => fail(
            'a fetch dispatched during the snapshot write never completed — '
            'pull-to-refresh would spin forever',
          ),
        );
      });

      test(
        're-fetch of a settled empty tab keeps it, without the loading state',
        () async {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async => _page([]));
          final bloc = createBloc();
          addTearDown(bloc.close);

          bloc.add(const ProfileCollabVideosFetchRequested());
          await bloc.stream.firstWhere(
            (state) => state.status == ProfileCollabVideosStatus.success,
          );

          // Mirrors how ProfileGridView's RefreshIndicator awaits this tab:
          // it holds the spinner until the bloc reports a settled state.
          final emitted = <ProfileCollabVideosState>[];
          final subscription = bloc.stream.listen(emitted.add);
          addTearDown(subscription.cancel);

          bloc.add(const ProfileCollabVideosFetchRequested());
          final settled = await bloc.stream
              .firstWhere(
                (state) =>
                    !state.isRefreshing &&
                    state.status != ProfileCollabVideosStatus.loading,
              )
              .timeout(const Duration(seconds: 1));

          expect(settled.status, ProfileCollabVideosStatus.success);
          expect(settled.videos, isEmpty);
          // The empty grid stays put under the thin bar — no full-tab spinner
          // flash — and the bar's start/end edges are what let the refresh
          // settle.
          expect(
            emitted.map((state) => (state.status, state.isRefreshing)),
            const [
              (ProfileCollabVideosStatus.success, true),
              (ProfileCollabVideosStatus.success, false),
            ],
          );
        },
      );

      test('a failing re-fetch of a settled empty tab still settles', () async {
        var calls = 0;
        when(
          () => mockVideosRepository.getCollabVideos(
            taggedPubkey: targetPubkey,
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls > 1) throw Exception('Network error');
          return _page([]);
        });
        final bloc = createBloc();
        addTearDown(bloc.close);

        bloc.add(const ProfileCollabVideosFetchRequested());
        await bloc.stream.firstWhere(
          (state) => state.status == ProfileCollabVideosStatus.success,
        );

        bloc.add(const ProfileCollabVideosFetchRequested());
        final settled = await bloc.stream
            .firstWhere(
              (state) =>
                  !state.isRefreshing &&
                  state.status != ProfileCollabVideosStatus.loading,
            )
            .timeout(const Duration(seconds: 1));

        // The empty grid now enters the catch block with the bar on, so the
        // failure emit has to turn it back off or the refresh never settles.
        expect(settled.status, ProfileCollabVideosStatus.failure);
        expect(settled.isRefreshing, isFalse);
      });

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'trusts repository results as confirmed collabs without p-tag filtering',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => _page([
              createTestVideo(id: 'v1', pubkey: targetPubkey),
              createTestVideo(
                id: 'v2',
                pubkey: authorPubkey,
                collaboratorPubkeys: ['someoneelse'],
              ),
            ]),
          );
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.status,
            'status',
            ProfileCollabVideosStatus.loading,
          ),
          isA<ProfileCollabVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileCollabVideosStatus.success,
              )
              .having((s) => s.videos, 'videos', hasLength(2))
              .having((s) => s.videos[0].id, 'first video id', equals('v1'))
              .having((s) => s.videos[1].id, 'second video id', equals('v2')),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'emits [loading, failure] when fetch throws',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenThrow(Exception('Network error'));
          return createBloc();
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.status,
            'status',
            ProfileCollabVideosStatus.loading,
          ),
          isA<ProfileCollabVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileCollabVideosStatus.failure,
              )
              .having(
                (s) => s.status,
                'failure status',
                ProfileCollabVideosStatus.failure,
              ),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'shows a stale snapshot while revalidating',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => _page([
              createTestVideo(id: 'cached-1', pubkey: authorPubkey),
              createTestVideo(id: 'cached-2', pubkey: authorPubkey),
            ]),
          );
          return createBloc();
        },
        setUp: () async {
          const key = '$targetPubkey:profile_collab_videos';
          await cacheDao.write(
            key: key,
            payload: ProfileVideoSnapshot(
              videos: [
                createTestVideo(id: 'cached-1', pubkey: authorPubkey),
                createTestVideo(id: 'cached-2', pubkey: authorPubkey),
              ],
              nextBefore: null,
              totalVideoCount: null,
              hasMoreContent: false,
            ).toJson(),
          );
          cacheDao.staleKeys.add(key);
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'stale videos',
                ['cached-1', 'cached-2'],
              ),
          isA<ProfileCollabVideosState>().having(
            (s) => s.isRefreshing,
            'isRefreshing',
            false,
          ),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).called(1);
        },
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'reopen serves cache, then reconciles against the confirmed feed',
        build: () {
          // Authoritative confirmed feed now: [new, cached-1] — cached-2 is no
          // longer confirmed (removed), new was added.
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => _page([
              createTestVideo(id: 'new', pubkey: authorPubkey),
              createTestVideo(id: 'cached-1', pubkey: authorPubkey),
            ]),
          );
          return createBloc();
        },
        setUp: () async {
          await cacheDao.write(
            key: '$targetPubkey:profile_collab_videos',
            payload: ProfileVideoSnapshot(
              videos: [
                createTestVideo(id: 'cached-1', pubkey: authorPubkey),
                createTestVideo(id: 'cached-2', pubkey: authorPubkey),
              ],
              nextBefore: null,
              totalVideoCount: null,
              hasMoreContent: false,
            ).toJson(),
          );
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          // Cached feed served instantly.
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having((s) => s.videos.map((v) => v.id).toList(), 'cached', [
                'cached-1',
                'cached-2',
              ]),
          // Fresh page is authoritative: new prepended, the unconfirmed
          // cached-2 dropped.
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having((s) => s.videos.map((v) => v.id).toList(), 'reconciled', [
                'new',
                'cached-1',
              ]),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'filters tombstoned videos from a restored snapshot',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => _page([
              createTestVideo(id: 'cached-1', pubkey: authorPubkey),
            ]),
          );
          return createBloc(
            deletedVideoFilter: (video) => video.id == 'deleted',
          );
        },
        setUp: () async {
          await cacheDao.write(
            key: '$targetPubkey:profile_collab_videos',
            payload: ProfileVideoSnapshot(
              videos: [
                createTestVideo(
                  id: 'cached-1',
                  pubkey: authorPubkey,
                  createdAt: 200,
                ),
                createTestVideo(
                  id: 'deleted',
                  pubkey: authorPubkey,
                  createdAt: 100,
                ),
              ],
              nextBefore: null,
              totalVideoCount: null,
              hasMoreContent: false,
            ).toJson(),
          );
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having((s) => s.videos.map((v) => v.id).toList(), 'cached', [
                'cached-1',
              ]),
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having((s) => s.videos.map((v) => v.id).toList(), 'reconciled', [
                'cached-1',
              ]),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'removal event drops video and persists the list without it',
        build: () =>
            createBloc(deletedVideoFilter: (video) => video.id == 'deleted'),
        seed: () => ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
          videos: [
            createTestVideo(
              id: 'cached-1',
              pubkey: authorPubkey,
              createdAt: 200,
            ),
            createTestVideo(
              id: 'deleted',
              pubkey: authorPubkey,
              createdAt: 100,
            ),
          ],
          listedCount: 2,
          nextOffset: 36,
        ),
        act: (bloc) =>
            bloc.add(const ProfileCollabVideosVideoRemoved('deleted')),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileCollabVideosState>()
              .having((s) => s.videos.map((v) => v.id).toList(), 'videos', [
                'cached-1',
              ])
              .having((s) => s.listedCount, 'listedCount', 1)
              .having((s) => s.nextOffset, 'nextOffset', 35),
        ],
        verify: (_) async {
          final cached = await CacheSync.read<ProfileVideoSnapshot>(
            key: '$targetPubkey:profile_collab_videos',
            fromJson: ProfileVideoSnapshot.fromJson,
          );
          expect(cached, isNotNull);
          expect(cached!.videos.map((v) => v.id), ['cached-1']);
        },
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'reopen preserves cached tail after a full first-page overlap',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer(
            (_) async => _page([
              for (var i = 1; i < ProfileTabPagination.pageSize; i++)
                createTestVideo(id: 'cached-$i', pubkey: authorPubkey),
              createTestVideo(id: 'new-confirmed', pubkey: authorPubkey),
            ], nextOffset: ProfileTabPagination.pageSize),
          );
          return createBloc();
        },
        setUp: () async {
          await cacheDao.write(
            key: '$targetPubkey:profile_collab_videos',
            payload: ProfileVideoSnapshot(
              videos: [
                for (var i = 1; i < ProfileTabPagination.pageSize; i++)
                  createTestVideo(id: 'cached-$i', pubkey: authorPubkey),
                createTestVideo(id: 'tail-1', pubkey: authorPubkey),
              ],
              nextBefore: null,
              totalVideoCount: null,
              hasMoreContent: true,
            ).toJson(),
          );
        },
        act: (bloc) => bloc.add(const ProfileCollabVideosFetchRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having((s) => s.videos.last.id, 'cached tail', 'tail-1'),
          isA<ProfileCollabVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having((s) => s.videos.map((v) => v.id).toList(), 'videos', [
                for (var i = 1; i < ProfileTabPagination.pageSize; i++)
                  'cached-$i',
                'new-confirmed',
                'tail-1',
              ])
              .having((s) => s.hasMoreContent, 'hasMoreContent', isTrue),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'sequential: queues a second fetch behind one in flight',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) async => _page([]));
          return createBloc();
        },
        act: (bloc) {
          bloc
            ..add(const ProfileCollabVideosFetchRequested())
            ..add(const ProfileCollabVideosFetchRequested());
        },
        wait: const Duration(milliseconds: 50),
        verify: (_) {
          // Both run: dropping the second would strand its completer and hang
          // the pull-to-refresh that is waiting on it.
          verify(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
            ),
          ).called(2);
        },
      );
    });

    group('ProfileCollabVideosLoadMoreRequested', () {
      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'appends new videos to existing list',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer(
            (_) async => _page([
              createTestVideo(
                id: 'v3',
                pubkey: authorPubkey,
                collaboratorPubkeys: [targetPubkey],
                createdAt: 1699999000,
              ),
            ]),
          );
          return createBloc();
        },
        seed: () => ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
          videos: [
            createTestVideo(
              id: 'v1',
              pubkey: authorPubkey,
              collaboratorPubkeys: [targetPubkey],
            ),
          ],
          listedCount: 1,
          nextOffset: 36,
        ),
        act: (bloc) => bloc.add(const ProfileCollabVideosLoadMoreRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCollabVideosState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.videos, 'videos', hasLength(2)),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'does not load more when not in success state',
        build: createBloc,
        seed: () => const ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.loading,
        ),
        act: (bloc) => bloc.add(const ProfileCollabVideosLoadMoreRequested()),
        expect: () => <ProfileCollabVideosState>[],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'does not load more when already loading more',
        build: createBloc,
        seed: () => const ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
          isLoadingMore: true,
        ),
        act: (bloc) => bloc.add(const ProfileCollabVideosLoadMoreRequested()),
        expect: () => <ProfileCollabVideosState>[],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'does not load more when no more content',
        build: createBloc,
        seed: () => const ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
          hasMoreContent: false,
        ),
        act: (bloc) => bloc.add(const ProfileCollabVideosLoadMoreRequested()),
        expect: () => <ProfileCollabVideosState>[],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'deduplicates videos from load more results',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer(
            (_) async => _page([
              // Duplicate of existing video
              createTestVideo(
                id: 'v1',
                pubkey: authorPubkey,
                collaboratorPubkeys: [targetPubkey],
              ),
              // New video
              createTestVideo(
                id: 'v2',
                pubkey: authorPubkey,
                collaboratorPubkeys: [targetPubkey],
              ),
            ]),
          );
          return createBloc();
        },
        seed: () => ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
          videos: [
            createTestVideo(
              id: 'v1',
              pubkey: authorPubkey,
              collaboratorPubkeys: [targetPubkey],
            ),
          ],
          nextOffset: 36,
        ),
        act: (bloc) => bloc.add(const ProfileCollabVideosLoadMoreRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCollabVideosState>()
              .having((s) => s.videos, 'videos', hasLength(2))
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
        ],
      );

      blocTest<ProfileCollabVideosBloc, ProfileCollabVideosState>(
        'handles error during load more gracefully',
        build: () {
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenThrow(Exception('Network error'));
          return createBloc();
        },
        seed: () => ProfileCollabVideosState(
          status: ProfileCollabVideosStatus.success,
          videos: [
            createTestVideo(
              id: 'v1',
              pubkey: authorPubkey,
              collaboratorPubkeys: [targetPubkey],
            ),
          ],
          nextOffset: 36,
        ),
        act: (bloc) => bloc.add(const ProfileCollabVideosLoadMoreRequested()),
        expect: () => [
          isA<ProfileCollabVideosState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<ProfileCollabVideosState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              // Original videos preserved on error
              .having((s) => s.videos, 'videos', hasLength(1)),
        ],
      );
    });

    group('paging', () {
      const pageSize = ProfileTabPagination.pageSize;
      late List<VideoEvent> rows;
      late Set<String> shownAgain;

      List<VideoEvent> collabs(String prefix, int count) => [
        for (var i = 0; i < count; i++)
          createTestVideo(id: '$prefix-$i', pubkey: authorPubkey),
      ];

      List<String> ids(Iterable<VideoEvent> videos) => [
        for (final video in videos) video.id,
      ];

      // Counts rows as the server does, and leaves out hidden videos as the
      // repository does.
      ({List<VideoEvent> videos, int? nextOffset}) answer(Invocation call) {
        final limit = call.namedArguments[#limit] as int;
        final offset = call.namedArguments[#offset] as int? ?? 0;
        final page = rows.skip(offset).take(limit).toList();
        return _page([
          for (final video in page)
            if (!video.id.startsWith('hidden') || shownAgain.contains(video.id))
              video,
        ], nextOffset: page.length < limit ? null : offset + page.length);
      }

      setUp(() {
        shownAgain = {};
        when(
          () => mockVideosRepository.getCollabVideos(
            taggedPubkey: targetPubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((call) async => answer(call));
      });

      Future<ProfileCollabVideosBloc> open({
        Stream<String>? removedVideoIds,
        String? deletedId,
      }) async {
        final bloc = createBloc(
          removedVideoIds: removedVideoIds,
          deletedVideoFilter: (video) => video.id == deletedId,
        );
        addTearDown(bloc.close);
        bloc.add(const ProfileCollabVideosFetchRequested());
        await pumpEventQueue();
        return bloc;
      }

      Future<void> loadMore(ProfileCollabVideosBloc bloc) async {
        bloc.add(const ProfileCollabVideosLoadMoreRequested());
        await pumpEventQueue();
      }

      Future<void> loadToEnd(ProfileCollabVideosBloc bloc) async {
        for (var i = 0; i < 20 && bloc.state.hasMoreContent; i++) {
          await loadMore(bloc);
        }
        expect(bloc.state.hasMoreContent, isFalse);
      }

      test('goes on to the last video', () async {
        rows = collabs('v', pageSize * 2 + 5);

        final bloc = await open();
        await loadToEnd(bloc);

        expect(ids(bloc.state.videos), equals(ids(rows)));
      });

      test('goes past pages whose videos are all hidden', () async {
        rows = [
          ...collabs('hidden-a', pageSize),
          ...collabs('v', pageSize),
          ...collabs('hidden-b', pageSize),
          ...collabs('w', 1),
        ];

        final bloc = await open();
        await loadToEnd(bloc);

        expect(
          ids(bloc.state.videos),
          equals([...ids(collabs('v', pageSize)), 'w-0']),
        );
      });

      test('skips nothing after a video was removed', () async {
        rows = collabs('v', pageSize + 5);
        final removed = StreamController<String>();
        addTearDown(removed.close);
        final bloc = await open(removedVideoIds: removed.stream);

        removed.add(rows.removeAt(3).id);
        await pumpEventQueue();
        await loadToEnd(bloc);

        expect(ids(bloc.state.videos), equals(ids(rows)));
      });

      test('asks again when a video is removed while a page loads', () async {
        rows = collabs('v', pageSize + 5);
        final removed = StreamController<String>();
        addTearDown(removed.close);
        final bloc = await open(removedVideoIds: removed.stream);
        rows.removeAt(3);
        final gate = Completer<void>();
        when(
          () => mockVideosRepository.getCollabVideos(
            taggedPubkey: targetPubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((call) async {
          final page = answer(call);
          await gate.future;
          return page;
        });

        bloc.add(const ProfileCollabVideosLoadMoreRequested());
        await pumpEventQueue();
        removed.add('v-3');
        await pumpEventQueue();
        gate.complete();
        await pumpEventQueue();

        expect(ids(bloc.state.videos), equals(ids(rows)));
        expect(bloc.state.isLoadingMore, isFalse);
      });

      test('loads pages until the list grows at its end', () async {
        rows = [
          ...collabs('v', pageSize),
          ...collabs('hidden', pageSize * 2),
          ...collabs('w', 1),
        ];
        final bloc = await open();

        await loadMore(bloc);

        expect(bloc.state.videos.last.id, equals('w-0'));
      });

      test('counts only the pages without a video in a row', () async {
        const run = ProfileTabPagination.maxEmptyPages - 1;
        rows = [
          ...collabs('v', pageSize),
          ...collabs('hidden-a', pageSize * run),
          ...collabs('w', pageSize),
          ...collabs('hidden-b', pageSize * run),
          ...collabs('x', 1),
        ];
        final bloc = await open();

        await loadToEnd(bloc);

        expect(bloc.state.videos.last.id, equals('x-0'));
      });

      group('of a server that gets no further', () {
        late int requests;

        /// Answers every offset with [videos] and says that more follow.
        ///
        /// It ends the list after 100 requests, so a loop fails its test
        /// instead of hanging it.
        void answerAlways(List<VideoEvent> videos) {
          requests = 0;
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((call) async {
            final offset = call.namedArguments[#offset] as int? ?? 0;
            return _page(
              videos,
              nextOffset: ++requests < 100 ? offset + pageSize : null,
            );
          });
        }

        test('stops asking when the same page comes again', () async {
          rows = collabs('v', pageSize);
          answerAlways(rows);
          final bloc = await open();

          await loadMore(bloc);
          await pumpEventQueue(times: 500);

          expect(requests, equals(1 + ProfileTabPagination.maxEmptyPages));
          expect(bloc.state.hasMoreContent, isFalse);
          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('stops asking when no page has a video', () async {
          answerAlways(const []);
          final bloc = await open();

          await loadMore(bloc);
          await pumpEventQueue(times: 500);

          expect(requests, equals(ProfileTabPagination.maxEmptyPages));
          expect(bloc.state.hasMoreContent, isFalse);
        });

        test('keeps the videos from before the refresh', () async {
          rows = collabs('v', pageSize * 2 + 5);
          final bloc = await open();
          await loadToEnd(bloc);
          answerAlways(rows.take(pageSize).toList());

          bloc.add(const ProfileCollabVideosFetchRequested());
          await pumpEventQueue();
          await loadMore(bloc);
          await pumpEventQueue(times: 500);

          expect(bloc.state.hasMoreContent, isFalse);
          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('drops the videos of an author blocked since', () async {
          final blocked = [
            for (final video in collabs('blocked', 5))
              video.copyWith(pubkey: 'd' * 64),
          ];
          rows = [...blocked, ...collabs('v', 5)];
          await open();
          blockedAuthors = {'d' * 64};
          final reply = Completer<void>();
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((_) async {
            await reply.future;
            return _page(const [], nextOffset: pageSize);
          });

          final bloc = await open();
          expect(bloc.state.isRefreshing, isTrue);
          expect(ids(bloc.state.videos), equals(ids(collabs('v', 5))));
          reply.complete();
          await pumpEventQueue();
          await loadMore(bloc);
          await pumpEventQueue(times: 500);

          expect(bloc.state.hasMoreContent, isFalse);
          expect(ids(bloc.state.videos), equals(ids(collabs('v', 5))));
        });

        test(
          'drops the videos of an author blocked while it is open',
          () async {
            final blocked = [
              for (final video in collabs('blocked', 5))
                video.copyWith(pubkey: 'd' * 64),
            ];
            rows = [...blocked, ...collabs('v', 5)];
            final bloc = await open();
            expect(bloc.state.videos, hasLength(10));
            blockedAuthors = {'d' * 64};
            answerAlways(const []);

            bloc.add(const ProfileCollabVideosFetchRequested());
            await pumpEventQueue();

            expect(ids(bloc.state.videos), equals(ids(collabs('v', 5))));
          },
        );

        test('drops a video that expired since', () async {
          await CacheSync.write<ProfileVideoOffsetSnapshot>(
            key: '$targetPubkey:profile_collab_videos',
            value: ProfileVideoOffsetSnapshot(
              videos: [
                createTestVideo(
                  id: 'expired',
                  pubkey: authorPubkey,
                ).copyWith(expirationTimestamp: 1),
                ...collabs('v', 5),
              ],
              nextOffset: null,
              totalVideoCount: null,
              hasMoreContent: true,
            ),
            toJson: (snapshot) => snapshot.toJson(),
          );
          answerAlways(const []);

          final bloc = await open();

          expect(ids(bloc.state.videos), equals(ids(collabs('v', 5))));
        });

        test('goes on after a refresh once the server does', () async {
          rows = [...collabs('hidden', pageSize), ...collabs('v', 5)];
          answerAlways(const []);
          final bloc = await open();
          await loadMore(bloc);
          await pumpEventQueue(times: 500);
          expect(bloc.state.hasMoreContent, isFalse);
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((call) async => answer(call));

          bloc.add(const ProfileCollabVideosFetchRequested());
          await pumpEventQueue();
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(collabs('v', 5))));
        });
      });

      test('asks again when a refresh moves the list meanwhile', () async {
        rows = collabs('v', pageSize * 2 + 5);
        final bloc = await open();
        final gate = Completer<void>();
        var calls = 0;
        when(
          () => mockVideosRepository.getCollabVideos(
            taggedPubkey: targetPubkey,
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
          ),
        ).thenAnswer((call) async {
          final page = answer(call);
          if (calls++ == 0) await gate.future;
          return page;
        });

        bloc.add(const ProfileCollabVideosLoadMoreRequested());
        await pumpEventQueue();
        rows.insertAll(0, collabs('new', 1));
        bloc.add(const ProfileCollabVideosFetchRequested());
        await pumpEventQueue();
        gate.complete();
        await pumpEventQueue();
        await loadToEnd(bloc);

        expect(ids(bloc.state.videos), equals(ids(rows)));
      });

      test('finds a video the offset had passed after a refresh', () async {
        rows = collabs('v', pageSize * 3);
        final bloc = await open();
        rows.removeAt(3);
        await loadMore(bloc);
        expect(ids(bloc.state.videos), isNot(contains('v-$pageSize')));

        bloc.add(const ProfileCollabVideosFetchRequested());
        await pumpEventQueue();
        await loadToEnd(bloc);

        expect(ids(bloc.state.videos), equals(ids(rows)));
      });

      group('of a list opened again', () {
        test('skips nothing after a later collab was withdrawn', () async {
          rows = collabs('v', pageSize * 3);
          await loadMore(await open());
          rows.removeAt(pageSize + 10);

          final bloc = await open();
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('skips nothing if a page arrives before the refresh', () async {
          rows = collabs('v', pageSize * 3);
          await loadMore(await open());
          rows.removeAt(5);
          final gate = Completer<void>();
          var calls = 0;
          when(
            () => mockVideosRepository.getCollabVideos(
              taggedPubkey: targetPubkey,
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          ).thenAnswer((call) async {
            if (calls++ == 0) await gate.future;
            return answer(call);
          });

          final bloc = await open();
          await loadMore(bloc);
          final beforeRefresh = bloc.state;
          gate.complete();
          await pumpEventQueue();
          await loadToEnd(bloc);

          expect(beforeRefresh.isRefreshing, isTrue);
          expect(
            ids(beforeRefresh.videos),
            contains('v-${pageSize * 2}'),
          );
          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('shows an edited collab once, at its new place', () async {
          rows = collabs('v', pageSize * 2);
          await loadToEnd(await open());
          rows.insert(0, rows.removeAt(50).copyWith(id: 'edited'));

          final bloc = await open();

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('goes on behind the part that was saved', () async {
          rows = collabs('v', ProfileSnapshotWindow.maxItems + 60);
          await loadToEnd(await open());

          final bloc = await open();
          expect(
            bloc.state.videos,
            hasLength(ProfileSnapshotWindow.maxItems),
          );
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('skips nothing after collabs were withdrawn', () async {
          rows = collabs('v', pageSize * 3);
          await loadMore(await open());
          rows.removeRange(3, 6);

          final bloc = await open();
          expect(bloc.state.videos, hasLength(pageSize * 2 - 3));
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('skips nothing after a video was deleted', () async {
          rows = collabs('v', pageSize * 3);
          await loadMore(await open());
          final deleted = rows.removeAt(3);

          final bloc = await open(deletedId: deleted.id);
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('skips nothing after hidden collabs show again', () async {
          rows = [...collabs('hidden', 2), ...collabs('v', pageSize * 2)];
          await open();
          shownAgain = {'hidden-0', 'hidden-1'};

          final bloc = await open();
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('shows new collabs once', () async {
          rows = collabs('v', pageSize * 3);
          await loadMore(await open());
          rows = [...collabs('new', 3), ...rows];

          final bloc = await open();
          expect(bloc.state.videos, hasLength(pageSize * 2 + 3));
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('leaves no gap behind more than a page of new ones', () async {
          rows = collabs('v', pageSize - 1);
          await open();
          rows = [...collabs('new', pageSize + 5), ...rows];

          final bloc = await open();
          expect(ids(bloc.state.videos), equals(ids(rows.take(pageSize))));
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });

        test('keeps what it held while the first page is hidden', () async {
          rows = [...collabs('hidden', pageSize), ...collabs('v', 5)];
          await loadToEnd(await open());

          final bloc = await open();

          expect(ids(bloc.state.videos), equals(ids(collabs('v', 5))));
        });

        test('goes on if it was saved as finished', () async {
          rows = collabs('v', pageSize * 2);
          await cacheDao.write(
            key: '$targetPubkey:profile_collab_videos',
            payload: ProfileVideoSnapshot(
              videos: rows.take(pageSize - 1).toList(),
              nextBefore: null,
              totalVideoCount: null,
              hasMoreContent: false,
            ).toJson(),
          );

          final bloc = await open();
          await loadToEnd(bloc);

          expect(ids(bloc.state.videos), equals(ids(rows)));
        });
      });
    });
  });
}
